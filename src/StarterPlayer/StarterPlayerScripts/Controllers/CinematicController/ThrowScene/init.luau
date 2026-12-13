--!strict
-- Lancer d'arme en plusieurs plans (Config/Throws, doc 07 §C1) : le joueur jette sa lame depuis le ciel, elle
-- atteint l'animal, sa technique se déclenche, il la rappelle dans sa main et l'animal disparaît derrière lui.
-- Les plans, durées et poses sont des données ; ici on les joue : caméra, corps, vol de la lame, animal. Les effets
-- de chaque lame sont dans Finish.
-- Le résultat est déjà décidé par le serveur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Theme = require(ReplicatedStorage.Config.Theme)
local ThrowPoses = require(ReplicatedStorage.Config.ThrowPoses)
local Throws = require(ReplicatedStorage.Config.Throws)
local World = require(ReplicatedStorage.Config.World)
local RollMath = require(ReplicatedStorage.Shared.RollMath)
local CameraShake = require(script.Parent.Parent.CameraShake)
local LightingController = require(script.Parent.Parent.LightingController)
local SoundController = require(script.Parent.Parent.SoundController)
local DashFx = require(script.Parent.Parent.DashController.DashFx)
local DashPose = require(script.Parent.Parent.DashController.DashPose)
local HeldBlade = require(script.Parent.Parent.TrainingController.Blade)
local Sequencer = require(script.Parent.Sequencer)
local Finish = require(script.Finish)
local Fire = require(script.Fire)
local Manga = require(script.Manga)

export type Params = {
	Camera: Camera,
	Gui: Instance, -- écran de la cinématique
	Character: Model,
	Held: HeldBlade.Handle,
	BladeId: string,
	Dice: any?, -- `dice` du serveur
	Tier: number, -- palier de la prise (1 à 4)
	Model: Model, -- l'animal
	Spot: Vector3, -- ses pieds
	Height: number,
	Ahead: Vector3, -- du joueur vers l'animal, à l'horizontale
	GroundOffset: number, -- hauteur du HumanoidRootPart au-dessus du sol, debout
	OnBlast: () -> (), -- l'animal disparaît
}
export type Scene = {
	Steps: { Sequencer.Step },
	Seconds: number,
	Destroy: (self: Scene) -> (), -- rend le corps et la lame, retire tous les effets
}

local ThrowScene = {}

local WHITE = Color3.fromHex(Theme.Colors.WarmWhite)
local UP = Vector3.yAxis
local CREEP = { 1.2, 9 } -- la lame quitte la main de tant de studs pendant l'image figée, puis s'arrache

local function ease(name: string?, a: number): number
	if name == "Out" then
		return 1 - (1 - a) ^ 3
	elseif name == "In" then
		return a ^ 2.2
	end
	return a
end

-- Valeur d'une liste à une ou deux entrées, à cet avancement
local function along(list: { number }, a: number): number
	local last = list[#list]
	return list[1] + (last - list[1]) * a
end

local function alongVec(list: { Throws.Vec3 }, a: number): Vector3
	local first, last = list[1], list[#list]
	return Vector3.new(first[1], first[2], first[3]):Lerp(Vector3.new(last[1], last[2], last[3]), a)
end

-- La lame (le long de +Y) pointée vers `way`
local function pointed(at: Vector3, way: Vector3, spin: number): CFrame
	local side = if math.abs(way.Y) > 0.98 then Vector3.xAxis else UP
	return CFrame.lookAlong(at, way, side) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, spin, 0)
end

-- La chance tirée est-elle parmi les meilleures de cette lame ?
function ThrowScene.awake(dice: any): boolean
	if type(dice) ~= "table" or type(dice.types) ~= "table" or type(dice.faces) ~= "table" then
		return false
	end
	if dice.exceptional == true then
		return true
	end
	local product = 1
	for _, face in dice.faces do
		product *= tonumber(face) or 1
	end
	return RollMath.diceShare(dice.types, Rolls.DiceFaces, product) <= Throws.Awake.Share
end

-- nil : cette lame n'a pas (encore) sa scène, ou le personnage ne peut pas la jouer
function ThrowScene.new(p: Params): Scene?
	local definition = Throws.Scenes[p.BladeId]
	local character = p.Character
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local hand, head = character:FindFirstChild("RightHand"), character:FindFirstChild("Head")
	local animalRoot = p.Model.PrimaryPart
	if
		not definition
		or not humanoid
		or not animalRoot
		or not (root and root:IsA("BasePart"))
		or not (hand and hand:IsA("BasePart"))
		or not (head and head:IsA("BasePart"))
	then
		return nil
	end
	local camera, held = p.Camera, p.Held
	local awake = ThrowScene.awake(p.Dice)
	local line = Throws.timeline(definition, p.Tier, awake)
	local at = line.At
	local stage, flight, kind = Throws.Stage, Throws.Flight, definition.Flight
	local rushColor, bladeColor = Color3.fromHex(definition.Colors[1]), Color3.fromHex(definition.Colors[2])
	local decor = Throws.Skies[(awake and definition.AwakeSky or definition.Sky) or ""]

	-- Repères : droite, haut, vers l'animal
	local ahead = p.Ahead.Unit
	local right = ahead:Cross(UP)
	local scale = math.min(Cinematic.scaleFor(p.Height), stage.MaxScale)
	local ground = p.Spot
	local prey = ground + UP * (p.Height / 2)
	local halfLane = World.Lane.Width / 2 - stage.WallMargin
	local _, box = p.Model:GetBoundingBox()
	local long = math.max(box.X, box.Z, p.Height * 0.8)
	local radius = math.max(stage.Circle * scale, long * stage.Around)
	local frameScale = math.max(scale, long / stage.Frame.Long, p.Height / stage.Frame.Height) -- recul de la caméra autour de lui
	local sky = ground - ahead * stage.Sky.Back * scale + UP * stage.Sky.Height * scale
	sky = Vector3.new(math.clamp(sky.X, -halfLane + 4, halfLane - 4), sky.Y, sky.Z)
	local land = ground - ahead * (radius + stage.Land.Back) + right * stage.Land.Side + UP * p.GroundOffset
	local way = (prey - sky).Unit -- ligne de tir
	local animalBase = animalRoot.CFrame
	local bladeLong = (held:TipPosition() - held:GripCFrame().Position).Magnitude
	local reach = bladeLong -- longueur en ce moment : elle grandit en vol

	-- La lame plantée derrière lui, sur le cercle
	local bladeScale = kind.Scale * (if awake then Throws.Awake.Grow else 1)
	local lean = math.rad(flight.PlantLean)
	local into = ahead * math.sin(lean) - UP * math.cos(lean)
	local plantAt = ground + ahead * radius * flight.PlantAhead
	local planted = pointed(plantAt - into * bladeLong * (1 - flight.PlantDepth) * bladeScale, into, 0)

	local manga = Manga.new(camera, p.Gui)
	local warm = if definition.Finish.Fire then Fire.warm(p.Gui) else nil
	local pose: DashPose.Handle? = nil
	local extras: { Instance } = {}
	local flying, returning = false, false
	local thrownFrom = sky
	local focus = sky -- ce que suit la caméra de la lame
	local blasted = false
	local alive = true

	-- Le ciel de la scène, si elle en a un : un ruban vertical très large, loin derrière tout, qui suit le regard. Un Beam et pas un
	-- SurfaceGui : Roblox n'affiche plus les SurfaceGui lointains en qualité graphique basse
	local backdrop = Instance.new("Part")
	backdrop.Name = "ThrowSky"
	backdrop.Transparency = 1
	backdrop.Anchored = true
	backdrop.CanCollide = false
	backdrop.CanQuery = false
	backdrop.CanTouch = false
	backdrop.CastShadow = false
	backdrop.Size = Vector3.one
	if decor then
		local foot = Instance.new("Attachment")
		foot.Axis = UP
		foot.Position = UP * Throws.Sky.Foot
		foot.Parent = backdrop
		local top = Instance.new("Attachment")
		top.Axis = UP
		top.Position = UP * (Throws.Sky.Foot + Throws.Sky.Height)
		top.Parent = backdrop
		local keys = { ColorSequenceKeypoint.new(0, Color3.fromHex(decor.Colors[1])) }
		for index, hex in decor.Colors do
			table.insert(keys, ColorSequenceKeypoint.new(decor.At[index], Color3.fromHex(hex)))
		end
		local ribbon = Instance.new("Beam")
		ribbon.Attachment0, ribbon.Attachment1 = foot, top
		ribbon.Width0, ribbon.Width1 = Throws.Sky.Distance * 4, Throws.Sky.Distance * 4
		ribbon.FaceCamera = true
		ribbon.LightInfluence = 0
		ribbon.Segments = 20
		ribbon.Transparency = NumberSequence.new(0)
		ribbon.Color = ColorSequence.new(keys)
		ribbon.Parent = backdrop
	end
	local function skyBehind()
		local look = camera.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude > 0.01 then
			local eye = camera.CFrame.Position
			backdrop.CFrame = CFrame.new(Vector3.new(eye.X, ground.Y, eye.Z) + flat.Unit * Throws.Sky.Distance)
		end
	end

	-- Le ciel dessiné du jeu s'efface
	local daySky: Sky? = nil
	local function night()
		if not decor then
			LightingController:SetMood(nil, 0) -- de jour : les couleurs de la visée s'en vont
			return
		end
		daySky = Lighting:FindFirstChildOfClass("Sky")
		if daySky then
			daySky.Parent = nil
		end
		LightingController:SetMood(decor.Mood, 0)
		backdrop.Parent = Workspace
	end
	local function day()
		backdrop:Destroy()
		if daySky then
			daySky.Parent = Lighting
			daySky = nil
		end
	end

	local function lamp(
		cfg: { Brightness: number, Range: number, Color: string, At: Throws.Vec3 },
		around: Vector3,
		size: number
	)
		if not decor then
			return
		end
		local position = around + (right * cfg.At[1] + UP * cfg.At[2] + ahead * cfg.At[3]) * size
		local part = Instance.new("Part")
		part.Name = "ThrowLight"
		part.Transparency = 1
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Size = Vector3.one * 0.2
		part.Position = position
		local light = Instance.new("PointLight")
		light.Color = Color3.fromHex(cfg.Color)
		light.Brightness = cfg.Brightness
		light.Range = cfg.Range * size
		light.Parent = part
		part.Parent = Workspace
		table.insert(extras, part)
	end

	local releaseAt, chaseAt, pierceAt = at.Release, at.Chase, at.Pierce
	local catchAt, blastAt = at.Catch, line.BlastAt
	local markAt = at.Mark or catchAt
	local plate = Throws.Plate
	local frozen = plate.Dark + plate.Light
	local leaveAt = releaseAt + 0.05 -- la lame quitte la main sur l'image figée
	local throughAt = pierceAt + frozen -- elle ressort de l'animal
	local plantSeconds = 0.1
	local recall = definition.Recall
	local recallAt, caughtAt = catchAt + recall.At, catchAt + recall.At + recall.Seconds
	local cross = flight.Cross
	local againAt = markAt + cross.Hang + cross.PassSeconds / 2 -- Cross : elle retraverse l'animal

	local function bodyAt(t: number): Vector3
		if t >= catchAt then
			return land
		end
		return sky - UP * stage.Fall * t
	end

	-- Boomerang : à plat, elle tourne autour de son milieu `middle`
	local function flat(middle: Vector3, t: number): CFrame
		return CFrame.new(middle)
			* CFrame.Angles(0, -t * kind.Turns * math.pi * 2, 0)
			* CFrame.lookAlong(Vector3.zero, ahead)
			* CFrame.Angles(-math.pi / 2, 0, 0)
			* CFrame.Angles(0, math.pi / 2, 0)
			* CFrame.new(0, -reach / 2, 0)
	end
	local boomerang = kind.Kind == "Boomerang"

	-- Cross : où elle fait demi-tour, et où elle finit
	local turnAt = prey + (ahead * 0.8 + right * 0.55 + UP * 0.6).Unit * cross.Out * scale
	local endGround = ground - (ahead * 0.35 + right).Unit * cross.Out2 * scale
	endGround = Vector3.new(math.clamp(endGround.X, -halfLane, halfLane), ground.Y, endGround.Z)
	local crossEnd = pointed(
		endGround - (endGround - prey).Unit * bladeLong * (1 - flight.PlantDepth) * bladeScale,
		(endGround - prey).Unit,
		0
	)

	-- Entre l'impact et le rappel
	local function restAt(t: number): CFrame
		if boomerang then
			local orbit = flight.Boomerang
			local since = t - throughAt
			local angle = since * orbit.Turns * math.pi * 2
			local out = ahead * math.cos(angle) + right * math.sin(angle)
			local far = math.max(radius * 0.75, orbit.Orbit * scale)
			local spot = prey + out * far + UP * math.sin(angle * 0.7) * orbit.Wave * scale
			focus = prey:Lerp(spot, math.clamp(since / orbit.JoinSeconds, 0, 1))
			return flat(focus, t)
		elseif kind.Kind == "Bounce" then
			local u = math.clamp((t - throughAt) / math.max(recallAt - throughAt, 0.01), 0, 1)
			local from = prey - way * reach
			local top = prey:Lerp(land, 0.6) + UP * flight.Bounce.Height * scale
			local spot = from:Lerp(top, 1 - (1 - u) ^ 2.4)
			local spin = CFrame.fromAxisAngle(right, (t - throughAt) * flight.Bounce.Turns * math.pi * 2)
			return CFrame.new(spot) * spin * pointed(Vector3.zero, way, 0).Rotation
		elseif kind.Kind == "Cross" then
			local leave = math.clamp((t - throughAt) / cross.OutSeconds, 0, 1)
			local from = prey - way * reach * 0.5
			local exit = (turnAt - prey).Unit
			local away = pointed(from:Lerp(turnAt, 1 - (1 - leave) ^ 2), exit, 0)
			local back = (endGround - prey).Unit
			local hangFrom = markAt - 0.1
			if t < markAt + cross.Hang then
				-- Elle pivote en l'air, pointe vers lui
				local u = math.clamp((t - hangFrom) / (cross.Hang + 0.1), 0, 1)
				return away:Lerp(pointed(turnAt, (prey - turnAt).Unit, 0), u * u * (3 - 2 * u))
			end
			local u = math.clamp((t - markAt - cross.Hang) / cross.PassSeconds, 0, 1)
			if u < 0.5 then
				return pointed(turnAt:Lerp(prey, u * 2), (prey - turnAt).Unit, 0)
			end
			return pointed(prey, back, 0):Lerp(crossEnd, u * 2 - 1)
		end
		local u = math.clamp((t - throughAt) / plantSeconds, 0, 1)
		return pointed(prey - way * reach * 0.5, way, 0):Lerp(planted, u)
	end

	-- Où est la lame, une fois lâchée
	local function bladeAt(t: number): CFrame
		local spin = (t - leaveAt) * kind.Turns * math.pi * 2
		if t < throughAt then
			local spot
			if t < chaseAt then
				-- Image figée devant la main, puis elle s'arrache
				local hang = math.clamp((t - leaveAt) / frozen, 0, 1)
				local burst = math.clamp((t - leaveAt - frozen) / math.max(chaseAt - leaveAt - frozen, 0.01), 0, 1)
				spot = thrownFrom + way * (CREEP[1] * hang + CREEP[2] * burst * burst)
			else
				local u = math.clamp((t - chaseAt) / (pierceAt - chaseAt), 0, 1)
				local from = thrownFrom + way * (CREEP[1] + CREEP[2])
				local to = if boomerang then prey else prey - way * reach * (if kind.Kind == "Bounce" then 1 else 0.5)
				spot = from:Lerp(to, u ^ kind.Power)
				if boomerang then
					spot += right * flight.Boomerang.Bow * 4 * u * (1 - u)
				end
			end
			focus = spot
			return if boomerang and t >= chaseAt then flat(spot, t) else pointed(spot, way, spin)
		elseif t < recallAt then
			return restAt(t)
		end
		-- Rappel : elle revient en tournoyant dans la main
		local u = math.clamp((t - recallAt) / (caughtAt - recallAt), 0, 1)
		local from, goal = restAt(recallAt), held:HandCFrame()
		local position = from.Position:Lerp(goal.Position, u) + UP * 4 * flight.Return.Height * u * (1 - u)
		local turn = CFrame.fromAxisAngle(right, -(1 - u) * flight.Return.Turns * math.pi * 2)
		return CFrame.new(position) * turn * from.Rotation:Lerp(goal.Rotation, u)
	end

	local now = 0
	local function follow()
		held:Fly(function()
			return bladeAt(now)
		end, 999)
	end

	local function anchorOf(name: string): (Vector3, Vector3)
		if name == "Prey" then
			return prey, ahead
		elseif name == "Blade" then
			return focus, way
		elseif name == "Face" then
			return (head :: BasePart).Position, ahead
		elseif name == "Hand" then
			return (hand :: BasePart).Position, ahead
		end
		return bodyAt(now), ahead
	end

	local function shotAt(t: number): Throws.Timed
		for index = #line.Shots, 1, -1 do
			if t >= line.Shots[index].At then
				return line.Shots[index]
			end
		end
		return line.Shots[1]
	end

	local function film(t: number)
		local timed = shotAt(t)
		local shot = timed.Shot
		local a = math.clamp((t - timed.At) / timed.Seconds, 0, 1)
		local u = ease(shot.Ease, a)
		local anchor, forward = anchorOf(shot.On)
		local side = forward:Cross(UP).Unit
		local over = side:Cross(forward)
		local size = if shot.On == "Prey" then frameScale elseif shot.On == "Blade" then bladeScale else 1
		local function place(v: Vector3): Vector3
			return (side * v.X + over * v.Y + forward * v.Z) * size
		end
		local eye = place(alongVec(shot.Eye, u))
		if shot.Orbit then
			eye = CFrame.Angles(0, math.rad(along(shot.Orbit, u)), 0) * eye
		end
		local from = anchor + eye
		from = Vector3.new(math.clamp(from.X, -halfLane, halfLane), math.max(from.Y, ground.Y + 0.5), from.Z)
		local roll = if shot.Roll then math.rad(along(shot.Roll, u)) else 0
		camera.FieldOfView = along(shot.Fov, u)
		camera.CFrame = CFrame.lookAt(from, anchor + place(alongVec(shot.Look, u)))
			* CFrame.Angles(0, 0, roll)
			* CameraShake.offset()
		if decor then
			skyBehind()
		end
	end

	-- Le corps : en suspens dans le ciel, puis posé dos à l'animal
	local function body(t: number)
		local facing = if t >= catchAt then -ahead else ahead
		root.CFrame = CFrame.lookAlong(bodyAt(t), facing)
	end

	-- L'animal : traversé, puis soulevé par la technique
	local fate = definition.Finish
	local function beast(t: number)
		if blasted then
			return
		end
		local hit = math.clamp((t - throughAt) / 0.07, 0, 1)
		local back = math.clamp((t - throughAt - 0.07) / 0.3, 0, 1)
		local push = hit * (1 - 0.6 * back)
		local rise = if at.Mark then math.clamp((t - markAt) / math.max(catchAt - markAt, 0.1), 0, 1) else 0
		local lift = fate.Lift * p.Height * (1 - (1 - rise) ^ 2)
		local shiver = if rise > 0 and rise < 1 then math.noise(t * 22, 5.3) * fate.Shiver * scale else 0
		local tilt = CFrame.fromAxisAngle(right, -math.rad(16) * push - math.rad(26) * fate.Lift * rise)
		animalRoot.CFrame = CFrame.new(
			animalBase.Position + ahead * push * p.Height * 0.22 + UP * lift + right * shiver
		) * tilt * animalBase.Rotation
	end

	local finish = Finish.new({
		Scene = definition,
		Character = character,
		Model = p.Model,
		Height = p.Height,
		Ground = ground,
		Prey = prey,
		Ahead = ahead,
		Scale = scale,
		Radius = radius,
		Awake = awake,
		BladeScale = bladeScale,
		MarkAt = markAt,
		CatchAt = catchAt,
		Total = line.Total,
		Tip = function()
			return held:TipPosition()
		end,
		Way = function()
			return way
		end,
	})

	local steps: { Sequencer.Step } = {}
	local function on(t: number?, run: () -> ())
		if t then
			table.insert(steps, { t = t, run = run })
		end
	end

	table.insert(steps, {
		t = 0,
		duration = line.Total,
		run = function()
			if warm then
				warm:Destroy()
			end
			local offset = (hand :: BasePart).CFrame:ToObjectSpace(held:HandCFrame())
			root.Anchored = true
			pose = DashPose.start(character, root, humanoid, { Offset = offset, Dual = false }, ThrowPoses, "Hold")
			held:SetSwinging(false)
			held:SetAura(at.Hand == nil) -- une lame simple n'a pas de plan pour s'éveiller
			-- Le fourreau boucherait les gros plans
			local scabbard = character:FindFirstChild("TrainingScabbard")
			for _, part in if scabbard then scabbard:GetDescendants() else {} do
				if part:IsA("BasePart") then
					part.Transparency = 1
				end
			end
			night()
			lamp(Throws.Lights.Sky, sky, 1)
			lamp(Throws.Lights.Prey, prey, scale)
		end,
		update = function(_a: number, t: number)
			now = t
			body(t)
			beast(t)
			finish:Step(t)
			film(t)
			if t >= chaseAt and t < pierceAt then
				manga:Rush(math.clamp((t - chaseAt) / 0.25, 0.25, 1), rushColor)
			elseif t >= pierceAt then
				manga:Rush(0, rushColor)
			end
			manga:Step()
		end,
	})

	-- Les yeux, puis la lame s'embrase
	on(at.Eyes, function()
		manga:Band(true)
		SoundController:Play("focus_enter")
	end)
	if at.Eyes then
		on((at.Hand or at.Coil) - 0.05, function()
			manga:Band(false)
		end)
	end
	on(if at.Hand then at.Hand + 0.1 else nil, function()
		held:SetAura(true)
		local light = Instance.new("PointLight")
		light.Color = bladeColor
		light.Range = 12
		light.Brightness = 4
		light.Parent = hand
		table.insert(extras, light)
		TweenService:Create(light, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Brightness = 1.2 }):Play()
		SoundController:Play("blade_draw")
		CameraShake.shake(0.12, 0.25)
	end)
	on(at.Coil, function()
		if pose then
			pose:To(definition.Poses.Coil, math.min(0.42, (releaseAt - at.Coil) * 0.7), DashPose.quintOut)
		end
		SoundController:Play("train_dash")
	end)
	on(at.Coil + (releaseAt - at.Coil) * 0.58, function()
		if pose then
			pose:Tremble(2.2, (releaseAt - at.Coil) * 0.42)
		end
	end)

	-- Le départ : image figée, puis elle s'arrache de la main
	on(releaseAt - 0.08, function() -- le geste est fini quand l'image se fige, même à basse cadence
		if pose then
			pose:To(definition.Poses.Release, 0.07, DashPose.sineInOut)
		end
	end)
	on(leaveAt, function()
		now = leaveAt
		thrownFrom = held:HandCFrame().Position
		way = (prey - thrownFrom).Unit
		flying = true
		follow()
		manga:Plate({ { Model = character } }, plate.Dark, plate.Light)
		SoundController:Play("blade_throw")
	end)
	on(leaveAt + frozen, function()
		finish:Moment("Loose", leaveAt + frozen)
		if not fate.Fire then
			held:SetSwinging(true) -- sa traînée la suit
		end
		CameraShake.shake(0.5, 0.25)
	end)
	on(chaseAt, function()
		manga:Cut()
		SoundController:Play("train_wave")
		held:SetScale(bladeScale)
		reach = bladeLong * bladeScale
	end)

	-- L'impact : elle le traverse et se plante derrière
	on(pierceAt, function()
		local actors: { Manga.Actor } = { { Model = p.Model } }
		local weapon = character:FindFirstChild("TrainingBlade")
		if weapon then
			table.insert(actors, { Model = weapon, Color = bladeColor })
		end
		manga:Plate(actors, plate.Dark, plate.Light, if fate.Shock then nil else -7, bladeColor)
		SoundController:Play("slash_light", nil, 0.8)
	end)
	on(throughAt, function()
		finish:Moment("Pass", throughAt)
	end)
	local function struck(where: Vector3)
		DashFx.dust(where, Throws.Dust)
		CameraShake.shake(0.55, 0.3)
		SoundController:Play("train_ground")
	end
	if kind.Kind == "Plant" then
		on(throughAt + plantSeconds, function()
			struck(plantAt)
		end)
	elseif kind.Kind == "Cross" then
		on(againAt, function()
			finish:Moment("Again", againAt)
		end)
		on(markAt + cross.Hang + cross.PassSeconds, function()
			struck(endGround)
		end)
	end

	-- La technique
	on(at.Mark, function()
		finish:Moment("Mark", markAt)
	end)

	-- Il se pose de dos et rappelle sa lame, sans se retourner
	on(catchAt, function()
		if pose then
			pose:To("Land", 0.01)
		end
		lamp(Throws.Lights.Land, land, 1)
		finish:Moment("Catch", catchAt)
		CameraShake.shake(0.4, 0.25)
		SoundController:Play("train_land")
	end)
	on(recallAt - 0.12, function()
		if pose then
			pose:To("Call", 0.2, DashPose.quintOut)
		end
	end)
	on(recallAt, function()
		held:SetScale(1)
		held:SetSwinging(true)
		returning = true
	end)
	on(caughtAt, function()
		flying, returning = false, false
		held:Catch()
		held:SetSwinging(false)
		if pose then
			pose:To("Caught", 0.12, DashPose.quintOut)
		end
		SoundController:Play("blade_catch")
		CameraShake.shake(0.2, 0.15)
	end)

	-- Le silence est fini
	on(blastAt, function()
		blasted = true
		finish:Moment("Blast", blastAt)
		manga:Flash(WHITE, 0.16)
		p.OnBlast()
	end)
	on(at.Far, function()
		finish:Moment("Far", at.Far)
	end)

	local scene = { Steps = steps, Seconds = line.Total } :: Scene
	function scene:Destroy()
		if not alive then
			return
		end
		alive = false
		day()
		if warm then
			warm:Destroy()
		end
		manga:Destroy()
		if pose then
			pose:Destroy()
			pose = nil
		end
		finish:Destroy()
		if flying or returning then
			held:SetScale(1)
			held:Catch()
		end
		held:SetAura(true)
		for _, item in extras do
			item:Destroy()
		end
	end
	return scene
end

return ThrowScene
