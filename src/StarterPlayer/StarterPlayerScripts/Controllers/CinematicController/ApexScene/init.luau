--!strict
-- Palier 5 (Config/Apex, doc 07 §C1) : la lame part, s'arrête à un souffle de l'animal, monte jusque dans l'espace,
-- retombe en feu, géante, et tranche l'image et le monde en deux. Les plans, ciels et durées sont des données ; ici on
-- les joue. Même interface que ThrowScene, dont on réutilise les outils (images d'impact, feu, techniques des lames).
-- Le résultat est déjà décidé par le serveur.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Apex = require(ReplicatedStorage.Config.Apex)
local BladeAuras = require(ReplicatedStorage.Config.BladeAuras)
local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local Impacts = require(ReplicatedStorage.Config.Impacts)
local ThrowPoses = require(ReplicatedStorage.Config.ThrowPoses)
local Throws = require(ReplicatedStorage.Config.Throws)
local World = require(ReplicatedStorage.Config.World)
local CameraShake = require(script.Parent.Parent.CameraShake)
local LightingController = require(script.Parent.Parent.LightingController)
local SoundController = require(script.Parent.Parent.SoundController)
local DashFx = require(script.Parent.Parent.DashController.DashFx)
local DashPose = require(script.Parent.Parent.DashController.DashPose)
local Sequencer = require(script.Parent.Sequencer)
local Stage = require(script.Parent.Stage)
local ThrowScene = require(script.Parent.ThrowScene)
local Elements = require(script.Parent.ThrowScene.Elements)
local Fire = require(script.Parent.ThrowScene.Fire)
local Impact = require(script.Parent.ThrowScene.Impact)
local Manga = require(script.Parent.ThrowScene.Manga)
local Air = require(script.Air)
local Bloom = require(script.Bloom)
local Clearing = require(script.Clearing)
local Giant = require(script.Giant)
local ScreenCut = require(script.ScreenCut)
local SkyPlate = require(script.SkyPlate)
local Space = require(script.Space)

local ApexScene = {}

local UP = Vector3.yAxis
local FALL_HIGH = 2000 -- le tunnel de la chute : assez haut pour que le sol ne se voie plus
local AWAY = 260 -- le joueur, hors des plans où il n'est pas, est tenu aussi haut
local CREEP = 1.2 -- la lame sort de la main de tant de studs pendant l'image figée

local function ease(name: string?, a: number): number
	if name == "Out" then
		return 1 - (1 - a) ^ 3
	elseif name == "In" then
		return a ^ 2.2
	end
	return a
end

local function smooth(a: number): number
	local x = math.clamp(a, 0, 1)
	return x * x * (3 - 2 * x)
end

local function along(list: { number }, a: number): number
	return list[1] + (list[#list] - list[1]) * a
end

local function alongVec(list: { Apex.Vec3 }, a: number): Vector3
	local first, last = list[1], list[#list]
	return Vector3.new(first[1], first[2], first[3]):Lerp(Vector3.new(last[1], last[2], last[3]), a)
end

-- La lame (le long de +Y) pointée vers `way`
local function pointed(at: Vector3, way: Vector3, spin: number): CFrame
	local side = if math.abs(way.Y) > 0.98 then Vector3.xAxis else UP
	return CFrame.lookAlong(at, way, side) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, spin, 0)
end

-- nil : le personnage ne peut pas la jouer (la scène habituelle la remplace)
function ApexScene.new(p: ThrowScene.Params): ThrowScene.Scene?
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
	local afar = p.From ~= nil
	local line = Apex.timeline(afar)
	local at = line.At
	local stage, cut = Throws.Stage, Apex.Cut
	local palette = Impacts.Blades[p.BladeId] or Impacts.Blades.PocketKnife
	local hero = Impacts.hero(p.BladeId)
	local rushColor = Color3.fromHex(palette.B)

	-- Repères : droite, haut, vers l'animal
	local ahead = p.Ahead.Unit
	local right = ahead:Cross(UP)
	local scale = math.min(Cinematic.scaleFor(p.Height), stage.MaxScale)
	local ground = p.Spot
	local prey = ground + UP * (p.Height / 2)
	local halfLane = World.Lane.Width / 2 - stage.WallMargin
	local frame, box = p.Model:GetBoundingBox()
	local long = math.max(box.X, box.Z, p.Height * 0.8)
	local front = (math.abs(frame.RightVector:Dot(ahead)) * box.X + math.abs(frame.LookVector:Dot(ahead)) * box.Z) / 2 -- demi-longueur de l'animal, vue du joueur
	local radius = math.max(stage.Circle * scale, long * stage.Around)
	local frameScale = math.max(scale, long / stage.Frame.Long, p.Height / stage.Frame.Height)
	local sky = ground - ahead * stage.Sky.Back * scale + UP * stage.Sky.Height * scale
	sky = Vector3.new(math.clamp(sky.X, -halfLane + 4, halfLane - 4), sky.Y, sky.Z)
	if p.From then
		sky = p.From
	end
	local land = ground - ahead * (radius + stage.Land.Back) + right * stage.Land.Side + UP * p.GroundOffset
	local way = (prey - sky).Unit
	local animalBase = animalRoot.CFrame
	local pair = held:IsPair()

	-- La lame : sa longueur de base, et celle qu'elle a en ce moment
	local bladeLong = held:Length() -- en Lancer, son vol l'a déjà agrandie
	local length = bladeLong
	-- Une hache ou une faux prend bien plus de place qu'une épée de même longueur : plus petite dans les gros plans
	local bulk = 1
	local worn = character:FindFirstChild("TrainingBlade")
	if worn and worn:IsA("Model") then
		local size = worn:GetExtentsSize() / worn:GetScale()
		local wide = size.X + size.Y + size.Z - math.max(size.X, size.Y, size.Z) - math.min(size.X, size.Y, size.Z)
		bulk = math.clamp(Apex.Blade.Slim * bladeLong / wide, Apex.Blade.Least, 1)
	end
	local function stretch(studs: number)
		length = studs
		held:SetScale(studs / bladeLong)
	end
	local stopTip = prey - ahead * (front + Apex.Stop.Gap) -- où sa pointe s'arrête
	local space = Space.new(ground + UP * Apex.Space.High, right, ahead, palette, hero)
	local home = space:At({ 0, 0, 0 })
	local plantAt = ground + ahead * front * 2 * Apex.Blade.GiantBehind
	local giant = Giant.new(p.BladeId, pair, ahead, Color3.fromHex(palette.Paper))
	local clouds = Air.clouds(stopTip)
	clouds.Parent = nil
	local tunnel = Air.tunnel({ palette.A, palette.B, palette.Paper })

	local manga = Manga.new(camera, p.Gui)
	local impact = Impact.new(camera, p.Gui, p.BladeId)
	local plate = SkyPlate.new()
	local screenCut = ScreenCut.new(palette.A)
	local images = Impacts.images(p.BladeId)
	local more = Elements.images(definition.Finish.Elements)
	table.move(images, 1, #images, #more + 1, more)
	local warm: Instance? = Fire.warm(p.Gui, true, more)

	local pose: DashPose.Handle? = nil
	local comet: Fire.Comet? = nil
	local extras: { Instance } = {}
	local live: { Elements.Live } = {}
	local letGo: ((dir: Vector3?) -> ())? = nil -- éclats suspendus de l'arrêt
	local flying = false
	local thrownFrom, thrownLeft = sky, sky
	local focus = sky -- milieu de la lame, que suit la caméra
	local restore: (() -> ())? = nil -- le décor caché pour les grands plans
	local hole: Instance? = nil -- le trou de lumière dans le ciel, au-dessus de la lame géante
	local gone = false -- l'animal a disparu
	local alive = true

	local releaseAt, chaseAt, stopAt, climbAt = at.Release or 0, at.Chase, at.Stop, at.Climb
	local soarAt, spaceAt, turnAt, diveAt = at.Soar, at.Space, at.Turn, at.Dive
	local fallAt, belowAt, hitAt, blastAt, planetAt = at.Fall, at.Below, at.Hit, at.Blast, at.Planet
	local backAt = at.Back or at.Scar
	local leaveAt = if afar then 0 else releaseAt + 0.05
	local lineAt = blastAt - cut.LineSeconds - cut.HoldSeconds
	local burstAt = blastAt + cut.BlastAt
	local raiseAt = stopAt + (climbAt - stopAt) * Apex.Stop.RaiseAt
	local flipAt = turnAt + (diveAt - turnAt) * Apex.Space.TurnAt
	local struckAt = planetAt + 0.12
	local back = Apex.Back
	local backSeconds = line.Total - backAt
	local fallBackAt, caughtAt = backAt + back.FallAt * backSeconds, backAt + back.CaughtAt * backSeconds

	-- Lumière et ciel du jeu : remplacés plan par plan, rendus à la fin
	local daySky: Sky? = nil
	local moodNow: string? = nil
	local function light(name: string, seconds: number)
		if moodNow ~= name then
			moodNow = name
			LightingController:SetMood(Apex.Moods[name], seconds)
		end
	end
	local function night()
		daySky = Lighting:FindFirstChildOfClass("Sky")
		if daySky then
			daySky.Parent = nil
		end
	end

	local function bodyAt(t: number): Vector3
		if t >= backAt then
			return land
		elseif t >= climbAt then
			return sky + UP * AWAY
		end
		return sky - UP * stage.Fall * math.min(t, stopAt)
	end

	-- Où est la lame. `which` : 1 la main droite, -1 l'autre, en miroir
	local dive = (space.Hit - space:At(Apex.Space.Rise.To)).Unit
	local function bladeAt(t: number, which: number): CFrame
		local main = which > 0
		local gap = right * which * length * Apex.Blade.Twin * (if pair then 0.5 else 0)
		local function put(middle: Vector3, look: Vector3, spin: number): CFrame
			if main then
				focus = middle
			end
			return pointed(middle + gap - look * length / 2, look, spin)
		end
		if t < stopAt then
			-- Image figée devant la main, puis droit sur l'animal
			local thrown = if main then thrownFrom else thrownLeft
			local hang = math.clamp((t - leaveAt) / Impacts.Seconds.Loose, 0, 1)
			local u = math.clamp((t - chaseAt) / (stopAt - chaseAt), 0, 1) ^ 1.8
			local spin = (t - leaveAt) * definition.Flight.Turns * math.pi * 2 * (1 - u)
			local from = thrown + way * (CREEP * (if afar then 0 else hang) + length / 2)
			return put(from:Lerp(stopTip - way * length / 2, u), way, spin)
		elseif t < climbAt then
			-- Arrêt net : elle vibre ; puis elle se dresse, descend d'un rien et prend son élan
			local shiver = Apex.Stop.Shiver * (1 + 4 * smooth((t - raiseAt) / (climbAt - raiseAt)))
			local shake = Vector3.new(math.noise(t * 31, 1.7), math.noise(t * 29, 8.1), 0) * shiver * 2
			local up = smooth((t - raiseAt) / (climbAt - raiseAt))
			local look = way:Lerp(UP, up).Unit
			local middle = stopTip - way * length / 2
			return put(middle:Lerp(stopTip - ahead * length * 0.25, up) - UP * Apex.Stop.Sink * up + shake, look, 0)
		elseif t < soarAt then
			local u = (t - climbAt) / (soarAt - climbAt)
			local from = stopTip - ahead * length * 0.25 - UP * Apex.Stop.Sink
			return put(from + UP * Apex.Climb.First * u ^ Apex.Climb.Power, UP, u * 4)
		elseif t < spaceAt then
			local u = (t - soarAt) / (spaceAt - soarAt)
			local high = Apex.Climb.First + (Apex.Climb.Top - Apex.Climb.First) * u
			return put(stopTip - ahead * length * 0.25 + UP * high, UP, u * Apex.Climb.Spin * math.pi * 2)
		elseif t < diveAt then
			local rise = Apex.Space.Rise
			local u = math.clamp((t - spaceAt) / (flipAt - spaceAt), 0, 1)
			local spin = (t - spaceAt) * rise.Turns * math.pi * 2
			local look = UP
			if t >= flipAt then
				-- Elle bascule, d'abord lentement, et s'arrête net vers le monde
				local turn = smooth((t - flipAt) / (diveAt - flipAt - 0.25))
				local axis = UP:Cross(dive).Unit
				look = CFrame.fromAxisAngle(axis, math.acos(math.clamp(UP:Dot(dive), -1, 1)) * turn) * UP
			end
			return put(space:At(rise.From):Lerp(space:At(rise.To), 1 - (1 - u) ^ 2), look, spin)
		elseif t < fallAt then
			local u = ((t - diveAt) / (fallAt - diveAt)) ^ 2.4
			return put(space:At(Apex.Space.Rise.To):Lerp(space.Hit, u * 0.9), dive, u * 5)
		elseif t < belowAt then
			return put(ground + UP * FALL_HIGH, -UP, (t - fallAt) * Apex.Climb.Spin * 2 * math.pi)
		elseif t < fallBackAt then
			-- La géante a pris sa place : la vraie attend, hors de vue
			return put(ground + UP * FALL_HIGH, -UP, 0)
		end
		if afar then
			local leave = Apex.Away
			local u = math.clamp((t - backAt - leave.At * backSeconds) / leave.Seconds, 0, 1)
			local from = ground + UP * length * 0.3
			local out = (UP * leave.Up - ahead * leave.Back) * scale
			return put(from + out * u * u, out.Unit, u * 8)
		end
		-- Elle retombe du ciel en tournoyant, dans la main
		local u = math.clamp((t - fallBackAt) / (caughtAt - fallBackAt), 0, 1)
		local goal = held:HandCFrame(not main)
		local high = goal.Position + UP * back.High * (1 - u) + (ahead * 10 + right * which * 3) * (1 - u)
		if main then
			focus = high
		end
		return CFrame.new(high) * CFrame.fromAxisAngle(right, (1 - u) * back.Turns * math.pi * 2) * goal.Rotation
	end

	local now = 0
	local function follow()
		held:Fly(
			function()
				return bladeAt(now, 1)
			end,
			999,
			function()
				return bladeAt(now, -1)
			end
		)
	end

	-- L'animal : il tremble devant la pointe, puis la géante l'aspire
	local function beast(t: number)
		if gone then
			return
		end
		local lift, shiver = 0, 0
		if t >= stopAt and t < soarAt then
			shiver = 0.05
		elseif t >= belowAt and t < hitAt then
			local u = (t - belowAt) / (hitAt - belowAt)
			lift = Apex.Below.Lift * p.Height * u * u
			shiver = Apex.Below.Shiver * u
		end
		local shake = (right * math.noise(t * 23, 5.3) + ahead * math.noise(t * 27, 2.9)) * 2 * shiver * scale
		animalRoot.CFrame = animalBase + UP * lift + shake
	end

	local function anchorOf(name: string): Vector3
		if name == "Prey" then
			return prey
		elseif name == "Blade" then
			return focus
		elseif name == "Space" then
			return home
		elseif name == "Face" then
			return (head :: BasePart).Position
		elseif name == "Hand" then
			return (hand :: BasePart).Position
		end
		return bodyAt(now)
	end

	local scarWay = CFrame.Angles(0, math.rad(-4), 0) * ahead
	local function film(t: number)
		local timed = line.Shots[1]
		for _, item in line.Shots do
			if t >= item.At then
				timed = item
			end
		end
		local shot = timed.Shot
		local a = math.clamp((t - timed.At - timed.Hold) / (timed.Seconds - timed.Hold), 0, 1)
		if shot.Id == "Hit" then
			a = 0 -- l'image est prise en photo : plus rien ne bouge
		end
		local u = ease(shot.Ease, a)
		local size = if shot.On == "Prey" then frameScale else 1
		size += (frameScale - 1) * (shot.Room or 0)
		local forward = ahead
		if shot.On == "Blade" then
			forward = if t < stopAt then way elseif shot.Id == "Dive" then dive else ahead
		end
		local side = forward:Cross(UP).Unit
		local over = side:Cross(forward)
		local function place(v: Vector3): Vector3
			return (side * v.X + over * v.Y + forward * v.Z) * size
		end
		local anchor = anchorOf(shot.On)
		local eye = place(alongVec(shot.Eye, u))
		if shot.Orbit then
			eye = CFrame.Angles(0, math.rad(along(shot.Orbit, u)), 0) * eye
		end
		local from = anchor + eye
		if not shot.Free then
			from = Vector3.new(math.clamp(from.X, -halfLane, halfLane), math.max(from.Y, ground.Y + 0.6), from.Z)
		end
		from = Stage.offHub(from)
		local roll = if shot.Roll then math.rad(along(shot.Roll, u)) else 0
		local still = t >= hitAt + timed.Hold and shot.Id == "Hit"
		camera.FieldOfView = along(shot.Fov, u) * impact.Zoom
		camera.CFrame = CFrame.lookAt(from, anchor + place(alongVec(shot.Look, u)))
			* CFrame.Angles(0, 0, roll + impact.Roll)
			* (if still then CFrame.identity else CameraShake.offset())
		camera.Focus = CFrame.new(anchor) -- Roblox ne dessine que ce qui est près de ce point
		plate:Paint(
			camera,
			shot.Sky[1],
			shot.Sky[#shot.Sky],
			a,
			if shot.Stars then along(shot.Stars, a) else 0,
			if shot.Cut
				then {
					Dir = scarWay,
					Sky = "DawnHalf",
					Open = math.clamp((t - timed.At) / Apex.Scar.OpenSeconds, 0.2, 1),
				}
				else nil
		)
		light(shot.Mood, 0)
		if shot.MoodTo and a > 0.45 then
			light(shot.MoodTo, timed.Seconds * 0.5)
		end
	end

	-- Les silhouettes d'une image d'impact : l'acteur, puis la lame
	local function cast(who: Instance): { Impact.Actor }
		local actors: { Impact.Actor } = { { Model = who } }
		for _, name in { "TrainingBlade", "TrainingBladeL" } do
			local weapon = character:FindFirstChild(name)
			if weapon then
				table.insert(actors, { Model = weapon, Blade = true })
			end
		end
		return actors
	end
	local function struck(): { Impact.Actor }
		local actors: { Impact.Actor } = { { Model = p.Model } }
		for _, model in if giant then giant.Models else {} do
			table.insert(actors, { Model = model, Blade = true })
		end
		return actors
	end

	-- Tout explose : le sol se soulève en couronnes, une colonne perce le ciel, la technique de la lame rejoue en géant
	local function blast(t: number)
		gone = true
		Stage.hide(p.Model)
		p.OnBlast()
		local cfg = Apex.Blast
		local stay = line.Total - t + 0.5
		for _, ring in cfg.Rings do
			task.delay(ring.At, function()
				if alive then
					DashFx.ring(ground, ring, stay, -ahead, character)
				end
			end)
		end
		DashFx.cracks(ground, ahead, cfg.Cracks, stay, Color3.fromHex(palette.A), character)
		DashFx.waves(cfg.Waves, ground, prey, ahead)
		DashFx.bits(ground, cfg.Bits, character)
		DashFx.dust(ground, cfg.Dust)
		table.insert(extras, Bloom.burst(prey, hero, palette, cfg.Bloom.Size * scale, cfg.Bloom.Seconds, 6))
		table.insert(
			extras,
			Bloom.pillar(ground, UP, palette, cfg.Pillar.Width * scale, cfg.Pillar.Height, cfg.Pillar.Stay)
		)
		if definition.Finish.Fire then
			local fire = Throws.RingOfFire.Blast
			table.insert(extras, Fire.burst(ground, fire.Width * scale * Throws.Awake.Blast * Throws.Awake.FarBlast))
			return
		end
		local ok, made = pcall(Elements.far, definition.Finish.Elements or {}, definition.Colors, {
			BladeId = p.BladeId,
			Character = character,
			Model = p.Model,
			Height = p.Height,
			Ground = ground,
			Prey = prey,
			Ahead = ahead,
			Scale = scale,
			Radius = radius,
			Awake = true,
			BladeScale = Apex.Blade.Throw / bladeLong,
			MarkAt = t,
			CatchAt = t + 1,
			Tip = function()
				return held:TipPosition()
			end,
			Way = function()
				return way
			end,
		}, t)
		if ok then
			for _, item in made do
				table.insert(live, item)
			end
		else
			warn(`[ApexScene] {p.BladeId} : {made}`)
		end
	end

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
				warm = nil
			end
			held:SetSwinging(false)
			held:SetAura(true)
			if not afar then
				local offset = (hand :: BasePart).CFrame:ToObjectSpace(held:HandCFrame())
				root.Anchored = true
				pose = DashPose.start(character, root, humanoid, { Offset = offset, Dual = pair }, ThrowPoses, "Hold")
				local scabbard = character:FindFirstChild("TrainingScabbard")
				for _, part in if scabbard then scabbard:GetDescendants() else {} do
					if part:IsA("BasePart") then
						part.Transparency = 1
					end
				end
			end
			night()
		end,
		update = function(_a: number, t: number)
			now = t
			if not afar then
				root.CFrame = CFrame.lookAlong(bodyAt(t), if t >= backAt then -ahead else ahead)
			end
			if flying then
				bladeAt(t, 1) -- la caméra suit la lame de cette image, pas de la précédente
			end
			beast(t)
			if giant and t >= belowAt and t < planetAt then
				local u = math.clamp((t - belowAt) / (hitAt - belowAt), 0, 1) ^ Apex.Below.Power
				local tip = plantAt + UP * (Apex.Below.From + (Apex.Below.To - Apex.Below.From) * u) * frameScale
				giant:Place(if t >= hitAt then plantAt - UP * Apex.Blade.Giant * Apex.Blade.GiantSink else tip)
			end
			if t >= spaceAt and t < fallAt then
				space:Drift(t - spaceAt)
				space:Sun(smooth((t - spaceAt) / (turnAt - spaceAt)))
			elseif t >= struckAt then
				space:Drift(t - spaceAt)
				space:Step(t - struckAt)
			end
			local burning = comet
			if burning then
				if t < belowAt then
					local look = if t < fallAt then dive else (ahead * 0.02 - UP).Unit -- jamais tout à fait droit : le feu a besoin d'un côté
					burning:Step(t, focus + look * length * 0.62, look, length * 0.16)
				else
					burning:Destroy()
					comet = nil
				end
			end
			for _, item in live do
				if item.Step then
					item.Step(t, 0)
				end
			end
			film(t)
			tunnel:Step(t, ground + UP * FALL_HIGH, t >= fallAt and t < belowAt)
			local rush = if t >= chaseAt and t < stopAt
				then 1
				elseif t >= climbAt and t < soarAt then 0.8
				elseif t >= diveAt and t < fallAt then (t - diveAt) / (fallAt - diveAt)
				else 0
			manga:Rush(rush, rushColor)
			manga:Step()
			impact:Step()
		end,
	})

	-- Les yeux, l'élan, le départ
	on(at.Eyes, function()
		manga:Band(true)
		SoundController:Play("scene_eyes")
	end)
	on(at.Coil, function()
		manga:Band(false)
		if pose then
			pose:To(definition.Poses.Coil, 0.5, DashPose.quintOut)
		end
		SoundController:Play("scene_charge", nil, nil, leaveAt - at.Coil)
	end)
	on(if at.Coil then at.Coil + (releaseAt - at.Coil) * 0.5 else nil, function()
		if pose then
			pose:Tremble(2.6, (releaseAt - at.Coil) * 0.5)
		end
	end)
	on(if afar then nil else releaseAt - 0.08, function()
		if pose then
			pose:To(definition.Poses.Release, 0.07, DashPose.sineInOut)
		end
	end)
	on(leaveAt, function()
		now = leaveAt
		flying = true
		if afar then
			thrownFrom, thrownLeft = sky, sky
			way = (stopTip - sky).Unit
			follow()
			stretch(Apex.Blade.Throw)
			held:SetSwinging(true)
			return
		end
		thrownFrom, thrownLeft = held:HandCFrame().Position, held:HandCFrame(true).Position
		way = (stopTip - thrownFrom).Unit
		follow()
		impact:Play("Loose", cast(character), thrownFrom)
		SoundController:Play("scene_loose")
	end)
	on(if afar then nil else leaveAt + Impacts.Seconds.Loose, function()
		held:SetSwinging(true)
		CameraShake.shake(0.6, 0.25)
	end)
	on(chaseAt, function()
		impact:Cut()
		stretch(Apex.Blade.Throw)
		SoundController:Play("scene_chase", nil, nil, stopAt - chaseAt)
	end)

	-- Le temps s'arrête
	on(stopAt, function()
		held:SetSwinging(false)
		manga:Flash(Color3.fromHex(palette.Paper), 0.2)
		SoundController:Play("apex_stop")
		letGo = DashFx.float(ground, Apex.Stop.Float, -ahead)
		local clear = Apex.Clearing
		restore = Clearing.make(
			ground,
			ahead,
			clear.Back * frameScale,
			front + clear.Front * frameScale,
			clear.Arches,
			World.Lane.Width / 2
		)
	end)
	on(raiseAt, function()
		SoundController:Play("apex_raise", nil, nil, climbAt - raiseAt)
	end)
	on(climbAt, function()
		held:SetSwinging(true)
		clouds.Parent = Workspace
		if letGo then
			letGo(-UP)
			letGo = nil
		end
		DashFx.waves(Throws.Shock.Waves, ground, prey, ahead)
		DashFx.dust(ground, Apex.Blast.Dust)
		CameraShake.shake(1, 0.45)
		SoundController:Play("apex_climb")
	end)
	on(soarAt, function()
		CameraShake.shake(0.5, spaceAt - soarAt)
		SoundController:Play("apex_soar", nil, nil, spaceAt - soarAt)
	end)

	-- Entre le sol et l'espace, un éclair de couleur cache le saut de la caméra
	local jump = Apex.Jump
	for _, item in
		{
			{ At = spaceAt, Color = palette.Paper, Seconds = 0.35 },
			{ At = belowAt, Color = palette.B, Seconds = 0.2 },
			{ At = planetAt, Color = palette.Paper, Seconds = 0.25 },
			{ At = backAt, Color = palette.Paper, Seconds = 0.25 },
		}
	do
		on(item.At - jump.Before, function()
			manga:Flash(Color3.fromHex(item.Color), item.Seconds, jump.Hold)
		end)
	end

	-- Le silence, puis la chute
	on(spaceAt, function()
		clouds:Destroy()
		CameraShake.clear()
		held:SetSwinging(false)
		stretch(Apex.Blade.Space * bulk)
		SoundController:Play("apex_space")
	end)
	on(flipAt, function()
		SoundController:Play("apex_turn")
	end)
	on(diveAt - 0.22, function()
		comet = Fire.comet()
		manga:Flash(Color3.fromHex(palette.B), 0.15)
		CameraShake.shake(0.9, 0.5)
		SoundController:Play("apex_dive", nil, nil, fallAt - diveAt + 0.22)
	end)
	on(fallAt, function()
		stretch(Apex.Blade.Fall * bulk)
		CameraShake.shake(0.7, belowAt - fallAt + 0.3)
		SoundController:Play("apex_fall", nil, nil, belowAt - fallAt)
	end)

	-- L'ombre, l'impact, l'écran tranché
	on(belowAt, function()
		stretch(Apex.Blade.Throw)
		if giant then
			giant:Place(plantAt + UP * Apex.Below.From * frameScale)
			giant:Show(true)
		end
		letGo = DashFx.float(ground, Apex.Stop.Float, -ahead)
		local over = Apex.Below.Hole
		hole = Bloom.glow(ground + UP * over.High + ahead * over.Ahead, BladeAuras.Textures.Glow, {
			{ Color = over.Colors[1], Size = over.Size, Clear = 0 },
			{ Color = over.Colors[2], Size = over.Size * 0.62, Clear = 0 },
			{ Color = over.Colors[3], Size = over.Size * 0.36, Clear = 0 },
		})
		CameraShake.clear()
		CameraShake.shake(0.25, 0.4)
		SoundController:Play("apex_below", nil, nil, hitAt - belowAt)
	end)
	on(belowAt + (hitAt - belowAt) * 0.5, function()
		CameraShake.shake(0.9, 0.8)
	end)
	on(hitAt - Impacts.ReadyBefore, function()
		impact:Ready("Apex", struck(), prey)
	end)
	on(hitAt, function()
		if letGo then
			letGo(nil)
			letGo = nil
		end
		CameraShake.clear()
		impact:Play("Apex", struck(), prey)
		SoundController:Play("apex_hit")
	end)
	on(hitAt + Impacts.Seconds.Apex + cut.ShootAt, function()
		impact:Cut()
		screenCut:Shoot()
	end)
	on(lineAt, function()
		screenCut:Line()
		SoundController:Play("apex_cut")
	end)
	on(blastAt, function()
		screenCut:Open()
	end)
	on(burstAt, function()
		blast(burstAt)
		CameraShake.shake(2, 1)
		SoundController:Play("apex_blast")
	end)

	-- Vu de l'espace
	on(planetAt, function()
		if giant then
			giant:Show(false)
		end
		if hole then
			hole:Destroy()
		end
		CameraShake.clear()
		SoundController:Play("apex_planet")
	end)
	on(struckAt, function()
		space:Strike()
		CameraShake.shake(0.5, 0.8)
	end)

	-- De dos, le ciel fendu
	on(backAt, function()
		CameraShake.clear()
		CameraShake.shake(0.5, 0.4)
		-- La technique de la lame a fait son temps : rien devant le ciel fendu
		for _, item in live do
			item.Destroy()
		end
		table.clear(live)
		SoundController:Play("apex_scar")
		if pose then
			pose:To("Land", 0.01)
			SoundController:Play("scene_land")
		end
	end)
	on(backAt + back.CallAt * backSeconds, function()
		if pose then
			pose:To("Call", 0.22, DashPose.quintOut)
		end
	end)
	on(fallBackAt, function()
		stretch(if afar then Apex.Blade.Throw else bladeLong)
		held:SetSwinging(true)
		SoundController:Play("scene_recall")
	end)
	on(if afar then nil else caughtAt, function()
		held:SetSwinging(false)
		flying = false
		held:Catch()
		if pose then
			pose:To("Caught", 0.12, DashPose.quintOut)
		end
		SoundController:Play("scene_grab")
		CameraShake.shake(0.3, 0.2)
	end)
	on(backAt + back.AgainAt * backSeconds, function()
		SoundController:Play("scene_hold", nil, nil, line.Total - backAt - back.AgainAt * backSeconds)
	end)
	if not afar then
		on(leaveAt - Impacts.ReadyBefore, function()
			impact:Ready("Loose", cast(character), prey)
		end)
	end

	local scene = { Steps = steps, Seconds = line.Total } :: ThrowScene.Scene
	function scene:Destroy()
		if not alive then
			return
		end
		alive = false
		if daySky then
			daySky.Parent = Lighting
			daySky = nil
		end
		if warm then
			warm:Destroy()
		end
		if pose then
			pose:Destroy()
			pose = nil
		end
		if comet then
			comet:Destroy()
		end
		if giant then
			giant:Destroy()
		end
		if letGo then
			letGo(nil)
		end
		if restore then
			restore()
		end
		if hole then
			hole:Destroy()
		end
		held:SetSwinging(false)
		if flying then
			flying = false
			held:SetScale(1)
			held:Catch()
		end
		held:SetAura(true)
		for _, item in live do
			item.Destroy()
		end
		for _, item in extras do
			item:Destroy()
		end
		clouds:Destroy()
		tunnel:Destroy()
		space:Destroy()
		plate:Destroy()
		screenCut:Destroy()
		manga:Destroy()
		impact:Destroy()
	end
	return scene
end

return ApexScene
