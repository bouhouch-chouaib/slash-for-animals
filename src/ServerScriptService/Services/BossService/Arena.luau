--!strict
-- L'arène du boss (doc 14 §6) : les modèles de ServerStorage/NewYear, plus les murs invisibles. Modèle absent ou mal
-- rangé : une arène et un géant provisoires, en blocs. Elle ne part que chez les joueurs qui entrent (PersistentPerPlayer),
-- et l'attribut « Parts » leur dit quand elle est complète.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Boss = require(ReplicatedStorage.Config.Boss)
local BossScene = require(ReplicatedStorage.Config.BossScene)

local FLOOR, FLOOR_INNER, RIM, POST, LIGHT = "#3E4A6E", "#4B5980", "#2A3050", "#8A5A34", "#8FE3FF"
local APRON = 30 -- le sol sombre dépasse des murs : les ondes y finissent
local WALLS, WALL_THICKNESS = 32, 2
local MARKS = 12 -- les heures du cadran
local BEHIND = { [1] = true, [10] = true, [11] = true, [12] = true } -- là où se tient le boss, et sous sa main

-- Pièces sans lesquelles le titan ne peut pas bouger (Shared/BossPose)
local PIECES = { "Body", "Head", "UpperL", "LowerL", "HandL", "UpperR", "LowerR", "HandR", "Sword" }
local GROUND = "Arena__Ground"
local OFF = 25 -- studs entre sa main et sa place prévue : au-delà, le modèle est mal posé
-- Le professeur et le sol brisé attendent sous l'arène, hors de vue : chaque joueur en anime une copie (Scene, Finale)
local WAITING = { "ProfessorMidnight", "NewYearShatter" }
local BELOW = 200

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

-- Une copie d'un modèle de ServerStorage/NewYear (tools/sculpt/install.lua) : son pivot est le centre du sol de l'arène
local function given(name: string, center: CFrame): Model?
	local folder = ServerStorage:FindFirstChild("NewYear")
	local source = folder and folder:FindFirstChild(name)
	if not source or not source:IsA("Model") then
		return nil
	end
	local made = source:Clone()
	made:PivotTo(center)
	return made
end

-- La vraie arène : tout est du décor, sauf son sol
local function scenery(center: CFrame): Model?
	local made = given("NewYearArena", center)
	if not made then
		return nil
	end
	local ground = made:FindFirstChild(GROUND, true)
	if not ground or not ground:IsA("BasePart") or not ground.CanCollide then
		warn(`[BossService] NewYearArena : sol « {GROUND} » absent ou traversable, arène provisoire`)
		return nil
	end
	return made
end

-- Le vrai titan. Sans lui, chaque joueur dessine le corps provisoire à la place (BossController/StandIn)
local function titan(center: CFrame): Model?
	local made = given("MidnightMachine", center)
	if not made then
		return nil
	end
	local found: { [string]: BasePart } = {}
	for _, item in made:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
			local words = string.split(item.Name, "__")
			if words[1] == "Titan" and words[2] and not found[words[2]] then
				found[words[2]] = item
			end
		end
	end
	for _, piece in PIECES do
		if not found[piece] then
			warn(`[BossService] MidnightMachine : pièce « Titan__{piece} » absente, géant provisoire`)
			return nil
		end
	end
	local wrist = center * BossScene.Joints.WristL
	if (found.HandL.Position - wrist).Magnitude > OFF + found.HandL.Size.Magnitude / 2 then
		warn("[BossService] MidnightMachine : son pivot n'est pas au centre du sol de l'arène, géant provisoire")
		return nil
	end
	return made
end

-- Sol et décor provisoires
local function blocks(model: Model, center: CFrame)
	local cfg = Boss.Arena
	disc(model, "Apron", center, cfg.Radius + APRON, -1, 2, RIM)
	disc(model, "Floor", center, cfg.Radius, 0, 3, FLOOR)
	disc(model, "Inner", center, cfg.Radius * 0.62, 0.05, 0.1, FLOOR_INNER)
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
end

function Arena.build(): Model
	local cfg = Boss.Arena
	local center = CFrame.new(cfg.X, cfg.Y, cfg.Z)
	local model = Instance.new("Model")
	model.Name = "BossArena"
	model.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer

	local decor = scenery(center)
	if decor then
		decor.Parent = model
	else
		blocks(model, center)
	end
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
	local boss = titan(center)
	if boss then
		boss.Parent = model
	end
	for _, name in WAITING do
		local spare = given(name, center * CFrame.new(0, -BELOW, 0))
		if spare then
			spare.Parent = model
		end
	end

	model:SetAttribute("Parts", #model:GetDescendants())
	model.Parent = Workspace
	return model
end

return Arena
