--!strict
-- Grands effets de lumière du palier 5 : un éclat dessiné qui grandit (le motif d'impact de la lame, en trois
-- couleurs), et une colonne de lumière. Tout est local et se retire tout seul.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Choreo = require(ReplicatedStorage.Config.Choreo)
local Impacts = require(ReplicatedStorage.Config.Impacts)

export type Palette = { [string]: string }

local Bloom = {}

local GROW = 0.12 -- taille de départ, en part de la taille finale

local rng = Random.new()

function Bloom.ghost(name: string, position: Vector3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Vector3.one * 0.2
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Position = position
	return part
end

-- `size` : studs ; `near` : avancé d'autant vers la caméra
function Bloom.burst(at: Vector3, hero: string, palette: Palette, size: number, seconds: number, near: number): Instance
	local part = Bloom.ghost("ApexBloom", at)
	local turn = rng:NextNumber(0, 360)
	for layer, look in
		{
			{ Color = "Ink", Size = 1.08, Late = 0 },
			{ Color = "A", Size = 1, Late = 0 },
			{ Color = "B", Size = 0.74, Late = 0.05 },
			{ Color = "Paper", Size = 0.5, Late = 0.09 },
		}
	do
		local gui = Instance.new("BillboardGui")
		gui.LightInfluence = 0
		gui.Brightness = 1.3
		gui.StudsOffset = Vector3.zAxis * (near + layer * 0.05)
		gui.Size = UDim2.fromScale(size * GROW, size * GROW)
		gui.Parent = part
		local label = Instance.new("ImageLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Image = Impacts.Textures[hero]
		label.ImageColor3 = Color3.fromHex(palette[look.Color])
		label.Rotation = turn + layer * 23
		label.Parent = gui
		TweenService:Create(
			gui,
			TweenInfo.new(seconds * 0.55, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, look.Late),
			{ Size = UDim2.fromScale(size * look.Size, size * look.Size) }
		):Play()
		TweenService:Create(
			label,
			TweenInfo.new(seconds * 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, seconds * 0.5),
			{ ImageTransparency = 1, Rotation = label.Rotation + 30 }
		):Play()
	end
	part.Parent = Workspace
	Debris:AddItem(part, seconds + 0.2)
	return part
end

-- Une lueur ronde qui reste, en couches de plus en plus petites
function Bloom.glow(at: Vector3, image: string, layers: { { Color: string, Size: number, Clear: number } }): Part
	local part = Bloom.ghost("ApexGlow", at)
	for layer, look in layers do
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromScale(look.Size, look.Size)
		gui.LightInfluence = 0
		gui.StudsOffset = Vector3.zAxis * layer * 3
		gui.Parent = part
		local label = Instance.new("ImageLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Image = image
		label.ImageColor3 = Color3.fromHex(look.Color)
		label.ImageTransparency = look.Clear
		label.Parent = gui
	end
	part.Parent = Workspace
	return part
end

-- Colonne de lumière de `from` vers `way`, en trois couleurs
function Bloom.pillar(
	from: Vector3,
	way: Vector3,
	palette: Palette,
	width: number,
	long: number,
	stay: number
): Instance
	local part = Bloom.ghost("ApexPillar", from)
	local low, high = Instance.new("Attachment"), Instance.new("Attachment")
	high.Position = way * long
	low.Parent, high.Parent = part, part
	for layer, look in { { Color = "A", Wide = 1 }, { Color = "B", Wide = 0.62 }, { Color = "Paper", Wide = 0.34 } } do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = low, high
		beam.Texture = Choreo.FxTextures.DashGlow
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureSpeed = 0
		beam.FaceCamera = true
		beam.LightInfluence = 0
		beam.LightEmission = 0.35
		beam.Segments = 1
		beam.ZOffset = layer * 0.4
		beam.Width0, beam.Width1 = 0, 0
		beam.Color = ColorSequence.new(Color3.fromHex(palette[look.Color]))
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.6, 0.15),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.Parent = part
		local wide = width * look.Wide
		TweenService:Create(
			beam,
			TweenInfo.new(0.1, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Width0 = wide, Width1 = wide * 1.3 }
		):Play()
		TweenService:Create(
			beam,
			TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.1 + stay),
			{ Width0 = 0, Width1 = 0 }
		):Play()
	end
	part.Parent = Workspace
	Debris:AddItem(part, stay + 0.8)
	return part
end

return Bloom
