--!strict
-- Lumières du décollage Sniper, pour les grands paliers (Config/DashTiers) : éclats, lame qui s'illumine,
-- arcs d'énergie, lumière sur le perso, image noir et blanc, pilier, voile en vol. Tout est de la couleur
-- de la lame. Local, rangé par Destroy (le pilier et l'image noir et blanc se rangent tout seuls).

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Choreo = require(ReplicatedStorage.Config.Choreo)
local DashConfig = require(ReplicatedStorage.Config.DashConfig)
local DashTiers = require(ReplicatedStorage.Config.DashTiers)

local Duotone = require(script.Parent.Parent.Duotone)

-- Points d'où partent les arcs
local ARC_PARTS = { "LeftFoot", "RightFoot", "LeftLowerLeg", "RightLowerLeg", "LowerTorso", "RightHand" }
local BLADE_GLOW_WIDTH = 0.9 -- studs
-- Images gardées prêtes pendant l'élan (voir `warm`)
local WARM = { Ahead = 3, Size = 4, Transparency = 0.985 }

export type Lights = {
	Glint: (self: Lights, glint: DashTiers.Glint) -> (),
	Charge: (self: Lights, seconds: number) -> (), -- lumière et lame montent en autant
	Arcs: (self: Lights, count: number) -> (), -- nombre d'arcs autour de lui (0 : plus aucun)
	Launch: (self: Lights) -> (), -- il part : lumière et voile de vol
	Destroy: (self: Lights) -> (),
}

local DashLights = {}

local rng = Random.new()

local function ghost(name: string, at: Vector3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Vector3.one * 0.2
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.CFrame = CFrame.new(at)
	return part
end

local function tween(item: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(item, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
		:Play()
end

-- Roblox ne charge une image en pleine résolution que lorsqu'il la dessine en grand, et la montre en
-- rectangle blanc pendant ce temps (PreloadAsync n'y change rien). On les dessine donc devant la caméra,
-- presque invisibles, dès le début de l'élan. Retourne de quoi arrêter.
local function warm(): () -> ()
	local part = ghost("DashWarm", Vector3.zero)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position = Vector3.xAxis * -WARM.Size / 2
	b.Position = Vector3.xAxis * WARM.Size / 2
	a.Parent, b.Parent = part, part
	local images = { Choreo.FxTextures.DashGlow }
	for _, id in DashConfig.Textures do
		table.insert(images, id)
	end
	for _, id in images do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a, b
		beam.Segments = 1
		beam.FaceCamera = true
		beam.Width0, beam.Width1 = WARM.Size, WARM.Size
		beam.Texture = id
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureSpeed = 0
		beam.Transparency = NumberSequence.new(WARM.Transparency)
		beam.Parent = part
	end
	local function follow()
		local camera = Workspace.CurrentCamera
		if camera then
			part.CFrame = camera.CFrame * CFrame.new(0, 0, -WARM.Ahead)
		end
	end
	follow()
	part.Parent = Workspace
	local connection = RunService.RenderStepped:Connect(follow)
	return function()
		connection:Disconnect()
		part:Destroy()
	end
end

-- Image en deux tons (encre et couleur de la lame), une fraction de seconde, puis éblouissement qui retombe
function DashLights.impact(impact: { Seconds: number, Fade: number, Bloom: number }, tint: Color3)
	local cfg = DashConfig.Impact
	local duotone = Duotone.new("DashImpact")
	duotone:Show(tint:Lerp(Color3.new(1, 1, 1), cfg.Pale), cfg.Contrast, cfg.Brightness)
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "DashBloom"
	bloom.Intensity = 0
	bloom.Size = cfg.BloomSize
	bloom.Threshold = cfg.BloomThreshold
	bloom.Parent = Lighting
	task.delay(impact.Seconds, function()
		duotone:Destroy()
		local colors = Instance.new("ColorCorrectionEffect")
		colors.Name = "DashFlash"
		colors.Brightness = cfg.Flash
		colors.TintColor = tint:Lerp(Color3.new(1, 1, 1), 0.6)
		colors.Parent = Lighting
		Debris:AddItem(colors, impact.Fade + 0.1)
		bloom.Intensity = impact.Bloom
		tween(colors, impact.Fade, { Brightness = 0, TintColor = Color3.new(1, 1, 1) })
		tween(bloom, impact.Fade, { Intensity = 0 })
	end)
	Debris:AddItem(bloom, impact.Seconds + impact.Fade + 0.1)
end

-- Colonne de lumière qui monte du sol, s'ouvre d'un coup puis s'amincit
function DashLights.pillar(ground: Vector3, pillar: { Height: number, Width: number, Seconds: number }, tint: Color3)
	local part = ghost("DashPillar", ground)
	local low = Instance.new("Attachment")
	low.Axis = Vector3.yAxis
	low.Parent = part
	local high = Instance.new("Attachment")
	high.Axis = Vector3.yAxis
	high.Position = Vector3.yAxis * pillar.Height
	high.Parent = part
	local light = Instance.new("PointLight")
	light.Color = tint
	light.Range = 30
	light.Brightness = 3
	light.Parent = low
	local width = Instance.new("NumberValue")
	width.Value = 0.1
	width.Parent = part
	local beams: { { Beam: Beam, Width: number } } = {}
	for index, color in { tint, Color3.new(1, 1, 1) } do
		local beam = Instance.new("Beam")
		beam.Attachment0 = low
		beam.Attachment1 = high
		beam.Segments = 1
		beam.FaceCamera = true
		beam.Texture = DashConfig.Textures.Pillar
		beam.TextureMode = Enum.TextureMode.Wrap
		beam.TextureLength = 34
		beam.TextureSpeed = -3
		beam.Color = ColorSequence.new(color)
		beam.LightEmission = 0.9
		beam.LightInfluence = 0
		beam.Brightness = 1.6
		beam.ZOffset = index * 0.1
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.45, 0.1),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.Parent = part
		table.insert(beams, { Beam = beam, Width = if index == 1 then 1 else 0.45 })
	end
	width.Changed:Connect(function(value: number)
		for _, item in beams do
			item.Beam.Width0 = value * item.Width
			item.Beam.Width1 = value * item.Width * 0.7
		end
	end)
	part.Parent = Workspace
	local opens = pillar.Seconds * 0.12
	tween(width, opens, { Value = pillar.Width }, Enum.EasingStyle.Back)
	task.delay(opens, function()
		tween(width, pillar.Seconds - opens, { Value = 0 })
		tween(light, pillar.Seconds - opens, { Brightness = 0 })
	end)
	Debris:AddItem(part, pillar.Seconds + 0.1)
end

-- `blade` : la lame tenue (racine le long de +Y, pointe à `tip` studs) ; nil s'il n'en a pas
function DashLights.new(
	character: Model,
	root: BasePart,
	tier: DashTiers.Tier,
	tint: Color3,
	blade: BasePart?,
	tip: number
): Lights
	local made: { Instance } = {}
	local alive = true
	local hand = character:FindFirstChild("RightHand")
	local head = character:FindFirstChild("Head")
	local colors = ColorSequence.new(tint)
	local cool = warm()

	local center = Instance.new("Attachment")
	center.Name = "DashLight"
	center.Parent = root
	table.insert(made, center)
	local light = Instance.new("PointLight")
	light.Color = tint
	light.Brightness = 0
	light.Range = if tier.Light then tier.Light.Range else 10
	light.Shadows = false
	light.Parent = center

	-- Lame illuminée : un halo tendu de la garde à la pointe
	local glow: Beam? = nil
	if blade and tier.BladeGlow > 0 then
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position = Vector3.yAxis * 0.4
		b.Position = Vector3.yAxis * (tip + 0.3)
		a.Parent, b.Parent = blade, blade
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a, b
		beam.Segments = 1
		beam.FaceCamera = true
		beam.Width0 = 0
		beam.Width1 = 0
		beam.Texture = Choreo.FxTextures.DashGlow
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureSpeed = 0
		beam.Color = colors
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Transparency = NumberSequence.new(1 - tier.BladeGlow)
		beam.Parent = blade
		glow = beam
		for _, item in { a, b, beam } :: { Instance } do
			table.insert(made, item)
		end
	end

	-- Arcs : les bouts sautent d'un point à l'autre du corps et de la lame
	type Arc = { Beam: Beam, A: Attachment, B: Attachment }
	local arcs: { Arc } = {}
	local shown = 0
	local box = ghost("DashArcs", root.Position)
	box.Parent = Workspace
	table.insert(made, box)
	local points: { BasePart } = {}
	for _, name in ARC_PARTS do
		local part = character:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			table.insert(points, part)
		end
	end
	local function spot(): Vector3
		if blade and rng:NextNumber() < 0.3 then
			return blade.CFrame * Vector3.new(0, rng:NextNumber(0.3, tip), 0)
		end
		local part = points[rng:NextInteger(1, #points)]
		return part.Position + rng:NextUnitVector() * rng:NextNumber(0.2, DashConfig.Arcs.Reach)
	end
	local function strike()
		local cfg = DashConfig.Arcs
		for index, arc in arcs do
			arc.Beam.Enabled = index <= shown and rng:NextNumber() < cfg.Show
			if arc.Beam.Enabled then
				arc.A.WorldPosition = spot()
				arc.B.WorldPosition = spot()
				arc.Beam.Width0 = (tier.Arcs :: any).Width * rng:NextNumber(0.6, 1.3)
				arc.Beam.Width1 = arc.Beam.Width0
				arc.Beam.CurveSize0 = rng:NextNumber(-1, 1)
				arc.Beam.CurveSize1 = rng:NextNumber(-1, 1)
			end
		end
	end
	local since = 0
	local last = root.Position
	local connection = RunService.RenderStepped:Connect(function(dt: number)
		-- Les arcs suivent le corps entre deux sauts
		local position = root.Position
		box.CFrame += position - last
		last = position
		since += dt
		if since >= DashConfig.Arcs.EverySeconds and #points > 0 then
			since = 0
			strike()
		end
	end)

	local lights = {} :: Lights
	function lights:Glint(glint: DashTiers.Glint)
		local parent: Instance? = nil
		local at = Vector3.zero
		if glint.On == "Eyes" and head and head:IsA("BasePart") then
			parent, at = head, Vector3.new(head.Size.X * 0.17, head.Size.Y * 0.12, -head.Size.Z * 0.55)
		elseif blade then
			parent, at = blade, Vector3.yAxis * (if glint.On == "Tip" then tip else tip * 0.16)
		elseif hand then
			parent = hand
		end
		if not parent then
			return
		end
		local point = Instance.new("Attachment")
		point.Position = at
		point.Parent = parent
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = DashConfig.Textures.Flare
		emitter.Rate = 0
		emitter.Speed = NumberRange.new(0)
		emitter.Lifetime = NumberRange.new(glint.Seconds)
		emitter.LockedToPart = true
		emitter.Rotation = NumberRange.new(-12)
		emitter.RotSpeed = NumberRange.new(70)
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.35, glint.Size),
			NumberSequenceKeypoint.new(1, 0),
		})
		emitter.LightEmission = 1
		emitter.LightInfluence = 0
		emitter.Brightness = 2
		emitter.ZOffset = 0.6
		for index, color in { tint, Color3.new(1, 1, 1) } do
			local copy = emitter:Clone()
			copy.Color = ColorSequence.new(color)
			if index == 2 then
				copy.Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.35, glint.Size * 0.6),
					NumberSequenceKeypoint.new(1, 0),
				})
				copy.ZOffset = 0.65
			end
			copy.Parent = point
			copy:Emit(1)
		end
		emitter:Destroy()
		Debris:AddItem(point, glint.Seconds + 0.1)
	end
	function lights:Charge(seconds: number)
		if tier.Light then
			tween(light, seconds, { Brightness = tier.Light.Brightness }, Enum.EasingStyle.Linear)
		end
		if glow then
			tween(glow, seconds, { Width0 = BLADE_GLOW_WIDTH, Width1 = BLADE_GLOW_WIDTH * 0.6 })
		end
	end
	function lights:Arcs(count: number)
		if not tier.Arcs then
			return
		end
		shown = count
		while #arcs < count do
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Parent, b.Parent = box, box
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = a, b
			beam.Segments = 8
			beam.FaceCamera = true
			beam.Texture = DashConfig.Textures.Arc
			beam.TextureMode = Enum.TextureMode.Stretch
			beam.TextureSpeed = 0
			beam.Color = if #arcs % 3 == 0 then ColorSequence.new(tint:Lerp(Color3.new(1, 1, 1), 0.7)) else colors
			beam.LightEmission = 0.8
			beam.LightInfluence = 0
			beam.Brightness = 2
			beam.Transparency = NumberSequence.new(DashConfig.Arcs.Transparency)
			beam.Enabled = false
			beam.Parent = box
			table.insert(arcs, { Beam = beam, A = a, B = b })
		end
	end
	function lights:Launch()
		cool()
		if tier.Light then
			tween(light, 0.4, { Brightness = tier.Light.Flight })
		end
		lights:Arcs(if tier.Arcs then tier.Arcs.Flight else 0)
		if tier.Aura then
			local veil = Instance.new("Highlight")
			veil.Name = "DashAura"
			veil.DepthMode = Enum.HighlightDepthMode.Occluded
			veil.FillColor = tint
			veil.OutlineColor = tint:Lerp(Color3.new(1, 1, 1), 0.5)
			veil.FillTransparency = 0
			veil.OutlineTransparency = tier.Aura.Outline
			veil.Adornee = character
			veil.Parent = character
			tween(veil, 0.5, { FillTransparency = tier.Aura.Fill })
			table.insert(made, veil)
		end
	end
	function lights:Destroy()
		if not alive then
			return
		end
		alive = false
		connection:Disconnect()
		cool()
		for _, item in made do
			item:Destroy()
		end
	end
	return lights
end

return DashLights
