--!strict
-- Traînée du corps pendant la chorégraphie d'entraînement (Config/Choreo.DashTrail) : quand il se
-- déplace vite, des filaments de lumière partent du torse, des mains et des pieds, sur un halo, avec
-- des étincelles semées derrière lui. Blanche en normal, bleue pendant le x2. Locale au joueur.
-- Pendant le x2 (ou le x3), le personnage est aussi recouvert de violet (ou d'orange) :
-- Config/Choreo.BoostAura et BoostLooks.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Choreo = require(ReplicatedStorage.Config.Choreo)

-- Traînée d'un personnage : suit la vitesse mesurée de son bassin
type Strand = { Strands: Trail, Glow: Trail, Attachments: { Attachment } }
type TrailState = {
	Lower: BasePart,
	Strands: { Strand },
	SparklePart: Part,
	Sparkles: ParticleEmitter,
	Boost: () -> number, -- multiplicateur en cours (1 : pas de bonus)
	MaxStep: number, -- déplacement en une image au-delà duquel c'est une téléportation (studs)
	Last: Vector3,
	Velocity: Vector3,
	On: boolean,
	SlowSince: number?,
	LastBoost: number?,
	Color: Color3?, -- teinte imposée, à la place de celle du bonus
	MinSpeed: number, -- vitesse à partir de laquelle elle s'allume (studs/s)
}

-- MaxStep : voir TrailState ; Lifetime : durée de vie des filaments ; Color : teinte du halo et des
-- étincelles (Config/Choreo.DashTrail par défaut)
export type TrailOptions = { MaxStep: number?, Lifetime: number?, Color: Color3?, MinSpeed: number? }

local DEFAULT_MAX_STEP = 20

local BodyFx = {}

local connection: RBXScriptConnection? = nil
local trailsOf: { [Model]: TrailState } = {}

-- Voile violet du x2 : surbrillance du personnage et étincelles qui montent du torse
type Aura = { Highlight: Highlight, Sparkles: ParticleEmitter, Serial: number }
local aurasOf: { [Model]: Aura } = {}
local auraSerial = 0

local function range(pair: { number }): NumberRange
	return NumberRange.new(pair[1], pair[2])
end

-- Ruban qui s'efface et s'amincit vers la queue, entre deux attachements
local function ribbon(name: string, a0: Attachment, a1: Attachment, texture: string, transparency: number): Trail
	local cfg = Choreo.DashTrail
	local trail = Instance.new("Trail")
	trail.Name = name
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Texture = texture
	trail.TextureMode = Enum.TextureMode.Stretch
	trail.FaceCamera = true
	trail.Lifetime = cfg.Lifetime
	trail.MinLength = 0.05
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, transparency),
		NumberSequenceKeypoint.new(0.6, transparency + (1 - transparency) * 0.4),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.WidthScale = NumberSequence.new(1, cfg.TailWidth)
	trail.LightInfluence = 0
	trail.Enabled = false
	trail.Parent = a0.Parent
	return trail
end

-- Un filament (et son halo, plus large) sur une partie du corps
local function strand(part: BasePart, width: number): Strand
	local cfg = Choreo.DashTrail
	local function attach(name: string, y: number): Attachment
		local attachment = Instance.new("Attachment")
		attachment.Name = name
		attachment.Position = Vector3.new(0, y, 0)
		attachment.Parent = part
		return attachment
	end
	local top = attach("DashStrandTop", width / 2)
	local bottom = attach("DashStrandBottom", -width / 2)
	local glowWidth = width * cfg.Glow.Scale
	local glowTop = attach("DashGlowTop", glowWidth / 2)
	local glowBottom = attach("DashGlowBottom", -glowWidth / 2)
	local glow = ribbon("DashGlow", glowTop, glowBottom, Choreo.FxTextures.DashGlow, cfg.Glow.Transparency)
	glow.LightEmission = cfg.Glow.LightEmission
	local strands = ribbon("DashStrands", top, bottom, Choreo.FxTextures.DashStrands, cfg.Strands.Transparency)
	strands.LightEmission = cfg.Strands.LightEmission
	return { Strands = strands, Glow = glow, Attachments = { top, bottom, glowTop, glowBottom } }
end

-- Traînée : filaments sur le torse, les mains et les pieds, et étincelles
local function makeTrail(character: Model, boost: () -> number, options: TrailOptions): TrailState?
	local lower = character:FindFirstChild("LowerTorso")
	if not lower or not lower:IsA("BasePart") then
		return nil
	end
	local cfg = Choreo.DashTrail
	local strands: { Strand } = {}
	for _, point in cfg.Points do
		local part = character:FindFirstChild(point.Part)
		if part and part:IsA("BasePart") then
			local made = strand(part, point.Width)
			made.Strands.Lifetime = options.Lifetime or cfg.Lifetime
			made.Glow.Lifetime = options.Lifetime or cfg.Lifetime
			table.insert(strands, made)
		end
	end

	-- Pièce invisible autour du corps, tournée vers l'arrière de la course : les étincelles y naissent
	local sparkCfg = cfg.Sparkles
	local box = sparkCfg.Box
	local sparklePart = Instance.new("Part")
	sparklePart.Name = "DashSparkles"
	sparklePart.Size = Vector3.new(box[1], box[2], box[3])
	sparklePart.Transparency = 1
	sparklePart.Anchored = true
	sparklePart.CanCollide = false
	sparklePart.CanQuery = false
	sparklePart.CanTouch = false
	sparklePart.CastShadow = false
	sparklePart.Parent = workspace

	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Name = "Sparkles"
	sparkles.Texture = Choreo.FxTextures.Sparkle
	sparkles.Shape = Enum.ParticleEmitterShape.Box
	sparkles.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	sparkles.EmissionDirection = Enum.NormalId.Front
	sparkles.Rate = sparkCfg.Rate
	sparkles.Lifetime = range(sparkCfg.Lifetime)
	sparkles.Speed = range(sparkCfg.Speed)
	sparkles.SpreadAngle = Vector2.new(50, 50)
	sparkles.Drag = 3
	sparkles.Size = NumberSequence.new(sparkCfg.Size[1], sparkCfg.Size[2])
	sparkles.Rotation = NumberRange.new(0, 90)
	sparkles.LightEmission = sparkCfg.LightEmission
	sparkles.LightInfluence = 0
	sparkles.Enabled = false
	sparkles.Parent = sparklePart

	return {
		Lower = lower,
		Strands = strands,
		SparklePart = sparklePart,
		Sparkles = sparkles,
		Boost = boost,
		MaxStep = options.MaxStep or DEFAULT_MAX_STEP,
		Last = lower.Position,
		Velocity = Vector3.zero,
		On = false,
		SlowSince = nil,
		LastBoost = nil,
		Color = options.Color,
		MinSpeed = options.MinSpeed or cfg.MinSpeed,
	}
end

local function dropTrail(state: TrailState)
	for _, s in state.Strands do
		s.Strands:Destroy()
		s.Glow:Destroy()
		for _, attachment in s.Attachments do
			attachment:Destroy()
		end
	end
	state.SparklePart:Destroy()
end

local function updateTrail(state: TrailState, dt: number, now: number)
	local cfg = Choreo.DashTrail
	local position = state.Lower.Position
	local delta = position - state.Last
	state.Last = position
	if dt <= 0 then
		return
	end
	-- Un saut de plusieurs studs en une image est une téléportation, pas une course
	local raw = if delta.Magnitude > state.MaxStep then Vector3.zero else delta / dt
	state.Velocity = state.Velocity:Lerp(raw, 1 - math.exp(-25 * dt))
	local speed = state.Velocity.Magnitude

	if speed >= state.MinSpeed then
		state.On = true
		state.SlowSince = nil
	elseif state.On and speed < state.MinSpeed * 0.6 then
		state.SlowSince = state.SlowSince or now
		if now - (state.SlowSince :: number) >= cfg.Linger then
			state.On = false
		end
	end
	for _, s in state.Strands do
		s.Strands.Enabled = state.On
		s.Glow.Enabled = state.On
	end

	if state.On then
		-- La pièce regarde vers l'arrière de la course : les étincelles filent vers l'arrière
		local back = if speed > 1e-3 then -state.Velocity.Unit else -state.Lower.CFrame.LookVector
		local up = if math.abs(back.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
		state.SparklePart.CFrame = CFrame.lookAt(position, position + back, up)
	end
	state.Sparkles.Enabled = state.On

	local mult = state.Boost()
	if mult ~= state.LastBoost then
		state.LastBoost = mult
		local look: Choreo.BoostLook? = Choreo.BoostLooks[mult]
		local strandColor = ColorSequence.new(Color3.fromHex(if look then look.Strands else cfg.Color))
		local glowColor = ColorSequence.new(Color3.fromHex(if look then look.Glow else cfg.GlowColor))
		if state.Color then
			glowColor = ColorSequence.new(state.Color)
		end
		for _, s in state.Strands do
			s.Strands.Color = strandColor
			s.Glow.Color = glowColor
		end
		state.Sparkles.Color = if state.Color then glowColor else strandColor
	end
end

local function update(dt: number)
	local now = os.clock()
	for character, state in trailsOf do
		if not character.Parent or not state.Lower.Parent then
			dropTrail(state)
			trailsOf[character] = nil
		else
			updateTrail(state, dt, now)
		end
	end
	if next(trailsOf) == nil and connection then
		connection:Disconnect()
		connection = nil
	end
end

-- Traînée de déplacement pendant toute la séance : elle s'allume seule quand il va vite.
-- `boost` donne le multiplicateur en cours (couleur du x2, du x3) ; `options` : réglages du saut Sniper.
function BodyFx.trail(character: Model, boost: () -> number, options: TrailOptions?)
	if trailsOf[character] then
		return
	end
	local state = makeTrail(character, boost, options or {})
	if state then
		trailsOf[character] = state
		if not connection then
			connection = RunService.RenderStepped:Connect(update)
		end
	end
end

local function dropAura(character: Model)
	local aura = aurasOf[character]
	if aura then
		aura.Highlight:Destroy()
		aura.Sparkles:Destroy()
		aurasOf[character] = nil
	end
end

-- Braises de la couleur de la lame qui montent autour du joueur, de plus en plus avec la série
local embersOf: { [Model]: ParticleEmitter } = {}
function BodyFx.embers(character: Model, rate: number, color: Color3)
	local embers = embersOf[character]
	if not embers or not embers.Parent then
		if rate <= 0 then
			return
		end
		local lower = character:FindFirstChild("LowerTorso")
		if not lower then
			return
		end
		local cfg = Choreo.BoostAura.Sparkles
		local made = Instance.new("ParticleEmitter")
		made.Name = "PowerEmbers"
		made.Texture = Choreo.FxTextures.Sparkle
		made.Shape = Enum.ParticleEmitterShape.Box
		made.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		made.EmissionDirection = Enum.NormalId.Top
		made.SpreadAngle = Vector2.new(40, 40)
		made.Lifetime = range(cfg.Lifetime)
		made.Speed = range(cfg.Speed)
		made.Acceleration = Vector3.new(0, cfg.Rise * 2, 0)
		made.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.2, cfg.Size),
			NumberSequenceKeypoint.new(1, 0),
		})
		made.LightEmission = 0.4
		made.LightInfluence = 0
		made.Parent = lower
		embersOf[character] = made
		embers = made
	end
	local emitter = embers :: ParticleEmitter
	emitter.Color = ColorSequence.new(color)
	emitter.Rate = rate
end

local function makeAura(character: Model): Aura?
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not torso or not torso:IsA("BasePart") then
		return nil
	end
	local cfg = Choreo.BoostAura
	local highlight = Instance.new("Highlight")
	highlight.Name = "BoostAura"
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.FillTransparency = 1
	highlight.OutlineTransparency = 1
	highlight.Adornee = character
	highlight.Parent = character

	local spark = cfg.Sparkles
	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Name = "BoostSparkles"
	sparkles.Texture = Choreo.FxTextures.Sparkle
	sparkles.Shape = Enum.ParticleEmitterShape.Box
	sparkles.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	sparkles.EmissionDirection = Enum.NormalId.Top
	sparkles.SpreadAngle = Vector2.new(40, 40)
	sparkles.Rate = spark.Rate
	sparkles.Lifetime = range(spark.Lifetime)
	sparkles.Speed = range(spark.Speed)
	sparkles.Acceleration = Vector3.new(0, spark.Rise, 0)
	sparkles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.2, spark.Size),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparkles.Rotation = NumberRange.new(0, 90)
	sparkles.LightEmission = spark.LightEmission
	sparkles.LightInfluence = 0
	sparkles.Enabled = false
	sparkles.Parent = torso
	return { Highlight = highlight, Sparkles = sparkles, Serial = 0 }
end

-- x2 ou x3 allumé : le personnage se couvre de sa couleur (flash qui retombe, étincelles) ; éteint
-- (`mult` = 1) : le voile s'efface puis disparaît
function BodyFx.aura(character: Model, mult: number)
	local look: Choreo.BoostLook? = Choreo.BoostLooks[mult]
	local cfg = Choreo.BoostAura
	auraSerial += 1
	local serial = auraSerial
	local aura = aurasOf[character]
	if look then
		if not aura or not aura.Highlight.Parent then
			dropAura(character)
			aura = makeAura(character)
			if not aura then
				return
			end
			aurasOf[character] = aura
		end
		local made = aura :: Aura
		made.Serial = serial
		made.Highlight.FillColor = Color3.fromHex(look.Fill)
		made.Highlight.OutlineColor = Color3.fromHex(look.Outline)
		made.Sparkles.Color = ColorSequence.new(Color3.fromHex(look.Sparkles))
		made.Highlight.FillTransparency = cfg.PopTransparency
		made.Highlight.OutlineTransparency = cfg.OutlineTransparency
		TweenService:Create(
			made.Highlight,
			TweenInfo.new(cfg.PopSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ FillTransparency = cfg.FillTransparency }
		):Play()
		made.Sparkles.Enabled = true
		made.Sparkles:Emit(cfg.Sparkles.Burst)
	elseif aura then
		aura.Serial = serial
		aura.Sparkles.Enabled = false
		TweenService:Create(
			aura.Highlight,
			TweenInfo.new(cfg.FadeSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ FillTransparency = 1, OutlineTransparency = 1 }
		):Play()
		task.delay(cfg.FadeSeconds + 0.8, function()
			-- Rallumé entre-temps : on le garde
			if aurasOf[character] == aura and aura.Serial == serial then
				dropAura(character)
			end
		end)
	end
end

-- Fin de séance : plus de traînée ni de voile
function BodyFx.clear(character: Model)
	local state = trailsOf[character]
	if state then
		dropTrail(state)
		trailsOf[character] = nil
	end
	dropAura(character)
	local embers = embersOf[character]
	if embers then
		embers:Destroy()
		embersOf[character] = nil
	end
end

return BodyFx
