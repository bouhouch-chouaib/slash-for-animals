--!strict
-- Objets d'un event de saison dans le lobby (Config/Season.Props) et chemin de neige (Path), posés chez le joueur pendant l'event seulement : la
-- place n'est jamais modifiée. Le grand sapin peut s'éteindre et se rallumer étage par étage (SleighController).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Season = require(ReplicatedStorage.Config.Season)
local Sleigh = require(ReplicatedStorage.Config.Sleigh)
local World = require(ReplicatedStorage.Config.World)
local SeasonModels = require(ReplicatedStorage.Shared.SeasonModels)
local Signal = require(ReplicatedStorage.Shared.Signal)

type Light = { Part: BasePart, Rank: number, Color: Color3 }

local SeasonController = {}

SeasonController.Placed = Signal.new() -- () : les objets viennent d'être posés, ou enlevés

local DIM = Color3.fromRGB(38, 40, 58)
local TREE = "ChristmasTree"
local LAST = 6 -- étages de lumières ; l'étoile est au-dessus

local folder: Folder? = nil
local lights: { Light } = {}
local shownRank = -1

-- « BodyGlowA » et « BodyGlowB » : premier étage, puis C et D… ; « StarGlowA » : l'étoile
local function rankOf(name: string): number?
	local piece, letter = string.match(name, "^(%w-)Glow(%u)$")
	if not piece or not letter then
		return nil
	end
	return if piece == "Star" then LAST + 1 else (string.byte(letter) - 65) // 2 + 1
end

-- Les lumières du sapin, du bas (0 : tout est éteint) jusqu'à l'étoile (1 : tout brille)
function SeasonController:LightTree(share: number)
	local rank = math.floor(share * (LAST + 1) + 0.001)
	if rank == shownRank then
		return
	end
	shownRank = rank
	for _, light in lights do
		local on = light.Rank <= rank
		light.Part.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
		light.Part.Color = if on then light.Color else DIM
	end
end

local function clear()
	if folder then
		folder:Destroy()
		folder = nil
	end
	table.clear(lights)
end

local function slab(parent: Instance, size: Vector3, at: CFrame, color: string): BasePart
	local part = Instance.new("Part")
	part.Size = size
	part.CFrame = at
	part.Color = Color3.fromHex(color)
	part.Material = Enum.Material.Plastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

-- Points de la courbe (Catmull-Rom) à pas égal, chacun tourné vers le suivant
local function walk(points: { { number } }, step: number): { CFrame }
	local function at(index: number): Vector3
		local point = points[math.clamp(index, 1, #points)]
		return Vector3.new(point[1], World.Hub.FloorY, point[2])
	end
	local list: { CFrame } = {}
	local last = at(1)
	for index = 1, #points - 1 do
		local a, b, c, d = at(index - 1), at(index), at(index + 1), at(index + 2)
		for tick = 1, 40 do
			local t = tick / 40
			local spot = (b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t ^ 2 + (b * 3 - a - c * 3 + d) * t ^ 3)
				/ 2
			if (spot - last).Magnitude >= step then
				table.insert(list, CFrame.lookAt(last:Lerp(spot, 0.5), spot))
				last = spot
			end
		end
	end
	return list
end

-- Dalles de neige tassée, bordure en sucre d'orge, lampadaires au bord, tournés vers le chemin
local function pave(path: Season.Path, into: Instance)
	local curb, lamps = path.Curb, path.Lamps
	local walked, lit = 0, 0
	for index, at in walk(path.Points, path.Step) do
		local up = path.Height / 2 + 0.004 * (index % 2) -- deux dalles qui se croisent dans un virage ne clignotent pas
		slab(
			into,
			Vector3.new(path.Width, path.Height, path.Step * 1.12),
			at * CFrame.new(0, up, 0),
			path.Colors[index % 2 + 1]
		)
		for _, edge in { -1, 1 } do
			slab(
				into,
				Vector3.new(curb.Width, curb.Height, path.Step * 1.04),
				at * CFrame.new(edge * (path.Width + curb.Width) / 2, curb.Height / 2, 0),
				curb.Colors[index % 2 + 1]
			)
		end
		walked += path.Step
		local next = lamps.At[lit + 1]
		if next and walked >= next[1] then
			lit += 1
			local side = next[2]
			local lamp = SeasonModels.build(Sleigh.Folder, lamps.Name, lamps.Height)
			if lamp then
				-- Sa lanterne pend du côté -X de son repère : vers le chemin
				local spot = at * CFrame.new(side * lamps.Aside, 0, 0)
				lamp:PivotTo(spot * CFrame.Angles(0, if side > 0 then 0 else math.pi, 0))
				lamp.Parent = into
			end
		end
	end
end

local function place()
	clear()
	local season = Season.ById[Workspace:GetAttribute("Season") or ""]
	if not season then
		SeasonController.Placed:Fire()
		return
	end
	local into = Instance.new("Folder")
	into.Name = "Season"
	for _, prop in season.Props do
		local model = SeasonModels.build(Sleigh.Folder, prop.Name, prop.Height)
		if not model then
			continue -- modèle pas encore dans la place
		end
		model.Name = prop.Name
		model:PivotTo(CFrame.new(prop.X, World.Hub.FloorY, prop.Z) * CFrame.Angles(0, math.rad(prop.Yaw), 0))
		for _, part in model:GetDescendants() do
			local rank = if prop.Name == TREE and part:IsA("BasePart") then rankOf(part.Name) else nil
			if rank then
				table.insert(lights, { Part = part :: BasePart, Rank = rank, Color = (part :: BasePart).Color })
			end
		end
		model.Parent = into
		local solid = prop.Solid
		if solid then
			local block = slab(
				into,
				Vector3.new(solid[1], solid[2], solid[3]),
				model:GetPivot() * CFrame.new(0, solid[2] / 2, 0),
				"#FFFFFF"
			)
			block.Transparency = 1
			block.CanCollide = true
		end
	end
	if season.Path then
		pave(season.Path, into)
	end
	into.Parent = Workspace
	folder = into
	shownRank = -1
	SeasonController:LightTree(1)
	SeasonController.Placed:Fire()
end

-- Un objet de l'event posé dans le lobby
function SeasonController:Find(name: string): Model?
	local found = folder and folder:FindFirstChild(name)
	return if found and found:IsA("Model") then found else nil
end

function SeasonController:Start()
	place()
	Workspace:GetAttributeChangedSignal("Season"):Connect(place)
end

return SeasonController
