--!strict
-- Effets d'un coup sur le mannequin (Config/Choreo.Slash), dans les couleurs de la lame (Config/Impacts.Blades)
-- ou du bonus en cours (Choreo.BoostLooks). Coup normal : un croissant brossé qui file dans le vrai sens de la
-- lame, vu de la caméra. Finition : le même en très grand, un trait de lumière et une étoile. Puis des éclats, et des
-- fissures là où l'arme tape le sol. Mêmes formes que les scènes de lancer (CinematicController/Toon). Local.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Choreo = require(ReplicatedStorage.Config.Choreo)
local Dummies = require(ReplicatedStorage.Config.Dummies)
local Impacts = require(ReplicatedStorage.Config.Impacts)
local Loose = require(script.Parent.Parent.CinematicController.Toon.Loose)

local WHITE = Color3.new(1, 1, 1)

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
	Look: Look,
}

local WeaponFx = {}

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

	local look = strike.Look
	local arc = cfg.Crescent
	local heavy = cfg.Heavy
	if strike.Heavy then
		local size = arc.Size * strike.Scale * heavy.Crescent.Scale
		Loose.slash(strike.At, angle, size, look.Main, heavy.Crescent.Seconds, cfg.Near)
		Loose.star(strike.At, look.Second, heavy.Star.Size * strike.Scale, heavy.Star.Seconds, cfg.Near)
		Loose.line(strike.At, angle, heavy.Line.Length * strike.Scale, look.Light, heavy.Line.Seconds, cfg.Near + 1)
	else
		Loose.slash(strike.At, angle, arc.Size * strike.Scale, look.Main, arc.Seconds, cfg.Near)
	end

	local chunks = if strike.Heavy then cfg.Chunks.HeavyCount else cfg.Chunks.Count
	local colors = strike.Matter or matter(strike.Dummy)
	Loose.sparks(strike.At, if strike.Heavy then look.Light else colors[1], chunks * strike.Chunks, cfg.Chunks.Size)
	return sweep
end

-- Petits nuages en blocs, de la couleur du sol éclaircie
local function dust(at: Vector3, many: number, colors: { Color3 })
	local cfg = Choreo.Slash.Dust
	Loose.clouds(at, cfg.Wide, many, cfg.Size, cfg.Speed, colors[1]:Lerp(WHITE, cfg.Pale))
end

-- L'arme tape le sol au pied du mannequin : fissures et poussière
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
	dust(at, Choreo.Slash.Chunks.GroundCount * scale, colors)
end

-- Il retombe : un peu de poussière autour de ses pieds
function WeaponFx.land(at: Vector3, colors: { Color3 })
	dust(at, Choreo.Slash.Chunks.LandCount, colors)
end

-- Fin de séance : les coupes encore visibles disparaissent
function WeaponFx.clear()
	for _, plate in cracks do
		plate.CFrame = CFrame.new(0, -500, 0)
	end
end

return WeaponFx
