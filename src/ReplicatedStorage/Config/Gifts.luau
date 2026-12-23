--!strict
-- Cadeaux du traîneau de Noël (doc 13 §2) : combien, où, ce qu'ils contiennent. Ils arrivent avec le passage et restent
-- jusqu'à la fin de l'événement (Config/Season.Weather.Active). Places et sortes : Shared/GiftMath, les mêmes pour tous
-- les joueurs ; à chacun les siens. Contenu tiré par GiftService. Modèles : ReplicatedStorage/Assets/Christmas.
-- Distances en studs, temps en secondes.

export type Kind = {
	Id: string, -- nom du modèle
	Share: number, -- part des cadeaux
	Animal: number, -- chance d'y trouver un animal ; sinon des sucres d'orge
	Candy: { number }, -- de tant à tant
	Color: string,
	Size: number, -- hauteur du paquet
}
export type Entry = { Id: string, Stage: number, Chance: { [string]: number } }

local Gifts = {}

Gifts.Season = "Christmas" -- event de Config/Season, dont dépend la sauvegarde

Gifts.Kinds = {
	{ Id = "GiftRed", Share = 0.7, Animal = 0.25, Candy = { 3, 5 }, Color = "#FF3B4E", Size = 5 },
	{ Id = "GiftGold", Share = 0.25, Animal = 0.5, Candy = { 10, 15 }, Color = "#FFC233", Size = 5.4 },
	{ Id = "GiftStar", Share = 0.05, Animal = 1, Candy = { 25, 25 }, Color = "#8FE8FF", Size = 6.4 },
} :: { Kind }

-- Quel animal, selon le cadeau (sur 100). `Stage` : étape de l'event à partir de laquelle il existe ; avant, sa part va
-- aux autres
Gifts.Animals = {
	{ Id = "WreathRobin", Stage = 1, Chance = { GiftRed = 50, GiftGold = 30, GiftStar = 5 } },
	{ Id = "ParcelGoose", Stage = 1, Chance = { GiftRed = 30, GiftGold = 30, GiftStar = 15 } },
	{ Id = "NutcrackerSquirrel", Stage = 1, Chance = { GiftRed = 14, GiftGold = 22, GiftStar = 30 } },
	{ Id = "SnowglobeTortoise", Stage = 1, Chance = { GiftRed = 5, GiftGold = 13, GiftStar = 30 } },
	{ Id = "ChimeOx", Stage = 2, Chance = { GiftRed = 0.9, GiftGold = 4, GiftStar = 14 } },
	{ Id = "FirMoose", Stage = 2, Chance = { GiftRed = 0.1, GiftGold = 1, GiftStar = 6 } },
} :: { Entry }

-- Descente : ils partent de From, au-dessus de leur place, et y sont après Seconds
Gifts.Fall = { Delay = 6, From = 60, Seconds = 8, Sway = 2.2, SwaySeconds = 3.1 }

-- Dans le lobby, à ramasser à pied : Count places prises dans Spots (X, Z), sur la pelouse
Gifts.Lobby = {
	Count = 3,
	Spots = {
		{ -30, 40 },
		{ 30, 40 },
		{ -66, 48 },
		{ 66, 46 },
		{ -20, 24 },
		{ 22, 22 },
		{ 0, 48 },
		{ -96, 44 },
		{ 94, 48 },
	},
	Near = 7, -- le toucher : distance du joueur au paquet
	Slack = 9, -- en plus, côté serveur : trajet de la demande
	Turn = 40, -- degrés par seconde
	Hop = { Every = 2.4, Seconds = 0.5, Height = 1.1 }, -- il sautille, comme si quelque chose voulait sortir
	Beam = { Height = 34, Width = 5, Transparency = 0.35 },
}

-- Dans chaque biome à portée, sous leur parachute : à viser au Sniper, ou touchés par chance au Lancer
Gifts.Lane = {
	PerZone = 3,
	Aside = 21, -- du milieu du couloir
	Margin = 14, -- du début et de la fin du biome
	Height = { 9, 15 }, -- du paquet, au-dessus du sol
	Bob = { Height = 0.8, Seconds = 4.2 },
	Range = 420, -- plus loin de la caméra, il ne bouge pas
	Grace = 1.5, -- cadeau visé juste avant la fin : la demande voyage
	-- Touché : le parachute s'envole, le paquet tombe
	Drop = { Seconds = 0.75, Gravity = 60, Chute = 26 },
}
Gifts.Throw = { Chance = 0.35 } -- au Lancer : un cadeau du biome atteint, en plus de l'animal

-- La fin : il disparaît dans un petit nuage
Gifts.Poof = { Count = 12, Size = 0.5 }

-- Ouverture (Config/ChestScene) : après un Lancer ou un Sniper, une fois rentré, le temps de voir sa prise
Gifts.Open = { After = 1.6, Check = 0.25 }

Gifts.ById = {} :: { [string]: Kind }
for _, kind in Gifts.Kinds do
	Gifts.ById[kind.Id] = kind
end

return Gifts
