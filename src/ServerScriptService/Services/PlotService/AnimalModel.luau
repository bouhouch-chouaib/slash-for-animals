--!strict
-- Animal posé sur un plot : modèle PROVISOIRE en blocs (Shared/ProvisionalAnimal), à la bonne
-- taille, couleur de rareté ou teinte de mutation. Remplacé par les modèles voxel à l'étape 9.
-- Les attributs (Uid, AnimalId, Mutation, Size, Income) sont lus par le PlotController du client.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProvisionalAnimal = require(ReplicatedStorage.Shared.ProvisionalAnimal)
local Types = require(ReplicatedStorage.Shared.Types)

local AnimalModel = {}

function AnimalModel.build(uid: string, record: Types.AnimalRecord, income: number, pivot: CFrame): Model
	local model = ProvisionalAnimal.build(uid, record.Id, record.Mutation, record.Size, pivot, "Base")
	model:SetAttribute("Uid", uid)
	model:SetAttribute("AnimalId", record.Id)
	model:SetAttribute("Mutation", record.Mutation)
	model:SetAttribute("Size", record.Size)
	model:SetAttribute("Income", income)
	return model
end

return AnimalModel
