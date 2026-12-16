--!strict
-- Hasard des animaux mystère (doc 02 §14). Module pur, sans require : Config/Mystery est passé en argument.

export type Guest = { Id: string, Weight: number, Draw: number }

local MysteryMath = {}

-- Nombre tiré entre les deux bornes, toutes aussi probables
function MysteryMath.between(range: { number }, random: () -> number): number
	return range[1] + (range[2] - range[1]) * random()
end

-- Celui qui vient, selon les poids
function MysteryMath.pick(list: { Guest }, random: () -> number): Guest
	local total = 0
	for _, guest in list do
		total += guest.Weight
	end
	local roll = random() * total
	for _, guest in list do
		roll -= guest.Weight
		if roll < 0 then
			return guest
		end
	end
	return list[#list]
end

-- Index du biome où il surgit. `unlocked` : dernier biome débloqué de chaque joueur présent ; on tire un joueur, puis
-- l'un de ses `last` derniers biomes. Personne : le premier biome
function MysteryMath.biome(unlocked: { number }, last: number, random: () -> number): number
	if #unlocked == 0 then
		return 1
	end
	local top = unlocked[math.min(math.floor(random() * #unlocked) + 1, #unlocked)]
	local choices = math.min(last, top)
	return top - math.min(math.floor(random() * choices), choices - 1)
end

return MysteryMath
