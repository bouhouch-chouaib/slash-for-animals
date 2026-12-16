--!strict
-- Les effets propres aux Ailes du Paradis (Config/Heaven) : ailes de plumes 3D qui se déploient, porte du ciel,
-- couronne d'épées de lumière, plumes qui tombent, rosace au sol. Ce sont des éléments comme ceux d'Elements, mêmes
-- règles : réglés par des données, locaux, rangés par Destroy.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Config.Heaven)
local Theme = require(ReplicatedStorage.Config.Theme)
local BladeAssets = require(ReplicatedStorage.Shared.BladeAssets)

export type Context = {
	BladeId: string,
	Character: Model,
	Ground: Vector3,
	Prey: Vector3,
	Ahead: Vector3,
	Scale: number,
	Radius: number,
	At: { [string]: number }, -- début de chaque plan (s)
	BlastAt: number,
	RecallAt: number, -- la lame repart
	Afar: boolean, -- mode Lancer : le joueur n'est pas là
	Zenith: Vector3, -- où la lame attend, dans le ciel
	Blade: () -> (CFrame, number), -- la lame en ce moment (le long de +Y), et sa taille
}
type Live = {
	Step: ((t: number, u: number) -> ())?,
	Blast: ((t: number) -> ())?,
	Destroy: () -> (),
}

local Heaven = {}
local builders: { [string]: (cfg: any, ctx: any) -> Live } = {}
Heaven.Builders = builders

local WHITE = Color3.fromHex(Theme.Colors.WarmWhite)
local UP = Vector3.yAxis
local TAU = math.pi * 2
local FAR_AWAY = CFrame.new(0, -500, 0)

local rng = Random.new()

local function between(pair: { number }): number
	return rng:NextNumber(pair[1], pair[2])
end

local function smooth(a: number): number
	a = math.clamp(a, 0, 1)
	return a * a * (3 - 2 * a)
end

-- 0 au début, dépasse un peu 1, puis s'y pose
local function backOut(a: number): number
	local b = math.clamp(a, 0, 1) - 1
	return 1 + 2.4 * b * b * b + 1.4 * b * b
end

local function ghost(name: string): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Vector3.one * 0.2
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	return part
end

local function folder(name: string): Folder
	local made = Instance.new("Folder")
	made.Name = name
	made.Parent = Workspace
	return made
end

-- Une pièce finie (Assets/Effects/Heaven). Absente de la place : l'élément manque, la scène continue
local function asset(name: string): MeshPart
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local effects = assets and assets:FindFirstChild("Effects")
	local heaven = effects and effects:FindFirstChild("Heaven")
	local found = heaven and heaven:FindFirstChild(name)
	assert(found and found:IsA("MeshPart"), `Assets/Effects/Heaven/{name} manque`)
	return found
end

----------------------------------------------------------------------------------------------------
-- Images : tournées vers la caméra (flare), ou posées à plat (card)

type Flare = { Part: Part, Gui: BillboardGui, Image: ImageLabel }

-- `behind` : reculée d'autant, vue de la caméra
local function flare(parent: Instance, texture: string, glow: number, behind: number): Flare
	local part = ghost("Flare")
	local gui = Instance.new("BillboardGui")
	gui.LightInfluence = 0
	gui.Brightness = glow
	gui.ClipsDescendants = false
	gui.StudsOffset = Vector3.zAxis * -behind
	gui.Enabled = false
	gui.Parent = part
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromScale(0.5, 0.5)
	image.Size = UDim2.fromScale(1, 1)
	image.Image = texture
	image.Parent = gui
	part.Parent = parent
	return { Part = part, Gui = gui, Image = image }
end

local function shine(item: Flare, at: Vector3, size: number, show: number, turn: number)
	local on = show > 0.01 and size > 0.05
	item.Gui.Enabled = on
	if on then
		item.Part.Position = at
		item.Gui.Size = UDim2.fromScale(size, size)
		item.Image.ImageTransparency = 1 - math.clamp(show, 0, 1)
		item.Image.Rotation = turn
	end
end

local function dark(item: Flare)
	item.Gui.Enabled = false
end

type Card = { Part: Part, Low: Attachment, High: Attachment, Beam: Beam }

-- Un Beam carré et pas un SurfaceGui : Roblox n'affiche plus les SurfaceGui lointains en qualité graphique basse
local function card(parent: Instance, texture: string): Card
	local part = ghost("Card")
	local low, high = Instance.new("Attachment"), Instance.new("Attachment")
	low.Parent, high.Parent = part, part
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = low, high
	beam.Texture = texture
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureSpeed = 0
	beam.FaceCamera = false
	beam.LightInfluence = 0
	beam.LightEmission = 0.55
	beam.Brightness = 1.6
	beam.Segments = 1
	beam.Enabled = false
	beam.Parent = part
	part.Parent = parent
	return { Part = part, Low = low, High = high, Beam = beam }
end

local function lay(item: Card, at: Vector3, size: number, show: number, turn: number)
	local on = show > 0.01 and size > 0.05
	item.Beam.Enabled = on
	if on then
		item.Part.CFrame = CFrame.new(at) * CFrame.Angles(0, turn, 0)
		-- X : d'un bord à l'autre ; Y : le sens de sa largeur
		item.Low.CFrame = CFrame.fromMatrix(Vector3.xAxis * (-size / 2), Vector3.xAxis, Vector3.zAxis)
		item.High.CFrame = CFrame.fromMatrix(Vector3.xAxis * (size / 2), Vector3.xAxis, Vector3.zAxis)
		item.Beam.Width0, item.Beam.Width1 = size, size
		item.Beam.Transparency = NumberSequence.new(1 - math.clamp(show, 0, 1))
	end
end

local function halo(parent: Instance): MeshPart
	local made = asset("Halo"):Clone()
	made.Color = Color3.fromHex(Config.Wing.Gold)
	made.CFrame = FAR_AWAY
	made.Parent = parent
	return made
end

-- L'auréole, debout, face à l'axe Z de `frame`, qui tourne sur elle-même
local function crown(item: MeshPart, frame: CFrame, radius: number, turn: number)
	local base = asset("Halo").Size
	local wide = math.max(radius, 0.02)
	item.Size = Vector3.new(base.X * wide, base.Y * wide, base.Z * wide)
	item.CFrame = frame * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(turn, 0, 0)
end

----------------------------------------------------------------------------------------------------
-- Une paire d'ailes

type Plume = { Part: MeshPart, Side: number, Along: number, Long: number, Wide: number, Over: number }
type Wings = {
	-- `frame` : entre les deux ailes ; X vers l'aile droite, Y vers le haut, Z vers l'arrière. `open` : 0 repliées,
	-- 1 ouvertes ; `lift` : relevées (degrés)
	Pose: (self: Wings, frame: CFrame, size: number, open: number, lift: number, t: number) -> (),
	Hide: (self: Wings) -> (),
}

local function along(points: { { number } }, s: number): (number, number)
	local place = math.clamp(s, 0, 1) * (#points - 1)
	local index = math.min(math.floor(place), #points - 2)
	local a, b = points[index + 1], points[index + 2]
	local f = place - index
	return a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f
end

-- `veil` : baignées de lumière
local function pairOfWings(from: Instance, veil: boolean): Wings
	local cfg = Config.Wing
	local parent = Instance.new("Model")
	parent.Name = "Wings"
	parent.Parent = from
	if veil then
		local glow = Instance.new("Highlight")
		glow.DepthMode = Enum.HighlightDepthMode.Occluded
		glow.FillColor = Color3.fromHex(cfg.Veil.Color)
		glow.FillTransparency = cfg.Veil.Clear
		glow.OutlineTransparency = 1
		glow.Parent = parent
	end
	local source = asset("Plume")
	local base = source.Size
	local plumes: { Plume } = {}
	local parts: { BasePart } = {}
	for _, side in { 1, -1 } do
		for _, row in cfg.Rows do
			for index = 1, row.Count do
				local s = (index - 1) / (row.Count - 1)
				local part = source:Clone()
				part.Material = Enum.Material.SmoothPlastic
				if row.Gold then
					part.TextureID = ""
					part.Color = Color3.fromHex(cfg.Gold)
				end
				part.CFrame = FAR_AWAY
				part.Parent = parent
				table.insert(parts, part)
				table.insert(plumes, {
					Part = part,
					Side = side,
					Along = row.From + (1 - row.From) * s,
					-- Les plus longues aux deux tiers de l'aile
					Long = row.Long * (0.62 + 0.5 * math.sin(math.pi * (0.2 + 0.62 * s))),
					Wide = row.Wide,
					-- Une sur deux un peu en avant : elles se recouvrent sans se confondre
					Over = row.Over + (if index % 2 == 0 then 0.008 else 0),
				})
			end
		end
	end
	local frames: { CFrame } = table.create(#parts, FAR_AWAY)
	local sized, hidden = 0, true
	local sweep = math.rad(cfg.Sweep)
	local wings = {} :: Wings
	function wings:Pose(frame: CFrame, size: number, open: number, lift: number, t: number)
		hidden = false
		local resize = math.abs(size - sized) > size * 0.01
		if resize then
			sized = size
		end
		local beat = math.sin(t * cfg.Beat.PerSecond * TAU)
		for index, plume in plumes do
			local s = plume.Along
			-- L'épaule s'ouvre d'abord, le bout suit ; au-delà de 1, elles débordent puis reviennent
			local a = open * (1 + cfg.Lag) - cfg.Lag * s
			a = if a <= 1 then smooth(a) else 1 + (a - 1) * 0.5
			local openX, openY = along(cfg.Open, s)
			local foldX, foldY = along(cfg.Folded, s)
			local x, y = foldX + (openX - foldX) * a, foldY + (openY - foldY) * a
			local fan = cfg.Fan[1] + (cfg.Fan[2] - cfg.Fan[1]) * s ^ cfg.Bend
			local rest = cfg.Rest[1] + (cfg.Rest[2] - cfg.Rest[1]) * s
			local angle = math.rad(rest + (fan - rest) * a)
			-- Le battement part de l'épaule et gagne le bout ; `lift` relève l'aile entière
			local raise = math.rad(lift + cfg.Beat.Degrees * beat * (0.4 + 0.6 * s) * math.min(a, 1))
			local c, d = math.cos(raise), math.sin(raise)
			x, y = x * c - y * d, x * d + y * c
			angle += raise
			local out, up = math.cos(angle), math.sin(angle)
			local position = Vector3.new(plume.Side * x * math.cos(sweep), y, x * math.sin(sweep) - plume.Over) * size
			local way = Vector3.new(plume.Side * out * math.cos(sweep), up, out * math.sin(sweep)).Unit
			local lead = Vector3.new(-plume.Side * up, out, 0) -- son bord d'attaque
			local long = plume.Long * size
			if resize then
				plume.Part.Size = Vector3.new(base.X * long, long, plume.Wide * long)
			end
			local face = way:Cross(-lead).Unit
			frames[index] = frame * CFrame.fromMatrix(position, face, way) * CFrame.new(0, long / 2, 0)
		end
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	function wings:Hide()
		if hidden then
			return
		end
		hidden = true
		for index in frames do
			frames[index] = FAR_AWAY
		end
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	return wings
end

----------------------------------------------------------------------------------------------------
-- Seraph : les ailes du joueur, son auréole, la gloire derrière lui

function builders.Seraph(_cfg: any, ctx: Context): Live
	local cfg = Config.Seraph
	local torso = ctx.Character:FindFirstChild("UpperTorso")
	local head = ctx.Character:FindFirstChild("Head")
	if ctx.Afar or not (torso and torso:IsA("BasePart")) or not (head and head:IsA("BasePart")) then
		return { Destroy = function() end }
	end
	local all = folder("HeavenSeraph")
	local wings = pairOfWings(all, false)
	local ring = halo(all)
	local glory = flare(all, Config.Textures.Glory, 1.3, cfg.Glory.Back)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex(cfg.Light.Color)
	light.Range = cfg.Light.Range
	light.Brightness = 0
	light.Parent = glory.Part
	local at = ctx.At
	local openAt = (at.Wings or at.Coil) + cfg.Delay
	local spot = CFrame.new(cfg.At[1], cfg.At[2], cfg.At[3])
	local nimbus = CFrame.new(cfg.Halo.At[1], cfg.Halo.At[2], cfg.Halo.At[3])
	return {
		Step = function(t: number, _u: number)
			local away = t > at.Pierce and t < at.Catch -- il n'est plus à l'image
			if t < openAt or away then
				wings:Hide()
				ring.CFrame = FAR_AWAY
				dark(glory)
				light.Brightness = 0
				return
			end
			local open = backOut((t - openAt) / cfg.OpenSeconds)
			local grow = math.clamp((t - openAt) / (cfg.OpenSeconds * 0.5), 0, 1)
			local lift = cfg.Lift * smooth(open)
			local show = 0
			if t >= at.Catch then
				-- Posé, ailes à demi repliées ; elles claquent à l'explosion
				open = cfg.Landed + (1.06 - cfg.Landed) * backOut((t - ctx.BlastAt) / 0.28)
			elseif t >= at.Release - 0.12 then
				-- Un grand coup d'ailes au moment du lancer
				lift = -26 * math.sin(math.clamp((t - at.Release + 0.12) / 0.4, 0, 1) * math.pi)
			elseif t >= at.Coil then
				lift += 14 * smooth((t - at.Coil) / 0.4) -- armées vers le haut
				show = math.clamp(1 - (t - at.Coil) / 0.3, 0, 1)
			else
				show = math.clamp((t - openAt) / 0.18, 0, 1)
			end
			wings:Pose(torso.CFrame * spot, cfg.Size * (0.35 + 0.65 * grow), open, lift, t)
			crown(
				ring,
				head.CFrame * nimbus,
				cfg.Halo.Radius * backOut((t - openAt - 0.15) / 0.3),
				t * cfg.Halo.Turns * TAU
			)
			glory.Part.Position = torso.Position
			shine(glory, torso.Position, cfg.Glory.Size * (0.5 + 0.5 * open), show * 0.9, t * 9)
			light.Brightness = cfg.Light.Brightness * math.max(show, 0.35) * grow
		end,
		Destroy = function()
			all:Destroy()
		end,
	}
end

----------------------------------------------------------------------------------------------------
-- Gate : les nuages s'écartent, la rosace s'allume, la lumière tombe

function builders.Gate(_cfg: any, ctx: Context): Live
	local cfg = Config.Gate
	local from = ctx.At.Omen or ctx.At.Mark
	local size = ctx.Scale
	local center = ctx.Zenith + UP * cfg.Above * size
	local all = folder("HeavenGate")

	local rosettes: { Card } = {}
	for index in cfg.Rosettes do
		rosettes[index] = card(all, Config.Textures.Rosette)
	end
	local glory = flare(all, Config.Textures.Glory, 1.4, 0)
	type Cloud = { Flare: Flare, Angle: number, Out: number, High: number, Size: number }
	local clouds: { Cloud } = {}
	local cell = Config.CloudCell
	for index = 1, cfg.Clouds.Count do
		local item = flare(all, Config.Textures.Clouds, 1.15, 0)
		item.Image.ImageRectSize = Vector2.new(cell, cell)
		item.Image.ImageRectOffset = Vector2.new(index % 2, index // 2 % 2) * cell
		local far = (index * 0.618) % 1
		clouds[index] = {
			Flare = item,
			Angle = index / cfg.Clouds.Count * TAU + rng:NextNumber(-0.1, 0.1),
			Out = far * cfg.Clouds.Spread,
			High = (far - 0.3) * cfg.Clouds.Rise + rng:NextNumber(-2, 2),
			Size = between(cfg.Clouds.Size) * (0.8 + 0.5 * far),
		}
	end

	-- La mer de nuages, sous la lame
	local floor: { Cloud } = {}
	for index = 1, cfg.Floor.Count do
		local item = flare(all, Config.Textures.Clouds, 1.05, 0)
		item.Image.ImageRectSize = Vector2.new(cell, cell)
		item.Image.ImageRectOffset = Vector2.new(index % 2, index // 2 % 2) * cell
		local far = ((index - 0.5) / cfg.Floor.Count) ^ 0.75
		floor[index] = {
			Flare = item,
			Angle = index * 2.4,
			Out = cfg.Floor.Hole + (cfg.Floor.Edge - cfg.Floor.Hole) * far,
			High = cfg.Floor.Up + rng:NextNumber(-1, 1) * cfg.Floor.Rise,
			Size = between(cfg.Floor.Size) * (0.75 + 0.6 * far),
		}
	end

	-- Rais : du ciel au sol, en couronne, et un grand au milieu
	type Ray = { Beam: Beam, Wide: number, Phase: number }
	local rays: { Ray } = {}
	for index = 0, cfg.Shafts.Count do
		local source, foot = ghost("Ray"), ghost("Foot")
		local angle = index / cfg.Shafts.Count * TAU
		local out = if index == 0 then Vector3.zero else Vector3.new(math.cos(angle), 0, math.sin(angle))
		source.Position = center + out * cfg.Shafts.Radius * size
		foot.Position = ctx.Ground + out * cfg.Shafts.Foot * size * rng:NextNumber(0.8, 1.15) - UP * 3
		source.Parent, foot.Parent = all, all
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Parent, b.Parent = source, foot
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a, b
		beam.Texture = Config.Textures.Shaft
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureSpeed = 0
		beam.FaceCamera = true
		beam.LightInfluence = 0
		beam.LightEmission = 0.75
		beam.Segments = 1
		beam.Width0, beam.Width1 = 0, 0
		beam.ZOffset = -cfg.Shafts.Behind * size
		beam.Transparency = NumberSequence.new(cfg.Shafts.Clear)
		beam.Parent = source
		rays[index + 1] = {
			Beam = beam,
			Wide = (if index == 0 then cfg.Center else between(cfg.Shafts.Width)) * size,
			Phase = index * 1.7,
		}
	end
	return {
		Step = function(t: number, _u: number)
			local a = (t - from) / cfg.OpenSeconds
			if a <= 0 then
				return
			end
			local open = 1 - (1 - math.clamp(a, 0, 1)) ^ 3
			for index, look in cfg.Rosettes do
				lay(
					rosettes[index],
					center + UP * look.Up * size,
					look.Size * size * backOut((a - 0.35 - index * 0.12) / 0.6),
					math.clamp((a - 0.35) * 3, 0, 1),
					t * look.Turns * TAU
				)
			end
			shine(
				glory,
				center + UP * cfg.Glory.Up * size,
				cfg.Glory.Size * size * (0.3 + 0.7 * open),
				open * 0.85,
				t * 5
			)
			local cloud = cfg.Clouds
			local ring = cloud.Radius[1] + (cloud.Radius[2] - cloud.Radius[1]) * open
			for _, item in clouds do
				-- Ils s'écartent en tournant
				local angle = item.Angle + t * cloud.Turns * TAU + (1 - open) * 0.9
				local spot = center
					+ Vector3.new(math.cos(angle), 0, math.sin(angle)) * (ring + item.Out) * size
					+ UP * item.High * size
				shine(item.Flare, spot, item.Size * size, math.clamp(a * 2.5, 0, 1), 0)
			end
			local aloft = t >= ctx.At.Mark and t < ctx.At.Quake
			for _, item in floor do
				local angle = item.Angle + t * cfg.Floor.Turns * TAU
				local spot = ctx.Ground
					+ Vector3.new(math.cos(angle) * item.Out, item.High, math.sin(angle) * item.Out) * size
				shine(item.Flare, spot, item.Size * size, if aloft then 1 else 0, 0)
			end
			for index, ray in rays do
				local lit = smooth((a - 0.5 - (index - 1) * 0.07) / 0.35)
				local breathe = 1 + 0.16 * math.sin(t * 1.6 + ray.Phase)
				ray.Beam.Width0 = ray.Wide * 0.55 * lit * breathe
				ray.Beam.Width1 = ray.Wide * 1.5 * lit * breathe
			end
		end,
		Destroy = function()
			all:Destroy()
		end,
	}
end

----------------------------------------------------------------------------------------------------
-- Aegis : la lame géante a ses propres ailes et son auréole ; de loin, les ailes entourent la colonne de lumière

function builders.Aegis(_cfg: any, ctx: Context): Live
	local cfg = Config.Aegis
	local at = ctx.At
	local all = folder("HeavenAegis")
	local wings = pairOfWings(all, true)
	local ring = halo(all)
	local glory = flare(all, Config.Textures.Glory, 1.3, 6 * ctx.Scale)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex(cfg.Light.Color)
	light.Range = cfg.Light.Range
	light.Brightness = 0
	light.Parent = glory.Part
	local openAt = at.Mark + cfg.Delay
	local right = ctx.Ahead:Cross(UP)
	return {
		Step = function(t: number, _u: number)
			local farAt = at.Far
			if farAt and t >= farAt then
				local a = (t - farAt) / cfg.Far.Seconds
				wings:Pose(
					CFrame.fromMatrix(ctx.Ground + UP * cfg.Far.Up * ctx.Scale + ctx.Ahead * 4, -right, UP),
					cfg.Far.Size * ctx.Scale ^ 0.5 * (0.7 + 0.3 * smooth(a)),
					0.15 + 0.9 * backOut(a),
					0,
					t
				)
				local wide = cfg.Far.Glory * ctx.Scale ^ 0.5 * (0.6 + 0.4 * smooth(a))
				shine(
					glory,
					ctx.Ground + UP * cfg.Far.Up * 2 * ctx.Scale + ctx.Ahead * 12,
					wide,
					0.6 * math.min(a * 2, 1),
					t * 5
				)
				return
			end
			if t < openAt or t >= ctx.RecallAt then
				wings:Hide()
				ring.CFrame = FAR_AWAY
				dark(glory)
				light.Brightness = 0
				return
			end
			local blade, scale = ctx.Blade()
			local open, lift = backOut((t - openAt) / cfg.OpenSeconds), 0
			if t >= at.Quake then
				local snap = backOut((t - at.Quake) / cfg.SnapSeconds)
				open = cfg.Dive.Open + (1.08 - cfg.Dive.Open) * snap
				lift = cfg.Dive.Lift * (1 - snap)
			elseif t >= at.Smite then
				local dive = smooth((t - at.Smite) / 0.22)
				open = 1 + (cfg.Dive.Open - 1) * dive
				lift = cfg.Dive.Lift * dive
			end
			-- Pointe en bas : le haut des ailes est vers le pommeau, leur dos loin de la caméra
			local middle = blade * Vector3.new(0, cfg.At * scale, 0)
			local frame = CFrame.fromMatrix(middle, blade.ZVector, -blade.YVector)
			if frame.ZVector:Dot(ctx.Ahead) < 0 then
				frame = CFrame.fromMatrix(middle, -blade.ZVector, -blade.YVector)
			end
			wings:Pose(frame, cfg.Size * scale, open, lift, t)
			local grow = backOut((t - openAt - 0.1) / 0.4)
			crown(ring, frame * CFrame.new(0, 0, 0.9 * scale), cfg.Halo.Radius * scale * grow, t * cfg.Halo.Turns * TAU)
			-- Pas vue d'en haut : elle cacherait l'animal
			local show = if t >= at.Judge and t < at.Quake then 0 else 0.6
			shine(
				glory,
				middle + ctx.Ahead * 3 * scale,
				cfg.Size * scale * 3.4 * grow,
				show * math.min(grow, 1),
				-t * 7
			)
			light.Brightness = cfg.Light.Brightness
		end,
		Destroy = function()
			all:Destroy()
		end,
	}
end

----------------------------------------------------------------------------------------------------
-- Choir : des épées de lumière en couronne, qui tombent avec elle et se plantent en cercle

function builders.Choir(_cfg: any, ctx: Context): Live
	local cfg = Config.Choir
	local at = ctx.At
	local all = folder("HeavenChoir")
	local size = cfg.Scale * ctx.Scale ^ 0.6
	local _, high = BladeAssets.span(ctx.BladeId)
	local long = (high or 6) * size
	local start = at.Mark + cfg.Delay
	type Sword = { Model: Model, Hang: Vector3, Plant: Vector3, Angle: number, Planted: boolean }
	local swords: { Sword } = {}
	for index = 1, cfg.Count do
		local model = BladeAssets.clone(ctx.BladeId, true)
		if not model then
			break
		end
		model:ScaleTo(size)
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.CastShadow = false
			end
		end
		local angle = (index - 0.5) / cfg.Count * TAU
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		-- Au sol, en arc derrière l'animal
		local arc = math.rad(cfg.Arc) * ((index - 0.5) / cfg.Count - 0.5)
		local back = CFrame.Angles(0, arc, 0):VectorToWorldSpace(ctx.Ahead)
		model:PivotTo(FAR_AWAY)
		model.Parent = all
		swords[index] = {
			Model = model,
			Hang = ctx.Zenith + (out * cfg.Radius - UP * 4) * ctx.Scale,
			Plant = ctx.Ground + back * ctx.Radius * cfg.Plant + UP * long * (1 - cfg.Depth),
			Angle = angle,
			Planted = false,
		}
	end
	return {
		Step = function(t: number, _u: number)
			for index, sword in swords do
				local shown = (t - start - index * cfg.Each) / cfg.AppearSeconds
				if shown <= 0 or sword.Planted then
					continue
				end
				local fall = (t - at.Quake + cfg.DiveSeconds - index * cfg.DiveEach) / cfg.DiveSeconds
				sword.Planted = fall >= 1
				local a = math.clamp(fall, 0, 1)
				-- Elle descend en place, puis tombe, pointe en bas, son plat tourné vers le centre
				local drop = UP * (1 - smooth(shown)) * 14 * ctx.Scale
				local spot = (sword.Hang + drop):Lerp(sword.Plant, a * a)
				sword.Model:PivotTo(CFrame.new(spot) * CFrame.Angles(0, -sword.Angle, 0) * CFrame.Angles(math.pi, 0, 0))
			end
		end,
		Blast = function(_t: number)
			all:Destroy()
			table.clear(swords)
		end,
		Destroy = function()
			all:Destroy()
		end,
	}
end

----------------------------------------------------------------------------------------------------
-- Plumes : soufflées à chaque grand moment, elles retombent en se balançant

function builders.Plumes(_cfg: any, ctx: Context): Live
	local cfg = Config.Plumes
	local at = ctx.At
	local all = folder("HeavenPlumes")
	local source = asset("Plume")
	local base = source.Size
	type Drift =
		{ Part: MeshPart, From: Vector3, Speed: Vector3, At: number, Fall: number, Turn: Vector3, Phase: number }
	local drifts: { Drift } = {}
	for index = 1, cfg.Count do
		local part = source:Clone()
		part.Material = Enum.Material.SmoothPlastic
		part.CFrame = FAR_AWAY
		part.Parent = all
		drifts[index] = {
			Part = part,
			From = Vector3.zero,
			Speed = Vector3.zero,
			At = -100,
			Fall = 0,
			Turn = Vector3.zero,
			Phase = 0,
		}
	end
	local cursor = 0
	local function burst(name: string, center: Vector3, t: number, scale: number)
		local look = cfg.Bursts[name]
		for _ = 1, look.Count do
			cursor = cursor % #drifts + 1
			local drift = drifts[cursor]
			local way = rng:NextUnitVector()
			way = Vector3.new(way.X, math.abs(way.Y) * 0.8 - 0.1, way.Z)
			local long = between(cfg.Size) * look.Size * scale
			drift.Part.Size = Vector3.new(base.X, base.Y, base.Z * 1.25) * long
			drift.From = center + way * look.Radius * scale * rng:NextNumber(0.4, 1)
			drift.Speed = way * between(look.Speed) * scale
			drift.At = t
			drift.Fall = between(cfg.Fall) * math.sqrt(look.Size * scale)
			drift.Turn = Vector3.new(rng:NextNumber(0.5, 1.5), rng:NextNumber(-1, 1), rng:NextNumber(0.4, 1.2)) * 2
			drift.Phase = rng:NextNumber() * TAU
		end
	end

	type Cue = { Name: string, At: number, Center: () -> Vector3, Scale: number }
	local function onPrey(): Vector3
		return ctx.Prey
	end
	local cues: { Cue } = {
		{
			Name = "Mark",
			At = at.Mark + Config.Aegis.Delay + 0.1,
			Center = function(): Vector3
				local blade = ctx.Blade()
				return blade.Position
			end,
			Scale = ctx.Scale,
		},
		{ Name = "Quake", At = at.Quake, Center = onPrey, Scale = ctx.Scale },
		{ Name = "Blast", At = ctx.BlastAt, Center = onPrey, Scale = ctx.Scale },
	}
	local torso = ctx.Character:FindFirstChild("UpperTorso")
	if at.Wings and torso and torso:IsA("BasePart") then
		table.insert(cues, {
			Name = "Wings",
			At = at.Wings + Config.Seraph.Delay + 0.1,
			Center = function(): Vector3
				return torso.Position
			end,
			Scale = 1,
		})
	end
	return {
		Step = function(t: number, _u: number)
			for index = #cues, 1, -1 do
				local cue = cues[index]
				if t >= cue.At then
					table.remove(cues, index)
					burst(cue.Name, cue.Center(), t, cue.Scale)
				end
			end
			for _, drift in drifts do
				local age = t - drift.At
				if age > cfg.Seconds then
					if drift.At > -100 then
						drift.At = -100
						drift.Part.CFrame = FAR_AWAY
					end
					continue
				end
				-- L'air freine l'élan, puis elles descendent en se balançant
				local run = (1 - math.exp(-cfg.Drag * age)) / cfg.Drag
				local sway = math.sin(age * 2.6 + drift.Phase) * cfg.Sway * math.min(age, 1)
				local position = drift.From
					+ drift.Speed * run
					+ Vector3.new(math.cos(drift.Phase), 0, math.sin(drift.Phase)) * sway
					- UP * drift.Fall * age
				local turn = drift.Turn * age
				drift.Part.CFrame = CFrame.new(position) * CFrame.Angles(turn.X + drift.Phase, turn.Y, turn.Z)
				local eye = (position - Workspace.CurrentCamera.CFrame.Position).Magnitude
				local gone = math.clamp((age - cfg.Seconds + 0.5) / 0.5, 0, 1)
				drift.Part.Transparency = math.max(gone, 1 - math.clamp(eye / cfg.Near - 1, 0, 1))
			end
		end,
		Destroy = function()
			all:Destroy()
		end,
	}
end

----------------------------------------------------------------------------------------------------
-- Sigil : à l'impact, la rosace s'imprime au sol et une étoile éclate ; une autre à l'explosion

function builders.Sigil(_cfg: any, ctx: Context): Live
	local cfg = Config.Quake
	local at = ctx.At
	local all = folder("HeavenSigil")
	local rosette = card(all, Config.Textures.Rosette)
	local nova = flare(all, Config.Textures.Nova, 1.6, 0)
	local light = Instance.new("PointLight")
	light.Color = WHITE
	light.Range = 50
	light.Brightness = 0
	light.Parent = nova.Part
	return {
		Step = function(t: number, _u: number)
			if t < at.Quake then
				return
			end
			lay(
				rosette,
				ctx.Ground + UP * 0.25,
				cfg.Rosette.Radii * ctx.Radius * backOut((t - at.Quake) / cfg.Rosette.Seconds),
				1 - math.clamp((t - ctx.BlastAt) / cfg.Rosette.FadeSeconds, 0, 1),
				t * cfg.Rosette.Turns * TAU
			)
			local since = if t >= ctx.BlastAt then t - ctx.BlastAt else t - at.Quake
			local a = math.clamp(since / cfg.Nova.Seconds, 0, 1)
			local blast = if t >= ctx.BlastAt then cfg.Nova.Blast else 1
			local wide = cfg.Nova.Size * blast * ctx.Scale * (0.45 + 0.55 * (1 - (1 - a) ^ 3))
			shine(nova, ctx.Prey, wide, (1 - a) ^ 1.4, 0)
			light.Brightness = cfg.Nova.Light * (1 - a)
		end,
		Destroy = function()
			all:Destroy()
		end,
	}
end

-- Les images à charger avant la scène
function Heaven.images(): { string }
	local found: { string } = {}
	for _, id in Config.Textures do
		table.insert(found, id)
	end
	return found
end

return Heaven
