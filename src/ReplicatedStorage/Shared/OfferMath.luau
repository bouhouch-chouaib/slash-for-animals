--!strict
-- À qui proposer quoi (Config/Products, Moments). Module pur, sans require, commun au serveur (qui vérifie) et au
-- client (qui affiche).

type Animal = { Id: string, Rank: number }

local OfferMath = {}

-- Mutation suivante, ou nil : `last` est la meilleure qui se vende
function OfferMath.nextMutation(current: string, mutations: { { Id: string } }, last: string): string?
	local past = false
	for _, mutation in mutations do
		if past then
			return mutation.Id
		end
		if mutation.Id == last then
			return nil
		end
		past = mutation.Id == current
	end
	return nil
end

-- Espèces d'un biome qui manquent à l'Index
function OfferMath.missing(animals: { Animal }, index: { [string]: boolean }): { Animal }
	local list = {}
	for _, animal in animals do
		if index[animal.Id] ~= true then
			table.insert(list, animal)
		end
	end
	return list
end

-- Produit qui vend l'appât de cette espèce : « LureLast » pour le plus rare du biome ; nil s'il en manque trop
function OfferMath.lure(
	id: string,
	animals: { Animal },
	index: { [string]: boolean },
	cfg: { Missing: number, LastRank: number }
): string?
	local missing = OfferMath.missing(animals, index)
	if #missing > cfg.Missing then
		return nil
	end
	for _, animal in missing do
		if animal.Id == id then
			return if animal.Rank >= cfg.LastRank then "LureLast" else "Lure"
		end
	end
	return nil
end

-- Secondes qui restent au pack de départ (0 : pas proposé)
function OfferMath.starterLeft(starter: { Since: number, Bought: boolean }?, now: number, seconds: number): number
	if not starter or starter.Bought or starter.Since <= 0 then
		return 0
	end
	return math.max(starter.Since + seconds - now, 0)
end

type Outcome = { Id: string, P: number }
type Egg = {
	Animals: { Outcome }?,
	Ranks: { { Rank: number, P: number } }?,
	Mutations: { Outcome },
	Sizes: { Outcome },
}

-- Une issue, selon les parts de la table (leur total n'a pas besoin de faire 1), et sa vraie chance
local function pick(outcomes: { Outcome }, random: () -> number): (string, number)
	local total = 0
	for _, outcome in outcomes do
		total += outcome.P
	end
	local at = random() * total
	for _, outcome in outcomes do
		at -= outcome.P
		if at < 0 then
			return outcome.Id, outcome.P / total
		end
	end
	local last = outcomes[#outcomes]
	return last.Id, last.P / total
end

-- Espèces qu'un œuf de la boutique peut donner. `residents` : ceux du meilleur biome du joueur, du plus commun au plus
-- rare (Animals.forZone)
function OfferMath.species(egg: Egg, residents: { { Id: string } }): { Outcome }
	if egg.Animals then
		return egg.Animals
	end
	local list = {}
	for index, rank in egg.Ranks or {} do
		list[index] = { Id = residents[math.min(rank.Rank + 1, #residents)].Id, P = rank.P }
	end
	return list
end

-- Ce qui sort d'un œuf de la boutique : espèce, mutation, taille, et sa cote « 1 sur N »
function OfferMath.hatch(
	egg: Egg,
	residents: { { Id: string } },
	random: () -> number
): (string, string, string, number)
	local id, species = pick(OfferMath.species(egg, residents), random)
	local mutation, rare = pick(egg.Mutations, random)
	local size, big = pick(egg.Sizes, random)
	return id, mutation, size, 1 / (species * rare * big)
end

return OfferMath
