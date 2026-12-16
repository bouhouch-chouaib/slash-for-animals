--!strict
-- Animaux des biomes (doc 05 §3) ; un rang qui manque dans un biome est emprunté au Marais en attendant
-- (Animals.forZone). Revenu = revenu de base de la
-- zone × multiplicateur du rang, gardé en valeur exacte ici pour pouvoir régler une espèce à la main après les playtests.
-- Animaux des événements météo : à part (Animals.Event), dans aucun biome.
-- Les noms affichés sont dans Shared/Strings (clé "Animal.<Id>").
-- Raretés (décision du 14 déc.) : jamais plus de 2 fois la même dans une zone, et chaque zone décale d'un rang par
-- rapport à la précédente (Prairie : C, PC, PC, R, R, É, É, L ; Savane : PC, PC, R, R, É, É, L, L ; …).

export type Animal = {
	Id: string,
	Zone: string,
	Rank: number, -- 0 = le plus commun, 7 = le plus rare
	Rarity: string, -- Common, Uncommon, Rare, Epic, Legendary, Mythic, Exotic, Ethereal, Celestial, Secret, Divine, Omega, Cosmic, Weather (événements)
	Income: number, -- $/s avant mutation et taille ; animal d'événement : × le revenu de base du biome de capture
	Event: string?, -- événement météo qui l'amène (Config/Weather) ; sa « Zone » est alors cet événement
	Height: number, -- hauteur vraie d'un animal de taille Normal (studs) ; le joueur fait 5,5, une porte 14
	Long: number, -- sa longueur (ou sa largeur si elle est plus grande), en part de sa hauteur
}

local Zones = require("./Zones")

local Animals = {}

Animals.List = {
	-- Prairie
	{ Id = "Chick", Zone = "Meadow", Rank = 0, Rarity = "Common", Income = 1, Height = 3.8, Long = 0.79 },
	{ Id = "Bunny", Zone = "Meadow", Rank = 1, Rarity = "Uncommon", Income = 1.5, Height = 4.8, Long = 0.72 },
	{ Id = "Frog", Zone = "Meadow", Rank = 2, Rarity = "Uncommon", Income = 2.2, Height = 3.8, Long = 1.07 },
	{ Id = "Sheep", Zone = "Meadow", Rank = 3, Rarity = "Rare", Income = 3.3, Height = 5.8, Long = 1.27 },
	{ Id = "Pig", Zone = "Meadow", Rank = 4, Rarity = "Rare", Income = 5, Height = 5.4, Long = 1.34 },
	{ Id = "Fox", Zone = "Meadow", Rank = 5, Rarity = "Epic", Income = 7.5, Height = 5.8, Long = 1.59 },
	{ Id = "Pony", Zone = "Meadow", Rank = 6, Rarity = "Epic", Income = 11, Height = 8.2, Long = 1.1 },
	{ Id = "GladeStag", Zone = "Meadow", Rank = 7, Rarity = "Legendary", Income = 17, Height = 12, Long = 0.81 },

	-- Savane
	{ Id = "Meerkat", Zone = "Savanna", Rank = 0, Rarity = "Uncommon", Income = 30, Height = 4.8, Long = 0.76 },
	{ Id = "Warthog", Zone = "Savanna", Rank = 1, Rarity = "Uncommon", Income = 45, Height = 5.6, Long = 1.44 },
	{ Id = "Zebra", Zone = "Savanna", Rank = 2, Rarity = "Rare", Income = 66, Height = 8.2, Long = 1.08 },
	{ Id = "Ostrich", Zone = "Savanna", Rank = 3, Rarity = "Rare", Income = 99, Height = 10.5, Long = 0.66 },
	{ Id = "Giraffe", Zone = "Savanna", Rank = 4, Rarity = "Epic", Income = 150, Height = 13.8, Long = 0.59 },
	{ Id = "Rhino", Zone = "Savanna", Rank = 5, Rarity = "Epic", Income = 225, Height = 7.8, Long = 1.51 },
	{ Id = "Elephant", Zone = "Savanna", Rank = 6, Rarity = "Legendary", Income = 330, Height = 9.8, Long = 1.4 },
	{ Id = "SolarLion", Zone = "Savanna", Rank = 7, Rarity = "Legendary", Income = 510, Height = 9.4, Long = 1.03 },

	-- Jungle
	{ Id = "DartFrog", Zone = "Jungle", Rank = 0, Rarity = "Uncommon", Income = 900, Height = 3.6, Long = 1.07 },
	{ Id = "Toucan", Zone = "Jungle", Rank = 1, Rarity = "Rare", Income = 1_350, Height = 5.2, Long = 1.12 },
	{ Id = "Sloth", Zone = "Jungle", Rank = 2, Rarity = "Rare", Income = 1_980, Height = 6.8, Long = 0.76 },
	{ Id = "Monkey", Zone = "Jungle", Rank = 3, Rarity = "Epic", Income = 2_970, Height = 6.2, Long = 0.75 },
	{ Id = "Tapir", Zone = "Jungle", Rank = 4, Rarity = "Epic", Income = 4_500, Height = 6.4, Long = 1.2 },
	{ Id = "NightPanther", Zone = "Jungle", Rank = 5, Rarity = "Legendary", Income = 6_750, Height = 6.6, Long = 1.2 },
	{ Id = "Tiger", Zone = "Jungle", Rank = 6, Rarity = "Legendary", Income = 9_900, Height = 8, Long = 1.2 },
	{ Id = "JadeGorilla", Zone = "Jungle", Rank = 7, Rarity = "Mythic", Income = 15_300, Height = 10.5, Long = 1.1 },

	-- Désert : tailles à confirmer à mesure que chaque animal est modélisé
	{ Id = "Jerboa", Zone = "Desert", Rank = 0, Rarity = "Rare", Income = 27_000, Height = 4, Long = 0.9 },
	{ Id = "Fennec", Zone = "Desert", Rank = 1, Rarity = "Rare", Income = 40_500, Height = 4.4, Long = 0.6 },
	{ Id = "FrilledLizard", Zone = "Desert", Rank = 2, Rarity = "Epic", Income = 59_400, Height = 4.2, Long = 1.9 },
	{ Id = "DesertTortoise", Zone = "Desert", Rank = 3, Rarity = "Epic", Income = 89_100, Height = 4.4, Long = 1.9 },
	{ Id = "Dromedary", Zone = "Desert", Rank = 4, Rarity = "Legendary", Income = 135_000, Height = 10, Long = 1.1 },
	{ Id = "Rattlesnake", Zone = "Desert", Rank = 5, Rarity = "Legendary", Income = 202_500, Height = 4, Long = 1.1 },
	{ Id = "MummyCat", Zone = "Desert", Rank = 6, Rarity = "Mythic", Income = 297_000, Height = 6, Long = 0.55 },
	{ Id = "AmberScorpion", Zone = "Desert", Rank = 7, Rarity = "Mythic", Income = 459_000, Height = 10, Long = 1.5 },
	-- Toundra : tailles à confirmer à mesure que chaque animal est modélisé
	{ Id = "Lemming", Zone = "Tundra", Rank = 0, Rarity = "Rare", Income = 810_000, Height = 3.6, Long = 0.8 },
	{ Id = "SnowyOwl", Zone = "Tundra", Rank = 1, Rarity = "Epic", Income = 1_215_000, Height = 4.6, Long = 0.67 },
	{ Id = "Penguin", Zone = "Tundra", Rank = 2, Rarity = "Epic", Income = 1_782_000, Height = 4.8, Long = 0.62 },
	{ Id = "SealPup", Zone = "Tundra", Rank = 3, Rarity = "Legendary", Income = 2_673_000, Height = 3.6, Long = 1.9 },
	{ Id = "Reindeer", Zone = "Tundra", Rank = 4, Rarity = "Legendary", Income = 4_050_000, Height = 9.5, Long = 0.72 },
	{ Id = "PolarBear", Zone = "Tundra", Rank = 5, Rarity = "Mythic", Income = 6_075_000, Height = 10, Long = 1.44 },
	{
		Id = "FrostMammoth",
		Zone = "Tundra",
		Rank = 6,
		Rarity = "Mythic",
		Income = 8_910_000,
		Height = 14.5,
		Long = 1.13,
	},
	-- Gros dragon adulte ; sa longue queue se dresse derrière ses ailes pour qu'il passe les portes et tienne dans l'enclos
	{
		Id = "FrostDragon",
		Zone = "Tundra",
		Rank = 7,
		Rarity = "Exotic",
		Income = 13_770_000,
		Height = 14.5,
		Long = 1.17,
	},
	-- Marais : tailles à confirmer à mesure que chaque animal est modélisé
	{ Id = "LilySnail", Zone = "Swamp", Rank = 0, Rarity = "Epic", Income = 24_000_000, Height = 4.6, Long = 1.22 },
	{ Id = "Beaver", Zone = "Swamp", Rank = 1, Rarity = "Epic", Income = 36_000_000, Height = 4.6, Long = 1.94 },
	{
		Id = "GiantDragonfly",
		Zone = "Swamp",
		Rank = 2,
		Rarity = "Legendary",
		Income = 52_800_000,
		Height = 4,
		Long = 1.81,
	},
	{
		Id = "GreyHeron",
		Zone = "Swamp",
		Rank = 3,
		Rarity = "Legendary",
		Income = 79_200_000,
		Height = 9.5,
		Long = 0.74,
	},
	{ Id = "Alligator", Zone = "Swamp", Rank = 4, Rarity = "Mythic", Income = 120_000_000, Height = 4.5, Long = 2.18 },
	{ Id = "SwampHippo", Zone = "Swamp", Rank = 5, Rarity = "Mythic", Income = 180_000_000, Height = 9.5, Long = 1.23 },
	{
		Id = "ElderWillow",
		Zone = "Swamp",
		Rank = 6,
		Rarity = "Exotic",
		Income = 264_000_000,
		Height = 14.5,
		Long = 0.79,
	},
	{ Id = "SwampHydra", Zone = "Swamp", Rank = 7, Rarity = "Exotic", Income = 408_000_000, Height = 14, Long = 1.18 },

	-- Récif : ajoutés un par un ; les rangs qui manquent sont empruntés au Marais (Animals.forZone)
	{ Id = "Clownfish", Zone = "Reef", Rank = 0, Rarity = "Epic", Income = 730_000_000, Height = 4.6, Long = 1.25 },
	{ Id = "Axolotl", Zone = "Reef", Rank = 1, Rarity = "Legendary", Income = 1_095_000_000, Height = 5, Long = 1.7 },
	{ Id = "Seahorse", Zone = "Reef", Rank = 2, Rarity = "Legendary", Income = 1_606_000_000, Height = 7, Long = 0.61 },
	{ Id = "SeaTurtle", Zone = "Reef", Rank = 3, Rarity = "Mythic", Income = 2_409_000_000, Height = 5.6, Long = 2.56 },
	{ Id = "Octopus", Zone = "Reef", Rank = 4, Rarity = "Mythic", Income = 3_650_000_000, Height = 8.8, Long = 1.31 },
	{ Id = "MantaRay", Zone = "Reef", Rank = 5, Rarity = "Exotic", Income = 5_475_000_000, Height = 6.6, Long = 2.61 },
	{
		Id = "Hammerhead",
		Zone = "Reef",
		Rank = 6,
		Rarity = "Exotic",
		Income = 8_030_000_000,
		Height = 8.2,
		Long = 2.14,
	},
	{
		Id = "CoralLeviathan",
		Zone = "Reef",
		Rank = 7,
		Rarity = "Ethereal",
		Income = 12_410_000_000,
		Height = 14.5,
		Long = 1.22,
	},

	-- Volcan : ajoutés un par un ; les rangs qui manquent sont empruntés (Animals.forZone)
	{
		Id = "FireSalamander",
		Zone = "Volcano",
		Rank = 0,
		Rarity = "Legendary",
		Income = 22_000_000_000,
		Height = 4.2,
		Long = 2.41,
	},
	{
		Id = "BasaltArmadillo",
		Zone = "Volcano",
		Rank = 1,
		Rarity = "Legendary",
		Income = 33_000_000_000,
		Height = 5.4,
		Long = 2.29,
	},
	{
		Id = "AshBat",
		Zone = "Volcano",
		Rank = 2,
		Rarity = "Mythic",
		Income = 48_400_000_000,
		Height = 6.1,
		Long = 0.58,
	},
	{
		Id = "ObsidianRam",
		Zone = "Volcano",
		Rank = 3,
		Rarity = "Mythic",
		Income = 72_600_000_000,
		Height = 10,
		Long = 1.34,
	},
	{
		Id = "VolcanoCrab",
		Zone = "Volcano",
		Rank = 4,
		Rarity = "Exotic",
		Income = 110_000_000_000,
		Height = 14,
		Long = 0.97,
	},
	{
		Id = "BlueflameWolf",
		Zone = "Volcano",
		Rank = 5,
		Rarity = "Exotic",
		Income = 165_000_000_000,
		Height = 12.6,
		Long = 1.32,
	},
	{
		Id = "Phoenix",
		Zone = "Volcano",
		Rank = 6,
		Rarity = "Ethereal",
		Income = 242_000_000_000,
		Height = 13.4,
		Long = 1.33,
	},
	{
		Id = "MagmaBehemoth",
		Zone = "Volcano",
		Rank = 7,
		Rarity = "Ethereal",
		Income = 374_000_000_000,
		Height = 13.6,
		Long = 1.32,
	},

	-- Ruines antiques : des créatures de légende, ajoutées une à une ; les rangs qui manquent sont empruntés
	-- (Animals.forZone)
	{
		Id = "Mandrake",
		Zone = "AncientRuins",
		Rank = 0,
		Rarity = "Legendary",
		Income = 650_000_000_000,
		Height = 4.8,
		Long = 0.62,
	},
	{
		Id = "MossGolem",
		Zone = "AncientRuins",
		Rank = 1,
		Rarity = "Mythic",
		Income = 975_000_000_000,
		Height = 6.5,
		Long = 1.02,
	},
	{
		Id = "Basilisk",
		Zone = "AncientRuins",
		Rank = 2,
		Rarity = "Mythic",
		Income = 1_430_000_000_000,
		Height = 6.1,
		Long = 0.85,
	},
	{
		Id = "Griffin",
		Zone = "AncientRuins",
		Rank = 3,
		Rarity = "Exotic",
		Income = 2_145_000_000_000,
		Height = 10,
		Long = 1.14,
	},
	{
		Id = "Chimera",
		Zone = "AncientRuins",
		Rank = 4,
		Rarity = "Exotic",
		Income = 3_250_000_000_000,
		Height = 10.5,
		Long = 1.08,
	},
	{
		Id = "JadeLion",
		Zone = "AncientRuins",
		Rank = 5,
		Rarity = "Ethereal",
		Income = 4_875_000_000_000,
		Height = 11.5,
		Long = 0.68,
	},
	{
		Id = "Devourer",
		Zone = "AncientRuins",
		Rank = 6,
		Rarity = "Ethereal",
		Income = 7_150_000_000_000,
		Height = 7.6,
		Long = 2.32,
	},
	{
		Id = "FeatheredSerpent",
		Zone = "AncientRuins",
		Rank = 7,
		Rarity = "Celestial",
		Income = 11_050_000_000_000,
		Height = 12.5,
		Long = 0.74,
	},
	{
		Id = "Wolpertinger",
		Zone = "SkyPeaks",
		Rank = 0,
		Rarity = "Mythic",
		Income = 20_000_000_000_000,
		Height = 5.6,
		Long = 0.68,
	},
	{
		Id = "Alicanto",
		Zone = "SkyPeaks",
		Rank = 1,
		Rarity = "Mythic",
		Income = 30_000_000_000_000,
		Height = 6.2,
		Long = 0.8,
	},
	{
		Id = "Dahu",
		Zone = "SkyPeaks",
		Rank = 2,
		Rarity = "Exotic",
		Income = 44_000_000_000_000,
		Height = 7,
		Long = 1.1,
	},
	{
		Id = "Pegasus",
		Zone = "SkyPeaks",
		Rank = 3,
		Rarity = "Exotic",
		Income = 66_000_000_000_000,
		Height = 7.8,
		Long = 1.32,
	},
	{
		Id = "CloudWhale",
		Zone = "SkyPeaks",
		Rank = 4,
		Rarity = "Ethereal",
		Income = 100_000_000_000_000,
		Height = 12,
		Long = 1.46,
	},
	{
		Id = "ThunderTiger",
		Zone = "SkyPeaks",
		Rank = 5,
		Rarity = "Ethereal",
		Income = 150_000_000_000_000,
		Height = 11,
		Long = 1.4,
	},
	{
		Id = "StormRoc",
		Zone = "SkyPeaks",
		Rank = 6,
		Rarity = "Celestial",
		Income = 220_000_000_000_000,
		Height = 13,
		Long = 1.2,
	},
	{
		Id = "ZenithDragon",
		Zone = "SkyPeaks",
		Rank = 7,
		Rarity = "Celestial",
		Income = 340_000_000_000_000,
		Height = 14.5,
		Long = 1.15,
	},
	{
		Id = "LittleSkeleton",
		Zone = "ShadowRealm",
		Rank = 0,
		Rarity = "Mythic",
		Income = 590_000_000_000_000,
		Height = 5.6,
		Long = 0.55,
	},
	{
		Id = "SheetGhost",
		Zone = "ShadowRealm",
		Rank = 1,
		Rarity = "Exotic",
		Income = 885_000_000_000_000,
		Height = 6,
		Long = 0.86,
	},
	{
		Id = "StitchedZombie",
		Zone = "ShadowRealm",
		Rank = 2,
		Rarity = "Exotic",
		Income = 1_298_000_000_000_000,
		Height = 6.2,
		Long = 0.52,
	},
	{
		Id = "PumpkinScarecrow",
		Zone = "ShadowRealm",
		Rank = 3,
		Rarity = "Ethereal",
		Income = 1_947_000_000_000_000,
		Height = 6.8,
		Long = 0.52,
	},
	{
		Id = "LittleVampire",
		Zone = "ShadowRealm",
		Rank = 4,
		Rarity = "Ethereal",
		Income = 2_950_000_000_000_000,
		Height = 7,
		Long = 0.7,
	},
	{
		Id = "WhiteLady",
		Zone = "ShadowRealm",
		Rank = 5,
		Rarity = "Celestial",
		Income = 4_425_000_000_000_000,
		Height = 7.2,
		Long = 0.67,
	},
	{
		Id = "HeadlessRider",
		Zone = "ShadowRealm",
		Rank = 6,
		Rarity = "Celestial",
		Income = 6_490_000_000_000_000,
		Height = 11,
		Long = 0.96,
	},
	{
		Id = "BoneDragon",
		Zone = "ShadowRealm",
		Rank = 7,
		Rarity = "Secret",
		Income = 10_030_000_000_000_000,
		Height = 13,
		Long = 1.29,
	},
	{
		Id = "LittleAlien",
		Zone = "Cosmos",
		Rank = 0,
		Rarity = "Exotic",
		Income = 18_000_000_000_000_000,
		Height = 6,
		Long = 0.53,
	},
	{
		Id = "AstroPup",
		Zone = "Cosmos",
		Rank = 1,
		Rarity = "Exotic",
		Income = 27_000_000_000_000_000,
		Height = 6.4,
		Long = 1.01,
	},
	{
		Id = "NebulaJelly",
		Zone = "Cosmos",
		Rank = 2,
		Rarity = "Ethereal",
		Income = 39_600_000_000_000_000,
		Height = 9,
		Long = 0.68,
	},
	{
		Id = "PlanetCat",
		Zone = "Cosmos",
		Rank = 3,
		Rarity = "Ethereal",
		Income = 59_400_000_000_000_000,
		Height = 10.5,
		Long = 1.52,
	},
	{
		Id = "GalaxyPeacock",
		Zone = "Cosmos",
		Rank = 4,
		Rarity = "Celestial",
		Income = 90_000_000_000_000_000,
		Height = 12,
		Long = 1.21,
	},
	{
		Id = "CometMantis",
		Zone = "Cosmos",
		Rank = 5,
		Rarity = "Celestial",
		Income = 135_000_000_000_000_000,
		Height = 13,
		Long = 1.31,
	},
	{
		Id = "StarCentaur",
		Zone = "Cosmos",
		Rank = 6,
		Rarity = "Secret",
		Income = 198_000_000_000_000_000,
		Height = 14,
		Long = 0.85,
	},
	{
		Id = "StarDevourer",
		Zone = "Cosmos",
		Rank = 7,
		Rarity = "Secret",
		Income = 306_000_000_000_000_000,
		Height = 14.5,
		Long = 0.76,
	},
	{
		Id = "Mimic",
		Zone = "Castle",
		Rank = 0,
		Rarity = "Exotic",
		Income = 540_000_000_000_000_000,
		Height = 5.6,
		Long = 0.68,
	},
	{
		Id = "Yale",
		Zone = "Castle",
		Rank = 1,
		Rarity = "Ethereal",
		Income = 810_000_000_000_000_000,
		Height = 7,
		Long = 0.91,
	},
	{
		Id = "Amphisbaena",
		Zone = "Castle",
		Rank = 2,
		Rarity = "Ethereal",
		Income = 1_188_000_000_000_000_000,
		Height = 5,
		Long = 2.21,
	},
	{
		Id = "Gargoyle",
		Zone = "Castle",
		Rank = 3,
		Rarity = "Celestial",
		Income = 1_782_000_000_000_000_000,
		Height = 8,
		Long = 0.74,
	},
	{
		Id = "Unicorn",
		Zone = "Castle",
		Rank = 4,
		Rarity = "Celestial",
		Income = 2_700_000_000_000_000_000,
		Height = 9,
		Long = 0.76,
	},
	{
		Id = "Gevaudan",
		Zone = "Castle",
		Rank = 5,
		Rarity = "Secret",
		Income = 4_050_000_000_000_000_000,
		Height = 9,
		Long = 1.88,
	},
	{
		Id = "Melusine",
		Zone = "Castle",
		Rank = 6,
		Rarity = "Secret",
		Income = 5_940_000_000_000_000_000,
		Height = 11,
		Long = 1.01,
	},
	{
		Id = "Tarasque",
		Zone = "Castle",
		Rank = 7,
		Rarity = "Divine",
		Income = 9_180_000_000_000_000_000,
		Height = 10,
		Long = 1.75,
	},
	-- Japon féodal
	{
		Id = "HauntedUmbrella",
		Zone = "FeudalJapan",
		Rank = 0,
		Rarity = "Ethereal",
		Income = 16_000_000_000_000_000_000,
		Height = 6,
		Long = 0.72,
	},
	{
		Id = "TanukiDrum",
		Zone = "FeudalJapan",
		Rank = 1,
		Rarity = "Ethereal",
		Income = 24_000_000_000_000_000_000,
		Height = 6.5,
		Long = 0.74,
	},
	{
		Id = "WindWeasel",
		Zone = "FeudalJapan",
		Rank = 2,
		Rarity = "Celestial",
		Income = 35_200_000_000_000_000_000,
		Height = 7,
		Long = 1.9,
	},
	{
		Id = "SamuraiBeetle",
		Zone = "FeudalJapan",
		Rank = 3,
		Rarity = "Celestial",
		Income = 52_800_000_000_000_000_000,
		Height = 8,
		Long = 1.29,
	},
	{
		Id = "QuakeCatfish",
		Zone = "FeudalJapan",
		Rank = 4,
		Rarity = "Secret",
		Income = 80_000_000_000_000_000_000,
		Height = 8,
		Long = 2.19,
	},
	{
		Id = "Tengu",
		Zone = "FeudalJapan",
		Rank = 5,
		Rarity = "Secret",
		Income = 120_000_000_000_000_000_000,
		Height = 12,
		Long = 0.77,
	},
	{
		Id = "DemonSpider",
		Zone = "FeudalJapan",
		Rank = 6,
		Rarity = "Divine",
		Income = 176_000_000_000_000_000_000,
		Height = 12,
		Long = 1.25,
	},
	{
		Id = "NineTailedVixen",
		Zone = "FeudalJapan",
		Rank = 7,
		Rarity = "Divine",
		Income = 272_000_000_000_000_000_000,
		Height = 14.5,
		Long = 0.92,
	},
	-- Repaire des pirates : ajoutés par lots ; les rangs qui manquent sont empruntés (Animals.forZone)
	{
		Id = "Pufferfish",
		Zone = "PirateCove",
		Rank = 0,
		Rarity = "Ethereal",
		Income = 480_000_000_000_000_000_000,
		Height = 5,
		Long = 1.23,
	},
	{
		Id = "ThiefPelican",
		Zone = "PirateCove",
		Rank = 1,
		Rarity = "Celestial",
		Income = 720_000_000_000_000_000_000,
		Height = 8,
		Long = 1.21,
	},
	{
		Id = "ShipKobold",
		Zone = "PirateCove",
		Rank = 2,
		Rarity = "Celestial",
		Income = 1_056_000_000_000_000_000_000,
		Height = 6.5,
		Long = 0.72,
	},
	{
		Id = "DuelistNarwhal",
		Zone = "PirateCove",
		Rank = 3,
		Rarity = "Secret",
		Income = 1_584_000_000_000_000_000_000,
		Height = 9,
		Long = 1.54,
	},
	{
		Id = "CannoneerWalrus",
		Zone = "PirateCove",
		Rank = 4,
		Rarity = "Secret",
		Income = 2_400_000_000_000_000_000_000,
		Height = 10.5,
		Long = 1.25,
	},
	{
		Id = "GingerbreadMan",
		Zone = "CandyKingdom",
		Rank = 0,
		Rarity = "Celestial",
		Income = 14_000_000_000_000_000_000_000,
		Height = 6.5,
		Long = 0.55, -- biscuit plat (0,23) : la place qu'il prend au sol, pas son dessin
	},
	{
		Id = "WobblyJelly",
		Zone = "CandyKingdom",
		Rank = 1,
		Rarity = "Celestial",
		Income = 21_000_000_000_000_000_000_000,
		Height = 6,
		Long = 0.88,
	},
	{
		Id = "SugarPlumFairy",
		Zone = "CandyKingdom",
		Rank = 2,
		Rarity = "Secret",
		Income = 30_800_000_000_000_000_000_000,
		Height = 7,
		Long = 0.53,
	},
	{
		Id = "CottonYeti",
		Zone = "CandyKingdom",
		Rank = 3,
		Rarity = "Secret",
		Income = 46_200_000_000_000_000_000_000,
		Height = 9,
		Long = 0.63,
	},
	{
		Id = "CandyKrampus",
		Zone = "CandyKingdom",
		Rank = 4,
		Rarity = "Divine",
		Income = 70_000_000_000_000_000_000_000,
		Height = 10,
		Long = 0.52,
	},
	{
		Id = "SourManticore",
		Zone = "CandyKingdom",
		Rank = 5,
		Rarity = "Divine",
		Income = 105_000_000_000_000_000_000_000,
		Height = 9,
		Long = 1.11,
	},
	{
		Id = "GingerbreadHouse",
		Zone = "CandyKingdom",
		Rank = 6,
		Rarity = "Omega",
		Income = 154_000_000_000_000_000_000_000,
		Height = 11,
		Long = 0.53,
	},
	{
		Id = "SugarDragon",
		Zone = "CandyKingdom",
		Rank = 7,
		Rarity = "Omega",
		Income = 238_000_000_000_000_000_000_000,
		Height = 12,
		Long = 1.49,
	},
	{
		Id = "WreckAngler",
		Zone = "PirateCove",
		Rank = 5,
		Rarity = "Divine",
		Income = 3_600_000_000_000_000_000_000,
		Height = 12.5,
		Long = 1.38,
	},
	{
		Id = "Charybdis",
		Zone = "PirateCove",
		Rank = 6,
		Rarity = "Divine",
		Income = 5_280_000_000_000_000_000_000,
		Height = 14.5,
		Long = 0.71,
	},
	{
		Id = "CursedGalleon",
		Zone = "PirateCove",
		Rank = 7,
		Rarity = "Omega",
		Income = 8_160_000_000_000_000_000_000,
		Height = 14.5,
		Long = 1.1,
	},
	-- Vallée des dinosaures : de vrais dinosaures transformés, ajoutés par lots ; les rangs qui manquent sont empruntés
	{
		Id = "FernCompso",
		Zone = "DinoValley",
		Rank = 0,
		Rarity = "Celestial",
		Income = 430_000_000_000_000_000_000_000,
		Height = 5,
		Long = 1.46,
	},
	{
		Id = "GeodePachy",
		Zone = "DinoValley",
		Rank = 1,
		Rarity = "Secret",
		Income = 645_000_000_000_000_000_000_000,
		Height = 7,
		Long = 1.15,
	},
	{
		Id = "FlutePara",
		Zone = "DinoValley",
		Rank = 2,
		Rarity = "Secret",
		Income = 946_000_000_000_000_000_000_000,
		Height = 8,
		Long = 1.12,
	},
	{
		Id = "AmberStego",
		Zone = "DinoValley",
		Rank = 3,
		Rarity = "Divine",
		Income = 1_419_000_000_000_000_000_000_000,
		Height = 8.5,
		Long = 1.89,
	},
	{
		Id = "BasaltAnky",
		Zone = "DinoValley",
		Rank = 4,
		Rarity = "Divine",
		Income = 2_150_000_000_000_000_000_000_000,
		Height = 6.5,
		Long = 2.71,
	},
	{
		Id = "StormPtera",
		Zone = "DinoValley",
		Rank = 5,
		Rarity = "Omega",
		Income = 3_225_000_000_000_000_000_000_000,
		Height = 10,
		Long = 0.81,
	},
	{
		Id = "TideSpino",
		Zone = "DinoValley",
		Rank = 6,
		Rarity = "Omega",
		Income = 4_730_000_000_000_000_000_000_000,
		Height = 10,
		Long = 1.4,
	},
	{
		Id = "ForestBrachio",
		Zone = "DinoValley",
		Rank = 7,
		Rarity = "Cosmic",
		Income = 7_310_000_000_000_000_000_000_000,
		Height = 14.5,
		Long = 1.05,
	},
	{
		Id = "GlitchCat",
		Zone = "NeonCity",
		Rank = 0,
		Rarity = "Secret",
		Income = 13_000_000_000_000_000_000_000_000,
		Height = 4.5,
		Long = 1.0,
	},
	{
		Id = "CableGremlin",
		Zone = "NeonCity",
		Rank = 1,
		Rarity = "Secret",
		Income = 19_500_000_000_000_000_000_000_000,
		Height = 5.5,
		Long = 0.53,
	},
	{
		Id = "NeonMothman",
		Zone = "NeonCity",
		Rank = 2,
		Rarity = "Divine",
		Income = 28_600_000_000_000_000_000_000_000,
		Height = 6,
		Long = 0.53,
	},
	{
		Id = "SignGenie",
		Zone = "NeonCity",
		Rank = 3,
		Rarity = "Divine",
		Income = 42_900_000_000_000_000_000_000_000,
		Height = 7,
		Long = 0.53,
	},
	{
		Id = "Raiju",
		Zone = "NeonCity",
		Rank = 4,
		Rarity = "Omega",
		Income = 6.5e+25,
		Height = 8,
		Long = 1.34,
	},
	{
		Id = "ArcadeMinotaur",
		Zone = "NeonCity",
		Rank = 5,
		Rarity = "Omega",
		Income = 9.75e+25,
		Height = 10,
		Long = 0.54,
	},
	{
		Id = "ScreenSphinx",
		Zone = "NeonCity",
		Rank = 6,
		Rarity = "Cosmic",
		Income = 1.43e+26,
		Height = 9,
		Long = 1.31,
	},
	{
		Id = "GiantMecha",
		Zone = "NeonCity",
		Rank = 7,
		Rarity = "Cosmic",
		Income = 2.21e+26,
		Height = 14,
		Long = 0.59,
	},
} :: { Animal }

-- Animaux des événements météo (doc 05 §3 ter) : on peut les prendre dans tous les biomes, et ils rapportent selon
-- celui où on les a pris (Income × revenu de base du biome). Ni dans Animals.List ni dans ByZone : les biomes, leurs
-- tirages et leurs traînées ne les connaissent pas.
Animals.Event = {
	{
		Id = "IcicleHedgehog",
		Zone = "Snow",
		Event = "Snow",
		Rank = 6,
		Rarity = "Weather",
		Income = 12,
		Height = 6.2,
		Long = 1.44,
	},
	{
		Id = "BlizzardYak",
		Zone = "Snow",
		Event = "Snow",
		Rank = 7,
		Rarity = "Weather",
		Income = 40,
		Height = 12.5,
		Long = 1.32,
	},
	{
		Id = "MeteorPangolin",
		Zone = "Meteors",
		Event = "Meteors",
		Rank = 6,
		Rarity = "Weather",
		Income = 12,
		Height = 6,
		Long = 2.65,
	},
	{
		Id = "CometAnteater",
		Zone = "Meteors",
		Event = "Meteors",
		Rank = 7,
		Rarity = "Weather",
		Income = 40,
		Height = 12,
		Long = 1.31,
	},
	{
		Id = "MarshmallowImp",
		Zone = "Inferno",
		Rank = 0,
		Rarity = "Secret",
		Income = 3.9e+26,
		Height = 5.5,
		Long = 0.88,
	},
	{
		Id = "WillOWisp",
		Zone = "Inferno",
		Rank = 1,
		Rarity = "Divine",
		Income = 5.85e+26,
		Height = 5,
		Long = 0.59,
	},
} :: { Animal }

-- Revenu de base de chaque biome, pour les animaux d'événement (Shared/PlotMath)
Animals.ZoneIncome = {} :: { [string]: number }
for _, zone in Zones.List do
	Animals.ZoneIncome[zone.Id] = zone.BaseIncome
end

Animals.ById = {} :: { [string]: Animal }
for _, animal in Animals.Event do
	Animals.ById[animal.Id] = animal
end
Animals.ByZone = {} :: { [string]: { Animal } }
for _, animal in Animals.List do
	Animals.ById[animal.Id] = animal
	local list = Animals.ByZone[animal.Zone]
	if not list then
		list = {}
		Animals.ByZone[animal.Zone] = list
	end
	table.insert(list, animal)
end
for _, list in Animals.ByZone do
	table.sort(list, function(a, b)
		return a.Rank < b.Rank
	end)
end

-- Biomes ouverts qui n'ont pas encore d'animaux : on y trouve ceux-ci, les plus rentables, pour qu'aller plus loin
-- ne rapporte jamais moins. Un biome commencé garde les siens et n'emprunte que les rangs qui lui manquent.
Animals.Guests = "Swamp"

local crowds: { [string]: { Animal } } = {}

-- Animaux qu'on trouve dans un biome
function Animals.forZone(zoneId: string): { Animal }
	local guests = Animals.ByZone[Animals.Guests]
	local own = Animals.ByZone[zoneId]
	if not own then
		return guests
	end
	local crowd = crowds[zoneId]
	if not crowd then
		crowd = table.clone(guests)
		for _, animal in own do
			crowd[animal.Rank + 1] = animal
		end
		crowds[zoneId] = crowd
	end
	return crowd
end

-- Hauteur d'un animal capturé : la même en sortant de l'œuf, derrière le joueur et dans sa base. Au-delà de From
-- studs de haut, il ne grandit plus que d'une part, pour tenir dans la clôture ; mais jusqu'à l'échelle UpTo
-- seulement (HUGE) : à partir de MASSIVE, plus aucun frein, un géant peut couvrir la moitié du lobby.
Animals.Giant = { From = 14, Keep = 0.45, UpTo = 1.8 }

-- `scale` : échelle de la taille tirée (Config/Rolls)
function Animals.caughtHeight(id: string, scale: number): number
	local height, soft = Animals.ById[id].Height * scale, Animals.Giant
	return if height > soft.From and scale <= soft.UpTo then soft.From + (height - soft.From) * soft.Keep else height
end

return Animals
