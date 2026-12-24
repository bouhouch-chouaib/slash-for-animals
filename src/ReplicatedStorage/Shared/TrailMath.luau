--!strict
-- Traînées de récompense (doc 02 §13, doc 05 §11) : quand un biome est complet, et ce que rapportent les traînées
-- gagnées. Module pur, sans require.

export type TrailLike = { Zone: string, Stat: string, Bonus: number }
export type SpeciesByZone = { [string]: { { Id: string } } }

local TrailMath = {}

-- Toutes les espèces du biome sont capturées. `needed` : un biome dont les animaux arrivent par lots ne compte pas
-- comme complet tant qu'il n'a pas toutes ses espèces
function TrailMath.complete(index: { [string]: boolean }, species: { { Id: string } }?, needed: number): boolean
	if not species or #species < needed then
		return false
	end
	for _, animal in species do
		if not index[animal.Id] then
			return false
		end
	end
	return true
end

-- Biomes complets dont la traînée n'a pas encore été donnée, dans l'ordre du couloir
function TrailMath.earned(
	index: { [string]: boolean },
	unlocked: { [string]: boolean },
	trails: { TrailLike },
	speciesByZone: SpeciesByZone,
	needed: number
): { string }
	local found = {}
	for _, trail in trails do
		if not unlocked[trail.Zone] and TrailMath.complete(index, speciesByZone[trail.Zone], needed) then
			table.insert(found, trail.Zone)
		end
	end
	return found
end

-- Traînées d'event parmi les `claimed` premières récompenses prises de la quête (Config/SeasonQuest), pas encore données
function TrailMath.rewarded(claimed: number, steps: { { Trail: string? } }, unlocked: { [string]: boolean }): { string }
	local found = {}
	for index, step in steps do
		if index <= claimed and step.Trail and not unlocked[step.Trail] then
			table.insert(found, step.Trail)
		end
	end
	return found
end

-- Multiplicateur d'un gain (« Cash » ou « Range ») : les bonus de toutes les traînées gagnées s'ajoutent, équipées ou non
function TrailMath.multiplier(unlocked: { [string]: boolean }, trails: { TrailLike }, stat: string): number
	local bonus = 0
	for _, trail in trails do
		if trail.Stat == stat and unlocked[trail.Zone] then
			bonus += trail.Bonus
		end
	end
	return 1 + bonus
end

return TrailMath
