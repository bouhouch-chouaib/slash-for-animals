--!strict
-- Accessoires de la fin du boss (doc 14 §5), chez ce joueur seulement : l'Œuf 2027 et son aura, les rayons du ciel, les
-- nuages, les étoiles du joueur sonné, la terre soulevée. Réglages : Config/BossFinale. Rien ici ne tient l'heure : Finale
-- les place à chaque image.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Boss = require(ReplicatedStorage.Config.Boss)
local Config = require(ReplicatedStorage.Config.BossFinale)
local FxConfig = require(ReplicatedStorage.Config.BossFx)
local BossFx = require(ReplicatedStorage.Shared.BossFx)

export type Aura = { Set: (self: Aura, egg: CFrame, scale: number, time: number) -> () }
export type Egg = { Set: (self: Egg, at: CFrame, scale: number, time: number) -> (), Hide: (self: Egg) -> () }
export type Ray = { Set: (self: Ray, foot: Vector3, top: Vector3, power: number) -> () }
export type Burst = { At: Attachment, Emitters: { [string]: ParticleEmitter } }

local Props = {}

local AWAY = CFrame.new(0, 6000, 0)
local HEART = Vector3.new(0, 4.4, 2.4) -- milieu de la rosace, dans le repère de l'œuf

local function quiet(part: BasePart)
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
end

local function asset(name: string): BasePart?
	local folder = ReplicatedStorage.Assets:FindFirstChild("NewYear")
	local found = folder and folder:FindFirstChild(name)
	return if found and found:IsA("BasePart") then found else nil
end

-- Une pièce de l'aura, seule (roue, médaillon, étoile)
function Props.piece(name: string, parent: Instance): BasePart?
	local source = asset(name)
	if not source then
		return nil
	end
	local made = source:Clone()
	quiet(made)
	made.CFrame = AWAY
	made.Parent = parent
	return made
end

-- Un point invisible où accrocher lumières et particules
function Props.point(parent: Instance): BasePart
	local part = Instance.new("Part")
	part.Name = "Point"
	quiet(part)
	part.Transparency, part.Size = 1, Vector3.one * 0.2
	part.CFrame = AWAY
	part.Parent = parent
	return part
end

function Props.lamp(parent: Instance, range: number, color: Color3): PointLight
	local light = Instance.new("PointLight")
	light.Range, light.Color, light.Brightness, light.Shadows = range, color, 0, false
	light.Parent = parent
	return light
end

-- Des particules de Config/BossFinale.Emitters, éteintes
function Props.emitter(name: string, parent: Instance, scale: number?): ParticleEmitter
	local recipe = Config.Emitters[name] or FxConfig.Emitters[name]
	local made = BossFx.emitter(recipe, parent, scale)
	made.Name = name
	return made
end

-- La rosace et l'auréole. `nimbus`, `halo` : tailles, 0 pour rien
function Props.aura(parent: Instance, nimbus: number, halo: number): Aura
	local wheel = if nimbus > 0 then Props.piece("Nimbus", parent) else nil
	local ring = if halo > 0 then Props.piece("Halo", parent) else nil
	local wheelRest = if wheel then wheel:GetPivot():ToObjectSpace(wheel.CFrame) else CFrame.identity
	local ringRest = if ring then ring:GetPivot():ToObjectSpace(ring.CFrame) else CFrame.identity
	local wheelSize = if wheel then wheel.Size else Vector3.one
	local ringSize = if ring then ring.Size else Vector3.one
	local shown = 0

	local aura = {} :: Aura
	function aura:Set(egg: CFrame, scale: number, time: number)
		local cfg = Config.Egg
		if scale ~= shown then
			shown = scale
			if wheel then
				wheel.Size = wheelSize * math.max(scale * nimbus, 0.001)
			end
			if ring then
				ring.Size = ringSize * math.max(scale * halo, 0.001)
			end
		end
		if wheel then
			local off = CFrame.new((wheelRest.Position - HEART) * scale * nimbus) * wheelRest.Rotation
			wheel.CFrame = egg * CFrame.new(HEART * scale) * CFrame.Angles(0, 0, math.rad(cfg.NimbusSpin * time)) * off
		end
		if ring then
			local bob = Vector3.new(0, cfg.HaloBob * math.sin(time * 2.2), 0)
			ring.CFrame = egg * CFrame.new((ringRest.Position + bob) * scale) * ringRest.Rotation
		end
	end
	return aura
end

-- L'Œuf 2027. `at` : son pied, face avant vers -Z ; `scale` : 1 pour un œuf de dix studs
function Props.egg(parent: Instance, nimbus: number, halo: number): Egg
	local eggs = ReplicatedStorage.Assets:FindFirstChild("Eggs")
	local source = eggs and eggs:FindFirstChild(Boss.EggLook)
	local parts: { BasePart } = {}
	local rests: { CFrame } = {}
	local sizes: { Vector3 } = {}
	if source and source:IsA("Model") then
		local pivot = source:GetPivot()
		for _, item in source:GetChildren() do
			if item:IsA("BasePart") then
				local copy = item:Clone()
				quiet(copy)
				copy.CFrame = AWAY
				copy.Parent = parent
				table.insert(parts, copy)
				table.insert(rests, pivot:ToObjectSpace(item.CFrame))
				table.insert(sizes, item.Size)
			end
		end
	end
	local aura = Props.aura(parent, nimbus, halo)
	local glow = if parts[1] then Props.lamp(parts[1], 1, Config.Egg.Glow.Color) else nil
	local places = table.create(#parts)
	local shown = 0

	local egg = {} :: Egg
	function egg:Set(at: CFrame, scale: number, time: number)
		local unit = scale * Config.Egg.Unit
		if unit ~= shown then
			shown = unit
			for index, part in parts do
				part.Size = sizes[index] * unit
			end
			if glow then
				glow.Range = math.min(Config.Egg.Glow.Range * unit * 8, 60)
				glow.Brightness = Config.Egg.Glow.Bright
			end
		end
		for index, rest in rests do
			places[index] = at * CFrame.new(rest.Position * unit) * rest.Rotation
		end
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		aura:Set(at, unit, time)
	end
	function egg:Hide()
		egg:Set(AWAY, 0.01, 0)
	end
	return egg
end

-- Un rayon de lumière, de `foot` à `top`. `rising` : il monte d'en bas, et s'efface aussi à sa base
function Props.ray(parent: Instance, wide: number?, rising: boolean?): Ray
	local cfg = Config.Ray
	local size = wide or cfg.Wide
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = parent, parent
	local beams = {}
	for index, look in
		{
			{ Wide = size, Fade = cfg.Fade, Color = cfg.Color },
			{ Wide = size * cfg.Thin / cfg.Wide, Fade = cfg.CoreFade, Color = cfg.Core },
		}
	do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a, b
		beam.FaceCamera = true
		beam.Texture = FxConfig.Textures.Column
		beam.TextureMode, beam.TextureSpeed = Enum.TextureMode.Stretch, 0
		beam.Color = ColorSequence.new(look.Color)
		beam.LightEmission, beam.LightInfluence = if rising then 1 else cfg.Shine, 0
		beam.Segments = 1
		beam.ZOffset = index * 0.1
		beam.Enabled = false
		beam.Parent = parent
		table.insert(beams, { Beam = beam, Wide = look.Wide, Fade = look.Fade })
	end
	local foot = Instance.new("Attachment")
	foot.Parent = parent
	local light = Props.lamp(foot, cfg.Light.Range, cfg.Color)

	local ray = {} :: Ray
	function ray:Set(from: Vector3, to: Vector3, power: number)
		a.WorldPosition, b.WorldPosition = from, to
		foot.WorldPosition = from:Lerp(to, math.min(7 / math.max((to - from).Magnitude, 1), 1))
		light.Brightness = cfg.Light.Bright * power
		for _, item in beams do
			item.Beam.Enabled = power > 0.01
			item.Beam.Width0 = item.Wide * (0.4 + 0.6 * power)
			item.Beam.Width1 = item.Beam.Width0 * cfg.Top
			local faded = 1 - item.Fade * power
			item.Beam.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, if rising then 1 else faded),
				NumberSequenceKeypoint.new(0.25, faded),
				NumberSequenceKeypoint.new(0.75, faded),
				NumberSequenceKeypoint.new(1, 1),
			})
		end
	end
	return ray
end

-- Un nuage du décor de l'arène, mis à `size`
function Props.cloud(source: MeshPart, parent: Instance, size: number, color: Color3): MeshPart
	local cloud = source:Clone()
	quiet(cloud)
	cloud.TextureID = ""
	cloud.Material = Enum.Material.SmoothPlastic
	cloud.Color = color
	cloud.Size = source.Size * Vector3.new(size, size * 1.7, size)
	cloud.CFrame = AWAY
	cloud.Parent = parent
	return cloud
end

-- L'Œuf 2027 vole en briques autour de `middle`. Rend une fonction : secondes depuis l'éclat
function Props.burst(parent: Instance, middle: Vector3, unit: number, rng: Random): (number) -> ()
	local cfg = Config.Shell
	local parts: { BasePart } = {}
	local eggs = ReplicatedStorage.Assets:FindFirstChild("Eggs")
	local source = eggs and eggs:FindFirstChild(Boss.EggLook)
	for _, item in if source then source:GetChildren() else {} do
		if item:IsA("BasePart") and string.sub(item.Name, 1, 5) == "Shard" then
			for _ = 1, cfg.Shards do
				local shard = item:Clone()
				shard.Size *= unit * rng:NextNumber(0.35, 0.9)
				table.insert(parts, shard)
			end
		end
	end
	for index = 1, cfg.Count do
		local brick = Instance.new("Part")
		brick.Material = Enum.Material.SmoothPlastic
		brick.Color = Color3.fromHex(cfg.Colors[index % #cfg.Colors + 1])
		brick.Size = Vector3.one * rng:NextNumber(cfg.Size[1], cfg.Size[2])
		table.insert(parts, brick)
	end
	local moves, sizes = {}, {}
	for index, part in parts do
		quiet(part)
		part.CFrame = AWAY
		part.Parent = parent
		sizes[index] = part.Size
		local way = rng:NextUnitVector()
		moves[index] = {
			From = way * unit * rng:NextNumber(1.5, 3.4),
			Speed = way * rng:NextNumber(cfg.Speed[1], cfg.Speed[2]) + Vector3.yAxis * cfg.Up * rng:NextNumber(0.3, 1),
			Axis = rng:NextUnitVector(),
			Spin = rng:NextNumber(2, 9),
		}
	end
	local places = table.create(#parts)
	local over = false
	return function(time: number)
		if over then
			return
		end
		over = time > cfg.Seconds
		local left = math.clamp((cfg.Seconds - time) / (cfg.Seconds * 0.4), 0.001, 1)
		for index, move in moves do
			local at = middle + move.From + move.Speed * time - Vector3.yAxis * cfg.Fall * time * time / 2
			places[index] = if over
				then AWAY
				else CFrame.new(at) * CFrame.fromAxisAngle(move.Axis, move.Spin * (time + index))
			if left < 1 then
				parts[index].Size = sizes[index] * left
			end
		end
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- La terre ouverte par une chute : un fond, et des mottes soulevées tout autour. `at` : au sol
function Props.crater(parent: Instance, at: CFrame, radius: number, clods: number, ground: Color3, rng: Random)
	local cfg = Config.Crater
	local pit = Instance.new("Part")
	pit.Name = "Pit"
	quiet(pit)
	pit.Shape = Enum.PartType.Cylinder
	pit.Size = Vector3.new(0.5, radius * 2, radius * 2)
	pit.CFrame = at * CFrame.new(0, -0.05, 0) * CFrame.Angles(0, 0, math.pi / 2)
	pit.Color, pit.Material = Color3.fromHex(cfg.Earth[2]), Enum.Material.SmoothPlastic
	pit.Parent = parent
	for index = 1, clods do
		local turn = (index + rng:NextNumber(-0.2, 0.2)) / clods * 2 * math.pi
		local away = radius * rng:NextNumber(0.9, 1.08)
		local size = radius * rng:NextNumber(0.2, 0.36)
		local clod = Instance.new("Part")
		clod.Name = "Clod"
		quiet(clod)
		clod.CastShadow = true
		clod.Material = Enum.Material.SmoothPlastic
		clod.Color = if index % 3 == 0
			then Color3.fromHex(cfg.Earth[index % 2 + 1])
			else ground:Lerp(Color3.new(), index % 2 * 0.1)
		clod.Size = Vector3.new(size * 1.1, size * rng:NextNumber(0.4, 0.6), size)
		clod.CFrame = at
			* CFrame.Angles(0, turn, 0)
			* CFrame.new(0, size * 0.16, -away)
			* CFrame.Angles(math.rad(rng:NextNumber(18, 48)), rng:NextNumber(-0.3, 0.3), rng:NextNumber(-0.2, 0.2))
		clod.Parent = parent
	end
end

return Props
