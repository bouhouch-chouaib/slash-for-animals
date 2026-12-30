--!strict
-- Règles des résolutions 2027 (Config/NewYear). Module pur, sans require : la config est passée en argument.

export type Save = {
	Counts: { [string]: number }, -- avancement de chaque résolution
	Claimed: number, -- récompenses déjà prises, dans l'ordre
}
type Quest = { Id: string, Goal: number }
type Step = { Done: number }
type Pet = { Id: string, Chances: { [string]: number } }

local NewYearMath = {}

function NewYearMath.countOf(save: Save?, quest: Quest): number
	return math.min(if save then save.Counts[quest.Id] or 0 else 0, quest.Goal)
end

function NewYearMath.isDone(save: Save?, quest: Quest): boolean
	return NewYearMath.countOf(save, quest) >= quest.Goal
end

-- Résolutions tenues
function NewYearMath.done(save: Save?, quests: { Quest }): number
	local count = 0
	for _, quest in quests do
		count += if NewYearMath.isDone(save, quest) then 1 else 0
	end
	return count
end

-- Avance une résolution ; rend : elle a bougé, elle vient d'être tenue
function NewYearMath.add(save: Save, quest: Quest, amount: number): (boolean, boolean)
	local before = NewYearMath.countOf(save, quest)
	if before >= quest.Goal or amount <= 0 then
		return false, false
	end
	local after = math.min(before + math.floor(amount), quest.Goal)
	save.Counts[quest.Id] = after
	return after > before, after >= quest.Goal
end

-- La prochaine récompense, si elle est gagnée. Prises dans l'ordre
function NewYearMath.claimable(save: Save?, quests: { Quest }, steps: { Step }): number?
	local next = (if save then save.Claimed else 0) + 1
	local step = steps[next]
	return if step and NewYearMath.done(save, quests) >= step.Done then next else nil
end

-- L'animal de 2027 qui sort de l'œuf : un qu'il n'a pas. « Rarest » : le plus rare de cet œuf ; sinon au hasard, selon
-- leurs chances. nil : il les a tous. `roll` : entre 0 et 1
function NewYearMath.missing(
	index: { [string]: boolean },
	pets: { Pet },
	egg: string,
	pick: string,
	roll: number
): string?
	local left: { Pet }, total = {}, 0
	local rarest: Pet? = nil
	for _, pet in pets do
		local chance = pet.Chances[egg] or 0
		if index[pet.Id] or chance <= 0 then
			continue
		end
		table.insert(left, pet)
		total += chance
		if not rarest or chance < (rarest.Chances[egg] or 0) then
			rarest = pet
		end
	end
	if not rarest then
		return nil
	end
	if pick == "Rarest" then
		return rarest.Id
	end
	local from = 0
	for _, pet in left do
		from += pet.Chances[egg] / total
		if roll < from then
			return pet.Id
		end
	end
	return left[#left].Id
end

return NewYearMath
