--!strict
-- Mode Lancer, côté client (doc 02 §5, doc 07 §B1) : geste de lancer, lame qui tournoie au-dessus
-- du couloir avec la caméra qui la suit, bandeaux de biome, REBOND, impact sur l'animal tiré par
-- le serveur. Tout ce qui compte (distance, rebond accepté, espèce, dés, mutation, taille,
-- palier) vient du serveur : ici on ne fait que le montrer.
-- Les dés roulent pendant l'élan ; à l'impact, CinematicController joue l'attaque de la lame.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Animals = require(ReplicatedStorage.Config.Animals)
local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local Launch = require(ReplicatedStorage.Config.Launch)
local Provisional = require(ReplicatedStorage.Config.Provisional)
local Theme = require(ReplicatedStorage.Config.Theme)
local Zones = require(ReplicatedStorage.Config.Zones)
local Blocks = require(ReplicatedStorage.Shared.Blocks)
local Net = require(ReplicatedStorage.Shared.Net)
local ProvisionalAnimal = require(ReplicatedStorage.Shared.ProvisionalAnimal)
local AmbientController = require(script.Parent.AmbientController)
local CatchController = require(script.Parent.CatchController)
local CinematicController = require(script.Parent.CinematicController)
local SoundController = require(script.Parent.SoundController)
local HeldBlade = require(script.Parent.TrainingController.Blade)
local Fx = require(script.Fx)
local Projectile = require(script.Projectile)
local ThrowHud = require(script.ThrowHud)
local ThrowPose = require(script.ThrowPose)

local localPlayer = Players.LocalPlayer
local UIKit = require(localPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

local REBOUND_KEYS = {
	[Enum.KeyCode.Space] = true,
	[Enum.KeyCode.E] = true,
	[Enum.KeyCode.ButtonA] = true,
	[Enum.KeyCode.ButtonX] = true,
}
local RESOLVE_RETRY_SECONDS = 0.35
local RESOLVE_WAIT_SECONDS = 4 -- au-delà, on abandonne le spectacle (le serveur conclut seul)
local HAND_FALLBACK = Vector3.new(1, 1, -1) -- départ de la lame si la main est introuvable
local BURST_COUNT = 14

local ThrowController = {}

local hud: ThrowHud.Hud
local resolveRemote: RemoteFunction

-- Joue tout le lancer annoncé par le serveur (réponse de ReleaseGauge) et ne rend la main qu'à
-- la fin.
function ThrowController:Play(release: any)
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local camera = Workspace.CurrentCamera
	local impact, flightTime, windup = release.impact, tonumber(release.flightTime), tonumber(release.windup)
	if not (character and root and root:IsA("BasePart") and camera) then
		return
	end
	if not (typeof(impact) == "Vector3" and flightTime and windup) then
		return
	end
	local show, throw = Launch.Show, Launch.Throw
	local offered = type(release.rebound) == "table" and release.rebound.offered == true
	local window = if offered then tonumber(release.rebound.window) or Launch.Rebound.Window else 0

	local projectile: Projectile.Projectile? = nil
	local rock: Model? = nil
	local animalModel: Model? = nil
	local inputConnection: RBXScriptConnection? = nil
	local pose = ThrowPose.play(character, math.max(windup - throw.ThrowSeconds, 0), throw.ThrowSeconds)
	local held = HeldBlade.equipCurrent(character)
	AmbientController:KeepClear(impact)
	-- Les dés roulent tout de suite, pendant l'élan ; leur total reste en haut jusqu'à la fin
	local diceHandle = CinematicController:ShowDice(release.dice)
	local finishScene: (() -> ())? = nil
	local prize: any = nil -- la prise, à présenter une fois la caméra revenue
	local calmAir: ((number?) -> ())? = nil -- arrête le fond sonore en cours

	-- Change le fond sonore (nil : plus rien)
	local function air(name: string?)
		if calmAir then
			calmAir()
		end
		calmAir = if name then SoundController:Loop(name) else nil
	end

	local function cleanup()
		air(nil)
		AmbientController:KeepClear(nil)
		if finishScene then
			finishScene()
		end
		if diceHandle then
			diceHandle:Destroy()
		end
		if pose then
			pose:Destroy()
		end
		if held then
			held:Destroy()
		end
		if inputConnection then
			inputConnection:Disconnect()
		end
		if projectile then
			projectile:Destroy()
		end
		if rock then
			rock:Destroy()
		end
		if animalModel then
			animalModel:Destroy()
		end
		hud:Hide()
	end

	-- Demande le résultat au serveur ; « trop tôt » = la lame vole encore pour lui, on réessaie
	local function resolve(wantsRebound: boolean): any
		local deadline = os.clock() + RESOLVE_WAIT_SECONDS
		while os.clock() < deadline do
			local ok, result = pcall(function()
				return resolveRemote:InvokeServer({ rebound = wantsRebound })
			end)
			if ok and type(result) == "table" then
				if result.ok and typeof(result.impact) == "Vector3" and type(result.animal) == "table" then
					return result
				elseif result.reason ~= "TooEarly" then
					return nil
				end
			end
			task.wait(RESOLVE_RETRY_SECONDS)
		end
		return nil
	end

	local ok, problem = pcall(function()
		-- Élan : la valeur de jauge reste affichée, le bras s'arme puis part
		task.wait(windup)
		local hand = character:FindFirstChild("RightHand")
		local from = if hand and hand:IsA("BasePart")
			then hand.Position
			else root.CFrame:PointToWorldSpace(HAND_FALLBACK)
		if held then
			held:Destroy()
			held = nil
		end
		SoundController:Play("throw_whoosh")
		air("throw_flight")
		SoundController:Play("flight_rise", nil, nil, flightTime) -- coupé net à l'arrivée

		local blade = Projectile.new(from)
		projectile = blade
		local spin = 0
		local spinRate = show.SpinPerSecond * math.pi * 2
		local follow = show.FollowCamera
		local startCamera = camera.CFrame
		local flightStart = os.clock()
		local lastZone = 1
		local sinceLine = 0

		-- Une image de vol : place la lame, fait suivre la caméra, annonce les biomes traversés
		local function frame(position: Vector3, dt: number, timeScale: number, lines: boolean)
			spin += dt * spinRate * timeScale
			blade:Place(position, spin)
			local blend = math.clamp((os.clock() - flightStart) / follow.BlendSeconds, 0, 1)
			blend = blend * blend * (3 - 2 * blend)
			local eye = position + Vector3.new(0, follow.Height, follow.Back)
			local goal = CFrame.lookAt(eye, position + Vector3.new(0, 0, -follow.LookAhead))
			camera.CFrame = startCamera:Lerp(goal, blend)

			local zoneIndex = math.clamp(math.floor(-position.Z / Zones.Layout.ZoneLength) + 1, 1, #Zones.List)
			if zoneIndex > lastZone then
				lastZone = zoneIndex
				hud:Banner(Zones.List[zoneIndex].Id)
			end
			if lines then
				sinceLine += dt
				if sinceLine >= show.SpeedLines.EverySeconds then
					sinceLine = 0
					hud:SpeedLine()
				end
			end
		end

		-- Vol en cloche de `a` à `b` ; `stop` peut l'interrompre (retourne vrai si interrompu)
		local function fly(a: Vector3, b: Vector3, seconds: number, arc: number, timeScale: number, lines: boolean)
			local started = os.clock()
			while true do
				local dt = RunService.RenderStepped:Wait()
				local s = math.min((os.clock() - started) / math.max(seconds, 0.01), 1)
				frame(a:Lerp(b, s) + Vector3.new(0, 4 * arc * s * (1 - s), 0), dt, timeScale, lines)
				if s >= 1 then
					return
				end
			end
		end

		-- La lame fait du surplace en tournant (attente d'une réponse ou du bouton REBOND)
		local function hover(at: () -> Vector3, timeScale: number, done: () -> boolean)
			while not done() do
				local dt = RunService.RenderStepped:Wait()
				frame(at(), dt, timeScale, false)
			end
		end

		local laneLength = Zones.Layout.ZoneLength * Zones.lastPlayableIndex()
		local arc = show.Arc.Min + (show.Arc.Max - show.Arc.Min) * math.clamp(-impact.Z / laneLength, 0, 1)

		local result: any = nil
		local resolved = false
		local animalHeight = 2
		local animal: Animals.Animal? = nil

		-- L'animal touché apparaît au point de chute dès que le serveur l'a tiré
		local function spawnAnimal()
			local info = if result then Animals.ById[tostring(result.animal.id)] else nil
			if not info then
				return
			end
			animal = info
			animalHeight = ProvisionalAnimal.height(info.Id, "Normal")
			local spot = result.impact :: Vector3
			AmbientController:KeepClear(spot) -- après un REBOND, il est plus loin
			-- Tourné vers la base (+Z), d'où vient la caméra
			local model = ProvisionalAnimal.build(
				"CaughtAnimal",
				info.Id,
				nil,
				"Normal",
				CFrame.lookAt(spot, spot + Vector3.zAxis)
			)
			model.Parent = Workspace
			animalModel = model
			Fx.pop(model, show.Reveal.PopSeconds, true)
		end

		if offered then
			-- REBOND : la lame heurte un rocher juste avant le point de chute, le temps ralentit
			local rockSpot = impact + Vector3.new(0, 0, show.Rebound.RockBefore)
			local rockModel =
				Blocks.build("ReboundRock", Provisional.Rock, CFrame.new(rockSpot), { CanCollide = false })
			rockModel.Parent = Workspace
			rock = rockModel
			local rockTop = rockSpot + Vector3.new(0, tonumber(rockModel:GetAttribute("Height")) or 3, 0)

			fly(from, rockTop, flightTime, arc, 1, true)
			Fx.burst(rockTop, Color3.fromHex(Theme.Colors.WarmWhite), 8, 0.35)

			air("focus_drone") -- le temps est suspendu
			SoundController:Play("focus_heart")
			local pressed = false
			local closesAt = os.clock() + window
			hud:ShowRebound(window, function()
				pressed = true
			end)
			inputConnection = UserInputService.InputBegan:Connect(function(input: InputObject)
				if REBOUND_KEYS[input.KeyCode] then
					pressed = true
				end
			end)
			local hop = rockTop + Vector3.new(0, show.Rebound.HopHeight, 0)
			local hopStart = os.clock()
			hover(
				function()
					-- La lame monte lentement au-dessus du rocher pendant la fenêtre
					local a = math.clamp((os.clock() - hopStart) / window, 0, 1)
					return rockTop:Lerp(hop, 1 - (1 - a) * (1 - a))
				end,
				show.Rebound.SlowMo,
				function()
					return pressed or os.clock() >= closesAt
				end
			)
			if inputConnection then
				inputConnection:Disconnect()
				inputConnection = nil
			end
			hud:HideRebound(pressed)
			if pressed then
				SoundController:Play("rebound_hit")
				Fx.burst(blade:Position(), Color3.fromHex(Theme.Colors.Energy), 10, 0.4)
			end

			local current = blade:Position()
			task.spawn(function()
				result = resolve(pressed)
				resolved = true
			end)
			hover(
				function()
					return current
				end,
				show.Rebound.SlowMo,
				function()
					return resolved
				end
			)
			if not result then
				return
			end
			spawnAnimal()
			air("throw_flight")
			local target = (result.impact :: Vector3) + Vector3.new(0, animalHeight * 0.5, 0)
			if result.rebound == true then
				fly(current, target, Launch.Rebound.FlightSeconds, show.Rebound.Arc, 1, true)
			else
				fly(current, target, show.Rebound.DropSeconds, 0, 1, false)
			end
		else
			-- Le résultat est demandé un peu avant l'impact, pour que l'animal soit là à temps
			task.delay(math.max(flightTime - throw.ResolveLead, 0), function()
				result = resolve(false)
				resolved = true
				if result then
					spawnAnimal()
				end
			end)
			local target = impact + Vector3.new(0, 1.2, 0)
			fly(from, target, flightTime, arc, 1, true)
			hover(
				function()
					return target
				end,
				1,
				function()
					return resolved
				end
			)
			if not result then
				return
			end
		end

		-- Impact : éclat de cubes, puis la lame exécute seule le palier d'attaque décidé par le
		-- serveur (doc 02 §8), jusqu'au coup final et à la présentation de la prise
		local spot = result.impact :: Vector3
		local caught = animal
		local model = animalModel
		if not caught or not model then
			return
		end
		air(nil)
		SoundController:Play("blade_impact")
		Fx.burst(
			spot + Vector3.new(0, animalHeight * 0.5, 0),
			Color3.fromHex(Theme.Rarity[caught.Rarity]),
			BURST_COUNT,
			0.5
		)
		prize = result.result
		finishScene = CinematicController:Play({
			Result = result.result,
			DiceHandle = diceHandle,
			Blade = if type(release.dice) == "table" then release.dice.blade else nil,
			Animal = caught,
			Model = model,
			Spot = spot,
			Height = animalHeight,
			Toward = Vector3.zAxis, -- la caméra vient de la base
			Attacker = CinematicController.Attacker.blade(blade),
			Character = character,
		})

		-- Retour : la caméra revient au joueur sur la plateforme (doc 07 §D)
		UIKit.tween(
			camera,
			Cinematic.Return.Seconds,
			{ CFrame = startCamera },
			Enum.EasingStyle.Sine,
			Enum.EasingDirection.InOut
		)
		task.wait(Cinematic.Return.Seconds)
	end)

	cleanup()
	-- L'animal apparaît à côté du joueur et le suit ; toast de capture (doc 07 §D)
	CatchController:Present(prize)
	if not ok then
		error(problem, 0)
	end
end

function ThrowController:Init()
	resolveRemote = Net.func("ResolveThrow")
	hud = ThrowHud.new()
end

return ThrowController
