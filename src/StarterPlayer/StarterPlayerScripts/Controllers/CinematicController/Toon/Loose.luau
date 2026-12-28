--!strict
-- Petits effets « jouet 3D » qui vivent seuls, à l'heure du jeu : éclats, nuages, ondes, flammes, traits. Tout le jeu
-- s'en sert (ThrowController/Fx, DashController/DashFx, ThrowScene/Fire). Réglages : Config/Strikes.Loose.
-- Mêmes règles que Toon : formes nettes, opaques, qui s'amincissent ; rien ne coule, rien ne retombe en gouttes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Strikes = require(ReplicatedStorage.Config.Strikes)
local Shapes = require(script.Parent.Shapes)

type Item = { Born: number, Life: number, Update: (a: number, age: number) -> (), Parts: { Instance } }

local Loose = {}

local UP = Vector3.yAxis
local cfg = Strikes.Loose

local rng = Random.new()
local items: { Item } = {}
local folder: Folder? = nil
local connection: RBXScriptConnection? = nil

local function between(pair: { number }): number
	return rng:NextNumber(pair[1], pair[2])
end
local function out(a: number, power: number): number
	return 1 - (1 - a) ^ power
end
-- Jaillit, se pose, puis rapetisse jusqu'à rien
local function pop(a: number, rise: number, fall: number): number
	if a < rise then
		local u = a / rise
		return 1 - (1 - u) ^ 2 * (1 - 2.4 * u)
	elseif a > fall then
		local u = (a - fall) / (1 - fall)
		return math.max(1 - u * u, 0)
	end
	return 1
end

local function home(): Folder
	if folder and folder.Parent then
		return folder
	end
	local made = Instance.new("Folder")
	made.Name = "ToonLoose"
	made.Parent = Workspace
	folder = made
	return made
end

local function step()
	local now = os.clock()
	for index = #items, 1, -1 do
		local item = items[index]
		local age = now - item.Born
		if age >= item.Life then
			for _, part in item.Parts do
				part:Destroy()
			end
			table.remove(items, index)
		elseif age >= 0 then
			item.Update(age / item.Life, age)
		end
	end
	if #items == 0 and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function add(late: number, life: number, parts: { Instance }, update: (number, number) -> ())
	table.insert(items, { Born = os.clock() + late, Life = life, Update = update, Parts = parts })
	if not connection then
		connection = RunService.RenderStepped:Connect(step)
	end
end

local function facing(at: Vector3): CFrame
	local camera = Workspace.CurrentCamera
	return CFrame.lookAt(at, camera.CFrame.Position, camera.CFrame.UpVector)
end

-- Étoiles et brins qui partent d'un point. `count` et `size` : ceux des anciens cubes, pour ne rien changer ailleurs
function Loose.sparks(position: Vector3, tint: Color3, count: number, size: number)
	local look = cfg.Sparks
	local many = math.clamp(math.ceil(count * look.Share), look.Least, look.Most)
	if #items > cfg.Limit then
		return
	end
	local reach = look.Reach[1] + look.Reach[2] * size
	-- Jamais d'éclat noir : une teinte sombre monte jusqu'à Light
	local hue, rich, value = tint:ToHSV()
	local color = Color3.fromHSV(hue, rich, math.max(value, look.Light))
	for index = 1, many do
		local star = index % 2 == 1
		local part, place = Shapes.make(if star then "Twinkle" else "Shard", color, home())
		if not part then
			return
		end
		local angle = (index + rng:NextNumber(-0.3, 0.3)) / many * math.pi * 2
		local way = Vector3.new(math.cos(angle), between(look.Up), math.sin(angle)).Unit
		local far = reach * rng:NextNumber(0.55, 1.15)
		local grow = size * (if star then look.Star else look.Streak) * rng:NextNumber(0.7, 1.2)
		add(rng:NextNumber(0, 0.04), look.Seconds * rng:NextNumber(0.7, 1), { part }, function(a: number)
			local at = position + way * far * out(a, 3)
			if star then
				place(facing(at) * CFrame.Angles(0, 0, a * 1.4 + angle), Vector3.one * grow * pop(a, 0.2, 0.45))
			else
				local frame = CFrame.lookAlong(at, way, Vector3.xAxis) * CFrame.Angles(-math.pi / 2, 0, 0)
				local thin = grow * 0.6 * (1 - a)
				place(frame, Vector3.new(thin, grow * (1.6 - a), thin))
			end
		end)
	end
end

-- Couronne de nuages en blocs, au ras du sol. `wide` : son diamètre ; `size` : le plus gros
function Loose.clouds(ground: Vector3, wide: number, count: number, size: number, speed: number, color: Color3)
	local look = cfg.Clouds
	local many = math.clamp(math.ceil(count * look.Share), look.Least, look.Most)
	if #items > cfg.Limit then
		return
	end
	local start = rng:NextNumber() * math.pi * 2
	for index = 1, many do
		local part, place = Shapes.make("Puff", color, home())
		if not part then
			return
		end
		local angle = start + (index + rng:NextNumber(-0.25, 0.25)) / many * math.pi * 2
		local way = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local far = speed * look.Drift * rng:NextNumber(0.7, 1.2)
		local grow = size * look.Size * rng:NextNumber(0.65, 1.15)
		local turn = rng:NextNumber(-0.5, 0.5)
		add(rng:NextNumber(0, 0.05), look.Seconds * rng:NextNumber(0.7, 1.1), { part }, function(a: number)
			local now = grow * pop(a, 0.16, 0.38)
			local at = ground + way * (wide * 0.4 + far * out(a, 3)) + UP * (now * 0.3 + a * grow * 0.4)
			place(CFrame.new(at) * CFrame.Angles(0, turn, 0), Vector3.one * now)
		end)
	end
end

-- Une forme animée, dessin après dessin (Config/Strikes.Sets), puis plus rien
local function flip(
	parts: { Instance },
	set: string,
	color: Color3,
	seconds: number,
	late: number,
	pose: (a: number) -> (CFrame, Vector3)
)
	local mine: { Instance } = {}
	local places: { Shapes.Place } = {}
	local stages = Strikes.Sets[set]
	for index, stage in stages do
		local part, place = Shapes.make(stage.Mesh, color, home())
		if part then
			table.insert(mine, part)
			table.insert(parts, part)
		end
		places[index] = place
	end
	add(late, seconds, mine, function(a: number)
		local frame, scale = pose(a)
		local shown = false
		for index, stage in stages do
			local on = not shown and a <= stage.Until
			shown = shown or on
			places[index](frame, if on then scale else Vector3.zero)
		end
	end)
end

-- Onde : un anneau brossé qui s'ouvre et s'effile. `frame` : son plan est XY ; `from`, `to` : diamètres
function Loose.wave(frame: CFrame, from: number, to: number, seconds: number, late: number, color: Color3)
	flip({}, "Ring", color, seconds, late, function(a: number)
		local size = (from + (to - from) * out(a, 3)) / 2
		return frame, Vector3.new(size, size, size * cfg.WaveFlat)
	end)
end

-- Grande étoile d'impact face à la caméra : une couleur, un cœur blanc. `size` : son diamètre ; `near` : avancée
-- d'autant vers la caméra
function Loose.star(at: Vector3, color: Color3, size: number, seconds: number, near: number): Folder
	local look = cfg.Star
	local base = Instance.new("Folder")
	base.Name = "ToonStar"
	local parts: { Instance } = {}
	local turn = rng:NextNumber() * 6
	for layer, set in { "Star", "StarCore" } do
		local tint = if layer == 1 then color else Color3.fromHex(Strikes.Common.White)
		flip(parts, set, tint, seconds, 0, function(a: number)
			local grow = size / 2 * (look.From + (1 - look.From) * out(a, 4)) * (if layer == 1 then 1 else look.Core)
			local frame = facing(at) * CFrame.new(0, 0, -near - layer * size * 0.03)
			return frame * CFrame.Angles(0, 0, turn + a * look.Turn), Vector3.new(grow, grow, grow * 0.5)
		end)
	end
	for _, part in parts do
		part.Parent = base
	end
	base.Parent = home()
	return base
end

-- Coupe : un croissant brossé qui file à l'écran dans le sens `degrees` (anti-horaire, 0 : vers la droite), son
-- ventre sur `at`. `size` : son diamètre
function Loose.slash(at: Vector3, degrees: number, size: number, color: Color3, seconds: number, near: number)
	local look = cfg.Slash
	local radius = size / 2
	-- Le centre du cercle est à droite du sens de la coupe : l'arc passe sur le point en tournant
	local side = math.rad(degrees + 90)
	for layer, set in { "Arc", "ArcCore" } do
		local tint = if layer == 1 then color else Color3.fromHex(Strikes.Common.White)
		flip({}, set, tint, seconds, 0, function(a: number)
			local turn = math.rad(degrees - 90 + look.From + (look.To - look.From) * out(a, 3))
			-- Face à la caméra, X va vers la gauche de l'image : d'où les signes
			local frame = facing(at)
				* CFrame.new(-math.cos(side) * radius * look.Off, math.sin(side) * radius * look.Off, -near)
				* CFrame.Angles(math.rad(look.Lean), 0, 0)
				* CFrame.Angles(0, 0, -turn)
			return frame, Vector3.new(radius, radius, radius)
		end)
	end
end

-- Une flamme qui danse : trois dessins à tour de rôle. À poser à chaque image ; `parts` : à détruire
export type Flame = { Parts: { Instance }, Show: (clock: number, frame: CFrame, scale: Vector3) -> () }
function Loose.flame(parent: Instance): Flame
	local parts: { Instance } = {}
	local places: { Shapes.Place } = {}
	local late = rng:NextInteger(0, 2)
	for index = 1, 3 do
		local part, place = Shapes.make(`Flame{index}`, Color3.fromHex(cfg.Flames.Tint), parent)
		if part then
			table.insert(parts, part)
			table.insert(places, place)
		end
	end
	return {
		Parts = parts,
		Show = function(clock: number, frame: CFrame, scale: Vector3)
			local shown = (math.floor(clock * cfg.Flames.Rate) + late) % 3 + 1
			for index, place in places do
				place(frame, if index == shown then scale else Vector3.zero)
			end
		end,
	}
end

-- Le feu jaillit du sol sur `width` studs : une grande flamme, des petites autour, des nuages, une onde
function Loose.fire(ground: Vector3, width: number): Folder
	local look = cfg.Flames
	local base = Instance.new("Folder")
	base.Name = "ToonFire"
	base.Parent = home()
	local lamp = Instance.new("Part")
	lamp.Transparency = 1
	lamp.Anchored, lamp.CanCollide, lamp.CanQuery, lamp.CanTouch = true, false, false, false
	lamp.Size = Vector3.one * 0.2
	lamp.Position = ground + UP * 3
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex(look.Light)
	light.Range = math.min(width * 1.4, 60)
	light.Parent = lamp
	lamp.Parent = base
	add(0, look.Seconds, { base }, function(a: number)
		light.Brightness = look.Bright * (1 - a)
	end)
	local start = rng:NextNumber() * math.pi * 2
	for index = 0, look.Count do
		local made = Loose.flame(base)
		local angle = start + index / look.Count * math.pi * 2
		local heart = index == 0
		local far = if heart then 0 else width * between(look.Out)
		local foot = ground + Vector3.new(math.cos(angle), 0, math.sin(angle)) * far
		local tall = width * (if heart then look.Heart else between(look.Tall))
		local wide = tall * (if heart then 0.75 else rng:NextNumber(0.7, 0.95))
		local turn = CFrame.Angles(0, rng:NextNumber() * 6, 0)
		local late = if heart then 0 else rng:NextNumber(0, 0.1)
		add(late, look.Seconds * rng:NextNumber(0.72, 1) - late, made.Parts, function(a: number, age: number)
			local up = pop(a, 0.2, 0.62)
			-- À la fin elle s'étire et s'amincit : jamais de fondu
			local thin = if a > 0.45 then 1 - ((a - 0.45) / 0.55) ^ 1.6 else 1
			made.Show(
				age,
				CFrame.new(foot + UP * tall * 0.35 * math.max(a - 0.6, 0)) * turn,
				Vector3.new(wide * thin * math.min(up * 1.3, 1), tall * up, wide * thin * math.min(up * 1.3, 1))
			)
		end)
	end
	Loose.clouds(ground, width * 0.55, 18, width * 0.22, width * 0.7, Color3.fromHex(look.Smoke))
	Loose.wave(
		CFrame.new(ground + UP * 0.4) * CFrame.Angles(math.pi / 2, 0, 0),
		width * 0.2,
		width * 1.15,
		0.5,
		0,
		Color3.fromHex(look.Light)
	)
	return base
end

-- Anneau posé au sol, qui reste : il s'ouvre en `seconds`, tient jusqu'à `stay`, puis s'effile
function Loose.ember(ground: Vector3, width: number, seconds: number, stay: number, color: Color3): Folder
	local base = Instance.new("Folder")
	base.Name = "Scorch"
	base.Parent = home()
	local set = Strikes.Sets.Ring
	local places: { Shapes.Place } = {}
	for index, stage in set do
		local _, place = Shapes.make(stage.Mesh, color, base)
		places[index] = place
	end
	local frame = CFrame.new(ground + UP * 0.06) * CFrame.Angles(math.pi / 2, 0, 0)
	local leave = cfg.EmberLeave
	add(0, stay + leave, { base }, function(_a: number, age: number)
		local size = width / 2 * out(math.min(age / seconds, 1), 2)
		local shown = 1 + math.floor(math.clamp((age - stay) / leave, 0, 0.999) * #set)
		for index, place in places do
			local flat = size * 0.12 -- presque peint au sol
			place(
				frame * CFrame.Angles(0, 0, age * 0.5),
				if index == shown then Vector3.new(size, size, flat) else Vector3.zero
			)
		end
	end)
	return base
end

-- Trait de lumière devant l'animal, tendu d'un bout à l'autre. `near` : avancé d'autant vers la caméra
function Loose.line(at: Vector3, angle: number, length: number, color: Color3, stay: number, near: number)
	local look = cfg.Line
	local parts: { Instance } = {}
	local places: { { Place: Shapes.Place, Wide: number, Depth: number } } = {}
	for index, tint in { color, Color3.fromHex(Strikes.Common.White) } do
		local part, place = Shapes.make("Shard", tint, home())
		if not part then
			return
		end
		table.insert(parts, part)
		table.insert(places, { Place = place, Wide = look.Wide[index], Depth = index * 0.15 })
	end
	local whole = look.Draw + stay
	add(0, whole, parts, function(_a: number, age: number)
		local draw = out(math.min(age / look.Draw, 1), 2)
		local thin = 1 - math.clamp((age - look.Draw) / stay, 0, 1) ^ 1.5
		for _, item in places do
			local wide = length * item.Wide * thin
			local frame = facing(at)
				* CFrame.new(0, 0, -near - item.Depth)
				* CFrame.Angles(0, 0, math.rad(90 - angle))
				* CFrame.new(0, length * ((draw - 1) * 0.5 - 0.12), 0)
			item.Place(frame, Vector3.new(wide, length * draw, wide * 0.5))
		end
	end)
end

return Loose
