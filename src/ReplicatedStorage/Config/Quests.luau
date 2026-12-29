--!strict
-- Quêtes du jour (doc 02 §14) : chez Kitsu, 3 quêtes ouvrent un coffre, et il y a 4 coffres par jour.
-- Un seul coffre à la fois : finir ses 3 quêtes lance tout de suite celles du suivant, plus dures. Elles sont
-- tirées à ce moment-là, d'après le joueur : son dernier biome, son mannequin, son revenu (Shared/QuestMath).
-- Chaque coffre a une quête de chaque famille : la chasse, l'adresse, l'entraînement et l'argent.

export type Reward = {
	Minutes: number?, -- argent : minutes du revenu actuel…
	Floor: number?, -- …jamais moins que tant de secondes du revenu de base de son dernier biome…
	Least: number?, -- …ni que ce montant
	Share: number?, -- Range : part de l'écart entre son biome et le suivant
	LuckySlash: number?,
	Boost: number?, -- x2 Range : secondes de jeu
	Egg: string?, -- œuf (Quests.Eggs)
}
export type Tier = { Id: string, Goals: { [string]: any }, Reward: Reward }
export type Egg = {
	Ranks: { { Rank: number, P: number } }, -- rang dans son dernier biome (0 à 7)
	Mutations: { { Id: string, P: number } },
	Sizes: { { Id: string, P: number } },
	-- L'animal rapporte au moins `Share` du revenu de la base au moment où l'œuf est pris (QuestMath.lift) : sa taille
	-- et sa mutation montent cran par cran jusque-là, sans dépasser celles-ci
	Worth: { Share: number, Size: string, Mutation: string }?,
}

local Quests = {}

Quests.DaySeconds = 86_400 -- tout le monde change de jour à minuit UTC
Quests.PerTier = 3
Quests.FreeSwaps = 1 -- quêtes qu'on peut changer gratuitement chaque jour ; ensuite, c'est un achat (Config/Products)

-- Familles : une quête de chacune par coffre ; jamais deux fois de suite la même sorte
Quests.Families = {
	{ "Catch", "CatchZone", "CatchRarity" },
	{ "Exceptional", "Sniper", "Mutation", "Size" },
	{ "Range", "Bubbles", "Earn", "Sell" },
}

-- Objectifs. Nombre seul : tant de fois.
--   CatchZone   dans son dernier biome
--   CatchRarity Rank : la rareté de ce rang dans son dernier biome, ou mieux
--   Size        cette taille, ou plus grand
--   Range       secondes d'entraînement avec son mannequin
--   Earn        secondes de son revenu
Quests.Tiers = {
	{
		Id = "Wood",
		Goals = {
			Catch = 2,
			CatchZone = 2,
			CatchRarity = { Amount = 1, Rank = 2 },
			Exceptional = 1,
			Sniper = 1,
			Mutation = 1,
			Size = { Amount = 2, Size = "Big" },
			Range = 45,
			Bubbles = 2,
			Earn = 120,
			Sell = 1,
		},
		Reward = { Minutes = 8, Floor = 120, Least = 500 },
	},
	{
		Id = "Silver",
		Goals = {
			Catch = 5,
			CatchZone = 4,
			CatchRarity = { Amount = 2, Rank = 3 },
			Exceptional = 2,
			Sniper = 3,
			Mutation = 2,
			Size = { Amount = 2, Size = "Large" },
			Range = 120,
			Bubbles = 5,
			Earn = 300,
			Sell = 3,
		},
		Reward = { Share = 0.15, Minutes = 8, Floor = 120, Least = 1_500 },
	},
	{
		Id = "Gold",
		Goals = {
			Catch = 9,
			CatchZone = 7,
			CatchRarity = { Amount = 2, Rank = 4 },
			Exceptional = 4,
			Sniper = 5,
			Mutation = 3,
			Size = { Amount = 4, Size = "Large" },
			Range = 240,
			Bubbles = 10,
			Earn = 600,
			Sell = 6,
		},
		Reward = { LuckySlash = 1, Minutes = 15, Floor = 240, Least = 4_000 },
	},
	{
		Id = "Dragon",
		Goals = {
			Catch = 15,
			CatchZone = 12,
			CatchRarity = { Amount = 1, Rank = 5 },
			Exceptional = 6,
			Sniper = 8,
			Mutation = 5,
			Size = { Amount = 2, Size = "Huge" },
			Range = 420,
			Bubbles = 16,
			Earn = 1_200,
			Sell = 10,
		},
		Reward = { Egg = "Quest", Minutes = 25, Floor = 480, Least = 10_000 },
	},
} :: { Tier }

-- Série moyenne d'une séance d'entraînement : la Range demandée tient compte du multiplicateur qui monte
Quests.TrainStreak = 1.2

-- Raretés, de la plus commune à la plus rare. Une rareté hors échelle (Météo, Mystère) compte toujours.
Quests.Rarities = {
	"Common",
	"Uncommon",
	"Rare",
	"Epic",
	"Legendary",
	"Mythic",
	"Exotic",
	"Ethereal",
	"Celestial",
	"Secret",
	"Divine",
	"Omega",
	"Cosmic",
	"Supreme",
}

-- Œufs des coffres : un animal de son dernier biome, qui éclot à l'ouverture
Quests.Eggs = {
	Quest = {
		Ranks = { { Rank = 4, P = 0.5 }, { Rank = 5, P = 0.34 }, { Rank = 6, P = 0.15 }, { Rank = 7, P = 0.01 } },
		Mutations = {
			{ Id = "None", P = 0.3 },
			{ Id = "Silver", P = 0.33 },
			{ Id = "Gold", P = 0.255 },
			{ Id = "Ruby", P = 0.08 },
			{ Id = "Rainbow", P = 0.03 },
			{ Id = "Diamond", P = 0.005 },
		},
		Sizes = {
			{ Id = "Large", P = 0.5 },
			{ Id = "Huge", P = 0.36 },
			{ Id = "Massive", P = 0.14 },
		},
	},
	-- Coffre gratuit (Config/FreeChest)
	Welcome = {
		Ranks = { { Rank = 3, P = 0.45 }, { Rank = 4, P = 0.35 }, { Rank = 5, P = 0.2 } },
		Mutations = {
			{ Id = "None", P = 0.35 },
			{ Id = "Silver", P = 0.38 },
			{ Id = "Gold", P = 0.23 },
			{ Id = "Ruby", P = 0.04 },
		},
		Sizes = { { Id = "Big", P = 0.55 }, { Id = "Large", P = 0.35 }, { Id = "Huge", P = 0.1 } },
	},
	-- La flamme du jour (Config/Daily) : l'œuf devient plus rare à mesure qu'elle dure. Toujours au moins ce que l'écran
	-- promet (Strings, Daily.Egg) : Or ou mieux les premiers jours, Rubis ou mieux pour le géant
	FlameSpark = {
		Ranks = { { Rank = 4, P = 0.5 }, { Rank = 5, P = 0.38 }, { Rank = 6, P = 0.12 } },
		Mutations = { { Id = "Gold", P = 0.75 }, { Id = "Ruby", P = 0.2 }, { Id = "Rainbow", P = 0.05 } },
		Sizes = { { Id = "Large", P = 0.6 }, { Id = "Huge", P = 0.4 } },
		Worth = { Share = 0.2, Size = "Massive", Mutation = "Rainbow" },
	},
	FlameWarm = {
		Ranks = { { Rank = 4, P = 0.42 }, { Rank = 5, P = 0.42 }, { Rank = 6, P = 0.16 } },
		Mutations = { { Id = "Gold", P = 0.62 }, { Id = "Ruby", P = 0.3 }, { Id = "Rainbow", P = 0.08 } },
		Sizes = { { Id = "Large", P = 0.5 }, { Id = "Huge", P = 0.5 } },
		Worth = { Share = 0.2, Size = "Massive", Mutation = "Rainbow" },
	},
	FlameHot = {
		Ranks = { { Rank = 4, P = 0.32 }, { Rank = 5, P = 0.45 }, { Rank = 6, P = 0.22 }, { Rank = 7, P = 0.01 } },
		Mutations = {
			{ Id = "Gold", P = 0.49 },
			{ Id = "Ruby", P = 0.38 },
			{ Id = "Rainbow", P = 0.12 },
			{ Id = "Diamond", P = 0.01 },
		},
		Sizes = { { Id = "Large", P = 0.35 }, { Id = "Huge", P = 0.55 }, { Id = "Massive", P = 0.1 } },
		Worth = { Share = 0.22, Size = "Massive", Mutation = "Rainbow" },
	},
	FlameWild = {
		Ranks = { { Rank = 4, P = 0.25 }, { Rank = 5, P = 0.45 }, { Rank = 6, P = 0.28 }, { Rank = 7, P = 0.02 } },
		Mutations = {
			{ Id = "Gold", P = 0.33 },
			{ Id = "Ruby", P = 0.48 },
			{ Id = "Rainbow", P = 0.17 },
			{ Id = "Diamond", P = 0.02 },
		},
		Sizes = { { Id = "Large", P = 0.2 }, { Id = "Huge", P = 0.6 }, { Id = "Massive", P = 0.2 } },
		Worth = { Share = 0.25, Size = "Massive", Mutation = "Rainbow" },
	},
	FlameGiant = {
		Ranks = { { Rank = 4, P = 0.4 }, { Rank = 5, P = 0.4 }, { Rank = 6, P = 0.18 }, { Rank = 7, P = 0.02 } },
		Mutations = { { Id = "Ruby", P = 0.8 }, { Id = "Rainbow", P = 0.17 }, { Id = "Diamond", P = 0.03 } },
		Sizes = { { Id = "Huge", P = 0.7 }, { Id = "Massive", P = 0.3 } },
		Worth = { Share = 0.3, Size = "Gigantic", Mutation = "Rainbow" },
	},
	FlameRainbow = {
		Ranks = { { Rank = 4, P = 0.3 }, { Rank = 5, P = 0.45 }, { Rank = 6, P = 0.22 }, { Rank = 7, P = 0.03 } },
		Mutations = { { Id = "Rainbow", P = 1 } },
		Sizes = { { Id = "Huge", P = 0.7 }, { Id = "Massive", P = 0.3 } },
		Worth = { Share = 0.35, Size = "Gigantic", Mutation = "Rainbow" },
	},
	FlameDiamond = {
		Ranks = { { Rank = 5, P = 0.6 }, { Rank = 6, P = 0.35 }, { Rank = 7, P = 0.05 } },
		Mutations = { { Id = "Diamond", P = 1 } },
		Sizes = { { Id = "Huge", P = 0.6 }, { Id = "Massive", P = 0.4 } },
		Worth = { Share = 0.4, Size = "Gigantic", Mutation = "Diamond" },
	},
	-- Œufs du boss du Nouvel An (Config/Boss.Eggs) : trois gros par jour au plus, d'où des tirages plus sages que la flamme
	YearBronze = {
		Ranks = { { Rank = 3, P = 0.5 }, { Rank = 4, P = 0.4 }, { Rank = 5, P = 0.1 } },
		Mutations = { { Id = "None", P = 0.45 }, { Id = "Silver", P = 0.4 }, { Id = "Gold", P = 0.15 } },
		Sizes = { { Id = "Normal", P = 0.3 }, { Id = "Big", P = 0.45 }, { Id = "Large", P = 0.25 } },
		Worth = { Share = 0.03, Size = "Large", Mutation = "Gold" },
	},
	YearSilver = {
		Ranks = { { Rank = 4, P = 0.6 }, { Rank = 5, P = 0.34 }, { Rank = 6, P = 0.06 } },
		Mutations = { { Id = "Silver", P = 0.6 }, { Id = "Gold", P = 0.36 }, { Id = "Ruby", P = 0.04 } },
		Sizes = { { Id = "Big", P = 0.4 }, { Id = "Large", P = 0.5 }, { Id = "Huge", P = 0.1 } },
		Worth = { Share = 0.08, Size = "Huge", Mutation = "Ruby" },
	},
	YearGold = {
		Ranks = { { Rank = 4, P = 0.5 }, { Rank = 5, P = 0.4 }, { Rank = 6, P = 0.1 } },
		Mutations = { { Id = "Gold", P = 0.85 }, { Id = "Ruby", P = 0.13 }, { Id = "Rainbow", P = 0.02 } },
		Sizes = { { Id = "Big", P = 0.2 }, { Id = "Large", P = 0.6 }, { Id = "Huge", P = 0.2 } },
		Worth = { Share = 0.15, Size = "Massive", Mutation = "Rainbow" },
	},
	YearMidnight = {
		Ranks = { { Rank = 4, P = 0.4 }, { Rank = 5, P = 0.43 }, { Rank = 6, P = 0.16 }, { Rank = 7, P = 0.01 } },
		Mutations = { { Id = "Gold", P = 0.7 }, { Id = "Ruby", P = 0.25 }, { Id = "Rainbow", P = 0.05 } },
		Sizes = { { Id = "Large", P = 0.6 }, { Id = "Huge", P = 0.4 } },
		Worth = { Share = 0.25, Size = "Massive", Mutation = "Rainbow" },
	},
} :: { [string]: Egg }

Quests.SyncSeconds = 1 -- l'avancement d'une quête continue (Range, argent) part au client au plus une fois par seconde
Quests.ClaimDistance = 40 -- il faut être près de Kitsu pour ouvrir un coffre (studs)

return Quests
