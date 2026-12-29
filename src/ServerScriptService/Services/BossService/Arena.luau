--!strict
-- Arène et portail PROVISOIRES du boss, le temps d'essayer le combat (doc 14 §6). Les vrais viendront de Config/BossScene et
-- de ReplicatedStorage/Assets/NewYear. L'arène ne part que chez les joueurs qui entrent (PersistentPerPlayer), et
-- l'attribut « Parts » leur dit quand elle est complète.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Boss = require(ReplicatedStorage.Config.Boss)

local FLOOR, FLOOR_INNER, RIM, POST, LIGHT = "#3E4A6E", "#4B5980", "#2A3050", "#8A5A34", "#8FE3FF"
local APRON = 30 -- le sol sombre dépasse des murs : les ondes y finissent
local WALLS, WALL_THICKNESS = 32, 2
local MARKS = 12 -- les heures du cadran
local BEHIND = { [1] = true, [10] = true, [11] = true, [12] = true } -- là où se tient le boss, et sous sa main

local Arena = {}

local function part(parent: Instance, name: string, size: Vector3, cframe: CFrame, hex: string): Part
	local made = Instance.new("Part")
	made.Name = name
	made.Anchored = true
	made.Size = size
	made.CFrame = cframe
	made.Color = Color3.fromHex(hex)
	made.Material = Enum.Material.SmoothPlastic
	made.TopSurface = Enum.SurfaceType.Smooth
	made.BottomSurface = Enum.SurfaceType.Smooth
	made.Parent = parent
	return made
end

-- Disque posé à plat, sa face du haut à `top`
local function disc(
	parent: Instance,
	name: string,
	center: CFrame,
	radius: number,
	top: number,
	thick: number,
	hex: string
)
	local made = part(
		parent,
		name,
		Vector3.new(thick, radius * 2, radius * 2),
		center * CFrame.new(0, top - thick / 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
		hex
	)
	made.Shape = Enum.PartType.Cylinder
	return made
end

function Arena.build(): Model
	local cfg = Boss.Arena
	local center = CFrame.new(cfg.X, cfg.Y, cfg.Z)
	local model = Instance.new("Model")
	model.Name = "BossArena"
	model.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer

	disc(model, "Apron", center, cfg.Radius + APRON, -1, 2, RIM)
	disc(model, "Floor", center, cfg.Radius, 0, 3, FLOOR)
	disc(model, "Inner", center, cfg.Radius * 0.62, 0.05, 0.1, FLOOR_INNER)

	for index = 1, WALLS do
		local turn = center * CFrame.Angles(0, index / WALLS * math.pi * 2, 0)
		local wall = part(
			model,
			"Wall",
			Vector3.new((cfg.Radius + WALL_THICKNESS) * math.pi * 2 / WALLS + 1, cfg.WallHeight, WALL_THICKNESS),
			turn * CFrame.new(0, cfg.WallHeight / 2, -cfg.Radius - WALL_THICKNESS / 2),
			RIM
		)
		wall.Transparency = 1
		wall.CanQuery = false -- la caméra ne bute pas dessus
	end
	for index = 1, MARKS do
		if BEHIND[index] then
			continue
		end
		local turn = center * CFrame.Angles(0, index / MARKS * math.pi * 2, 0)
		local tall = if index % 3 == 0 then 10 else 6
		part(model, "Post", Vector3.new(2.5, tall, 2.5), turn * CFrame.new(0, tall / 2 - 1, -cfg.Radius - 4), POST)
		local lamp =
			part(model, "Lamp", Vector3.new(1.6, 1.6, 1.6), turn * CFrame.new(0, tall - 0.2, -cfg.Radius - 4), LIGHT)
		lamp.Material = Enum.Material.Neon
	end

	model:SetAttribute("Parts", #model:GetChildren())
	model.Parent = Workspace
	return model
end

-- Portail provisoire, posé au sol à cet endroit. Le client y met la touche pour entrer (BossController)
function Arena.portal(ground: CFrame): Model
	local model = Instance.new("Model")
	model.Name = "BossPortal"
	for side = -1, 1, 2 do
		part(model, "Pillar", Vector3.new(2, 12, 2), ground * CFrame.new(side * 5, 6, 0), POST)
	end
	part(model, "Top", Vector3.new(14, 2, 2.4), ground * CFrame.new(0, 13, 0), POST)
	local veil = part(model, "Veil", Vector3.new(8, 12, 0.4), ground * CFrame.new(0, 6, 0), LIGHT)
	veil.Material = Enum.Material.Neon
	veil.Transparency = 0.35
	for _, item in model:GetChildren() do
		if item:IsA("BasePart") then
			item.CanCollide = false
		end
	end
	model.PrimaryPart = veil
	model.Parent = Workspace
	return model
end

return Arena
