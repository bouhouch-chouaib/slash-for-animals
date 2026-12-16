--!strict
-- Donne l'animal d'un œuf déjà tiré (coffres : QuestService ; boutique : MonetizationService) : il va dans le sac, son
-- espèce entre dans l'Index. Rend ce que le client doit montrer à l'éclosion.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Animals = require(ReplicatedStorage.Config.Animals)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local PlotMath = require(ReplicatedStorage.Shared.PlotMath)
local DataService = require(ServerScriptService.Services.DataService)
local PlotService = require(ServerScriptService.Services.PlotService)

export type EggGift = {
	uid: string,
	id: string,
	mutation: string,
	size: string,
	oneIn: number,
	income: number,
	newSpecies: boolean,
}

local EggService = {}

-- `zone` : biome dont dépend le revenu d'un animal hors biome (Shared/PlotMath)
function EggService:Give(
	player: Player,
	id: string,
	mutation: string,
	size: string,
	oneIn: number,
	zone: string
): EggGift?
	local data = DataService:GetData(player)
	local uid = PlotService:GiveAnimal(player, id, mutation, size, oneIn, zone)
	if not data or not uid then
		return nil
	end
	local newSpecies = data.Index[id] ~= true
	if newSpecies then
		data.Index[id] = true
		DataService:Replicate(player, "Index")
	end
	return {
		uid = uid,
		id = id,
		mutation = mutation,
		size = size,
		oneIn = oneIn,
		income = PlotMath.animalIncome(data.Animals[uid], Animals, Rolls),
		newSpecies = newSpecies,
	}
end

return EggService
