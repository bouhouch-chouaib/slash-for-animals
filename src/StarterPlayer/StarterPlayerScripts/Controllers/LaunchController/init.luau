--!strict
-- Plateforme de lancement, côté client (doc 02 §4) : détecte la bande de lancement, montre le
-- sélecteur de mode, le bouton LANCER et le repère « RANGE MAX », puis la jauge 0–25.
-- Le client n'envoie que des intentions (« je lance », « j'arrête la jauge ») : la valeur de
-- jauge, la distance et l'animal viennent du serveur (LaunchService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Launch = require(ReplicatedStorage.Config.Launch)
local Theme = require(ReplicatedStorage.Config.Theme)
local Net = require(ReplicatedStorage.Shared.Net)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.DataController)
local SniperController = require(script.Parent.SniperController)
local SoundController = require(script.Parent.SoundController)
local ThrowController = require(script.Parent.ThrowController)
local GaugeHud = require(script.GaugeHud)
local Marker = require(script.Marker)

local localPlayer = Players.LocalPlayer
local UIKit = require(localPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

type State = "Off" | "Ready" | "Gauge" | "Throwing"

local STRIP_CHECK_SECONDS = 0.1
local STRIP_WAIT_SECONDS = 60
local LAUNCH_KEYS = { [Enum.KeyCode.E] = true, [Enum.KeyCode.ButtonX] = true }
local STOP_KEYS = {
	[Enum.KeyCode.E] = true,
	[Enum.KeyCode.Space] = true,
	[Enum.KeyCode.ButtonX] = true,
	[Enum.KeyCode.ButtonA] = true,
}

local LaunchController = {}

LaunchController.Started = Signal.new() -- la jauge démarre
LaunchController.Finished = Signal.new() -- le lancer est fini, le joueur reprend la main

local state: State = "Off"
local mode = "Throw"
local busy = false -- une demande au serveur est en cours
local gaugeSerial = 0

local hud: GaugeHud.Hud
local marker: Marker.Marker
local pad: BasePart? = nil

local startRemote: RemoteFunction
local releaseRemote: RemoteFunction

-- Pendant la jauge et le lancer, le perso reste sur place : vitesse nulle et saut coupé, côté
-- client seulement (le PlayerModule n'est plus dans PlayerScripts, on ne peut pas couper les commandes).
local frozen: { Humanoid: Humanoid, WalkSpeed: number, CanJump: boolean }? = nil

local function freeze(humanoid: Humanoid)
	if frozen then
		return
	end
	frozen = {
		Humanoid = humanoid,
		WalkSpeed = humanoid.WalkSpeed,
		CanJump = humanoid:GetStateEnabled(Enum.HumanoidStateType.Jumping),
	}
	humanoid.WalkSpeed = 0
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
end

local function unfreeze()
	local was = frozen
	frozen = nil
	if was and was.Humanoid.Parent then
		was.Humanoid.WalkSpeed = was.WalkSpeed
		was.Humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, was.CanJump)
	end
end

local function aliveRoot(): (BasePart?, Humanoid?)
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root, humanoid
	end
	return nil, nil
end

-- Même test que le serveur, sans la marge : le bouton n'apparaît que là où le lancer sera accepté
local function onStrip(): boolean
	local root = aliveRoot()
	local strip = pad
	if not root or not strip then
		return false
	end
	local offset = strip.CFrame:PointToObjectSpace(root.Position)
	local half = strip.Size / 2
	return math.abs(offset.X) <= half.X
		and math.abs(offset.Z) <= half.Z
		and offset.Y >= -Launch.Strip.HeightBelow
		and offset.Y <= Launch.Strip.HeightAbove
end

local function refreshMarker()
	local settings = DataController:Get("Settings")
	local target = if type(settings) == "table" then tonumber(settings.TargetDistance) else nil
	marker:Update(tonumber(DataController:Get("Range")) or 0, target or 1)
end

-- Rend la main au joueur : commandes, caméra, puis l'UI selon l'endroit où il se trouve
local function release()
	local _, humanoid = aliveRoot()
	if humanoid then
		humanoid.AutoRotate = true
	end
	unfreeze()
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
	end
end

local function setIdle()
	if onStrip() then
		state = "Ready"
		refreshMarker()
		marker:SetVisible(true)
		hud:ShowReady(mode)
	else
		state = "Off"
		marker:SetVisible(false)
		hud:Hide()
	end
end

local function finish()
	local wasActive = state == "Gauge" or state == "Throwing"
	busy = false
	if wasActive then
		release()
	end
	setIdle()
	if wasActive then
		LaunchController.Finished:Fire()
	end
end

-- Mise en place pour la jauge : le personnage regarde le couloir, la caméra passe derrière lui
local function enterGauge(startAt: number)
	local root, humanoid = aliveRoot()
	local camera = Workspace.CurrentCamera
	if not root or not humanoid or not camera then
		finish()
		return
	end
	state = "Gauge"
	gaugeSerial += 1
	local serial = gaugeSerial

	humanoid.AutoRotate = false
	freeze(humanoid)
	local feet = root.Position
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = CFrame.lookAt(feet, feet - Vector3.zAxis) -- le couloir part vers -Z

	local cfg = Launch.Show.GaugeCamera
	local eye = feet + Vector3.new(0, cfg.Height, cfg.Back)
	local focus = feet + Vector3.new(0, -cfg.LookDown, -cfg.LookAhead)
	camera.CameraType = Enum.CameraType.Scriptable
	UIKit.tween(camera, cfg.TweenSeconds, { CFrame = CFrame.lookAt(eye, focus) })

	hud:ShowGauge(startAt)
	LaunchController.Started:Fire()

	-- Jauge oubliée : le serveur l'annule de son côté, on rend la main
	task.delay(Launch.Gauge.MaxSeconds, function()
		if state == "Gauge" and gaugeSerial == serial and not busy then
			finish()
		end
	end)
end

local function launch()
	if state ~= "Ready" or busy then
		return
	end
	if not Launch.Modes[mode] then
		SoundController:Play("error_buzz")
		UIKit.Toast(Strings.get("Launch.SniperSoon"), Theme.Colors.Bubble)
		return
	end
	busy = true
	local ok, result = pcall(function()
		return startRemote:InvokeServer(mode)
	end)
	busy = false
	if state ~= "Ready" then
		return
	end
	if ok and type(result) == "table" and result.ok and type(result.startAt) == "number" then
		enterGauge(result.startAt)
	else
		SoundController:Play("error_buzz")
	end
end

local function stopGauge()
	if state ~= "Gauge" or busy then
		return
	end
	busy = true
	hud:Freeze()
	SoundController:Play("gauge_stop")
	local ok, result = pcall(function()
		return releaseRemote:InvokeServer()
	end)
	busy = false
	if state ~= "Gauge" then
		return
	end
	if not (ok and type(result) == "table" and result.ok and type(result.g) == "number") then
		SoundController:Play("error_buzz")
		finish()
		return
	end

	state = "Throwing"
	local exceptional = result.exceptional == true
	hud:ShowResult(result.g, exceptional)
	if exceptional then
		SoundController:Play("perfect_ding")
	end
	marker:SetVisible(false)

	-- Quoi qu'il arrive pendant le spectacle, la caméra et les commandes reviennent au joueur
	local played, problem = pcall(function()
		local function hideGauge()
			hud:Hide()
		end
		if result.mode == "Sniper" then
			SniperController:Play(result, hideGauge)
		else
			ThrowController:Play(result, hideGauge)
		end
	end)
	if not played then
		warn(`[LaunchController] lancer interrompu : {tostring(problem)}`)
	end
	finish()
end

local function selectMode(newMode: string)
	if state ~= "Ready" then
		return
	end
	if not Launch.Modes[newMode] then
		SoundController:Play("error_buzz")
		UIKit.Toast(Strings.get("Launch.SniperSoon"), Theme.Colors.Bubble)
		return
	end
	if newMode ~= mode then
		mode = newMode
		SoundController:Play("mode_switch")
		hud:SetMode(mode)
	end
end

function LaunchController:IsActive(): boolean
	return state == "Gauge" or state == "Throwing"
end

function LaunchController:Init()
	startRemote = Net.func("StartGauge")
	releaseRemote = Net.func("ReleaseGauge")
	marker = Marker.new()
	hud = GaugeHud.new({
		OnMode = selectMode,
		OnLaunch = function()
			task.spawn(launch)
		end,
		OnStop = function()
			task.spawn(stopGauge)
		end,
	})
end

function LaunchController:Start()
	-- Dernier mode choisi, s'il est ouvert
	local function readMode(settings: any)
		local preferred = if type(settings) == "table" then settings.PreferredMode else nil
		if type(preferred) == "string" and Launch.Modes[preferred] and state ~= "Gauge" and state ~= "Throwing" then
			mode = preferred
			hud:SetMode(mode)
		end
	end
	readMode(DataController:Get("Settings"))
	DataController.Loaded:Connect(function(data: any)
		readMode(data.Settings)
	end)
	DataController.Changed:Connect(function(key: string, value: any)
		if key == "Settings" then
			readMode(value)
		end
		if (key == "Range" or key == "Settings") and state == "Ready" then
			refreshMarker()
		end
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed then
			return
		end
		if state == "Ready" and LAUNCH_KEYS[input.KeyCode] then
			task.spawn(launch)
		elseif state == "Gauge" and STOP_KEYS[input.KeyCode] then
			task.spawn(stopGauge)
		end
	end)

	-- Mort ou réapparition pendant la jauge : on remet tout à zéro
	local function watchCharacter(character: Model)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.Died:Connect(function()
				if state == "Gauge" then
					finish()
				end
			end)
		end
	end
	if localPlayer.Character then
		task.spawn(watchCharacter, localPlayer.Character)
	end
	localPlayer.CharacterAdded:Connect(watchCharacter)

	-- La bande peut arriver après le démarrage (streaming)
	local hub = Workspace:WaitForChild("Hub", STRIP_WAIT_SECONDS)
	local strip = hub and hub:WaitForChild("LaunchStrip", STRIP_WAIT_SECONDS)
	local found = strip and strip:WaitForChild("Pad", STRIP_WAIT_SECONDS)
	if not found or not found:IsA("BasePart") then
		warn("[LaunchController] bande de lancement introuvable")
		return
	end
	pad = found

	local since = 0
	RunService.Heartbeat:Connect(function(dt: number)
		since += dt
		if since < STRIP_CHECK_SECONDS then
			return
		end
		since = 0
		if busy then
			return
		end
		-- Le joueur vient de monter sur la bande, ou d'en descendre
		local here = onStrip()
		if (state == "Off" and here) or (state == "Ready" and not here) then
			setIdle()
		end
	end)
end

return LaunchController
