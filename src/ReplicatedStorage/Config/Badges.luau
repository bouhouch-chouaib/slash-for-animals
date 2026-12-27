--!strict
-- Badges Roblox (doc 02 §14). `Asset` : identifiant du badge, 0 tant qu'il n'est pas créé sur Roblox (il n'est alors pas
-- donné). Un badge se gagne quand toutes ses conditions sont remplies (Shared/BadgeMath) ; donné par AwardService.

local Animals = require("./Animals") -- par chemin : lisible aussi hors de Studio (tests)
local Blades = require("./Blades")
local Leaderboards = require("./Leaderboards")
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
	Size: string?, -- pareil, de cette taille
	-- Lues dans la sauvegarde : un joueur qui remplit déjà la condition a son badge en arrivant
	Blade: string?, -- avoir cette lame
	Slots: number?, -- places de sa base
	Range: number?,
	AllSpecies: { string }?, -- toutes ces espèces dans l'Index
	AnySpecies: { string }?, -- au moins une
	Supporter: boolean?, -- avoir payé un article en Robux ; un pass reçu en cadeau ne compte pas
	Rank: number?, -- être au moins à cette place d'un des classements mondiaux du lobby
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
	{ Id = "Colossal", Asset = 2569359063364122, Size = "Colossal" }, -- la plus grande taille
	{ Id = "LivingRainbow", Asset = 2937876097103976, Mutation = "Rainbow" },
	{ Id = "DreamBase", Asset = 1302661614340620, Slots = Plot.Levels[#Plot.Levels].Slots }, -- le dernier niveau de base
	{ Id = "FullIndex", Asset = 573183016477808, AllSpecies = species() },
	{ Id = "Hunter100", Asset = 547056647026348, Caught = 100 },
	{ Id = "Paradise", Asset = 1433391557541764, Range = Zones.ById.Paradise.RangeRequired }, -- débloqué ; un ticket ne suffit pas
	{ Id = "Supreme", Asset = 109762810366746, AnySpecies = species("Supreme") }, -- la dernière rareté
	-- Cinq de plus (27 déc., demande d'Alexandre)
	{ Id = "Supporter", Asset = 3251784131295576, Supporter = true },
	{ Id = "Hunter1000", Asset = 2369177660236324, Caught = 1000 },
	{ Id = "LastBlade", Asset = 768465280155128, Blade = Blades.List[#Blades.List].Id },
	{ Id = "Top10", Asset = 2772759022435105, Rank = Leaderboards.Shown }, -- les places affichées sur les panneaux
	{ Id = "ColossalDiamond", Asset = 523795043324990, Mutation = "Diamond", Size = "Colossal" }, -- les deux sur la même prise
} :: { Badge }

return Badges
