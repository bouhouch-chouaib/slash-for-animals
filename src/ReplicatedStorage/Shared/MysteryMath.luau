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

return MysteryMath
