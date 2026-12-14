--!strict
-- La Terre en briques du palier 5 (Config/Globe) : rangées de briques à picots posées sur une sphère, continents,
-- forêts, montagnes, glaces et nuages. Seule la face que les caméras voient existe. Quand la lame la frappe, les briques
-- du point d'impact s'envolent et une onde soulève les autres une à une en les recolorant. Tout est local.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Apex = require(ReplicatedStorage.Config.Apex)
local Config = require(ReplicatedStorage.Config.Globe)

export type Colors = { SeaFirst: Color3, SeaLast: Color3, LandFirst: Color3, LandLast: { Color3 }, Core: Color3 }
export type Globe = {
	Drift: (self: Globe, t: number) -> (), -- nuages ; `t` : secondes
	Wave: (self: Globe, since: number) -> (), -- secondes depuis l'impact
}

type Brick = {
	Part: BasePart,
	At: CFrame,
	Out: Vector3,
	Away: number, -- angle jusqu'au point d'impact (radians)
	From: Color3,
	First: Color3,
	Last: Color3,
	Done: boolean,
	Fly: Vector3?, -- arrachée par l'impact : sa vitesse
	Spin: Vector3?,
}
type Spec = { Size: Vector3, At: CFrame, Color: Color3, Sea: boolean, Out: Vector3, Kind: number }

local Globe = {}

local WHITE = Color3.new(1, 1, 1)
local SEA = "."

local function brick(size: Vector3, at: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = "Brick"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Plastic
	part.TopSurface = Enum.SurfaceType.Studs
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size
	part.CFrame = at
	part.Color = color
	return part
end

-- Distance à la terre la plus proche, en cases (au plus 4)
local function shore(map: { string }, row: number, column: number): number
	local wide = #map[1]
	for reach = 1, 3 do
		for y = -reach, reach do
			local line = map[row + y]
			if line then
				for x = -reach, reach do
					local c = (column + x - 1) % wide + 1
					if string.sub(line, c, c) ~= SEA then
						return reach
					end
				end
			end
		end
	end
	return 4
end

-- `eyes` : d'où on la regarde, depuis son centre ; `strike` : direction de l'impact
function Globe.new(
	center: Vector3,
	radius: number,
	right: Vector3,
	ahead: Vector3,
	eyes: { Vector3 },
	strike: Vector3,
	colors: Colors,
	parent: Instance
): Globe
	local rng = Random.new(11)
	local up = Vector3.yAxis
	local map, facing = Config.Map, Config.Facing
	local rows, columns = #map, #map[1]

	-- Les pôles et l'est, pour que Facing regarde la caméra
	local view = (right * facing.View[1] + up * facing.View[2] + ahead * facing.View[3]).Unit
	local north = (up - view * up:Dot(view)).Unit
	north = CFrame.fromAxisAngle(view, math.rad(facing.Lean)) * north
	local east = north:Cross(view)
	local lat0 = math.rad(facing.Lat)
	local pole = view * math.sin(lat0) + north * math.cos(lat0)
	local front = view * math.cos(lat0) - north * math.sin(lat0)
	local function out(lat: number, lon: number): Vector3
		local turn = lon - math.rad(facing.Lon)
		return pole * math.sin(lat) + (front * math.cos(turn) + east * math.sin(turn)) * math.cos(lat)
	end
	local function seen(way: Vector3): boolean
		for _, eye in eyes do
			if way:Dot(eye.Unit) > radius / eye.Magnitude - 0.16 then
				return true
			end
		end
		return false
	end
	local function shade(hex: string): Color3
		return Color3.fromHex(hex):Lerp(WHITE, rng:NextNumber(0, Config.Shade))
	end

	local specs: { Spec } = {}
	local kinds: { [string]: number } = {}
	local count = 0
	for name in Config.Biomes do
		count += 1
		kinds[name] = count
	end
	local tall = math.pi * radius / rows
	for row = 1, rows do
		local lat = math.pi / 2 - (row - 0.5) / rows * math.pi
		local around = math.max(3, math.round(columns * math.cos(lat)))
		local wide = 2 * math.pi * radius * math.cos(lat) / around
		for index = 1, around do
			-- Une rangée sur deux est décalée d'une demi-brique
			local lon = (index - (if row % 2 == 0 then 0.5 else 1)) / around * math.pi * 2 - math.pi
			local way = out(lat, lon)
			if not seen(way) then
				continue
			end
			local column = math.floor((lon + math.pi) / (2 * math.pi) * columns) % columns + 1
			local letter = string.sub(map[row], column, column)
			local biome = Config.Biomes[letter]
			local tangent = pole:Cross(way).Unit
			local turn = CFrame.fromMatrix(Vector3.zero, tangent, way)
			local rise = if biome then biome.Rise else 0
			local depth = Config.Brick.Depth
			local function add(size: Vector3, high: number, color: Color3, spin: number?)
				table.insert(specs, {
					Size = size,
					At = CFrame.new(center + way * (radius + high - size.Y / 2))
						* turn
						* CFrame.Angles(0, spin or 0, 0),
					Color = color,
					Sea = biome == nil,
					Out = way,
					Kind = kinds[letter] or 0,
				})
			end
			add(
				Vector3.new(wide * Config.Brick.Over, depth, tall * Config.Brick.Over),
				rise,
				shade(if biome then biome.Color else Config.Sea[shore(map, row, column)])
			)
			if letter == "M" then
				local high = rise
				for step, item in Config.Peak.Steps do
					high += item[2]
					local last = step == #Config.Peak.Steps
					add(
						Vector3.new(item[1], item[2], item[1]) * rng:NextNumber(0.85, 1.15),
						high,
						if last then Color3.fromHex(Config.Peak.Snow) else shade((biome :: any).Color),
						rng:NextNumber(0, 0.5)
					)
				end
			elseif biome and biome.Trees and biome.Tree and rng:NextNumber() < biome.Trees then
				local size = rng:NextNumber(Config.Tree.Size[1], Config.Tree.Size[2])
				local high, spin = rise, rng:NextNumber(0, 1.5)
				for _, item in Config.Tree.Steps do
					high += item[2] * size
					add(Vector3.new(item[1], item[2], item[1]) * size, high, shade(biome.Tree), spin)
				end
			end
		end
	end

	-- Le feu sous la croûte : visible quand les briques se soulèvent
	local core = Instance.new("Part")
	core.Name = "Core"
	core.Shape = Enum.PartType.Ball
	core.Anchored = true
	core.CanCollide, core.CanQuery, core.CanTouch, core.CastShadow = false, false, false, false
	core.Material = Enum.Material.SmoothPlastic
	core.Color = Color3.fromHex(Config.Sea[#Config.Sea])
	core.Size = Vector3.one * (radius - Config.Brick.Depth * 0.7) * 2
	core.Position = center
	core.Parent = parent

	local crater, debris = Apex.Space.Wave.Crater, Apex.Space.Debris
	local bricks: { Brick } = {}
	local function lay(spec: Spec)
		local part = brick(spec.Size, spec.At, spec.Color)
		part.Parent = parent
		local away = math.acos(math.clamp(spec.Out:Dot(strike), -1, 1))
		local gone = away < crater * rng:NextNumber(0.75, 1.15)
		table.insert(bricks, {
			Part = part,
			At = spec.At,
			Out = spec.Out,
			Away = away,
			From = spec.Color,
			First = if spec.Sea then colors.SeaFirst else colors.LandFirst,
			Last = (if spec.Sea then colors.SeaLast else colors.LandLast[spec.Kind % #colors.LandLast + 1]):Lerp(
				WHITE,
				rng:NextNumber(0, 0.12)
			),
			Done = false,
			Fly = if gone
				then (strike * rng:NextNumber(0.5, 1.3) + rng:NextUnitVector() * 0.8) * rng:NextNumber(
					debris.Speed[1],
					debris.Speed[2]
				)
				else nil,
			Spin = if gone then rng:NextUnitVector() * rng:NextNumber(3, 11) else nil,
		})
	end

	-- Nuages
	type Puff = { Part: BasePart, At: CFrame }
	local puffs: { Puff } = {}
	local sky = Config.Clouds
	for _ = 1, sky.Count do
		local way = eyes[rng:NextInteger(1, #eyes)].Unit + rng:NextUnitVector() * 0.85
		way = way.Unit
		local eastward = pole:Cross(way).Unit
		local many = rng:NextInteger(sky.Bricks[1], sky.Bricks[2])
		for index = 1, many do
			local edge = (index - 1) / (many - 1) -- 0 au milieu, 1 au bord
			local angle = index * 2.4
			local spot = (way + eastward * math.cos(angle) * edge * sky.Spread[1] + eastward:Cross(way) * math.sin(
				angle
			) * edge * sky.Spread[2]).Unit
			local turn = CFrame.fromMatrix(Vector3.zero, pole:Cross(spot).Unit, spot)
			local wide = (sky.Size[2] + (sky.Size[1] - sky.Size[2]) * edge) * rng:NextNumber(0.85, 1.15)
			local thick = (sky.Thick[2] + (sky.Thick[1] - sky.Thick[2]) * edge) * rng:NextNumber(0.85, 1.15)
			local at = CFrame.new(center + spot * (radius + sky.High + thick / 2)) * turn
			local part = brick(Vector3.new(wide, thick, wide * 0.8), at, Color3.fromHex(sky.Color))
			part.Parent = parent
			table.insert(puffs, { Part = part, At = at })
		end
	end

	-- Posées peu à peu ; tout ce qui manque l'est d'un coup si on en a besoin avant
	local laid = 0
	local function layUntil(goal: number)
		while laid < math.min(goal, #specs) do
			laid += 1
			lay(specs[laid])
		end
	end
	task.spawn(function()
		while laid < #specs and parent.Parent do
			layUntil(laid + Config.PerFrame)
			task.wait()
		end
	end)

	local globe = {} :: Globe
	function globe:Drift(t: number)
		if laid < #specs then
			layUntil(#specs)
		end
		local parts, places = {}, {}
		local turn = CFrame.new(center) * CFrame.fromAxisAngle(pole, math.rad(sky.Drift) * t) * CFrame.new(-center)
		for index, puff in puffs do
			parts[index], places[index] = puff.Part, turn * puff.At
		end
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
	function globe:Wave(since: number)
		local wave = Apex.Space.Wave
		core.Color = colors.Core
		local function reach(late: number): number
			local share = math.clamp((since - late) / wave.Seconds, 0, 1)
			return (1 - (1 - share) ^ 1.7) * (math.pi + wave.Edge)
		end
		local first, last = reach(0), reach(wave.Late)
		local parts, places = {}, {}
		for _, item in bricks do
			if item.Done then
				continue
			end
			local fly = item.Fly
			if fly then
				-- Arrachée : elle file et tournoie, en ralentissant
				local s = (1 - math.exp(-since * 1.6)) / 1.6
				table.insert(parts, item.Part)
				local spin = item.Spin :: Vector3
				table.insert(
					places,
					CFrame.new(item.At.Position + fly * s)
						* item.At.Rotation
						* CFrame.Angles(spin.X * since, spin.Y * since, spin.Z * since)
				)
				item.Part.Color = item.First
				continue
			end
			local one = math.clamp((first - item.Away) / wave.Edge, 0, 1)
			if one <= 0 then
				continue
			end
			local two = math.clamp((last - item.Away) / wave.Edge, 0, 1)
			-- Un éclair blanc sur la crête
			item.Part.Color = item.From
				:Lerp(item.First, one)
				:Lerp(item.Last, two)
				:Lerp(WHITE, math.max(math.sin(one * math.pi) * 0.75, math.sin(two * math.pi) * 0.4))
			local lift = (math.sin(one * math.pi) + math.sin(two * math.pi) * 0.5) * wave.Lift
			table.insert(parts, item.Part)
			table.insert(places, item.At + item.Out * lift)
			item.Done = two >= 1
		end
		if #parts > 0 then
			Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
	return globe
end

return Globe
