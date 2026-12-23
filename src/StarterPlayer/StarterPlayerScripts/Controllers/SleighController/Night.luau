--!strict
-- Décor de la nuit du traîneau (Config/Sleigh) : la lune et son halo, les nuages en blocs et les flocons du plan au galop.
-- Rien ne bouge ici : c'est la caméra qui file.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config.Sleigh)

export type Night = {
	Moon: (self: Night, from: Vector3, scale: number) -> (), -- tournée vers la caméra
	Destroy: (self: Night) -> (),
}

local Night = {}

local function part(name: string, size: Vector3, color: string, material: Enum.Material): Part
	local made = Instance.new("Part")
	made.Name = name
	made.Size = size
	made.Color = Color3.fromHex(color)
	made.Material = material
	made.Anchored = true
	made.CanCollide = false
	made.CanQuery = false
	made.CanTouch = false
	made.CastShadow = false
	return made
end

function Night.new(parent: Instance, sky: boolean): Night
	local look = Config.Moon
	local at = Vector3.new(look.At[1], look.At[2], look.At[3])
	local folder = Instance.new("Folder")
	folder.Name = "SleighNight"

	local function ball(name: string, color: string): Part
		local made = part(name, Vector3.one, color, Enum.Material.Neon)
		made.Shape = Enum.PartType.Ball
		made.Parent = folder
		return made
	end
	local moon = ball("Moon", look.Color)
	local halos: { Part } = {}
	for _, item in look.Halo do
		local halo = ball("Halo", look.Color)
		halo.Transparency = item[2]
		table.insert(halos, halo)
	end
	local craters: { Part } = {}
	for _ in look.Craters do
		local crater = part("Crater", Vector3.one, look.Crater, Enum.Material.Neon)
		crater.Shape = Enum.PartType.Cylinder
		crater.Parent = folder
		table.insert(craters, crater)
	end

	-- Nuages et flocons, le long du trajet du troisième plan
	if sky then
		local gallop = Config.Gallop
		local random = Random.new(7)
		local length = gallop.Speed * 1.9 + 120
		local clouds = gallop.Clouds
		for index = 1, clouds.Count do
			local z = 60 - length * (index / clouds.Count) + random:NextNumber(-10, 10)
			local x = random:NextNumber(-clouds.Width / 2, clouds.Width / 2)
			local y = gallop.Altitude - random:NextNumber(clouds.Below[1], clouds.Below[2])
			local big = random:NextNumber(clouds.Size[1], clouds.Size[2])
			for block = 1, 4 do
				local size = big * (if block == 1 then 1 else random:NextNumber(0.45, 0.75))
				local piece = part(
					"Cloud",
					Vector3.new(size * 1.3, size * 0.5, size),
					clouds.Colors[random:NextInteger(1, #clouds.Colors)],
					Enum.Material.SmoothPlastic
				)
				local out = if block == 1 then 0 else big * 0.6
				piece.Position = Vector3.new(
					x + random:NextNumber(-out, out),
					y + (if block == 1 then 0 else random:NextNumber(-0.1, 0.35) * big),
					z + random:NextNumber(-out, out)
				)
				piece.Parent = folder
			end
		end
		local flakes = gallop.Flakes
		for _ = 1, flakes.Count do
			local size = random:NextNumber(flakes.Size[1], flakes.Size[2])
			local flake = part("Flake", Vector3.one * size, "#FFFFFF", Enum.Material.Neon)
			flake.CFrame = CFrame.new(
				random:NextNumber(-flakes.Width / 2, flakes.Width / 2),
				gallop.Altitude + 4 + random:NextNumber(-0.5, 0.5) * flakes.Height,
				60 - random:NextNumber(0, length)
			) * CFrame.Angles(random:NextNumber(0, 3), random:NextNumber(0, 3), 0)
			flake.Parent = folder
		end
	end
	folder.Parent = parent

	local night = {} :: Night
	function night:Moon(from: Vector3, scale: number)
		local size = look.Size * scale
		local facing = CFrame.lookAt(at, from)
		moon.Size = Vector3.one * size
		moon.CFrame = facing
		for index, halo in halos do
			halo.Size = Vector3.one * size * look.Halo[index][1]
			halo.CFrame = facing
		end
		for index, crater in craters do
			local spot = look.Craters[index]
			local x, y, wide = -spot[1] * size / 2, spot[2] * size / 2, spot[3] * size / 2
			local z = -math.sqrt(math.max((size / 2) ^ 2 - x * x - y * y, 0))
			-- Un disque à fleur de la lune, face à nous
			crater.Size = Vector3.new(2, wide, wide)
			crater.CFrame = facing * CFrame.new(x, y, z) * CFrame.Angles(0, math.pi / 2, 0)
		end
	end
	function night:Destroy()
		folder:Destroy()
	end
	return night
end

return Night
