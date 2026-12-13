--!strict
-- Croissant de coupe à chaque impact (Config/Choreo.Slash.Crescent) : une particule, planche 4x4 qui
-- se trace puis s'effiloche. Sa partie la plus épaisse passe sur le mannequin (vu de la caméra), et
-- chaque coup prend l'angle suivant de la liste, avec un petit écart au hasard. Gris (blanc, gris,
-- noir) en normal, aux couleurs du bonus pendant le x2 et le x3 (Choreo.BoostLooks). Local au joueur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Choreo = require(ReplicatedStorage.Config.Choreo)

-- ParticleEmitter.Rotation > 0 tourne l'image dans le sens anti-horaire à l'écran (vérifié en
-- playtest avec une image à quatre couleurs), comme nos angles
local ROTATION_SIGN = 1

local WeaponFx = {}

local crescentPart: Part? = nil
local crescentEmitters: { [number]: ParticleEmitter } = {} -- par multiplicateur (1 : pas de bonus)
local count = 0 -- croissants joués (l'angle suit la liste)

local function crescentEmitter(mult: number): (Part, ParticleEmitter)
	local part = crescentPart
	if not part or not part.Parent then
		local created = Instance.new("Part")
		created.Name = "TrainCrescents"
		created.Size = Vector3.one * 0.2
		created.Transparency = 1
		created.Anchored = true
		created.CanCollide = false
		created.CanQuery = false
		created.CanTouch = false
		created.CastShadow = false
		created.Parent = workspace
		crescentPart = created
		table.clear(crescentEmitters)
		part = created
	end
	local emitter = crescentEmitters[mult]
	if not emitter then
		local cfg = Choreo.Slash.Crescent
		local made = Instance.new("ParticleEmitter")
		made.Name = `Crescent{mult}`
		local look: Choreo.BoostLook? = Choreo.BoostLooks[mult]
		local textures = Choreo.FxTextures :: { [string]: string }
		made.Texture = textures[if look then look.Crescent else "CrescentGray"]
		if look then
			made.Color = ColorSequence.new(Color3.fromHex(look.CrescentTint))
		end
		made.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		made.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		made.Rate = 0 -- seulement à l'impact (Emit)
		made.Lifetime = NumberRange.new(cfg.Seconds)
		made.Size = NumberSequence.new(cfg.Size[1], cfg.Size[2])
		made.Speed = NumberRange.new(0)
		made.ZOffset = cfg.ZOffset
		made.LightEmission = if look then cfg.BoostLightEmission else cfg.LightEmission
		made.LightInfluence = 0
		made.Parent = part
		crescentEmitters[mult] = made
		emitter = made
	end
	return part :: Part, emitter :: ParticleEmitter
end

local impactPart: Part? = nil
type ImpactEmitters = { Star: ParticleEmitter, Sparks: ParticleEmitter, Bits: ParticleEmitter, BitsAt: Attachment }
local impactEmitters: ImpactEmitters? = nil

local function range(pair: { number }): NumberRange
	return NumberRange.new(pair[1], pair[2])
end

-- Étoile d'impact et étincelles : une pièce invisible tournée dans le sens de la coupe. Éclats
-- rouges : sur un attachement resté droit (ils jaillissent vers le haut et retombent)
local function impactFx(): (Part, ImpactEmitters)
	local part = impactPart
	if not part or not part.Parent or not impactEmitters then
		local cfg = Choreo.Slash.Impact
		local created = Instance.new("Part")
		created.Name = "TrainImpact"
		created.Size = Vector3.one * 0.2
		created.Transparency = 1
		created.Anchored = true
		created.CanCollide = false
		created.CanQuery = false
		created.CanTouch = false
		created.CastShadow = false
		created.Parent = workspace

		local star = Instance.new("ParticleEmitter")
		star.Name = "Star"
		star.Texture = Choreo.FxTextures.Sparkle
		star.Rate = 0
		star.Lifetime = NumberRange.new(cfg.Star.Seconds)
		star.Speed = NumberRange.new(0)
		star.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, cfg.Star.Size * 0.4),
			NumberSequenceKeypoint.new(0.25, cfg.Star.Size),
			NumberSequenceKeypoint.new(1, 0),
		})
		star.Rotation = NumberRange.new(0, 45)
		star.LightEmission = 1
		star.LightInfluence = 0
		star.ZOffset = cfg.ZOffset
		star.Parent = created

		local sparks = Instance.new("ParticleEmitter")
		sparks.Name = "Sparks"
		sparks.Texture = Choreo.FxTextures.Sparkle
		sparks.Rate = 0
		sparks.EmissionDirection = Enum.NormalId.Front
		sparks.Lifetime = range(cfg.Sparks.Lifetime)
		sparks.Speed = range(cfg.Sparks.Speed)
		sparks.SpreadAngle = Vector2.new(cfg.Sparks.Spread, cfg.Sparks.Spread)
		sparks.Drag = cfg.Sparks.Drag
		sparks.Size = NumberSequence.new(cfg.Sparks.Size, 0)
		sparks.Rotation = NumberRange.new(0, 90)
		sparks.LightEmission = 1
		sparks.LightInfluence = 0
		sparks.ZOffset = cfg.ZOffset
		sparks.Parent = created

		local bitsCfg = cfg.Bits
		local bitsAt = Instance.new("Attachment")
		bitsAt.Name = "BitsAt"
		bitsAt.Parent = created
		local bits = Instance.new("ParticleEmitter")
		bits.Name = "Bits"
		bits.Texture = Choreo.FxTextures.Sparkle
		bits.Rate = 0
		bits.EmissionDirection = Enum.NormalId.Top
		bits.Lifetime = range(bitsCfg.Lifetime)
		bits.Speed = range(bitsCfg.Speed)
		bits.SpreadAngle = Vector2.new(bitsCfg.Spread, bitsCfg.Spread)
		bits.Acceleration = Vector3.new(0, -bitsCfg.Gravity, 0)
		bits.Drag = bitsCfg.Drag
		-- Éclats allongés dans le sens où ils filent
		bits.Orientation = Enum.ParticleOrientation.VelocityParallel
		bits.Squash = NumberSequence.new(bitsCfg.Squash)
		bits.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, bitsCfg.Size),
			NumberSequenceKeypoint.new(0.6, bitsCfg.Size),
			NumberSequenceKeypoint.new(1, 0),
		})
		bits.Color = ColorSequence.new(Color3.fromHex(bitsCfg.Color), Color3.fromHex(bitsCfg.EndColor))
		bits.LightEmission = bitsCfg.LightEmission
		bits.LightInfluence = 0
		bits.ZOffset = cfg.ZOffset
		bits.Parent = bitsAt

		impactPart = created
		impactEmitters = { Star = star, Sparks = sparks, Bits = bits, BitsAt = bitsAt }
		part = created
	end
	return part :: Part, impactEmitters :: ImpactEmitters
end

-- Croissant de coupe qui traverse `target` (centre du mannequin), gris en normal, coloré par le bonus.
-- Rend le point de coupe et le sens de la coupe à cet endroit (dans le plan de la caméra)
function WeaponFx.crescent(target: Vector3, mult: number): (Vector3, Vector3)
	local cfg = Choreo.Slash.Crescent
	count += 1
	local angle = cfg.Angles[(count - 1) % #cfg.Angles + 1] + (math.random() * 2 - 1) * cfg.Jitter
	local part, emitter = crescentEmitter(mult)

	-- Dans le plan face à la caméra : le centre de l'image est décalé pour que la partie la plus
	-- épaisse de l'arc (MidDegrees, MidRadius) tombe sur le point de coupe
	local camera = workspace.CurrentCamera
	local right = if camera then camera.CFrame.RightVector else Vector3.xAxis
	local up = if camera then camera.CFrame.UpVector else Vector3.yAxis
	local function shift(): number
		return (math.random() * 2 - 1) * cfg.Shift
	end
	local cut = target + right * shift() + up * shift()
	local mid = math.rad(cfg.MidDegrees + angle)
	local reach = cfg.MidRadius * cfg.Size[1] / 2
	part.CFrame = CFrame.new(cut - (right * math.cos(mid) + up * math.sin(mid)) * reach)
	emitter.Rotation = NumberRange.new(angle * ROTATION_SIGN)
	emitter:Emit(1)
	-- L'arc se trace dans le sens anti-horaire : au point de coupe, il file à +90° de son rayon
	local sweep = right * math.cos(mid + math.pi / 2) + up * math.sin(mid + math.pi / 2)
	return cut, sweep
end

-- Petit éclat au point de coupe : une étoile brève et quelques étincelles qui partent dans le sens
-- de la coupe (blanc en normal, couleur claire du bonus sinon), et une gerbe de petits éclats rouges
function WeaponFx.impact(cut: Vector3, sweep: Vector3, mult: number)
	local cfg = Choreo.Slash.Impact
	local look: Choreo.BoostLook? = Choreo.BoostLooks[mult]
	local part, emitters = impactFx()
	local star, sparks = emitters.Star, emitters.Sparks
	local direction = if sweep.Magnitude > 1e-3 then sweep.Unit else Vector3.yAxis
	local up = if math.abs(direction.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
	part.CFrame = CFrame.lookAt(cut, cut + direction, up)
	local color = ColorSequence.new(Color3.fromHex(if look then look.Impact else cfg.Color))
	star.Color = color
	sparks.Color = color
	star:Emit(1)
	sparks:Emit(cfg.Sparks.Count)
	-- Un peu devant le mannequin, côté caméra : sinon son corps et le joueur les cachent
	local camera = workspace.CurrentCamera
	local toCamera = if camera then camera.CFrame.Position - cut else Vector3.zero
	local front = if toCamera.Magnitude > 1e-3 then toCamera.Unit * cfg.Bits.Forward else Vector3.zero
	emitters.BitsAt.WorldCFrame = CFrame.new(cut + front)
	emitters.Bits:Emit(cfg.Bits.Count)
end

-- Fin de séance : les croissants et éclats encore visibles disparaissent
function WeaponFx.clear()
	for _, emitter in crescentEmitters do
		emitter:Clear()
	end
	if impactEmitters then
		impactEmitters.Star:Clear()
		impactEmitters.Sparks:Clear()
		impactEmitters.Bits:Clear()
	end
end

return WeaponFx
