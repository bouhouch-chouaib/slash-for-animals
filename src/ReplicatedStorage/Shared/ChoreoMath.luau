--!strict
-- Choix des phrases d'une chorégraphie d'entraînement et lecture de ses repères (Config/Choreo,
-- Config/ChoreoClips). Module pur, sans require : testé par EconomyTest.

export type PhraseLike = { Clip: string, From: number, Replaces: string? }
export type EventLike = { Name: string, Time: number }

local ChoreoMath = {}

-- Phrases jouables à cette série : celles débloquées (From <= série), moins celles qu'une phrase
-- débloquée remplace
function ChoreoMath.available(phrases: { PhraseLike }, streak: number): { string }
	local replaced: { [string]: boolean } = {}
	for _, phrase in phrases do
		if phrase.Replaces and streak >= phrase.From then
			replaced[phrase.Replaces] = true
		end
	end
	local out = {}
	for _, phrase in phrases do
		if streak >= phrase.From and not replaced[phrase.Clip] then
			table.insert(out, phrase.Clip)
		end
	end
	return out
end

-- Tirage au hasard (u entre 0 et 1), jamais deux fois la même d'affilée quand il y a le choix
function ChoreoMath.pick(options: { string }, last: string?, u: number): string?
	local pool = {}
	for _, name in options do
		if name ~= last then
			table.insert(pool, name)
		end
	end
	if #pool == 0 then
		pool = options
	end
	if #pool == 0 then
		return nil
	end
	local index = math.clamp(math.floor(math.clamp(u, 0, 1) * #pool) + 1, 1, #pool)
	return pool[index]
end

-- Palier de puissance de cette série : le dernier de la liste (rangée par From) qu'elle atteint
function ChoreoMath.tier(powers: { { From: number } }, streak: number): number
	local tier = 1
	for index, power in powers do
		if streak >= power.From then
			tier = index
		end
	end
	return tier
end

-- Repères franchis quand la lecture passe de `from` (exclu) à `to` (inclus), dans l'ordre
function ChoreoMath.crossed(events: { EventLike }, from: number, to: number): { EventLike }
	local out = {}
	for _, event in events do
		if event.Time > from and event.Time <= to then
			table.insert(out, event)
		end
	end
	return out
end

-- Un impact : coup normal ou finition d'une phrase
function ChoreoMath.isHit(name: string): boolean
	return name == "Hit" or name == "Heavy"
end

-- Temps entre `after` et le prochain repère `name` (nil s'il n'y en a pas)
function ChoreoMath.timeUntil(events: { EventLike }, after: number, name: string): number?
	for _, event in events do
		if event.Name == name and event.Time > after then
			return event.Time - after
		end
	end
	return nil
end

return ChoreoMath
