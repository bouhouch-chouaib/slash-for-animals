--!strict
-- Mode Sniper, côté client (doc 02 §6, doc 07 §B2) : décollage (DashController), saut au-dessus du couloir, passage en
-- 1re personne, 7 s pour viser un des animaux qui traversent déjà le couloir, à leur vitesse normale (viseur, aimant
-- de visée sur mobile et manette), verrouillage, puis retour au plot. Réglages de la visée : Config/SniperFocus.
-- Un animal au-delà du mur rouge de la Range est trop loin : le viseur le dit, et le clic ne le prend pas.
-- Tout ce qui compte vient du serveur : le point d'arrivée, le point de vue, la distance du mur,
-- et l'animal retenu (celui choisi, ou un au hasard à la fin du chrono). Ici on ne fait que
-- le montrer. Après le verrouillage, CinematicController joue le tirage de la chance puis
-- l'attaque aérienne du joueur, selon le palier décidé par le serveur.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Animals = require(ReplicatedStorage.Config.Animals)
local DashTiers = require(ReplicatedStorage.Config.DashTiers)
local Launch = require(ReplicatedStorage.Config.Launch)
local Focus = require(ReplicatedStorage.Config.SniperFocus)
local Zones = require(ReplicatedStorage.Config.Zones)
local Net = require(ReplicatedStorage.Shared.Net)
local SniperMath = require(ReplicatedStorage.Shared.SniperMath)
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)
local AmbientController = require(script.Parent.AmbientController)
local CameraShake = require(script.Parent.CameraShake)
local CatchController = require(script.Parent.CatchController)
local Homecoming = require(script.Parent.Homecoming)
local CinematicController = require(script.Parent.CinematicController)
local DashController = require(script.Parent.DashController)
local DataController = require(script.Parent.DataController)
local GiftField = require(script.Parent.GiftController.Field)
local LightingController = require(script.Parent.LightingController)
local SoundController = require(script.Parent.SoundController)
local Duotone = require(script.Parent.Duotone)
local FlightHud = require(script.Parent.ThrowController.ThrowHud)
local FocusCamera = require(script.FocusCamera)
local Prey = require(script.Prey)
local SniperHud = require(script.SniperHud)

local localPlayer = Players.LocalPlayer
local UI = localPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))

local LOCK_KEYS = { [Enum.KeyCode.ButtonA] = true, [Enum.KeyCode.ButtonR2] = true }
local BACK_KEYS = { [Enum.KeyCode.X] = true, [Enum.KeyCode.ButtonB] = true } -- annuler la visée (comme RETOUR)
-- Barre de recul au clavier et à la manette, touche tenue : 1 recule, -1 revient
local REWIND_KEYS = {
	[Enum.KeyCode.Down] = 1,
	[Enum.KeyCode.S] = 1,
	[Enum.KeyCode.DPadDown] = 1,
	[Enum.KeyCode.Up] = -1,
	[Enum.KeyCode.W] = -1,
	[Enum.KeyCode.DPadUp] = -1,
}
local SELECT_RETRY_SECONDS = 0.3
local SELECT_WAIT_SECONDS = 4 -- au-delà, on abandonne le spectacle (le serveur conclut seul)
local GIVE_UP_SECONDS = 14 -- spectacle interrompu : on attend au plus ça que le serveur conclue
local STICK_DEADZONE = 0.2
local BODY_STEP = "SniperBodyHidden" -- nom de l'étape de rendu qui garde le corps caché
local EFFECT_NAME = "SniperFocus"

export type Wall = { SetLabel: (self: any, shown: boolean) -> (), SetVisible: (self: any, visible: boolean) -> () }

local SniperController = {}

local hud: SniperHud.Hud
local flightHud: FlightHud.Hud
local selectRemote: RemoteFunction
local cancelRemote: RemoteFunction

local function toVec(v: Vector3): SniperMath.Vec
	return { x = v.X, y = v.Y, z = v.Z }
end

local function toVector(v: SniperMath.Vec): Vector3
	return Vector3.new(v.x, v.y, v.z)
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
-- la main qu'à la fin, le joueur revenu à son plot.
-- `wall` : le mur de la Range (LaunchController/Marker), visible jusqu'au choix.
function SniperController:Play(release: any, wall: Wall)
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local camera = Workspace.CurrentCamera
	if not (character and root and root:IsA("BasePart") and humanoid and camera) then
		return
	end
	local view = release.view
	local flightTime = tonumber(release.flightTime)
	local limit = tonumber(release.limit)
	local tier = DashTiers.get(release.tier)
	if
		not (
			type(view) == "table"
			and typeof(view.from) == "Vector3"
			and typeof(view.to) == "Vector3"
			and typeof(view.look) == "Vector3"
			and typeof(release.landing) == "Vector3"
			and flightTime
			and limit
		)
	then
		return
	end
	local sniper, show = Launch.Sniper, Launch.SniperShow
	local focusSeconds = tonumber(release.focusSeconds) or sniper.FocusSeconds
	local hideBody = false -- 1re personne : le corps est recaché à chaque image tant que c'est vrai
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
	local finishScene: (() -> ())? = nil -- rangement de la cinématique
	local attacker: any = nil
	local dash: DashController.Handle? = nil
	local connections: { RBXScriptConnection } = {}
	local effect: Duotone.Duotone? = nil
	local resolved = false -- le serveur a conclu (animal retenu)
	local cancelled = false -- le joueur a renoncé à viser : retour au hub, sans capture
	local rewind, rewindGoal = 0, 0 -- recul du point de vue (studs), et celui que demande la barre
	local caught: any = nil -- la prise, à présenter au retour au plot
	local parcel: any = nil -- cadeau de Noël, à ouvrir au retour
	local mouseIcon = UserInputService.MouseIconEnabled
	local touchControls = GuiService.TouchControlsEnabled

	-- Demande au serveur de retenir cet animal (nil : au hasard). « Trop tôt » : on réessaie.
	local function choose(key: string?, waitSeconds: number): any
		local deadline = os.clock() + waitSeconds
		while os.clock() < deadline do
			local ok, result = pcall(function()
				return selectRemote:InvokeServer(key, rewind)
			end)
			if ok and type(result) == "table" then
				if result.ok and type(result.key) == "string" then
					return result
				elseif result.reason ~= "TooEarly" then
					return nil
				end
			end
			task.wait(SELECT_RETRY_SECONDS)
		end
		return nil
	end

	local calmAir: ((number?) -> ())? = nil -- arrête le fond sonore en cours

	local function stopInput()
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
	end

	-- Mort ou perso retiré en plein décollage : on arrête le spectacle, cleanup rend la caméra
	local function fallen(): boolean
		return not root.Parent or not character.Parent or humanoid.Health <= 0
	end

	local function cleanup()
		stopInput()
		CameraShake.clear()
		if dash then
			dash:Destroy()
			dash = nil
		end
		UserInputService.MouseIconEnabled = mouseIcon
		GuiService.TouchControlsEnabled = touchControls
		if effect then
			effect:Destroy()
			effect = nil
		end
		LightingController:SetAhead(0)
		LightingController:SetMood(nil, 0)
		hud:Hide()
		flightHud:Hide()
		if finishScene then
			finishScene()
			finishScene = nil
		end
		if attacker then
			attacker:Destroy()
			attacker = nil
		end
		wall:SetVisible(false)
		if pack then
			pack:Destroy()
			pack = nil
		end
		AmbientController:SetVisible(true)
		camera.FieldOfView = baseFov
		hideBody = false
		if calmAir then
			calmAir()
		end
		RunService:UnbindFromRenderStep(BODY_STEP)
		if character.Parent then
			setBodyHidden(character, false)
		end
		if root.Parent then
			root.Anchored = false
		end
	end

	local ok, problem = pcall(function()
		hud:Warm()
		-- L'étiquette du mur dit déjà le biome d'arrivée : elle s'efface pour laisser défiler ceux qu'on traverse
		wall:SetLabel(false)

		-- Élan : la valeur de jauge reste affichée ; pose, plans serrés et sol qui cède selon la lame et la jauge
		local takeoff = DashController.begin(character, root, humanoid, tier, dir, true)
		dash = takeoff
		local shot = DashController.Camera.new(tier, camera.CFrame, baseFov, dir, takeoff.Anchor)
		local windupStart = os.clock()
		while os.clock() - windupStart < tier.Windup do
			RunService.RenderStepped:Wait()
			if fallen() then
				return
			end
			local frame, fov = shot:Windup(os.clock() - windupStart)
			camera.CFrame = frame * CameraShake.offset()
			camera.FieldOfView = fov
		end

		-- Saut : le perso est déplacé à la main, image par image, jusqu'au point donné par le serveur
		root.Anchored = true
		root.AssemblyLinearVelocity = Vector3.zero
		takeoff:Launch(DashController.direction(tier, start, apex))
		-- Le vent du vol, et une tension qui monte jusqu'à l'arrêt du temps
		calmAir = SoundController:Loop("flight_wind")
		SoundController:Play("flight_rise", nil, nil, flightTime)
		local chase = show.ChaseCamera
		local flightStart = os.clock()
		local lastZone = 1
		local arrived = false
		local destination = Zones.ById[release.zoneId]
		local sinceLine = 0
		local facing = CFrame.lookAt(Vector3.zero, dir)
		local previous = start
		while true do
			local dt = RunService.RenderStepped:Wait()
			if fallen() then
				return
			end
			local t = math.min(os.clock() - flightStart, flightTime)
			local position = DashController.position(tier, start, apex, t, flightTime)
			root.CFrame = CFrame.new(position) * facing
			takeoff:Step(position, position - previous, dt)
			previous = position

			local eye = position - dir * chase.Back + Vector3.new(0, chase.Height, 0)
			local roll = math.rad(chase.Roll) * math.sin(t / flightTime * math.pi)
			local goal = CFrame.lookAt(eye, position + dir * chase.LookAhead) * CFrame.Angles(0, 0, roll)
			local frame, fov = shot:Flight(t, goal, position)
			camera.CFrame = frame * CameraShake.offset()
			camera.FieldOfView = fov

			local zoneIndex = WorldLayout.zoneAt(-position.Z, Zones.Layout, #Zones.List)
			if not arrived and zoneIndex > lastZone then
				lastZone = zoneIndex
				flightHud:Banner(Zones.List[zoneIndex].Id)
			end
			-- Le point de vue est en retrait : le biome d'arrivée n'est pas toujours franchi, on l'annonce en dernier
			if
				not arrived
				and destination
				and lastZone >= destination.Index - 1
				and flightTime - t <= Launch.Show.Banner.LeadSeconds
			then
				arrived = true
				flightHud:Banner(destination.Id)
			end
			sinceLine += dt
			if sinceLine >= Launch.Show.SpeedLines.EverySeconds / tier.Camera.SpeedLines then
				sinceLine = 0
				flightHud:SpeedLine()
			end
			if t >= flightTime then
				break
			end
		end
		CameraShake.clear()

		-- Mode concentration. Entrée : l'image se fige, un trait de lame la coupe, et l'encre s'ouvre sur la
		-- 1re personne.
		local enter = Focus.Enter
		local focusStart = os.clock()
		local frozen = camera.CFrame
		local frozenFov = camera.FieldOfView
		UserInputService.MouseIconEnabled = false
		-- Sur mobile, le stick et le bouton de saut avaleraient les touchers sur les animaux
		GuiService.TouchControlsEnabled = false
		SoundController:Play("focus_enter")
		calmAir = SoundController:Loop("focus_drone")
		hud:Cut()
		while os.clock() - focusStart < enter.Freeze do
			RunService.RenderStepped:Wait()
			local part = math.min((os.clock() - focusStart) / enter.Freeze, 1)
			camera.CFrame = frozen
			camera.FieldOfView = frozenFov - enter.PushFov * part * part
		end

		-- Le moteur remet le corps visible à chaque image : on le recache après lui, jusqu'au plongeon
		-- (y compris pendant l'attente de la réponse du serveur).
		RunService:BindToRenderStep(BODY_STEP, Enum.RenderPriority.Last.Value, function()
			if hideBody then
				setBodyHidden(character, true)
			end
		end)
		hideBody = true
		flightHud:Hide()
		takeoff:Destroy() -- on ne le voit plus : fin de la silhouette de vol
		LightingController:SetMood(Focus.Mood.Effects, 0)
		LightingController:SetAhead(Focus.LightAhead)
		local prey = Prey.new(view.from, limit)
		pack = prey
		prey:Update(0)
		local index = DataController:Get("Index")
		hud:Open(prey.Items, if type(index) == "table" then index else {})
		if not DataController:InTutorial() then
			hud:ShowBack(function()
				cancelled = true
			end)
		end
		-- Barre de recul ; pas dans le tutoriel, qui montre l'animal à prendre
		local room = if DataController:InTutorial() then 0 else tonumber(release.rewind) or 0
		local rewindCfg = Focus.Rewind
		local notch = math.max(rewindCfg.Notch.Studs, room * rewindCfg.Notch.Room)
		local holdSpeed = math.max(rewindCfg.Hold.Speed, room / rewindCfg.Hold.Seconds)
		local travelSpeed = math.max(rewindCfg.Travel.Speed, room / rewindCfg.Travel.Seconds)
		local held = 0 -- touche tenue
		local function askRewind(studs: number)
			rewindGoal = math.clamp(studs, 0, room)
		end
		hud:ShowRewind(-landing.Z, room, askRewind)
		local scope = FocusCamera.new(camera, sniper.Focus.Fov)

		local viewport = camera.ViewportSize
		-- Les réglages en px sont donnés pour du 1080p ; sur un petit écran ils suivent l'échelle
		-- de l'UI, qui a un plancher : la zone de visée reste assez grande pour un doigt
		local pixel = UIKit.screenScale()
		-- L'aimant (doigt, manette) ne rétrécit jamais : sur un téléphone il garde ses 80 px réels
		local assist = sniper.AimAssistPx * math.max(1, pixel)
		local stick = viewport / 2 -- réticule de la manette
		local stickInput = Vector2.zero
		local hovered: number? = nil -- animal sous le viseur
		-- Doigt : le premier posé bouge le viseur, comme une souris ; un toucher bref tire (Launch.Sniper.Finger)
		local fingerCfg = sniper.Finger
		local touches: { [InputObject]: { At: Vector2, Since: number, Held: number?, Slid: boolean } } = {}
		local finger: InputObject? = nil
		local fingerAt = Vector2.zero
		local fingerAim = SniperMath.fingerAim(viewport.X / 2, viewport.Y / 2)
		local pull = Vector2.zero -- de combien l'aimant écarte le viseur du point visé
		local locked: number? = nil -- index de l'animal verrouillé
		-- RETOUR (bouton, X, B) : seulement avant le tir, et pas dans le tutoriel, qui mène jusqu'à la prise
		local backAllowed = not DataController:InTutorial()

		-- Zones de clic : le corps de l'animal agrandi (PC), jamais plus petit qu'un minimum
		local function targetsNow(scale: number?): { Prey.Target }
			local targets = prey:Targets(camera)
			for _, target in targets do
				target.radius = math.max(target.radius * (scale or sniper.PcHitboxScale), sniper.MinHitPx * pixel)
			end
			return targets
		end
		local function fire(aimed: number?)
			if locked then
				return
			end
			if aimed and prey.Items[aimed].Far then
				hud:Refuse()
			else
				locked = aimed
			end
		end
		local function lockAt(pointer: Vector2, reach: number)
			fire(SniperMath.pick(pointer.X, pointer.Y, targetsNow(), reach) or hovered)
		end

		-- Un toucher est donné sans la barre du haut : on le ramène dans le repère de l'écran
		local function touchPoint(input: InputObject): Vector2
			local inset = GuiService:GetGuiInset()
			return Vector2.new(input.Position.X + inset.X, input.Position.Y + inset.Y)
		end

		-- Un toucher bref tire sur l'animal que le viseur tenait quand le doigt s'est posé, et sur aucun autre.
		-- Sur le corps d'un autre animal, il y amène seulement le viseur : le toucher suivant tire.
		local function tap(at: Vector2, aimedAt: number?)
			local targets = targetsNow(1)
			local kept = if aimedAt and aimedAt == fingerAim.held then targets[aimedAt] else nil
			local onKept = kept ~= nil and (at - Vector2.new(kept.x, kept.y)).Magnitude <= kept.radius
			local other = if onKept then nil else SniperMath.pick(at.X, at.Y, targets, 0)
			if other and other ~= aimedAt then
				SniperMath.fingerHold(fingerAim, other, targets[other])
			elseif kept then
				fire(aimedAt)
			elseif not fingerAim.held then
				SniperMath.fingerDrag(fingerAim, at.X - fingerAim.x, at.Y - fingerAim.y, viewport.X, viewport.Y)
			end
		end

		-- Souris : clic sur l'animal. Manette : A ou gâchette. Doigt : on glisse n'importe où pour bouger le
		-- viseur, qui se colle à l'animal le plus proche ; lever le doigt ne tire pas, un toucher bref oui.
		table.insert(
			connections,
			UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
				if processed then
					return
				end
				local ready = os.clock() - focusStart >= enter.Seconds
				if input.UserInputType == Enum.UserInputType.Touch then
					-- Posé avant l'ouverture : il bouge le viseur, mais ne tire pas
					local at = touchPoint(input)
					touches[input] = { At = at, Since = os.clock(), Held = fingerAim.held, Slid = not ready }
					if not finger then
						finger = input
						fingerAt = at
					end
				elseif not ready then
					return
				elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
					lockAt(UserInputService:GetMouseLocation(), 0)
				elseif LOCK_KEYS[input.KeyCode] then
					lockAt(stick, assist)
				elseif REWIND_KEYS[input.KeyCode] then
					held = REWIND_KEYS[input.KeyCode]
				elseif BACK_KEYS[input.KeyCode] and backAllowed and not locked then
					cancelled = true
				end
			end)
		)
		table.insert(
			connections,
			UserInputService.InputChanged:Connect(function(input: InputObject)
				local touch = touches[input]
				if touch then
					local at = touchPoint(input)
					if not touch.Slid and (at - touch.At).Magnitude > fingerCfg.TapPx then
						touch.Slid = true
						fingerAt = if input == finger then at else fingerAt -- pas de saut au départ
					end
					if touch.Slid and input == finger then
						local slide = (at - fingerAt) * fingerCfg.Gain
						fingerAt = at
						SniperMath.fingerDrag(fingerAim, slide.X, slide.Y, viewport.X, viewport.Y)
					end
				elseif input.UserInputType == Enum.UserInputType.MouseWheel then
					-- Plusieurs crans d'un coup arrivent en un seul message
					askRewind(rewindGoal - input.Position.Z * notch)
				elseif input.KeyCode == Enum.KeyCode.Thumbstick1 or input.KeyCode == Enum.KeyCode.Thumbstick2 then
					local value = Vector2.new(input.Position.X, -input.Position.Y)
					stickInput = if value.Magnitude > STICK_DEADZONE then value else Vector2.zero
				end
			end)
		)
		table.insert(
			connections,
			UserInputService.InputEnded:Connect(function(input: InputObject)
				local touch = touches[input]
				if touch then
					touches[input] = nil
					if input == finger then
						finger = nil
					end
					if not touch.Slid and os.clock() - touch.Since <= fingerCfg.TapSeconds then
						tap(touchPoint(input), touch.Held)
					elseif not finger then
						-- Le viseur se pose sur l'animal tenu : le prochain glissé part de lui
						local aimedAt = fingerAim.held
						local target = if aimedAt then prey:Targets(camera)[aimedAt] else nil
						if aimedAt and target and target.x < math.huge then
							pull = Vector2.zero
							SniperMath.fingerHold(fingerAim, aimedAt, target)
						end
					end
				elseif held ~= 0 and REWIND_KEYS[input.KeyCode] == held then
					held = 0
				end
			end)
		)

		-- Plus de limite de temps : on vise tant qu'on ne tire pas et qu'on n'annule pas. Une visée laissée sans rien
		-- faire est annulée d'office (Launch.Sniper.AimIdleSeconds), comme sur le serveur.
		while not locked and not cancelled do
			local dt = RunService.RenderStepped:Wait()
			local elapsed = os.clock() - focusStart
			if backAllowed and elapsed >= sniper.AimIdleSeconds then
				cancelled = true
				break
			end
			if fallen() then
				return
			end
			-- Le joueur continue d'avancer, lentement
			if held ~= 0 then
				askRewind(rewindGoal + held * holdSpeed * dt)
			end
			local most = travelSpeed * dt
			rewind += math.clamp((rewindGoal - rewind) * (1 - math.exp(-rewindCfg.Follow * dt)), -most, most)
			local behind = Vector3.new(0, 0, rewind) -- le couloir part vers -Z
			local eye = toVector(SniperMath.glide(focusView, elapsed / focusSeconds)) + behind
			prey:SetEye(view.from + behind)
			hud:StepRewind(rewindGoal)
			root.CFrame = CFrame.new(eye - eyeDrop) * facing
			prey:Update(dt)

			-- Réticule : sous la souris, au bout du stick (collé à l'animal proche), ou là où le doigt l'a amené
			local inputType = UserInputService:GetLastInputType()
			local targets = targetsNow()
			local pointer = viewport / 2
			local before = hovered
			hovered = nil
			local byFinger = inputType == Enum.UserInputType.Touch
				or UserInputService.PreferredInput == Enum.PreferredInput.Touch
			if byFinger then
				local keep, switch = fingerCfg.Keep, fingerCfg.Switch
				hovered = SniperMath.fingerStep(fingerAim, targets, assist, keep, switch, viewport.X, viewport.Y)
				local point = Vector2.new(fingerAim.x, fingerAim.y)
				local sliding = finger ~= nil and touches[finger].Slid
				local goal = if hovered
					then (Vector2.new(targets[hovered].x, targets[hovered].y) - point) * (if sliding
						then fingerCfg.DragPull
						else 1)
					else Vector2.zero
				pull += (goal - pull) * (1 - math.exp(-fingerCfg.Pull * dt))
				pointer = point + pull
			elseif inputType.Name:sub(1, 7) == "Gamepad" then
				stick += stickInput * Focus.Reticle.StickSpeed * pixel * dt
				stick = Vector2.new(math.clamp(stick.X, 0, viewport.X), math.clamp(stick.Y, 0, viewport.Y))
				hovered = SniperMath.pick(stick.X, stick.Y, targets, assist)
				pointer = if hovered then Vector2.new(targets[hovered].x, targets[hovered].y) else stick
			else
				pointer = UserInputService:GetMouseLocation()
				hovered = SniperMath.pick(pointer.X, pointer.Y, targets, 0)
				-- Un animal visé le reste un peu au-delà de sa zone : le cadre ne clignote pas à son bord
				local kept = if before and not hovered then targets[before] else nil
				if kept and (pointer - Vector2.new(kept.x, kept.y)).Magnitude <= kept.radius * Focus.Reticle.Keep then
					hovered = before
				end
			end
			if elapsed < enter.Seconds then
				hovered = nil
			end
			prey:SetHover(hovered)
			local half = viewport.Y / 2
			local aim = Vector2.new(pointer.X - viewport.X / 2, half - pointer.Y) / half
			scope:Aim(dt, eye, look + behind, aim, hovered ~= nil)
			hud:Step(dt, {
				Pointer = pointer,
				Targets = prey:Targets(camera),
				Hovered = hovered,
				Seconds = 0, -- pas de chrono
				Total = focusSeconds,
			})
		end
		stopInput()
		if cancelled then
			-- Retour au hub sans capture : le serveur ramène le joueur, Homecoming fait le fondu
			hud:HideBack()
			hud:HideRewind()
			local sent, answer = pcall(function()
				return cancelRemote:InvokeServer()
			end)
			resolved = sent and type(answer) == "table" and answer.ok == true
			return
		end

		-- Verrouillage : image d'impact, la caméra fond sur la proie, les croissants claquent, son nom
		-- s'affiche ; les autres tombent dans l'ombre
		local lock = Focus.Lock
		local duotone = Duotone.new(EFFECT_NAME)
		effect = duotone
		local function strike(item: Prey.Item, random: boolean)
			local at = table.find(prey.Items, item) :: number
			SoundController:Play("target_lock")
			prey:Strike(item)
			hud:Strike(item, random)
			hud:StrikeStep(0, 0, prey:Targets(camera)[at]) -- les griffes sont sur lui dès l'image d'impact
			scope:StrikeFrom()
			-- Le monde en deux tons, encre et couleur de sa rareté, la proie blanche ; puis l'inverse
			duotone:Show(item.Color, lock.ImpactContrast, lock.ImpactBrightness)
			local struckAt = os.clock()
			local turned, calm = false, false
			while true do
				local dt = RunService.RenderStepped:Wait()
				local elapsed = os.clock() - struckAt
				if not turned and elapsed >= lock.ImpactSeconds * lock.ImpactTurn then
					turned = true
					duotone:Show(Color3.new(1, 1, 1), lock.ImpactContrast, lock.ImpactBrightness)
					item.Highlight.FillColor = item.Color
				end
				if not calm and elapsed >= lock.ImpactSeconds then
					calm = true
					duotone:Hide()
					prey:Calm(item)
					CameraShake.shake(lock.Shake.Amount, lock.Shake.Seconds)
				end
				prey:Update(dt)
				-- Arrêt sur image pendant l'impact, puis le zoom
				local center = item.Position + Vector3.new(0, item.Height * item.Scale / 2, 0)
				scope:Strike(math.max(elapsed - lock.ImpactSeconds, 0), center, item.Height)
				hud:StrikeStep(dt, elapsed, prey:Targets(camera)[at])
				camera.CFrame *= CameraShake.offset()
				if elapsed >= lock.Seconds then
					break
				end
			end
		end

		-- Le serveur retient l'animal verrouillé (ou un autre s'il a quitté la portée entre-temps). Le
		-- verrouillage se joue dès le clic, pendant que la demande voyage.
		local aimed = if locked then prey.Items[locked] else nil
		local result: any = nil
		local answered = false
		task.spawn(function()
			result = choose(if aimed then aimed.Key else nil, SELECT_WAIT_SECONDS)
			answered = true
		end)
		if aimed then
			strike(aimed, false)
		end
		while not answered do
			RunService.RenderStepped:Wait()
		end
		UserInputService.MouseIconEnabled = mouseIcon
		if not result then
			return
		end
		resolved = true
		if type(result.gift) == "table" then
			-- Un cadeau : le parachute est tranché, il tombe, et on rentre l'ouvrir
			parcel = result.gift
			wall:SetVisible(false)
			if aimed then
				SoundController:Play("gift_cut")
				prey:Drop(aimed)
			end
			return
		end
		caught = result.result
		local animal = if type(result.animal) == "table" then Animals.ById[result.animal.id] else nil
		if not animal or typeof(result.position) ~= "Vector3" then
			return
		end
		local chosen = prey:Find(result.key)
			or prey:Bring(result.key, animal, result.animal.oneIn, result.zoneId, result.position)
		if chosen ~= aimed then
			strike(chosen, result.random == true)
		end
		prey:Keep(chosen)
		wall:SetVisible(false)
		hud:HideFocus(lock.BannerOutSeconds)
		-- Tout reste figé pendant que la chance est tirée ; puis le joueur fond sur l'animal
		-- et le frappe en plein vol, selon le palier décidé par le serveur, avant de se poser à
		-- côté de lui (doc 02 §6, §8). La caméra de présentation est de l'autre côté : il ne
		-- cache pas sa prise.
		local animalSpot = chosen.Position
		local side = dir:Cross(Vector3.yAxis)
		local stand = animalSpot - dir * show.Stand.Back - side * show.Stand.Side + Vector3.new(0, standHeight, 0)
		local striker = CinematicController.Attacker.player(
			character,
			root,
			CFrame.lookAt(stand, Vector3.new(animalSpot.X, stand.Y, animalSpot.Z))
		)
		attacker = striker
		finishScene = CinematicController:Play({
			Result = result.result,
			Dice = result.dice,
			Blade = if type(result.dice) == "table" then result.dice.blade else nil,
			Animal = chosen.Animal,
			Model = chosen.Model,
			Spot = animalSpot,
			Height = chosen.Height,
			Toward = -dir,
			Attacker = striker,
			Character = character,
			Finish = stand,
			Fov = baseFov,
			OnAttack = function()
				-- La caméra quitte la tête du joueur : son corps réapparaît
				hideBody = false
				setBodyHidden(character, false)
				prey:Dim()
			end,
			OnEgg = function(shown: boolean)
				-- Pendant l'éclosion, on ne voit que l'œuf ; le joueur revient en même temps que l'animal en sort
				hideBody = shown
				setBodyHidden(character, shown)
			end,
			OnLight = function(seconds: number?)
				LightingController:SetAhead(0)
				LightingController:SetMood(nil, seconds or show.DiveSeconds) -- les couleurs reviennent
			end,
		})
	end)

	-- Retour devant sa base, l'animal dans les mains, quoi qu'il se soit passé ; toast de capture (doc 07 §D)
	Homecoming.play(root, not cancelled and parcel == nil, function()
		cleanup()
		if not resolved then
			-- Spectacle interrompu avant le choix : le serveur doit d'abord conclure le saut
			choose(nil, GIVE_UP_SECONDS)
		end
	end)
	CatchController:Present(caught)
	if parcel then
		GiftField.Caught:Fire(parcel)
	end

	if not ok then
		error(problem, 0)
	end
end

function SniperController:Init()
	selectRemote = Net.func("SelectTarget")
	cancelRemote = Net.func("CancelAim")
	hud = SniperHud.new()
	flightHud = FlightHud.new("SniperFlight")
end

return SniperController
