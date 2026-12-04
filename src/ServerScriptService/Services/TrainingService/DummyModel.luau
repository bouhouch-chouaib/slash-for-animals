--!strict
-- Mannequin d'entraînement : modèle PROVISOIRE en blocs (Config/Provisional), remplacé par les
-- modèles voxel de ReplicatedStorage/Assets/Dummies à l'étape 9 bis.
-- Attributs lus par le client : DummyId, Debris, Strikes (compteur de coups de la session en cours).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dummies = require(ReplicatedStorage.Config.Dummies)
local Provisional = require(ReplicatedStorage.Config.Provisional)
local Blocks = require(ReplicatedStorage.Shared.Blocks)

local DummyModel = {}

function DummyModel.build(name: string, dummy: Dummies.Dummy, pivot: CFrame): Model
	local blocks = Provisional.Dummies[dummy.Id]
	assert(blocks, `Pas de modèle provisoire pour le mannequin {dummy.Id}`)
	local model = Blocks.build(name, blocks, pivot)
	model:SetAttribute("DummyId", dummy.Id)
	model:SetAttribute("Debris", dummy.Debris)
	model:SetAttribute("Strikes", 0)
	return model
end

return DummyModel
