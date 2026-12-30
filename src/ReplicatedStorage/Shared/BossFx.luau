--!strict
-- Effets des attaques du Titan de Minuit (doc 14 §5), côté joueur seulement. Réglages : Config/BossFx.
--
--     local fx = BossFx.new(origin)
--     fx:play("Bolts", heureDeDepart, { Targets = { Vector3 }, Seed = 1 })
--     fx:play("Beam", heureDeDepart, { Way = 1 })
--     fx:step(pose, now) -- à chaque image, juste après BossPose.apply
--
-- Tout part de l'heure annoncée par le serveur : un joueur qui reçoit l'attaque en retard la prend en route, sans
-- rejouer ce qui est déjà passé. Rien ici ne décide si quelqu'un est touché.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossActor = require(ReplicatedStorage.Shared.BossActor)
local BossArc = require(script.Parent.BossArc)
local BossPose = require(script.Parent.BossPose)
local Preloader = require(script.Parent.Preloader)
local Config = require(ReplicatedStorage.Config.BossFx)
local Scene = require(ReplicatedStorage.Config.BossScene)

export type Info = { Targets: { Vector3 }?, Seed: number?, Way: number?, At: Vector3?, Axis: Vector3? }
type Run = { Name: string, Start: number, Until: number, Step: (since: number, moves: any) -> (), Stop: () -> () }

local BossFx = {}
BossFx.__index = BossFx

local FLAT = CFrame.Angles(0, -math.pi / 2, 0) * CFrame.Angles(math.pi / 2, 0, 0) -- couche un ruban sur le sol
local LATE = 0.25 -- secondes : au-delà, une gerbe manquée n'est plus jouée
local ABOVE = 0.35 -- studs au-dessus des dalles

local colors = Config.Colors
local textures = Config.Textures :: { [string]: string }

local function curve(points: { { number } }): NumberSequence
	local keys = {}
	for _, point in points do
		table.insert(keys, NumberSequenceKeypoint.new(point[1], point[2]))
	end
	return NumberSequence.new(keys)
end

local function seen(share: number): NumberSequence
	return NumberSequence.new(1 - math.clamp(share, 0, 1))
end

-- Valeur à `x` d'une suite de points { x, valeur }
local function along(points: { { number } }, x: number): number
	for index = 2, #points do
		local a, b = points[index - 1], points[index]
		if x < b[1] then
			return a[2] + (b[2] - a[2]) * math.max(0, x - a[1]) / (b[1] - a[1])
		end
	end
	return points[#points][2]
end

local function smooth(from: number, to: number, x: number): number
	local share = math.clamp((x - from) / (to - from), 0, 1)
	return share * share * (3 - 2 * share)
end

-- Couleur d'une dalle qui refroidit, de 0 à 1 : blanc chaud, orange, braise éteinte
local function cooling(share: number, turn: number): Color3
	if share < turn then
		return colors.Hot:Lerp(colors.Ember, share / turn)
	end
	return colors.Ember:Lerp(colors.Cold, (share - turn) / (1 - turn))
end

local function attachment(holder: Instance): Attachment
	local point = Instance.new("Attachment")
	point.Parent = holder
	return point
end

-- Une recette de particules (Config/BossFx.Emitters), éteinte. `scale` : tailles et vitesses multipliées d'autant
function BossFx.emitter(recipe: any, parent: Instance, scale: number?): ParticleEmitter
	local grow = scale or 1
	local function sized(points: { { number } }): NumberSequence
		local grown = {}
		for _, point in points do
			table.insert(grown, { point[1], point[2] * grow })
		end
		return curve(grown)
	end
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Texture = textures[recipe.Texture]
	e.Size = sized(recipe.Size)
	e.Transparency = if recipe.Transparency then curve(recipe.Transparency) else NumberSequence.new(0)
	e.Lifetime = NumberRange.new(recipe.Life[1], recipe.Life[2])
	e.Speed = NumberRange.new(recipe.Speed[1] * grow, recipe.Speed[2] * grow)
	e.SpreadAngle = Vector2.new(recipe.Spread, recipe.Spread)
	e.Drag = recipe.Drag or 0
	e.Acceleration = Vector3.new(0, -(recipe.Fall or 0) * grow, 0)
	e.LightEmission = if recipe.Lit then 0 else 0.5
	e.LightInfluence = if recipe.Lit == true then 0.6 else recipe.Lit or 0
	e.Brightness = recipe.Bright or 1
	if recipe.Squash then
		e.Squash = NumberSequence.new(recipe.Squash)
	end
	if recipe.Colors then
		-- Couleurs réparties sur la vie de la particule
		local keys = {}
		for index, tint in recipe.Colors do
			table.insert(keys, ColorSequenceKeypoint.new((index - 1) / (#recipe.Colors - 1), (colors :: any)[tint]))
		end
		e.Color = ColorSequence.new(keys)
	elseif recipe.Tint then
		e.Color = ColorSequence.new(recipe.Tint)
	end
	if recipe.Along then
		e.Orientation = Enum.ParticleOrientation.VelocityParallel
	elseif recipe.Flat then
		e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
		e.Rotation = NumberRange.new(0, 360)
	else
		e.Rotation = NumberRange.new(0, 360)
	end
	if recipe.Sheet then
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		e.RotSpeed = NumberRange.new(-16, 16)
	elseif recipe.Turn then
		e.RotSpeed = NumberRange.new(-recipe.Turn, recipe.Turn)
	end
	e.Parent = parent
	return e
end

local function emitter(name: string, parent: Instance, scale: number?): ParticleEmitter
	local e = BossFx.emitter(Config.Emitters[name], parent, scale)
	e.Name = name
	return e
end

-- Un dessin posé à plat sur les dalles
local function ribbon(a: Attachment, b: Attachment, texture: string, wide: number): Beam
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a, b
	beam.Texture = textures[texture]
	beam.Width0, beam.Width1 = wide, wide
	beam.Segments = 8
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureLength = 1
	beam.TextureSpeed = 0
	beam.LightEmission, beam.LightInfluence = 0.2, 0
	beam.FaceCamera = false
	beam.Transparency = NumberSequence.new(1)
	beam.Parent = a
	return beam
end

local function lamp(parent: Instance, range: number, color: Color3): PointLight
	local light = Instance.new("PointLight")
	light.Range, light.Color, light.Brightness, light.Shadows = range, color, 0, false
	light.Parent = parent
	return light
end

-- Les images de tous les effets, l'une sur l'autre et presque invisibles (Config/BossFx.Warm)
local function warmer(): Part
	local warm = Config.Warm
	local part = Instance.new("Part")
	part.Name = "Warm"
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	part.Transparency, part.Size = 1, Vector3.one
	local a, b = attachment(part), attachment(part)
	a.Position, b.Position = Vector3.xAxis * -warm.Size / 2, Vector3.xAxis * warm.Size / 2
	for _, image in textures do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a, b
		beam.Texture, beam.TextureMode, beam.TextureSpeed = image, Enum.TextureMode.Stretch, 0
		beam.FaceCamera, beam.Segments = true, 1
		beam.Width0, beam.Width1 = warm.Size, warm.Size
		beam.Transparency = NumberSequence.new(warm.Transparency)
		beam.Parent = part
	end
	-- Téléchargées dès l'apparition du boss, pas au premier éclair
	Preloader.now(part:GetChildren())
	return part
end

function BossFx.new(origin: CFrame)
	local holder = Instance.new("Part")
	holder.Name = "BossFx"
	holder.Anchored, holder.CanCollide, holder.CanTouch, holder.CanQuery = true, false, false, false
	holder.Transparency, holder.Size, holder.CFrame = 1, Vector3.one, origin
	holder.Parent = workspace
	-- L'éclat du ciel passe par un effet à part : les réglages de lumière de la place ne sont jamais touchés
	local flash = Instance.new("ColorCorrectionEffect")
	flash.Name = "BossFlash"
	flash.Parent = Lighting
	return setmetatable({
		Holder = holder,
		Flash = flash,
		FlashAt = -math.huge,
		FlashSet = { Power = Config.Bolts.Flash, Seconds = Config.Bolts.FlashSeconds },
		Hits = {} :: { BossPose.Hit },
		Slots = {} :: { any },
		Turn = 0,
		Warmer = warmer(),
		WarmUntil = workspace:GetServerTimeNow() + Config.Warm.First,
		Runs = {} :: { Run },
	}, BossFx)
end

export type Fx = typeof(BossFx.new(CFrame.identity))

-- Une gerbe : jouée une fois quand son heure passe
local function once(at: number, act: () -> ()): (number) -> ()
	local done = false
	return function(since: number)
		if not done and since >= at then
			done = true
			if since < at + LATE then
				act()
			end
		end
	end
end

local function burst(parent: Instance, counts: { [string]: number }, scale: number?): () -> ()
	local emitters = {}
	for name, count in counts do
		table.insert(emitters, { Emitter = emitter(name, parent, scale), Count = count })
	end
	return function()
		for _, entry in emitters do
			entry.Emitter:Emit(entry.Count)
		end
	end
end

local function ground(holder: Instance, at: Vector3, turn: number, long: number): (Attachment, Attachment)
	local a, b = attachment(holder), attachment(holder)
	local base = CFrame.new(at.X, at.Y + ABOVE, at.Z) * CFrame.Angles(0, turn, 0)
	a.CFrame = base * CFrame.new(0, 0, -long / 2) * FLAT
	b.CFrame = base * CFrame.new(0, 0, long / 2) * FLAT
	return a, b
end

-- La lumière étalée au sol et son anneau, qui s'ouvrent puis s'éteignent
local function pool(holder: Instance, at: Vector3, turn: number, size: number): (number) -> ()
	local a, b = ground(holder, at, turn, size)
	local disc = ribbon(a, b, "Pool", size)
	local seconds = Config.Bolts.Pool.Seconds
	local base = CFrame.new(at.X, at.Y + ABOVE * 1.4, at.Z) * CFrame.Angles(0, turn, 0)
	return function(after)
		local share = after / seconds
		disc.Enabled = share >= 0 and share < 1
		if disc.Enabled then
			local wide = size * (1 - 0.6 * (1 - share) ^ 3)
			a.CFrame, b.CFrame = base * CFrame.new(0, 0, -wide / 2) * FLAT, base * CFrame.new(0, 0, wide / 2) * FLAT
			disc.Width0, disc.Width1 = wide, wide
			disc.Transparency = seen((1 - share) ^ 0.8)
		end
	end
end

-- Un éclair du ciel jusqu'au sol. Rend une fonction à appeler avec les secondes depuis l'impact
local function lightning(holder: Instance, seed: number): (Vector3, Vector3, number) -> ()
	local bolts = Config.Bolts
	local arc = BossArc.new(holder, "Strike", seed)
	return function(sky, foot, after)
		if after < 0 then
			-- Le précurseur, fin, descend jusqu'au sol
			local down = math.clamp(1 + after / bolts.Lead, 0, 1)
			arc:set(sky, sky:Lerp(foot, math.max(down, 0.05)), after + seed, if down > 0 then 0.28 else 0)
		else
			-- Il garde presque sa forme pendant les rallumages : le temps y coule trois fois moins vite
			arc:set(sky, foot, after * 0.35 + seed, along(bolts.Power, after))
		end
	end
end

-- Branches qui jaillissent d'un point, une sur deux vers le haut, puis s'amincissent
local function crawlers(holder: Instance, at: Vector3, count: number, rng: Random): (number) -> ()
	local crawl = Config.Bolts.Crawl
	local arcs = {}
	local turn = rng:NextNumber(0, 6.28)
	for index = 1, count do
		local angle = turn + (index + rng:NextNumber(-0.3, 0.3)) * 2 * math.pi / count
		table.insert(arcs, {
			Arc = BossArc.new(holder, "Crawl", rng:NextNumber(0, 50)),
			Way = Vector3.new(math.cos(angle), if index % 2 == 0 then crawl.Rise else 0, math.sin(angle))
				* rng:NextNumber(crawl.Reach[1], crawl.Reach[2]),
			Late = rng:NextNumber(0, 0.12),
		})
	end
	local from = at + Vector3.new(0, 0.8, 0)
	return function(after)
		for _, entry in arcs do
			local age = after - entry.Late
			local share = math.clamp(age / crawl.Seconds, 0, 1)
			local reach = 1 - (1 - math.min(1, share * 3)) ^ 2
			local power = if age > 0 then (1 - share) ^ 0.8 * 1.3 else 0
			entry.Arc:set(from, from + entry.Way * math.max(reach, 0.1), after, power, Vector3.new(0, 1.6, 0))
		end
	end
end

type Maker = (fx: any, holder: Instance, info: Info) -> (number, (since: number, moves: any, pose: any) -> ())
local Makers: { [string]: Maker } = {}

function Makers.Bolts(fx, holder, info)
	local bolts = Config.Bolts
	local clip = Scene.Clips.Bolts
	local rng = Random.new(info.Seed or 1)
	local charge, impact = clip.Events[2].Time, clip.Events[3].Time

	-- L'orage frappe d'abord l'épée levée, et s'y accroche jusqu'au coup
	local tip = attachment(holder)
	local above = Vector3.new(-30, bolts.Sky + 60, -80)
	local first = BossArc.new(holder, "Strike", rng:NextNumber(0, 50))
	local tipBurst = once(charge, burst(tip, { Contact = 2, Spark = 60 }))
	local tipGlow = emitter("Contact", tip)
	local tipLight = lamp(tip, bolts.Light.Range, colors.Light)
	local blade = {}
	for index = 1, 3 do
		blade[index] = BossArc.new(holder, "Crawl", rng:NextNumber(0, 50))
	end

	local spots = {}
	for _, target in info.Targets or {} do
		local foot = attachment(holder)
		foot.Position = target + Vector3.new(0, ABOVE, 0)
		local size = bolts.Radius * 2 / 0.9 -- le cercle dessiné occupe 0,9 de l'image
		local a, b = ground(holder, target, rng:NextNumber(0, 6.28), size)
		local ring = ribbon(a, b, "Warning", size)
		local c, d = ground(holder, target, rng:NextNumber(0, 6.28), 22)
		local scar = ribbon(c, d, "Scar", 22)
		local away = rng:NextUnitVector() * bolts.Drift
		table.insert(spots, {
			Foot = target + Vector3.new(0, ABOVE, 0),
			Sky = target + Vector3.new(away.X, bolts.Sky + away.Y, away.Z),
			Ring = ring,
			Scar = scar,
			Bolt = lightning(holder, rng:NextNumber(0, 50)),
			Burst = once(impact, burst(foot, bolts.Bursts)),
			Crawl = crawlers(holder, target, bolts.Crawl.Count, rng),
			Pool = pool(holder, target, rng:NextNumber(0, 6.28), bolts.Pool.Size),
			Static = BossArc.new(holder, "Crawl", rng:NextNumber(0, 50)),
			Turn = rng:NextNumber(0, 6.28),
			Light = lamp(foot, bolts.Light.Range, colors.Light),
		})
	end
	local flash = once(impact, function()
		fx.FlashAt, fx.FlashSet = 0, { Power = Config.Bolts.Flash, Seconds = Config.Bolts.FlashSeconds }
	end)

	return impact + bolts.Scar + 0.5,
		function(since, moves)
			local point = moves.Sword * Scene.SwordTip
			local grip = moves.Sword * Scene.Sword.Grip
			tip.Position = point
			tipBurst(since)
			local held = smooth(charge, charge + 0.04, since) * (1 - smooth(impact - 0.05, impact + 0.1, since))
			local hit = math.exp(-math.max(0, since - charge) / 0.09)
			first:set(above, point, since * 0.6, held * (bolts.Sword + hit))
			for index, arc in blade do
				-- Le courant court le long de la lame
				local slide = (since * 1.9 + index / 3) % 1
				arc:set(point:Lerp(grip, slide * 0.5), point:Lerp(grip, slide * 0.5 + 0.4), since, held * 1.5)
			end
			tipGlow.Enabled, tipGlow.Rate = held > 0.05, 22
			tipLight.Brightness = bolts.Light.Bright * 0.6 * held * (0.8 + 0.4 * math.noise(since * 14, 2))

			local after = since - impact
			flash(since)
			for index, spot in spots do
				-- L'annonce : le cercle se dessine, puis l'air crépite de plus en plus
				local shown = smooth(0, 0.18, since) * (1 - smooth(0, 0.08, after))
				local late = smooth(impact - 0.5, impact, since)
				spot.Ring.Color = ColorSequence.new(colors.Warn:Lerp(colors.Hot, late * 0.6))
				spot.Ring.Brightness = 1 + 1.4 * late
				spot.Ring.Transparency = seen(shown)
				local spin = spot.Turn + math.floor(since * 11) * 2.4
				local rim = Vector3.new(math.cos(spin), 0.1, math.sin(spin)) * bolts.Radius * 0.9
				local across = Vector3.new(math.cos(spin + 2.2), 0.1, math.sin(spin + 2.2)) * bolts.Radius * 0.9
				spot.Static:set(spot.Foot + rim, spot.Foot + across, since + index, if after < 0 then late * 0.8 else 0)
				if after > -bolts.Lead - 0.05 then
					spot.Bolt(spot.Sky, spot.Foot, after)
					spot.Crawl(after)
				end
				spot.Burst(since)
				spot.Pool(after)
				-- L'impact : la lumière tombe vite, la dalle reste incandescente puis refroidit
				local glow = if after >= 0 then math.exp(-after / (bolts.Light.Seconds / 3)) else 0
				spot.Light.Brightness = bolts.Light.Bright * glow
				local cool = math.clamp(after / bolts.Scar, 0, 1)
				spot.Scar.Enabled = after >= 0 and cool < 1
				spot.Scar.Color = ColorSequence.new(cooling(cool, 0.25))
				spot.Scar.Brightness = 2.6 * (1 - cool) ^ 2 + 0.4
				spot.Scar.Transparency = seen(1 - smooth(0.4, 1, cool))
			end
		end
end

function Makers.Beam(_, holder, info)
	local beam, ray = Config.Beam, Scene.Ray
	local way = info.Way or 1
	local rng = Random.new(info.Seed or 1)
	local muzzle = attachment(holder)
	local trunk = BossArc.new(holder, "Beam", rng:NextNumber(0, 50))
	local glow = emitter("Contact", muzzle)
	local muzzleLight = lamp(muzzle, 60, colors.Light)
	local gathers, lashes = {}, {}
	for index = 1, beam.Gather.Count do
		gathers[index] = {
			Arc = BossArc.new(holder, "Crawl", rng:NextNumber(0, 50)),
			Turn = index * 2 * math.pi / beam.Gather.Count,
		}
	end
	for index = 1, beam.Lash.Count do
		lashes[index] = { Arc = BossArc.new(holder, "Crawl", rng:NextNumber(0, 50)), Phase = index / beam.Lash.Count }
	end

	-- La ligne que le trait touche : une boîte longue et fine d'où partent étincelles et poussière
	local line = Instance.new("Part")
	line.Name = "Line"
	line.Anchored, line.CanCollide, line.CanTouch, line.CanQuery = true, false, false, false
	line.Transparency, line.Size = 1, Vector3.new(3, 0.5, 62)
	line.Parent = holder
	local trails = {}
	for name, rate in beam.Rates do
		local e = emitter(name, line)
		e.EmissionDirection = Enum.NormalId.Top
		trails[name] = { Emitter = e, Rate = rate }
	end
	local lights = {}
	for _, distance in beam.Lights do
		local point = attachment(holder)
		table.insert(
			lights,
			{ Point = point, Distance = distance, Light = lamp(point, beam.Light.Range, colors.Light) }
		)
	end

	-- L'annonce : un trait orange parcourt le chemin, puis attend au départ
	local guideA, guideB = attachment(holder), attachment(holder)
	local guide = ribbon(guideA, guideB, "Seam", 9)
	guide.TextureMode, guide.TextureLength = Enum.TextureMode.Wrap, 40
	guide.Color = ColorSequence.new(colors.Warn)

	local furrows = {}
	for index = 1, beam.Furrows do
		local share = (index - rng:NextNumber(0.1, 0.9)) / beam.Furrows
		local angle = math.rad(-ray.Half + 2 * ray.Half * share) * way
		local ahead = Vector3.new(math.sin(angle), 0, math.cos(angle))
		local at = ray.Pivot + ahead * rng:NextNumber(26, 46)
		-- Dans l'arène seulement : pas de sillon dans le vide
		local long = beam.Furrow.Long * rng:NextNumber(0.5, 1)
		while long > 4 and (at + ahead * long / 2).Magnitude > 43 do
			long -= 2
			at -= ahead
		end
		local a, b = ground(holder, at, angle, long)
		local strip = ribbon(a, b, "Seam", beam.Furrow.Wide * rng:NextNumber(0.7, 1.2))
		strip.TextureMode, strip.TextureLength = Enum.TextureMode.Wrap, 34
		strip:SetTextureOffset(rng:NextNumber())
		table.insert(furrows, { Strip = strip, At = ray.From + share * (ray.To - ray.From) })
	end

	local function floorLine(angle: number): (CFrame, CFrame)
		local base = CFrame.new(ray.Pivot + Vector3.new(0, ABOVE, 0)) * CFrame.Angles(0, angle, 0)
		-- S'arrête au bord de l'arène
		local reach = 0
		repeat
			reach += 2
		until (ray.Pivot + Vector3.new(math.sin(angle), 0, math.cos(angle)) * reach).Magnitude > 43 and reach > 20
		return base * CFrame.new(0, 0, 6) * FLAT, base * CFrame.new(0, 0, reach) * FLAT
	end

	return ray.To + beam.Furrow.Cool + 2,
		function(since, moves)
			local heart = moves.Body * Scene.Heart
			muzzle.Position = heart
			local fire = smooth(ray.From - 0.02, ray.From + beam.Grow, since)
				* (1 - smooth(ray.To, ray.To + 0.22, since))
			local gather = smooth(0.1, ray.From, since)

			-- Chargement : des arcs convergent de tout le torse vers le cœur
			local pull = gather * (1 - smooth(ray.From, ray.From + 0.08, since))
			for index, entry in gathers do
				local step = math.floor(since * 9 + index * 0.37)
				local angle = entry.Turn + math.noise(step * 0.71, index * 1.3) * 1.6
				local reach = beam.Gather.Reach * (0.65 + 0.6 * math.abs(math.noise(index * 2.1, step * 0.53)))
				local rim = moves.Body
					* (Scene.Heart + Vector3.new(math.cos(angle) * reach, math.sin(angle) * reach * 0.8, -4))
				entry.Arc:set(rim, heart, since, pull * 1.5, moves.Body.LookVector * -7)
			end
			local lit = math.max(gather * (1 - smooth(ray.To, ray.To + 0.4, since)), fire)
			glow.Enabled, glow.Rate = lit > 0.05, 26
			glow.Size = NumberSequence.new(beam.Muzzle.Size * (0.2 + 0.8 * math.max(gather ^ 2 * 0.7, fire)))
			muzzleLight.Brightness = beam.Muzzle.Bright * lit * (0.85 + 0.3 * math.noise(since * 17, 4))

			-- Annonce orange
			local warn = smooth(0.05, 0.2, since) * (1 - smooth(ray.From, ray.From + 0.1, since))
			local scan = smooth(0.1, 0.72, since)
			local angle = math.rad(if since < 0.74 then -ray.Half + 2 * ray.Half * scan else -ray.Half) * way
			guide.Enabled = warn > 0.01
			guideA.CFrame, guideB.CFrame = floorLine(angle)
			guide.Transparency = seen(warn * (if since < 0.74 then 0.75 else 1))
			guide.Brightness = 1.6 + smooth(0.74, ray.From, since) * 1.4

			-- Le trait
			local from, to = BossPose.ray(math.clamp(since, ray.From, ray.To), way)
			if from and to then
				local ahead = (to + Vector3.new(0, ray.High, 0) - heart).Unit
				trunk:set(heart, heart + ahead * beam.Reach, since, fire)
				local floorWay = (to - from).Unit
				line.CFrame = (holder :: BasePart).CFrame
					* CFrame.lookAlong(from + floorWay * 36 + Vector3.new(0, 0.6, 0), -floorWay)
				for _, entry in lights do
					entry.Point.Position = heart + ahead * entry.Distance + Vector3.new(0, 2, 0)
					entry.Light.Brightness = beam.Light.Bright * fire
				end
				-- Des arcs sautent du trait vers les dalles, puis traînent derrière lui
				local across = Vector3.new(floorWay.Z, 0, -floorWay.X)
				for index, entry in lashes do
					local clock = since / beam.Lash.Every + entry.Phase
					local step, age = math.floor(clock), clock % 1
					local at = 12 + 46 * math.abs(math.noise(step * 0.61, index * 1.7) * 2) % 46
					local out = across * (math.sign(math.noise(index * 0.9, step * 0.47)) * beam.Lash.Reach)
					local root = heart + ahead * at
					local foot = Vector3.new(root.X, ABOVE, root.Z) + out + floorWay * 5
					entry.Arc:set(root, foot, since, fire * 1.4 * (1 - age * 0.7), Vector3.new(0, 4, 0))
				end
			end
			for _, entry in trails do
				entry.Emitter.Enabled, entry.Emitter.Rate = fire > 0.3, entry.Rate
			end
			for _, furrow in furrows do
				local cool = (since - furrow.At) / beam.Furrow.Cool
				furrow.Strip.Enabled = cool > 0 and cool < 1
				if cool > 0 and cool < 1 then
					furrow.Strip.Color = ColorSequence.new(cooling(cool, 0.12))
					furrow.Strip.Brightness = 0.8 + 2.4 * (1 - cool) ^ 2
					furrow.Strip.Transparency = seen(1 - smooth(0.45, 1, cool))
				end
			end
		end
end

function Makers.Overheat(_, holder, info)
	local heat = Config.Overheat
	local clip = Scene.Clips.Overheat
	local down, up = clip.Events[2].Time, clip.Events[3].Time
	local rng = Random.new(info.Seed or 1)
	local vents, leaks = {}, {}
	for _, vent in heat.Vents do
		local point = attachment(holder)
		table.insert(vents, { Point = point, Vent = vent, Jet = emitter("Jet", point), Wisp = emitter("Wisp", point) })
	end
	for _, pair in heat.Leaks do
		local point = attachment(holder)
		table.insert(leaks, {
			Point = point,
			From = pair[1],
			To = pair[2],
			Arc = BossArc.new(holder, "Leak", rng:NextNumber(0, 50)),
			Drip = emitter("Drip", point),
			Phase = rng:NextNumber(0, 10),
			Short = once(0.04, burst(point, { Spark = heat.Short, Contact = 1 })),
		})
	end
	local heart = attachment(holder)
	local heartLight = lamp(heart, heat.Heart.Range, colors.Fire)
	-- Il s'écroule : la poussière part de sous le cœur
	local slam = attachment(holder)
	slam.Position = Vector3.new(0, 1, -34)
	local fall = once(down, burst(slam, { Dust = 18, Spark = 70 }))
	-- La machine repart : toutes les bouches purgent d'un coup
	local purge = once(up, function()
		for _, entry in vents do
			entry.Jet:Emit(12)
		end
	end)

	return clip.Seconds + 1.5,
		function(since, moves, pose)
			local on = smooth(0, 0.05, since) * (1 - smooth(up, up + 0.3, since))
			for _, entry in vents do
				local vent = entry.Vent
				-- Le jet sort selon +Y de l'attache
				local out = moves.Body:VectorToWorldSpace(vent.Way.Unit)
				entry.Point.CFrame = CFrame.lookAlong(moves.Body * vent.At, out) * CFrame.Angles(-math.pi / 2, 0, 0)
				local beat = ((since - vent.Start) % vent.Beat) / vent.Beat
				local blows = since > vent.Start and since < up and beat < heat.JetShare
				entry.Jet.Enabled, entry.Jet.Rate = blows, heat.JetRate * (1 - 0.6 * beat / heat.JetShare)
				entry.Wisp.Enabled, entry.Wisp.Rate = since > down and since < clip.Seconds, heat.WispRate
			end
			for _, leak in leaks do
				-- Le courant fuit par à-coups, jamais en rythme
				local gust = smooth(-0.05, 0.12, math.noise(since * 2.4 + leak.Phase, leak.Phase))
				local short = 1 - smooth(0.25, 0.6, since) -- au court-circuit, tout s'allume
				local power = on * math.max(gust, short)
				local from, to = moves.Body * leak.From, moves.Body * leak.To
				leak.Arc:set(from, to, since + leak.Phase, power * 1.2, moves.Body.LookVector * -5)
				leak.Point.Position = to
				leak.Short(since)
				leak.Drip.Enabled, leak.Drip.Rate = power > 0.3, heat.DripRate * power
			end
			fall(since)
			purge(since)
			heart.Position = moves.Body * (Scene.Heart + Vector3.new(0, 0, 8))
			heartLight.Brightness = heat.Heart.Bright * pose.Heat * (0.8 + 0.35 * math.noise(since * 9, 1))
		end
end

function Makers.Shock(_, holder, info)
	local shock = Config.Shock
	local impact = Scene.Clips.Shock.Events[2].Time
	local rng = Random.new(info.Seed or 1)
	local point = attachment(holder)
	point.Position = Vector3.new(0, ABOVE, 0)
	local hit = once(impact, burst(point, shock.Bursts))
	local crawl = crawlers(holder, Vector3.zero, shock.Crawl, rng)
	local disc = pool(holder, Vector3.zero, 0, shock.Pool)
	local light = lamp(point, shock.Light.Range, colors.Light)
	return impact + 2.5,
		function(since)
			hit(since)
			local after = since - impact
			crawl(after)
			disc(after)
			light.Brightness = if after >= 0
				then shock.Light.Bright * math.exp(-after / (shock.Light.Seconds / 3))
				else 0
		end
end

-- Coincé, il force : la vapeur sort par à-coups, et une gerbe part quand il se libère
local function straining(
	at: Attachment,
	pull: { Rate: number, Spark: number, Dust: number },
	strike: any
): (number) -> ()
	local steam = emitter("Dust", at)
	steam.Rate = pull.Rate
	local free = once(strike.Free, burst(at, { Spark = pull.Spark, Dust = pull.Dust }))
	return function(since)
		steam.Enabled = since > strike.Impact + 0.4 and since < strike.Free
		free(since)
	end
end

function Makers.Claw(_, holder, info)
	local set, strike = Config.Claw, Scene.Strikes.Claw
	local rng = Random.new(info.Seed or 1)
	local at = info.At or Vector3.zero
	local centre = attachment(holder)
	centre.Position = at + Vector3.new(0, ABOVE, 0)
	local hit = once(strike.Impact, burst(centre, set.Bursts))
	local crawl = crawlers(holder, at, set.Crawl, rng)
	local disc = pool(holder, at, rng:NextNumber(0, 6.28), set.Pool)
	local c, d = ground(holder, at, rng:NextNumber(0, 6.28), set.Scar.Size)
	local scar = ribbon(c, d, "Scar", set.Scar.Size)
	local light = lamp(centre, set.Light.Range, colors.Light)
	local strain = straining(centre, set.Pull, strike)
	local arcs = {}
	for index = 1, set.Charge do
		arcs[index] = BossArc.new(holder, "Crawl", rng:NextNumber(0, 50))
	end
	return strike.Impact + math.max(strike.Seconds - strike.Impact, set.Scar.Seconds) + 1,
		function(since, moves)
			-- Levée, le courant court entre les doigts et le poignet
			local wrist = Scene.Joints.WristL
			local charge = smooth(0.25, strike.Impact, since) * (1 - smooth(-0.02, 0.05, since - strike.Impact))
			for index, arc in arcs do
				local side = (index - (set.Charge + 1) / 2) * 6
				local across = Vector3.new(strike.Fingers.Z, 0, -strike.Fingers.X) * side
				local tip = moves.HandL * (wrist + strike.Fingers * 30 + across + Vector3.new(0, -4, 0))
				arc:set(moves.HandL * wrist, tip, since + index, charge * 1.4, Vector3.new(0, 3, 0))
			end
			local after = since - strike.Impact
			hit(since)
			crawl(after)
			disc(after)
			strain(since)
			light.Brightness = if after >= 0
				then set.Light.Bright * math.exp(-after / (set.Light.Seconds / 3))
				else set.Light.Bright * 0.25 * charge
			local cool = math.clamp(after / set.Scar.Seconds, 0, 1)
			scar.Enabled = after >= 0 and cool < 1
			scar.Color = ColorSequence.new(cooling(cool, 0.25))
			scar.Brightness = 2.6 * (1 - cool) ^ 2 + 0.4
			scar.Transparency = seen(1 - smooth(0.4, 1, cool))
		end
end

function Makers.Sword(fx, holder, info)
	local set, strike = Config.Sword, Scene.Strikes.Sword
	local rng = Random.new(info.Seed or 1)
	local axis = info.Axis or Vector3.zAxis
	local at = info.At or Vector3.zero
	local lift = Vector3.new(0, ABOVE, 0)
	local near, far = at - axis * strike.Reach + lift, at + axis * strike.Reach + lift
	-- L'impact file du titan vers la pointe
	local hits = {}
	for index = 1, set.Points do
		local share = (index - 0.5) / set.Points
		local point = attachment(holder)
		point.Position = near:Lerp(far, share)
		table.insert(hits, once(strike.Impact + share * set.Sweep, burst(point, set.Bursts)))
	end
	local tip = attachment(holder)
	tip.Position = far
	local tipHit = once(strike.Impact + set.Sweep, burst(tip, set.Tip))
	local middle = attachment(holder)
	middle.Position = at + lift
	local light = lamp(middle, set.Light.Range, colors.Light)
	local strain = straining(middle, set.Pull, strike)
	local flash = once(strike.Impact, function()
		fx.FlashAt, fx.FlashSet = 0, set.Flash
	end)
	-- La fente qui rougeoie puis refroidit
	local a, b = ground(holder, at, math.atan2(axis.X, axis.Z), strike.Reach * 2)
	local seam = ribbon(a, b, "Seam", set.Seam.Width)
	local rips, trail = {}, {}
	for index = 1, set.Rip.Bolts do
		rips[index] = BossArc.new(holder, "Leak", rng:NextNumber(0, 50))
	end
	for index = 1, set.Trail do
		trail[index] = BossArc.new(holder, "Crawl", rng:NextNumber(0, 50))
	end
	local across = Vector3.new(axis.Z, 0, -axis.X) * set.Rip.Apart
	return strike.Impact + math.max(strike.Seconds - strike.Impact, set.Seam.Seconds) + 1,
		function(since, moves)
			local after = since - strike.Impact
			local point, grip = moves.Sword * Scene.SwordTip, moves.Sword * Scene.Sword.Grip
			local charge = smooth(0.2, strike.Impact - 0.2, since) * (1 - smooth(0, 0.12, after))
			for index, arc in trail do
				local slide = (since * 1.9 + index / set.Trail) % 1
				arc:set(point:Lerp(grip, slide * 0.7), point:Lerp(grip, slide * 0.7 + 0.25), since, charge * 1.5)
			end
			for _, hit in hits do
				hit(since)
			end
			tipHit(since)
			flash(since)
			strain(since)
			local share = math.clamp(after / set.Rip.Seconds, 0, 1)
			local reach = math.clamp(after / set.Sweep, 0.05, 1)
			local power = if after > 0 then (1 - share) ^ 0.7 * 1.3 else 0
			for index, arc in rips do
				local side = across * (index - (set.Rip.Bolts + 1) / 2)
				arc:set(near + side, (near + side):Lerp(far, reach), since, power, Vector3.new(0, 2, 0))
			end
			light.Brightness = if after >= 0 then set.Light.Bright * math.exp(-after / (set.Light.Seconds / 3)) else 0
			local cool = math.clamp(after / set.Seam.Seconds, 0, 1)
			seam.Enabled = after >= 0 and cool < 1
			seam.Color = ColorSequence.new(cooling(cool, 0.25))
			seam.Brightness = 2.6 * (1 - cool) ^ 2 + 0.4
			seam.Transparency = seen(1 - smooth(0.4, 1, cool))
		end
end

function Makers.Arrive(fx, holder, info)
	local set = Config.Arrive
	local clip = Scene.Clips.Arrive
	local at = {}
	for _, event in clip.Events do
		at[event.Name] = event.Time
	end
	local rng = Random.new(info.Seed or 1)

	-- Le sceptre frappe le sol
	local staff = attachment(holder)
	staff.Position = set.Staff + Vector3.new(0, ABOVE, 0)
	local knock = once(at.Strike, burst(staff, set.Knock))
	local runs = {}
	for _, to in set.Run.To do
		table.insert(runs, { To = to, Arc = BossArc.new(holder, "Crawl", rng:NextNumber(0, 50)) })
	end
	local disc = pool(holder, set.Staff, 0, set.Pool)
	local staffLight = lamp(staff, set.Light.Range, colors.Light)

	-- Le vide s'ouvre
	local column = BossArc.new(holder, "Doom", rng:NextNumber(0, 50))
	local surges, falls = {}, {}
	for _, spot in set.Surges do
		local point = attachment(holder)
		point.Position = spot
		local cloud = emitter("Surge", point)
		cloud.Rate = set.SurgeRate
		table.insert(surges, cloud)
	end
	for _, name in set.Falls do
		local point = attachment(holder)
		local dust = emitter("Trail", point)
		dust.Rate = set.FallRate
		table.insert(falls, { Point = point, Name = name, At = Scene.Scatter.Pieces[name].At, Dust = dust })
	end
	local hand = attachment(holder)
	hand.Position = set.Grab.At
	local grab = once(at.Grab, burst(hand, set.Grab.Bursts))
	local stomp = once(at.Stomp, burst(hand, set.Grab.Bursts))
	local handLight = lamp(hand, set.Light.Range, colors.Light)

	-- La foudre tire le professeur jusqu'à l'œil de verre
	local tether = BossArc.new(holder, "Leak", rng:NextNumber(0, 50))
	local cab = attachment(holder)
	local board = once(at.Board, burst(cab, set.Board))
	local star = emitter("Contact", cab)
	star.Rate = 30
	local cabLight = lamp(cab, set.Light.Range, colors.Light)

	-- Il s'éveille
	local tip = attachment(holder)
	local bolt = BossArc.new(holder, "Strike", rng:NextNumber(0, 50))
	local roar = once(at.Roar, burst(tip, set.Roar))
	local tipLight = lamp(tip, set.Light.Range, colors.Light)
	local flash = once(at.Roar, function()
		fx.FlashAt, fx.FlashSet = 0, set.Flash
	end)
	local leaks = {}
	for _, pair in Config.Overheat.Leaks do
		table.insert(leaks, { From = pair[1], To = pair[2], Arc = BossArc.new(holder, "Leak", rng:NextNumber(0, 50)) })
	end
	local function glow(light: PointLight, since: number)
		light.Brightness = if since >= 0 then set.Light.Bright * math.exp(-since / 0.2) else 0
	end

	return clip.Seconds + 2.5,
		function(since, moves)
			local knocked = since - at.Strike
			knock(since)
			local share = math.clamp(knocked / set.Run.Seconds, 0, 1)
			for _, run in runs do
				local power = if knocked > 0 then (1 - share) ^ 0.6 * 1.4 else 0
				local reach = math.clamp(share * 4, 0.05, 1)
				run.Arc:set(staff.Position, staff.Position:Lerp(run.To, reach), since, power, Vector3.new(0, 1.6, 0))
			end
			disc(knocked)
			glow(staffLight, knocked)
			column:set(set.Column.From, set.Column.To, since * 0.8, along(set.Power, knocked))
			for _, cloud in surges do
				cloud.Enabled = knocked > 0.15 and knocked < 0.15 + set.SurgeSeconds
			end
			for _, fall in falls do
				fall.Point.Position = moves[fall.Name] * fall.At
				fall.Dust.Enabled = since > at.Grab and since < at.Leap + 0.3
			end
			grab(since)
			stomp(since)
			glow(handLight, if since > at.Stomp then since - at.Stomp else since - at.Grab)

			cab.Position = moves.Head * set.Cab
			local pull = smooth(at.Leap - 0.2, at.Leap, since) * (1 - smooth(at.Board, at.Board + 0.15, since))
			local body = BossActor.arrive(since)
			tether:set(cab.Position, if body then body.Position else cab.Position, since, pull * 1.2)
			star.Enabled = pull > 0.05
			star.Size = NumberSequence.new(set.Star * (0.25 + 0.75 * smooth(at.Leap, at.Board, since) ^ 2))
			board(since)
			cabLight.Brightness = if since < at.Board
				then pull * 0.4
				else set.Light.Bright * math.exp(-(since - at.Board) / 0.25)

			tip.Position = moves.Sword * Scene.SwordTip
			local shout = since - at.Roar
			bolt:set(set.Sky, tip.Position, since, if shout >= 0 then along(set.Strike, shout) else 0)
			roar(since)
			flash(since)
			glow(tipLight, shout)
			local wild = smooth(at.Board, at.Board + 0.2, since) * (1 - smooth(at.Stomp - 0.3, at.Stomp, since))
			for index, leak in leaks do
				local gust = smooth(-0.2, 0.1, math.noise(since * 3 + index * 4.1, index))
				leak.Arc:set(
					moves.Body * leak.From,
					moves.Body * leak.To,
					since + index,
					wild * gust,
					moves.Body.LookVector * -5
				)
			end
		end
end

-- Les fusées, leurs bouquets, et l'année qui s'écrit en éclats dorés. Rend une fonction : secondes depuis le départ.
-- `show` : d'autres réglages que Config/BossFx.Fireworks (la fin du combat, Config/BossFinale)
function BossFx.fireworks(holder: Instance, rng: Random, show: any?): (number) -> ()
	local set, base = show or Config.Fireworks, (holder :: BasePart).CFrame
	local rockets = {}
	for _, item in set.Bouquets do
		local point = attachment(holder)
		table.insert(rockets, {
			Point = point,
			Time = item[1],
			At = item[2],
			Tail = emitter("Rocket", point, set.Scale),
			Go = once(item[1], burst(point, { [item[3]] = set.Count, Contact = 1 }, set.Scale)),
		})
	end

	local year = set.Year
	local wide = 4 * year.Step
	local total = 4 * wide + 2 * year.Gap + year.Middle
	local parts, spots, left = {}, {}, -total / 2
	for index, digit in year.Digits do
		for row, line in year.Shapes[digit] do
			for column = 1, #line do
				if string.sub(line, column, column) == "1" then
					local gem = Instance.new("Part")
					gem.Anchored, gem.CanCollide, gem.CanTouch, gem.CanQuery = true, false, false, false
					gem.CastShadow, gem.Material, gem.Color = false, Enum.Material.Neon, colors.Light
					gem.Transparency, gem.Size = 1, Vector3.one * year.Size
					gem.Parent = holder
					table.insert(parts, gem)
					local spot = year.Centre + Vector3.new(left + (column - 1) * year.Step, (4 - row) * year.Step, 0)
					table.insert(spots, {
						From = Vector3.new(left + wide / 2, year.Centre.Y, year.Centre.Z),
						At = spot,
						Turn = rng:NextNumber(0, 6),
					})
				end
			end
		end
		left += wide + (if index == 2 then year.Middle else year.Gap)
	end
	local done = year.Time + year.Open + year.Hold

	return function(since)
		for _, rocket in rockets do
			local climb = (rocket.Time - since) / set.Rise -- 1 au départ de la fusée, 0 au bouquet
			rocket.Tail.Enabled = climb > 0 and climb < 1
			rocket.Tail.Rate = 60
			if climb > 0 then
				rocket.Point.Position = rocket.At
					+ Vector3.new(0, (set.Low - rocket.At.Y) * math.clamp(climb, 0, 1) ^ 2, 0)
			end
			rocket.Go(since)
		end
		if since < year.Time or since > done + year.Fade + 0.1 then
			return
		end
		local open = 1 - (1 - math.clamp((since - year.Time) / year.Open, 0, 1)) ^ 3
		local fall = math.max(0, since - done)
		local places = table.create(#parts)
		for index, spot in spots do
			local at = spot.From:Lerp(spot.At, open) - Vector3.new(0, 34 * fall * fall, 0)
			local spin = since * 1.6 + spot.Turn
			places[index] = base * CFrame.new(at) * CFrame.Angles(0.9, spin, 0.6)
			-- Chaque éclat scintille à son rythme
			parts[index].Color = colors.Warn:Lerp(colors.White, 0.2 + 0.2 * math.sin(since * 9 + spot.Turn * 5))
			parts[index].Transparency = math.clamp(fall / year.Fade, 0, 1)
		end
		workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Makers.Defeat(fx, holder, info)
	local set = Config.Defeat
	local clip = Scene.Clips.Defeat
	local midnight, blast, plant = clip.Events[2].Time, clip.Events[3].Time, clip.Events[4].Time
	local party = clip.Events[5].Time
	local rng = Random.new(info.Seed or 1)

	local chain, leaks, trails = {}, {}, {}
	for _, item in set.Chain do
		local point = attachment(holder)
		table.insert(
			chain,
			{ Point = point, At = item[2], Time = item[1], Go = once(item[1], burst(point, set.ChainBursts)) }
		)
	end
	for _, pair in Config.Overheat.Leaks do
		table.insert(leaks, { From = pair[1], To = pair[2], Arc = BossArc.new(holder, "Leak", rng:NextNumber(0, 50)) })
	end
	for _, name in set.Trails do
		local point = attachment(holder)
		table.insert(
			trails,
			{ Point = point, Name = name, At = Scene.Scatter.Pieces[name].At, Smoke = emitter("Trail", point) }
		)
	end

	local core = attachment(holder)
	local star = emitter("Contact", core)
	local light = lamp(core, set.Light.Range, colors.Light)
	local column = BossArc.new(holder, "Doom", rng:NextNumber(0, 50))
	local boom = once(blast, burst(core, set.Bursts))
	local flash = once(blast, function()
		fx.FlashAt, fx.FlashSet = 0, set.Flash
	end)

	-- L'épée plantée : la pointe touche les dalles tout près du centre
	local rest = Scene.Scatter.Sword.Rest
	local reach = (Scene.SwordTip - Scene.Sword.Grip).Magnitude
	local tip = rest.Grip + rest.Point.Unit * reach
	local foot = Vector3.new(tip.X, 0, tip.Z)
	local point = attachment(holder)
	point.Position = foot + Vector3.new(0, ABOVE, 0)
	local hit = once(plant, burst(point, set.Plant))
	local crawl = crawlers(holder, foot, set.Crawl, rng)
	local disc = pool(holder, foot, 0, set.Pool)
	local a, b = ground(holder, foot, rng:NextNumber(0, 6.28), set.Scar)
	local scar = ribbon(a, b, "Scar", set.Scar)
	local footLight = lamp(point, 50, colors.Light)

	-- Le professeur éjecté : sa fumée, puis l'étoile où il disparaît
	local path = Scene.Professor.Flee.Path
	local gone = path[#path].Time
	local man = attachment(holder)
	local smoke = emitter("Trail", man)
	smoke.Rate = set.Smoking
	smoke.Size = curve({ { 0, 3 }, { 1, 7 } })
	local twinkle = attachment(holder)
	twinkle.Position = path[#path].At
	local sparkle = emitter("Contact", twinkle)
	sparkle.Size = curve({ { 0, 4 }, { 0.35, set.Gone.Size }, { 1, 0 } })
	sparkle.Lifetime = NumberRange.new(set.Gone.Seconds)
	local wink = once(gone, function()
		sparkle:Emit(2)
	end)
	local celebrate = BossFx.fireworks(holder, rng)

	local sky = Instance.new("Part")
	sky.Anchored, sky.CanCollide, sky.CanTouch, sky.CanQuery = true, false, false, false
	sky.Transparency, sky.Size = 1, Vector3.new(set.Ash.Wide, 1, set.Ash.Wide)
	sky.CFrame = (holder :: BasePart).CFrame * CFrame.new(0, set.Ash.High, 0)
	sky.Parent = holder
	local ash = emitter("Ash", sky)
	ash.EmissionDirection = Enum.NormalId.Bottom
	ash.Rate = set.Ash.Rate

	return clip.Seconds + 5,
		function(since, moves)
			local before = since < blast
			for _, item in chain do
				if since < item.Time + LATE then
					item.Point.Position = moves.Body * item.At
				end
				item.Go(since)
			end
			-- Le courant s'emballe, puis tout se tait à minuit
			local wild = smooth(0, 0.1, since)
				* (0.7 + 0.6 * since / midnight)
				* (1 - smooth(midnight - 0.05, midnight, since))
			for index, leak in leaks do
				local gust = smooth(-0.3, 0.1, math.noise(since * 3 + index * 4.1, index))
				local power = if before then wild * gust else 0
				leak.Arc:set(
					moves.Body * leak.From,
					moves.Body * leak.To,
					since + index,
					power,
					moves.Body.LookVector * -5
				)
			end
			-- Le silence : seule la lumière du cœur monte
			local rise = smooth(midnight, blast, since)
			star.Enabled, star.Rate = before and rise > 0.02, 30
			star.Size = NumberSequence.new(set.Star.Size * (0.12 + 0.88 * rise ^ 2))
			if before then
				core.Position = moves.Body * Scene.Heart
				light.Brightness = set.Star.Bright * rise ^ 2
			else
				core.Position = set.Core
				light.Brightness = set.Light.Bright * math.exp(-(since - blast) / 0.5)
			end
			boom(since)
			flash(since)
			column:set(
				set.Column.From,
				set.Column.To,
				since * 0.8,
				if before then 0 else along(set.Power, since - blast)
			)
			for _, trail in trails do
				trail.Smoke.Enabled = since > blast and since < blast + set.TrailSeconds
				trail.Smoke.Rate = set.TrailRate
				if trail.Smoke.Enabled then
					trail.Point.Position = moves[trail.Name] * trail.At
				end
			end
			local at = BossActor.flee(since)
			smoke.Enabled = at ~= nil
			if at then
				man.Position = at.Position
			end
			wink(since)
			celebrate(since - party)
			ash.Enabled = since > blast + 0.5 and since < clip.Seconds
			-- L'épée retombe
			local after = since - plant
			hit(since)
			crawl(after)
			disc(after)
			footLight.Brightness = if after >= 0 then 2.6 * math.exp(-after / 0.2) else 0
			local cool = math.clamp(after / 4, 0, 1)
			scar.Enabled = after >= 0 and cool < 1
			scar.Color = ColorSequence.new(cooling(cool, 0.2))
			scar.Brightness = 2.6 * (1 - cool) ^ 2 + 0.4
			scar.Transparency = seen(1 - smooth(0.4, 1, cool))
		end
end

-- `start` : l'heure annoncée par le serveur
function BossFx.play(self: Fx, name: string, start: number, info: Info?)
	local folder = Instance.new("Part")
	folder.Name = name
	folder.Anchored, folder.CanCollide, folder.CanTouch, folder.CanQuery = true, false, false, false
	folder.Transparency, folder.Size, folder.CFrame = 1, Vector3.one, self.Holder.CFrame
	folder.Parent = self.Holder
	local seconds, step = Makers[name](self, folder, info or {})
	self.WarmUntil = start + Config.Warm.Seconds
	table.insert(self.Runs, {
		Name = name,
		Start = start,
		Until = seconds,
		Step = step :: any,
		Stop = function()
			folder:Destroy()
		end,
	})
end

-- Un coup de lame sur le titan. `at` : place du coup, dans le repère de l'arène ; `force` : 1, ou plus sur le cœur
function BossFx.hit(self: Fx, at: Vector3, force: number, now: number)
	local set = Config.Hit
	self.Turn = self.Turn % set.Slots + 1
	local slot = self.Slots[self.Turn]
	if not slot then
		local point = attachment(self.Holder)
		local list = {}
		for name, count in set.Bursts do
			table.insert(list, { Emitter = emitter(name, point), Count = count })
		end
		slot = { Point = point, List = list, Light = lamp(point, set.Light.Range, colors.Light), At = now }
		self.Slots[self.Turn] = slot
	end
	slot.At = now
	-- Les débris partent vers l'arène, vers ceux qui frappent
	slot.Point.CFrame = CFrame.lookAlong(at, Vector3.new(-at.X * 0.01, 0.8, 1)) * CFrame.Angles(-math.pi / 2, 0, 0)
	for _, item in slot.List do
		item.Emitter:Emit(math.ceil(item.Count * force))
	end
	table.insert(self.Hits, { At = now, Force = force, Side = if at.X >= 0 then 1 else -1 })
	while #self.Hits > 0 and now - self.Hits[1].At > Scene.Flinch.Seconds do
		table.remove(self.Hits, 1)
	end
end

-- La pose à afficher : celle du geste, plus le recul des coups. À appeler avant BossPose.apply
function BossFx.flinch(self: Fx, pose: BossPose.Pose, now: number): BossPose.Pose
	return BossPose.flinch(pose, self.Hits, now)
end

function BossFx.step(self: Fx, pose: BossPose.Pose, now: number)
	local moves = BossPose.solve(pose, now)
	local camera = workspace.CurrentCamera
	local warm = now < self.WarmUntil and camera ~= nil
	self.Warmer.Parent = if warm then self.Holder else nil
	if warm then
		self.Warmer.CFrame = camera.CFrame * CFrame.new(0, 0, -Config.Warm.Ahead)
	end
	for index = #self.Runs, 1, -1 do
		local run = self.Runs[index] :: any
		local since = now - run.Start
		if since > run.Until then
			run.Stop()
			table.remove(self.Runs, index)
		elseif since >= 0 then
			run.Step(since, moves, pose)
			if self.FlashAt == 0 then
				self.FlashAt = now
			end
		end
	end
	local flash = self.FlashSet
	local after = now - self.FlashAt
	self.Flash.Brightness = if after >= 0 and after < flash.Seconds
		then flash.Power * (1 - after / flash.Seconds) ^ 2
		else 0
	for _, slot in self.Slots do
		local age = now - slot.At
		local light = Config.Hit.Light
		slot.Light.Brightness = if age < light.Seconds then light.Bright * (1 - age / light.Seconds) else 0
	end
end

-- Coupe les effets en cours : une cinématique commence, ou elle est passée
function BossFx.clear(self: Fx)
	for _, run in self.Runs do
		(run :: any).Stop()
	end
	table.clear(self.Runs)
	table.clear(self.Hits)
end

function BossFx.destroy(self: Fx)
	self.Holder:Destroy()
	self.Warmer:Destroy()
	self.Flash:Destroy()
	table.clear(self.Runs)
end

return BossFx
