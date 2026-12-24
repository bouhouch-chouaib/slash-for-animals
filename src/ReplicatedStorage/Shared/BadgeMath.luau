--!strict
-- Quels badges un joueur mérite maintenant (Config/Badges). Module pur, sans require.

type Badge = {
	Id: string,
	Before: number?,
	Caught: number?,
	Mutation: string?,
	Gift: string?,
	OwnsMutation: string?,
	OwnsSize: string?,
	Slots: number?,
	Range: number?,
	AllSpecies: { string }?,
	AnySpecies: { string }?,
}
-- Ce qu'on lit dans sa sauvegarde (Types.PlayerData)
export type Save = {
	Range: number,
	PlotSlots: number,
	Index: { [string]: boolean },
	Animals: { [string]: { Mutation: string, Size: string } },
}
-- Mutation : celle de la prise qui vient d'avoir lieu ; Gift : l'event dont il ouvre un cadeau ; nil à l'arrivée du joueur
-- Save : nil pendant le spectacle d'une prise, pour ne pas dévoiler l'animal avant la fin
export type Facts = { Now: number, Caught: number, Mutation: string?, Gift: string?, Save: Save? }

local BadgeMath = {}

local function owns(save: Save, key: "Mutation" | "Size", value: string): boolean
	for _, animal in save.Animals do
		if (animal :: any)[key] == value then
			return true
		end
	end
	return false
end

-- Combien de ces espèces sont dans l'Index
local function known(save: Save, species: { string }): number
	local count = 0
	for _, id in species do
		if save.Index[id] then
			count += 1
		end
	end
	return count
end

-- Conditions lues dans la sauvegarde
local function saved(badge: Badge, save: Save?): boolean
	if
		not (badge.OwnsMutation or badge.OwnsSize or badge.Slots or badge.Range or badge.AllSpecies or badge.AnySpecies)
	then
		return true
	end
	if not save then
		return false
	end
	return (not badge.OwnsMutation or owns(save, "Mutation", badge.OwnsMutation))
		and (not badge.OwnsSize or owns(save, "Size", badge.OwnsSize))
		and (not badge.Slots or save.PlotSlots >= badge.Slots)
		and (not badge.Range or save.Range >= badge.Range)
		and (not badge.AllSpecies or known(save, badge.AllSpecies) == #badge.AllSpecies)
		and (not badge.AnySpecies or known(save, badge.AnySpecies) > 0)
end

function BadgeMath.earned(badges: { Badge }, facts: Facts): { Badge }
	local list = {}
	for _, badge in badges do
		if
			(not badge.Before or facts.Now < badge.Before)
			and (not badge.Caught or facts.Caught >= badge.Caught)
			and (not badge.Mutation or facts.Mutation == badge.Mutation)
			and (not badge.Gift or facts.Gift == badge.Gift)
			and saved(badge, facts.Save)
		then
			table.insert(list, badge)
		end
	end
	return list
end

return BadgeMath
