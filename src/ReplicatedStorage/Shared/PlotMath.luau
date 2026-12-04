--!strict
-- Calculs du plot (doc 05 §1, §8 ; doc 02 §10). Module pur, sans require : les tables de config
-- sont passées en argument, pour être testé hors de Studio.

export type Record = { Id: string, Mutation: string, Size: string, Placed: boolean, Slot: number? }
export type AnimalsConfig = { ById: { [string]: { Income: number } } }
export type RollsConfig = {
	MutationById: { [string]: { Mult: number } },
	SizeById: { [string]: { Mult: number } },
}

local PlotMath = {}

-- Revenu d'un animal en $/s : espèce × mutation × taille (0 si une clé est inconnue)
function PlotMath.animalIncome(record: Record, animals: AnimalsConfig, rolls: RollsConfig): number
	local animal = animals.ById[record.Id]
	local mutation = rolls.MutationById[record.Mutation]
	local size = rolls.SizeById[record.Size]
	if not (animal and mutation and size) then
		return 0
	end
	return animal.Income * mutation.Mult * size.Mult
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

function PlotMath.placedCount(owned: { [string]: Record }): number
	local count = 0
	for _, record in owned do
		if record.Placed then
			count += 1
		end
	end
	return count
end

-- Plus petit emplacement libre entre 1 et slotCount (nil si le plot est plein)
function PlotMath.firstFreeSlot(owned: { [string]: Record }, slotCount: number): number?
	local taken: { [number]: boolean } = {}
	for _, record in owned do
		if record.Placed and record.Slot then
			taken[record.Slot] = true
		end
	end
	for slot = 1, slotCount do
		if not taken[slot] then
			return slot
		end
	end
	return nil
end

-- Emplacement libre le plus proche : `distances[slot]` est la distance du joueur à chaque
-- emplacement. À égalité, le plus petit numéro. nil si le plot est plein.
function PlotMath.nearestFreeSlot(
	owned: { [string]: Record },
	slotCount: number,
	distances: { [number]: number }
): number?
	local taken: { [number]: boolean } = {}
	for _, record in owned do
		if record.Placed and record.Slot then
			taken[record.Slot] = true
		end
	end
	local best: number? = nil
	local bestDistance = math.huge
	for slot = 1, slotCount do
		local distance = distances[slot] or math.huge
		if not taken[slot] and (best == nil or distance < bestDistance) then
			best, bestDistance = slot, distance
		end
	end
	return best
end

-- Numéro d'un uid "a12" → 12 (départage stable des égalités)
local function uidNumber(uid: string): number
	return tonumber(string.match(uid, "%d+")) or 0
end

-- « Équiper le meilleur » : les `slotCount` animaux qui rapportent le plus, uid → emplacement.
-- Un animal déjà posé qui reste choisi garde son emplacement.
function PlotMath.bestPlacement(
	owned: { [string]: Record },
	slotCount: number,
	animals: AnimalsConfig,
	rolls: RollsConfig
): { [string]: number }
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

	local placement: { [string]: number } = {}
	local taken: { [number]: boolean } = {}
	local waiting = {}
	for rank = 1, math.min(slotCount, #uids) do
		local uid = uids[rank]
		local record = owned[uid]
		local slot = record.Slot
		if record.Placed and slot and slot >= 1 and slot <= slotCount and not taken[slot] then
			placement[uid] = slot
			taken[slot] = true
		else
			table.insert(waiting, uid)
		end
	end
	local nextSlot = 1
	for _, uid in waiting do
		while taken[nextSlot] do
			nextSlot += 1
		end
		placement[uid] = nextSlot
		taken[nextSlot] = true
	end
	return placement
end

return PlotMath
