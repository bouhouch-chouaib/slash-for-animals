--!strict
-- Calendrier des événements météo (doc 02 §14). Module pur, sans require : Config/Weather est passé en argument.

export type Config = {
	Cycle: number,
	Active: number,
	List: { any },
	Guests: {
		First: number,
		Every: number,
		Stay: number,
		MinStay: number,
		RareChance: number,
		Draw: { Common: number, Rare: number },
	},
}
export type Moment = {
	Event: string?, -- événement en cours
	EndsAt: number, -- sa fin (0 sans événement)
	Next: string, -- le prochain
	NextAt: number,
}
export type Visit = { Id: string, Rare: boolean, At: number, Until: number } -- secondes depuis le début

local WeatherMath = {}

-- Ce qui se passe à cette heure (secondes) : l'événement occupe la fin de chaque cycle, chacun son tour
function WeatherMath.at(now: number, cfg: Config): Moment
	local cycle = math.floor(now / cfg.Cycle)
	local start = (cycle + 1) * cfg.Cycle - cfg.Active
	local function name(index: number): string
		return cfg.List[index % #cfg.List + 1].Id
	end
	if now >= start then
		return {
			Event = name(cycle),
			EndsAt = start + cfg.Active,
			Next = name(cycle + 1),
			NextAt = start + cfg.Cycle,
		}
	end
	return { Event = nil, EndsAt = 0, Next = name(cycle), NextAt = start }
end

-- Apparitions d'un événement de `seconds` secondes. Le rare vient au moins une fois.
function WeatherMath.visits(
	guests: { { Id: string, Rare: boolean } },
	seconds: number,
	cfg: Config,
	random: () -> number
): { Visit }
	local plan = cfg.Guests
	local commons, rares = {}, {}
	for _, guest in guests do
		table.insert(if guest.Rare then rares else commons, guest)
	end
	local visits: { Visit } = {}
	local at = plan.First
	while at + plan.MinStay <= seconds do
		local pool = if random() < plan.RareChance then rares else commons
		local guest = pool[math.min(math.floor(random() * #pool) + 1, #pool)]
		table.insert(visits, {
			Id = guest.Id,
			Rare = guest.Rare,
			At = at,
			Until = math.min(at + plan.Stay, seconds),
		})
		at += plan.Every
	end
	local seen = false
	for _, visit in visits do
		seen = seen or visit.Rare
	end
	if not seen and #visits > 0 then
		local visit = visits[math.min(math.floor(random() * #visits) + 1, #visits)]
		visit.Id, visit.Rare = rares[1].Id, true
	end
	return visits
end

-- Chance d'un tirage de tomber sur l'invité
function WeatherMath.drawChance(rare: boolean, cfg: Config): number
	return if rare then cfg.Guests.Draw.Rare else cfg.Guests.Draw.Common
end

-- Cote d'une espèce du biome quand un invité prend une part `chance` des tirages
function WeatherMath.shared(oneIn: number, chance: number): number
	return oneIn / (1 - chance)
end

-- Sniper : place de l'invité parmi `ranks` (rangs des animaux tirés), nil s'il ne vient pas. Un tirage par animal ;
-- il ne prend jamais la place du seul animal courant (rang ≤ `common`).
function WeatherMath.preySlot(ranks: { number }, common: number, chance: number, random: () -> number): number?
	if random() >= 1 - (1 - chance) ^ #ranks then
		return nil
	end
	local low = 0
	for _, rank in ranks do
		low += if rank <= common then 1 else 0
	end
	local free = {}
	for index, rank in ranks do
		if rank > common or low > 1 then
			table.insert(free, index)
		end
	end
	return if #free > 0 then free[math.min(math.floor(random() * #free) + 1, #free)] else nil
end

return WeatherMath
