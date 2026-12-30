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
local Impacts = require(ReplicatedStorage.Config.Impacts)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Strikes = require(ReplicatedStorage.Config.Strikes)
local Theme = require(ReplicatedStorage.Config.Theme)
local ThrowPoses = require(ReplicatedStorage.Config.ThrowPoses)
local Throws = require(ReplicatedStorage.Config.Throws)
local World = require(ReplicatedStorage.Config.World)
local RollMath = require(ReplicatedStorage.Shared.RollMath)
local AmbientController = require(script.Parent.Parent.AmbientController)
local CameraShake = require(script.Parent.Parent.CameraShake)
local LightingController = require(script.Parent.Parent.LightingController)
local SoundController = require(script.Parent.Parent.SoundController)
local DashFx = require(script.Parent.Parent.DashController.DashFx)
local DashPose = require(script.Parent.Parent.DashController.DashPose)
local HeldBlade = require(script.Parent.Parent.TrainingController.Blade)
local Sequencer = require(script.Parent.Sequencer)
local Stage = require(script.Parent.Stage)
local Clearing = require(script.Parent.ApexScene.Clearing)
local SkyPlate = require(script.Parent.ApexScene.SkyPlate)
local Toon = require(script.Parent.Toon)
local Elements = require(script.Elements)
local Finish = require(script.Finish)
local Fire = require(script.Fire)
local Impact = require(script.Impact)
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
	From: Vector3?, -- mode Lancer : la lame, déjà en vol, arrive de là ; le joueur ne bouge pas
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
local TWIN_GAP = 3 -- mode Lancer : écart entre deux lames jumelles qui arrivent (studs)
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
	local afar = p.From ~= nil
	local line = Throws.timeline(definition, p.Tier, awake, afar)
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
	local boxFrame, box = p.Model:GetBoundingBox()
	-- Demi-épaisseur de l'animal dans une direction
	local function girth(dir: Vector3): number
		return math.abs(boxFrame.RightVector:Dot(dir)) * box.X / 2
			+ math.abs(boxFrame.UpVector:Dot(dir)) * box.Y / 2
			+ math.abs(boxFrame.LookVector:Dot(dir)) * box.Z / 2
	end
	local long = math.max(box.X, box.Z, p.Height * 0.8)
	local radius = math.max(stage.Circle * scale, long * stage.Around)
	local frameScale = math.max(scale, long / stage.Frame.Long, p.Height / stage.Frame.Height) -- recul de la caméra autour de lui
	local sky = ground - ahead * stage.Sky.Back * scale + UP * stage.Sky.Height * scale
	sky = Vector3.new(math.clamp(sky.X, -halfLane + 4, halfLane - 4), sky.Y, sky.Z)
	if p.From then
		sky = p.From
	end
	local land = ground - ahead * (radius + stage.Land.Back) + right * stage.Land.Side + UP * p.GroundOffset
	local way = (prey - sky).Unit -- ligne de tir
	local animalBase = animalRoot.CFrame
	local bladeLong = (held:TipPosition() - held:GripCFrame().Position).Magnitude
	local reach = bladeLong -- longueur en ce moment : elle grandit en vol

	-- La lame plantée derrière lui, sur le cercle
	local bladeScale = kind.Scale * (if awake then Throws.Awake.Grow else 1)
	local lean = math.rad(flight.PlantLean)
	local into = ahead * math.sin(lean) - UP * math.cos(lean)
	-- Jamais plantée dans l'animal ni collée à lui : à côté, avec de l'air entre les deux, et du côté opposé à la
	-- caméra du coup (elle est à droite) pour ne pas le cacher
	local aside = girth(right) + bladeLong * bladeScale * flight.Aside
	local flank = if math.abs(ground.X - right.X * aside) <= halfLane then -1 else 1
	local plantAt = ground + ahead * radius * flight.PlantAhead + right * flank * aside
	local drops, soars, dashes = kind.Kind == "Drop", kind.Kind == "Soar", kind.Kind == "Dash"
	local judges = kind.Kind == "Judge"
	if drops or soars then
		-- Elle tombe du ciel : presque droite, juste derrière lui
		local tilt = math.rad(flight.Drop.Lean)
		into = ahead * math.sin(tilt) - UP * math.cos(tilt)
		local past = math.max(radius * flight.Drop.Plant, girth(ahead) + bladeLong * bladeScale * flight.Aside)
		plantAt = ground + ahead * past + right * flank * aside
	end
	local planted = pointed(plantAt - into * bladeLong * (1 - flight.PlantDepth) * bladeScale, into, 0)
	-- Judge : où elle attend (sa prise), et sa taille là-haut. Pointe en bas, son plat face à la caméra
	local verdict = flight.Judge
	local zenith = prey + UP * verdict.Height * scale
	local giant = verdict.Scale * scale
	local function hanging(grip: Vector3, down: Vector3): CFrame
		return CFrame.fromMatrix(grip, down:Cross(right).Unit, down, right)
	end
	if judges then
		local tilt = math.rad(verdict.Lean)
		into = ahead * math.sin(tilt) - UP * math.cos(tilt)
		plantAt = ground + ahead * radius * verdict.Plant
		planted = hanging(plantAt - into * bladeLong * (1 - verdict.Depth) * giant, into)
	end
	local pair = held:IsPair()

	local manga = Manga.new(camera, p.Gui)
	local impact = Impact.new(camera, p.BladeId)
	local toon = Toon.new(camera, Impacts.Blades[p.BladeId] or Impacts.Blades.PocketKnife)
	local span = math.max(long * 0.62, p.Height * 0.72) -- la « portée » des effets : la taille de l'animal
	local function strike(moment: string, t: number, point: Vector3, wide: number?)
		toon:Play(moment, t, {
			Point = point,
			Ground = Vector3.new(point.X, ground.Y, point.Z),
			Way = way,
			Reach = wide or span,
			Models = { p.Model },
		})
	end
	local warm: Instance? = Fire.warm(p.Gui, Elements.images(definition.Finish.Elements))
	local pose: DashPose.Handle? = nil
	local extras: { Instance } = {}
	local flying, returning = false, false
	local thrownFrom, thrownLeft = sky, sky
	local focus = sky -- ce que suit la caméra de la lame
	local blasted = false
	local restore: (() -> ())? = nil -- remet les rochers et les arches
	local walkers = false -- les animaux du couloir sont cachés par la scène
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
	local plate: SkyPlate.SkyPlate? = nil -- ou un ciel complet, sans bord, d'où qu'on regarde
	if decor and not decor.Plate then
		local foot = Instance.new("Attachment")
		foot.Axis = UP
		foot.Position = UP * Throws.Sky.Foot
		foot.Parent = backdrop
		local top = Instance.new("Attachment")
		top.Axis = UP
		top.Position = UP * (Throws.Sky.Foot + Throws.Sky.Reach)
		top.Parent = backdrop
		local keys = { ColorSequenceKeypoint.new(0, Color3.fromHex(decor.Colors[1])) }
		local spread = Throws.Sky.Height / Throws.Sky.Reach
		for index, hex in decor.Colors do
			table.insert(keys, ColorSequenceKeypoint.new(decor.At[index] * spread, Color3.fromHex(hex)))
		end
		table.insert(keys, ColorSequenceKeypoint.new(1, Color3.fromHex(decor.Colors[#decor.Colors])))
		local ribbon = Instance.new("Beam")
		ribbon.Attachment0, ribbon.Attachment1 = foot, top
		ribbon.Width0, ribbon.Width1 = Throws.Sky.Width, Throws.Sky.Width
		ribbon.FaceCamera = true
		ribbon.LightInfluence = 0
		ribbon.Segments = Throws.Sky.Segments
		ribbon.Transparency = NumberSequence.new(0)
		ribbon.Color = ColorSequence.new(keys)
		ribbon.Parent = backdrop
	end
	local function skyBehind(t: number)
		if plate and decor and decor.Plate then
			local high = if at.Omen and t >= at.Omen and t < at.Quake then 1 else 0 -- des étoiles, là-haut
			plate:Paint(camera, decor.Plate, decor.Plate, 0, high)
			return
		end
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
		if decor.Plate then
			plate = SkyPlate.new()
		end
	end
	-- La même nuit, plus claire : le joueur se lit devant l'explosion
	local function brighten()
		if not decor then
			return
		end
		local mood = table.clone(decor.Mood)
		local lighting = table.clone(mood.Lighting)
		local ambient = decor.End or Throws.EndLight.Ambient
		lighting.Ambient, lighting.OutdoorAmbient = ambient, ambient
		mood.Lighting = lighting
		LightingController:SetMood(mood, Throws.EndLight.Seconds)
	end
	local function day()
		backdrop:Destroy()
		if plate then
			plate:Destroy()
			plate = nil
		end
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
		light.Brightness = cfg.Brightness * (decor.Lamp or 1)
		light.Range = cfg.Range * size
		light.Parent = part
		part.Parent = Workspace
		table.insert(extras, part)
	end

	local releaseAt, chaseAt, pierceAt = at.Release or 0, at.Chase, at.Pierce
	local catchAt, burstAt = at.Catch, line.BlastAt
	local blastAt = burstAt + Strikes.Seconds.Blast -- l'explosion suit le trait
	local markAt = at.Omen or at.Mark or catchAt -- la technique commence quand le ciel s'ouvre
	local frozen = Strikes.Seconds.Loose
	local leaveAt = if afar then 0 else releaseAt + 0.05 -- la lame quitte la main sur l'image figée
	local creep = if afar then { 0, 0 } else CREEP
	local throughAt = pierceAt + Strikes.Seconds.Pierce -- elle ressort de l'animal
	local plantSeconds = 0.1
	local recall = definition.Recall
	local recallAt, caughtAt = catchAt + recall.At, catchAt + recall.At + recall.Seconds
	local homeward = Throws.Afar.Return
	if afar then
		recallAt = catchAt + homeward.At
		if definition.Finish.Toss then
			-- Elle repart pendant qu'il est en l'air : jamais une lame à côté de l'animal couché
			recallAt = math.max(throughAt + plantSeconds + Strikes.Toss.Stay, catchAt - Strikes.Toss.Leave)
		end
		caughtAt = recallAt + homeward.Seconds
	end
	local cross = flight.Cross
	local againAt = markAt + cross.Hang + cross.PassSeconds / 2 -- Cross : elle retraverse l'animal
	local dash, soar = flight.Dash, flight.Soar
	local fallAt = catchAt - soar.DownSeconds - 0.05 -- Soar : elle retombe, la technique s'achève avec elle
	local flipAt = (at.Mark or 0) + verdict.TurnDelay -- Judge : elle se retourne et grandit

	local function bodyAt(t: number): Vector3
		if t >= catchAt then
			return land
		elseif judges and t >= at.Omen then
			return sky + UP * 500 -- hors de vue : la caméra regarde partout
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

	-- Cross : où elle fait demi-tour, et où elle finit. `which` : 1 la main droite, -1 l'autre lame, en miroir
	type Turn = { Turn: Vector3, Ground: Vector3, End: CFrame }
	local function turnOf(which: number): Turn
		local turnAt = prey + (ahead * 0.8 + right * 0.55 * which + UP * 0.6).Unit * cross.Out * scale
		local endGround = ground - (ahead * 0.35 + right * which).Unit * cross.Out2 * scale
		endGround = Vector3.new(math.clamp(endGround.X, -halfLane, halfLane), ground.Y, endGround.Z)
		local back = (endGround - prey).Unit
		return {
			Turn = turnAt,
			Ground = endGround,
			End = pointed(endGround - back * bladeLong * (1 - flight.PlantDepth) * bladeScale, back, 0),
		}
	end
	local turns = { [1] = turnOf(1), [-1] = turnOf(-1) }

	-- Haches : manche par-dessus tête, autour de leur milieu ; droites à l'instant `goal`
	local function tumbled(frame: CFrame, t: number, goal: number): CFrame
		if not kind.Tumble then
			return frame
		end
		local middle = CFrame.new(frame * Vector3.new(0, reach / 2, 0))
		return middle * CFrame.fromAxisAngle(right, (goal - t) * kind.Tumble * math.pi * 2) * middle:Inverse() * frame
	end

	-- Dash : points de l'étoile qu'elle trace autour de l'animal
	local function starAt(index: number): Vector3
		if index == 0 then
			return prey + (ahead + UP * 0.25).Unit * dash.Out * scale
		end
		local angle = math.rad(dash.Step) * index
		local out = ahead * math.cos(angle) + right * math.sin(angle)
		return prey + (out + UP * (if index % 2 == 0 then 0.55 else 0.05)) * dash.Out * scale
	end

	-- Le coup passe à côté de l'animal, jamais au travers : l'éclat dit « touché », pas la lame dans son corps
	local function beside(which: number): Vector3
		return prey + right * (if pair or kind.Kind == "Cross" then which else flank) * aside
	end
	-- Où elle s'arrête au moment du coup : la pointe au contact. `share` : part de sa longueur devant son centre
	local function contact(aim: Vector3, share: number): Vector3
		return prey - aim * (reach * share + girth(aim) * flight.Touch)
	end

	-- Judge : du vol jusqu'au sol, en passant par le ciel
	local function verdictAt(t: number): CFrame
		if t >= at.Quake then
			return planted
		end
		local turn = math.clamp((t - flipAt) / verdict.TurnSeconds, 0, 1)
		turn = turn * turn * (3 - 2 * turn)
		if t < flipAt then
			-- Droit vers le ciel, de plus en plus lente
			local up = 1 - (1 - math.clamp((t - throughAt) / verdict.UpSeconds, 0, 1)) ^ 2
			local from = beside(1) - way * reach * 0.5
			local look = way:Lerp(UP, math.min(up * 2.5, 1)).Unit
			return pointed(from:Lerp(zenith, up), look, 0):Lerp(hanging(zenith, UP), math.clamp(up * 2 - 1, 0, 1))
		end
		-- Elle bascule comme l'aiguille d'une horloge, face à la caméra
		local bob = UP * math.sin((t - flipAt) * 2.2) * 0.8 * scale * turn
		local rise = math.clamp((t - at.Judge) / (at.Smite - at.Judge), 0, 1)
		local top = zenith + UP * verdict.Windup * scale * rise * rise * (3 - 2 * rise)
		if t < at.Smite then
			return CFrame.fromAxisAngle(ahead, math.pi * (1 - turn)) * hanging(Vector3.zero, -UP) + top + bob
		end
		local fall = math.clamp((t - at.Smite) / (at.Quake - at.Smite), 0, 1)
		return hanging(top + bob, -UP):Lerp(planted, fall ^ verdict.Power)
	end

	-- Entre l'impact et le rappel
	local function restAt(t: number, which: number): CFrame
		local main = which > 0
		if judges then
			return verdictAt(t)
		end
		if boomerang then
			local orbit = flight.Boomerang
			local since = t - throughAt
			local angle = since * orbit.Turns * math.pi * 2 + (if main then 0 else math.pi)
			local out = ahead * math.cos(angle) + right * math.sin(angle)
			local far = math.max(radius * 0.75, orbit.Orbit * scale)
			local spot = prey + out * far + UP * math.sin(angle * 0.7) * orbit.Wave * scale
			local joined = beside(which):Lerp(spot, math.clamp(since / orbit.JoinSeconds, 0, 1))
			if main then
				focus = joined
			end
			return flat(joined, t)
		elseif kind.Kind == "Bounce" then
			local u = math.clamp((t - throughAt) / math.max(recallAt - throughAt, 0.01), 0, 1)
			local from = contact(way, 1)
			local top = prey:Lerp(land, 0.6) + UP * flight.Bounce.Height * scale
			local spot = from:Lerp(top, 1 - (1 - u) ^ 2.4)
			local spin = CFrame.fromAxisAngle(right, (t - throughAt) * flight.Bounce.Turns * math.pi * 2)
			return CFrame.new(spot) * spin * pointed(Vector3.zero, way, 0).Rotation
		elseif kind.Kind == "Cross" then
			local leave = math.clamp((t - throughAt) / cross.OutSeconds, 0, 1)
			local near = beside(which)
			local from = near - way * reach * 0.5
			local turnAt = turns[which].Turn
			local exit = (turnAt - near).Unit
			local away = pointed(from:Lerp(turnAt, 1 - (1 - leave) ^ 2), exit, 0)
			local back = (turns[which].Ground - near).Unit
			local hangFrom = markAt - 0.1
			if t < markAt + cross.Hang then
				-- Elle pivote en l'air, pointe vers lui
				local u = math.clamp((t - hangFrom) / (cross.Hang + 0.1), 0, 1)
				return away:Lerp(pointed(turnAt, (near - turnAt).Unit, 0), u * u * (3 - 2 * u))
			end
			local u = math.clamp((t - markAt - cross.Hang) / cross.PassSeconds, 0, 1)
			if u < 0.5 then
				return pointed(turnAt:Lerp(near, u * 2), (near - turnAt).Unit, 0)
			end
			return pointed(near, back, 0):Lerp(turns[which].End, u * 2 - 1)
		end
		if dashes then
			local passes = kind.Passes or 1
			local leave = math.clamp((t - throughAt) / cross.OutSeconds, 0, 1)
			if t < markAt then
				return pointed((beside(which) - way * reach * 0.5):Lerp(starAt(0), 1 - (1 - leave) ^ 2), way, 0)
			end
			local each = (catchAt - markAt) * dash.Share / passes
			local index = math.floor((t - markAt) / each)
			if index < passes then
				-- Un trait à travers lui, puis un arrêt net, déjà tournée vers le suivant
				local u = math.clamp((t - markAt - index * each) / (each * dash.Move), 0, 1)
				local from, to = starAt(index), starAt(index + 1)
				if index == passes - 1 then
					return pointed(from, (prey - from).Unit, 0):Lerp(planted, u)
				end
				local off = (to - from):Cross(UP).Unit
				local heart = prey + off * (girth(off) + bladeLong * bladeScale * flight.Aside)
				local spot = if u < 0.5 then from:Lerp(heart, u * 2) else heart:Lerp(to, u * 2 - 1)
				local look = if u < 1 then to - from else prey - to
				return pointed(spot, look.Unit, 0)
			end
			return planted
		elseif soars then
			local away = math.clamp((t - throughAt) / soar.UpSeconds, 0, 1)
			local top = prey + UP * soar.Height * scale + ahead * 8 * scale
			if t < fallAt then
				local from = beside(which) - way * reach * 0.5
				local spot = from:Lerp(top, 1 - (1 - away) ^ 2)
				return tumbled(pointed(spot, way:Lerp(UP, math.min(away * 2.5, 1)).Unit, 0), t, fallAt)
			end
			local fall = math.clamp((t - fallAt) / soar.DownSeconds, 0, 1)
			return pointed(top, into, 0):Lerp(planted, fall * fall)
		end
		local u = math.clamp((t - throughAt) / plantSeconds, 0, 1)
		if drops then
			return pointed(beside(which) - into * reach * 0.5, into, 0):Lerp(planted, u)
		end
		return pointed(beside(which) - way * reach * 0.5, way, 0):Lerp(planted, u)
	end

	-- Où est la lame, une fois lâchée
	local function bladeAt(t: number, which: number): CFrame
		local main = which > 0
		local thrown = if main then thrownFrom else thrownLeft
		local spin = (t - leaveAt) * kind.Turns * math.pi * 2
		if t < throughAt then
			local spot
			if t < chaseAt then
				-- Image figée devant la main, puis elle s'arrache
				local hang = math.clamp((t - leaveAt) / frozen, 0, 1)
				local burst = math.clamp((t - leaveAt - frozen) / math.max(chaseAt - leaveAt - frozen, 0.01), 0, 1)
				spot = thrown + way * (creep[1] * hang + creep[2] * burst * burst)
			else
				local u = math.clamp((t - chaseAt) / (pierceAt - chaseAt), 0, 1)
				local from = thrown + way * (creep[1] + creep[2])
				if drops then
					-- Elle monte hors de vue, puis tombe, pointe en bas
					local cfg = flight.Drop
					local apex = prey - into * cfg.Apex * scale
					local goal = contact(into, 1)
					if u < cfg.Climb then
						return pointed(from:Lerp(apex, u / cfg.Climb), UP, spin)
					end
					focus = apex:Lerp(goal, ((u - cfg.Climb) / (1 - cfg.Climb)) ^ (kind.Power + 0.6))
					return pointed(focus, into, spin)
				end
				local to = contact(way, if boomerang then 0.5 else 1)
				spot = from:Lerp(to, u ^ kind.Power)
				if boomerang then
					spot += right * which * flight.Boomerang.Bow * 4 * u * (1 - u)
				end
			end
			if main then
				focus = spot
			end
			if boomerang and t >= chaseAt then
				return flat(spot, t)
			end
			return tumbled(pointed(spot, way, spin), math.min(t, pierceAt), pierceAt)
		elseif t < recallAt then
			return restAt(t, which)
		end
		-- Rappel : elle revient en tournoyant dans la main
		local u = math.clamp((t - recallAt) / (caughtAt - recallAt), 0, 1)
		if afar then
			-- …ou s'arrache et file vers la base, par-dessus la caméra
			local rest = restAt(recallAt, which)
			local home = (UP * homeward.Up - ahead * homeward.Back) * scale
			local turn = CFrame.fromAxisAngle(right, -u * flight.Return.Turns * math.pi * 2)
			return CFrame.new(rest.Position + home * u * u) * turn * rest.Rotation
		end
		local from, goal = restAt(recallAt, which), held:HandCFrame(not main)
		local position = from.Position:Lerp(goal.Position, u) + UP * 4 * flight.Return.Height * u * (1 - u)
		local turn = CFrame.fromAxisAngle(right, -(1 - u) * flight.Return.Turns * math.pi * 2)
		return CFrame.new(position) * turn * from.Rotation:Lerp(goal.Rotation, u)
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

	-- Judge : sa taille, du vol à la main
	local size = bladeScale
	local function resize(t: number)
		if not judges or t < throughAt or t >= caughtAt then
			return
		end
		local grow = math.clamp((t - flipAt) / verdict.TurnSeconds, 0, 1)
		local wanted = bladeScale + (giant - bladeScale) * (1 - (1 - grow) ^ 3)
		if t >= recallAt and not afar then
			wanted = giant + (1 - giant) * math.clamp((t - recallAt) / (caughtAt - recallAt), 0, 1)
		end
		if math.abs(wanted - size) > size * 0.01 then
			size = wanted
			held:SetScale(size)
			reach = bladeLong * size
		end
	end

	local function anchorOf(name: string): (Vector3, Vector3)
		if name == "Prey" or (afar and name == "Body") then
			return prey, ahead
		elseif name == "Blade" then
			return focus, way
		elseif name == "Sky" then
			return bladeAt(now, 1).Position, ahead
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
		local a = math.clamp((t - timed.At - timed.Hold) / (timed.Seconds - timed.Hold), 0, 1)
		local u = ease(shot.Ease, a)
		local anchor, forward = anchorOf(shot.On)
		local side = forward:Cross(UP).Unit
		local over = side:Cross(forward)
		local far = if shot.On == "Prey"
			then frameScale
			elseif shot.On == "Blade" then bladeScale
			elseif shot.On == "Sky" then scale
			else 1
		far += (frameScale - 1) * (shot.Room or 0) -- un gros animal fait une grosse explosion : un peu de recul
		local function place(v: Vector3): Vector3
			return (side * v.X + over * v.Y + forward * v.Z) * far
		end
		local eye = place(alongVec(shot.Eye, u))
		if shot.Orbit then
			eye = CFrame.Angles(0, math.rad(along(shot.Orbit, u)), 0) * eye
		end
		local from = anchor + eye
		local across = if shot.Free then from.X else math.clamp(from.X, -halfLane, halfLane)
		from = Stage.offHub(Vector3.new(across, math.max(from.Y, ground.Y + 0.5), from.Z))
		local roll = if shot.Roll then math.rad(along(shot.Roll, u)) else 0
		camera.FieldOfView = along(shot.Fov, u) * impact.Zoom
		camera.CFrame = CFrame.lookAt(from, anchor + place(alongVec(shot.Look, u)))
			* CFrame.Angles(0, 0, roll + impact.Roll)
			* CameraShake.offset()
		if judges then
			camera.Focus = CFrame.new(anchor) -- Roblox ne dessine bien que ce qui est près de ce point
		end
		if decor then
			skyBehind(t)
		end
	end

	-- Le corps : en suspens dans le ciel, puis posé dos à l'animal
	local function body(t: number)
		local facing = if t >= catchAt then -ahead else ahead
		root.CFrame = CFrame.lookAlong(bodyAt(t), facing)
	end

	-- L'animal : traversé, puis soulevé par la technique
	local fate = definition.Finish
	local toss = Strikes.Toss
	local spine = animalBase.LookVector
	-- Il retombe le ventre et le museau vers la caméra du plan suivant
	local lie = math.rad(toss.Lie) * (if spine:Cross(UP):Dot(ahead) >= 0 then 1 else -1)
	local face = math.rad(toss.Face) * (if ahead:Cross(spine).Y >= 0 then 1 else -1)
	-- Jusqu'où il descend sous son milieu, une fois couché : il touche le sol, il ne flotte pas
	local under = 0
	if fate.Toss then
		local down = CFrame.fromAxisAngle(spine, lie) * CFrame.new(-prey)
		for _, part in p.Model:GetDescendants() do
			if part:IsA("BasePart") and part.Transparency < 1 then
				local frame, half = down * part.CFrame, part.Size / 2
				local deep = math.abs(frame.RightVector.Y) * half.X
					+ math.abs(frame.UpVector.Y) * half.Y
					+ math.abs(frame.LookVector.Y) * half.Z
				under = math.max(under, deep - frame.Y)
			end
		end
	end
	local lying = Vector3.new(prey.X, ground.Y + under * (1 - toss.Sink), prey.Z)
	-- Projeté : il monte, fait un tour, retombe sur le flanc et rebondit un peu
	local function tossed(t: number)
		local since = math.max(t - throughAt, 0)
		local a = math.min(since / toss.Seconds, 1)
		local middle = prey:Lerp(lying, a)
			+ ahead * toss.Back * p.Height * a
			+ UP * toss.Up * p.Height * 4 * a * (1 - a)
		local hop = math.clamp((since - toss.Seconds) / toss.BounceSeconds, 0, 1)
		middle += UP * toss.Bounce * p.Height * 4 * hop * (1 - hop)
		local settle = math.clamp((a - 0.45) / 0.55, 0, 1)
		local down = CFrame.fromAxisAngle(UP, face * settle) * CFrame.fromAxisAngle(spine, lie * settle * settle)
		if t >= burstAt then
			middle += right * math.sin(t * toss.Tremble[1]) * toss.Tremble[2] * p.Height -- il tremble avant d'éclater
		end
		local flip = CFrame.fromAxisAngle(right, -toss.Turns * math.pi * 2 * a)
		animalRoot.CFrame = CFrame.new(middle) * flip * down * CFrame.new(-prey) * animalBase
	end
	local function beast(t: number)
		if blasted then
			return
		end
		if fate.Toss then
			tossed(t)
			return
		end
		local hit = math.clamp((t - throughAt) / 0.07, 0, 1)
		local back = math.clamp((t - throughAt - 0.07) / 0.3, 0, 1)
		local push = hit * (1 - 0.6 * back)
		local rise = if at.Mark then math.clamp((t - markAt) / math.max(catchAt - markAt, 0.1), 0, 1) else 0
		local lift = fate.Lift * p.Height * (1 - (1 - rise) ^ 2)
		if at.Quake then
			lift *= 1 - math.clamp((t - at.Quake) / 0.08, 0, 1) -- la lame géante le rabat au sol
		end
		local shiver = if rise > 0 and rise < 1 then math.noise(t * 22, 5.3) * fate.Shiver * scale else 0
		local tip = math.min(fate.Lift, 0.9)
		local since = math.max(t - throughAt, 0)
		local wobble = math.rad(13) * math.exp(-3.4 * since) * math.sin(since * 19) -- il tangue, comme un jouet
		local tilt = CFrame.fromAxisAngle(right, -math.rad(16) * push - math.rad(26) * tip * rise + wobble)
		animalRoot.CFrame = CFrame.new(
			animalBase.Position + ahead * push * p.Height * 0.22 + UP * lift + right * shiver
		) * tilt * animalBase.Rotation
	end

	local marks = table.clone(at) -- pour les effets : l'impact commence une fois son image passée
	if at.Quake then
		marks.Quake = at.Quake + Impacts.Seconds.Smite
	end
	local finish = Finish.new({
		Scene = definition,
		BladeId = p.BladeId,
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
		At = marks,
		BlastAt = blastAt,
		RecallAt = recallAt,
		Afar = afar,
		Zenith = zenith,
		Blade = function()
			return bladeAt(now, 1), size
		end,
	})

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
			held:SetSwinging(false)
			if not afar then
				local offset = (hand :: BasePart).CFrame:ToObjectSpace(held:HandCFrame())
				root.Anchored = true
				pose = DashPose.start(character, root, humanoid, { Offset = offset, Dual = pair }, ThrowPoses, "Hold")
				held:SetAura(at.Hand == nil) -- une lame simple n'a pas de plan pour s'éveiller
				-- Le fourreau boucherait les gros plans
				local scabbard = character:FindFirstChild("TrainingScabbard")
				for _, part in if scabbard then scabbard:GetDescendants() else {} do
					if part:IsA("BasePart") then
						part.Transparency = 1
					end
				end
			end
			night()
			lamp(Throws.Lights.Sky, sky, 1)
			lamp(Throws.Lights.Prey, prey, scale)
		end,
		update = function(_a: number, t: number)
			now = t
			if not afar then
				body(t)
			end
			beast(t)
			resize(t)
			film(t)
			finish:Step(t) -- après la caméra : les pics s'écartent de son regard
			if t >= leaveAt and t < pierceAt then
				local frame = bladeAt(t, 1)
				toon:Fly(t, frame * Vector3.new(0, reach, 0), frame.UpVector, reach)
			elseif at.Smite and t >= at.Smite and t < at.Quake then
				manga:Rush(math.clamp((t - at.Smite) / 0.2, 0.25, 1), rushColor)
			elseif t >= pierceAt then
				toon:Land()
				manga:Rush(0, rushColor)
			end
			toon:Step(t)
			manga:Step()
			impact:Step()
		end,
	})

	-- Les yeux, puis la lame s'embrase
	on(at.Eyes, function()
		manga:Band(true)
		SoundController:Play("scene_eyes")
	end)
	if at.Eyes then
		on((at.Hand or at.Coil or 0) - 0.05, function()
			manga:Band(false)
		end)
	end
	on(if at.Hand then at.Hand + 0.1 else nil, function()
		held:SetAura(true)
		local light = Instance.new("PointLight")
		light.Color = bladeColor
		light.Range = 12
		local lamps = if decor then decor.Lamp or 1 else 1
		light.Brightness = 4 * lamps
		light.Parent = hand
		table.insert(extras, light)
		TweenService:Create(light, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Brightness = 1.2 * lamps }):Play()
		SoundController:Play("scene_draw")
		CameraShake.shake(0.12, 0.25)
	end)
	local voice = fate.Voice or {}
	on(at.Wings, function()
		if pose then
			pose:To(definition.Poses.Wings or "Hold", 0.45, DashPose.quintOut)
		end
		SoundController:Play(voice.Wings)
		CameraShake.shake(0.35, 0.4)
	end)
	on(at.Coil, function()
		if pose then
			pose:To(definition.Poses.Coil, math.min(0.42, (releaseAt - at.Coil) * 0.7), DashPose.quintOut)
		end
		SoundController:Play("scene_charge", nil, nil, leaveAt - at.Coil)
	end)
	on(if at.Coil then at.Coil + (releaseAt - at.Coil) * 0.58 else nil, function()
		if pose then
			pose:Tremble(2.2, (releaseAt - at.Coil) * 0.42)
		end
	end)

	-- Le départ : image figée, puis elle s'arrache de la main
	on(
		if afar then nil else releaseAt - 0.08,
		function() -- le geste est fini quand l'image se fige, même à basse cadence
			if pose then
				pose:To(definition.Poses.Release, 0.07, DashPose.sineInOut)
			end
		end
	)
	on(leaveAt, function()
		now = leaveAt
		flying = true
		if afar then
			-- Elle arrive : la lame jumelle à côté d'elle
			thrownFrom, thrownLeft = sky, sky - right * TWIN_GAP
			follow()
			return
		end
		thrownFrom, thrownLeft = held:HandCFrame().Position, held:HandCFrame(true).Position
		way = (prey - thrownFrom).Unit
		follow()
		strike("Loose", leaveAt, thrownFrom, 4)
		SoundController:Play("scene_loose")
	end)
	local looseAt = if afar then 0.02 else leaveAt + frozen
	on(looseAt, function()
		finish:Moment("Loose", looseAt)
		if not fate.Fire then
			held:SetSwinging(true) -- sa traînée la suit
		end
		CameraShake.shake(0.5, 0.25)
		SoundController:Play("scene_spin")
	end)
	on(chaseAt, function()
		SoundController:Play("scene_chase", nil, nil, pierceAt - chaseAt)
		held:SetScale(bladeScale)
		reach = bladeLong * bladeScale
	end)

	-- L'impact : elle le traverse et se plante derrière
	on(pierceAt, function()
		strike("Pierce", pierceAt, prey)
		held:SetSwinging(false) -- elle repart vers la caméra : sa traînée barrerait l'écran
		-- Les autres animaux du couloir passeraient devant l'attaque
		if not walkers and AmbientController:IsVisible() then
			AmbientController:SetVisible(false)
			walkers = true
		end
		SoundController:Play("scene_pierce")
	end)
	-- Sonné, jusqu'à la suite
	local function dizzy(from: number)
		toon:Play("Dizzy", from, {
			Point = prey,
			Ground = ground,
			Way = way,
			Reach = span,
			Until = burstAt,
			Follow = function()
				return p.Model:GetBoundingBox().Position
			end,
		})
	end
	on(throughAt, function()
		finish:Moment("Pass", throughAt)
		if fate.Toss then
			return -- il est en l'air : sonné une fois retombé
		end
		dizzy(throughAt)
	end)
	on(if fate.Toss then throughAt + Strikes.Toss.Seconds else nil, function()
		strike("Thud", throughAt + Strikes.Toss.Seconds, p.Model:GetBoundingBox().Position)
		SoundController:Play("scene_land")
		CameraShake.shake(0.35, 0.2)
		dizzy(throughAt + Strikes.Toss.Seconds)
	end)
	local function struck(where: Vector3)
		strike("Plant", now, where, 4)
		CameraShake.shake(0.55, 0.3)
		SoundController:Play("scene_plant")
	end
	if kind.Kind == "Plant" or drops then
		on(throughAt + plantSeconds, function()
			struck(plantAt)
		end)
	elseif kind.Kind == "Cross" then
		on(againAt, function()
			finish:Moment("Again", againAt)
		end)
		on(markAt + cross.Hang + cross.PassSeconds, function()
			for which, turn in turns do
				if which > 0 or pair then
					struck(turn.Ground)
				end
			end
		end)
	elseif dashes then
		on(catchAt - (catchAt - markAt) * (1 - dash.Share), function()
			struck(plantAt)
		end)
	elseif soars then
		on(throughAt + soar.UpSeconds * 0.3, function()
			-- Une lame qui part en fusée : son sifflement finit pile quand la technique commence
			if voice.Soar then
				SoundController:Play(voice.Soar, nil, nil, math.max(markAt - throughAt - soar.UpSeconds * 0.3, 0.2))
			else
				SoundController:Play("scene_soar")
			end
		end)
		on(fallAt + soar.DownSeconds, function()
			struck(plantAt)
			DashFx.waves(Throws.Shock.Waves, ground, prey, ahead)
			CameraShake.shake(1.1, 0.35)
			SoundController:Play("scene_crash")
		end)
	end

	if judges then
		on(throughAt + 0.12, function()
			SoundController:Play("scene_soar")
			local clear = Throws.Clearing
			local decorBack = Clearing.make(
				ground,
				ahead,
				clear.Back * frameScale,
				radius + clear.Front,
				clear.Arches,
				World.Lane.Width / 2
			)
			restore = decorBack
		end)
		on(flipAt, function()
			SoundController:Play(voice.Aegis)
			CameraShake.shake(0.4, 0.5)
		end)
		on(at.Judge, function()
			SoundController:Play(voice.Judge)
		end)
		on(at.Smite, function()
			SoundController:Play(voice.Fall, nil, nil, at.Quake - at.Smite)
		end)
		-- L'image d'impact, puis le sol qui éclate
		on(at.Quake, function()
			impact:Play("Smite", cast(p.Model), prey)
			SoundController:Play(voice.Smite)
		end)
		on(at.Quake + Impacts.Seconds.Smite, function()
			impact:Cut()
			finish:Moment("Quake", at.Quake + Impacts.Seconds.Smite)
			DashFx.dust(plantAt, Throws.Dust)
			manga:Flash(WHITE, 0.18)
		end)
	end

	-- La technique
	on(if at.Mark then markAt else nil, function()
		finish:Moment("Mark", markAt)
	end)

	-- Il se pose de dos et rappelle sa lame, sans se retourner
	on(catchAt, function()
		brighten()
		finish:Moment("Catch", catchAt)
		if afar then
			return
		end
		if pose then
			pose:To("Land", 0.01)
		end
		lamp(Throws.Lights.Land, land, 1)
		CameraShake.shake(0.4, 0.25)
		SoundController:Play("scene_land")
	end)
	on(recallAt - 0.12, function()
		if pose then
			pose:To("Call", 0.2, DashPose.quintOut)
		end
	end)
	on(recallAt, function()
		if not afar then
			held:SetScale(1)
		end
		held:SetSwinging(true)
		returning = true
		SoundController:Play("scene_recall")
	end)
	on(caughtAt, function()
		held:SetSwinging(false)
		if not afar then
			flying, returning = false, false
			held:Catch()
			if pose then
				pose:To("Caught", 0.12, DashPose.quintOut)
			end
			SoundController:Play("scene_grab")
			CameraShake.shake(0.2, 0.15)
		end
		-- L'air se vide jusqu'à l'explosion, avec un vrai silence juste avant
		SoundController:Play("scene_hold", nil, nil, math.max(burstAt - caughtAt - Throws.HushBefore, 0.1))
	end)

	-- Le silence est fini : l'image d'impact, puis l'explosion elle-même
	on(burstAt, function()
		strike("Blast", burstAt, p.Model:GetBoundingBox().Position)
		SoundController:Play("scene_burst")
	end)
	on(blastAt, function()
		blasted = true
		strike("Pop", blastAt, p.Model:GetBoundingBox().Position)
		finish:Moment("Blast", blastAt)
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
		if restore then
			restore()
			restore = nil
		end
		if walkers then
			AmbientController:SetVisible(true)
		end
		if warm then
			warm:Destroy()
		end
		manga:Destroy()
		impact:Destroy()
		toon:Destroy()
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
