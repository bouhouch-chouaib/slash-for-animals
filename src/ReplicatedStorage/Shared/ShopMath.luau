--!strict
-- Calculs des boutiques et des écrans (doc 04 §4) : état d'une lame, lames devenues abordables,
-- sac à vendre, progression de l'Index, biome atteint selon la distance visée.
-- Module pur, sans require : les tables de config sont passées en argument.

export type BladeLike = { Id: string, Order: number, Price: number, V0: boolean }
export type Record = { Id: string, Mutation: string, Size: string, Placed: boolean, Candy: boolean? }
export type ZoneLike = { Id: string, Index: number, RangeRequired: number }

local ShopMath = {}

function ShopMath.owns(owned: { string }, id: string): boolean
	return table.find(owned, id) ~= nil
end

-- Lames du carrousel, dans l'ordre de la progression : celles en vente, ou toutes pour un testeur
function ShopMath.shopBlades(list: { BladeLike }, tester: boolean?): { BladeLike }
	local blades = {}
	for _, blade in list do
		if blade.V0 or tester then
			table.insert(blades, blade)
		end
	end
	table.sort(blades, function(a, b)
		return a.Order < b.Order
	end)
	return blades
end

-- Un testeur peut prendre en main n'importe quelle lame sans la posséder
function ShopMath.canTryBlade(blade: BladeLike?, owned: { string }, tester: boolean?): boolean
	return blade ~= nil and tester == true and not ShopMath.owns(owned, blade.Id)
end

-- État du bouton d'une carte : "equipped", "owned", "trial", "affordable" ou "locked"
function ShopMath.bladeState(
	blade: BladeLike,
	owned: { string },
	equipped: string,
	cash: number,
	tester: boolean?
): string
	if blade.Id == equipped then
		return "equipped"
	elseif ShopMath.owns(owned, blade.Id) then
		return "owned"
	elseif blade.V0 and cash >= blade.Price then
		return "affordable"
	elseif ShopMath.canTryBlade(blade, owned, tester) then
		return "trial" -- trop chère ou pas en vente : un testeur l'essaie
	end
	return "locked"
end

-- Achat d'une lame : (autorisé, raison du refus)
function ShopMath.canBuyBlade(blade: BladeLike?, owned: { string }, cash: number): (boolean, string?)
	if not blade or not blade.V0 then
		return false, "UnknownItem"
	end
	if ShopMath.owns(owned, blade.Id) then
		return false, "AlreadyOwned"
	end
	if cash < blade.Price then
		return false, "NotEnoughCash"
	end
	return true, nil
end

-- Lames que `cash` permet d'acheter, de la moins chère à la plus chère. Seulement au-dessus de la meilleure
-- lame possédée : celles qu'on a sautées ne sont plus une nouveauté à annoncer
function ShopMath.affordableBlades(list: { BladeLike }, owned: { string }, cash: number): { BladeLike }
	local best = 0
	for _, blade in list do
		if ShopMath.owns(owned, blade.Id) then
			best = math.max(best, blade.Order)
		end
	end
	local blades = {}
	for _, blade in ShopMath.shopBlades(list) do
		if blade.Order > best and cash >= blade.Price then
			table.insert(blades, blade)
		end
	end
	return blades
end

-- Numéro d'un uid "a12" → 12 (départage stable des égalités)
local function uidNumber(uid: string): number
	return tonumber(string.match(uid, "%d+")) or 0
end

-- Uid triés du plus cher au moins cher ; `placed` choisit les animaux posés ou ceux du sac.
-- Retourne aussi la somme de leurs valeurs.
function ShopMath.sorted(
	owned: { [string]: Record },
	placed: boolean,
	valueOf: (record: Record) -> number
): ({ string }, number)
	local uids = {}
	local values: { [string]: number } = {}
	local total = 0
	for uid, record in owned do
		if record.Placed == placed then
			table.insert(uids, uid)
			values[uid] = valueOf(record)
			total += values[uid]
		end
	end
	table.sort(uids, function(a, b)
		if values[a] ~= values[b] then
			return values[a] > values[b]
		end
		return uidNumber(a) < uidNumber(b)
	end)
	return uids, total
end

-- Pour la machine du pôle Nord : les animaux ordinaires, puis ceux déjà en sucre d'orge, du plus au moins rentable
function ShopMath.byCandy(owned: { [string]: Record }, valueOf: (record: Record) -> number): ({ string }, { string })
	local plain, done = {}, {}
	local values: { [string]: number } = {}
	for uid, record in owned do
		values[uid] = valueOf(record)
		table.insert(if record.Candy then done else plain, uid)
	end
	for _, uids in { plain, done } do
		table.sort(uids, function(a, b)
			if values[a] ~= values[b] then
				return values[a] > values[b]
			end
			return uidNumber(a) < uidNumber(b)
		end)
	end
	return plain, done
end

-- Espèces capturées parmi celles de la liste : (capturées, total)
function ShopMath.indexProgress(index: { [string]: boolean }, species: { { Id: string } }): (number, number)
	local have = 0
	for _, animal in species do
		if index[animal.Id] then
			have += 1
		end
	end
	return have, #species
end

-- Pourcentage entier affiché sur la tuile d'un biome
function ShopMath.percent(have: number, total: number): number
	if total <= 0 then
		return 0
	end
	return math.floor(have / total * 100 + 0.5)
end

-- Valeur d'un réglage reçu du client, ou nil s'il est invalide. `rangeMax` : Range visée maximale.
function ShopMath.cleanSetting(key: any, value: any, rangeMax: number): any
	if key == "TargetRange" then
		if type(value) ~= "number" or value ~= value then
			return nil
		end
		return math.clamp(value, 0, rangeMax)
	elseif key == "Music" or key == "Sfx" or key == "SmallAnimals" then
		if type(value) ~= "boolean" then
			return nil
		end
		return value
	end
	return nil
end

-- Boutique Robux : argent d'un lot = `minutes` du revenu actuel, jamais moins que `minimum`
function ShopMath.cashPack(incomePerSecond: number, minutes: number, minimum: number): number
	return math.max(minimum, math.floor(incomePerSecond * 60 * minutes))
end

-- Boutique Robux : Range d'un lot = part du seuil du prochain biome
function ShopMath.rangePack(required: number, share: number): number
	return math.floor(required * share)
end

-- Boutique Robux : ce que chaque lot donne de plus par Robux que le premier, en % arrondi vers le bas (0 : pas mieux), et
-- la place du meilleur (nil : aucun ne bat le premier)
function ShopMath.lotBonuses(lots: { { Amount: number, Price: number } }): ({ number }, number?)
	local function rate(lot: { Amount: number, Price: number }): number
		return if lot.Price > 0 then lot.Amount / lot.Price else 0
	end
	local bonuses: { number } = {}
	local best: number? = nil
	local base = if lots[1] then rate(lots[1]) else 0
	local top = base
	for index, lot in lots do
		local own = rate(lot)
		bonuses[index] = if base > 0 then math.max(0, math.floor((own / base - 1) * 100 + 1e-6)) else 0
		if own > top and bonuses[index] > 0 then
			best, top = index, own
		end
	end
	return bonuses, best
end

return ShopMath
