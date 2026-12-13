--!strict
-- Animal à la bonne taille : hauteur de son espèce (Config/Animals) × échelle de la taille tirée.
-- Modèle fini s'il existe (Shared/AnimalRig) ; sinon animal PROVISOIRE en blocs (Config/Provisional),
-- couleur de rareté ou teinte de mutation.
-- Sert aux animaux posés sur les plots (serveur) et à ceux du couloir (client).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Animals = require(ReplicatedStorage.Config.Animals)
local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local Provisional = require(ReplicatedStorage.Config.Provisional)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Theme = require(ReplicatedStorage.Config.Theme)
local AnimalRig = require(script.Parent.AnimalRig)
local Blocks = require(script.Parent.Blocks)

local ProvisionalAnimal = {}

-- Où l'animal se trouve : « Lane » (couloir, taille vraie ; par défaut), « Base » (plot, suiveur) ou
-- « Reveal » (sorti de l'œuf : les géants restent dans l'image)
export type Place = "Lane" | "Base" | "Reveal"

-- Hauteur en studs d'un animal de cette espèce et de cette taille
function ProvisionalAnimal.height(animalId: string, sizeId: string?, place: Place?): number
	local size = Rolls.SizeById[sizeId or "Normal"]
	local scale = if size then size.Scale else 1
	if place == "Base" then
		return Animals.baseHeight(animalId) * scale
	end
	local height = Animals.ById[animalId].Height * scale
	local soft = Cinematic.Reveal.Giant
	if place == "Reveal" and height > soft.From then
		return soft.From + (height - soft.From) * soft.Keep
	end
	return height
end

function ProvisionalAnimal.build(
	name: string,
	animalId: string,
	mutation: string?,
	sizeId: string?,
	pivot: CFrame,
	place: Place?
): Model
	local look = Provisional.Animal
	local animal = Animals.ById[animalId]
	assert(animal, `Espèce inconnue : {animalId}`)
	local height = ProvisionalAnimal.height(animalId, sizeId, place)
	local finished = AnimalRig.build(name, animalId, mutation, height, pivot)
	if finished then
		return finished
	end

	local main = Color3.fromHex(look.MutationTint[mutation or "None"] or Theme.Rarity[animal.Rarity])
	local colors = { Main = main, Dark = main:Lerp(Color3.new(0, 0, 0), look.DarkenLegs) }
	local rainbow = look.RainbowTints

	return Blocks.build(name, look.Blocks, pivot, {
		Scale = height,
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
