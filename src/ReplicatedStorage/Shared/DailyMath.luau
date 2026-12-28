--!strict
-- Calculs de la flamme du jour (Config/Daily) : œuf prêt ou non, jours perdus, quel œuf et quel bonus. Module pur,
-- partagé : le serveur décide avec son heure, le client s'en sert seulement pour l'affichage.

export type State = {
	Day: number, -- jour UTC où la flamme a été ravivée (0 : jamais allumée)
	Streak: number, -- jours de flamme
	Best: number, -- sa plus longue flamme
}
export type View = {
	Ready: boolean, -- l'œuf attend
	At: number, -- heure (os.time) où il est prêt
	Streak: number, -- jours de flamme quand l'œuf aura éclos
	Lit: number, -- jours de flamme maintenant ; 0 : pas encore allumée
	Lost: number, -- jours perdus depuis la dernière fois
}
type Egg = { Id: string, Every: number?, From: number? }

local DailyMath = {}

-- Où en est la flamme à l'heure `now`. `notBefore` : heure avant laquelle l'œuf n'est jamais prêt (premier œuf)
function DailyMath.view(state: State, notBefore: number, now: number, daySeconds: number, weaken: number): View
	local today = now // daySeconds
	if state.Day <= 0 then
		return { Ready = now >= notBefore, At = notBefore, Streak = 1, Lit = 0, Lost = 0 }
	end
	local at = math.max((state.Day + 1) * daySeconds, notBefore)
	local had = math.max(state.Streak, 1)
	-- Négatif : l'horloge d'un autre serveur était un peu en avance
	local missed = math.max(today - state.Day - 1, 0)
	local lit = math.max(had - missed * weaken, 1)
	return { Ready = now >= at, At = at, Streak = lit + 1, Lit = lit, Lost = had - lit }
end

-- Fin du tutoriel : la flamme est allumée, et l'œuf jamais prêt avant `least` secondes (Config/BaseEgg)
function DailyMath.light(now: number, daySeconds: number, least: number): (State, number)
	return { Day = now // daySeconds, Streak = 1, Best = 1 }, now + least
end

-- Sauvegardes d'avant la flamme : `Best` n'existait pas ; et celui qui attendait l'œuf du lendemain avait commencé la
-- veille du jour promis
function DailyMath.migrate(state: State, notBefore: number, daySeconds: number)
	if state.Day <= 0 and notBefore > 0 then
		state.Day = notBefore // daySeconds - 1
		state.Streak = 1
	end
	state.Best = math.max(state.Best, state.Streak)
end

-- L'œuf du jour `streak` de la flamme ; `best` : la plus longue, avant celui-là
function DailyMath.egg(streak: number, best: number, eggs: { any }): any
	for _, egg in eggs :: { Egg } do
		if egg.Every then
			if streak % egg.Every == 0 and streak > best then
				return egg
			end
		elseif streak >= (egg.From or 1) then
			return egg
		end
	end
	return eggs[#eggs]
end

-- Jours à attendre, à partir du jour `from`, avant un grand œuf (0 : ce jour-là)
function DailyMath.untilBig(from: number, best: number, eggs: { any }): number
	local day = math.max(from, 1)
	while not DailyMath.egg(day, best, eggs).Every do
		day += 1
	end
	return day - math.max(from, 1)
end

-- Premier jour de la frise où se trouve une flamme de `lit` jours
function DailyMath.page(lit: number, length: number): number
	return (math.max(lit, 1) - 1) // length * length + 1
end

-- Part de gain en plus pour une flamme de `streak` jours
function DailyMath.bonus(streak: number, steps: { { From: number, Share: number } }): number
	local share = 0
	for _, step in steps do
		if streak >= step.From then
			share = math.max(share, step.Share)
		end
	end
	return share
end

-- Prochain jour où le bonus monte ; nil : déjà au plus haut
function DailyMath.nextBonus(streak: number, steps: { { From: number, Share: number } }): number?
	local share = DailyMath.bonus(streak, steps)
	for _, step in steps do
		if step.From > streak and step.Share > share then
			return step.From
		end
	end
	return nil
end

return DailyMath
