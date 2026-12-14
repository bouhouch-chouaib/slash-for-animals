--!strict
-- Calculs des boutiques et des écrans (doc 04 §4) : état d'une lame, lames devenues abordables,
-- sac à vendre, progression de l'Index, biome atteint selon la distance visée.
-- Module pur, sans require : les tables de config sont passées en argument.

export type BladeLike = { Id: string, Order: number, Price: number, V0: boolean }
export type Record = { Id: string, Mutation: string, Size: string, Placed: boolean }
export type ZoneLike = { Id: string, Index: number, RangeRequired: number }

local ShopMath = {}

function ShopMath.owns(owned: { string }, id: string): boolean
	return table.find(owned, id) ~= nil
end

-- Lames du carrousel, dans l'ordre de la progression : celles de la V0, ou toutes pour un testeur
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

-- Un testeur peut prendre en main, sans la posséder, une lame qui n'est pas encore en vente
function ShopMath.canTryBlade(blade: BladeLike?, owned: { string }, tester: boolean?): boolean
	return blade ~= nil and tester == true and not blade.V0 and not ShopMath.owns(owned, blade.Id)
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
	elseif ShopMath.canTryBlade(blade, owned, tester) then
		return "trial"
	elseif cash >= blade.Price then
		return "affordable"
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

-- Lames pas encore possédées que `cash` permet d'acheter, de la moins chère à la plus chère
function ShopMath.affordableBlades(list: { BladeLike }, owned: { string }, cash: number): { BladeLike }
	local blades = {}
	for _, blade in ShopMath.shopBlades(list) do
		if not ShopMath.owns(owned, blade.Id) and cash >= blade.Price then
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

-- Biome atteint avec une jauge pleine quand on vise `target` (0 à 1) de sa Range : la zone la
-- plus lointaine dont le seuil est atteint, sans dépasser `lastIndex`
function ShopMath.reachedIndex(range: number, target: number, zones: { ZoneLike }, lastIndex: number): number
	local effective = math.max(range, 0) * math.clamp(target, 0, 1)
	local reached = 1
	for _, zone in zones do
		if zone.Index <= lastIndex and zone.RangeRequired <= effective then
			reached = math.max(reached, zone.Index)
		end
	end
	return reached
end

-- Valeur d'un réglage reçu du client, ou nil s'il est invalide. `targetMin` : distance visée minimale.
function ShopMath.cleanSetting(key: any, value: any, targetMin: number): any
	if key == "TargetDistance" then
		if type(value) ~= "number" or value ~= value then
			return nil
		end
		return math.clamp(value, targetMin, 1)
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

return ShopMath
