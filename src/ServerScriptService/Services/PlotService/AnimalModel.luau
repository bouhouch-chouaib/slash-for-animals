--!strict
-- Animal posé sur un plot : modèle PROVISOIRE en blocs (Config/Provisional), à la bonne taille,
-- couleur de rareté ou teinte de mutation. Remplacé par les modèles voxel à l'étape 9.
-- Les attributs (Uid, AnimalId, Mutation, Size, Income) sont lus par le PlotController du client.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Animals = require(ReplicatedStorage.Config.Animals)
local Provisional = require(ReplicatedStorage.Config.Provisional)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Theme = require(ReplicatedStorage.Config.Theme)
local Blocks = require(ReplicatedStorage.Shared.Blocks)
local Types = require(ReplicatedStorage.Shared.Types)

local AnimalModel = {}

function AnimalModel.build(uid: string, record: Types.AnimalRecord, income: number, pivot: CFrame): Model
	local look = Provisional.Animal
	local animal = Animals.ById[record.Id]
	local size = Rolls.SizeById[record.Size]

	local main = Color3.fromHex(look.MutationTint[record.Mutation] or Theme.Rarity[animal.Rarity])
	local colors = { Main = main, Dark = main:Lerp(Color3.new(0, 0, 0), look.DarkenLegs) }
	local rainbow = look.RainbowTints

	local model = Blocks.build(uid, look.Blocks, pivot, {
		Scale = look.Height * size.Scale,
		Colors = colors,
		ColorAt = if record.Mutation == "Rainbow"
			then function(index: number, block): Color3?
				-- Une teinte par bloc ; les yeux gardent leur couleur
				if block.Color == "Main" or block.Color == "Dark" then
					return Color3.fromHex(rainbow[(index - 1) % #rainbow + 1])
				end
				return nil
			end
			else nil,
		CanCollide = false,
	})

	model:SetAttribute("Uid", uid)
	model:SetAttribute("AnimalId", record.Id)
	model:SetAttribute("Mutation", record.Mutation)
	model:SetAttribute("Size", record.Size)
	model:SetAttribute("Income", income)
	return model
end

return AnimalModel
