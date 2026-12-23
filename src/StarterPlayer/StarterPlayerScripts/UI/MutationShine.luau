--!strict
-- Fait briller et vivre les animaux mutés dans le monde (chiffres : Config/MutationGlow) : lumières qui
-- tournent autour du corps, étincelles en étoile, grands éclats, éclats de diamant en orbite. `attach` suffit : l'effet suit l'animal,
-- s'éteint quand il est loin ou caché, et disparaît avec lui.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Glow = require(ReplicatedStorage.Config.MutationGlow)
local Theme = require(ReplicatedStorage.Config.Theme)

type Shard = { Part: MeshPart, Base: Vector3, Size: number, Share: number, High: number }
type Shine = {
	Model: Model,
	Root: BasePart,
	Look: Glow.Glow,
	Height: number, -- à l'échelle 1
	Reach: Vector3, -- demi-largeur et demi-longueur, à l'échelle 1
	Scale: number, -- échelle des derniers réglages
	Spots: { Attachment },
	Lights: { PointLight },
	Flows: { { Texture: Texture, Top: number } }, -- image qui coule (Shared/AnimalRig)
	Shards: { Shard },
	Sparkle: ParticleEmitter,
	Flash: ParticleEmitter,
	Clock: number,
	NextFlash: number,
	Lit: boolean,
	Near: boolean,
}

local MutationShine = {}

local shines: { [Model]: Shine } = {}
local connection: RBXScriptConnection? = nil
local sinceSort = math.huge

-- Couleur à l'instant `u` (0 à 1) d'une suite qui boucle
local function colorAt(hexes: { string }, u: number): Color3
	local at = u % 1 * #hexes
	local index = math.floor(at)
	local from, to = hexes[index % #hexes + 1], hexes[(index + 1) % #hexes + 1]
	return Color3.fromHex(from):Lerp(Color3.fromHex(to), at - index)
end

local function starEmitter(name: string, parent: Instance, look: Glow.Glow, brightness: number, spin: number)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = name
	emitter.Texture = Theme.Images.Sparkle
	local keys = {}
	for index, hex in look.Spark do
		table.insert(keys, ColorSequenceKeypoint.new((index - 1) / math.max(#look.Spark - 1, 1), Color3.fromHex(hex)))
	end
	emitter.Color = ColorSequence.new(keys)
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.Brightness = brightness
	emitter.Rotation = NumberRange.new(-20, 20)
	emitter.RotSpeed = NumberRange.new(-spin, spin)
	emitter.Enabled = false
	emitter.Parent = parent
	return emitter
end

-- Une étoile s'ouvre puis se referme
local function bloom(size: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.35, size, size * 0.3),
		NumberSequenceKeypoint.new(1, 0),
	})
end

-- Tailles des effets pour l'échelle actuelle du modèle
local function fit(shine: Shine)
	local size = shine.Height * shine.Scale
	local force = math.min((Glow.Soften.From / math.max(size, 0.1)) ^ Glow.Soften.Power, 1)
	for _, light in shine.Lights do
		light.Brightness = shine.Look.Brightness * force
		light.Range = math.min(size * Glow.Orbit.Range, Glow.Orbit.MaxRange)
	end
	local run = shine.Look.Flow
	for _, flow in if run then shine.Flows else {} do
		flow.Texture.StudsPerTileU = size * (run :: Glow.Flow).Tile
		flow.Texture.StudsPerTileV = size * (run :: Glow.Flow).Tile
	end
	for _, shard in shine.Shards do
		shard.Part.Size = shard.Base * shard.Size * size
	end
	shine.Sparkle.Size = bloom(size * Glow.Sparkle.Size)
	shine.Sparkle.Speed = NumberRange.new(size * Glow.Sparkle.Rise * 0.5, size * Glow.Sparkle.Rise)
	shine.Sparkle.ZOffset = size * 0.1
	shine.Flash.Size = bloom(size * Glow.Flash.Size)
	shine.Flash.ZOffset = size * 0.3
end

local function setLit(shine: Shine, on: boolean)
	if shine.Lit ~= on then
		shine.Lit = on
		for _, light in shine.Lights do
			light.Enabled = on
		end
		for _, shard in shine.Shards do
			shard.Part.Parent = if on then Workspace else nil
		end
	end
end

local function setNear(shine: Shine, on: boolean)
	if shine.Near ~= on then
		shine.Near = on
		shine.Sparkle.Enabled = on
	end
end

-- Les plus proches de la caméra sont éclairés, les autres proches gardent leurs étincelles
local function sort(eye: Vector3)
	local near: { { Shine: Shine, Distance: number } } = {}
	for _, shine in shines do
		local distance = (shine.Root.Position - eye).Magnitude - shine.Height
		local shown = shine.Model:IsDescendantOf(Workspace)
		setNear(shine, shown and distance < Glow.SparkDistance)
		if shown and distance < Glow.LightDistance then
			table.insert(near, { Shine = shine, Distance = distance })
		else
			setLit(shine, false)
		end
	end
	table.sort(near, function(a, b)
		return a.Distance < b.Distance
	end)
	for index, entry in near do
		setLit(entry.Shine, index <= Glow.MaxLit)
	end
end

local function step(shine: Shine, dt: number)
	if not shine.Near then
		return
	end
	shine.Clock += dt
	local scale = shine.Model:GetScale()
	if math.abs(scale - shine.Scale) > 0.01 * shine.Scale then
		shine.Scale = scale
		fit(shine)
	end
	local look, orbit = shine.Look, Glow.Orbit
	local size = shine.Height * scale
	local count = #shine.Spots
	for index, spot in shine.Spots do
		local share = (index - 1) / count
		local angle = (shine.Clock / look.TurnSeconds + share) * 2 * math.pi
		local gap = size * orbit.Gap
		spot.Position = Vector3.new(
			math.sin(angle) * (shine.Reach.X * scale + gap),
			size * (orbit.Height + orbit.Bob * math.sin(angle * 2 + index)),
			-math.cos(angle) * (shine.Reach.Z * scale + gap)
		)
		if #look.Colors > 1 then
			shine.Lights[index].Color = colorAt(look.Colors, shine.Clock / look.CycleSeconds + share)
		end
	end
	if look.Flow then
		local run = shine.Clock / look.Flow.Seconds % 1 * size * look.Flow.Tile
		-- Un sucre d'orge arc-en-ciel : ses rayures prennent toutes les couleurs, éclaircies
		local hue = if look.Flow.Cycle
			then colorAt(look.Colors, shine.Clock / look.CycleSeconds):Lerp(Color3.new(1, 1, 1), 0.3)
			else nil
		for _, flow in shine.Flows do
			if hue then
				flow.Texture.Color3 = hue
			end
			flow.Texture.OffsetStudsV = -flow.Top * scale - run
		end
	end
	local ring = look.Shards
	if ring and shine.Lit then
		-- Autour du monde, pas du corps : ils restent droits quand l'animal penche
		local feet = shine.Root.Position
		local wide = math.max(shine.Reach.X, shine.Reach.Z) * scale + size * ring.Gap
		for index, shard in shine.Shards do
			local angle = (shine.Clock / ring.TurnSeconds + shard.Share) * 2 * math.pi
			local high = size * (shard.High + ring.Bob * math.sin(shine.Clock * 1.7 + index * 2))
			shard.Part.CFrame = CFrame.new(feet + Vector3.new(math.sin(angle) * wide, high, math.cos(angle) * wide))
				* CFrame.Angles(0.35, shine.Clock * 1.3 + index, 0.2)
		end
	end
	if shine.Clock >= shine.NextFlash then
		shine.NextFlash = shine.Clock + look.FlashEvery * (0.7 + math.random() * 0.6)
		shine.Flash:Emit(1)
	end
end

local function stepAll(dt: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	sinceSort += dt
	if sinceSort >= Glow.SortEvery then
		sinceSort = 0
		sort(camera.CFrame.Position)
	end
	for _, shine in shines do
		step(shine, dt)
	end
end

-- Les éclats de diamant, du plus bas au plus haut. Absents de la place : il brille sans eux
local function makeShards(ring: Glow.Shards): { Shard }
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local effects = assets and assets:FindFirstChild("Effects")
	local source = effects and effects:FindFirstChild("Diamond")
	local made: { Shard } = {}
	for index = 1, if source then ring.Count else 0 do
		local piece = (source :: Instance):FindFirstChild(if index % 3 == 0 then "Brilliant" else "Splinter")
		if piece and piece:IsA("MeshPart") then
			local part = piece:Clone()
			part.Name = "MutationShard"
			local u = (index - 1) / math.max(ring.Count - 1, 1)
			table.insert(made, {
				Part = part,
				Base = piece.Size,
				Size = ring.Size[1] + (ring.Size[2] - ring.Size[1]) * (index * 0.618 % 1),
				Share = index * 0.618 % 1,
				High = ring.Height[1] + (ring.Height[2] - ring.Height[1]) * u,
			})
		end
	end
	return made
end

local function forget(model: Model)
	local gone = shines[model]
	if gone then
		for _, shard in gone.Shards do
			shard.Part:Destroy()
		end
	end
	shines[model] = nil
	if next(shines) == nil and connection then
		connection:Disconnect()
		connection = nil
	end
end

-- À appeler juste après la construction du modèle, encore à l'échelle 1. Ni mutation ni `candy` : ne fait rien.
function MutationShine.attach(model: Model, mutation: string?, height: number, candy: boolean?)
	local look = Glow.of(mutation, candy)
	local root = model.PrimaryPart
	if not look or not root or shines[model] then
		return
	end
	-- Les étincelles naissent sur la plus grande pièce du corps
	local body: BasePart = root
	local biggest = 0
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part ~= root and not (part:GetAttribute("Glow") or part:GetAttribute("Skin")) then
			part.Reflectance = math.max(part.Reflectance, look.Reflect)
			local volume = part.Size.X * part.Size.Y * part.Size.Z
			if volume > biggest then
				body, biggest = part, volume
			end
		end
	end

	local flows = {}
	for _, texture in model:QueryDescendants("Texture") do
		local top = texture:GetAttribute("Top")
		if texture:IsA("Texture") and type(top) == "number" then
			table.insert(flows, { Texture = texture, Top = top })
		end
	end

	local spots, lights = {}, {}
	for index = 1, look.Lights do
		local spot = Instance.new("Attachment")
		spot.Name = "Shine"
		local light = Instance.new("PointLight")
		light.Color = colorAt(look.Colors, (index - 1) / look.Lights)
		light.Enabled = false
		light.Parent = spot
		spot.Parent = root
		table.insert(spots, spot)
		table.insert(lights, light)
	end

	local sparkle = starEmitter("Sparkle", body, look, Glow.Sparkle.Brightness, Glow.Sparkle.Spin)
	sparkle.Rate = look.Sparkles
	sparkle.Lifetime = NumberRange.new(Glow.Sparkle.Life[1], Glow.Sparkle.Life[2])
	sparkle.Shape = Enum.ParticleEmitterShape.Box
	sparkle.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	sparkle.EmissionDirection = Enum.NormalId.Top

	local flash = starEmitter("Flash", body, look, Glow.Flash.Brightness, Glow.Flash.Spin)
	flash.Lifetime = NumberRange.new(Glow.Flash.Life)
	flash.Speed = NumberRange.new(0)
	flash.LockedToPart = true
	flash.Shape = Enum.ParticleEmitterShape.Box
	flash.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface

	local extents = model:GetExtentsSize()
	local shine: Shine = {
		Model = model,
		Root = root,
		Look = look,
		Height = height,
		Reach = extents / 2,
		Scale = model:GetScale(),
		Spots = spots,
		Lights = lights,
		Flows = flows,
		Shards = if look.Shards then makeShards(look.Shards) else {},
		Sparkle = sparkle,
		Flash = flash,
		Clock = math.random() * 10,
		NextFlash = 0,
		Lit = false,
		Near = false,
	}
	fit(shine)
	shines[model] = shine
	sinceSort = math.huge
	model.Destroying:Once(function()
		forget(model)
	end)
	if not connection then
		connection = RunService.RenderStepped:Connect(stepAll)
	end
end

return MutationShine
