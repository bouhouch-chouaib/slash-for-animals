--!strict
-- Œuf de l'espèce (doc 07 §C2) : son modèle fini, rangé dans la place sous
-- ReplicatedStorage/Assets/Eggs/<Id> (fabriqué par tools/stud) ; sinon un œuf PROVISOIRE en blocs
-- (Config/Provisional.Egg), à la couleur de la rareté. Il se pose en tournant sur lui-même, gonfle avant
-- chaque cran (Tense), saute à sa nouvelle taille (Grow) ou retombe pour rien (Relax), tremble et se balance
-- (il bascule autour de sa base), puis éclate (Stage.shatter).
-- Les œufs en briques (tools/stud/egg_kit.py) ont une coquille en vrais morceaux, « Shard1 », « Shard2 »… : à
-- chaque craquement il en tombe, et la lumière sort par le trou. Les autres montrent des fissures dessinées.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local Provisional = require(ReplicatedStorage.Config.Provisional)
local Theme = require(ReplicatedStorage.Config.Theme)
local Blocks = require(ReplicatedStorage.Shared.Blocks)

export type Egg = {
	Model: Model,
	Root: BasePart,
	Height: number,
	Color: Color3, -- couleur principale de la coquille (éclats)
	Place: (self: Egg, feet: Vector3, turn: number?) -> (), -- turn : tour sur lui-même (radians)
	Tilt: (self: Egg, radians: number) -> (), -- bascule de côté, autour de la base
	Tense: (self: Egg) -> (), -- gonfle avant un cran
	Grow: (self: Egg, factor: number) -> (), -- sa taille × `factor` : gonfle au-delà, puis s'y pose
	Relax: (self: Egg) -> (), -- se dégonfle pour rien, puis reprend sa taille
	Hold: (self: Egg) -> (), -- se ramasse et ne bouge plus (silence avant l'explosion)
	Crack: (self: Egg, level: number, first: number, last: number) -> (), -- fissure dessinée, ou éclats à faire tomber
	Glow: (self: Egg, color: Color3) -> (), -- la lumière change de couleur
	GoldBand: (self: Egg) -> (),
	HatchCrack: (self: Egg) -> (),
	Destroy: (self: Egg) -> (),
}

type CrackSpec = { Size: { number }, Offset: { number }, Angle: number }

local BAND_SECONDS = 0.3

local Egg = {}

-- Œuf fini : une pièce « Shell » (pivot dessous), dont l'attribut `ShellHeight` donne la hauteur sans les
-- accessoires. Même montage que les blocs : racine ancrée, articulation « Bend » à la base.
local function finished(id: string, height: number, pivot: CFrame): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local eggs = assets and assets:FindFirstChild("Eggs")
	local asset = eggs and eggs:FindFirstChild(id)
	if not asset or not asset:IsA("Model") then
		return nil
	end
	local copy = asset:Clone()
	copy:ScaleTo(height / (tonumber(asset:GetAttribute("ShellHeight")) or height))
	copy:PivotTo(pivot)
	local shell = copy:FindFirstChild("Shell")
	if not shell or not shell:IsA("BasePart") then
		copy:Destroy()
		return nil
	end

	local model = Instance.new("Model")
	model.Name = "CaughtEgg"
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.one * 0.2
	root.CFrame = pivot
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CastShadow = false
	root.Parent = model
	model.PrimaryPart = root
	for _, part in copy:GetChildren() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.Parent = model
			if part ~= shell then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = shell
				weld.Part1 = part
				weld.Parent = part
			end
		end
	end
	local bend = Instance.new("Motor6D")
	bend.Name = "Bend"
	bend.Part0 = root
	bend.Part1 = shell
	bend.C1 = shell.CFrame:ToObjectSpace(pivot)
	bend.Parent = root
	copy:Destroy()
	return model
end

-- `eggId` : l'espèce, ou l'œuf qu'elle partage (Config/Animals, `Egg`) ; `pivot` : sous l'œuf, la face avant (-Z) vers la caméra
function Egg.new(eggId: string, rarity: string, height: number, pivot: CFrame): Egg
	local look = Provisional.Egg
	local cfg = Cinematic.Egg
	local main = Color3.fromHex(Theme.Rarity[rarity] or Theme.Rarity.Common)
	local dark = main:Lerp(Color3.new(0, 0, 0), look.Darken)
	local own = finished(eggId, height, pivot)
	local model = own
		or Blocks.build("CaughtEgg", look.Blocks :: any, pivot, {
			Scale = height,
			Colors = { Main = main, Light = main:Lerp(Color3.new(1, 1, 1), look.Lighten), Dark = dark, Band = dark },
			CanCollide = false,
		})
	local root = model.PrimaryPart :: BasePart
	local body = model:FindFirstChild(if own then "Shell" else "Body") :: BasePart
	local band = model:FindFirstChild("Band")
	local bend = root:FindFirstChild("Bend")
	local rotation = pivot.Rotation

	-- Fissures : cachées, soudées au corps, allumées une à une
	local function line(size: Vector3, at: CFrame): Part
		local part = Instance.new("Part")
		part.Name = "Crack"
		part.Size = size * height
		part.CFrame = pivot * (at.Rotation + at.Position * height)
		part.Material = Enum.Material.Neon
		part.Color = Color3.fromHex(look.CrackColor)
		part.Transparency = 1
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = body
		weld.Part1 = part
		weld.Parent = part
		part.Parent = model
		return part
	end
	local function block(spec: CrackSpec): { Part }
		local at = CFrame.new(spec.Offset[1], spec.Offset[2], spec.Offset[3])
		return {
			line(Vector3.new(spec.Size[1], spec.Size[2], spec.Size[3]), at * CFrame.Angles(0, 0, math.rad(spec.Angle))),
		}
	end
	-- Œuf fini : ligne brisée posée sur la coquille
	local function onShell(point: { number }): Vector3
		local shape = look.Finished
		local profile = shape.Profile
		local depth = profile[#profile][2]
		for index = 1, #profile - 1 do
			local a, b = profile[index], profile[index + 1]
			if point[2] <= b[1] then
				depth = a[2] + (b[2] - a[2]) * (point[2] - a[1]) / (b[1] - a[1])
				break
			end
		end
		return Vector3.new(point[1], point[2], -depth - shape.Out)
	end
	local function broken(points: { { number } }): { Part }
		local width = look.Finished.Width
		local parts = {}
		for index = 1, #points - 1 do
			local a, b = onShell(points[index]), onShell(points[index + 1])
			local span = (b - a).Magnitude
			parts[index] = line(Vector3.new(width, width, span + width / 2), CFrame.lookAt((a + b) / 2, b))
		end
		return parts
	end
	local cracks: { { Part } } = {}
	local hatch: { Part } = {}
	if own and model:FindFirstChild("Shard1") then
		hatch = {} -- la coquille a de vrais morceaux
	elseif own then
		for index, points in look.Finished.Cracks do
			cracks[index] = broken(points)
		end
		hatch = broken(look.Finished.HatchCrack)
	else
		for index, spec in look.Cracks :: { CrackSpec } do
			cracks[index] = block(spec)
		end
		hatch = block(look.HatchCrack :: CrackSpec)
	end

	-- Éclats et lumière : une boule lumineuse dans la coquille, et un faisceau par trou
	local shards: { BasePart } = {}
	while own do
		local shard = model:FindFirstChild(`Shard{#shards + 1}`)
		if not shard or not shard:IsA("BasePart") then
			break
		end
		table.insert(shards, shard)
	end
	local lightCfg = cfg.Light
	local lightColor = Color3.fromHex(lightCfg.Color)
	local core: Part? = nil
	local lamp: PointLight? = nil
	local beams: { Beam } = {}
	if #shards > 0 then
		local ball = Instance.new("Part")
		ball.Name = "Core"
		ball.Shape = Enum.PartType.Ball
		ball.Size = Vector3.one * height * lightCfg.CoreSize
		ball.CFrame = pivot * CFrame.new(0, height * 0.47, 0)
		ball.Material = Enum.Material.Neon
		ball.Color = lightColor
		ball.CanCollide = false
		ball.CanQuery = false
		ball.CanTouch = false
		ball.CastShadow = false
		ball.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = body
		weld.Part1 = ball
		weld.Parent = ball
		local shine = Instance.new("PointLight")
		shine.Color = lightColor
		shine.Brightness = 0
		shine.Range = height * lightCfg.Range
		shine.Parent = ball
		ball.Parent = model
		core, lamp = ball, shine
	end

	-- Un morceau de coquille se détache, file vers l'extérieur, tombe et rapetisse ; la lumière sort par le trou
	local function drop(shard: BasePart)
		local ball = core
		if not ball then
			return
		end
		local away = shard.Position - ball.Position
		away = if away.Magnitude > 0.01 then away.Unit else Vector3.yAxis
		local inside = ball.CFrame:VectorToObjectSpace(away)
		local grown = model:GetScale()
		local base = Instance.new("Attachment")
		base.Position = inside * height * grown * 0.3
		base.Parent = ball
		local tip = Instance.new("Attachment")
		tip.Position = inside * height * grown * lightCfg.Beam.Length
		tip.Parent = ball
		local beam = Instance.new("Beam")
		beam.Attachment0 = base
		beam.Attachment1 = tip
		beam.Width0 = height * grown * lightCfg.Beam.Width[1]
		beam.Width1 = height * grown * lightCfg.Beam.Width[2]
		beam.FaceCamera = true
		beam.Segments = 1
		beam.LightInfluence = 0
		beam.LightEmission = 0.5
		beam.Color = ColorSequence.new(lightColor)
		beam.Transparency = NumberSequence.new(lightCfg.Beam.Transparency, 1)
		beam.Parent = ball
		table.insert(beams, beam)
		if lamp then
			lamp.Brightness = lightCfg.Brightness * #beams / #shards
		end

		for _, joint in shard:GetChildren() do
			if joint:IsA("WeldConstraint") then
				joint:Destroy()
			end
		end
		shard.Parent = Workspace
		shard.CanCollide = false
		local speed = cfg.Shards.Speed * math.sqrt(height * grown / cfg.Height)
		shard.AssemblyLinearVelocity = (away + Vector3.new(0, 0.9, 0)).Unit * speed
		shard.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 22
		TweenService:Create(
			shard,
			TweenInfo.new(cfg.Shards.Seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Size = shard.Size * 0.05 }
		):Play()
		Debris:AddItem(shard, cfg.Shards.Seconds)
	end

	local scale = Instance.new("NumberValue")
	scale.Name = "Scale"
	scale.Value = 1
	scale.Changed:Connect(function(value: number)
		if model.Parent then
			model:ScaleTo(value)
		end
	end)
	scale.Parent = model

	-- Contour noir, comme celui du perso ; éteint pendant l'image d'impact (Impact), retiré à l'explosion (Stage)
	local outline = Instance.new("Highlight")
	outline.Name = "Outline"
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.FillTransparency = 1
	outline.OutlineColor = Color3.fromHex(cfg.Outline)
	outline.OutlineTransparency = 0
	outline.Parent = model

	local egg = { Model = model, Root = root, Height = height, Color = body.Color } :: Egg

	function egg:Place(feet: Vector3, turn: number?)
		root.CFrame = CFrame.new(feet) * CFrame.Angles(0, turn or 0, 0) * rotation
	end

	function egg:Tilt(radians: number)
		if bend and bend:IsA("Motor6D") then
			bend.C0 = CFrame.Angles(0, 0, radians)
		end
	end

	local growing: Tween? = nil
	local function tweenScale(value: number, seconds: number, style: Enum.EasingStyle): Tween
		if growing then
			growing:Cancel()
		end
		local tween =
			TweenService:Create(scale, TweenInfo.new(seconds, style, Enum.EasingDirection.Out), { Value = value })
		growing = tween
		tween:Play()
		return tween
	end

	local size = 1
	-- D'abord `over`, puis la taille posée
	local function bounce(over: number, seconds: number, back: number, style: Enum.EasingStyle)
		tweenScale(size * over, seconds, Enum.EasingStyle.Quad).Completed:Once(function(state: Enum.PlaybackState)
			if state == Enum.PlaybackState.Completed then
				tweenScale(size, back, style)
			end
		end)
	end

	function egg:Tense()
		tweenScale(size * cfg.Tense.Scale, cfg.Tense.Seconds, Enum.EasingStyle.Sine)
	end

	function egg:Grow(factor: number)
		size = factor
		bounce(cfg.Punch.Scale, cfg.Punch.InSeconds, cfg.Punch.OutSeconds, Enum.EasingStyle.Back)
	end

	function egg:Relax()
		bounce(cfg.Relax.Scale, cfg.Relax.Seconds, cfg.Relax.BackSeconds, Enum.EasingStyle.Back)
	end

	function egg:Hold()
		tweenScale(size * cfg.Relax.Scale, cfg.HushSeconds / 2, Enum.EasingStyle.Quad)
	end

	function egg:Crack(level: number, first: number, last: number)
		if #shards == 0 then
			for _, part in cracks[level] or {} do
				part.Transparency = 0
			end
			return
		end
		for index = first, math.min(last, #shards) do
			drop(shards[index])
		end
	end

	function egg:Glow(color: Color3)
		lightColor = color
		if core then
			core.Color = color
		end
		if lamp then
			lamp.Color = color
		end
		for _, beam in beams do
			beam.Color = ColorSequence.new(color)
		end
	end

	function egg:GoldBand()
		if band and band:IsA("BasePart") then
			TweenService:Create(
				band,
				TweenInfo.new(BAND_SECONDS, Enum.EasingStyle.Quad),
				{ Color = Color3.fromHex(look.BandColor) }
			):Play()
		end
	end

	function egg:HatchCrack()
		for _, part in hatch do
			part.Transparency = 0
		end
	end

	function egg:Destroy()
		model:Destroy()
	end

	return egg
end

return Egg
