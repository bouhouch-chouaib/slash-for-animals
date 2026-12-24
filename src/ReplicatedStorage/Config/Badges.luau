--!strict
-- Badges Roblox (doc 02 §14). `Asset` : identifiant du badge, 0 tant qu'il n'est pas créé sur Roblox (il n'est alors pas
-- donné). Un badge se gagne quand toutes ses conditions sont remplies (Shared/BadgeMath) ; donné par AwardService.

local Badges = {}

export type Badge = {
	Id: string,
	Asset: number,
	Before: number?, -- être venu avant cette date (secondes Unix)
	Caught: number?, -- nombre de prises
	Gift: string?, -- avoir ouvert un cadeau pendant cet event (Config/Season)
	Mutation: string?, -- avoir capturé un animal dans cette mutation, dans le couloir (un œuf ne compte pas)
}

Badges.List = {
	-- Les tout premiers joueurs : avant le 1er février 2027 à minuit (UTC), date choisie par Claude
	{ Id = "OG", Asset = 2370983143659616, Before = 1_801_440_000 },
	-- Presque tout le monde l'a, dès la première prise : il s'affiche sur le profil et fait connaître le jeu
	{ Id = "FirstSlash", Asset = 499582542560677, Caught = 1 },
	-- Le plus rare : la meilleure mutation, attrapée soi-même
	{ Id = "PureDiamond", Asset = 4144285563754199, Mutation = "Diamond" },
	-- Noël 2026 (doc 13) : ouvrir un cadeau du traîneau pendant l'event
	{ Id = "OGChristmas", Asset = 2085166569002627, Gift = "Christmas" },
} :: { Badge }

return Badges
