--!strict
-- Lames (doc 05 §5). Une lame donne des dés et un style d'attaque, pas de dégâts.
-- Noms affichés : Shared/Strings, clés "Blade.<Id>".
-- Archétypes (pour l'art, jamais affichés) : doc 05 §5 et doc 03 §4 bis.
-- Prix (17 déc., tools/balance/simulate.luau) : 4 lames dans la Prairie, 2 dans la Savane, 3 dans la Jungle, puis une par
-- biome. Chaque lame ajoute un dé ou en améliore un (normal → or → arc-en-ciel → void),
-- 8 dés au plus. Les dés glitch restent réservés aux dés bonus achetés.

export type Blade = {
	Id: string,
	Order: number,
	Rarity: string, -- Common, Uncommon, Rare, Epic, Legendary, Mythic, Exotic, Cosmic, Divine
	Price: number, -- 0 = lame de départ
	Dice: { string }, -- types de dés (Config/Rolls.DiceFaces)
	AttackSet: string, -- Light, Katana, Heavy, Scythe, Dual
	Category: string, -- famille de mouvements à l'entraînement : Knife, Machete, Axe, Katana, Greatsword, Scythe, Dual
	Signature: string, -- technique des paliers 3 et 4
	V0: boolean, -- en vente (les 25 depuis le 17 déc.) ; à faux, la lame sort de la boutique
	Follows: boolean?, -- lame d'event : elle prend la force de la meilleure lame du joueur (Blades.Event)
	Wood: boolean?, -- en bois : pas de bruit de métal à l'entraînement
}

local Blades = {}

Blades.StartBlade = "PocketKnife"

Blades.List = {
	{
		Id = "PocketKnife",
		Order = 1,
		Rarity = "Common",
		Price = 0,
		Dice = { "Normal" },
		AttackSet = "Light",
		Category = "Knife",
		Signature = "WhiteSlash",
		V0 = true,
	},
	{
		Id = "HunterKnife",
		Order = 2,
		Rarity = "Common",
		Price = 50,
		Dice = { "Gold" },
		AttackSet = "Light",
		Category = "Knife",
		Signature = "CrossSlash",
		V0 = true,
	},
	{
		Id = "LumberHatchet",
		Order = 3,
		Rarity = "Common",
		Price = 300,
		Dice = { "Gold", "Normal" },
		AttackSet = "Heavy",
		Category = "Axe",
		Signature = "TimberChop",
		V0 = true,
	},
	{
		Id = "BushMachete",
		Order = 4,
		Rarity = "Common",
		Price = 1_500,
		Dice = { "Gold", "Gold" },
		AttackSet = "Light",
		Category = "Machete",
		Signature = "LeafStorm",
		V0 = true,
	},
	{
		Id = "DojoBokken",
		Order = 5,
		Rarity = "Uncommon",
		Price = 9_000,
		Dice = { "Gold", "Gold", "Normal" },
		AttackSet = "Katana",
		Category = "Katana",
		Signature = "DojoShockwave",
		V0 = true,
		Wood = true,
	},
	{
		Id = "ShadowKunai",
		Order = 6,
		Rarity = "Uncommon",
		Price = 40_000,
		Dice = { "Gold", "Gold", "Gold" },
		AttackSet = "Light",
		Category = "Knife",
		Signature = "ShadowStep",
		V0 = true,
	},
	{
		Id = "RidgeKukri",
		Order = 7,
		Rarity = "Uncommon",
		Price = 250_000,
		Dice = { "Gold", "Gold", "Gold", "Normal" },
		AttackSet = "Light",
		Category = "Machete",
		Signature = "RidgeRend",
		V0 = true,
	},
	{
		Id = "SilverWakizashi",
		Order = 8,
		Rarity = "Uncommon",
		Price = 1.2e6,
		Dice = { "Gold", "Gold", "Gold", "Gold" },
		AttackSet = "Katana",
		Category = "Katana",
		Signature = "LightningDraw",
		V0 = true,
	},
	{
		Id = "EmberFang",
		Order = 9,
		Rarity = "Rare",
		Price = 6e6,
		Dice = { "Rainbow", "Gold", "Gold", "Gold" },
		AttackSet = "Katana",
		Category = "Katana",
		Signature = "RingOfFire",
		V0 = true,
	},
	{
		Id = "NorthAxe",
		Order = 10,
		Rarity = "Rare",
		Price = 350e6,
		Dice = { "Rainbow", "Gold", "Gold", "Gold", "Normal" },
		AttackSet = "Heavy",
		Category = "Axe",
		Signature = "Avalanche",
		V0 = true,
	},
	{
		Id = "TideEdge",
		Order = 11,
		Rarity = "Rare",
		Price = 15e9,
		Dice = { "Rainbow", "Gold", "Gold", "Gold", "Gold" },
		AttackSet = "Katana",
		Category = "Katana",
		Signature = "GreatWave",
		V0 = true,
	},
	{
		Id = "LunarSickle",
		Order = 12,
		Rarity = "Rare",
		Price = 700e9,
		Dice = { "Rainbow", "Rainbow", "Gold", "Gold", "Gold" },
		AttackSet = "Scythe",
		Category = "Scythe",
		Signature = "Moonfall",
		V0 = true,
	},
	{
		Id = "IronCleaver",
		Order = 13,
		Rarity = "Rare",
		Price = 30e12,
		Dice = { "Rainbow", "Rainbow", "Gold", "Gold", "Gold", "Normal" },
		AttackSet = "Heavy",
		Category = "Greatsword",
		Signature = "IronQuake",
		V0 = true,
	},
	{
		Id = "TitanCleaver",
		Order = 14,
		Rarity = "Epic",
		Price = 1.2e15,
		Dice = { "Rainbow", "Rainbow", "Gold", "Gold", "Gold", "Gold" },
		AttackSet = "Heavy",
		Category = "Greatsword",
		Signature = "EarthSplitter",
		V0 = true,
	},
	{
		Id = "ThunderRail",
		Order = 15,
		Rarity = "Epic",
		Price = 50e15,
		Dice = { "Rainbow", "Rainbow", "Rainbow", "Gold", "Gold", "Gold" },
		AttackSet = "Katana",
		Category = "Katana",
		Signature = "ThunderRush",
		V0 = true,
	},
	{
		Id = "ColossusAxe",
		Order = 16,
		Rarity = "Epic",
		Price = 2e18,
		Dice = { "Rainbow", "Rainbow", "Rainbow", "Gold", "Gold", "Gold", "Normal" },
		AttackSet = "Heavy",
		Category = "Axe",
		Signature = "ColossalSpin",
		V0 = true,
	},
	{
		Id = "VolcanoSplitter",
		Order = 17,
		Rarity = "Epic",
		Price = 80e18,
		Dice = { "Rainbow", "Rainbow", "Rainbow", "Gold", "Gold", "Gold", "Gold" },
		AttackSet = "Light",
		Category = "Machete",
		Signature = "Eruption",
		V0 = true,
	},
	{
		Id = "SpectralScythe",
		Order = 18,
		Rarity = "Legendary",
		Price = 3.5e21,
		Dice = { "Rainbow", "Rainbow", "Rainbow", "Rainbow", "Gold", "Gold", "Gold" },
		AttackSet = "Scythe",
		Category = "Scythe",
		Signature = "Harvest",
		V0 = true,
	},
	{
		Id = "FrostEmberTwins",
		Order = 19,
		Rarity = "Legendary",
		Price = 150e21,
		Dice = { "Rainbow", "Rainbow", "Rainbow", "Rainbow", "Gold", "Gold", "Gold", "Normal" },
		AttackSet = "Dual",
		Category = "Dual",
		Signature = "ElementalCross",
		V0 = true,
	},
	{
		Id = "WindFangs",
		Order = 20,
		Rarity = "Legendary",
		Price = 5e24,
		Dice = { "Rainbow", "Rainbow", "Rainbow", "Rainbow", "Gold", "Gold", "Gold", "Gold" },
		AttackSet = "Dual",
		Category = "Dual",
		Signature = "Cyclone",
		V0 = true,
	},
	{
		Id = "PrismBlade",
		Order = 21,
		Rarity = "Mythic",
		Price = 200e24,
		Dice = { "Rainbow", "Rainbow", "Rainbow", "Rainbow", "Rainbow", "Rainbow", "Gold", "Gold" },
		AttackSet = "Katana",
		Category = "Katana",
		Signature = "Refraction",
		V0 = true,
	},
	{
		Id = "VoidRender",
		Order = 22,
		Rarity = "Mythic",
		Price = 8e27,
		Dice = { "Rainbow", "Rainbow", "Rainbow", "Rainbow", "Rainbow", "Rainbow", "Rainbow", "Rainbow" },
		AttackSet = "Heavy",
		Category = "Greatsword",
		Signature = "Breach",
		V0 = true,
	},
	{
		Id = "Starforged",
		Order = 23,
		Rarity = "Cosmic",
		Price = 300e27,
		Dice = { "Void", "Void", "Rainbow", "Rainbow", "Rainbow", "Rainbow", "Rainbow", "Rainbow" },
		AttackSet = "Katana",
		Category = "Katana",
		Signature = "MeteorRain",
		V0 = true,
	},
	{
		Id = "EclipseAxe",
		Order = 24,
		Rarity = "Cosmic",
		Price = 12e30,
		Dice = { "Void", "Void", "Void", "Void", "Rainbow", "Rainbow", "Rainbow", "Rainbow" },
		AttackSet = "Heavy",
		Category = "Axe",
		Signature = "TotalEclipse",
		V0 = true,
	},
	{
		Id = "ElderWyrmFang", -- Ailes du Paradis ; ancien nom gardé, il est dans les sauvegardes
		Order = 25,
		Rarity = "Divine",
		Price = 15e33,
		Dice = { "Void", "Void", "Void", "Void", "Void", "Void", "Void", "Void" },
		AttackSet = "Heavy",
		Category = "Greatsword",
		Signature = "HeavenlyJudgment",
		V0 = true,
	},
} :: { Blade }

-- Lames d'un event : jamais vendues, visibles au Blade Shop seulement chez celui qui en a une. Leur force suit le joueur : le
-- rang de sa meilleure lame à lui, et les mêmes dés dont un amélioré (Shared/CurrentBlade). Order et Dice d'ici ne servent
-- qu'à défaut.
Blades.Event = {
	{
		Id = "GrandFinale", -- Bouquet Final : résolutions 2027 (Config/NewYear)
		Order = 1,
		Rarity = "Exclusive",
		Price = 0,
		Dice = { "Gold" },
		AttackSet = "Heavy",
		Category = "Greatsword",
		Signature = "GrandFinale",
		V0 = false,
		Follows = true,
	},
} :: { Blade }

-- Un dé de mieux : le moins bon monte d'un cran. Les dés glitch restent réservés aux achats
Blades.Upgrade = { Normal = "Gold", Gold = "Rainbow", Rainbow = "Void" } :: { [string]: string }

-- Les mêmes dés, dont le moins bon amélioré (tous au plus haut : rien ne change)
function Blades.better(dice: { string }): { string }
	local copy = table.clone(dice)
	for _, kind in { "Normal", "Gold", "Rainbow" } do
		for index = #copy, 1, -1 do
			if copy[index] == kind then
				copy[index] = Blades.Upgrade[kind]
				return copy
			end
		end
	end
	return copy
end

-- La meilleure lame de ce joueur, sans celles d'un event
function Blades.best(owned: { string }): string
	local best = Blades.StartBlade
	for _, blade in Blades.List do
		if table.find(owned, blade.Id) then
			best = blade.Id
		end
	end
	return best
end

Blades.ById = {} :: { [string]: Blade }
for _, list in { Blades.List, Blades.Event } do
	for _, blade in list do
		Blades.ById[blade.Id] = blade
	end
end

return Blades
