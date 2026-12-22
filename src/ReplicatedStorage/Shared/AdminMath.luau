--!strict
-- Lecture des ordres d'« admin abuse » (Config/AdminAbuse). Module pur, sans require ; testé par tests/run-tests.luau.
-- Un ordre reçu d'un autre serveur repasse par `parse` : mêmes limites partout.

export type Order =
	{ Kind: "Cash", Minutes: number }
	| { Kind: "Berry", Id: string, Count: number }
	| { Kind: "Boost", Minutes: number }
	| { Kind: "Luck", Mult: number, Minutes: number } -- Mult 1 : arrêt
	| { Kind: "Say", Text: string }
	| { Kind: "Rain", Count: number } -- 0 : arrêt
	| { Kind: "Weather", Id: string } -- "" : calendrier normal
	| { Kind: "Mystery", Id: string } -- "" : au hasard

type Tables = {
	Admin: any, -- Config/AdminAbuse
	Berries: { [string]: any },
	Weather: { [string]: any },
	Mystery: { [string]: any },
}

local AdminMath = {}

-- Nombre entier entre `min` et `max` ; sans mot : `default` ; nil s'il est faux
local function whole(word: string?, default: number, min: number, max: number): number?
	if not word then
		return default
	end
	local value = tonumber(word)
	if not value or value ~= value or value ~= math.floor(value) or value < min or value > max then
		return nil
	end
	return value
end

local function key(source: { [string]: any }, word: string?): string?
	for id in source do
		if word and string.lower(id) == string.lower(word) then
			return id
		end
	end
	return nil
end

-- « cash 10 » → ordre ; nil si la commande est mal écrite
function AdminMath.parse(verb: string, raw: { string }, tables: Tables): Order?
	local cfg = tables.Admin
	local words = {} :: { string }
	for _, word in raw do
		if word ~= "" then -- deux espaces de suite
			table.insert(words, word)
		end
	end
	local first = if words[1] then string.lower(words[1]) else nil

	if verb == "all" then
		if first == "cash" then
			local minutes = whole(words[2], cfg.Cash.Default, 1, cfg.Cash.Max)
			return if minutes then { Kind = "Cash", Minutes = minutes } else nil
		elseif first == "boost" then
			local minutes = whole(words[2], cfg.Boost.Default, 1, cfg.Boost.Max)
			return if minutes then { Kind = "Boost", Minutes = minutes } else nil
		elseif first == "berry" then
			local id = key(tables.Berries, words[2])
			local count = whole(words[3], cfg.Berry.Default, 1, cfg.Berry.Max)
			return if id and count then { Kind = "Berry", Id = id, Count = count } else nil
		end
	elseif verb == "luck" then
		if first == "off" then
			return { Kind = "Luck", Mult = 1, Minutes = 0 }
		end
		local luck = cfg.Luck
		local mult = whole(words[1], luck.Mult.Default, luck.Mult.Min, luck.Mult.Max)
		local minutes = whole(words[2], luck.Minutes.Default, 1, luck.Minutes.Max)
		return if mult and minutes then { Kind = "Luck", Mult = mult, Minutes = minutes } else nil
	elseif verb == "say" then
		local text = table.concat(words, " ")
		local length = utf8.len(text)
		return if length and length > 0 and length <= cfg.Say.MaxChars then { Kind = "Say", Text = text } else nil
	elseif verb == "rain" then
		local count = if first == "off" then 0 else whole(words[1], cfg.Rain.Default, 1, cfg.Rain.Max)
		return if count then { Kind = "Rain", Count = count } else nil
	elseif verb == "weather" then
		local id = if first == "off" then "" else key(tables.Weather, words[1])
		return if id then { Kind = "Weather", Id = id } else nil
	elseif verb == "mystery" then
		local id = if first then key(tables.Mystery, first) else ""
		return if id then { Kind = "Mystery", Id = id } else nil
	end
	return nil
end

-- Cadeau d'argent : le revenu du joueur pendant ce temps, avec un minimum
function AdminMath.gift(incomePerSecond: number, minutes: number, min: number): number
	return math.max(math.floor(incomePerSecond * minutes * 60), min)
end

-- Ajoute la chance du serveur aux baies du joueur (issue → multiplicateur) ; ne modifie pas `berries`
function AdminMath.withLuck(berries: { [string]: number }?, targets: { string }, mult: number): { [string]: number }?
	if mult <= 1 then
		return berries
	end
	local boost: { [string]: number } = if berries then table.clone(berries) else {}
	for _, id in targets do
		boost[id] = (boost[id] or 1) * mult
	end
	return boost
end

return AdminMath
