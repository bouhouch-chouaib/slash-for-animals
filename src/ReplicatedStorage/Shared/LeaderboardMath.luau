--!strict
-- Calculs des classements du lobby. Module pur, sans require (testé par LeaderboardTest).

export type Entry = { UserId: number, Value: number }
export type Place = { Rank: number?, Value: number } -- Rank nil : au-delà des places lues

local LeaderboardMath = {}

-- Un OrderedDataStore ne garde que des entiers jusqu'à 9e18, et l'argent va bien plus loin : on enregistre son
-- logarithme, qui garde le même ordre. 1e12 : douze chiffres justes, sous la limite des entiers exacts
local SCALE = 1e12
local DIGITS = 9 -- chiffres gardés à la relecture : 5000 doit revenir 5000, pas 4999.99999

function LeaderboardMath.encode(value: number): number
	return math.floor(math.log10(math.max(value, 0) + 1) * SCALE + 0.5)
end

function LeaderboardMath.decode(stored: number): number
	local value = 10 ^ (stored / SCALE) - 1
	if value < 1e-6 then
		return 0
	end
	local factor = 10 ^ (DIGITS - math.floor(math.log10(value)))
	return math.floor(value * factor + 0.5) / factor
end

-- Classement mondial enregistré (`saved`) complété par les joueurs présents (`live`), dont la valeur est plus fraîche.
-- À égalité, le plus ancien compte passe devant : l'ordre ne change pas d'une mise à jour à l'autre
function LeaderboardMath.merge(saved: { Entry }, live: { Entry }): { Entry }
	local here: { [number]: boolean } = {}
	local all: { Entry } = {}
	for _, entry in live do
		here[entry.UserId] = true
		if entry.Value > 0 then
			table.insert(all, entry)
		end
	end
	for _, entry in saved do
		if not here[entry.UserId] and entry.Value > 0 then
			table.insert(all, entry)
		end
	end
	table.sort(all, function(a, b)
		if a.Value ~= b.Value then
			return a.Value > b.Value
		end
		return a.UserId < b.UserId
	end)
	return all
end

-- Place d'un joueur dans `all` ; `ranked` : nombre de places connues, au-delà le rang n'est pas sûr
function LeaderboardMath.place(all: { Entry }, userId: number, ranked: number): Place
	for rank, entry in all do
		if entry.UserId == userId then
			return { Rank = if rank <= ranked then rank else nil, Value = entry.Value }
		end
	end
	return { Value = 0 }
end

return LeaderboardMath
