--!strict
-- Chances affichées avant un achat au hasard (règles de Roblox : chaque issue en %, et l'effet d'un achat qui
-- augmente la chance). Module pur, sans require : les tables de config sont passées en argument.
-- Un tableau a un titre (clé Strings), des colonnes éventuelles, et des lignes {nom, une part par colonne}.

export type Row = { Kind: string, Id: string, Values: { number } } -- Kind : Mutation, Size, Animal ou Text
export type Board = { Title: string, Columns: { string }?, Rows: { Row } }
type Dice = { string }
type Animal = { Id: string, Rank: number }

-- Malchance du joueur (Config/Rolls.Pity) : ses chances du moment, pas seulement celles du tableau
type Debts = { Mutation: number, Size: number }

local Odds = {}

-- Chances moyennes d'un tableau de Rolls avec ces dés : on fait la moyenne sur tous leurs résultats possibles.
-- `boost` : baies de chance (issue → multiplicateur, RollMath.boost)
function Odds.average(
	outcomes: { any },
	dice: Dice,
	rolls: any,
	math_: any,
	boost: { [string]: number }?,
	debts: Debts?
): { number }
	local kind = if outcomes == rolls.Sizes then "Size" else "Mutation"
	local debt = if debts then (debts :: any)[kind] else 0
	local rare = math_.marks(outcomes, rolls.Pity[kind])
	local spread: { [number]: number } = { [1] = 1 }
	for _, die in dice do
		local face = rolls.DiceFaces[die]
		local count = face.Max - face.Min + 1
		local after: { [number]: number } = {}
		for product, p in spread do
			for value = face.Min, face.Max do
				after[product * value] = (after[product * value] or 0) + p / count
			end
		end
		spread = after
	end
	local sums = table.create(#outcomes, 0) :: { number }
	for product, p in spread do
		local probs = math_.boost(outcomes, math_.adjust(outcomes, product, rolls.LuckExponent), boost)
		for index, chance in math_.withPity(probs, rare, debt, rolls.Pity) do
			sums[index] += chance * p
		end
	end
	return sums
end

local function board(
	title: string,
	kind: string,
	outcomes: { any },
	values: { { number } },
	columns: { string }?
): Board
	local rows = {}
	for index, outcome in outcomes do
		local row = {}
		for column, list in values do
			row[column] = list[index]
		end
		table.insert(rows, { Kind = kind, Id = outcome.Id, Values = row })
	end
	return { Title = title, Columns = columns, Rows = rows }
end

local function raw(outcomes: { any }): { number }
	local total, list = 0, {}
	for _, outcome in outcomes do
		total += outcome.P
	end
	for index, outcome in outcomes do
		list[index] = outcome.P / total
	end
	return list
end

-- Mutation et taille d'un tableau fixe (Lucky Slash, œuf)
function Odds.fixed(tables: { Mutations: { any }, Sizes: { any } }): { Board }
	return {
		board("Odds.Mutations", "Mutation", tables.Mutations, { raw(tables.Mutations) }),
		board("Odds.Sizes", "Size", tables.Sizes, { raw(tables.Sizes) }),
	}
end

-- Mutation et taille d'une prise avec ces dés
function Odds.capture(dice: Dice, rolls: any, math_: any, debts: Debts?): { Board }
	local function now(outcomes: { any }): { { number } }
		return { Odds.average(outcomes, dice, rolls, math_, nil, debts) }
	end
	return {
		board("Odds.Mutations", "Mutation", rolls.Mutations, now(rolls.Mutations)),
		board("Odds.Sizes", "Size", rolls.Sizes, now(rolls.Sizes)),
	}
end

-- Avec un dé de plus : avant, puis après
function Odds.dice(dice: Dice, extra: string, rolls: any, math_: any, debts: Debts?): { Board }
	local more = table.clone(dice)
	table.insert(more, extra)
	local columns = { "Odds.Now", "Odds.After" }
	local function both(outcomes: { any }): { { number } }
		return {
			Odds.average(outcomes, dice, rolls, math_, nil, debts),
			Odds.average(outcomes, more, rolls, math_, nil, debts),
		}
	end
	return {
		board("Odds.Mutations", "Mutation", rolls.Mutations, both(rolls.Mutations), columns),
		board("Odds.Sizes", "Size", rolls.Sizes, both(rolls.Sizes), columns),
	}
end

-- Avec une baie de chance : la sorte qu'elle touche (mutation ou taille), avant puis après. `lucky` : un Lucky Slash
-- attend la prochaine prise, ses tables passent avant les dés.
function Odds.berry(
	dice: Dice,
	berry: { Kind: string, Target: string },
	mult: number,
	rolls: any,
	math_: any,
	lucky: boolean,
	debts: Debts?
): { Board }
	local kind = if berry.Kind == "Size" then "Sizes" else "Mutations"
	local outcomes = rolls[kind]
	local boost = { [berry.Target] = mult }
	local before, after
	if lucky then
		local fixed = rolls.LuckySlash[kind]
		local raw_ = raw(fixed)
		local boosted = math_.boost(fixed, raw_, boost)
		-- Rangé dans l'ordre du tableau complet : les issues absentes du Lucky Slash valent 0
		before, after = table.create(#outcomes, 0), table.create(#outcomes, 0)
		for index, outcome in fixed do
			for at, full in outcomes do
				if full.Id == outcome.Id then
					before[at], after[at] = raw_[index], boosted[index]
				end
			end
		end
	else
		before = Odds.average(outcomes, dice, rolls, math_, nil, debts)
		after = Odds.average(outcomes, dice, rolls, math_, boost, debts)
	end
	local title = if berry.Kind == "Size" then "Odds.Sizes" else "Odds.Mutations"
	return { board(title, berry.Kind, outcomes, { before, after }, { "Odds.Now", "Odds.After" }) }
end

-- Espèces d'un biome, à chacune de ses paires de portes
function Odds.species(animals: { Animal }, rolls: any, math_: any): Board
	local values, columns = {}, {}
	local from = 0
	for index, pair in rolls.DoorPairs do
		local ids, probs = math_.laneProbabilities(animals, rolls.RankOneIn, (from + pair.UpTo) / 2, rolls.DoorPairs)
		from = pair.UpTo
		columns[index] = `Odds.Door{index}`
		values[index] = {}
		for row, animal in animals do
			local at = table.find(ids, animal.Id)
			values[index][row] = if at then probs[at] else 0
		end
	end
	return board("Odds.Species", "Animal", animals, values, columns)
end

-- Espèces d'un œuf de coffre
function Odds.egg(egg: any, animals: { Animal }): { Board }
	local rows = {}
	local shares = raw(egg.Ranks)
	for index, rank in egg.Ranks do
		rows[index] =
			{ Kind = "Animal", Id = animals[math.min(rank.Rank + 1, #animals)].Id, Values = { shares[index] } }
	end
	local boards = Odds.fixed(egg)
	table.insert(boards, 1, { Title = "Odds.Egg", Rows = rows })
	return boards
end

-- Espèces d'un œuf de la boutique (OfferMath.species)
function Odds.hatch(animals: { { Id: string, P: number } }): Board
	return board("Odds.Hatch", "Animal", animals, { raw(animals) })
end

-- Part d'un animal rare de passage dans les lancers
function Odds.guest(id: string, chance: number): Board
	return {
		Title = "Odds.Throw",
		Rows = {
			{ Kind = "Animal", Id = id, Values = { chance } },
			{ Kind = "Text", Id = "Odds.Others", Values = { 1 - chance } },
		},
	}
end

-- « 12.34% » ; les très petites chances gardent assez de chiffres pour ne pas s'afficher à 0
function Odds.percent(p: number): string
	local value = p * 100
	if value <= 0 then
		return "0%"
	end
	local digits = if value >= 1 then 2 else math.min(2 - math.floor(math.log10(value)), 6)
	local shown = string.format(`%.{digits}f`, value)
	if string.find(shown, "%.") then
		shown = string.gsub(string.gsub(shown, "0+$", ""), "%.$", "")
	end
	return shown .. "%"
end

return Odds
