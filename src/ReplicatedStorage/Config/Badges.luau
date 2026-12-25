--!strict
-- Badges Roblox (doc 02 §14). `Asset` : identifiant du badge, 0 tant qu'il n'est pas créé sur Roblox (il n'est alors pas
-- donné). Un badge se gagne quand toutes ses conditions sont remplies (Shared/BadgeMath) ; donné par AwardService.

local Animals = require("./Animals") -- par chemin : lisible aussi hors de Studio (tests)
local Plot = require("./Plot")
local Zones = require("./Zones")

local Badges = {}

export type Badge = {
	Id: string,
	Asset: number,
	Before: number?, -- être venu avant cette date (secondes Unix)
	Caught: number?, -- nombre de prises
	Gift: string?, -- avoir ouvert un cadeau pendant cet event (Config/Season)
	Mutation: string?, -- avoir capturé un animal dans cette mutation, dans le couloir (un œuf ne compte pas)
	-- Lues dans la sauvegarde : un joueur qui remplit déjà la condition a son badge en arrivant
	OwnsMutation: string?, -- avoir chez soi un animal dans cette mutation, d'où qu'il vienne
	OwnsSize: string?, -- pareil, de cette taille
	Slots: number?, -- places de sa base
	Range: number?,
	AllSpecies: { string }?, -- toutes ces espèces dans l'Index
	AnySpecies: { string }?, -- au moins une
}

-- Secondes avant de redemander à Roblox un badge qui a raté
Badges.RetrySeconds = 60

-- Animals.List : les animaux des biomes seulement. Météo, mystère, boutique et Noël sont dans Animals.Event
local function species(rarity: string?): { string }
	local ids = {}
	for _, animal in Animals.List do
		if not rarity or animal.Rarity == rarity then
			table.insert(ids, animal.Id)
		end
	end
	return ids
end

Badges.List = {
	-- Les tout premiers joueurs : avant le 1er février 2027 à minuit (UTC), date choisie par Claude
	{ Id = "OG", Asset = 2370983143659616, Before = 1_801_440_000 },
	-- Presque tout le monde l'a, dès la première prise : il s'affiche sur le profil et fait connaître le jeu
	{ Id = "FirstSlash", Asset = 499582542560677, Caught = 1 },
	-- Le plus rare : la meilleure mutation, attrapée soi-même
	{ Id = "PureDiamond", Asset = 4144285563754199, Mutation = "Diamond" },
	-- Noël 2026 (doc 13) : ouvrir un cadeau du traîneau pendant l'event
	{ Id = "OGChristmas", Asset = 2085166569002627, Gift = "Christmas" },
	-- Les sept d'Alexandre (24 déc.) ; textes à copier sur Roblox : doc 02 §14
	{ Id = "Colossal", Asset = 2569359063364122, OwnsSize = "Colossal" }, -- la plus grande taille
	{ Id = "LivingRainbow", Asset = 2937876097103976, OwnsMutation = "Rainbow" },
	{ Id = "DreamBase", Asset = 0, Slots = Plot.Levels[#Plot.Levels].Slots }, -- le dernier niveau de base
	{ Id = "FullIndex", Asset = 0, AllSpecies = species() },
	{ Id = "Hunter100", Asset = 547056647026348, Caught = 100 },
	{ Id = "Paradise", Asset = 1433391557541764, Range = Zones.ById.Paradise.RangeRequired }, -- débloqué ; un ticket ne suffit pas
	{ Id = "Supreme", Asset = 109762810366746, AnySpecies = species("Supreme") }, -- la dernière rareté
} :: { Badge }

return Badges
