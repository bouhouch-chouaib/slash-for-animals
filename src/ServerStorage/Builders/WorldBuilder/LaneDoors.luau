--!strict
-- Portes du couloir (doc 03 §5) : les animaux sortent de l'une et rentrent dans celle d'en face. Une forme d'ouverture
-- et un cadre par biome (terrier, hutte, igloo, coquillage, gueule…), jamais un rectangle : on reconnaît le biome à ses
-- portes (demande de Chouaib du 23 déc.). Couleurs : Config/Doors.
-- Repère d'une porte : X le long de la falaise, Y = 0 au sol du couloir, -Z vers le couloir, Z = 0 sur la falaise.
-- Emprise : Config/World.Lane.CaveWidth + CaveTrim de chaque côté ; rien de haut n'est posé au milieu du passage.

local LaneDoors = {}

type Color = string | Color3
type Door = {
	G: any,
	Kit: any,
	Parent: Instance,
	Cf: CFrame,
	C: any, -- couleurs du biome
	Rng: Random,
}

local CYLINDER = CFrame.Angles(0, math.pi / 2, 0)
local HALF_TURN = CFrame.Angles(0, 0, math.pi)

-- Pièce au centre (x, y, z), tournée de `turn` degrés dans le plan de la falaise
local function piece(
	d: Door,
	x: number,
	y: number,
	z: number,
	size: Vector3,
	color: Color,
	turn: number?,
	more: { [string]: any }?
): Part
	local props: { [string]: any } = table.clone(d.Kit.DECOR)
	for key, value in more or {} do
		props[key] = value
	end
	return d.G.box(
		d.Parent,
		"Trim",
		size,
		d.Cf * CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(turn or 0)),
		color,
		props
	)
end

local SMOOTH = { Material = Enum.Material.SmoothPlastic }
local GLOW = { Material = Enum.Material.Neon }

-- Bloc posé : dessous en y0
local function block(d: Door, x: number, y0: number, z: number, sx: number, sy: number, sz: number, color: Color)
	return piece(d, x, y0 + sy / 2, z, Vector3.new(sx, sy, sz), color)
end

-- Disque face au couloir
local function disc(d: Door, x: number, y: number, z: number, wide: number, depth: number, color: Color, glow: boolean?)
	local props: { [string]: any } = table.clone(if glow then GLOW else SMOOTH)
	props.Shape = Enum.PartType.Cylinder
	local part = piece(d, x, y, z, Vector3.new(depth, wide, wide), color, 0, props)
	part.CFrame *= CYLINDER
	return part
end

local function ball(d: Door, x: number, y: number, z: number, wide: number, color: Color, glow: boolean?)
	local props: { [string]: any } = table.clone(if glow then GLOW else SMOOTH)
	props.Shape = Enum.PartType.Ball
	return piece(d, x, y, z, Vector3.one * wide, color, 0, props)
end

-- Triangle rectangle : côté vertical du côté `side` (1 : +X), dessous en y0. `hang` : pointe en bas, côté plat en haut
local function wedge(
	d: Door,
	x: number,
	y0: number,
	z: number,
	wide: number,
	tall: number,
	depth: number,
	color: Color,
	side: number,
	hang: boolean?,
	glow: boolean?
)
	local props: { [string]: any } = table.clone(if glow then GLOW else SMOOTH)
	props.Shape = Enum.PartType.Wedge
	local part = piece(d, x, y0 + tall / 2, z, Vector3.new(depth, tall, wide), color, 0, props)
	local flip = if hang then HALF_TURN else CFrame.identity
	part.CFrame = part.CFrame * flip * CFrame.Angles(0, (if hang then -side else side) * math.pi / 2, 0)
	return part
end

-- Pointe : deux triangles dos à dos (corne, dent, glaçon)
local function spike(
	d: Door,
	x: number,
	y0: number,
	z: number,
	wide: number,
	tall: number,
	depth: number,
	color: Color,
	hang: boolean?,
	glow: boolean?
)
	wedge(d, x - wide / 4, y0, z, wide / 2, tall, depth, color, 1, hang, glow)
	wedge(d, x + wide / 4, y0, z, wide / 2, tall, depth, color, -1, hang, glow)
end

-- Barre d'un point à un autre
local function bar(
	d: Door,
	x0: number,
	y0: number,
	x1: number,
	y1: number,
	z: number,
	wide: number,
	depth: number,
	color: Color,
	more: { [string]: any }?
)
	local long = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
	local turn = math.deg(math.atan2(y1 - y0, x1 - x0))
	return piece(d, (x0 + x1) / 2, (y0 + y1) / 2, z, Vector3.new(long, wide, depth), color, turn, more)
end

type Stone = { Tall: number?, Depth: number?, Color: Color, Glow: boolean? }

-- Pierres en arc autour de (cx, cy), à `radius`, de `from` à `to` degrés (0 : +X, 90 : en haut)
local function ring(
	d: Door,
	cx: number,
	cy: number,
	radius: number,
	from: number,
	to: number,
	count: number,
	tall: number,
	depth: number,
	look: (number) -> Stone
)
	local step = (to - from) / count
	for k = 1, count do
		local stone = look(k)
		local high = stone.Tall or tall
		local angle = from + (k - 0.5) * step
		local a = math.rad(angle)
		local out = radius + high / 2
		local wide = 2 * (radius + high * 0.72) * math.tan(math.rad(math.abs(step)) / 2)
		local deep = stone.Depth or depth
		piece(
			d,
			cx + math.cos(a) * out,
			cy + math.sin(a) * out,
			-deep / 2,
			Vector3.new(wide, high, deep),
			stone.Color,
			angle - 90,
			if stone.Glow then GLOW else nil
		)
	end
end

----------------------------------------------------------------------------------------------------
-- Ouvertures : chaque forme est posée deux fois, le bord creusé puis le noir, plus petit de `k`

type Layer = (k: number, z: number, depth: number, color: Color) -> ()

local function hole(throat: Color, ink: Color, shape: Layer)
	shape(0, -0.15, 0.3, throat)
	shape(0.9, -0.25, 0.5, ink)
end

-- Arc : montants droits, plein cintre
local function round(d: Door, wide: number, spring: number): Layer
	return function(k, z, depth, color)
		block(d, 0, 0, z, wide - 2 * k, spring, depth, color)
		disc(d, 0, spring, z, wide - 2 * k, depth, color)
	end
end

-- Cercle entier, posé au sol
local function circle(d: Door, wide: number, low: number): Layer
	return function(k, z, depth, color)
		disc(d, 0, low + wide / 2, z, wide - 2 * k, depth, color)
	end
end

-- Fer à cheval : un passage étroit sous un grand cercle
local function keyhole(d: Door, neck: number, wide: number, center: number): Layer
	return function(k, z, depth, color)
		block(d, 0, 0, z, neck - 2 * k, center, depth, color)
		disc(d, 0, center, z, wide - 2 * k, depth, color)
	end
end

-- Ogive : montants droits, sommet en pointe
local function pointed(d: Door, wide: number, spring: number, tall: number): Layer
	return function(k, z, depth, color)
		block(d, 0, 0, z, wide - 2 * k, spring, depth, color)
		local half, high = wide / 2 - k, tall - 1.4 * k
		wedge(d, -half / 2, spring, z, half, high, depth, color, 1)
		wedge(d, half / 2, spring, z, half, high, depth, color, -1)
	end
end

-- Plus large en bas qu'en haut
local function trapezoid(d: Door, low: number, high: number, tall: number): Layer
	return function(k, z, depth, color)
		local side = (low - high) / 2
		block(d, 0, 0, z, high - 2 * k, tall - k, depth, color)
		wedge(d, -(high / 2 - k + side / 2), 0, z, side, tall - k, depth, color, 1)
		wedge(d, high / 2 - k + side / 2, 0, z, side, tall - k, depth, color, -1)
	end
end

-- Hexagone, un côté plat au sol
local function hexagon(d: Door, wide: number, flat: number, tall: number): Layer
	return function(k, z, depth, color)
		local side, half = (wide - flat) / 2 - k * 0.4, tall / 2
		local core = flat - 1.2 * k
		block(d, 0, 0, z, core, tall - k, depth, color)
		for _, x in { -1, 1 } do
			wedge(d, x * (core + side) / 2, half, z, side, half - k, depth, color, -x)
			wedge(d, x * (core + side) / 2, 0, z, side, half, depth, color, -x, true)
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Cadres

type Build = (d: Door, throat: Color, ink: Color) -> ()
local builders: { [string]: Build } = {}

-- Prairie : un terrier. Mottes de terre en couronne, toit d'herbe qui déborde, fleurs au pied
function builders.Meadow(d, throat, ink)
	local c, rng = d.C, d.Rng
	hole(throat, ink, round(d, 11, 8.5))
	ring(d, 0, 8.5, 5.1, -8, 188, 9, 2.4, 1.8, function(k)
		return {
			Tall = 2.2 + rng:NextNumber(0, 0.7),
			Depth = 1.5 + rng:NextNumber(0, 0.8),
			Color = if k % 2 == 0 then c.Earth else c.EarthLight,
		}
	end)
	for _, x in { -1, 1 } do
		block(d, x * 6.3, 0, -1.1, 2.6, 3.4, 2.2, c.Earth)
		block(d, x * 6.1, 3.4, -0.9, 2.2, 2.6, 1.8, c.EarthLight)
		block(d, x * 6.4, 6, -1, 2.5, 2.3, 2, c.Earth)
		block(d, x * 7.2, 0, -2.2, 1.7, 1.2, 1.6, c.Stone)
	end
	-- Toit d'herbe en marches, avec ses dents
	block(d, 0, 15.6, -1.7, 9.5, 1.6, 3.4, c.Grass)
	for _, x in { -1, 1 } do
		piece(d, x * 6.2, 14.5, -1.6, Vector3.new(5, 1.5, 3.2), c.Grass, -x * 32)
		piece(d, x * 8.1, 11.6, -1.4, Vector3.new(4, 1.4, 2.8), c.Grass, -x * 66)
	end
	for k, x in { -3.9, -2.2, -0.4, 1.3, 3 } do
		block(d, x, 14.6 - (k % 2) * 0.7, -3, 1.3, 1.4 + (k % 2) * 0.7, 0.7, c.GrassDark)
	end
	for k, spot in { { -7.6, -2.6 }, { 7.9, -2.4 }, { -5.9, -3 } } do
		local tall = 1.6 + k * 0.35
		block(d, spot[1], 0, spot[2], 0.3, tall, 0.3, c.Stem)
		ball(d, spot[1], tall + 0.3, spot[2], 1.1, c.Petals[k])
		ball(d, spot[1], tall + 0.3, spot[2] - 0.4, 0.5, c.Petals[k % 3 + 1])
	end
end

-- Savane : deux grandes dalles de grès penchées, un linteau, des défenses et une frange de paille
function builders.Savanna(d, throat, ink)
	local c, rng = d.C, d.Rng
	hole(throat, ink, trapezoid(d, 12, 7, 13))
	for _, x in { -1, 1 } do
		bar(d, x * 7.3, -0.4, x * 5, 13, -1.4, 2.8, 2.8, c.Rock)
		bar(d, x * 8.1, -0.4, x * 7.2, 6.5, -1.1, 1.6, 2.2, c.RockDark)
		block(d, x * 7.7, 0, -2.4, 2.6, 1.6, 2, c.RockLight)
		-- Défense plantée devant, courbe vers le haut
		bar(d, x * 8, 1, x * 8.7, 4.6, -2.7, 1.1, 1.1, c.Bone, SMOOTH)
		bar(d, x * 8.7, 4.4, x * 8.1, 7.6, -2.7, 0.85, 0.85, c.Bone, SMOOTH)
		bar(d, x * 8.1, 7.4, x * 6.9, 9.6, -2.7, 0.55, 0.55, c.Bone, SMOOTH)
	end
	piece(d, 0, 14.1, -1.7, Vector3.new(16.5, 2.6, 3.4), c.RockLight, 2.5)
	piece(d, 0.4, 16, -1.4, Vector3.new(12, 1.6, 2.8), c.Rock, -2)
	for k = -4, 4 do
		local tall = 1.5 + rng:NextNumber(0, 1.1)
		block(d, k * 1.55, 13.1 - tall, -3.1, 1.35, tall, 0.4, if k % 2 == 0 then c.Straw else c.StrawDark)
	end
	piece(d, 0, 14.2, -3.6, Vector3.new(1.7, 1.7, 0.4), c.Mark, 45, SMOOTH)
	piece(d, 0, 14.2, -3.8, Vector3.new(0.9, 0.9, 0.4), c.Bone, 45, SMOOTH)
end

-- Jungle : un creux entre deux racines tordues, feuillage au-dessus, lianes et fleurs
function builders.Jungle(d, throat, ink)
	local c, rng = d.C, d.Rng
	hole(throat, ink, function(k, z, depth, color)
		trapezoid(d, 12.5, 9.5, 9)(k, z, depth, color)
		disc(d, 0, 9, z, 9.9 - 2 * k, depth, color)
	end)
	for _, x in { -1, 1 } do
		bar(d, x * 8.6, -0.5, x * 6.9, 4.2, -1.5, 2.6, 3, c.Root)
		bar(d, x * 6.9, 3.4, x * 6.1, 9, -1.3, 2.3, 2.6, c.RootDark)
		bar(d, x * 6.1, 8.2, x * 3.6, 13.2, -1.2, 2.2, 2.4, c.Root)
		bar(d, x * 3.9, 12.6, 0, 14.6, -1.1, 2, 2.2, c.RootDark)
		bar(d, x * 8.9, 0.2, x * 8.3, 9.5, -0.7, 1, 1.4, c.RootDark)
		piece(d, x * 5.6, 14.6, -1.6, Vector3.new(6, 2.8, 3.6), c.Leaf, -x * 24)
		piece(d, x * 7.4, 12.2, -2.2, Vector3.new(3, 2, 2.4), c.LeafLight, -x * 40)
	end
	block(d, 0, 14.8, -1.9, 7.5, 2.6, 4, c.Leaf)
	block(d, 0.6, 16.9, -1.6, 5, 1.2, 3, c.LeafLight)
	for k, x in { -3.4, -1.6, 1.9, 3.6 } do
		local long = 2.6 + rng:NextNumber(0, 2.6)
		block(d, x, 14.4 - long, -2.6 - k % 2 * 0.3, 0.5, long, 0.4, c.Vine)
		piece(d, x, 14.4 - long, -2.7 - k % 2 * 0.3, Vector3.new(1.1, 1.1, 0.4), c.LeafLight, 45)
	end
	for _, spot in { { -5.2, 13.4 }, { 5.8, 15.4 } } do
		for k = 0, 1 do
			piece(d, spot[1], spot[2], -3.7, Vector3.new(2, 0.9, 0.5), c.Flower, k * 90, SMOOTH)
		end
		ball(d, spot[1], spot[2], -3.9, 0.9, c.Heart)
	end
end

-- Désert : fer à cheval à claveaux de deux couleurs, bulbe doré, carreaux bleus
function builders.Desert(d, throat, ink)
	local c = d.C
	hole(throat, ink, keyhole(d, 8, 11, 9.3))
	ring(d, 0, 9.3, 5.2, -38, 218, 13, 2, 1.8, function(k)
		return { Color = if k % 2 == 0 then c.Band else c.Stone, Depth = if k == 7 then 2.4 else nil }
	end)
	for _, x in { -1, 1 } do
		block(d, x * 5.9, 0, -1.4, 4, 1.5, 2.8, c.Base)
		block(d, x * 5.6, 1.5, -1, 3, 3.2, 2, c.Stone)
		block(d, x * 5.7, 4.7, -1.2, 3.4, 0.8, 2.4, c.Band)
		piece(d, x * 5.6, 3.1, -2.1, Vector3.new(1.3, 1.3, 0.3), c.Tile, 45, SMOOTH)
		-- Tourelle fine de chaque côté
		block(d, x * 8.1, 0, -0.9, 1.5, 12.2, 1.8, c.Base)
		block(d, x * 8.1, 12.2, -1, 2.2, 0.7, 2.2, c.Stone)
		ball(d, x * 8.1, 13.9, -1, 2.1, c.Gold)
		spike(d, x * 8.1, 14.6, -1, 0.7, 1.6, 0.6, c.Gold)
	end
	block(d, 0, 16.2, -1.2, 4.6, 0.8, 2.4, c.Base)
	ball(d, 0, 18.3, -1.2, 3.4, c.Gold)
	spike(d, 0, 19.6, -1.2, 1, 2.2, 0.8, c.Gold)
	piece(d, 0, 15.4, -2.6, Vector3.new(1.4, 1.4, 0.4), c.Pink, 45, SMOOTH)
end

-- Toundra : un igloo. Deux couronnes de blocs de glace, neige par-dessus, glaçons dans l'ouverture
function builders.Tundra(d, throat, ink)
	local c, rng = d.C, d.Rng
	hole(throat, ink, round(d, 11, 7.5))
	local tones = { c.Ice, c.IceLight, c.IceDark }
	local function wall(z: number, radius: number, tall: number, depth: number, count: number, shift: number)
		ring(d, 0, 7.5, radius, 0, 180, count, tall, depth, function(k)
			return { Color = tones[(k + shift) % 3 + 1], Depth = depth + rng:NextNumber(-0.15, 0.15) }
		end)
		for _, x in { -1, 1 } do
			for row = 0, 2 do
				block(d, x * (radius + tall / 2), row * 2.5, z, tall, 2.44, depth, tones[(row + shift) % 3 + 1])
			end
		end
	end
	wall(-0.8, 6.9, 2, 1.6, 9, 1)
	wall(-1.5, 5.1, 2, 3, 7, 0)
	-- Neige posée sur la couronne
	for _, spot in { { 0, 16.7, 8.4, 0 }, { -6.2, 14.6, 5.4, 38 }, { 6.2, 14.6, 5.4, -38 } } do
		piece(d, spot[1], spot[2], -1.4, Vector3.new(spot[3], 1.4, 3.2), c.Snow, spot[4])
	end
	for _, x in { -1, 1 } do
		block(d, x * 8, 0, -2, 3, 1.3, 3.4, c.Snow)
		block(d, x * 7.6, 1.3, -1.6, 1.8, 0.8, 2.2, c.Snow)
	end
	for k, x in { -3.4, -1.9, -0.3, 1.4, 3.1 } do
		local long = 1.4 + (k * 7 % 4) * 0.55
		local top = 7.5 + math.sqrt(5.3 ^ 2 - x ^ 2)
		spike(d, x, top - long, -1.7, 1, long, 0.7, if k % 2 == 0 then c.IceLight else c.IceDark, true)
	end
end

-- Marais : une cabane de travers. Planches tordues, toit de chaume moussu, lanterne et champignons
function builders.Swamp(d, throat, ink)
	local c = d.C
	hole(throat, ink, pointed(d, 10.5, 8, 5.6))
	bar(d, -6.7, -0.4, -5.7, 9.4, -1.1, 2, 2.2, c.Wood)
	bar(d, 6.1, -0.4, 6.6, 9.6, -1.1, 2.2, 2.2, c.WoodDark)
	bar(d, -8.1, -0.4, -7.6, 6.6, -0.7, 1.2, 1.4, c.WoodDark)
	bar(d, 8, -0.4, 8.4, 5.4, -0.7, 1.2, 1.4, c.Wood)
	-- Toit : deux pans qui se croisent au sommet, mousse dessus, herbes qui pendent
	bar(d, -9, 7.6, 1.2, 16.6, -1.7, 1.7, 3.4, c.Wood)
	bar(d, 9, 8.2, -1.2, 16.2, -1.5, 1.7, 3, c.WoodDark)
	bar(d, -8.4, 9.4, 0.2, 17, -1.7, 1, 3.6, c.Moss)
	bar(d, 8.6, 9.8, 0.4, 16.4, -1.5, 1, 3.2, c.Moss)
	for k, x in { -7.6, -5.6, -3.5, 4.2, 6.2, 8 } do
		local long = 1.6 + k % 3 * 0.8
		block(d, x, 15.2 - math.abs(x) * 0.88 - long, -3.3, 0.6, long, 0.35, c.Willow)
	end
	piece(d, 0, 9.4, -1.4, Vector3.new(12.6, 1.1, 1.2), c.WoodDark, -4)
	-- Lanterne à la poutre, champignons au pied
	block(d, 3.1, 7.9, -2.1, 0.2, 1.4, 0.2, c.Iron)
	block(d, 3.1, 7.6, -2.1, 1.5, 0.3, 1.5, c.Iron)
	piece(d, 3.1, 6.9, -2.1, Vector3.new(1.1, 1.4, 1.1), c.Glow, 0, GLOW)
	block(d, 3.1, 5.9, -2.1, 1.4, 0.3, 1.4, c.Iron)
	for _, spot in { { -7.7, 2.2, 2.6 }, { -6.2, 1.2, 1.7 }, { 8, 1.7, 2.2 } } do
		block(d, spot[1], 0, -2.7, spot[3] * 0.35, spot[2], spot[3] * 0.35, c.Dot)
		block(d, spot[1], spot[2], -2.7, spot[3], 0.7, spot[3], c.Cap)
		block(d, spot[1], spot[2] + 0.7, -2.7, spot[3] * 0.6, 0.5, spot[3] * 0.6, c.Cap)
		block(d, spot[1] + spot[3] * 0.2, spot[2] + 0.25, -2.75 - spot[3] / 2, 0.45, 0.35, 0.1, c.Dot)
	end
end

-- Récif : un coquillage ouvert en éventail, perle au sommet, coraux et algues
function builders.Reef(d, throat, ink)
	local c = d.C
	hole(throat, ink, circle(d, 12, -0.6))
	-- Côtes de l'éventail, de plus en plus longues vers le haut
	for k = 0, 8 do
		local angle = -18 + k * 27
		local a = math.rad(angle)
		local long = 3.6 + 3.4 * math.sin(math.rad(k / 8 * 180))
		local from, to = 5.6, 5.6 + long
		local tone = if k % 2 == 0 then c.ShellPink else c.Shell
		bar(
			d,
			math.cos(a) * from,
			5.4 + math.sin(a) * from,
			math.cos(a) * to,
			5.4 + math.sin(a) * to,
			-0.9,
			3.1,
			1.8,
			tone
		)
		ball(d, math.cos(a) * to, 5.4 + math.sin(a) * to, -0.9, 3.1, tone)
	end
	ring(d, 0, 5.4, 5.3, -20, 200, 14, 1.3, 2.4, function(k)
		return { Color = if k % 2 == 0 then c.ShellDark else c.Shell }
	end)
	ball(d, 0, 12.1, -2.7, 2.2, c.Pearl)
	for _, x in { -1, 1 } do
		local tone = if x < 0 then c.Coral else c.Purple
		block(d, x * 6.7, 0, -2, 4, 1.2, 3, c.Sand)
		block(d, x * 7.2, 1, -2.4, 1, 5.4, 1, tone)
		bar(d, x * 7.2, 3, x * 8.7, 4.4, -2.4, 0.8, 0.8, tone)
		block(d, x * 8.7, 4.2, -2.4, 0.8, 2, 0.8, tone)
		bar(d, x * 7.2, 4.4, x * 5.9, 5.6, -2.4, 0.7, 0.7, tone)
		block(d, x * 5.9, 5.4, -2.4, 0.7, 1.6, 0.7, tone)
		for k = 0, 3 do
			block(d, x * (5.2 + k % 2 * 0.5), 1 + k * 1.1, -3.1, 0.7, 1.15, 0.4, c.Kelp)
		end
	end
end

-- Volcan : une faille. Orgues de basalte en escalier, lave qui brille dans les fissures
function builders.Volcano(d, _throat, ink)
	local c = d.C
	local wide, foot, tall = 5.5, 3, 11.4
	hole(c.Lava, ink, pointed(d, wide * 2, foot, tall))
	-- Bord de la faille à cette distance du milieu
	local function crack(x: number): number
		return if x >= wide then 0 else foot + (1 - x / wide) * tall
	end
	local columns = {
		{ X = 8.3, Top = 5.4, Depth = 2.6, Color = c.Basalt },
		{ X = 6.5, Top = 9.6, Depth = 2.2, Color = c.BasaltLight },
		{ X = 4.7, Top = 13.4, Depth = 2.7, Color = c.Basalt },
		{ X = 2.9, Top = 17, Depth = 2.2, Color = c.BasaltLight },
	}
	for _, x in { -1, 1 } do
		for k, column in columns do
			local low = crack(column.X)
			local top = column.Top + (if x > 0 then 1.1 - k * 0.5 else 0)
			block(d, x * column.X, low, -column.Depth / 2, 1.75, top - low, column.Depth, column.Color)
			block(d, x * column.X, top, -column.Depth / 2, 1.4, 0.3, column.Depth - 0.4, c.BasaltDark)
		end
		bar(d, x * 5.9, 2.4, x * 0.5, 14, -1.2, 1.1, 2.6, c.BasaltDark)
		bar(d, x * 5.2, 2.7, x * 0.3, 13.2, -1.3, 0.3, 2.9, c.Lava, GLOW)
		-- Fissure en éclair sur les orgues
		bar(d, x * 8, 0.6, x * 6.6, 3.8, -2.7, 0.35, 0.3, c.Lava, GLOW)
		bar(d, x * 6.6, 3.8, x * 7, 6.6, -2.5, 0.35, 0.5, c.Hot, GLOW)
		block(d, x * 7.6, 0, -3.1, 2.4, 1.3, 1.6, c.BasaltDark)
	end
	-- Petit cratère au sommet, la lave en déborde
	block(d, 0, 13.6, -1.4, 4, 3.6, 2.8, c.Basalt)
	block(d, 0, 17.2, -1.4, 2.8, 1.4, 2.4, c.BasaltDark)
	piece(d, 0, 18.7, -1.4, Vector3.new(2, 0.3, 1.8), c.Hot, 0, GLOW)
	piece(d, -0.6, 17, -2.9, Vector3.new(0.7, 3.4, 0.3), c.Lava, 0, GLOW)
	piece(d, 0.5, 17.6, -2.9, Vector3.new(0.6, 2.2, 0.3), c.Hot, 0, GLOW)
	piece(d, 0, 0.12, -1.6, Vector3.new(8.4, 0.24, 2.6), c.Lava, 0, GLOW)
end

-- Ruines antiques : colonnes et fronton, un coin tombé, lierre et médaillon de jade
function builders.AncientRuins(d, throat, ink)
	local c, rng = d.C, d.Rng
	hole(throat, ink, trapezoid(d, 10.5, 7.5, 12.4))
	for _, x in { -1, 1 } do
		block(d, x * 6.9, 0, -1.7, 3.6, 1.1, 3.4, c.Slab)
		for k = 0, 3 do
			local tone = if k % 2 == 0 then c.Stone else c.StoneDark
			local shift = rng:NextNumber(-0.15, 0.15)
			block(d, x * 6.9 + shift, 1.1 + k * 2.7, -1.6, 2.5, 2.66, 2.5, tone)
			block(d, x * 6.9 + shift, 1.1 + k * 2.7, -2.95, 0.5, 2.66, 0.2, c.Slab)
		end
		block(d, x * 6.9, 11.9, -1.7, 3.5, 0.9, 3.3, c.StoneDark)
	end
	block(d, 0, 12.8, -1.7, 18, 1.5, 3.4, c.Stone)
	-- Fronton : le coin droit s'est cassé
	wedge(d, -4.4, 14.3, -1.5, 8.8, 4.2, 3, c.Stone, 1)
	wedge(d, 3.1, 14.3 + 4.2 * 0.295, -1.5, 6.2, 4.2 * 0.705, 3, c.Stone, -1)
	block(d, 3.1, 14.3, -1.5, 6.2, 4.2 * 0.295, 3, c.Stone)
	disc(d, 0, 15.6, -3.1, 2.6, 0.4, c.Gold)
	disc(d, 0, 15.6, -3.25, 1.8, 0.4, c.Jade)
	piece(d, 8.1, 1.2, -4, Vector3.new(2.2, 1.5, 1.6), c.Stone, 22)
	-- Lierre : il descend du linteau et grimpe à gauche
	for k, spot in
		{ { -8, 12.4 }, { -7.8, 10.6 }, { -6.6, 9.4 }, { -7.9, 7.8 }, { -5.6, 12.2 }, { 3.6, 12 }, { 4.4, 10.8 } }
	do
		local size = 1.1 + k % 3 * 0.35
		piece(d, spot[1], spot[2], -3.35, Vector3.new(size, size, 0.4), c.Ivy, 45 * (k % 2))
	end
end

-- Pics célestes : un trou dans les nuages, arc-en-ciel au-dessus, étoile dorée
function builders.SkyPeaks(d, throat, ink)
	local c, rng = d.C, d.Rng
	hole(throat, ink, round(d, 11, 7.5))
	for k, color in c.Bow do
		local radius = 5.4 + (#c.Bow - k) * 0.62
		ring(d, 0, 7.5, radius, 0, 180, 11, 0.66, 1.3, function()
			return { Color = color }
		end)
	end
	-- Nuages au pied, et quelques-uns accrochés à l'arc
	for _, x in { -1, 1 } do
		for k, puff in
			{ { 6.4, 1.4, 4.4 }, { 8, 2.6, 3.8 }, { 7.2, 4.6, 4 }, { 5.6, 3.6, 3 }, { 8.2, 6.4, 3 }, { 6.8, 7.2, 3.2 } }
		do
			local tone = if k % 2 == 0 then c.CloudShade else c.Cloud
			ball(d, x * puff[1], puff[2], -1.2 - rng:NextNumber(0, 0.8), puff[3], tone)
		end
	end
	for _, puff in { { -2.4, 16.4, 2.8 }, { 0, 17, 3.6 }, { 2.4, 16.3, 3 } } do
		ball(d, puff[1], puff[2], -1.4, puff[3], c.Cloud)
	end
	for k = 0, 1 do
		piece(d, 0, 17.1, -3.2, Vector3.new(1.9, 1.9, 0.4), c.Gold, k * 45, SMOOTH)
	end
end

-- Royaume d'ombre : ogive de crypte, griffes qui se referment, crâne et lueur
function builders.ShadowRealm(d, _throat, ink)
	local c = d.C
	hole(c.Glow, ink, pointed(d, 10.4, 7.6, 7.4))
	for _, x in { -1, 1 } do
		for row = 0, 2 do
			block(d, x * 6.3, row * 2.6, -1.2, 2.7, 2.54, 2.4, if row % 2 == 0 then c.Stone else c.StoneDark)
		end
		bar(d, x * 6.3, 7, x * 0.6, 15.6, -1.2, 2.2, 2.4, c.Stone)
		-- Griffes : trois sur chaque montant, tournées vers le passage
		for k, claw in { { 8.1, 2.4, 9 }, { 8.4, 7.4, 13.4 } } do
			bar(d, x * claw[1], claw[2], x * (claw[1] + 0.5), claw[3], -1.6 - k * 0.3, 1.2, 1.2, c.Thorn)
			bar(
				d,
				x * (claw[1] + 0.5),
				claw[3] - 0.3,
				x * (claw[1] - 1.1),
				claw[3] + 2.6,
				-1.6 - k * 0.3,
				0.8,
				0.8,
				c.Thorn
			)
			bar(
				d,
				x * (claw[1] - 1.1),
				claw[3] + 2.4,
				x * (claw[1] - 2.6),
				claw[3] + 3.6,
				-1.6 - k * 0.3,
				0.45,
				0.5,
				c.Violet,
				GLOW
			)
		end
		piece(d, x * 6.3, 4.4, -2.55, Vector3.new(1.1, 1.1, 0.3), c.Glow, 45, GLOW)
		block(d, x * 7.2, 0, -2.4, 3.2, 1.2, 2.6, c.StoneDark)
	end
	-- Crâne à la clé
	block(d, 0, 15.4, -1.8, 3.4, 2.6, 2.6, c.White)
	block(d, 0, 14.4, -1.8, 2.2, 1.1, 2.2, c.White)
	for _, x in { -1, 1 } do
		piece(d, x * 0.8, 16.4, -3.15, Vector3.new(0.9, 1, 0.2), c.Violet, 0, GLOW)
		spike(d, x * 1.3, 17.8, -1.8, 1, 2.4, 0.9, c.Thorn)
	end
end

-- Cosmos : le sas rond d'une station. Anneau de métal, lumières, boulons, antenne à étoile
function builders.Cosmos(d, _throat, ink)
	local c = d.C
	hole(c.Night, ink, circle(d, 13, -0.8))
	ring(d, 0, 5.7, 6.1, -50, 230, 14, 2, 2, function(k)
		return { Color = if k % 2 == 0 then c.Metal else c.Night, Depth = if k % 2 == 0 then 2.4 else 1.8 }
	end)
	ring(d, 0, 5.7, 5.6, -50, 230, 20, 0.6, 2.6, function()
		return { Color = c.Glow, Glow = true }
	end)
	for k = 0, 6 do
		local a = math.rad(-30 + k * 40)
		disc(d, math.cos(a) * 7.1, 5.7 + math.sin(a) * 7.1, -2.5, 0.8, 0.4, c.MetalDark)
	end
	for _, x in { -1, 1 } do
		block(d, x * 7, 0, -1.6, 3.4, 2, 3.2, c.MetalDark)
		block(d, x * 7, 2, -1.4, 2.6, 0.7, 2.6, c.Orange)
		piece(d, x * 7, 1, -3.25, Vector3.new(1.8, 0.6, 0.2), c.Glow, 0, GLOW)
	end
	block(d, 0, 13.6, -1.4, 3.6, 1.6, 2.8, c.MetalDark)
	block(d, 0, 15.2, -1.4, 0.5, 2.4, 0.5, c.Metal)
	for k = 0, 1 do
		piece(d, 0, 18.1, -1.4, Vector3.new(1.4, 1.4, 0.5), c.Star, k * 45, GLOW)
	end
	block(d, 0, 0, -1.4, 7, 0.3, 2.8, c.Metal)
end

-- Château : porte fortifiée en ogive, herse levée, deux tourelles à toit bleu, bannières
function builders.Castle(d, throat, ink)
	local c, rng = d.C, d.Rng
	hole(throat, ink, pointed(d, 9.6, 8, 5.4))
	local tones = { c.Stone, c.StoneLight, c.StoneDark }
	for _, x in { -1, 1 } do
		for row = 0, 5 do
			local grow = if row % 2 == 0 then 0.3 else 0
			block(d, x * 7.1, row * 2.3, -1.4, 3.5 + grow, 2.26, 2.8 + grow, tones[rng:NextInteger(1, 3)])
		end
		block(d, x * 7.1, 13.8, -1.6, 4.4, 0.8, 3.6, c.StoneDark)
		for k = 0, 2 do
			local wide = 4 - k * 1.2
			block(
				d,
				x * 7.1,
				14.6 + k * 1.3,
				-1.5,
				wide,
				1.3,
				math.min(wide, 3),
				if k % 2 == 0 then c.Roof else c.RoofDark
			)
		end
		block(d, x * 7.1, 18.5, -1.5, 0.35, 1.7, 0.35, c.Gold)
		block(d, x * 7.1, 5.4, -3.2, 2, 4.8, 0.25, c.Banner)
		spike(d, x * 7.1, 4.3, -3.2, 2, 1.1, 0.25, c.Banner, true)
		piece(d, x * 7.1, 8, -3.4, Vector3.new(0.9, 0.9, 0.2), c.Gold, 45, SMOOTH)
		-- Arc de l'ogive
		bar(d, x * 5.2, 7.8, x * 0.3, 13.9, -1.1, 1.1, 2.2, c.StoneLight)
	end
	block(d, 0, 13.4, -1.2, 10.4, 1.7, 2.4, c.Stone)
	for k = -2, 2 do
		block(d, k * 2.1, 15.1, -1.2, 1.2, 1.2, 2.4, c.StoneLight)
	end
	-- Herse levée : on ne voit que ses pointes
	for k = -1, 1 do
		block(d, k * 2, 10.2, -0.9, 0.5, 2.6, 0.5, c.Iron)
		spike(d, k * 2, 9.2, -0.9, 0.9, 1.1, 0.5, c.Iron, true)
	end
	block(d, 0, 10.9, -1, 6.4, 0.5, 0.5, c.Iron)
end

-- Japon féodal : une porte de lune derrière un grand portique rouge, corde tressée et lanternes
function builders.FeudalJapan(d, throat, ink)
	local c = d.C
	hole(throat, ink, circle(d, 11.4, -0.4))
	ring(d, 0, 5.3, 5.3, -40, 220, 16, 1, 1, function(k)
		return { Color = if k % 2 == 0 then c.Stone else c.RoofLight }
	end)
	for _, x in { -1, 1 } do
		block(d, x * 7.4, 0, -2.2, 2.8, 1.3, 2.8, c.Stone)
		bar(d, x * 7.5, 1, x * 6.9, 15, -2.2, 1.7, 1.7, c.Red)
		block(d, x * 7.4, 1.3, -2.2, 2.1, 1, 2.1, c.Roof)
		-- Toit aux bouts relevés
		piece(d, x * 8, 16.2, -2.2, Vector3.new(4.2, 1.3, 2.8), c.Red, x * 14)
		piece(d, x * 8.2, 17.4, -2.2, Vector3.new(4.6, 0.9, 3.4), c.Roof, x * 14)
		-- Lanterne de papier
		block(d, x * 4.4, 11.1, -2.6, 0.2, 1.3, 0.2, c.Roof)
		piece(d, x * 4.4, 10, -2.6, Vector3.new(1.4, 1.9, 1.4), c.Paper, 0, GLOW)
		block(d, x * 4.4, 10.9, -2.6, 1.6, 0.3, 1.6, c.RedDark)
		block(d, x * 4.4, 8.8, -2.6, 1.6, 0.3, 1.6, c.RedDark)
	end
	block(d, 0, 15.2, -2.2, 12.8, 1.3, 2.8, c.Red)
	block(d, 0, 16.5, -2.2, 12.6, 0.9, 3.4, c.Roof)
	block(d, 0, 12.4, -2.2, 16.6, 1.2, 1.4, c.RedDark)
	block(d, 0, 13.4, -2.3, 2.2, 2, 1, c.Roof)
	block(d, 0, 13.7, -2.9, 1.5, 1.4, 0.3, c.Gold)
	-- Corde qui pend en trois brins, papiers en zigzag
	bar(d, -6.6, 12.2, -2.4, 11.4, -3, 0.8, 0.8, c.Rope)
	bar(d, -2.6, 11.4, 2.6, 11.4, -3, 1, 1, c.Rope)
	bar(d, 2.4, 11.4, 6.6, 12.2, -3, 0.8, 0.8, c.Rope)
	for _, x in { -1.6, 1.6 } do
		block(d, x, 10.2, -3.1, 0.7, 1, 0.15, c.Paper)
		block(d, x + 0.35, 9.4, -3.1, 0.7, 0.9, 0.15, c.Paper)
	end
end

-- Repaire des pirates : le fond d'un tonneau crevé, barre de gouverne, sabres croisés, lanternes
function builders.PirateCove(d, throat, ink)
	local c = d.C
	hole(throat, ink, round(d, 10.8, 7.4))
	local tones = { c.Wood, c.WoodDark, c.WoodLight }
	ring(d, 0, 7.4, 5.1, 0, 180, 9, 2.5, 1.9, function(k)
		return { Color = tones[k % 3 + 1], Tall = 2.3 + k % 2 * 0.5 }
	end)
	for _, x in { -1, 1 } do
		for k = 0, 2 do
			block(
				d,
				x * (5.6 + k * 1.15),
				0,
				-0.9,
				1.1,
				7.6 - k * 0.6,
				1.8,
				tones[(k + (if x > 0 then 1 else 0)) % 3 + 1]
			)
		end
		-- Cerclage de fer et cordage
		piece(d, x * 6.7, 2.2, -1.95, Vector3.new(3.6, 0.7, 0.3), c.Iron)
		piece(d, x * 6.7, 5.4, -2, Vector3.new(3.7, 0.9, 0.5), c.Rope, x * 6)
		-- Sabres croisés au-dessus
		bar(d, x * 4.6, 12.4, -x * 3.6, 19, -2.6, 0.7, 0.35, "#D8DEE9", SMOOTH)
		piece(d, x * 4.2, 12.7, -2.6, Vector3.new(0.5, 2.2, 0.8), c.Gold, x * -39, SMOOTH)
		bar(d, x * 5.6, 11.6, x * 4.4, 12.6, -2.6, 0.8, 0.7, c.Red)
		-- Lanterne sur un bras
		block(d, x * 8.2, 8.2, -1.8, 0.5, 0.5, 3, c.WoodDark)
		block(d, x * 8.2, 7.5, -3, 1.3, 0.3, 1.3, c.Iron)
		piece(d, x * 8.2, 6.8, -3, Vector3.new(1, 1.4, 1), c.Glow, 0, GLOW)
		block(d, x * 8.2, 5.8, -3, 1.3, 0.3, 1.3, c.Iron)
	end
	-- Crâne au milieu
	block(d, 0, 14.7, -2.8, 3, 2.3, 1.6, c.Bone)
	block(d, 0, 13.6, -2.8, 2, 1.2, 1.4, c.Bone)
	block(d, 0, 16.4, -2.7, 3.5, 0.9, 1.9, c.Red)
	for _, x in { -1, 1 } do
		piece(d, x * 0.75, 15.5, -3.65, Vector3.new(0.85, 0.9, 0.2), c.Iron, 0, SMOOTH)
		block(d, x * 0.45, 13.6, -3.55, 0.2, 0.7, 0.15, c.Iron)
	end
end

-- Royaume des bonbons : un donut géant à moitié sorti du sol, vermicelles, sucres d'orge
function builders.CandyKingdom(d, throat, ink)
	local c, rng = d.C, d.Rng
	hole(throat, ink, circle(d, 11.6, -0.8))
	ring(d, 0, 5, 5.4, -36, 216, 14, 3.4, 1.8, function()
		return { Color = c.Dough }
	end)
	ring(d, 0, 5, 5.7, -30, 210, 14, 2.6, 2.6, function(k)
		return { Color = if k % 4 == 0 then c.IcingLight else c.Icing, Tall = 2.3 + k % 3 * 0.4 }
	end)
	for k = 0, 17 do
		local a = math.rad(-22 + k * 13.2)
		local radius = 6.4 + (k * 5 % 4) * 0.45
		piece(
			d,
			math.cos(a) * radius,
			5 + math.sin(a) * radius,
			-2.7,
			Vector3.new(0.9, 0.35, 0.3),
			c.Dots[k % #c.Dots + 1],
			rng:NextNumber(0, 180),
			SMOOTH
		)
	end
	for _, x in { -1, 1 } do
		-- Sucre d'orge : tranches rouges et blanches, crosse vers le passage
		for k = 0, 5 do
			block(d, x * 8.5, k * 1.4, -3, 1.2, 1.4, 1.2, if k % 2 == 0 then c.Red else c.White)
		end
		for k = 0, 3 do
			local a0, a1 = math.rad(k * 45), math.rad((k + 1) * 45)
			bar(
				d,
				x * (7.2 + 1.3 * math.cos(a0)),
				8.4 + 1.5 * math.sin(a0),
				x * (7.2 + 1.3 * math.cos(a1)),
				8.4 + 1.5 * math.sin(a1),
				-3,
				1.1,
				1.1,
				if k % 2 == 0 then c.Red else c.White
			)
		end
		ball(d, x * 6.4, 0.9, -3.6, 2.4, if x < 0 then c.Mint else c.Dots[2])
	end
	-- Cerise et chantilly au sommet
	block(d, 0, 13.3, -1.5, 4.4, 1, 3, c.White)
	block(d, 0, 14.3, -1.5, 3, 0.9, 2.4, c.White)
	ball(d, 0, 16.2, -1.5, 2.4, c.Red)
	bar(d, 0.2, 17.2, 1, 18.7, -1.5, 0.3, 0.3, c.Dough)
end

-- Vallée des dinosaures : la gueule ouverte d'un crâne géant
function builders.DinoValley(d, throat, ink)
	local c = d.C
	hole(throat, ink, trapezoid(d, 12.4, 9.6, 11))
	-- Mâchoire du bas, sur les côtés du passage
	for _, x in { -1, 1 } do
		bar(d, x * 7.4, -0.2, x * 6.4, 11.4, -1.3, 2.4, 2.6, c.Bone)
		block(d, x * 7.6, 0, -2, 3, 2.2, 3.4, c.BoneDark)
		spike(d, x * 5.2, 0, -2.6, 1.5, 2.6, 1.1, c.Bone)
		for k = 0, 2 do
			spike(
				d,
				x * (1.5 + k * 1.75),
				8.1 + (if k == 2 then -0.6 else 0),
				-2.9,
				1.5,
				2.6 + (if k == 2 then 0.6 else 0),
				1,
				c.Bone,
				true
			)
		end
		-- Orbite et œil d'ambre
		disc(d, x * 4.4, 15, -3.6, 3.2, 0.6, c.Dark)
		piece(d, x * 4.2, 15, -3.95, Vector3.new(1.1, 1.5, 0.3), c.Eye, x * -18, GLOW)
		bar(d, x * 1.8, 16.2, x * 6.8, 17.8, -3.2, 1.2, 1.6, c.BoneDark)
		-- Corne
		bar(d, x * 7, 16.4, x * 8.6, 18.2, -2, 1.7, 1.7, c.BoneDark)
		bar(d, x * 8.5, 17.9, x * 8.7, 20.4, -2, 1.1, 1.1, c.Bone)
		-- Fougères au pied
		for k = -1, 1 do
			local tone = if k == 0 then c.FernLight else c.Fern
			bar(d, x * 7.8, 0.3, x * (7.8 + k * 1.5), 3.2 - math.abs(k), -4 + k * 0.2, 0.8, 0.35, tone)
		end
	end
	block(d, 0, 10.6, -1.6, 14.4, 2.4, 3.2, c.BoneDark)
	block(d, 0, 12.8, -1.7, 13.6, 4.4, 3.4, c.Bone)
	block(d, 0, 17, -1.4, 9.6, 1.4, 2.8, c.Bone)
	for _, x in { -1, 1 } do
		piece(d, x * 0.8, 12.6, -3.5, Vector3.new(0.7, 1.2, 0.3), c.Dark, x * 20, SMOOTH)
	end
end

-- Ville néon : un sas hexagonal cerné de tubes, chevrons qui montent
function builders.NeonCity(d, _throat, ink)
	local c = d.C
	hole(c.WallDark, ink, hexagon(d, 12, 6.6, 13.4))
	local function frame(grow: number, z: number, wide: number, depth: number, color: Color, glow: boolean)
		local top, low, half, flat = 13.4 + grow, 0.2, 6 + grow, 3.3 + grow * 0.5
		local more = if glow then GLOW else nil
		for _, x in { -1, 1 } do
			bar(d, x * flat, low, x * half, 6.7, z, wide, depth, color, more)
			bar(d, x * half, 6.7, x * flat, top, z, wide, depth, color, more)
			if not glow then
				disc(d, x * half, 6.7, z, wide, depth, color)
				disc(d, x * flat, top, z, wide, depth, color)
			end
		end
		bar(d, -flat, top, flat, top, z, wide, depth, color, more)
	end
	frame(1, -0.9, 2.2, 1.8, c.Wall, false)
	frame(0.1, -1.1, 0.45, 2.2, c.Cyan, true)
	frame(1.9, -1.1, 0.4, 2, c.Magenta, true)
	for _, x in { -1, 1 } do
		block(d, x * 7.4, 0, -1.4, 2.6, 3, 2.8, c.WallDark)
		block(d, x * 7.4, 3, -1.4, 2, 0.4, 2.2, c.Chrome)
		piece(d, x * 7.4, 1.6, -2.9, Vector3.new(1.6, 0.4, 0.2), c.Magenta, 0, GLOW)
	end
	-- Enseigne : trois chevrons
	block(d, 0, 15.6, -1.2, 7, 2.9, 2.2, c.WallDark)
	block(d, 0, 18.5, -1.2, 7.6, 0.4, 2.6, c.Chrome)
	for k = -1, 1 do
		local tone = if k == 0 then c.Yellow else c.Cyan
		bar(d, k * 2 - 0.7, 16.3, k * 2, 17.6, -2.4, 0.4, 0.3, tone, GLOW)
		bar(d, k * 2 + 0.7, 16.3, k * 2, 17.6, -2.4, 0.4, 0.3, tone, GLOW)
	end
end

-- Enfer : la gueule d'un démon de brique, cornes, crocs, yeux en feu
function builders.Inferno(d, _throat, ink)
	local c = d.C
	hole(c.Flame, ink, function(k, z, depth, color)
		block(d, 0, 0, z, 11 - 2 * k, 8 - k * 0.4, depth, color)
		wedge(d, -2.9, 7.6, z, 5.8 - 2 * k, 3.6 - k, depth, color, 1)
		wedge(d, 2.9, 7.6, z, 5.8 - 2 * k, 3.6 - k, depth, color, -1)
	end)
	local tones = { c.Brick, c.BrickDark, c.BrickLight }
	for _, x in { -1, 1 } do
		for row = 0, 3 do
			block(
				d,
				x * (6.8 + row % 2 * 0.3),
				row * 2.4,
				-1.4,
				3,
				2.34,
				2.8,
				tones[(row + (if x > 0 then 1 else 0)) % 3 + 1]
			)
		end
		bar(d, x * 6.6, 8.4, x * 0.4, 12.8, -1.5, 2.4, 3, c.Brick)
		-- Crocs : deux grands au bord, trois petits
		spike(d, x * 4.6, 6, -2.5, 1.8, 3.4, 1.1, c.Bone, true)
		spike(d, x * 2.6, 8.4, -2.5, 1.3, 2, 1, c.Bone, true)
		spike(d, x * 5.3, 0, -2.5, 1.5, 2.2, 1.1, c.Bone)
		-- Œil en biais sous le sourcil
		piece(d, x * 3.3, 13.6, -3.3, Vector3.new(2.8, 1.3, 0.4), c.Hot, x * 20, GLOW)
		piece(d, x * 3, 13.5, -3.5, Vector3.new(0.6, 1.3, 0.3), c.HornDark, x * 20, SMOOTH)
		bar(d, x * 1.1, 13.8, x * 6, 15.8, -2.9, 1.2, 1.6, c.BrickDark)
		-- Corne en trois morceaux
		bar(d, x * 5.6, 14.8, x * 8.2, 16, -1.6, 2.2, 2.2, c.Horn)
		bar(d, x * 7.9, 15.4, x * 9, 18.4, -1.6, 1.6, 1.6, c.HornDark)
		bar(d, x * 9, 18, x * 8, 20.6, -1.6, 0.9, 0.9, c.Horn)
	end
	spike(d, 0, 9.6, -2.5, 1.2, 1.8, 1, c.Bone, true)
	block(d, 0, 11.6, -1.5, 9, 4.6, 3, c.Brick)
	block(d, 0, 16, -1.3, 6, 1.1, 2.6, c.BrickDark)
	piece(d, 0, 0.12, -1.6, Vector3.new(8.8, 0.24, 2.6), c.Flame, 0, GLOW)
	for k = -1, 1 do
		spike(d, k * 1.5, 17, -1.3, 1.5, 2.2 - math.abs(k) * 0.7, 0.9, if k == 0 then c.Hot else c.Flame, false, true)
	end
end

-- Paradis : arc de marbre et d'or, deux ailes déployées, auréole au sommet
function builders.Paradise(d, _throat, ink)
	local c = d.C
	hole(c.GoldLight, ink, round(d, 10.6, 8))
	ring(d, 0, 8, 5, 0, 180, 11, 1.7, 2, function(k)
		return { Color = if k % 2 == 0 then c.MarbleDark else c.Marble, Depth = if k == 6 then 2.8 else nil }
	end)
	ring(d, 0, 8, 4.8, 0, 180, 13, 0.5, 2.5, function()
		return { Color = c.Gold }
	end)
	for _, x in { -1, 1 } do
		block(d, x * 6, 0, -1.4, 2.9, 1.1, 2.8, c.MarbleDark)
		block(d, x * 6, 1.1, -1.4, 2.4, 0.5, 2.4, c.Gold)
		block(d, x * 6, 1.6, -1.4, 1.8, 5.2, 1.9, c.Marble)
		block(d, x * 6, 6.8, -1.4, 2.4, 0.5, 2.4, c.Gold)
		block(d, x * 6, 7.3, -1.4, 2.8, 0.9, 2.7, c.Marble)
		-- Aile : quatre plumes en éventail, de la plus courte à la plus longue
		for k = 0, 4 do
			local a = math.rad(4 + k * 17)
			local long = 3.4 + k * 0.75
			local fx, fy = 5.6 - k * 0.25, 8.8 + k * 0.95
			local tx, ty = math.min(fx + math.cos(a) * long, 9.6), fy + math.sin(a) * long
			local tone = if k % 2 == 0 then c.Marble else c.GoldLight
			bar(d, x * fx, fy, x * tx, ty, -1 - k * 0.22, 1.5, 0.7, tone)
			ball(d, x * tx, ty, -1 - k * 0.22, 1.5, tone)
		end
		piece(d, x * 6, 4.2, -2.5, Vector3.new(1, 1, 0.3), c.Gem, 45, SMOOTH)
	end
	-- Clé de voûte et auréole
	block(d, 0, 14.2, -1.7, 2.6, 2, 2.8, c.Gold)
	piece(d, 0, 15.2, -3.2, Vector3.new(1.3, 1.3, 0.4), c.Gem, 45, SMOOTH)
	ring(d, 0, 18.4, 1.5, 0, 360, 12, 0.5, 0.6, function()
		return { Color = c.GoldLight, Glow = true }
	end)
end

----------------------------------------------------------------------------------------------------

-- Porte n° `index` d'un mur, dans `parent`. `cf` : pied de la porte sur la falaise, -Z vers le couloir
function LaneDoors.build(parent: Instance, name: string, cf: CFrame, biomeId: string, seed: number, ctx: any): Model
	local cfg, biome = ctx.Doors, ctx.Biomes.ById[biomeId]
	local model = ctx.Geometry.model(parent, name)
	local build = builders[biomeId]
	assert(build and cfg.Colors[biomeId], `[LaneDoors] pas de porte pour {biomeId}`)
	local door: Door = {
		G = ctx.Geometry,
		Kit = ctx.Kit,
		Parent = model,
		Cf = cf,
		C = cfg.Colors[biomeId],
		Rng = Random.new(seed),
	}
	build(door, ctx.Kit.shade(biome.Wall, cfg.Throat), cfg.Ink)
	return model
end

return LaneDoors
