--!strict
-- Un éclair en 3D (doc 14 §5), dans le style de l'image de Chouaib : des lignes brisées nettes qui s'affinent, des
-- fourches, et une colonne de lumière striée au milieu. La forme tient quelques images, tremble, puis se redessine :
-- le rythme d'une animation dessinée. Styles : Config/BossFx.Arcs.
-- Côté joueur seulement ; le parent est une pièce ancrée, dans le repère de l'arène.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config.BossFx)

export type Style = {
	Bolts: number, -- éclairs côte à côte
	Nodes: number, -- morceaux de chacun
	Sway: number, -- écart des coudes, en part de la longueur
	Wide: number, -- largeur du corps, en studs
	Apart: number, -- distance au milieu
	Pinch: string?, -- « To » : ils se rejoignent à l'arrivée ; « From » : au départ
	Taper: boolean?, -- finit en pointe
	Forks: number, -- branches par éclair
	Fork: number, -- leur longueur
	Column: number, -- largeur de la colonne de lumière, 0 sans
	Rate: number, -- dessins par seconde
}
type Chain = { Points: { Attachment }, Beams: { Beam } }
type Knee = { X: number, Y: number, Wide: number }
type Branch = { Chain: Chain, Node: number, Side: number, Long: number }
type Line = { Chain: Chain, Knees: { Knee }, Forks: { Branch }, Turn: number, Seed: number }

local BossArc = {}
BossArc.__index = BossArc

local BODY = 0.27 -- part de l'image « Bolt » qu'occupe le corps ; le reste est sa lueur
local HOLD = 3 -- dessins pendant lesquels la forme tient
local BEND = 0.25 -- coudes un peu arrondis : trop vifs, les rubans se replient et laissent des triangles sombres
local textures = Config.Textures :: { [string]: string }

local function chain(holder: Instance, count: number, texture: string): Chain
	local points, beams = {}, {}
	for index = 0, count do
		local point = Instance.new("Attachment")
		point.Parent = holder
		points[index + 1] = point
	end
	for index = 1, count do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = points[index], points[index + 1]
		beam.Texture, beam.TextureMode, beam.TextureSpeed = textures[texture], Enum.TextureMode.Wrap, 0
		beam.LightEmission, beam.LightInfluence, beam.FaceCamera = 0.35, 0, true
		beam.Brightness, beam.Segments, beam.Enabled = 1.25, 8, false
		beam.Transparency = NumberSequence.new(0)
		beam.Parent = points[index]
		beams[index] = beam
	end
	return { Points = points, Beams = beams }
end

-- Pose une suite de rubans sur `spots`, épais de `wides`
local function lay(to: Chain, spots: { Vector3 }, wides: { number }, long: number)
	local last = #spots
	for index, spot in spots do
		local tangent = (spots[math.min(index + 1, last)] - spots[math.max(index - 1, 1)]).Unit
		local z = tangent:Cross(if math.abs(tangent.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis).Unit
		to.Points[index].CFrame = CFrame.fromMatrix(spot, tangent, z:Cross(tangent), z)
	end
	for index, beam in to.Beams do
		local size = (spots[index + 1] - spots[index]).Magnitude
		beam.Width0, beam.Width1 = wides[index] / BODY, wides[index + 1] / BODY
		beam.CurveSize0, beam.CurveSize1 = size * BEND, size * BEND
		beam.TextureLength = long
	end
end

function BossArc.new(holder: Instance, name: string, seed: number)
	local style = (Config.Arcs :: any)[name] :: Style
	local lines: { Line } = {}
	for index = 1, style.Bolts do
		local forks: { Branch } = {}
		for branch = 1, style.Forks do
			forks[branch] = { Chain = chain(holder, 2, "Bolt"), Node = 2, Side = 1, Long = 1 }
		end
		lines[index] = {
			Chain = chain(holder, style.Nodes, "Bolt"),
			Knees = {},
			Forks = forks,
			Turn = seed + index * 2 * math.pi / style.Bolts,
			Seed = math.floor(seed * 1000) + index * 7919,
		}
	end
	local column = if style.Column > 0 then chain(holder, 1, "Column") else nil
	if column then
		local beam = column.Beams[1]
		beam.LightEmission, beam.Brightness, beam.ZOffset = 0.25, 1.1, -1
		beam.TextureLength, beam.TextureSpeed, beam.Segments = style.Column * 4, 3, 1
	end
	return setmetatable({ Style = style, Lines = lines, Column = column, Shown = false, Step = -math.huge }, BossArc)
end

export type Arc = typeof(BossArc.new(workspace, "", 0))

local function redraw(self: Arc, step: number)
	local style = self.Style
	for _, line in self.Lines do
		-- Le tremblement change à chaque dessin, la forme seulement tous les HOLD dessins
		local shape = Random.new(line.Seed + math.floor(step / HOLD) * 131)
		local shiver = Random.new(line.Seed + step * 257)
		local sign = if shape:NextNumber() < 0.5 then -1 else 1
		for index = 1, style.Nodes + 1 do
			line.Knees[index] = {
				X = sign * shape:NextNumber(0.3, 1) + shiver:NextNumber(-0.25, 0.25),
				Y = shape:NextNumber(-0.7, 0.7) + shiver:NextNumber(-0.25, 0.25),
				Wide = shape:NextNumber(0.55, 1.2),
			}
			-- Un coude à gauche, un coude à droite, avec quelques ratés
			sign = if shape:NextNumber() < 0.8 then -sign else sign
		end
		for _, fork in line.Forks do
			fork.Node = shape:NextInteger(2, style.Nodes)
			fork.Side = if shape:NextNumber() < 0.5 then -1 else 1
			fork.Long = style.Fork * shape:NextNumber(0.55, 1.15)
		end
	end
end

local function show(self: Arc, shown: boolean)
	self.Shown = shown
	local function each(links: Chain)
		for _, beam in links.Beams do
			beam.Enabled = shown
		end
	end
	for _, line in self.Lines do
		each(line.Chain)
		for _, fork in line.Forks do
			each(fork.Chain)
		end
	end
	if self.Column then
		each(self.Column)
	end
end

-- Place l'éclair à l'instant `t` (secondes, petit nombre). `power` : 0 éteint, 1 normal ; `bow` : cambrure, en studs
function BossArc.set(self: Arc, from: Vector3, to: Vector3, t: number, power: number, bow: Vector3?)
	local shown = power > 0.02 and (to - from).Magnitude > 0.5
	if shown ~= self.Shown then
		show(self, shown)
	end
	if not shown then
		return
	end
	local style = self.Style
	local step = math.floor(t * style.Rate)
	if step ~= self.Step then
		self.Step = step
		redraw(self, step)
	end
	local way = to - from
	local long = way.Magnitude
	local f = way / long
	local side = f:Cross(if math.abs(f.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis).Unit
	local up = side:Cross(f)
	local arch = (bow or Vector3.zero) * 4
	local count, reach = style.Nodes, style.Sway * long
	local wide = style.Wide * math.min(power, 1.4)
	for _, line in self.Lines do
		local around = (side * math.cos(line.Turn) + up * math.sin(line.Turn)) * style.Apart
		local spots, wides = table.create(count + 1), table.create(count + 1)
		for index = 1, count + 1 do
			local u = (index - 1) / count
			local knee = line.Knees[index]
			local free = math.min(1, math.sin(u * math.pi) * 2)
			local spread = if style.Pinch == "To"
				then 1 - u ^ 4
				elseif style.Pinch == "From" then math.min(1, u * 4)
				else 0
			spots[index] = from
				+ way * u
				+ arch * (u * (1 - u))
				+ (side * knee.X + up * knee.Y) * (free * reach)
				+ around * spread
			wides[index] = wide * knee.Wide * (if style.Taper then (1 - u) ^ 0.7 else 1)
		end
		lay(line.Chain, spots, wides, wide * 14)
		for _, fork in line.Forks do
			local root = spots[fork.Node]
			local out = (side * line.Knees[fork.Node].X + up * line.Knees[fork.Node].Y).Unit
			local tip = root + (f * 0.8 + out * 0.75) * fork.Long
			local knee = root:Lerp(tip, 0.45) + (side * fork.Side * 0.14 + out * 0.1) * fork.Long
			local thick = wides[fork.Node] * 0.75
			lay(fork.Chain, { root, knee, tip }, { thick, thick * 0.6, 0 }, wide * 14)
		end
	end
	local column = self.Column
	if column then
		lay(column, { from, to }, { 0, 0 }, style.Column * 4)
		local pulse = style.Column * math.min(power, 1.4) * (1 + 0.25 * math.noise(t * 17, self.Lines[1].Turn))
		column.Beams[1].Width0, column.Beams[1].Width1 = pulse, pulse
	end
end

return BossArc
