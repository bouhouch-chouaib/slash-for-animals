--!strict
-- Calculs des quêtes du jour et des récompenses de coffre (Config/Quests). Module pur, sans require : les tables
-- de config sont passées en argument, pour être testé hors de Studio.

export type Quest = { Kind: string, Goal: number, Progress: number, Param: string }
export type State = {
	Day: number, -- jour UTC des quêtes en cours (0 : jamais tirées)
	Finished: number, -- coffres dont les 3 quêtes sont faites
	Claimed: { boolean }, -- coffres ouverts
	List: { Quest }, -- quêtes du coffre en cours (vide quand les 4 sont finis)
	Last: { string }, -- sortes du coffre d'avant : elles ne reviennent pas tout de suite
	Swaps: number, -- quêtes changées aujourd'hui (la première est gratuite)
}
-- Ce qu'on sait du joueur au moment du tirage
export type Player = {
	Zone: { Id: string, BaseIncome: number }, -- dernier biome débloqué
	Rarities: { string }, -- rareté de ses animaux, index 1 = rang 0
	StrikeGain: number, -- Range par coup de son mannequin
	StrikeSeconds: number,
	Income: number, -- $/s de sa base
}
export type Event = {
	Kind: string, -- Catch, Range, Bubbles, Earn, Sell
	Amount: number?,
	Zone: string?,
	Rarity: string?,
	Mutation: string?,
	Size: string?,
	Mode: string?,
	Exceptional: boolean?,
}
type Rng = () -> number

local QuestMath = {}

function QuestMath.day(now: number, daySeconds: number): number
	return now // daySeconds
end

-- Secondes avant le prochain jour
function QuestMath.timeLeft(now: number, daySeconds: number): number
	return daySeconds - now % daySeconds
end

-- Nombre rond à deux chiffres, vers le haut : 1 234 → 1 300
function QuestMath.nice(value: number): number
	if value <= 10 then
		return math.max(1, math.ceil(value - 1e-9))
	end
	local unit = 10 ^ (math.floor(math.log10(value) + 1e-9) - 1)
	return math.ceil(value / unit - 1e-9) * unit
end

-- Objectif d'une quête de cette sorte, pour ce joueur
function QuestMath.build(kind: string, goal: any, player: Player, cfg: any): Quest
	local amount, param = 0, ""
	if kind == "CatchZone" then
		amount, param = goal, player.Zone.Id
	elseif kind == "CatchRarity" then
		amount, param = goal.Amount, player.Rarities[goal.Rank + 1]
	elseif kind == "Size" then
		amount, param = goal.Amount, goal.Size
	elseif kind == "Range" then
		amount = QuestMath.nice(player.StrikeGain * goal / player.StrikeSeconds * cfg.TrainStreak)
	elseif kind == "Earn" then
		amount = QuestMath.nice(math.max(player.Income, player.Zone.BaseIncome) * goal)
	else
		amount = goal
	end
	return { Kind = kind, Goal = amount, Progress = 0, Param = param }
end

-- Tire les quêtes d'un coffre : une par famille, jamais la même sorte que dans le coffre d'avant
function QuestMath.draw(tier: number, last: { string }, player: Player, cfg: any, rng: Rng): { Quest }
	local list = {}
	for _, family in cfg.Families do
		local kinds = {}
		for _, kind in family do
			if not table.find(last, kind) then
				table.insert(kinds, kind)
			end
		end
		local kind = kinds[math.min(math.floor(rng() * #kinds) + 1, #kinds)]
		table.insert(list, QuestMath.build(kind, cfg.Tiers[tier].Goals[kind], player, cfg))
	end
	return list
end

-- Une autre quête de la même famille, à la place de la `index`ᵉ du coffre ; nil si la famille n'en a pas d'autre
function QuestMath.swap(tier: number, index: number, kind: string, player: Player, cfg: any, rng: Rng): Quest?
	local kinds = {}
	for _, other in cfg.Families[index] or {} do
		if other ~= kind then
			table.insert(kinds, other)
		end
	end
	if #kinds == 0 then
		return nil
	end
	local chosen = kinds[math.min(math.floor(rng() * #kinds) + 1, #kinds)]
	return QuestMath.build(chosen, cfg.Tiers[tier].Goals[chosen], player, cfg)
end

local function atLeast(value: string?, wished: string, order: { string }): boolean
	if not value then
		return false
	end
	local rank = table.find(order, value)
	return rank == nil or rank >= (table.find(order, wished) or math.huge)
end

-- De combien cet événement fait avancer cette quête. `sizes` : tailles, de la plus petite à la plus grande.
function QuestMath.step(quest: Quest, event: Event, rarities: { string }, sizes: { string }): number
	if event.Kind ~= "Catch" then
		return if quest.Kind == event.Kind then math.max(event.Amount or 1, 0) else 0
	end
	local counts = false
	if quest.Kind == "Catch" then
		counts = true
	elseif quest.Kind == "CatchZone" then
		counts = event.Zone == quest.Param
	elseif quest.Kind == "CatchRarity" then
		counts = atLeast(event.Rarity, quest.Param, rarities)
	elseif quest.Kind == "Exceptional" then
		counts = event.Exceptional == true
	elseif quest.Kind == "Sniper" then
		counts = event.Mode == "Sniper"
	elseif quest.Kind == "Mutation" then
		counts = event.Mutation ~= nil and event.Mutation ~= "None"
	elseif quest.Kind == "Size" then
		counts = atLeast(event.Size, quest.Param, sizes)
	end
	return if counts then 1 else 0
end

function QuestMath.isDone(quest: Quest): boolean
	return quest.Progress >= quest.Goal
end

function QuestMath.allDone(list: { Quest }): boolean
	for _, quest in list do
		if not QuestMath.isDone(quest) then
			return false
		end
	end
	return #list > 0
end

-- Premier coffre fini et pas encore ouvert (nil : aucun)
function QuestMath.ready(state: State): number?
	for tier = 1, state.Finished do
		if not state.Claimed[tier] then
			return tier
		end
	end
	return nil
end

-- Argent d'un coffre : minutes du revenu actuel, avec deux planchers
function QuestMath.cash(reward: any, income: number, zoneIncome: number): number
	if not reward.Minutes then
		return 0
	end
	return math.floor(math.max(income * 60 * reward.Minutes, zoneIncome * (reward.Floor or 0), reward.Least or 0))
end

-- Range d'un coffre : part de l'écart entre son biome et le suivant (`span`)
function QuestMath.range(reward: any, span: number): number
	return if reward.Share then QuestMath.nice(span * reward.Share) else 0
end

local function pick(outcomes: { any }, rng: Rng): any
	local total = 0
	for _, outcome in outcomes do
		total += outcome.P
	end
	local roll = rng() * total
	for _, outcome in outcomes do
		roll -= outcome.P
		if roll < 0 then
			return outcome
		end
	end
	return outcomes[#outcomes]
end

-- Contenu d'un œuf : espèce (parmi celles du biome, index 1 = rang 0), mutation et taille
function QuestMath.egg(egg: any, animals: { { Id: string } }, rng: Rng): (string, string, string)
	local rank = pick(egg.Ranks, rng).Rank
	return animals[math.min(rank + 1, #animals)].Id, pick(egg.Mutations, rng).Id, pick(egg.Sizes, rng).Id
end

local function place(outcomes: { { Id: string } }, id: string): number
	for index, outcome in outcomes do
		if outcome.Id == id then
			return index
		end
	end
	return 1
end

-- La meilleure des deux mutations
function QuestMath.atLeast(mutation: string, floor: string, rolls: { Mutations: { { Id: string } } }): string
	return if place(rolls.Mutations, mutation) >= place(rolls.Mutations, floor) then mutation else floor
end

-- Œuf à la mesure du joueur (Config/Quests, Egg.Worth) : la taille puis la mutation montent d'un cran, chacune son
-- tour, tant que l'animal rapporte moins que `goal`. `value` : ce qu'il rapporte. Un beau tirage n'est jamais baissé.
function QuestMath.lift(
	worth: { Size: string, Mutation: string },
	mutation: string,
	size: string,
	goal: number,
	value: (mutation: string, size: string) -> number,
	rolls: { Mutations: { { Id: string } }, Sizes: { { Id: string } } }
): (string, string)
	local m, s = place(rolls.Mutations, mutation), place(rolls.Sizes, size)
	local lastM, lastS = place(rolls.Mutations, worth.Mutation), place(rolls.Sizes, worth.Size)
	local bigger = true
	while value(rolls.Mutations[m].Id, rolls.Sizes[s].Id) < goal and (m < lastM or s < lastS) do
		if s < lastS and (bigger or m >= lastM) then
			s += 1
		else
			m += 1
		end
		bigger = not bigger
	end
	return rolls.Mutations[m].Id, rolls.Sizes[s].Id
end

return QuestMath
