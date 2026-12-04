--!strict
-- Mode Sniper, côté client (doc 02 §6, doc 07 §B2) : saut au-dessus du couloir, passage en
-- 1re personne, ralenti de 7 s pour choisir un des 7 animaux (réticule, aimant de visée sur
-- mobile et manette), verrouillage, puis retour au plot.
-- Tout ce qui compte vient du serveur : le point d'arrivée, le point de vue, les 7 animaux,
-- et l'animal retenu (celui choisi, ou un au hasard à la fin du chrono). Ici on ne fait que
-- le montrer. Les dés et l'attaque aérienne arrivent à l'étape 6 : pour l'instant le joueur
-- fond sur l'animal, qui est seulement présenté.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Launch = require(ReplicatedStorage.Config.Launch)
local Theme = require(ReplicatedStorage.Config.Theme)
local Zones = require(ReplicatedStorage.Config.Zones)
local Net = require(ReplicatedStorage.Shared.Net)
local SniperMath = require(ReplicatedStorage.Shared.SniperMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local AmbientController = require(script.Parent.AmbientController)
local SoundController = require(script.Parent.SoundController)
local CatchTag = require(script.Parent.ThrowController.CatchTag)
local Fx = require(script.Parent.ThrowController.Fx)
local FlightHud = require(script.Parent.ThrowController.ThrowHud)
local Prey = require(script.Prey)
local SniperHud = require(script.SniperHud)

local localPlayer = Players.LocalPlayer
local UIKit = require(localPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

local LOCK_KEYS = { [Enum.KeyCode.ButtonA] = true, [Enum.KeyCode.ButtonR2] = true }
local SELECT_RETRY_SECONDS = 0.3
local SELECT_WAIT_SECONDS = 4 -- au-delà, on abandonne le spectacle (le serveur conclut seul)
local GIVE_UP_SECONDS = 14 -- spectacle interrompu : on attend au plus ça que le serveur conclue
local STICK_DEADZONE = 0.2
local BODY_STEP = "SniperBodyHidden" -- nom de l'étape de rendu qui garde le corps caché
local BURST_COUNT = 14
local EFFECT_NAME = "SniperFocus"

local SniperController = {}

local hud: SniperHud.Hud
local flightHud: FlightHud.Hud
local selectRemote: RemoteFunction
local finishedRemote: RemoteEvent

local function toVec(v: Vector3): SniperMath.Vec
	return { x = v.X, y = v.Y, z = v.Z }
end

local function toVector(v: SniperMath.Vec): Vector3
	return Vector3.new(v.x, v.y, v.z)
end

local function smooth(t: number): number
	local a = math.clamp(t, 0, 1)
	return a * a * (3 - 2 * a)
end

-- Cache ou montre le perso pour son propre joueur (1re personne)
local function setBodyHidden(character: Model, hidden: boolean)
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") or part:IsA("Decal") then
			part.LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end

-- Joue tout le saut annoncé par le serveur (réponse de ReleaseGauge en mode Sniper) et ne rend
-- la main qu'à la fin, le joueur revenu à son plot. `onTakeoff` : au décollage (la jauge peut
-- disparaître).
function SniperController:Play(release: any, onTakeoff: (() -> ())?)
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local camera = Workspace.CurrentCamera
	if not (character and root and root:IsA("BasePart") and humanoid and camera) then
		return
	end
	local view = release.view
	local flightTime, windup = tonumber(release.flightTime), tonumber(release.windup)
	if
		not (
			type(view) == "table"
			and typeof(view.from) == "Vector3"
			and typeof(view.to) == "Vector3"
			and typeof(view.look) == "Vector3"
			and typeof(release.landing) == "Vector3"
			and type(release.animals) == "table"
			and flightTime
			and windup
		)
	then
		return
	end
	local sniper, show = Launch.Sniper, Launch.SniperShow
	local slowMo = if type(release.slowMo) == "table" then release.slowMo else {}
	local focusSeconds = tonumber(slowMo.duration) or sniper.SlowMoDuration
	local hideBody = false -- 1re personne : le corps est recaché à chaque image tant que c'est vrai
	local timeScale = tonumber(slowMo.timeScale) or sniper.TimeScale
	local focusView: SniperMath.View = { from = toVec(view.from), to = toVec(view.to), look = toVec(view.look) }
	local look: Vector3 = view.look
	local landing: Vector3 = release.landing

	local baseFov = camera.FieldOfView
	local start = root.Position
	local eyeDrop = Vector3.new(0, show.EyeHeight, 0)
	local apex = (view.from :: Vector3) - eyeDrop -- la racine du perso est sous ses yeux
	local flat = Vector3.new(landing.X - start.X, 0, landing.Z - start.Z)
	local dir = if flat.Magnitude > 0.01 then flat.Unit else -Vector3.zAxis
	local standHeight = humanoid.HipHeight + root.Size.Y / 2

	local pack: Prey.Pack? = nil
	local connections: { RBXScriptConnection } = {}
	local effect: ColorCorrectionEffect? = nil
	local resolved = false -- le serveur a conclu (animal retenu)
	local mouseIcon = UserInputService.MouseIconEnabled
	local touchControls = GuiService.TouchControlsEnabled

	local function tweenFov(fov: number, seconds: number)
		UIKit.tween(camera, seconds, { FieldOfView = fov })
	end

	-- Demande au serveur de retenir cet animal (nil : au hasard). « Trop tôt » : on réessaie.
	local function choose(uid: number?, waitSeconds: number): any
		local deadline = os.clock() + waitSeconds
		while os.clock() < deadline do
			local ok, result = pcall(function()
				return selectRemote:InvokeServer(uid)
			end)
			if ok and type(result) == "table" then
				if result.ok and type(result.uid) == "number" then
					return result
				elseif result.reason ~= "TooEarly" then
					return nil
				end
			end
			task.wait(SELECT_RETRY_SECONDS)
		end
		return nil
	end

	local function stopInput()
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
	end

	local function cleanup()
		stopInput()
		UserInputService.MouseIconEnabled = mouseIcon
		GuiService.TouchControlsEnabled = touchControls
		if effect then
			effect:Destroy()
			effect = nil
		end
		hud:Hide()
		flightHud:Hide()
		if pack then
			pack:Destroy()
			pack = nil
		end
		AmbientController:SetVisible(true)
		camera.FieldOfView = baseFov
		hideBody = false
		RunService:UnbindFromRenderStep(BODY_STEP)
		if character.Parent then
			setBodyHidden(character, false)
		end
		if root.Parent then
			root.Anchored = false
		end
	end

	local ok, problem = pcall(function()
		-- Les 7 animaux sont là dès l'élan ; ceux d'ambiance s'effacent pour ne pas tromper
		AmbientController:SetVisible(false)
		local prey = Prey.new(release.animals, view.from)
		if not prey then
			return
		end
		pack = prey

		-- Élan : la valeur de jauge reste affichée, puis le champ s'ouvre
		task.wait(math.max(windup - show.FovSeconds, 0))
		tweenFov(show.FlightFov, show.FovSeconds)
		task.wait(math.min(show.FovSeconds, windup))
		if onTakeoff then
			onTakeoff()
		end
		SoundController:Play("jump_charge_release")
		Fx.burst(start - Vector3.new(0, standHeight, 0), Color3.fromHex(Theme.Colors.WarmWhite), 10, 0.45)

		-- Saut : le perso est déplacé à la main, image par image
		root.Anchored = true
		root.AssemblyLinearVelocity = Vector3.zero
		local chase = show.ChaseCamera
		local startCamera = camera.CFrame
		local flightStart = os.clock()
		local lastZone = 1
		local sinceLine = 0
		local facing = CFrame.lookAt(Vector3.zero, dir)
		while true do
			local dt = RunService.RenderStepped:Wait()
			local s = math.min((os.clock() - flightStart) / math.max(flightTime, 0.01), 1)
			local position = toVector(SniperMath.jump(toVec(start), toVec(apex), s, show.Bump))
			local flip = smooth((s - show.Flip.From) / (show.Flip.To - show.Flip.From)) * math.pi * 2
			root.CFrame = CFrame.new(position) * facing * CFrame.Angles(-flip, 0, 0)

			local eye = position - dir * chase.Back + Vector3.new(0, chase.Height, 0)
			local roll = math.rad(chase.Roll) * math.sin(s * math.pi)
			local goal = CFrame.lookAt(eye, position + dir * chase.LookAhead) * CFrame.Angles(0, 0, roll)
			-- La caméra part avec le joueur dès la première image (elle garde son recul de départ),
			-- puis glisse vers son cadrage de poursuite
			local carried = startCamera + (position - start)
			camera.CFrame =
				carried:Lerp(goal, smooth((os.clock() - flightStart) / Launch.Show.FollowCamera.BlendSeconds))

			local zoneIndex = math.clamp(math.floor(-position.Z / Zones.Layout.ZoneLength) + 1, 1, #Zones.List)
			if zoneIndex > lastZone then
				lastZone = zoneIndex
				flightHud:Banner(Zones.List[zoneIndex].Id)
			end
			sinceLine += dt
			if sinceLine >= Launch.Show.SpeedLines.EverySeconds then
				sinceLine = 0
				flightHud:SpeedLine()
			end
			if s >= 1 then
				break
			end
		end

		-- Mode concentration : 1re personne, monde ralenti, chrono.
		-- Le moteur remet le corps visible à chaque image : on le recache après lui, jusqu'au plongeon
		-- (y compris pendant l'attente de la réponse du serveur).
		RunService:BindToRenderStep(BODY_STEP, Enum.RenderPriority.Last.Value, function()
			if hideBody then
				setBodyHidden(character, true)
			end
		end)
		local focusStart = os.clock()
		local enterFrom = camera.CFrame
		local correction = Instance.new("ColorCorrectionEffect")
		correction.Name = EFFECT_NAME
		correction.Parent = Lighting
		effect = correction
		UIKit.tween(correction, show.EnterSeconds, { Saturation = show.Saturation, Brightness = show.Brightness })
		TweenService:Create(
			camera,
			TweenInfo.new(show.EnterSeconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
			{ FieldOfView = sniper.Focus.Fov }
		):Play()
		SoundController:Play("focus_enter")
		hud:ShowFocus(focusSeconds)
		prey:ShowTags(true)
		UserInputService.MouseIconEnabled = false
		-- Sur mobile, le stick et le bouton de saut avaleraient les touchers sur les animaux
		GuiService.TouchControlsEnabled = false

		local viewport = camera.ViewportSize
		-- Les réglages en px sont donnés pour du 1080p ; sur un petit écran ils suivent l'échelle
		-- de l'UI, qui a un plancher : la zone de visée reste assez grande pour un doigt
		local pixel = UIKit.screenScale()
		-- L'aimant (doigt, manette) ne rétrécit jamais : sur un téléphone il garde ses 80 px réels
		local assist = sniper.AimAssistPx * math.max(1, pixel)
		local stick = viewport / 2 -- réticule de la manette
		local stickInput = Vector2.zero
		local finger: InputObject? = nil -- doigt posé sur l'écran…
		local fingerAt = viewport / 2 -- …et où
		local locked: number? = nil -- index de l'animal verrouillé

		-- Zones de clic : le corps de l'animal agrandi (PC), jamais plus petit qu'un minimum
		local function targetsNow(): { Prey.Target }
			local targets = prey:Targets(camera)
			for _, target in targets do
				target.radius = math.max(target.radius * sniper.PcHitboxScale, sniper.MinHitPx * pixel)
			end
			return targets
		end
		local function lockAt(pointer: Vector2, reach: number)
			if locked then
				return
			end
			locked = SniperMath.pick(pointer.X, pointer.Y, targetsNow(), reach)
		end

		-- Un toucher est donné sans la barre du haut : on le ramène dans le repère de l'écran
		local function touchPoint(input: InputObject): Vector2
			local inset = GuiService:GetGuiInset()
			return Vector2.new(input.Position.X + inset.X, input.Position.Y + inset.Y)
		end

		-- Souris : clic sur l'animal. Manette : A ou gâchette. Doigt : on pose (le viseur se colle à
		-- l'animal le plus proche, qui montre son nom et sa cote), on glisse si on veut, on relâche.
		table.insert(
			connections,
			UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
				if processed or os.clock() - focusStart < show.EnterSeconds then
					return
				end
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					lockAt(UserInputService:GetMouseLocation(), 0)
				elseif input.UserInputType == Enum.UserInputType.Touch then
					if not finger then
						finger = input
						fingerAt = touchPoint(input)
					end
				elseif LOCK_KEYS[input.KeyCode] then
					lockAt(stick, assist)
				end
			end)
		)
		table.insert(
			connections,
			UserInputService.InputChanged:Connect(function(input: InputObject)
				if input == finger then
					fingerAt = touchPoint(input)
				elseif input.KeyCode == Enum.KeyCode.Thumbstick1 or input.KeyCode == Enum.KeyCode.Thumbstick2 then
					local value = Vector2.new(input.Position.X, -input.Position.Y)
					stickInput = if value.Magnitude > STICK_DEADZONE then value else Vector2.zero
				end
			end)
		)
		table.insert(
			connections,
			UserInputService.InputEnded:Connect(function(input: InputObject)
				if input == finger then
					finger = nil
					fingerAt = touchPoint(input)
					lockAt(fingerAt, assist)
				end
			end)
		)

		while not locked do
			local dt = RunService.RenderStepped:Wait()
			local elapsed = os.clock() - focusStart
			if elapsed >= focusSeconds then
				break
			end
			-- Le joueur continue d'avancer, au ralenti
			local eye = toVector(SniperMath.glide(focusView, elapsed / focusSeconds))
			local enter = math.clamp(elapsed / show.EnterSeconds, 0, 1)
			local eased = 0.5 - 0.5 * math.cos(enter * math.pi) -- Sine InOut
			camera.CFrame = enterFrom:Lerp(CFrame.lookAt(eye, look), eased)
			root.CFrame = CFrame.new(eye - eyeDrop) * facing
			if enter >= 0.5 then
				hideBody = true
			end
			prey:Update(dt, timeScale)
			hud:SetCountdown(focusSeconds - elapsed)

			-- Réticule : sous la souris, au bout du stick (collé à l'animal proche), ou au centre
			local inputType = UserInputService:GetLastInputType()
			local targets = targetsNow()
			local pointer = viewport / 2
			local hovered: number? = nil
			if inputType == Enum.UserInputType.Touch then
				if finger then
					hovered = SniperMath.pick(fingerAt.X, fingerAt.Y, targets, assist)
					pointer = if hovered then Vector2.new(targets[hovered].x, targets[hovered].y) else fingerAt
				end
			elseif inputType.Name:sub(1, 7) == "Gamepad" then
				stick += stickInput * show.Reticle.StickSpeed * pixel * dt
				stick = Vector2.new(math.clamp(stick.X, 0, viewport.X), math.clamp(stick.Y, 0, viewport.Y))
				hovered = SniperMath.pick(stick.X, stick.Y, targets, assist)
				pointer = if hovered then Vector2.new(targets[hovered].x, targets[hovered].y) else stick
			else
				pointer = UserInputService:GetMouseLocation()
				hovered = SniperMath.pick(pointer.X, pointer.Y, targets, 0)
			end
			prey:SetHover(hovered)
			hud:SetReticle(pointer, hovered ~= nil)
		end
		stopInput()
		UserInputService.MouseIconEnabled = mouseIcon

		-- Le serveur retient l'animal : celui verrouillé, ou un au hasard si le chrono est fini
		local wanted = if locked and prey.Items[locked] then prey.Items[locked].Uid else nil
		local result = choose(wanted, SELECT_WAIT_SECONDS)
		if not result then
			return
		end
		resolved = true
		local chosen = prey:Find(result.uid)
		if not chosen then
			return
		end
		if result.random == true then
			UIKit.Toast(Strings.get("Launch.RandomPick"), Theme.Colors.Close)
		end

		-- Verrouillage : la marque rouge se resserre sur l'animal, les autres s'en vont
		local center = chosen.Position + Vector3.new(0, chosen.Height / 2, 0)
		local onScreen = camera:WorldToViewportPoint(center)
		prey:SetHover(nil)
		hud:Lock(Vector2.new(onScreen.X, onScreen.Y))
		task.wait(show.LockSeconds)
		prey:Keep(chosen)
		hud:HideFocus()
		UIKit.tween(correction, show.DiveSeconds, { Saturation = 0, Brightness = 0 })

		-- Le joueur fond sur l'animal et se pose à côté de lui (l'attaque aérienne viendra ici).
		-- La caméra de présentation est de l'autre côté : il ne cache pas sa prise.
		tweenFov(baseFov, show.DiveSeconds)
		local animalSpot = chosen.Position
		local reveal = Launch.Show.Reveal
		local side = dir:Cross(Vector3.yAxis)
		local stand = animalSpot
			- dir * show.Stand.Back
			- side * show.Stand.Side * math.sign(reveal.Camera.Side)
			+ Vector3.new(0, standHeight, 0)
		local revealEye = animalSpot
			- dir * reveal.Camera.Back
			+ side * reveal.Camera.Side
			+ Vector3.new(0, chosen.Height * 0.5 + reveal.Camera.Height, 0)
		local revealGoal = CFrame.lookAt(revealEye, animalSpot + Vector3.new(0, chosen.Height * 0.7, 0))
		local diveFrom = root.Position
		local diveCamera = camera.CFrame
		local diveStart = os.clock()
		local bodyShown = false
		while true do
			RunService.RenderStepped:Wait()
			local a = math.min((os.clock() - diveStart) / show.DiveSeconds, 1)
			root.CFrame = CFrame.lookAt(diveFrom:Lerp(stand, a * a), Vector3.new(animalSpot.X, stand.Y, animalSpot.Z))
			camera.CFrame = diveCamera:Lerp(revealGoal, smooth(a))
			-- Le corps reste caché tant que la caméra est encore dedans
			local apart = (camera.CFrame.Position - root.Position).Magnitude
			if not bodyShown and (a >= 1 or apart >= show.BodyShowDistance) then
				bodyShown = true
				hideBody = false
				setBodyHidden(character, false)
			end
			if a >= 1 then
				break
			end
		end

		-- Présentation de l'animal retenu
		SoundController:Play("blade_impact")
		Fx.burst(
			animalSpot + Vector3.new(0, chosen.Height * 0.5, 0),
			Color3.fromHex(Theme.Rarity[chosen.Animal.Rarity]),
			BURST_COUNT,
			0.5
		)
		chosen.Root.CFrame = CFrame.lookAt(animalSpot, Vector3.new(revealEye.X, animalSpot.Y, revealEye.Z))
		CatchTag.attach(
			chosen.Model,
			chosen.Animal,
			tonumber(result.animal and result.animal.oneIn) or chosen.OneIn,
			chosen.Height
		)
		task.wait(reveal.Seconds)
	end)

	-- Retour au plot, quoi qu'il se soit passé : fondu au noir, le serveur téléporte, on rouvre
	hud:Fade(true)
	task.wait(Launch.SniperShow.FadeSeconds)
	cleanup()
	if not resolved then
		-- Spectacle interrompu avant le choix : le serveur doit d'abord conclure le saut
		choose(nil, GIVE_UP_SECONDS)
	end
	finishedRemote:FireServer()
	local waitUntil = os.clock() + Launch.SniperShow.ReturnWaitSeconds
	while os.clock() < waitUntil and root.Parent and root.Position.Z < 0 do
		task.wait()
	end
	camera.CameraType = Enum.CameraType.Custom
	hud:Fade(false)

	if not ok then
		error(problem, 0)
	end
end

function SniperController:Init()
	selectRemote = Net.func("SelectTarget")
	finishedRemote = Net.event("CaptureFinished")
	hud = SniperHud.new()
	flightHud = FlightHud.new("SniperFlight")
end

return SniperController
