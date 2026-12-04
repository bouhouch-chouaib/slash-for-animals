--!strict
-- Animal PROVISOIRE en blocs (Config/Provisional), à la bonne taille : hauteur selon le rang de
-- l'espèce × échelle de la taille tirée. Couleur de rareté, ou teinte de mutation.
-- Sert aux animaux posés sur les plots (serveur) et à ceux du couloir (client).
-- Remplacé par les modèles voxel à l'étape 9.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Animals = require(ReplicatedStorage.Config.Animals)
local Provisional = require(ReplicatedStorage.Config.Provisional)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Theme = require(ReplicatedStorage.Config.Theme)
local Blocks = require(script.Parent.Blocks)

local ProvisionalAnimal = {}

-- Hauteur en studs d'un animal de cette espèce et de cette taille
function ProvisionalAnimal.height(animalId: string, sizeId: string?): number
	local look = Provisional.Animal
	local animal = Animals.ById[animalId]
	local size = Rolls.SizeById[sizeId or "Normal"]
	local base = look.RankHeight[math.clamp(animal.Rank + 1, 1, #look.RankHeight)]
	return base * (if size then size.Scale else 1)
end

function ProvisionalAnimal.build(
	name: string,
	animalId: string,
	mutation: string?,
	sizeId: string?,
	pivot: CFrame
): Model
	local look = Provisional.Animal
	local animal = Animals.ById[animalId]
	assert(animal, `Espèce inconnue : {animalId}`)

	local main = Color3.fromHex(look.MutationTint[mutation or "None"] or Theme.Rarity[animal.Rarity])
	local colors = { Main = main, Dark = main:Lerp(Color3.new(0, 0, 0), look.DarkenLegs) }
	local rainbow = look.RainbowTints

	return Blocks.build(name, look.Blocks, pivot, {
		Scale = ProvisionalAnimal.height(animalId, sizeId),
		Colors = colors,
		ColorAt = if mutation == "Rainbow"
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
end

return ProvisionalAnimal
