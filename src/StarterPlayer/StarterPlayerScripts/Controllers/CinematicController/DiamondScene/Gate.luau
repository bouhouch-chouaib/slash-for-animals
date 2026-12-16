--!strict
-- Le décor de lumière de la scène Diamant (Config/Diamond) : sceau ouvert dans le ciel et ses rais, givre au sol,
-- auréole, poussière de diamant. Des Beams pour ce qui est grand ou à plat : Roblox n'affiche plus les SurfaceGui
-- lointains en qualité graphique basse.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Config.Diamond)
local Bloom = require(script.Parent.Parent.ApexScene.Bloom)

export type Gate = {
	Open: (self: Gate, t: number) -> (),
	Frost: (self: Gate, t: number, at: Vector3, size: number) -> (),
	Step: (self: Gate, t: number, camera: Camera) -> (),
	Halo: (self: Gate, at: Vector3, size: number, show: number, t: number) -> (),
	Glints: (self: Gate, at: Vector3, size: number, count: number) -> (),
	Dim: (self: Gate, show: number) -> (), -- sceau et rais : 1 plein, 0 éteint
	Destroy: (self: Gate) -> (),
}

local Gate = {}

local TAU = math.pi * 2
local UP = Vector3.yAxis

local rng = Random.new()

local function beamOf(parent: Instance, texture: string): (Attachment, Attachment, Beam)
	local low, high = Instance.new("Attachment"), Instance.new("Attachment")
	low.Parent, high.Parent = parent, parent
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = low, high
	beam.Texture = texture
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureSpeed = 0
	beam.LightInfluence = 0
	beam.LightEmission = 0.6
	beam.Segments = 1
	beam.Enabled = false
	beam.Parent = parent
	return low, high, beam
end

type Card = { Part: Part, Low: Attachment, High: Attachment, Beam: Beam }
local function card(parent: Instance, texture: string, over: number): Card
	local part = Bloom.ghost("DiamondCard", Vector3.zero)
	local low, high, beam = beamOf(part, texture)
	beam.FaceCamera = false
	beam.Brightness = 1.5
	beam.ZOffset = over
	part.Parent = parent
	return { Part = part, Low = low, High = high, Beam = beam }
end

-- Image à plat, vue du dessus comme du dessous
local function lay(item: Card, at: Vector3, size: number, show: number, turn: number)
	local on = show > 0.01 and size > 0.05
	item.Beam.Enabled = on
	if on then
		item.Part.CFrame = CFrame.new(at) * CFrame.Angles(0, turn, 0)
		item.Low.CFrame = CFrame.fromMatrix(Vector3.xAxis * (-size / 2), Vector3.xAxis, Vector3.zAxis)
		item.High.CFrame = CFrame.fromMatrix(Vector3.xAxis * (size / 2), Vector3.xAxis, Vector3.zAxis)
		item.Beam.Width0, item.Beam.Width1 = size, size
		item.Beam.Transparency = NumberSequence.new(1 - math.clamp(show, 0, 1))
	end
end

local function emitter(parent: Instance, texture: string): ParticleEmitter
	local made = Instance.new("ParticleEmitter")
	made.Texture = texture
	made.LightEmission = 1
	made.LightInfluence = 0
	made.Brightness = 3
	made.Color = ColorSequence.new(Color3.fromHex("#FFFFFF"), Color3.fromHex("#A8ECFF"))
	made.Rotation = NumberRange.new(-25, 25)
	made.RotSpeed = NumberRange.new(-60, 60)
	made.Enabled = false
	made.Parent = parent
	return made
end

-- `foot` : là où elle se pose ; `tall` : sa hauteur
function Gate.new(foot: Vector3, tall: number): Gate
	local cfg = Config.Gate
	local folder = Instance.new("Folder")
	folder.Name = "DiamondGate"
	folder.Parent = Workspace
	local center = foot + UP * cfg.Up * tall
	local openAt = math.huge
	local shown = 1

	local sigils: { Card } = {}
	for index in cfg.Sigils do
		sigils[index] = card(folder, Config.Textures.Sigil, 0)
	end
	-- Les grands dessins sont d'abord dessinés devant la caméra, presque invisibles : Roblox charge à part les images du
	-- monde et celles de l'interface, et ils s'ouvriraient flous
	local warming: { Card } = {}
	for _, name in { "Frost", "Sigil", "Shaft" } do
		table.insert(warming, card(folder, Config.Textures[name], 0))
	end
	type Ray = { Beam: Beam, Wide: number, Clear: number, Phase: number }
	local rays: { Ray } = {}
	for index = 0, cfg.Shafts.Count do
		local part = Bloom.ghost("DiamondRay", center)
		local low, high, beam = beamOf(part, Config.Textures.Shaft)
		local angle = index / cfg.Shafts.Count * TAU
		local out = if index == 0 then Vector3.zero else Vector3.new(math.cos(angle), 0, math.sin(angle)) * tall
		-- Du ciel vers le sol
		low.Position = out * cfg.Shafts.Radius
		high.Position = out * cfg.Shafts.Foot - UP * (cfg.Up * tall + 3)
		beam.FaceCamera = true
		beam.ZOffset = -tall -- derrière elle
		part.Parent = folder
		rays[index + 1] = {
			Beam = beam,
			Wide = (if index == 0 then cfg.Center.Width else rng:NextNumber(cfg.Shafts.Width[1], cfg.Shafts.Width[2]))
				* tall,
			Clear = if index == 0 then cfg.Center.Clear else cfg.Shafts.Clear,
			Phase = index * 1.7,
		}
	end

	local halo = Bloom.ghost("DiamondHalo", foot)
	local haloGui = Instance.new("BillboardGui")
	haloGui.LightInfluence = 0
	haloGui.Brightness = 1.4
	haloGui.Enabled = false
	haloGui.Parent = halo
	local haloImage = Instance.new("ImageLabel")
	haloImage.BackgroundTransparency = 1
	haloImage.Size = UDim2.fromScale(1, 1)
	haloImage.Image = Config.Textures.Halo
	haloImage.Parent = haloGui
	halo.Parent = folder

	local snowCfg = Config.Snow
	local snowBox = Bloom.ghost("DiamondSnow", foot)
	snowBox.Size = Vector3.new(snowCfg.Box, snowCfg.Box * 0.6, snowCfg.Box)
	local snow = emitter(snowBox, Config.Textures.Glint)
	snow.Shape = Enum.ParticleEmitterShape.Box
	snow.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	snow.EmissionDirection = Enum.NormalId.Bottom
	snow.ZOffset = -2
	snow.Speed = NumberRange.new(snowCfg.Fall * 0.5, snowCfg.Fall)
	snow.Lifetime = NumberRange.new(snowCfg.Seconds[1], snowCfg.Seconds[2])
	snow.Rate = snowCfg.Rate
	snow.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, snowCfg.Size[2], snowCfg.Size[2] - snowCfg.Size[1]),
		NumberSequenceKeypoint.new(1, 0),
	})
	snowBox.Parent = folder

	local burstBox = Bloom.ghost("DiamondGlints", foot)
	local burst = emitter(burstBox, Config.Textures.Glint)
	burst.Shape = Enum.ParticleEmitterShape.Box
	burst.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	burst.Lifetime = NumberRange.new(0.35, 0.9)
	burst.SpreadAngle = Vector2.new(180, 180)
	burst.Drag = 3
	burstBox.Parent = folder

	local frosts: { { Card: Card, At: Vector3, Size: number, From: number, Turn: number } } = {}

	local gate = {} :: Gate
	function gate:Open(t: number)
		openAt = t
	end
	function gate:Frost(t: number, at: Vector3, size: number)
		local made = card(folder, Config.Textures.Frost, 0)
		made.Beam.LightEmission, made.Beam.Brightness = 0.15, 1 -- sinon le sol n'est qu'une tache blanche
		table.insert(frosts, {
			Card = made,
			At = at + UP * (0.12 + 0.05 * #frosts),
			Size = size,
			From = t,
			Turn = rng:NextNumber() * TAU,
		})
	end
	function gate:Dim(show: number)
		shown = show
	end
	function gate:Halo(at: Vector3, size: number, show: number, t: number)
		haloGui.Enabled = show > 0.01
		if haloGui.Enabled then
			halo.Position = at
			haloGui.Size = UDim2.fromScale(size, size)
			haloImage.ImageTransparency = 1 - show * (1 - Config.Empress.Halo.Clear)
			haloImage.Rotation = t * Config.Empress.Halo.Turns * 360
		end
	end
	function gate:Glints(at: Vector3, size: number, count: number)
		burstBox.Position = at
		burstBox.Size = Vector3.one * math.max(size, 0.2)
		burst.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.25, math.clamp(size * 0.12, 0.4, 2.2), 0.2),
			NumberSequenceKeypoint.new(1, 0),
		})
		burst.Speed = NumberRange.new(size * 0.4, size * 1.6)
		burst:Emit(count)
	end
	function gate:Step(t: number, camera: Camera)
		for _, frost in frosts do
			local a = math.clamp((t - frost.From) / Config.Frost.Seconds, 0, 1)
			lay(
				frost.Card,
				frost.At,
				frost.Size * (1 - (1 - a) ^ 3),
				math.min(a * 4, 1) * Config.Frost.Show,
				frost.Turn
			)
		end
		snow.Enabled = true
		snowBox.CFrame = camera.CFrame.Rotation + (camera.CFrame * Vector3.new(0, 2, -snowCfg.Box / 2 - snowCfg.Near))
		for _, item in warming do
			lay(item, Vector3.zero, cfg.Warm.Size, 1 - Config.Warm, 0)
			item.Part.CFrame = camera.CFrame * CFrame.new(0, 0, -cfg.Warm.Ahead) * CFrame.Angles(math.pi / 2, 0, 0)
		end
		local a = (t - openAt) / cfg.OpenSeconds
		if a >= 1 and #warming > 0 then
			for _, item in warming do
				item.Part:Destroy()
			end
			table.clear(warming)
		end
		for index, look in cfg.Sigils do
			local u = math.clamp(a - index * 0.12, 0, 1)
			lay(
				sigils[index],
				center + UP * look.Up * tall,
				look.Size * tall * (1 - (1 - u) ^ 4),
				math.min(u * 3, 1) * shown,
				t * look.Turns * TAU
			)
		end
		for _, ray in rays do
			local u = math.clamp(a * 1.4 - 0.4, 0, 1)
			ray.Beam.Enabled = u > 0 and shown > 0.01
			if ray.Beam.Enabled then
				local breath = 0.85 + 0.15 * math.sin(t * 1.6 + ray.Phase)
				ray.Beam.Width0 = ray.Wide * u * breath * 0.6
				ray.Beam.Width1 = ray.Wide * u * breath
				ray.Beam.Transparency = NumberSequence.new(1 - (1 - ray.Clear) * shown * u)
			end
		end
	end
	function gate:Destroy()
		folder:Destroy()
	end
	return gate
end

return Gate
