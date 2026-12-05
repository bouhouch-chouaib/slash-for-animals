--!strict
-- Lames (doc 05 §5). Une lame donne des dés et un style d'attaque, pas de dégâts.
-- Noms affichés : Shared/Strings, clés "Blade.<Id>" et "Technique.<Signature>".
-- Archétypes (pour l'art, jamais affichés) : doc 05 §5 et doc 03 §4 bis.

export type Blade = {
	Id: string,
	Order: number,
	Rarity: string, -- Common, Uncommon, Rare, Epic, Legendary, Mythic, Cosmic, Divine
	Price: number, -- 0 = lame de départ
	Dice: { string }, -- types de dés (Config/Rolls.DiceFaces)
	AttackSet: string, -- Light, Katana, Heavy, Scythe, Dual
	Category: string, -- famille de mouvements à l'entraînement : Knife, Machete, Axe, Katana, Greatsword, Scythe, Dual
	Signature: string, -- technique des paliers 3 et 4
	V0: boolean,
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
		Id = "BushMachete",
		Order = 3,
		Rarity = "Common",
		Price = 2_000,
		Dice = { "Gold", "Normal" },
		AttackSet = "Light",
		Category = "Machete",
		Signature = "LeafStorm",
		V0 = true,
	},
	{
		Id = "DojoBokken",
		Order = 4,
		Rarity = "Uncommon",
		Price = 25_000,
		Dice = { "Gold", "Gold" },
		AttackSet = "Katana",
		Category = "Katana",
		Signature = "DojoShockwave",
		V0 = true,
	},
	{
		Id = "SilverWakizashi",
		Order = 5,
		Rarity = "Uncommon",
		Price = 300_000,
		Dice = { "Gold", "Gold", "Normal" },
		AttackSet = "Katana",
		Category = "Katana",
		Signature = "LightningDraw",
		V0 = true,
	},
	{
		Id = "EmberFang",
		Order = 6,
		Rarity = "Rare",
		Price = 1.5e6,
		Dice = { "Gold", "Gold", "Gold" },
		AttackSet = "Katana",
		Category = "Katana",
		Signature = "RingOfFire",
		V0 = true,
	},
	{
		Id = "TideEdge",
		Order = 7,
		Rarity = "Rare",
		Price = 20e6,
		Dice = { "Gold", "Gold", "Gold", "Normal" },
		AttackSet = "Katana",
		Category = "Katana",
		Signature = "GreatWave",
		V0 = false,
	},
	{
		Id = "TitanCleaver",
		Order = 8,
		Rarity = "Epic",
		Price = 300e6,
		Dice = { "Gold", "Gold", "Gold", "Gold" },
		AttackSet = "Heavy",
		Category = "Greatsword",
		Signature = "EarthSplitter",
		V0 = false,
	},
	{
		Id = "ThunderRail",
		Order = 9,
		Rarity = "Epic",
		Price = 3e9,
		Dice = { "Gold", "Gold", "Gold", "Gold", "Normal" },
		AttackSet = "Katana",
		Category = "Katana",
		Signature = "ThunderRush",
		V0 = false,
	},
	{
		Id = "SpectralScythe",
		Order = 10,
		Rarity = "Legendary",
		Price = 40e9,
		Dice = { "Gold", "Gold", "Gold", "Gold", "Gold" },
		AttackSet = "Scythe",
		Category = "Scythe",
		Signature = "Harvest",
		V0 = false,
	},
	{
		Id = "FrostEmberTwins",
		Order = 11,
		Rarity = "Legendary",
		Price = 500e9,
		Dice = { "Gold", "Gold", "Gold", "Gold", "Gold", "Normal" },
		AttackSet = "Dual",
		Category = "Dual",
		Signature = "ElementalCross",
		V0 = false,
	},
	{
		Id = "PrismBlade",
		Order = 12,
		Rarity = "Mythic",
		Price = 6e12,
		Dice = { "Gold", "Gold", "Gold", "Gold", "Gold", "Gold" },
		AttackSet = "Katana",
		Category = "Katana",
		Signature = "Refraction",
		V0 = false,
	},
	{
		Id = "VoidRender",
		Order = 13,
		Rarity = "Mythic",
		Price = 80e12,
		Dice = { "Gold", "Gold", "Gold", "Gold", "Gold", "Gold", "Normal" },
		AttackSet = "Heavy",
		Category = "Greatsword",
		Signature = "Breach",
		V0 = false,
	},
	{
		Id = "Starforged",
		Order = 14,
		Rarity = "Cosmic",
		Price = 1e15,
		Dice = { "Gold", "Gold", "Gold", "Gold", "Gold", "Gold", "Gold" },
		AttackSet = "Katana",
		Category = "Katana",
		Signature = "MeteorRain",
		V0 = false,
	},
	{
		Id = "ElderWyrmFang",
		Order = 15,
		Rarity = "Divine",
		Price = 15e15,
		Dice = { "Gold", "Gold", "Gold", "Gold", "Gold", "Gold", "Gold", "Gold" },
		AttackSet = "Heavy",
		Category = "Greatsword",
		Signature = "DragonBreath",
		V0 = false,
	},
} :: { Blade }

Blades.ById = {} :: { [string]: Blade }
for _, blade in Blades.List do
	Blades.ById[blade.Id] = blade
end

return Blades
