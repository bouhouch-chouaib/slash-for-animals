--!strict
-- Passes et produits Robux (doc 05 §9, liste validée le 16 déc.) : prix, effet, identifiant Roblox. Leur place dans la
-- boutique est dans Config/Shop ; les moments où une offre apparaît à l'écran, dans Products.Moments.
-- `Asset` : identifiant du pass ou du produit sur Roblox, 0 tant qu'il n'y est pas créé. MonetizationService vérifie,
-- encaisse et livre ; le prix affiché au joueur vient de Roblox dès qu'il est connu (prix régionaux).
-- `Open` : vente ouverte le 16 déc., tout le monde paie, testeurs compris (dans Studio, Roblox simule le paiement).
-- À faux, les joueurs voient « bientôt » et les testeurs (Shared/Testers) reçoivent l'achat sans payer.

local Products = {}

Products.Open = true

-- Ce qu'un achat simple donne, sans rien demander d'autre
export type Give = {
	LuckySlash: number?,
	Dice: string?, -- un dé de plus, pour toujours (Config/Rolls) ; plus vendu seul depuis les baies (17 déc.)
	Berry: string?, -- baie de chance (Config/Berries), mise dans le stock…
	Minutes: number?, -- argent : minutes du revenu actuel…
	Least: number?, -- …jamais moins que ça
	Share: number?, -- Range : part du seuil du prochain biome
	Boost: number?, -- x2 Range : secondes de jeu
	Egg: string?, -- œuf (Products.Eggs)…
	Count: number?, -- …et combien (œufs, baies)
}

-- Œuf de la boutique : celui qu'on montre (Assets/Eggs) et ce qui peut en éclore : des animaux à lui (`Animals`), ou
-- ceux du meilleur biome du joueur, par rang (`Ranks`, Shared/OfferMath.species)
export type Outcome = { Id: string, P: number }
export type RankOutcome = { Rank: number, P: number }
export type Egg = {
	Look: string,
	Animals: { Outcome }?,
	Ranks: { RankOutcome }?,
	Mutations: { Outcome },
	Sizes: { Outcome },
}

export type Product = {
	Id: string,
	Asset: number,
	Robux: number,
	Pass: boolean?, -- game pass (une seule fois, pour toujours) ; sinon produit développeur
	Bonus: { Stat: string, Mult: number }?, -- effet d'un pass
	Give: Give?,
	Gift: string?, -- pass offert à un autre joueur
	Odds: string?, -- achat au hasard : ses chances s'affichent avant (Shared/Odds), interdit dans certains pays
	Retired: boolean?, -- plus vendu (Products.List, fin) : il ne sert qu'à livrer un reçu ou un crédit en retard
	Soon: boolean?, -- montré dans la boutique, mais pas encore en vente, même pour les testeurs
}

-- Œufs de mutation (demande de Chouaib du 23 déc.) : un des quatre animaux les plus rares du meilleur biome du joueur,
-- toujours dans la mutation de l'œuf, au moins LARGE. Chances choisies par Claude.
local ZONE_RANKS: { RankOutcome } = {
	{ Rank = 4, P = 0.45 },
	{ Rank = 5, P = 0.33 },
	{ Rank = 6, P = 0.17 },
	{ Rank = 7, P = 0.05 },
}
local ZONE_SIZES: { Outcome } = {
	{ Id = "Large", P = 0.25 },
	{ Id = "Huge", P = 0.35 },
	{ Id = "Massive", P = 0.25 },
	{ Id = "Gigantic", P = 0.12 },
	{ Id = "Colossal", P = 0.03 },
}

-- Œufs de la boutique. Les animaux de l'œuf de lames n'existent nulle part ailleurs (Config/Animals.Event, Event
-- « Shop »). Toutes ces chances sont affichées par ODDS.
Products.Eggs = {
	Rainbow = {
		Look = "RainbowEgg",
		Ranks = ZONE_RANKS,
		Mutations = { { Id = "Rainbow", P = 1 } },
		Sizes = ZONE_SIZES,
	},
	Diamond = {
		Look = "DiamondEgg",
		Ranks = ZONE_RANKS,
		Mutations = { { Id = "Diamond", P = 1 } },
		Sizes = ZONE_SIZES,
	},
	Blade = {
		Look = "Blade",
		Animals = {
			{ Id = "AxeBoar", P = 0.7 },
			{ Id = "SaberFalcon", P = 0.25 },
			{ Id = "ThousandSwordBear", P = 0.05 },
		},
		Mutations = {
			{ Id = "None", P = 0.5 },
			{ Id = "Silver", P = 0.22 },
			{ Id = "Gold", P = 0.17 },
			{ Id = "Ruby", P = 0.07 },
			{ Id = "Rainbow", P = 0.035 },
			{ Id = "Diamond", P = 0.005 },
		},
		Sizes = {
			{ Id = "Normal", P = 0.3 },
			{ Id = "Big", P = 0.28 },
			{ Id = "Large", P = 0.2 },
			{ Id = "Huge", P = 0.13 },
			{ Id = "Massive", P = 0.09 },
		},
	},
} :: { [string]: Egg }

Products.List = {
	-- Passes
	{ Id = "PassCash", Asset = 2123791465, Robux = 99, Pass = true, Bonus = { Stat = "Cash", Mult = 2 } },
	{ Id = "PassRange", Asset = 2123637654, Robux = 149, Pass = true, Bonus = { Stat = "Range", Mult = 2 } },

	-- Boutique
	{ Id = "BladeEgg1", Asset = 3746895233, Robux = 79, Give = { Egg = "Blade", Count = 1 }, Odds = "Egg" },
	{ Id = "BladeEgg3", Asset = 3746895238, Robux = 199, Give = { Egg = "Blade", Count = 3 }, Odds = "Egg" },
	{ Id = "BladeEgg10", Asset = 3746895243, Robux = 599, Give = { Egg = "Blade", Count = 10 }, Odds = "Egg" },
	-- Œufs de mutation (23 déc.) : prix validés par Chouaib, produits créés sur Roblox ; retirer Soon quand les modèles
	-- RainbowEgg et DiamondEgg seront dans la place (Assets/Eggs), sinon on vendrait un œuf invisible
	{
		Id = "RainbowEgg1",
		Asset = 3750813040,
		Robux = 79,
		Give = { Egg = "Rainbow", Count = 1 },
		Odds = "Egg",
		Soon = true,
	},
	{
		Id = "RainbowEgg3",
		Asset = 3750813048,
		Robux = 199,
		Give = { Egg = "Rainbow", Count = 3 },
		Odds = "Egg",
		Soon = true,
	},
	{
		Id = "DiamondEgg1",
		Asset = 3750813055,
		Robux = 199,
		Give = { Egg = "Diamond", Count = 1 },
		Odds = "Egg",
		Soon = true,
	},
	{
		Id = "DiamondEgg3",
		Asset = 3750813064,
		Robux = 499,
		Give = { Egg = "Diamond", Count = 3 },
		Odds = "Egg",
		Soon = true,
	},
	{ Id = "LuckySlash1", Asset = 3746879538, Robux = 15, Give = { LuckySlash = 1 }, Odds = "LuckySlash" },
	{ Id = "LuckySlash3", Asset = 3746879700, Robux = 39, Give = { LuckySlash = 3 }, Odds = "LuckySlash" },
	{ Id = "LuckySlash10", Asset = 3746879705, Robux = 119, Give = { LuckySlash = 10 }, Odds = "LuckySlash" },
	{ Id = "CashS", Asset = 3746879706, Robux = 24, Give = { Minutes = 10, Least = 50_000 } },
	{ Id = "CashM", Asset = 3746879708, Robux = 59, Give = { Minutes = 50, Least = 100_000 } },
	{ Id = "CashL", Asset = 3746879709, Robux = 79, Give = { Minutes = 120, Least = 500_000 } },
	{ Id = "CashXL", Asset = 3746879712, Robux = 199, Give = { Minutes = 400, Least = 1_000_000 } },
	{ Id = "RangeS", Asset = 3746879715, Robux = 39, Give = { Share = 0.2 } },
	{ Id = "RangeM", Asset = 3746879719, Robux = 99, Give = { Share = 0.5 } },
	{ Id = "RangeL", Asset = 3746879721, Robux = 179, Give = { Share = 1 } },
	-- Baies de chance (17 déc., à la place des dés) : 0 tant qu'elles ne sont pas créées sur Roblox
	{ Id = "BerryGold1", Asset = 3747149181, Robux = 5, Give = { Berry = "Gold", Count = 1 }, Odds = "Berry" },
	{ Id = "BerryGold3", Asset = 3747149184, Robux = 12, Give = { Berry = "Gold", Count = 3 }, Odds = "Berry" },
	{ Id = "BerryRainbow1", Asset = 3747149191, Robux = 9, Give = { Berry = "Rainbow", Count = 1 }, Odds = "Berry" },
	{ Id = "BerryRainbow3", Asset = 3747149196, Robux = 24, Give = { Berry = "Rainbow", Count = 3 }, Odds = "Berry" },
	{ Id = "BerryDiamond1", Asset = 3747149197, Robux = 15, Give = { Berry = "Diamond", Count = 1 }, Odds = "Berry" },
	{ Id = "BerryDiamond3", Asset = 3747149198, Robux = 39, Give = { Berry = "Diamond", Count = 3 }, Odds = "Berry" },
	{ Id = "BerryMassive1", Asset = 3747149203, Robux = 9, Give = { Berry = "Massive", Count = 1 }, Odds = "Berry" },
	{ Id = "BerryMassive3", Asset = 3747149207, Robux = 24, Give = { Berry = "Massive", Count = 3 }, Odds = "Berry" },
	{ Id = "GiftCash", Asset = 3746879729, Robux = 99, Gift = "PassCash" },
	{ Id = "GiftRange", Asset = 3746879901, Robux = 149, Gift = "PassRange" },

	-- Au bon moment
	{
		Id = "Starter",
		Asset = 3746879905,
		Robux = 49,
		Give = { LuckySlash = 1, Dice = "Gold", Boost = 900 },
		Odds = "Starter",
	},
	{ Id = "MutationUp", Asset = 3746879909, Robux = 49 },
	{ Id = "Twin", Asset = 3746879914, Robux = 99 },
	{ Id = "Ticket", Asset = 3746879918, Robux = 49, Odds = "Ticket" },
	{ Id = "RangeBoost", Asset = 3746879932, Robux = 29, Give = { Boost = 900 } },
	{ Id = "OfflineDouble", Asset = 3746879937, Robux = 39 },
	{ Id = "QuestChests", Asset = 3746879944, Robux = 29, Odds = "QuestChests" },

	-- Retirés de la vente : les dés le 17 déc. (remplacés par les baies), les autres le 23 déc. (demande de Chouaib : trop
	-- de produits, trop d'offres d'animaux à l'écran). Ne jamais les effacer : un joueur peut avoir un reçu ou un crédit
	-- en attente. QuestSwap sert encore au changement de quête gratuit du jour.
	{ Id = "DiceGold", Asset = 3746879724, Robux = 29, Give = { Dice = "Gold" }, Odds = "Dice", Retired = true },
	{ Id = "DiceRainbow", Asset = 3746879726, Robux = 69, Give = { Dice = "Rainbow" }, Odds = "Dice", Retired = true },
	{ Id = "Lure", Asset = 3746879923, Robux = 49, Odds = "Capture", Retired = true },
	{ Id = "LureLast", Asset = 3746879927, Robux = 149, Odds = "Capture", Retired = true },
	{ Id = "Recall", Asset = 3746879930, Robux = 79, Odds = "Recall", Retired = true },
	{ Id = "QuestSwap", Asset = 3746879942, Robux = 9, Retired = true },
} :: { Product }

Products.BoostMult = 2 -- x2 Range à durée limitée ; il se multiplie avec le pass

-- Quand chaque offre apparaît, et ses limites. Le serveur les vérifie.
Products.Moments = {
	Starter = { Caught = 8, Seconds = 86_400 }, -- proposé à partir de la 8ᵉ prise, pendant 24 h, une seule fois
	-- Seulement les vraies belles prises (23 déc.) : à 1 sur 100, le bouton revenait plus d'une prise sur trois
	MutationUp = { OneIn = 1_000, Last = "Rainbow" }, -- belle prise en main ; jamais jusqu'à Diamant
	Twin = { OneIn = 10_000 },
	Ticket = { From = 0.12, To = 0.95 }, -- avancement dans le biome d'après, de la jauge vide à la jauge pleine
	-- Il manque au plus `Missing` espèces au biome. From, To : secteur du milieu, où elles passent toutes
	Lure = { Missing = 2, LastRank = 7, From = 0.36, To = 0.62 },
	Recall = { Seconds = 90 }, -- le rare est parti depuis moins de…
	RangeBoost = { TrainSeconds = 120 },
	Popup = { Seconds = 18, Calm = 1.5 }, -- durée d'une offre en haut de l'écran ; écran libre depuis…
}

Products.ReceiptsKept = 100 -- derniers achats gardés dans la sauvegarde : un reçu redonné ne compte pas deux fois
Products.PassCheckSeconds = 60 -- un pass se relit régulièrement (essai gratuit fini, achat sur le site)

Products.ById = {} :: { [string]: Product }
for _, product in Products.List do
	Products.ById[product.Id] = product
end

return Products
