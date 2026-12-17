--!strict
-- Affichage des nombres (doc 04 §1). Module pur, sans require.
-- Le séparateur décimal dépend de la langue : "1.23K" en anglais, "1,23K" en français
-- (Strings fournit les séparateurs, clés "Format.DecimalSep" et "Format.ThousandsSep").

local NumberFormat = {}

NumberFormat.Suffixes = { "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc", "UDc", "DDc", "TDc" }

local EPSILON = 1e-9

-- Enlève les zéros inutiles après la virgule : "1.20" → "1.2", "3.00" → "3"
local function trimZeros(text: string): string
	if string.find(text, ".", 1, true) then
		text = string.gsub(text, "0+$", "")
		text = string.gsub(text, "%.$", "")
	end
	return text
end

-- Tronque (sans arrondir vers le haut) à `decimals` chiffres après la virgule
local function truncate(value: number, decimals: number): string
	local factor = 10 ^ decimals
	local truncated = math.floor(value * factor + EPSILON) / factor
	return trimZeros(string.format(`%.{decimals}f`, truncated))
end

-- 1234 → "1.23K", 15300 → "15.3K", 2.2 → "2.2", 3e15 → "3Qa"
function NumberFormat.abbreviate(n: number, decimalSep: string?): string
	if n ~= n then
		return "0"
	end
	local sign = if n < 0 then "-" else ""
	local value = math.abs(n)
	local text

	if value < 1000 then
		text = truncate(value, if value >= 100 then 0 elseif value >= 10 then 1 else 2)
	else
		local tier = math.floor(math.log10(value) / 3 + EPSILON)
		if tier > #NumberFormat.Suffixes then
			text = string.format("%.2e", value)
		else
			local scaled = value / 10 ^ (3 * tier)
			-- Après troncature, 999.99K ne doit pas afficher "1000K"
			local decimals = if scaled >= 100 then 0 elseif scaled >= 10 then 1 else 2
			text = truncate(scaled, decimals) .. NumberFormat.Suffixes[tier]
		end
	end

	if decimalSep and decimalSep ~= "." then
		text = string.gsub(text, "%.", decimalSep)
	end
	return sign .. text
end

-- Chance « 1 sur N » : 6.12 → "6.1", 17.4 → "17", 1234 → "1.23K"
function NumberFormat.odds(oneIn: number, decimalSep: string?): string
	local value = math.max(oneIn, 1)
	local rounded = if value < 10 then math.round(value * 10) / 10 else math.round(value)
	return NumberFormat.abbreviate(rounded, decimalSep)
end

-- Nombre entier avec séparateur de milliers : 1350 → "1,350" (anglais) ou "1 350" (français)
function NumberFormat.withSeparators(n: number, thousandsSep: string?): string
	local sep = thousandsSep or ","
	local sign = if n < 0 then "-" else ""
	local digits = tostring(math.floor(math.abs(n) + 0.5))
	local out = string.reverse((string.gsub(string.reverse(digits), "(%d%d%d)", "%1\0")))
	out = string.gsub(out, "^%z", "")
	out = string.gsub(out, "%z", sep)
	return sign .. out
end

-- Range pendant l'entraînement : entière et complète sous le million (« 439,602 »), pour que chaque
-- coup se voie ; abrégée, un gain de +25 ne bouge pas « 439K ». Arrondie vers le bas : 749.6 n'affiche
-- pas 750 alors que le biome est encore fermé.
NumberFormat.FullRangeBelow = 1e6
function NumberFormat.range(n: number, decimalSep: string?, thousandsSep: string?): string
	local whole = math.floor(n + EPSILON)
	if whole >= NumberFormat.FullRangeBelow then
		return NumberFormat.abbreviate(whole, decimalSep)
	end
	return NumberFormat.withSeparators(whole, thousandsSep)
end

return NumberFormat
