--!strict
-- Feu des lancers (Config/Throws) : cercle de flammes qui court sur le sol puis se referme, comète derrière la lame,
-- éruption, cercle de braise. Flammes « jouet 3D » (Toon/Loose), or et crème : jamais de rouge.
-- `film` et `warm` : dessins animés des auras de lames (Elements).
-- Tout est local et rangé par Destroy.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Throws = require(ReplicatedStorage.Config.Throws)
local Loose = require(script.Parent.Parent.Toon.Loose)

type Sheet = { Cell: { number }, Columns: number, Rows: number, Rate: number }
export type Film = { Show: (self: Film, frame: number) -> () }

export type Ring = {
	-- `draw` : part du cercle allumée ; `radius` (studs) ; `height` (studs)
	Step: (self: Ring, clock: number, draw: number, radius: number, height: number, center: Vector3) -> (),
	Destroy: (self: Ring) -> (),
}
export type Comet = {
	-- `nose` : la pointe ; `way` : sens du vol (unitaire)
	Step: (self: Comet, clock: number, nose: Vector3, way: Vector3, size: number) -> (),
	Destroy: (self: Comet) -> (),
}

local Fire = {}

local WAITING = UDim2.fromOffset(1, 1) -- planche en attente, gardée chargée
local EDGE = 3 -- px laissés en haut et en bas de la case : la case voisine ne déborde pas dessus

local function ghost(name: string, size: Vector3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	return part
end

-- Dessin animé sur plusieurs planches. `x`, `width` : tranche de la case montrée (px)
function Fire.film(
	parent: Instance,
	images: { string },
	sheet: Sheet,
	x: number?,
	width: number?,
	mirror: boolean?
): Film
	local labels: { ImageLabel } = {}
	for index, id in images do
		local label = Instance.new("ImageLabel")
		label.BackgroundTransparency = 1
		label.Image = id
		label.ImageRectSize =
			Vector2.new((width or sheet.Cell[1]) * (if mirror then -1 else 1), sheet.Cell[2] - 2 * EDGE)
		label.Size = if index == 1 then UDim2.fromScale(1, 1) else WAITING
		label.Parent = parent
		labels[index] = label
	end
	local each = sheet.Columns * sheet.Rows
	local made = {} :: Film
	function made:Show(frame: number)
		local page = math.floor(frame / each) % #labels + 1
		local cell = frame % each
		for index, label in labels do
			label.Size = if index == page then UDim2.fromScale(1, 1) else WAITING
		end
		labels[page].ImageRectOffset = Vector2.new(
			(cell % sheet.Columns) * sheet.Cell[1] + (x or 0) + (if mirror then sheet.Cell[1] else 0),
			math.floor(cell / sheet.Columns) * sheet.Cell[2] + EDGE
		)
	end
	made:Show(0)
	return made
end

local function lamp(parent: Instance, color: string, brightness: number, range: number): PointLight
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex(color)
	light.Brightness = brightness
	light.Range = range
	light.Parent = parent
	return light
end

-- Cercle de flammes autour de `center` (au sol). `from` : direction d'où il part (la lame plantée)
function Fire.ring(center: Vector3, from: Vector3): Ring
	local cfg = Throws.RingOfFire
	local folder = Instance.new("Folder")
	folder.Name = "RingOfFire"
	folder.Parent = Workspace
	local start = math.atan2(from.X, from.Z)
	local tongues: { { Flame: Loose.Flame, Angle: number, Order: number, Tall: number, Late: number } } = {}
	for index = 1, cfg.Tongues do
		-- Dans l'ordre où le feu les atteint : les deux voisines de la lame d'abord
		local angle = (index - 0.5) / cfg.Tongues * math.pi * 2
		table.insert(tongues, {
			Flame = Loose.flame(folder),
			Angle = start + angle,
			Order = math.min(angle, math.pi * 2 - angle) / math.pi,
			Tall = if index % 2 == 0 then 1 else 0.72,
			Late = index * 1.7,
		})
	end
	local heart = ghost("Heart", Vector3.one * 0.2)
	heart.CFrame = CFrame.new(center + Vector3.yAxis * 2.5)
	heart.Parent = folder
	local light = lamp(heart, cfg.Light.Color, 0, cfg.Light.Range)

	local ring = {} :: Ring
	function ring:Step(clock: number, draw: number, radius: number, height: number, middle: Vector3)
		local spin = math.rad(cfg.Spin) * clock
		local width = 2 * radius * math.tan(math.pi / cfg.Tongues) * cfg.Overlap
		for _, tongue in tongues do
			local lit = math.clamp((draw * 1.25 - tongue.Order) / 0.25, 0, 1)
			-- Chaque flamme jaillit un peu trop haut, puis se pose ; ensuite elle respire
			local breath = 1 + 0.16 * math.sin(clock * 9 + tongue.Late)
			local tall = height * tongue.Tall * lit * (1 + 0.45 * math.sin(lit * math.pi)) * breath
			local angle = tongue.Angle + spin
			local out = Vector3.new(math.sin(angle), 0, math.cos(angle))
			tongue.Flame.Show(
				clock,
				CFrame.lookAlong(middle + out * radius, out),
				Vector3.new(width * lit, tall, width * lit)
			)
		end
		light.Brightness = cfg.Light.Brightness * draw * (0.85 + 0.15 * math.noise(clock * 9, 3.1) * 2)
	end
	function ring:Destroy()
		folder:Destroy()
	end
	ring:Step(0, 0, Throws.Stage.Circle, cfg.Height, center)
	return ring
end

-- Flammes couchées derrière la lame qui file
function Fire.comet(): Comet
	local cfg = Throws.RingOfFire.Comet
	local folder = Instance.new("Folder")
	folder.Name = "FireComet"
	local flames: { Loose.Flame } = {}
	for index = 1, cfg.Count do
		flames[index] = Loose.flame(folder)
	end
	local heart = ghost("Heart", Vector3.one * 0.2)
	heart.Parent = folder
	local light = lamp(heart, Throws.RingOfFire.Light.Color, cfg.Light, 14)
	folder.Parent = Workspace
	local comet = {} :: Comet
	function comet:Step(clock: number, nose: Vector3, way: Vector3, size: number)
		-- Le pied des flammes suit la pointe, leur langue traîne derrière
		local side = if math.abs(way.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
		local frame = CFrame.lookAlong(nose - way * cfg.Nose * size, way, side) * CFrame.Angles(math.pi / 2, 0, 0)
		heart.CFrame = frame
		for index, flame in flames do
			local turn = CFrame.Angles(0, index / #flames * math.pi * 2 + clock * 5, 0)
			local long = cfg.Length * size * (1 - (index - 1) * 0.16)
			local wide = cfg.Width * long
			flame.Show(clock, frame * turn * CFrame.new(wide * 0.18, 0, 0), Vector3.new(wide, long, wide))
		end
		light.Enabled = size > 0.05
	end
	function comet:Destroy()
		folder:Destroy()
	end
	return comet
end

-- Le feu jaillit du sol, sur `width` studs. Renvoie ce qu'il faut détruire pour l'arrêter
function Fire.burst(ground: Vector3, width: number): Instance
	return Loose.fire(ground, width * Throws.RingOfFire.Blast.Share)
end

-- Cercle de braise au sol : il s'ouvre avec le feu, reste, puis s'effile. Renvoie ce qu'il faut détruire
function Fire.scorch(center: Vector3, width: number, seconds: number, stay: number): Instance
	return Loose.ember(center, width, seconds, stay, Color3.fromHex(Throws.RingOfFire.Light.Color))
end

-- Les images des éléments de la lame, presque invisibles mais dessinées en grand : Roblox les charge avant qu'on les voie
function Fire.warm(parent: Instance, images: { string }): Instance
	local holder = Instance.new("Frame")
	holder.Name = "FireWarm"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	for _, id in images do
		local label = Instance.new("ImageLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromOffset(700, 700)
		label.Image = id
		label.ImageTransparency = 0.985
		label.Parent = holder
	end
	holder.Parent = parent
	return holder
end

return Fire
