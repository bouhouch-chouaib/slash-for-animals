--!strict
-- Animal posé sur un plot, vu du serveur : un simple repère invisible qui porte ses attributs (Uid, AnimalId,
-- Mutation, Size, Candy, Income, Height). Chaque client dessine l'animal chez lui et l'y fait se promener (PlotController) :
-- il peut ainsi le montrer en petit (réglage du joueur), et rien ne se démonte quand on s'éloigne (streaming).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProvisionalAnimal = require(ReplicatedStorage.Shared.ProvisionalAnimal)
local Types = require(ReplicatedStorage.Shared.Types)

local AnimalModel = {}

function AnimalModel.build(uid: string, record: Types.AnimalRecord, income: number, pivot: CFrame): Model
	local model = Instance.new("Model")
	model.Name = uid
	-- Toujours connu des clients, même s'ils arrivent ou sont loin
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.one * 0.2
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CastShadow = false
	root.CFrame = pivot
	root.Parent = model
	model.PrimaryPart = root
	model:SetAttribute("Uid", uid)
	model:SetAttribute("AnimalId", record.Id)
	model:SetAttribute("Mutation", record.Mutation)
	model:SetAttribute("Size", record.Size)
	model:SetAttribute("Candy", record.Candy == true)
	model:SetAttribute("Income", income)
	model:SetAttribute("Height", ProvisionalAnimal.height(record.Id, record.Size, "Caught"))
	return model
end

return AnimalModel
