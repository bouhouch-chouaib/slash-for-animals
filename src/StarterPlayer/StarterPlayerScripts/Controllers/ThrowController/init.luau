--!strict
-- Mode Lancer, côté client (doc 02 §5, doc 07 §B1) : pendant les rouleaux de chance, il arme ; puis le geste, les
-- plans et le vol de sa lame, de plus en plus épiques avec la lame et la jauge (Config/LancerTiers). Bandeaux de biome,
-- REBOND, puis la technique de la lame sur l'animal tiré par le serveur (CinematicController). Tout ce qui compte
-- (distance, palier du lancer, rebond accepté, espèce, dés, mutation, taille) vient du serveur : ici on ne fait que
-- le montrer.
-- Geste et sol : DashController (le même moteur que le décollage Sniper) ; vol : BladeFlight.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Animals = require(ReplicatedStorage.Config.Animals)
local BladeAuras = require(ReplicatedStorage.Config.BladeAuras)
local DashConfig = require(ReplicatedStorage.Config.DashConfig)
local Impacts = require(ReplicatedStorage.Config.Impacts)
local LancerPoses = require(ReplicatedStorage.Config.LancerPoses)
local LancerTiers = require(ReplicatedStorage.Config.LancerTiers)
local Launch = require(ReplicatedStorage.Config.Launch)
local Provisional = require(ReplicatedStorage.Config.Provisional)
local Theme = require(ReplicatedStorage.Config.Theme)
local Zones = require(ReplicatedStorage.Config.Zones)
local Blocks = require(ReplicatedStorage.Shared.Blocks)
local CurrentBlade = require(ReplicatedStorage.Shared.CurrentBlade)
local Net = require(ReplicatedStorage.Shared.Net)
local ProvisionalAnimal = require(ReplicatedStorage.Shared.ProvisionalAnimal)
local Strings = require(ReplicatedStorage.Shared.Strings)
local AmbientController = require(script.Parent.AmbientController)
local CameraShake = require(script.Parent.CameraShake)
local CatchController = require(script.Parent.CatchController)
local Homecoming = require(script.Parent.Homecoming)
local CinematicController = require(script.Parent.CinematicController)
local DashController = require(script.Parent.DashController)
local GiftField = require(script.Parent.GiftController.Field)
local LightingController = require(script.Parent.LightingController)
local SoundController = require(script.Parent.SoundController)
local Impact = require(script.Parent.CinematicController.ThrowScene.Impact)
local HeldBlade = require(script.Parent.TrainingController.Blade)
local BladeFlight = require(script.BladeFlight)
local Fx = require(script.Fx)
local ThrowHud = require(script.ThrowHud)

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
local AHEAD = -Vector3.zAxis -- vers le couloir
local STANCE_SECONDS = 0.4 -- il arme, au début des rouleaux
local LEAVE_FOV = 12 -- le champ s'ouvre d'autant quand la lame s'arrache (degrés)
local LAND_DELAY = 0.5 -- s'il a lancé en l'air, il retombe ce temps après que la caméra l'a quitté (s)

local ThrowController = {}

local hud: ThrowHud.Hud
local resolveRemote: RemoteFunction
local finishedRemote: RemoteEvent

-- Joue tout le lancer annoncé par le serveur (réponse de ReleaseGauge) et ne rend la main qu'à
-- la fin.
function ThrowController:Play(release: any)
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local camera = Workspace.CurrentCamera
	local impact, flightTime, windup = release.impact, tonumber(release.flightTime), tonumber(release.windup)
	if not (character and root and root:IsA("BasePart") and humanoid and camera) then
		finishedRemote:FireServer() -- rien à montrer : le serveur conclut seul
		return
	end
	if not (typeof(impact) == "Vector3" and flightTime and windup) then
		finishedRemote:FireServer()
		return
	end
	local held = HeldBlade.equipCurrent(character)
	if not held then
		finishedRemote:FireServer() -- sans main droite, pas de lancer à montrer
		return
	end
	local show, throw = Launch.Show, Launch.Throw
	local tier = LancerTiers.get(release.tier)
	local first = release.first == true -- toute première capture : plus courte, PASSER dès le lancer (Cinematic.First)
	local skipped = false
	local offered = type(release.rebound) == "table" and release.rebound.offered == true
	local window = if offered then tonumber(release.rebound.window) or Launch.Rebound.Window else 0
	local bladeId = CurrentBlade.get(localPlayer).Id
	local edge = BladeAuras.Edges[bladeId]
	local tint = Color3.fromHex(if edge then edge.Colors[1] else DashConfig.DefaultTint)
	local startCamera, startFov = camera.CFrame, camera.FieldOfView

	local rock: Model? = nil
	local animalModel: Model? = nil
	local inputConnection: RBXScriptConnection? = nil
	local finishScene: (() -> ())? = nil
	local prize: any = nil -- la prise, à présenter une fois la caméra revenue
	local parcel: any = nil -- cadeau de Noël décroché par la lame
	local calmAir: ((number?) -> ())? = nil -- arrête le fond sonore en cours
	local dash: DashController.Handle? = nil
	local flight: BladeFlight.BladeFlight? = nil
	local frames: Impact.Impact? = nil -- image d'impact du départ

	AmbientController:KeepClear(impact)
	-- Les dés roulent tout de suite ; leur total reste en haut jusqu'à l'impact
	local diceHandle = CinematicController:ShowDice(release.dice)

	if first then
		CinematicController:OfferSkip(function()
			skipped = true
		end)
	end

	-- Change le fond sonore (nil : plus rien)
	local function air(name: string?)
		if calmAir then
			calmAir()
		end
		calmAir = if name then SoundController:Loop(name) else nil
	end

	local function cleanup()
		if first then
			CinematicController:OfferSkip(nil)
		end
		air(nil)
		AmbientController:KeepClear(nil)
		if finishScene then
			finishScene()
		end
		if diceHandle then
			diceHandle:Destroy()
		end
		if flight then
			flight:Destroy()
		end
		if frames then
			frames:Destroy()
		end
		if dash then
			dash:Destroy()
		end
		held:Destroy()
		if inputConnection then
			inputConnection:Disconnect()
		end
		if rock then
			rock:Destroy()
		end
		if animalModel then
			animalModel:Destroy()
		end
		CameraShake.clear()
		LightingController:SetMood(nil, 0)
		camera.FieldOfView = startFov
		hud:Hide()
	end

	-- Mort ou perso retiré en plein lancer : on arrête le spectacle, cleanup rend la caméra
	local function fallen(): boolean
		return not root.Parent or not character.Parent or humanoid.Health <= 0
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

	-- D'où la lame fond sur l'animal posé en `spot`, en venant de `from`
	local function gateOf(spot: Vector3, from: Vector3): Vector3
		local gate = LancerTiers.Gate
		return spot + Vector3.new(0, gate.Height, math.min(gate.Back, (from.Z - spot.Z) * gate.MaxShare))
	end

	local ok, problem = pcall(function()
		-- Il arme pendant les rouleaux, puis le geste du palier ; tout finit quand la lame part
		local stage = table.clone(tier.Stage)
		stage.Windup = windup
		stage.Poses = table.clone(stage.Poses)
		table.insert(stage.Poses, 1, { At = windup, Pose = tier.Hold, Seconds = STANCE_SECONDS })
		local hand = character:FindFirstChild("RightHand") :: BasePart
		local bladeRoot = (character:FindFirstChild("TrainingBlade") :: Model).PrimaryPart :: BasePart
		local taken = DashController.begin(character, root, humanoid, stage, AHEAD, true, {
			BladeId = bladeId,
			Root = bladeRoot,
			Tip = (held:TipPosition() - held:GripCFrame().Position).Magnitude,
			Offset = hand.CFrame:ToObjectSpace(held:HandCFrame()),
			Dual = held:IsPair(),
			Poses = LancerPoses,
		})
		dash = taken
		-- Les biomes traversés défilent, puis celui d'arrivée ferme la marche
		local arrived = false
		local crossed = 1 -- dernier biome annoncé
		local function arrive(zoneId: any)
			if not arrived and Zones.ById[zoneId] then
				arrived = true
				hud:Banner(zoneId)
			end
		end
		local fly = BladeFlight.new({
			Camera = camera,
			Gui = hud.Gui,
			Character = character,
			Held = held,
			BladeId = bladeId,
			Tint = tint,
			Tier = tier,
			OnZone = function(index: number)
				if not arrived then
					crossed = index
					hud:Banner(Zones.List[index].Id)
				end
			end,
		})
		flight = fly
		hud.Gui.Enabled = true
		local shot = DashController.Camera.new(stage, startCamera, startFov, AHEAD, taken.Anchor)
		local style = tier.Flight
		local freeze = style.Freeze
		local plates = if freeze > 0 then Impact.new(camera, hud.Gui, bladeId) else nil
		frames = plates
		local actors: { Impact.Actor } = { { Model = character } }
		for _, name in { "TrainingBlade", "TrainingBladeL" } do
			local weapon = character:FindFirstChild(name)
			if weapon then
				table.insert(actors, { Model = weapon, Blade = true })
			end
		end

		-- Les plans du geste. `more` : champ en plus
		local function film(elapsed: number, more: number)
			local frame, fov = shot:Windup(elapsed)
			if plates then
				frame *= CFrame.Angles(0, 0, plates.Roll)
				fov *= plates.Zoom
			end
			camera.CFrame = frame * CameraShake.offset()
			camera.FieldOfView = fov + more
		end
		fly:Charge(windup)
		local startedAt = os.clock()
		local ready = false
		while os.clock() - startedAt < windup and not skipped do
			RunService.RenderStepped:Wait()
			if fallen() then
				return
			end
			local elapsed = os.clock() - startedAt
			film(elapsed, 0)
			if plates and not ready and elapsed >= windup - Impacts.ReadyBefore then
				ready = true
				plates:Ready("Loose", actors, hand.Position)
			end
		end

		-- La lame quitte la main : image d'impact aux grands paliers, puis elle s'arrache
		local from = held:HandCFrame().Position
		local rockSpot = impact + Vector3.new(0, 0, show.Rebound.RockBefore)
		local rockTop = rockSpot
		if offered then
			-- REBOND : la lame heurte un rocher juste avant le point de chute, le temps ralentit
			local rockModel =
				Blocks.build("ReboundRock", Provisional.Rock, CFrame.new(rockSpot), { CanCollide = false })
			rockModel.Parent = Workspace
			rock = rockModel
			rockTop = rockSpot + Vector3.new(0, tonumber(rockModel:GetAttribute("Height")) or 3, 0)
		end
		fly:Throw(if offered then rockTop else gateOf(impact, from), impact.Y)
		local thrownAt = os.clock()
		if plates then
			plates:Play("Loose", actors, from)
			while os.clock() - thrownAt < freeze do
				RunService.RenderStepped:Wait()
				fly:Creep((os.clock() - thrownAt) / freeze)
				film(windup, 0)
				plates:Step()
			end
			plates:Cut()
		end
		taken:Release(AHEAD)
		fly:Unleash()
		if tier.Burst then
			SoundController:Play(tier.Burst.Name, nil, tier.Burst.Speed)
		end
		air("throw_flight")
		SoundController:Play("flight_rise", nil, nil, flightTime - freeze) -- coupé net à l'arrivée
		local landing = tier.Land
		if landing then
			task.delay(style.Stay + LAND_DELAY, function()
				taken:To(landing, 0.3)
			end)
		end

		local result: any = nil
		local resolved = false
		local animalHeight = 2
		local animal: Animals.Animal? = nil
		local over = false -- le lancer est fini : une réponse en retard ne crée plus rien

		-- L'animal touché apparaît au point de chute dès que le serveur l'a tiré
		local function spawnAnimal()
			local info = if result and not over then Animals.ById[tostring(result.animal.id)] else nil
			if not info then
				return
			end
			animal = info
			animalHeight = ProvisionalAnimal.height(info.Id, "Normal")
			local spot = result.impact :: Vector3
			AmbientController:KeepClear(spot) -- après un REBOND, il est plus loin
			-- Tourné vers la base (+Z), d'où vient la lame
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
		if not offered then
			-- Le résultat est demandé un peu avant l'arrivée, pour que l'animal soit là à temps
			local askAt = os.clock() + math.max(flightTime - freeze - throw.ResolveLead, 0)
			task.spawn(function()
				while os.clock() < askAt and not skipped do
					task.wait()
				end
				result = resolve(false)
				spawnAnimal()
				resolved = true
			end)
		end

		-- Le vol : la caméra reste un instant sur lui, puis suit la lame, plan par plan
		local seconds = math.max(flightTime - freeze, 0.1)
		local flownAt = os.clock()
		while true do
			local dt = RunService.RenderStepped:Wait()
			if fallen() then
				over = true
				return
			end
			local t = math.min(os.clock() - flownAt, seconds)
			local leaving = if t < style.Stay then t / style.Stay else nil
			fly:Fly((t / seconds) ^ style.Power, dt, leaving)
			if leaving then
				film(windup, LEAVE_FOV * (1 - (1 - leaving) ^ 3))
			end
			-- Un peu avant l'arrivée, mais jamais avant le biome qui précède
			local destination = Zones.ById[release.zoneId]
			local near = destination ~= nil and crossed >= destination.Index - 1
			if t >= seconds or (near and seconds - t <= show.Banner.LeadSeconds) then
				arrive(release.zoneId)
			end
			if t >= seconds or skipped then
				break
			end
		end

		-- La lame fait du surplace (attente d'une réponse ou du bouton REBOND)
		local function hover(at: () -> Vector3, timeScale: number, done: () -> boolean)
			while not done() do
				fly:Place(at(), RunService.RenderStepped:Wait(), timeScale)
			end
		end
		if offered then
			Fx.burst(rockTop, Color3.fromHex(Theme.Colors.WarmWhite), 8, 0.35)
			CameraShake.shake(0.6, 0.3)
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
				Fx.burst(fly:Position(), Color3.fromHex(Theme.Colors.Energy), 10, 0.4)
			end
			task.spawn(function()
				result = resolve(pressed)
				spawnAnimal()
				resolved = true
			end)
		end
		local waiting = fly:Position()
		hover(
			function()
				return waiting
			end,
			if offered then show.Rebound.SlowMo else 1,
			function()
				return resolved
			end
		)
		if not result then
			return
		end

		local spot = result.impact :: Vector3
		local goal = gateOf(spot, fly:Position())
		if result.rebound == true and waiting.Z - spot.Z > LancerTiers.Gate.Back then
			-- REBOND réussi : elle repart plus loin
			air("throw_flight")
			local leapAt = os.clock()
			local leap = Launch.Rebound.FlightSeconds
			arrived = false
			while os.clock() - leapAt < leap do
				local dt = RunService.RenderStepped:Wait()
				local s = math.min((os.clock() - leapAt) / leap, 1)
				if s >= 0.5 then
					arrive(result.zoneId)
				end
				fly:Place(waiting:Lerp(goal, s) + Vector3.new(0, 4 * show.Rebound.Arc * s * (1 - s), 0), dt, 1)
			end
		end
		local caught = animal
		local model = animalModel
		if not caught or not model or fallen() then
			return
		end

		-- L'arrivée : la technique de la lame, jusqu'à l'explosion et à la présentation de la prise
		air(nil)
		fly:Land()
		hud:Hide()
		if rock then
			rock:Destroy()
			rock = nil
		end
		prize = result.result
		parcel = result.gift
		finishScene = CinematicController:Play({
			Result = result.result,
			DiceHandle = diceHandle,
			Luck = release.dice,
			First = first,
			Skipped = skipped,
			Blade = bladeId,
			Animal = caught,
			Model = model,
			Spot = spot,
			Height = animalHeight,
			Toward = Vector3.zAxis, -- la caméra vient de la base
			Fov = startFov,
			Attacker = CinematicController.Attacker.thrown(held, fly:Position()),
			Character = character,
			OnLight = function(lightSeconds: number?)
				LightingController:SetMood(nil, lightSeconds or 0)
			end,
		})

		taken:Destroy()
	end)

	-- Retour devant sa base, l'animal dans les mains, quoi qu'il se soit passé ; toast de capture (doc 07 §D)
	Homecoming.play(root, prize ~= nil, cleanup)
	CatchController:Present(prize)
	if parcel then
		-- La lame a aussi décroché un cadeau de Noël : il s'ouvre dans un instant (GiftController)
		local gone = GiftField.take(parcel.key)
		if gone then
			gone.Model:Destroy()
		end
		UIKit.Toast(Strings.get("Gift.Thrown"), "success")
		GiftField.Caught:Fire(parcel)
	end
	if not ok then
		error(problem, 0)
	end
end

function ThrowController:Init()
	resolveRemote = Net.func("ResolveThrow")
	finishedRemote = Net.event("CaptureFinished")
	hud = ThrowHud.new()
end

return ThrowController
