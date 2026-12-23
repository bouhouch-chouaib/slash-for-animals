--!strict
-- Objets d'un event de saison dans le lobby (Config/Season.Props), posés chez le joueur pendant l'event seulement : la
-- place n'est jamais modifiée. Le grand sapin peut s'éteindre et se rallumer étage par étage (SleighController).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Season = require(ReplicatedStorage.Config.Season)
local Sleigh = require(ReplicatedStorage.Config.Sleigh)
local World = require(ReplicatedStorage.Config.World)
local SeasonModels = require(ReplicatedStorage.Shared.SeasonModels)

type Light = { Part: BasePart, Rank: number, Color: Color3 }

local SeasonController = {}

local DIM = Color3.fromRGB(38, 40, 58)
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

local function place()
	clear()
	local season = Season.ById[Workspace:GetAttribute("Season") or ""]
	if not season then
		return
	end
	local into = Instance.new("Folder")
	into.Name = "Season"
	for _, prop in season.Props do
		local model = SeasonModels.build(Sleigh.Folder, prop.Name, prop.Height)
		if not model then
			continue -- modèle pas encore dans la place
		end
		model:PivotTo(CFrame.new(prop.X, World.Hub.FloorY, prop.Z) * CFrame.Angles(0, math.rad(prop.Yaw), 0))
		for _, part in model:GetDescendants() do
			local rank = if part:IsA("BasePart") then rankOf(part.Name) else nil
			if rank then
				table.insert(lights, { Part = part :: BasePart, Rank = rank, Color = (part :: BasePart).Color })
			end
		end
		model.Parent = into
	end
	into.Parent = Workspace
	folder = into
	shownRank = -1
	SeasonController:LightTree(1)
end

function SeasonController:Start()
	place()
	Workspace:GetAttributeChangedSignal("Season"):Connect(place)
end

return SeasonController
