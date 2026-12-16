--!strict
-- Calculs du plot (doc 05 §1, §8 ; doc 02 §10). Module pur, sans require : les tables de config
-- sont passées en argument, pour être testé hors de Studio.

export type Record = { Id: string, Mutation: string, Size: string, Placed: boolean, Zone: string? }
export type AnimalsConfig = {
	ById: { [string]: { Income: number, Event: string? } },
	ZoneIncome: { [string]: number }?, -- revenu de base des biomes, pour les animaux d'événement
}
export type RollsConfig = {
	MutationById: { [string]: { Mult: number } },
	SizeById: { [string]: { Mult: number } },
}

local PlotMath = {}

-- Revenu d'une espèce avant mutation et taille ; un animal d'événement rapporte selon le biome où il a été pris
function PlotMath.speciesIncome(id: string, zone: string?, animals: AnimalsConfig): number
	local animal = animals.ById[id]
	if not animal then
		return 0
	end
	local zones = animals.ZoneIncome
	local base = if animal.Event and zones and zone then zones[zone] or 1 else 1
	return animal.Income * base
end

-- Revenu d'un animal en $/s : espèce × mutation × taille (0 si une clé est inconnue)
function PlotMath.animalIncome(record: Record, animals: AnimalsConfig, rolls: RollsConfig): number
	local mutation = rolls.MutationById[record.Mutation]
	local size = rolls.SizeById[record.Size]
	if not (mutation and size) then
		return 0
	end
	return PlotMath.speciesIncome(record.Id, record.Zone, animals) * mutation.Mult * size.Mult
end

-- Prix de revente : `sellSeconds` secondes de revenu, arrondi au dollar
function PlotMath.sellPrice(income: number, sellSeconds: number): number
	return math.floor(income * sellSeconds + 0.5)
end

-- Revenu total des animaux posés
function PlotMath.totalIncome(owned: { [string]: Record }, animals: AnimalsConfig, rolls: RollsConfig): number
	local total = 0
	for _, record in owned do
		if record.Placed then
			total += PlotMath.animalIncome(record, animals, rolls)
		end
	end
	return total
end

-- Argent gagné pendant `away` secondes d'absence, au dollar ; une horloge en retard ne donne rien
function PlotMath.offlineCash(income: number, away: number, cfg: { Share: number, MaxSeconds: number }): number
	return math.floor(income * cfg.Share * math.clamp(away, 0, cfg.MaxSeconds))
end

function PlotMath.placedCount(owned: { [string]: Record }): number
	local count = 0
	for _, record in owned do
		if record.Placed then
			count += 1
		end
	end
	return count
end

-- Reste-t-il de la place pour un animal de plus ?
function PlotMath.hasRoom(owned: { [string]: Record }, most: number): boolean
	return PlotMath.placedCount(owned) < most
end

-- Niveau de la base pour ce nombre de places (au moins 1)
function PlotMath.level(slots: number, levels: { { Slots: number } }): number
	local level = 1
	for index, entry in levels do
		if slots >= entry.Slots then
			level = index
		end
	end
	return level
end

-- Endroit de la base le plus proche de (x, z), à `margin` studs de la clôture. Repère de la base, centre en 0.
function PlotMath.clampSpot(x: number, z: number, half: number, margin: number): (number, number)
	local limit = half - margin
	return math.clamp(x, -limit, limit), math.clamp(z, -limit, limit)
end

-- Numéro d'un uid "a12" → 12 (départage stable des égalités)
local function uidNumber(uid: string): number
	return tonumber(string.match(uid, "%d+")) or 0
end

-- « Équiper le meilleur » : les `most` animaux qui rapportent le plus
function PlotMath.best(
	owned: { [string]: Record },
	most: number,
	animals: AnimalsConfig,
	rolls: RollsConfig
): { [string]: boolean }
	local uids = {}
	local income: { [string]: number } = {}
	for uid, record in owned do
		table.insert(uids, uid)
		income[uid] = PlotMath.animalIncome(record, animals, rolls)
	end
	table.sort(uids, function(a, b)
		if income[a] ~= income[b] then
			return income[a] > income[b]
		end
		return uidNumber(a) < uidNumber(b)
	end)

	local chosen: { [string]: boolean } = {}
	for rank = 1, math.min(most, #uids) do
		chosen[uids[rank]] = true
	end
	return chosen
end

return PlotMath
