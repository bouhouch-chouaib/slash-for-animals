--!strict
-- Plateforme de lancement, côté client (doc 02 §4) : passer la ligne bloque le joueur et ouvre, après
-- un fondu au noir, la scène de préparation (PrepScene), puis la jauge déjà en route avec la caméra
-- derrière l'épaule, le choix du mode et le mur rouge « RANGE MAX ». Un appui lance ; RETOUR repose le
-- joueur dans le hub et lui rend la main.
-- Le client n'envoie que des intentions (« je suis prêt », « j'arrête la jauge à cette heure ») : la
-- distance et l'animal viennent du serveur (LaunchService). La valeur de jauge s'affiche dès l'appui, sans
-- attendre sa réponse : il la calcule de la même façon, à la même heure (GaugeMath).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Launch = require(ReplicatedStorage.Config.Launch)
local Products = require(ReplicatedStorage.Config.Products)
local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local Zones = require(ReplicatedStorage.Config.Zones)
local GaugeMath = require(ReplicatedStorage.Shared.GaugeMath)
local LaneMath = require(ReplicatedStorage.Shared.LaneMath)
local Net = require(ReplicatedStorage.Shared.Net)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.DataController)
local PurchaseController = require(script.Parent.PurchaseController)
local SniperController = require(script.Parent.SniperController)
local SoundController = require(script.Parent.SoundController)
local ThrowController = require(script.Parent.ThrowController)
local UIController = require(script.Parent.UIController)
local ShopScreen = require(script.Parent.UIController.Shop)
local HeldBlade = require(script.Parent.TrainingController.Blade)
local Crowd = require(script.Crowd)
local GaugeHud = require(script.GaugeHud)
local Marker = require(script.Marker)
local PrepScene = require(script.PrepScene)
local StandCamera = require(script.StandCamera)

local localPlayer = Players.LocalPlayer
local UI = localPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local ScreenFade = require(UI:WaitForChild("ScreenFade"))
local UIKit = require(UI:WaitForChild("UIKit"))

-- Moving : le joueur entre ou sort, rien ne répond ; Ready : sur la bande, jauge en route ;
-- Throwing : du clic à la fin du lancer
type State = "Off" | "Moving" | "Ready" | "Throwing"

local STRIP_CHECK_SECONDS = 0.1
local STRIP_WAIT_SECONDS = 60
local GAUGE_TOLERANCE = 0.05 -- écart de jauge invisible entre ce client et le serveur
local FAILED_SECONDS = 3 -- après une panne, délai avant de rouvrir la jauge
local LAUNCH_KEYS = {
	[Enum.KeyCode.E] = true,
	[Enum.KeyCode.Space] = true,
	[Enum.KeyCode.ButtonX] = true,
	[Enum.KeyCode.ButtonA] = true,
}
local LEAVE_KEYS = { [Enum.KeyCode.X] = true, [Enum.KeyCode.ButtonB] = true }
local FORWARD = -Vector3.zAxis -- le couloir part vers -Z

local LaunchController = {}

LaunchController.Started = Signal.new() -- le joueur lance
LaunchController.Finished = Signal.new() -- le lancer est fini, le joueur reprend la main

local state: State = "Off"
local mode = "Throw"
local startAt: number? = nil -- heure serveur du départ du curseur (nil : pas encore de jauge)
local gaugeSerial = 0 -- une nouvelle demande de jauge remplace la précédente

-- Ce qui déplace le mur ou change la carte du ticket
local MARKER_KEYS =
	{ Range = true, Settings = true, Ticket = true, TicketZones = true, Lure = true, Credits = true } :: { [string]: boolean }

local hud: GaugeHud.Hud
local marker: Marker.Marker
local pad: BasePart? = nil
local blade: HeldBlade.Handle? = nil -- lame en main pendant la préparation
local prepStartedAt: number? = nil -- scène de préparation en cours
local skipPrep = false
local sceneBroken = false -- la scène de préparation a eu une erreur : la jauge s'ouvre sans elle
local retryAt = 0 -- os.clock() avant lequel la jauge ne se rouvre pas

local startRemote: RemoteFunction
local releaseRemote: RemoteFunction

-- De la ligne à la fin du lancer, le joueur ne marche, ne tourne et ne saute plus. Côté client
-- seulement (le PlayerModule n'est plus dans PlayerScripts, on ne peut pas couper les commandes).
type Held = { Humanoid: Humanoid, CanJump: boolean, WalkSpeed: number }
local held: Held? = nil

local function hold(humanoid: Humanoid)
	if held and held.Humanoid == humanoid then
		return
	end
	held = {
		Humanoid = humanoid,
		CanJump = humanoid:GetStateEnabled(Enum.HumanoidStateType.Jumping),
		WalkSpeed = humanoid.WalkSpeed,
	}
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	humanoid.WalkSpeed = 0
	humanoid.AutoRotate = false
end

local function release()
	local current = held
	if current then
		held = nil
		current.Humanoid.WalkSpeed = current.WalkSpeed
		current.Humanoid.AutoRotate = true
		current.Humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, current.CanJump)
	end
end

local function dropBlade()
	if blade then
		blade:Destroy()
		blade = nil
	end
end

local function setState(value: State)
	state = value
	UIController:SetEngaged(value ~= "Off")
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

-- Tutoriel : le mode imposé à cette étape (Config/Tutorial.Modes), nil si ce n'est pas le moment de lancer
local function guidedMode(): string?
	return Tutorial.Modes[DataController:TutorialStep() or 0]
end

-- Des baies en réserve, ou déjà mangées : même débutant, il doit pouvoir s'en servir
local function hasBerries(): boolean
	for _, count in DataController:Get("Berries") or {} do
		if (tonumber(count) or 0) > 0 then
			return true
		end
	end
	for _, id in DataController:Get("BerryActive") or {} do
		if id ~= "" then
			return true
		end
	end
	return false
end

-- Dernier mode choisi, s'il est ouvert
local function preferredMode(settings: any): string?
	local preferred = if type(settings) == "table" then settings.PreferredMode else nil
	return if type(preferred) == "string" and Launch.Modes[preferred] then preferred else nil
end

-- Même test que le serveur, sans la marge : la jauge n'apparaît que là où le lancer sera accepté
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

-- Tutoriel : il a passé la ligne avant que son jeu soit prêt. On l'y ramène au lieu d'attendre qu'il revienne
local function crossed(): boolean
	local root = aliveRoot()
	local strip = pad
	if not root or not strip or not DataController:InTutorial() or not guidedMode() then
		return false
	end
	local offset = strip.CFrame:PointToObjectSpace(root.Position)
	return (root.Position - strip.Position):Dot(FORWARD) > strip.Size.Z / 2 and math.abs(offset.X) <= strip.Size.X / 2
end

local function refreshMarker()
	local settings = DataController:Get("Settings")
	local target = if type(settings) == "table" then tonumber(settings.TargetRange) else nil
	local range = tonumber(DataController:Get("Range")) or 0
	local last = Zones.lastPlayableIndex()
	local nextIndex = LaneMath.unlockedIndex(range, Zones.List, last) + 1
	local nextZone = if nextIndex <= last then Zones.List[nextIndex] else nil
	local function zoneName(id: string): string
		return Strings.upper(Strings.get(`Zone.{id}`))
	end

	-- Achats prêts à servir : l'appât au prochain Lancer, sinon le ticket. Le serveur refait le même choix.
	local lure = DataController:Get("Lure")
	if type(lure) == "table" and lure.Id ~= "" and mode == "Throw" then
		hud:SetTicket(Strings.upper(Strings.get(`Animal.{lure.Id}`)), nil)
	elseif nextZone and (tonumber(DataController:Get("Ticket")) or 0) > 0 then
		hud:SetTicket(zoneName(nextZone.Id), nil)
		-- Le mur recule jusqu'au bout du biome offert
		local far = LaneMath.placeIn(nextIndex, Products.Moments.Ticket.To, Zones.List, last, Zones.Layout)
		marker:Place(far.distance + Launch.Wall.Ahead)
		return
	else
		local used = DataController:Get("TicketZones") or {}
		local sold = nextZone and not used[nextZone.Id] and PurchaseController:CanOffer("Ticket")
		hud:SetTicket(nil, if nextZone and sold then zoneName(nextZone.Id) else nil)
	end
	marker:Update(range, LaneMath.targetFraction(range, target or 0))
end

-- Demande une jauge au serveur, et en redemande une avant qu'elle n'expire ou si le mode change
local function runGauge()
	gaugeSerial += 1
	local serial = gaugeSerial
	startAt = nil
	while state == "Ready" and serial == gaugeSerial do
		local ok, result = pcall(function()
			return startRemote:InvokeServer(mode)
		end)
		if state ~= "Ready" or serial ~= gaugeSerial then
			return
		end
		if ok and type(result) == "table" and result.ok and type(result.startAt) == "number" then
			startAt = result.startAt
			hud:Run(result.startAt)
			task.wait(Launch.Gauge.MaxSeconds - 1)
		else
			task.wait(Launch.Gauge.RetrySeconds)
		end
	end
end

-- Pose le joueur debout et immobile à cet endroit du sol, tourné vers `facing`
local function place(root: BasePart, humanoid: Humanoid, ground: Vector3, facing: Vector3)
	local at = ground + Vector3.yAxis * (humanoid.HipHeight + root.Size.Y / 2)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	root.CFrame = CFrame.lookAt(at, at + facing)
end

-- Tout ce que la préparation a pris est rendu : caméra, commandes, lame, affichage
local function giveBack()
	setState("Off")
	gaugeSerial += 1
	startAt = nil
	StandCamera.stop(true)
	Crowd.stop()
	release()
	dropBlade()
	marker:SetVisible(false)
	hud:Hide()
end

-- Met le joueur dans l'état qui va avec sa place : sur la bande, caméra et jauge ; sinon, il reprend
-- la main. `instant` : l'écran est noir, la caméra se pose d'un coup.
local function settle(instant: boolean?)
	local root, humanoid = aliveRoot()
	local character = localPlayer.Character
	if root and humanoid and character and onStrip() then
		setState("Ready")
		hold(humanoid)
		blade = blade or HeldBlade.equipCurrent(character)
		StandCamera.start(root, instant == true)
		refreshMarker()
		-- Sur téléphone, la consigne du tutoriel prend sa place en haut de l'écran
		marker:SetLabel(not (UIKit.isPhone() and DataController:InTutorial()))
		marker:SetVisible(true)
		hud:Show(mode)
		task.spawn(runGauge)
	else
		giveBack()
	end
end

-- Le joueur vient de passer la ligne : bloqué, noir, scène de préparation, noir, puis la jauge
local function enter()
	local root, humanoid = aliveRoot()
	local character = localPlayer.Character
	local strip = pad
	if state ~= "Off" or not root or not humanoid or not character or not strip then
		return
	end
	local guided = DataController:InTutorial()
	local forced = guidedMode()
	if guided and not forced then
		return -- le tutoriel l'attend ailleurs
	end
	mode = forced or preferredMode(DataController:Get("Settings")) or mode
	hud:SetGuided(guided, DataController:IsBeginner() and not hasBerries())
	setState("Moving")
	local cfg = Launch.Show.Prep
	hold(humanoid)
	StandCamera.remember()
	ScreenFade.toBlack(cfg.FadeSeconds)
	task.wait(cfg.FadeSeconds + cfg.BlackSeconds)
	-- Quoi qu'il arrive dans le noir, l'image revient : sans la scène s'il le faut, et au pire dans le lobby
	local ready, problem = pcall(function()
		if humanoid.Health <= 0 or not root.Parent then
			return
		end
		-- Toujours au centre de la bande, où qu'il ait passé la ligne
		place(root, humanoid, strip.Position + Vector3.yAxis * strip.Size.Y / 2, FORWARD)
		if sceneBroken then
			return
		end
		Crowd.start(strip.Position)
		blade = HeldBlade.equipCurrent(character)
		skipPrep = false
		prepStartedAt = os.clock()
		PrepScene.play(character, root, blade, function()
			return skipPrep or humanoid.Health <= 0
		end)
		prepStartedAt = nil
		task.wait(cfg.BlackSeconds)
	end)
	if not ready then
		warn(`[LaunchController] préparation interrompue : {tostring(problem)}`)
		prepStartedAt = nil
		sceneBroken = true
	end
	local settled, why = pcall(settle, true)
	if not settled then
		warn(`[LaunchController] jauge impossible : {tostring(why)}`)
		retryAt = os.clock() + FAILED_SECONDS
		giveBack()
	end
	ScreenFade.clear(cfg.FadeSeconds)
end

-- RETOUR : noir, le joueur est reposé dans le hub, dos au couloir, et reprend la main
local function leave()
	local root, humanoid = aliveRoot()
	local strip = pad
	if state ~= "Ready" or not root or not humanoid or not strip or DataController:InTutorial() then
		return
	end
	setState("Moving")
	gaugeSerial += 1
	startAt = nil
	local cfg = Launch.Show.Prep
	SoundController:Play("ui_click")
	hud:Hide()
	ScreenFade.toBlack(cfg.FadeSeconds)
	task.wait(cfg.FadeSeconds + cfg.BlackSeconds)
	if root.Parent then
		local back = strip.Size.Z / 2 + cfg.ExitDistance
		place(root, humanoid, strip.Position + Vector3.new(0, strip.Size.Y / 2, back), -FORWARD)
	end
	settle()
	local camera = Workspace.CurrentCamera
	if camera and root.Parent then
		camera.CFrame = CFrame.lookAt(root.Position + FORWARD * 12 + Vector3.yAxis * 5, root.Position)
	end
	ScreenFade.clear(cfg.FadeSeconds)
end

-- La lame tranche le bambou à cette valeur
local function showGauge(value: number)
	local exceptional = GaugeMath.isExceptional(value, Launch.Gauge)
	hud:ShowResult(value, exceptional)
	if exceptional then
		SoundController:Play("perfect_ding")
	end
end

local function launch()
	local started = startAt
	if state ~= "Ready" or not started then
		return
	end
	if Workspace:GetServerTimeNow() < started + Launch.Gauge.ArmSeconds then
		return -- clic en arrivant sur la bande
	end
	local root, humanoid = aliveRoot()
	if not root or not humanoid then
		return
	end
	setState("Throwing")
	gaugeSerial += 1
	startAt = nil
	-- Ce qu'il voit est ce qu'il a : la valeur de l'image affichée, tranchée tout de suite
	local shownAt = hud:ShownAt() or Workspace:GetServerTimeNow()
	local seen = GaugeMath.read(shownAt - started, Launch.Gauge)
	SoundController:Play("gauge_stop")
	showGauge(seen)
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = CFrame.lookAt(root.Position, root.Position + FORWARD)

	local ok, result = pcall(function()
		return releaseRemote:InvokeServer(shownAt)
	end)
	if not (ok and type(result) == "table" and result.ok and type(result.g) == "number") then
		SoundController:Play("error_buzz")
		settle()
		return
	end

	StandCamera.stop(false) -- la caméra reste en place, le lancer la prend d'ici
	dropBlade() -- le lancer et le saut mettent leur propre lame en main
	LaunchController.Started:Fire()
	-- Le serveur a retenu une autre valeur (appui arrivé trop tard) : la sienne compte
	if math.abs(result.g - seen) > GAUGE_TOLERANCE then
		showGauge(result.g)
	end
	if result.mode == "Sniper" then
		marker:Place(result.limit) -- un EXCEPTIONNEL le repousse ; il reste jusqu'au choix de la proie
	else
		marker:SetVisible(false)
	end
	task.delay(Launch.Show.ResultSeconds, function()
		if state == "Throwing" then
			hud:Hide()
		end
	end)

	-- Quoi qu'il arrive pendant le spectacle, la caméra et les commandes reviennent au joueur
	local played, problem = pcall(function()
		if result.mode == "Sniper" then
			SniperController:Play(result, marker)
		else
			ThrowController:Play(result)
		end
	end)
	if not played then
		warn(`[LaunchController] lancer interrompu : {tostring(problem)}`)
	end
	settle()
	LaunchController.Finished:Fire()
end

local function selectMode(newMode: string)
	if state ~= "Ready" or DataController:InTutorial() then
		return
	end
	if not Launch.Modes[newMode] then
		SoundController:Play("error_buzz")
		UIKit.Toast(Strings.get("Launch.SniperSoon"), "info")
		return
	end
	if newMode ~= mode then
		mode = newMode
		SoundController:Play("mode_switch")
		hud:SetMode(mode)
		refreshMarker()
		task.spawn(runGauge) -- le serveur lie le mode à la jauge
	end
end

function LaunchController:IsActive(): boolean
	return state == "Throwing"
end

-- Du passage de la ligne à la fin du lancer, ou au RETOUR
function LaunchController:IsEngaged(): boolean
	return state ~= "Off"
end

-- Sur la bande, la jauge attend son clic
function LaunchController:IsReady(): boolean
	return state == "Ready" and startAt ~= nil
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
		OnLeave = function()
			task.spawn(leave)
		end,
		-- EN ACHETER des baies : retour au hub, puis la boutique sur les baies
		OnShop = function()
			task.spawn(function()
				if state ~= "Ready" then
					return
				end
				leave()
				if state == "Off" then
					ShopScreen.focus("Berries")
					UIController:Open("Shop")
				end
			end)
		end,
	})
end

function LaunchController:Start()
	local function readMode(settings: any)
		if state == "Off" then
			mode = preferredMode(settings) or mode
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
		if MARKER_KEYS[key] and state == "Ready" then
			refreshMarker()
		end
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		-- Espace est déjà pris par le saut de Roblox (coupé ici) : il arrive « traité »
		local typing = UserInputService:GetFocusedTextBox() ~= nil
		if typing or (processed and input.KeyCode ~= Enum.KeyCode.Space) then
			return
		end
		local started = prepStartedAt
		if started then
			-- Un appui pendant la scène de préparation la passe
			local tap = input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			if (tap or LAUNCH_KEYS[input.KeyCode]) and os.clock() - started > Launch.Show.Prep.SkipAfter then
				skipPrep = true
			end
		elseif LAUNCH_KEYS[input.KeyCode] then
			task.spawn(launch)
		elseif LEAVE_KEYS[input.KeyCode] then
			task.spawn(leave)
		end
	end)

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
		-- Le joueur vient de passer la ligne, ou il n'est plus sur la bande (mort, téléporté)
		local here = onStrip()
		if state == "Off" and os.clock() >= retryAt and (here or crossed()) then
			task.spawn(enter)
		elseif state == "Ready" and not here then
			settle()
		end
	end)
end

return LaunchController
