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
	Bits: { string }, -- éclats au moment du coup : jamais de rouge (doc 03 §4)
	Size: number, -- hauteur du paquet
}
export type Entry = { Id: string, Stage: number, Chance: { [string]: number } }

local Gifts = {}

Gifts.Season = "Christmas" -- event de Config/Season, dont dépend la sauvegarde

Gifts.Kinds = {
	{
		Id = "GiftRed",
		Share = 0.7,
		Animal = 0.25,
		Candy = { 3, 5 },
		Color = "#FF3B4E",
		Bits = { "#FFC233", "#FFFFFF", "#FFF3DC" },
		Size = 5,
	},
	{
		Id = "GiftGold",
		Share = 0.25,
		Animal = 0.5,
		Candy = { 10, 15 },
		Color = "#FFC233",
		Bits = { "#FFC233", "#FFFFFF", "#FFF6C8" },
		Size = 5.4,
	},
	{
		Id = "GiftStar",
		Share = 0.05,
		Animal = 1,
		Candy = { 25, 25 },
		Color = "#8FE8FF",
		Bits = { "#8FE8FF", "#FFFFFF", "#FFD23F" },
		Size = 6.4,
	},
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

-- Cadeau de sucres d'orge : le joueur le tranche d'un coup de lame, là où il est, sans quitter sa caméra
Gifts.Cut = {
	Reach = 4.2, -- il s'en approche jusque-là pendant l'élan
	Lunge = 9, -- de plus loin, le cadeau s'ouvre sans lui
	Windup = 0.17, -- de l'élan à l'impact
	Swing = 0.5, -- le geste entier
	Hold = 0.06, -- arrêt sur l'impact : le paquet est tout blanc
	Shake = { Amplitude = 0.45, Seconds = 0.3 },
	Scale = 1.25, -- de la coupe
	-- Les deux morceaux glissent le long de la coupe, retombent et s'effacent
	Halves = { Seconds = 1, Fade = 0.3, Gravity = 62, Side = 9, Up = 17, Spin = 210, Low = 0.3 },
	Inside = "#FFF3DC",
	Burst = { Count = 9, Size = 0.4 }, -- morceaux de papier, par couleur
}
-- Pris au Sniper ou au Lancer : une fois rentré, il tombe devant le joueur, qui va le trancher
Gifts.Land = {
	Ahead = 8.5,
	From = 46,
	Seconds = 0.5,
	Shake = { Amplitude = 0.35, Seconds = 0.25 },
	Beat = 0.1, -- posé, avant de pouvoir le trancher
	Wait = 1.2, -- resté devant sans avancer : il s'ouvre tout seul après
	HandsFull = 40, -- on attend qu'il ait posé l'animal qu'il porte, au plus ce temps
}
-- Les sucres d'orge jaillissent, rebondissent et attendent au sol : marcher dessus les ramasse, une note plus haut à
-- chaque fois. Autant de cannes que de sucres d'orge gagnés ; les petits bonbons ne sont là que pour le plaisir
Gifts.Spill = {
	Ring = { 4.5, 11 }, -- du cadeau
	Every = 0.022, -- d'un bonbon à l'autre
	Up = { 7, 12 }, -- hauteur du jet
	Seconds = { 0.55, 0.8 },
	Bounce = { Height = 1.3, Seconds = 0.24 },
	Hover = 0.7, -- hauteur d'une canne au repos
	Bob = { Height = 0.28, Seconds = 1.6 },
	Turn = 110, -- degrés par seconde
	Tilt = 16,
	Near = { Cane = 3.8, Bit = 4.6 }, -- distance du joueur
	PullSeconds = 0.15, -- elle file vers lui
	Bits = 14,
	BitSize = 0.62,
	BitColors = { "#FFC233", "#FFFFFF", "#2FB344", "#FF9AD5" },
	Keep = 22, -- puis tout ce qui reste vient à lui
	Stagger = 0.05,
	Notes = { 0, 2, 4, 7, 9 }, -- gamme, en demi-tons ; elle recommence une octave plus haut
	Octaves = 2,
	Popup = { Seconds = 0.6, Rise = 2.6, Text = 46 },
	Total = { Seconds = 1.5, Up = 4.6, Text = 66 },
}
-- Une canne : blocs (Shared/Blocks), en studs
Gifts.Cane = {
	{ Name = "Stem1", Size = { 0.48, 0.52, 0.48 }, Offset = { 0, 0.26, 0 }, Color = "#E3263A" },
	{ Name = "Stem2", Size = { 0.48, 0.5, 0.48 }, Offset = { 0, 0.77, 0 }, Color = "#FFFFFF" },
	{ Name = "Stem3", Size = { 0.48, 0.5, 0.48 }, Offset = { 0, 1.27, 0 }, Color = "#E3263A" },
	{ Name = "Stem4", Size = { 0.48, 0.5, 0.48 }, Offset = { 0, 1.77, 0 }, Color = "#FFFFFF" },
	{ Name = "Hook1", Size = { 0.5, 0.52, 0.48 }, Offset = { 0.03, 2.28, 0 }, Color = "#E3263A" },
	{ Name = "Hook2", Size = { 0.48, 0.48, 0.48 }, Offset = { 0.5, 2.56, 0 }, Color = "#FFFFFF" },
	{ Name = "Hook3", Size = { 0.48, 0.52, 0.48 }, Offset = { 0.96, 2.3, 0 }, Color = "#E3263A" },
	{ Name = "Hook4", Size = { 0.46, 0.4, 0.46 }, Offset = { 0.98, 1.85, 0 }, Color = "#FFFFFF" },
}

-- Une fois rentré d'un Lancer ou d'un Sniper, délai avant l'ouverture : le temps de voir sa prise si le cadeau cache un
-- animal (After, Config/ChestScene) ; presque rien pour des sucres d'orge (Cut), il a déjà posé son animal
Gifts.Open = { After = 1, Cut = 0.2, Check = 0.1, Retry = 0.2 }

Gifts.ById = {} :: { [string]: Kind }
for _, kind in Gifts.Kinds do
	Gifts.ById[kind.Id] = kind
end

return Gifts
