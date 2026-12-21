--!strict
-- Commande de debug /clip (DebugService) : lit ses mots, dans n'importe quel ordre, et complète ce qui manque.
--   Espèce : sans elle, la plus rare du dernier biome ouvert.
--   Biome : sans lui, le plus lointain où cette espèce passe (Animals.forZone).
--   Taille et mutation : sans elles, les plus grandes de Config/Rolls.
-- Module pur, dépendances passées en paramètre (testé par RollTest).

local ClipMath = {}

export type Clip = { Species: string, Zone: string, Size: string, Mutation: string }

export type Deps = {
	Animals: any,
	Zones: any,
	Rolls: any,
	lastZone: number, -- dernier biome ouvert (Zones.lastPlayableIndex)
}

-- Clé d'une table de config sans tenir compte de la casse ("colossal" → "Colossal")
local function matchKey(source: { [string]: any }, text: string): string?
	local lower = string.lower(text)
	for key in source do
		if string.lower(key) == lower then
			return key
		end
	end
	return nil
end

local function passes(Animals: any, speciesId: string, zoneId: string): boolean
	for _, animal in Animals.forZone(zoneId) do
		if animal.Id == speciesId then
			return true
		end
	end
	return false
end

-- Renvoie le clip à tourner, ou nil si un mot n'est pas reconnu ou si l'espèce ne passe pas dans ce biome
function ClipMath.resolve(args: { string }, deps: Deps): Clip?
	local Animals, Zones, Rolls = deps.Animals, deps.Zones, deps.Rolls
	local species, zone, size, mutation: string? = nil, nil, nil, nil
	for _, arg in args do
		if arg ~= "" then
			local s, z = matchKey(Animals.ById, arg), matchKey(Zones.ById, arg)
			local sz, m = matchKey(Rolls.SizeById, arg), matchKey(Rolls.MutationById, arg)
			if not (s or z or sz or m) then
				return nil
			end
			species, zone, size, mutation = s or species, z or zone, sz or size, m or mutation
		end
	end

	-- Un biome qu'on peut viser : ouvert, pas au-delà du dernier
	if zone and Zones.ById[zone].Index > deps.lastZone then
		return nil
	end
	if not species then
		local crowd = Animals.forZone(zone or Zones.List[deps.lastZone].Id)
		species = crowd[#crowd].Id
	end
	if zone then
		if not passes(Animals, species :: string, zone) then
			return nil
		end
	else
		for index = deps.lastZone, 1, -1 do
			if passes(Animals, species :: string, Zones.List[index].Id) then
				zone = Zones.List[index].Id
				break
			end
		end
		if not zone then
			return nil -- animal d'événement : il n'a pas de biome où le lancer peut l'attendre
		end
	end

	return {
		Species = species :: string,
		Zone = zone :: string,
		Size = size or Rolls.Sizes[#Rolls.Sizes].Id,
		Mutation = mutation or Rolls.Mutations[#Rolls.Mutations].Id,
	}
end

return ClipMath
