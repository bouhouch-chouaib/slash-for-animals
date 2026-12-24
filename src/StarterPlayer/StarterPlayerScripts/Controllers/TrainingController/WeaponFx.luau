--!strict
-- Effets d'un coup sur le mannequin (Config/Choreo.Slash), dans les couleurs de la lame (Config/Impacts.Blades)
-- ou du bonus en cours (Choreo.BoostLooks). Coup normal : un croissant qui se trace dans le vrai sens de la
-- lame, vu de la caméra. Finition : le même en très grand, un trait de lumière effilé, un éclat. Puis des étincelles
-- qui filent, des cubes arrachés au mannequin (Chunks), et des fissures là où l'arme tape le sol. Particules émises à la
-- main et pièces en réserve : rien ne reste allumé entre deux coups. Local.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Choreo = require(ReplicatedStorage.Config.Choreo)
local Dummies = require(ReplicatedStorage.Config.Dummies)
local Impacts = require(ReplicatedStorage.Config.Impacts)
local Chunks = require(script.Parent.Chunks)

-- Couleurs d'un coup : Main (la lame), Second (celle qui la contredit), Light (le cœur clair)
export type Look = { Main: Color3, Second: Color3, Light: Color3 }
export type Strike = {
	At: Vector3, -- point de coupe
	Way: Vector3?, -- sens de la lame dans le monde ; nil : un angle de la liste
	Heavy: boolean,
	Scale: number, -- taille (palier de puissance)
	Chunks: number, -- nombre d'éclats × …
	Dummy: Model?,
	Matter: { Color3 }?, -- couleurs des éclats ; sinon celles du mannequin
	Floor: number,
	Look: Look,
}

type Emitters = {
	Part: Part,
	Crescent: ParticleEmitter,
	Big: ParticleEmitter,
	Streak: ParticleEmitter,
	Burst: ParticleEmitter,
	Sparks: ParticleEmitter,
	SparksAt: Attachment,
	CenterAt: Attachment, -- point de coupe (le croissant, lui, est décalé)
}

local WeaponFx = {}

local emitters: Emitters? = nil
local cracks: { Part } = {}
local crackTurn = 0
local count = 0 -- coupes dont le sens vient de la liste
local lastAt = 0

local function invisible(name: string): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Vector3.one * 0.2
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = Workspace
	return part
end

local function emitter(name: string, texture: string, seconds: number, parent: Instance): ParticleEmitter
	local made = Instance.new("ParticleEmitter")
	made.Name = name
	made.Texture = texture
	made.Rate = 0 -- seulement à l'impact (Emit)
	made.Lifetime = NumberRange.new(seconds)
	made.Speed = NumberRange.new(0)
	made.LightEmission = 0 -- aplats : ajoutée à l'herbe verte, la couleur virerait au jaune
	made.LightInfluence = 0
	made.ZOffset = Choreo.Slash.ZOffset
	made.Parent = parent
	return made
end

-- Ils tiennent, puis s'effacent d'un coup sur la fin
local function holdThenFade(from: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(from, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
end

local function get(): Emitters
	local existing = emitters
	if existing and existing.Part.Parent then
		return existing
	end
	local cfg = Choreo.Slash
	local part = invisible("TrainSlashes")
	local function crescents(name: string, seconds: number): ParticleEmitter
		local made = emitter(name, Choreo.FxTextures.CrescentGray, seconds, part)
		made.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		made.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		made.LightEmission = cfg.Glow
		return made
	end
	local crescent = crescents("Crescent", cfg.Crescent.Seconds)
	local big = crescents("Big", cfg.Heavy.Crescent.Seconds)

	local centerAt = Instance.new("Attachment")
	centerAt.Name = "CenterAt"
	centerAt.Parent = part
	local burst = emitter("Burst", Impacts.Textures.Burst, cfg.Heavy.Burst.Seconds, centerAt)
	burst.Rotation = NumberRange.new(0, 360)
	burst.Transparency = holdThenFade(0.5)
	burst.ZOffset = cfg.ZOffset - 0.4
	local streak = emitter("Streak", Choreo.FxTextures.Sparkle, cfg.Heavy.Streak.Seconds, centerAt)
	streak.Transparency = holdThenFade(0.4)
	streak.Squash = NumberSequence.new(-cfg.Heavy.Streak.Squash)
	streak.ZOffset = cfg.ZOffset + 0.3

	local sparksAt = Instance.new("Attachment")
	sparksAt.Name = "SparksAt"
	sparksAt.Parent = part
	local sparkCfg = cfg.Sparks
	local sparks = emitter("Sparks", Choreo.FxTextures.Sparkle, 1, sparksAt)
	sparks.EmissionDirection = Enum.NormalId.Front
	sparks.Orientation = Enum.ParticleOrientation.VelocityParallel
	sparks.Lifetime = NumberRange.new(sparkCfg.Lifetime[1], sparkCfg.Lifetime[2])
	sparks.Speed = NumberRange.new(sparkCfg.Speed[1], sparkCfg.Speed[2])
	sparks.SpreadAngle = Vector2.new(sparkCfg.Spread, sparkCfg.Spread)
	sparks.Drag = sparkCfg.Drag
	sparks.Squash = NumberSequence.new(sparkCfg.Squash)
	sparks.Size = NumberSequence.new(sparkCfg.Size, 0)
	sparks.LightEmission = 0.6

	local made: Emitters = {
		Part = part,
		Crescent = crescent,
		Big = big,
		Streak = streak,
		Burst = burst,
		Sparks = sparks,
		SparksAt = sparksAt,
		CenterAt = centerAt,
	}
	emitters = made
	return made
end

-- Couleurs d'un coup : la palette de la lame, ou celle du bonus en cours
function WeaponFx.look(bladeId: string, mult: number): Look
	local boost: Choreo.BoostLook? = Choreo.BoostLooks[mult]
	if boost then
		return {
			Main = Color3.fromHex(boost.Fill),
			Second = Color3.fromHex(boost.Glow),
			Light = Color3.fromHex(boost.Outline),
		}
	end
	local palette = Impacts.Blades[bladeId] or Impacts.Blades.PocketKnife
	return {
		Main = Color3.fromHex(palette.A),
		Second = Color3.fromHex(palette.B),
		Light = Color3.fromHex(palette.Paper),
	}
end

-- Couleurs des cubes arrachés : celles du socle du mannequin
local function matter(dummy: Model?): { Color3 }
	local plinths = Dummies.Plinths :: { [string]: { Side: string, Top: string, Trim: string } }
	local plinth = plinths[if dummy then tostring(dummy:GetAttribute("DummyId")) else ""] or plinths.StrawBale
	return { Color3.fromHex(plinth.Top), Color3.fromHex(plinth.Side), Color3.fromHex(plinth.Trim) }
end

local function sized(pair: { number }, scale: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, pair[1] * scale),
		NumberSequenceKeypoint.new(0.35, (pair[1] + (pair[2] - pair[1]) * 0.8) * scale),
		NumberSequenceKeypoint.new(1, pair[2] * scale),
	})
end

-- Un coup. Rend le sens de la coupe (dans le plan de la caméra) : le mannequin est poussé par là
function WeaponFx.strike(strike: Strike): Vector3
	local cfg = Choreo.Slash
	local camera = Workspace.CurrentCamera
	local right = if camera then camera.CFrame.RightVector else Vector3.xAxis
	local up = if camera then camera.CFrame.UpVector else Vector3.yAxis

	-- Angle de la coupe à l'écran (degrés, anti-horaire)
	local degrees: number? = nil
	local way = strike.Way
	if way then
		local x, y = way:Dot(right), way:Dot(up)
		if math.abs(x) + math.abs(y) > 0.2 * way.Magnitude then
			degrees = math.deg(math.atan2(y, x))
		end
	end
	if not degrees then
		count += 1
		degrees = cfg.Angles[(count - 1) % #cfg.Angles + 1]
	end
	local angle = (degrees :: number) + (math.random() * 2 - 1) * cfg.Jitter
	local sweep = right * math.cos(math.rad(angle)) + up * math.sin(math.rad(angle))

	-- Deux coupes presque en même temps n'en font qu'une
	local now = os.clock()
	if not strike.Heavy and now - lastAt < cfg.MinGap then
		return sweep
	end
	lastAt = now

	local fx = get()
	local look = strike.Look
	local main, light = ColorSequence.new(look.Main), ColorSequence.new(look.Light)
	-- Le centre de l'image est décalé pour que la partie la plus épaisse de l'arc tombe sur le point de
	-- coupe ; l'arc se trace en tournant, il y file à +90° de son rayon
	local arc = cfg.Crescent
	local scale = strike.Scale * (if strike.Heavy then cfg.Heavy.Crescent.Scale else 1)
	local mid = math.rad(angle - 90)
	local outward = right * math.cos(mid) + up * math.sin(mid)
	local crescent = if strike.Heavy then fx.Big else fx.Crescent
	fx.Part.CFrame = CFrame.new(strike.At - outward * (arc.MidRadius * arc.Size[1] * scale / 2))
	crescent.Color = main
	crescent.Rotation = NumberRange.new(angle - 90 - arc.MidDegrees)
	crescent.Size = sized(arc.Size, scale)
	crescent:Emit(1)
	if strike.Heavy then
		local heavy = cfg.Heavy
		fx.CenterAt.WorldPosition = strike.At
		fx.Burst.Color = ColorSequence.new(look.Second)
		fx.Burst.Size = sized(heavy.Burst.Size, strike.Scale)
		fx.Burst:Emit(1)
		fx.Streak.Color = light
		fx.Streak.Rotation = NumberRange.new(angle)
		fx.Streak.Size = sized(heavy.Streak.Size, strike.Scale)
		fx.Streak:Emit(1)
	end

	-- Étincelles dans le sens de la coupe, devant le mannequin
	local toCamera = if camera then camera.CFrame.Position - strike.At else Vector3.zero
	local front = strike.At + (if toCamera.Magnitude > 1e-3 then toCamera.Unit * 1.5 else Vector3.zero)
	fx.SparksAt.WorldCFrame = CFrame.lookAt(front, front + sweep, if math.abs(sweep.Y) > 0.95 then right else up)
	fx.Sparks.Color = light
	fx.Sparks:Emit(if strike.Heavy then cfg.Sparks.HeavyCount else cfg.Sparks.Count)

	local chunks = if strike.Heavy then cfg.Chunks.HeavyCount else cfg.Chunks.Count
	local colors = strike.Matter or matter(strike.Dummy)
	Chunks.burst(strike.At, sweep, math.max(1, math.round(chunks * strike.Chunks)), colors, strike.Floor)
	return sweep
end

-- L'arme tape le sol au pied du mannequin : fissures et terre qui gicle
function WeaponFx.ground(at: Vector3, scale: number, colors: { Color3 })
	local cfg = Choreo.Slash.Cracks
	crackTurn = crackTurn % cfg.Pool + 1
	local plate = cracks[crackTurn]
	if not plate or not plate.Parent then
		plate = invisible("TrainCracks")
		local decal = Instance.new("Decal")
		decal.Name = "Art"
		decal.Face = Enum.NormalId.Top
		decal.Texture = Impacts.Textures.Cracks
		decal.Color3 = Color3.fromHex(cfg.Color)
		decal.Parent = plate
		cracks[crackTurn] = plate
	end
	local size = cfg.Size * scale
	plate.Size = Vector3.new(size, 0.05, size)
	plate.CFrame = CFrame.new(at + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	local decal = plate:FindFirstChild("Art") :: Decal
	decal.Transparency = cfg.Transparency
	TweenService
		:Create(decal, TweenInfo.new(cfg.Seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 })
		:Play()
	Chunks.burst(at, Vector3.zero, math.round(Choreo.Slash.Chunks.GroundCount * scale), colors, at.Y)
end

-- Il retombe : quelques mottes autour de ses pieds
function WeaponFx.land(at: Vector3, colors: { Color3 })
	Chunks.burst(at, Vector3.zero, Choreo.Slash.Chunks.LandCount, colors, at.Y)
end

-- Fin de séance : les coupes encore visibles disparaissent
function WeaponFx.clear()
	local fx = emitters
	if fx then
		for _, item in { fx.Crescent, fx.Big, fx.Streak, fx.Burst, fx.Sparks } do
			item:Clear()
		end
	end
	for _, plate in cracks do
		plate.CFrame = CFrame.new(0, -500, 0)
	end
end

return WeaponFx
