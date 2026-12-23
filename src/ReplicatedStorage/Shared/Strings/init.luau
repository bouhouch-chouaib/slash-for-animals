--!strict
-- Tous les textes du jeu passent par ici (CLAUDE.md règle 11).
-- Anglais par défaut ; français si la langue du compte Roblox du joueur commence par "fr".
-- Côté client : Strings.setLocale(Players.LocalPlayer.LocaleId) au démarrage, puis Strings.get(clé).
-- Côté serveur : Strings.getFor(player.LocaleId, clé) quand un texte vise un joueur précis (Kick, Notify).

local En = require(script.En)
local Fr = require(script.Fr)

type Table = { [string]: string }

local Strings = {}

Strings.Languages = { en = En :: Table, fr = Fr :: Table }
Strings.Default = "en"

local current = Strings.Default
local variant = "" -- pendant un event de saison, « Clé@Event » passe avant « Clé »

-- string.upper ne connaît que l'ASCII : les lettres accentuées sont passées en capitales ici
local ACCENTS: { [string]: string } = {
	["à"] = "À",
	["â"] = "Â",
	["ä"] = "Ä",
	["ç"] = "Ç",
	["é"] = "É",
	["è"] = "È",
	["ê"] = "Ê",
	["ë"] = "Ë",
	["î"] = "Î",
	["ï"] = "Ï",
	["ô"] = "Ô",
	["ö"] = "Ö",
	["ù"] = "Ù",
	["û"] = "Û",
	["ü"] = "Ü",
	["œ"] = "Œ",
	["æ"] = "Æ",
}
local warned: { [string]: boolean } = {}

-- "fr-fr", "fr-ca", "fr" → "fr" ; tout le reste → "en"
-- Capitales, accents compris (« Phacochère » → « PHACOCHÈRE »)
function Strings.upper(text: string): string
	local upper = string.gsub(string.upper(text), utf8.charpattern, function(char: string): string?
		return ACCENTS[char]
	end)
	return upper
end

function Strings.languageOf(localeId: string?): string
	local lang = string.lower(string.sub(localeId or "", 1, 2))
	if Strings.Languages[lang] then
		return lang
	end
	return Strings.Default
end

function Strings.setLocale(localeId: string?)
	current = Strings.languageOf(localeId)
end

function Strings.getLanguage(): string
	return current
end

-- Id de l'event en cours (SeasonController), « » sans event
function Strings.setVariant(id: string)
	variant = id
end

-- Remplace les {nom} par vars.nom
local function interpolate(text: string, vars: { [string]: any }?): string
	if not vars then
		return text
	end
	return (
		string.gsub(text, "{(%w+)}", function(name)
			local value = vars[name]
			return if value ~= nil then tostring(value) else `\{{name}\}`
		end)
	)
end

function Strings.getIn(lang: string, key: string, vars: { [string]: any }?): string
	local text = Strings.Languages[lang] and Strings.Languages[lang][key]
	if text == nil then
		text = Strings.Languages[Strings.Default][key]
	end
	if text == nil then
		if not warned[key] then
			warned[key] = true
			warn(`[Strings] Clé manquante : {key}`)
		end
		return key
	end
	return interpolate(text, vars)
end

function Strings.get(key: string, vars: { [string]: any }?): string
	if variant ~= "" and Strings.Languages[Strings.Default][`{key}@{variant}`] then
		return Strings.getIn(current, `{key}@{variant}`, vars)
	end
	return Strings.getIn(current, key, vars)
end

function Strings.getFor(localeId: string?, key: string, vars: { [string]: any }?): string
	return Strings.getIn(Strings.languageOf(localeId), key, vars)
end

-- Nom complet d'une prise dans la langue courante : « GOLD LARGE CHICK » / « POUSSIN OR LARGE ».
-- Sans mutation (None) ni taille (Normal ou nil), il ne reste que le nom de l'espèce.
function Strings.catchName(animalId: string, mutation: string?, size: string?): string
	local text = Strings.get("Capture.FullName", {
		animal = Strings.get(`Animal.{animalId}`),
		mutation = if mutation and mutation ~= "None" then Strings.get(`Mutation.{mutation}`) else "",
		size = if size and size ~= "Normal" then Strings.get(`Size.{size}`) else "",
	})
	local compact = string.gsub(text, "%s+", " ")
	return (string.gsub(string.gsub(compact, "^ ", ""), " $", ""))
end

-- Clés qui manquent dans une langue par rapport à l'anglais (utilisé par les tests)
function Strings.missingKeys(lang: string): { string }
	local missing = {}
	local target = Strings.Languages[lang]
	for key in Strings.Languages[Strings.Default] do
		if target[key] == nil then
			table.insert(missing, key)
		end
	end
	table.sort(missing)
	return missing
end

return Strings
