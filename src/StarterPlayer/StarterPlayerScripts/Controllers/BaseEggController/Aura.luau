--!strict
-- Aura manga de l'œuf du jour (Config/BaseEgg.Aura, images de tools/vfx/egg_aura.py) : un éclat rouge et magenta
-- tourne au sol, quelques griffes d'énergie se dressent et se referment sur lui, et de petits tourbillons blancs montent. Prêt à éclore, tout accélère et s'étend. Rangée avec le dossier de l'œuf.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config.BaseEgg)
local BladeAuras = require(ReplicatedStorage.Config.BladeAuras)

local THIN = 0.05
local GOLDEN = 0.618

export type Aura = {
	-- `grow` : 0 à 1, l'œuf apparaît
	Draw: (self: Aura, now: number, grow: number, ready: boolean) -> (),
}

type Claw = { Beam: Beam, Foot: Attachment, Tip: Attachment, Phase: number, Slot: number, Turn: number, Angle: number }

local Aura = {}

local function ghost(name: string, size: Vector3, at: CFrame, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = at
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

local function newFloor(base: CFrame, height: number, parent: Instance): (Part, ImageLabel)
	local cfg = Config.Aura
	local part = ghost("AuraFloor", Vector3.new(1, THIN, 1), base * CFrame.new(0, height, 0), parent)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(512, 512)
	gui.LightInfluence = 0
	gui.Brightness = cfg.Brightness
	gui.MaxDistance = cfg.MaxDistance
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Image = cfg.Images.Burst
	label.Parent = gui
	gui.Parent = part
	return part, label
end

local function newClaw(index: number, holder: Part): Claw
	local cfg = Config.Aura.Claws
	local foot, tip = Instance.new("Attachment"), Instance.new("Attachment")
	foot.Parent, tip.Parent = holder, holder
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = tip, foot -- le haut de l'image est du côté d'Attachment0
	beam.Texture = Config.Aura.Images.Claw
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureSpeed = 0
	beam.FaceCamera = true
	beam.LightInfluence = 0
	beam.LightEmission = 0
	beam.Brightness = Config.Aura.Brightness
	beam.Segments = cfg.Segments
	beam.Transparency = NumberSequence.new(1)
	beam.Parent = holder
	return { Beam = beam, Foot = foot, Tip = tip, Phase = index * GOLDEN % 1, Slot = index, Turn = -1, Angle = 0 }
end

-- Une griffe sort de terre à `angle`, s'écarte puis se penche vers l'œuf ; `rise` : 0 couchée, 1 dressée
local function bend(claw: Claw, angle: number, rise: number, size: number, alpha: number)
	local cfg = Config.Aura.Claws
	local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local lean = angle + cfg.Twist
	local over = Vector3.new(math.cos(lean), 0, math.sin(lean))
	local tall = cfg.Height * size * rise
	claw.Foot.Position = out * cfg.Foot * size
	claw.Foot.Axis = (out * 1.4 + Vector3.yAxis * 0.5).Unit
	claw.Tip.Position = over * cfg.Tip * size + Vector3.yAxis * tall
	claw.Tip.Axis = (Vector3.yAxis - over * 0.55).Unit
	local beam = claw.Beam
	beam.CurveSize0 = -tall * 0.45
	beam.CurveSize1 = -cfg.Bulge * size * rise
	beam.Width0 = cfg.Width * size
	beam.Width1 = cfg.Width * size
	beam.Transparency = NumberSequence.new(1 - alpha)
end

local function sequence(colors: { string }): ColorSequence
	local keys = {}
	for index, hex in colors do
		table.insert(keys, ColorSequenceKeypoint.new((index - 1) / (#colors - 1), Color3.fromHex(hex)))
	end
	return ColorSequence.new(keys)
end

local function newRise(name: string, texture: string, look: Config.Rise, parent: Part): ParticleEmitter
	local dust = Instance.new("ParticleEmitter")
	dust.Name = name
	dust.Texture = texture
	dust.Color = sequence(look.Colors)
	dust.LightInfluence = 0
	dust.LightEmission = look.Emission
	dust.Brightness = Config.Aura.Brightness
	dust.Shape = Enum.ParticleEmitterShape.Cylinder
	dust.ShapeStyle = if look.Inside
		then Enum.ParticleEmitterShapeStyle.Volume
		else Enum.ParticleEmitterShapeStyle.Surface
	dust.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	dust.EmissionDirection = Enum.NormalId.Top
	dust.Speed = NumberRange.new(0)
	dust.Acceleration = Vector3.yAxis * look.Rise
	dust.Lifetime = NumberRange.new(look.Seconds[1], look.Seconds[2])
	dust.Rate = look.Rate
	dust.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, look.Size * 0.5),
		NumberSequenceKeypoint.new(0.35, look.Size),
		NumberSequenceKeypoint.new(1, look.Size * 0.6),
	})
	dust.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, look.Clear),
		NumberSequenceKeypoint.new(0.6, look.Clear),
		NumberSequenceKeypoint.new(1, 1),
	})
	if look.Spin then
		dust.Rotation = NumberRange.new(0, 360)
		dust.RotSpeed = NumberRange.new(look.Spin * 0.6, look.Spin)
	else
		dust.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp
	end
	if look.Stretch then
		dust.Squash = NumberSequence.new(look.Stretch)
	end
	if look.Grid then
		dust.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
		dust.FlipbookMode = Enum.ParticleFlipbookMode.Random
		dust.FlipbookFramerate = NumberRange.new(look.Grid)
		dust.FlipbookStartRandom = true
	end
	dust.Parent = parent
	return dust
end

-- `count` : griffes ; `scale` : taille de l'œuf (1 : Config/BaseEgg.Look.Height)
function Aura.new(rest: CFrame, parent: Instance, count: number, scale: number): Aura
	local cfg = Config.Aura
	local holder = ghost("AuraClaws", Vector3.one, rest, parent)
	local claws: { Claw } = {}
	for index = 1, count do
		table.insert(claws, newClaw(index, holder))
	end
	local floors = {}
	for index, look in cfg.Floors do
		local part, label = newFloor(rest, look.Height, parent)
		floors[index] = { Part = part, Label = label, Look = look }
	end
	local rises = {}
	for name, look in cfg.Rises do
		local ring = ghost(
			"AuraRing",
			Vector3.new(look.Wide, look.Tall, look.Wide),
			rest * CFrame.new(0, look.Tall / 2, 0),
			parent
		)
		local texture = cfg.Images[look.Image] or BladeAuras.Textures[look.Image]
		table.insert(rises, { Dust = newRise(name, texture, look, ring), Look = look })
	end

	local beat, last = 0, nil :: number?
	local size, wasReady = 1, false
	local aura = {} :: Aura
	function aura:Draw(now: number, grow: number, ready: boolean)
		local step = math.min(now - (last or now), 0.1)
		last = now
		beat += step * (if ready then cfg.Ready.Speed else 1)
		size += ((if ready then cfg.Ready.Grow else 1) - size) * math.min(step * 5, 1)
		if ready ~= wasReady then
			wasReady = ready
			for _, rise in rises do
				rise.Dust.Rate = rise.Look.Rate * (if ready then cfg.Ready.Rate else 1)
			end
		end
		local full = math.max(size * grow * scale, THIN)
		for _, floor in floors do
			local look = floor.Look
			local wide = look.Size * full * (1 + look.Pulse * math.sin(beat * look.Beat))
			floor.Part.Size = Vector3.new(wide, THIN, wide)
			floor.Part.CFrame = rest * CFrame.new(0, look.Height, 0) * CFrame.Angles(0, beat * look.Spin, 0)
			floor.Label.ImageTransparency = look.Clear
		end
		for _, claw in claws do
			local life = beat / cfg.Claws.Seconds + claw.Phase
			if math.floor(life) ~= claw.Turn then -- elle ressort ailleurs, chacune dans son secteur
				claw.Turn = math.floor(life)
				claw.Angle = (claw.Slot + claw.Turn * GOLDEN % 1 * 0.8) / count * 2 * math.pi
			end
			local u = life % 1
			local rise = 1 - (1 - math.min(u / cfg.Claws.Up, 1)) ^ 3
			local fade = 1 - math.clamp((u - cfg.Claws.Hold) / (1 - cfg.Claws.Hold), 0, 1) ^ 1.5
			bend(claw, claw.Angle + u * cfg.Claws.Drift, math.max(rise, THIN), full, math.min(u * 8, 1) * fade)
		end
	end
	return aura
end

return Aura
