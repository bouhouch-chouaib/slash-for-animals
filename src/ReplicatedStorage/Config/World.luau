--!strict
-- Disposition du hub et du couloir-canyon (doc 03 §5, doc 02 §4). Tout est en studs.
-- Repère : l'entrée du canyon est à l'origine, au niveau du sol du couloir. Le couloir part vers -Z.
-- Le hub est une cuvette derrière l'entrée (Z > 0) : son sol est à Hub.FloorY, plus haut que le sol
-- du couloir, et il est entouré de falaises qui montent jusqu'au plateau (Lane.WallHeight).
-- Les positions calculées (plots, zones, terrasses) sont dans Shared/WorldLayout.

local World = {}

-- Blocs d'écume des cascades du palais du Paradis (Lane.Props.ById.Paradise.Finale)
local FALL_SIZE = { { 1, 2.4, 0.3 }, { 0.6, 1.6, 0.3 }, { 1.4, 1.2, 0.3 } }

-- Tags CollectionService posés par le constructeur et lus par les contrôleurs client
World.Tags = {
	BiomeBounds = "BiomeBounds", -- volumes de zone (attribut BiomeId) → LightingController
	LocalizedText = "LocalizedText", -- textes du décor (attribut TextKey) → WorldTextController
	Plot = "Plot", -- plots (attributs OwnerUserId, OwnerName, Income, DummyLevel) → PlotController
	PlotAnimal = "PlotAnimal", -- animaux posés (repères : attributs Uid, AnimalId, Mutation, Size, Income, Height)
	Dummy = "Dummy", -- mannequins (attributs DummyId, Strikes) → TrainingController
	DummySpin = "DummySpin", -- Motor6D des pièces qui tournent (attribut SpinSpeed) → TrainingController/Spin
	DecorSpin = "DecorSpin", -- modèles du décor qui tournent (attribut SpinSpeed) → DecorController
	DecorIdle = "DecorIdle", -- persos du décor (attribut IdleAnimation), animés au repos → DecorController
	DecorCloth = "DecorCloth", -- pans de toile (attributs WindFrom, WindTo, WindHang) → WindController
	DecorSway = "DecorSway", -- herbes, fleurs, arbres (attributs Sway, SwayFoot) → WindController
	DecorFlow = "DecorFlow", -- blocs d'eau qui tombent en boucle (attributs FlowTop, FlowBottom, FlowSpeed)
	MarkMarch = "MarkMarch", -- flèches de la ligne de départ (attributs From, To, Depth) → GroundMarksController
	MarkFrame = "MarkFrame", -- cadre blanc d'une zone de boutique (attribut Outward) → GroundMarksController
	MarkFill = "MarkFill", -- voile blanc à l'intérieur du cadre → GroundMarksController
	QuestGiver = "QuestGiver", -- Kitsu et son panneau → QuestController
	FreeChest = "FreeChest", -- coffre gratuit → ChestController
	MarkRing = "MarkRing", -- cercle d'entraînement (attribut Center) → GroundMarksController
}

-- Marques au sol du lobby (Shared/GroundMarks, GroundMarksController) : les flèches de la ligne de départ
-- avancent vers le canyon ; les cadres des boutiques et le cercle d'entraînement respirent doucement
World.GroundMarks = {
	Range = 170, -- plus loin de la caméra, rien ne bouge
	RefreshSeconds = 0.25, -- à chaque fois : ce qui est assez près pour bouger
	March = { Speed = 2.2, Rows = 2 }, -- studs par seconde ; flèches l'une derrière l'autre sur chaque dalle
	-- Cadres des boutiques : ils s'écartent et pâlissent un peu, puis reviennent. Fade : transparence au plus
	-- pâle ; le Neon blanc paraît plein jusqu'à 0.6, en dessous le fondu ne se voit pas
	Frame = { Seconds = 3.6, Swell = 0.45, Fade = 0.74, Fill = { 0.88, 0.74 } }, -- Fill : transparence du voile
	-- Cercle d'entraînement : un tour très lent, et la même respiration
	Ring = { TurnSeconds = 26, Seconds = 3.6, Swell = 0.25, Fade = 0.7 },
}

-- Vent du hub (Shared/Wind, WindController) : une brise légère tout le temps et, par moments, une rafale
-- qui gonfle les toiles, couche les herbes et emporte quelques feuilles
World.Wind = {
	Direction = { X = 1, Z = 0.3 }, -- vers où souffle le vent
	Calm = 0.4, -- force de la brise (1 : plein milieu d'une rafale)
	GustEvery = 12, -- une rafale par tranche de 12 s, à un moment au hasard
	GustSeconds = 4.5,
	-- Toiles des stands : une vague descend du mur vers l'avant, le bord qui pend se balance
	Cloth = {
		Speed = 2.6, -- radians par seconde
		Ripple = 3.6, -- longueur de la vague, du mur au bord avant (radians)
		Across = 0.3, -- décalage d'une bande à l'autre (radians par stud)
		Lift = 0.3, -- hauteur de la vague au bord avant (studs)
		Swing = { Out = 16, In = 5 }, -- balancement du bord qui pend (degrés)
		SwingLag = 0.7, -- le bord suit la vague avec un peu de retard (radians)
		Range = 160, -- plus loin de la caméra, rien ne bouge
	},
	-- Herbes et arbres : penchés dans le sens du vent autour de leur pied (angle dans l'attribut Sway).
	-- Au-dessus de TallHeight, c'est un arbre : il bouge encore de loin.
	Sway = { Speed = 2.1, Across = 0.09, SmallRange = 80, TallRange = 260, TallHeight = 10 },
	RefreshSeconds = 0.25, -- à chaque fois : ce qui est assez près et devant la caméra pour bouger
	Behind = 12, -- ce qui est plus loin que ça derrière la caméra ne bouge pas
	-- Feuilles emportées, autour de la caméra, seulement au hub
	Leaves = {
		Max = 36,
		PerSecond = { Calm = 0.5, Gust = 9 },
		Colors = { "#49D62B", "#2FB51A", "#8BE04A", "#FF6FD2", "#FF9BE0" },
		Size = { 0.95, 0.09, 0.48 },
		NearFade = { 6, 12 }, -- invisible à 6 studs de la caméra, pleine à 12 : jamais de grosse tache à l'écran
		Scale = { 0.75, 1.25 },
		Speed = { 9, 15 }, -- studs par seconde en rafale
		Fall = { 0.8, 1.8 }, -- descente (studs par seconde)
		Flutter = 1.3, -- ondulation de haut en bas (studs)
		FlutterSpeed = 1.7,
		Spin = { 1.5, 4 }, -- tours sur elle-même (radians par seconde)
		Seconds = { 5, 8 },
		FadeSeconds = 0.6,
		Ahead = { 16, 50 }, -- devant la caméra
		Aside = 28, -- de chaque côté
		Height = { 3, 24 }, -- au-dessus du sol du hub
	},
}

World.BiomeCheckSeconds = 0.2 -- fréquence de vérification du biome où se trouve la caméra

World.Plateau = {
	HalfWidth = 190, -- demi-largeur du plateau d'herbe, hub et couloir compris
	BackMargin = 60, -- plateau derrière le hub
}

World.Lane = {
	Build = true, -- le couloir est construit avec le hub (greybox des falaises + props des biomes)
	-- Nombre de zones dont le décor est construit (toutes ; au moins jusqu'à la dernière ouverte, Config/Zones)
	DecorZones = 20,
	Width = 70, -- largeur du couloir entre les falaises
	WallHeight = 45, -- du sol du couloir au plateau
	CliffHeight = 25, -- falaise verticale au bord du couloir (celle des grottes)
	TerraceCount = 4, -- marches d'herbe entre le haut de la falaise et le plateau
	TerraceDepth = 8,
	GrassCap = 2, -- épaisseur de l'herbe sur les falaises et les terrasses
	GrassOverhang = 1, -- débord de l'herbe au-dessus de la falaise
	FloorThickness = 4,
	BandWidth = 8, -- bandes de pelouse tondue
	Transition = 24, -- mélange des bandes de sol entre deux biomes
	CaveSpacing = 28, -- écart entre deux grottes d'une même falaise
	CaveStagger = 0, -- portes face à face : les animaux traversent de l'une à l'autre (13 déc.)
	CaveWidth = 11,
	CaveHeight = 15,
	CaveTrim = 3, -- place du cadre autour de l'ouverture (modèles : WorldBuilder/LaneDoors)
	CaveBoundaryClearance = 24, -- pas de grotte à moins de cette distance d'une frontière de biome
	-- Pas d'arche-portail à l'entrée des biomes (23 déc., demande de Chouaib) : elles barraient la vue du couloir. Les
	-- modèles restent dans la place ; ArchHeight reste aussi le plafond des caméras et des vols
	Arches = false,
	ArchHeight = 34, -- bas de la poutre de l'arche (la vue vers la Jungle passe dessous)
	ArchBeamHeight = 8,
	ArchDepth = 4,
	ArchPillarWidth = 6,
	-- Plaque du nom sur les arches modélisées (tools/stud/arch_props.py) : taille et avancée vers le hub
	ArchSign = { Width = 30, Height = 5.5, Out = 3.1 },
	EndWallDepth = 10,
	BoundsHeight = 300, -- hauteur des volumes de zone (éclairage)

	-- Props des biomes (doc 03 §5) : modèles finis de ServerStorage/Assets/Props/<Folder>, posés par
	-- Builders/WorldBuilder/LaneProps. Chaque liste : { nom du modèle, poids du tirage }.
	Props = {
		Seed = 20261210, -- le décor est le même à chaque reconstruction
		ScaleJitter = 0.15, -- taille de chaque prop à ±15 %
		EdgeMargin = 3.5, -- au sol, écart entre la falaise et les props
		EdgeDepth = 5, -- au sol, largeur de la bande où ils sont posés (rien au milieu du couloir)
		CaveClear = 4, -- rien devant une porte, ni à moins de cette distance de son bord (son cadre compris)
		EndClear = 8, -- rien à moins de cette distance du début et de la fin de la zone
		ById = {
			Meadow = {
				Folder = "Meadow",
				Floor = {
					Spacing = 9,
					Scale = 1.6,
					Assets = { { "Bush", 3 }, { "FlowerPatch", 4 }, { "Rock", 2 }, { "Fence", 2 } },
					Aligned = { "Fence" }, -- posés le long de la falaise, sans rotation au hasard
				},
				Terraces = {
					Spacing = 30,
					Scale = 1,
					Assets = { { "RoundTree", 3 }, { "BlossomTree", 1 } },
					PlateauDepth = { 8, 45 }, -- sur le plateau, distance au bord de la dernière marche
				},
				-- Repère du biome : le moulin, au bord du plateau dans le dernier tiers (celui des raretés)
				Landmark = {
					Asset = "Windmill",
					Anchor = "Plateau", -- au bord du plateau ("Cliff" : contre la falaise, voir la Jungle)
					Side = 1, -- côté +X
					Distance = 56, -- depuis le début de la zone
					Inset = 16, -- du bord du plateau au centre du moulin
					Scale = 1.6,
					TowardHub = 0.6, -- 0 : face au couloir ; plus grand : tourné vers la base
					Clear = 24, -- pas d'arbre du plateau à moins de cette distance
					-- Ailes : pivot au centre du moyeu, placé dans le repère du moulin (avant l'échelle)
					Spinner = { Asset = "WindmillBlades", Offset = { 0, 16.2, 5.3 }, DegreesPerSecond = 35 },
				},
			},
			Savanna = {
				Folder = "Savanna",
				Arch = "ArchSavanna", -- arche-portail à l'entrée du biome
				Floor = {
					Spacing = 9,
					Scale = 1.4,
					Assets = {
						{ "TallGrass", 4 },
						{ "SavannaRock", 2 },
						{ "DryBush", 2 },
						{ "TermiteMound", 1 },
						{ "Bones", 1 },
					},
					Aligned = {},
				},
				Terraces = {
					Spacing = 30,
					Scale = 1,
					Assets = { { "Acacia", 4 }, { "TermiteMound", 1 } },
					PlateauDepth = { 8, 45 },
				},
				-- Repère : le baobab géant et son point d'eau, au bord du plateau, en face du moulin
				Landmark = {
					Asset = "Baobab",
					Anchor = "Plateau",
					Side = -1,
					Distance = 56,
					Inset = 24,
					Scale = 1.5,
					TowardHub = 0.6,
					Clear = 34,
				},
			},
			Jungle = {
				Folder = "Jungle",
				Arch = "ArchJungle", -- arche-portail à l'entrée du biome
				Floor = {
					Spacing = 9,
					Scale = 1.4,
					Assets = { { "Fern", 4 }, { "Mushroom", 2 }, { "GiantFlower", 2 }, { "MossRock", 2 } },
					Aligned = {},
				},
				Terraces = {
					Spacing = 26,
					Scale = 1,
					Assets = { { "JungleTree", 3 }, { "JunglePalm", 2 } },
					PlateauDepth = { 8, 45 },
				},
				-- Repère : la cascade, qui descend du plateau au sol entre deux grottes. Le modèle épouse le
				-- profil du canyon (tools/stud/jungle_props.py) : pivot au pied de la falaise, échelle 1.
				Landmark = {
					Asset = "Waterfall",
					Anchor = "Cliff",
					Side = 1,
					Distance = 38, -- entre deux portes
					Out = 0.7, -- avancée vers le couloir : l'eau passe devant le rebord d'herbe des marches
					Scale = 1,
					Clear = 13, -- ni prop au sol ni arbre des terrasses à moins de cette distance
					-- Eau qui tombe : blocs d'écume devant la chute de la falaise, descendus en boucle côté client
					Flow = {
						Count = 14,
						Width = 5.6, -- largeur de la nappe couverte par les blocs
						Out = 1.1, -- devant le pivot du modèle, vers le couloir
						Bottom = 1.5, -- hauteurs au-dessus du sol du couloir
						Top = 24,
						Size = { { 1, 2.4, 0.3 }, { 0.6, 1.6, 0.3 }, { 1.4, 1.2, 0.3 } },
						Colors = { "WarmWhite", "WarmWhite", "Blue" }, -- clés de Biomes.Props
						StudsPerSecond = 16,
					},
				},
			},
			Desert = {
				Folder = "Desert",
				Arch = "ArchDesert", -- arche-portail à l'entrée du biome
				Floor = {
					Spacing = 9,
					Scale = 1.3,
					Assets = {
						{ "BarrelCactus", 3 },
						{ "Dune", 3 },
						{ "SandstoneRock", 2 },
						{ "Cactus", 2 },
						{ "DesertSkull", 1 },
					},
					Aligned = {},
				},
				Terraces = {
					Spacing = 28,
					Scale = 1,
					Assets = { { "Cactus", 3 }, { "DesertPalm", 2 }, { "SandstoneRock", 1 } },
					PlateauDepth = { 8, 45 },
				},
				-- Repère : l'arche de grès et son oasis, au bord du plateau
				Landmark = {
					Asset = "OasisArch",
					Anchor = "Plateau",
					Side = -1,
					Distance = 56,
					Inset = 22,
					Scale = 1.5,
					TowardHub = 0.6,
					Clear = 36,
				},
			},
			Tundra = {
				Folder = "Tundra",
				Arch = "ArchTundra", -- arche-portail à l'entrée du biome
				Floor = {
					Spacing = 9,
					Scale = 1.3,
					Assets = { { "IceSpikes", 3 }, { "SnowRock", 3 }, { "Snowman", 1 }, { "Igloo", 1 } },
					Aligned = {},
				},
				Terraces = {
					Spacing = 26,
					Scale = 1,
					Assets = { { "SnowPine", 4 }, { "IceSpikes", 1 } },
					PlateauDepth = { 8, 45 },
				},
				-- Repère : le pic de glace et son lac gelé, au bord du plateau, sous une aurore
				Landmark = {
					Asset = "FrozenPeak",
					Anchor = "Plateau",
					Side = 1,
					Distance = 56,
					Inset = 22,
					Scale = 1.5,
					TowardHub = 0.6,
					Clear = 34,
					-- Modèles en plus, placés dans le repère du pic (avant l'échelle) ; Transparency est facultatif
					Extras = { { Asset = "Aurora", Offset = { 0, 26, -10 }, Transparency = 0.45 } },
				},
			},
			Swamp = {
				Folder = "Swamp",
				Arch = "ArchSwamp", -- arche-portail à l'entrée du biome
				Floor = {
					Spacing = 9,
					Scale = 1.3,
					Assets = { { "Reeds", 4 }, { "LilyPond", 3 }, { "MossyStump", 2 }, { "Dock", 2 } },
					Aligned = { "Dock" },
				},
				Terraces = {
					Spacing = 28,
					Scale = 1,
					Assets = { { "Willow", 3 }, { "BareTree", 2 } },
					PlateauDepth = { 8, 45 },
				},
				-- Repère : l'arbre mort géant aux lanternes et sa mare, au bord du plateau
				Landmark = {
					Asset = "LanternTree",
					Anchor = "Plateau",
					Side = -1,
					Distance = 56,
					Inset = 22,
					Scale = 1.5,
					TowardHub = 0.6,
					Clear = 36,
				},
			},
			Reef = {
				Folder = "Reef",
				Arch = "ArchReef", -- arche-portail à l'entrée du biome
				Floor = {
					Spacing = 9,
					Scale = 1.3,
					Assets = {
						{ "BrainCoral", 3 },
						{ "TubeCoral", 3 },
						{ "GiantShell", 2 },
						{ "BranchCoral", 2 },
						{ "Kelp", 2 },
						{ "ReefRock", 1 },
					},
					Aligned = {},
				},
				Terraces = {
					Spacing = 24,
					Scale = 1.6,
					Assets = { { "BranchCoral", 3 }, { "Kelp", 2 }, { "ReefRock", 2 } },
					PlateauDepth = { 8, 45 },
				},
				-- Repère : l'épave du voilier et son coffre, au bord du plateau
				Landmark = {
					Asset = "Shipwreck",
					Anchor = "Plateau",
					Side = 1,
					Distance = 56,
					Inset = 16,
					Scale = 1.4,
					TowardHub = 0.6,
					Clear = 38,
				},
			},
			Volcano = {
				Folder = "Volcano",
				Arch = "ArchVolcano", -- arche-portail à l'entrée du biome
				Floor = {
					Spacing = 9,
					Scale = 1.3,
					Assets = { { "LavaPool", 3 }, { "LavaRock", 3 }, { "ObsidianShards", 2 }, { "LavaVent", 2 } },
					Aligned = {},
				},
				Terraces = {
					Spacing = 26,
					Scale = 1.3,
					Assets = { { "CharredTree", 3 }, { "BasaltColumns", 2 }, { "ObsidianShards", 1 } },
					PlateauDepth = { 8, 45 },
				},
				-- Repère : le volcan, ses coulées et son lac de lave, au bord du plateau
				Landmark = {
					Asset = "VolcanoCone",
					Anchor = "Plateau",
					Side = -1,
					Distance = 56,
					Inset = 28,
					Scale = 1.3,
					TowardHub = 0.6,
					Clear = 40,
				},
			},
			AncientRuins = {
				Folder = "AncientRuins",
				Arch = "ArchAncientRuins", -- arche-portail à l'entrée du biome
				Floor = {
					Spacing = 9,
					Scale = 1.3,
					Assets = { { "Urns", 3 }, { "BrokenColumn", 3 }, { "RuinWall", 2 }, { "StoneHead", 1 } },
					Aligned = {},
				},
				Terraces = {
					Spacing = 28,
					Scale = 1.1,
					Assets = { { "RuinTree", 3 }, { "ColumnGate", 2 }, { "BrokenColumn", 1 } },
					PlateauDepth = { 8, 45 },
				},
				-- Repère : le temple à gradins et son joyau de jade, au bord du plateau
				Landmark = {
					Asset = "Temple",
					Anchor = "Plateau",
					Side = 1,
					Distance = 56,
					Inset = 24,
					Scale = 1.3,
					TowardHub = 0.6,
					Clear = 40,
				},
			},
			SkyPeaks = {
				Folder = "SkyPeaks",
				Arch = "ArchSkyPeaks", -- arche-portail à l'entrée du biome
				Floor = {
					Spacing = 9,
					Scale = 1.3,
					Assets = {
						{ "Cloud", 3 },
						{ "SkyCrystal", 2 },
						{ "SkyShrine", 2 },
						{ "WindFlags", 2 },
						{ "SkyRock", 2 },
					},
					Aligned = {},
				},
				Terraces = {
					Spacing = 24,
					Scale = 1.5,
					Assets = { { "SkyBlossom", 3 }, { "SkyRock", 2 }, { "Cloud", 2 } },
					PlateauDepth = { 8, 45 },
				},
				-- Repère : l'île flottante, sa tour dorée et son arc-en-ciel, au bord du plateau
				Landmark = {
					Asset = "FloatingIsle",
					Anchor = "Plateau",
					Side = -1,
					Distance = 56,
					Inset = 24,
					Scale = 1.2,
					TowardHub = 0.6,
					Clear = 40,
				},
			},
			ShadowRealm = {
				Folder = "ShadowRealm",
				Arch = "ArchShadowRealm", -- arche-portail à l'entrée du biome
				Floor = {
					Spacing = 9,
					Scale = 1.3,
					Assets = {
						{ "GlowMushrooms", 3 },
						{ "ShadowCrystal", 2 },
						{ "RuneStone", 2 },
						{ "GhostLantern", 2 },
						{ "Thorns", 2 },
					},
					Aligned = {},
				},
				Terraces = {
					Spacing = 26,
					Scale = 1.5,
					Assets = { { "ShadowTree", 3 }, { "ShadowCrystal", 2 }, { "RuneStone", 1 } },
					PlateauDepth = { 8, 45 },
				},
				-- Repère : le grand portail d'ombre, au bord du plateau
				Landmark = {
					Asset = "ShadowGate",
					Anchor = "Plateau",
					Side = 1,
					Distance = 56,
					Inset = 22,
					Scale = 1.3,
					TowardHub = 0.6,
					Clear = 38,
				},
			},
			Cosmos = {
				Folder = "Cosmos",
				Arch = "ArchCosmos", -- arche-portail à l'entrée du biome
				Floor = {
					Spacing = 9,
					Scale = 1.3,
					Assets = {
						{ "MoonRock", 3 },
						{ "StarShards", 2 },
						{ "AlienPlant", 2 },
						{ "Comet", 2 },
						{ "MoonBeacon", 1 },
					},
					Aligned = {},
				},
				Terraces = {
					Spacing = 24,
					Scale = 1.6,
					-- Les planètes restent rares : une sur six environ
					Assets = {
						{ "MoonRock", 6 },
						{ "StarShards", 5 },
						{ "AlienPlant", 4 },
						{ "RingedPlanet", 2 },
						{ "IcePlanet", 1 },
						{ "MoonPlanet", 1 },
					},
					PlateauDepth = { 8, 45 },
				},
				-- Repère : la fusée sur son pas de tir, au bord du plateau
				Landmark = {
					Asset = "Rocket",
					Anchor = "Plateau",
					Side = -1,
					Distance = 56,
					Inset = 20,
					Scale = 1.4,
					TowardHub = 0.6,
					Clear = 36,
				},
			},
			Castle = {
				Folder = "Castle",
				Arch = "ArchCastle", -- arche-portail à l'entrée du biome
				Floor = {
					Spacing = 9,
					Scale = 1.3,
					Assets = {
						{ "BannerPole", 3 },
						{ "ArcheryTarget", 2 },
						{ "WeaponRack", 2 },
						{ "CastleWell", 1 },
						{ "Catapult", 1 },
					},
					Aligned = {},
				},
				Terraces = {
					Spacing = 24,
					Scale = 1.6,
					Assets = {
						{ "RoyalOak", 6 },
						{ "CastleTurret", 3 },
						{ "BannerPole", 3 },
						{ "Catapult", 2 },
					},
					PlateauDepth = { 8, 45 },
				},
				-- Repère : le château et ses tours à toits bleus, au bord du plateau
				Landmark = {
					Asset = "CastleKeep",
					Anchor = "Plateau",
					Side = 1,
					Distance = 56,
					Inset = 26,
					Scale = 1.6,
					TowardHub = 0.6,
					Clear = 42,
				},
			},
			FeudalJapan = {
				Folder = "FeudalJapan",
				Arch = "ArchFeudalJapan", -- arche-portail à l'entrée du biome
				Floor = {
					Spacing = 9,
					Scale = 1.3,
					Assets = {
						{ "StoneLantern", 3 },
						{ "Bamboo", 3 },
						{ "ZenGarden", 2 },
						{ "RedBridge", 1 },
					},
					Aligned = {},
				},
				Terraces = {
					Spacing = 24,
					Scale = 1.6,
					Assets = {
						{ "Sakura", 6 },
						{ "CloudPine", 4 },
						{ "Bamboo", 4 },
						{ "StoneLantern", 2 },
					},
					PlateauDepth = { 8, 45 },
				},
				-- Repère : la pagode à cinq étages, au bord du plateau
				Landmark = {
					Asset = "Pagoda",
					Anchor = "Plateau",
					Side = -1,
					Distance = 56,
					Inset = 22,
					Scale = 1.6,
					TowardHub = 0.6,
					Clear = 36,
				},
			},
			PirateCove = {
				Folder = "PirateCove",
				Arch = "ArchPirateCove", -- arche-portail à l'entrée du biome
				Floor = {
					Spacing = 9,
					Scale = 1.3,
					Assets = {
						{ "PirateBarrels", 3 },
						{ "PirateCannon", 2 },
						{ "TreasureChest", 2 },
						{ "SpyglassLookout", 2 },
						{ "PirateAnchor", 1 },
					},
					Aligned = {},
				},
				Terraces = {
					Spacing = 24,
					Scale = 1.6,
					Assets = {
						{ "LeaningPalm", 6 },
						{ "StiltHut", 3 },
						{ "PirateFlag", 3 },
						{ "PirateCannon", 2 },
						{ "PirateBarrels", 2 },
					},
					PlateauDepth = { 8, 45 },
				},
				-- Repère : le galion à voiles noires amarré au bord du plateau
				Landmark = {
					Asset = "PirateGalleon",
					Anchor = "Plateau",
					Side = 1,
					Distance = 56,
					Inset = 24,
					Scale = 1.6,
					TowardHub = 0.6,
					Clear = 46,
				},
			},
			CandyKingdom = {
				Folder = "CandyKingdom",
				Arch = "ArchCandyKingdom", -- arche-portail à l'entrée du biome
				Floor = {
					Spacing = 9,
					Scale = 1.3,
					Assets = {
						{ "Gumdrops", 3 },
						{ "Lollipop", 3 },
						{ "CandyCane", 2 },
						{ "Cupcake", 2 },
						{ "GiantDonut", 1 },
					},
					Aligned = {},
				},
				Terraces = {
					Spacing = 24,
					Scale = 1.6,
					Assets = {
						{ "CottonCandyTree", 6 },
						{ "GingerbreadHouse", 3 },
						{ "Lollipop", 3 },
						{ "CandyCane", 2 },
						{ "Cupcake", 2 },
						{ "GiantDonut", 2 },
					},
					PlateauDepth = { 8, 45 },
				},
				-- Repère : le château-gâteau à trois étages, au bord du plateau
				Landmark = {
					Asset = "CakeCastle",
					Anchor = "Plateau",
					Side = -1,
					Distance = 56,
					Inset = 29,
					Scale = 1.6,
					TowardHub = 0.6,
					Clear = 42,
				},
			},
			DinoValley = {
				Folder = "DinoValley",
				Arch = "ArchDinoValley", -- arche-portail à l'entrée du biome
				Floor = {
					Spacing = 9,
					Scale = 1.3,
					Assets = {
						{ "GiantFern", 3 },
						{ "DinoNest", 2 },
						{ "AmberRock", 2 },
						{ "FootprintPool", 1 },
						{ "DinoFossil", 1 },
					},
					Aligned = {},
				},
				Terraces = {
					Spacing = 24,
					Scale = 1.6,
					Assets = {
						{ "ScaleTree", 6 },
						{ "GiantFern", 4 },
						{ "Geyser", 3 },
						{ "DinoFossil", 2 },
						{ "AmberRock", 1 },
					},
					PlateauDepth = { 8, 45 },
				},
				-- Repère : le crâne géant envahi de fougères, au bord du plateau
				Landmark = {
					Asset = "TyrantSkull",
					Anchor = "Plateau",
					Side = 1,
					Distance = 56,
					Inset = 20,
					Scale = 1.6,
					TowardHub = 0.6,
					Clear = 42,
				},
			},
			NeonCity = {
				Folder = "NeonCity",
				Arch = "ArchNeonCity", -- arche-portail à l'entrée du biome
				Floor = {
					Spacing = 12,
					Scale = 1.3,
					Facing = 65, -- vitrines et écrans tournés vers le couloir, un peu vers la base
					Gap = 2,
					Assets = {
						{ "NeonLamp", 3 },
						{ "VendingMachine", 3 },
						{ "ArcadeCabinet", 2 },
						{ "ArrowSign", 2 },
						{ "HoloTree", 2 },
					},
					Aligned = {},
				},
				Terraces = {
					Spacing = 36,
					Scale = 1.5,
					Facing = 65,
					Gap = 3,
					-- Que des props bas sur les marches ; les immeubles sont derrière, sur le plateau
					Assets = {
						{ "HoloTree", 4 },
						{ "NoodleShop", 3 },
						{ "HoverCar", 2 },
						{ "NeonLamp", 2 },
					},
					PlateauSpacing = 34,
					PlateauAssets = { { "NeonTower", 1 }, { "NeonTowerTwin", 1 }, { "NeonTowerRound", 1 } },
					PlateauDepth = { 14, 45 },
				},
				-- Repère : la grande tour à écran géant, au bord du plateau
				Landmark = {
					Asset = "MegaTower",
					Anchor = "Plateau",
					Side = -1,
					Distance = 56,
					Inset = 36,
					Scale = 1.9,
					TowardHub = 0.6,
					Clear = 58,
				},
			},
			Inferno = {
				Folder = "Inferno",
				Arch = "ArchInferno", -- arche-portail à l'entrée du biome
				Floor = {
					Spacing = 12,
					Scale = 1.3,
					Facing = 65,
					Gap = 2,
					Assets = {
						{ "FireBrazier", 3 },
						{ "LavaPool", 3 },
						{ "BubblingCauldron", 2 },
						{ "ImpStatue", 1 },
						{ "GiantTrident", 2 },
					},
					Aligned = {},
				},
				Terraces = {
					Spacing = 36,
					Scale = 1.5,
					Facing = 65,
					Gap = 3,
					-- Props bas sur les marches, grands props derrière, sur le plateau
					Assets = {
						{ "SpikedFence", 3 },
						{ "CageLantern", 3 },
						{ "LavaPool", 2 },
						{ "ImpStatue", 1 },
						{ "FireBrazier", 2 },
						{ "BubblingCauldron", 1 },
					},
					PlateauSpacing = 34,
					PlateauAssets = {
						{ "ChainPillar", 2 },
						{ "GiantTusks", 2 },
						{ "HornTower", 2 },
						{ "InfernoSpire", 1 },
					},
					PlateauDepth = { 14, 45 },
				},
				-- Deux repères au bord du plateau, un de chaque côté
				Landmarks = {
					-- La forteresse au visage de diablotin : sa gueule-porte et ses fenêtres rayonnent
					{
						Asset = "InfernoFortress",
						Anchor = "Plateau",
						Side = 1,
						Distance = 48,
						Inset = 36,
						Scale = 1.5,
						TowardHub = 0.5,
						Clear = 58,
						-- Positions dans le repère du modèle (x, hauteur, profondeur vers le couloir)
						Glow = {
							Color = "#FFB648",
							Lamp = { Range = 60, Brightness = 2 }, -- lampe de la porte
							Plates = {
								{ Size = { 5.6, 4.4, 0.3 }, At = { 0, 5, 6.85 } },
								{ Size = { 0.9, 2.6, 0.3 }, At = { -27.4, 14.6, 1.9 } },
								{ Size = { 0.9, 2.6, 0.3 }, At = { 27.4, 14.6, 1.9 } },
								{ Size = { 0.8, 2.4, 0.3 }, At = { -22.2, 6, 1.6 } },
								{ Size = { 0.8, 2.4, 0.3 }, At = { -19, 6, 1.6 } },
								{ Size = { 0.8, 2.4, 0.3 }, At = { 19, 6, 1.6 } },
								{ Size = { 0.8, 2.4, 0.3 }, At = { 22.2, 6, 1.6 } },
							},
						},
					},
					-- La tête de bête en pierre : la lave coule de sa gueule dans un bassin
					{
						Asset = "LavaMaw",
						Anchor = "Plateau",
						Side = -1,
						Distance = 60,
						Inset = 30,
						Scale = 1.6,
						TowardHub = 0.5,
						Clear = 38,
						-- Lave qui tombe : blocs devant la coulée, descendus en boucle côté client (en studs)
						Flow = {
							Count = 12,
							Width = 9,
							Out = 12.56, -- devant le pivot du modèle, vers le couloir
							Bottom = 2.88, -- hauteurs au-dessus du plateau
							Top = 16.32,
							Size = { { 1, 2.4, 0.3 }, { 0.6, 1.6, 0.3 }, { 1.4, 1.2, 0.3 } },
							Colors = { "Energy", "Slash", "Energy" }, -- clés de Biomes.Props
							StudsPerSecond = 9,
						},
					},
				},
				-- Rochers flottants à chaînes au-dessus du plateau, de chaque côté
				Sky = {
					PerSide = 3,
					Assets = { { "FloatingRock", 2 }, { "FloatingKeep", 1 } },
					Depth = { 20, 95 }, -- distance derrière le bord du plateau
					Height = { 20, 58 }, -- au-dessus du plateau
					Scale = 1.5,
					TowardHub = 0.5,
				},
			},
			Paradise = {
				Folder = "Paradise",
				Arch = "ArchParadise", -- arche-portail à l'entrée du biome
				Floor = {
					Spacing = 11,
					Scale = 1.3,
					Facing = 65,
					Gap = 2,
					Assets = {
						{ "CloudBank", 3 },
						{ "StarLantern", 3 },
						{ "GarlandColumn", 2 },
						{ "WingedBunny", 2 },
						{ "RoseTopiary", 2 },
						{ "GoldenHarp", 1 },
					},
					Aligned = {},
				},
				Terraces = {
					Spacing = 34,
					Scale = 1.5,
					Facing = 65,
					Gap = 3,
					-- Props bas sur les marches, grands props derrière, sur le plateau
					Assets = {
						{ "StarBanner", 3 },
						{ "MarbleFountain", 2 },
						{ "WingedBunny", 2 },
						{ "RoseTopiary", 2 },
						{ "CloudBank", 2 },
						{ "GoldenBell", 1 },
						{ "GoldenHarp", 1 },
					},
					PlateauSpacing = 30,
					PlateauAssets = {
						{ "PearlTree", 3 },
						{ "WingedGuardian", 2 },
						{ "CascadeWall", 2 },
						{ "MarbleRotunda", 1 },
						{ "MarbleBellTower", 1 },
					},
					PlateauDepth = { 14, 45 },
				},
				-- Repère : la grande porte d'or et son escalier, au bord du plateau
				Landmark = {
					Asset = "GoldenGates",
					Anchor = "Plateau",
					Side = -1,
					Distance = 48,
					Inset = 36,
					Scale = 1.7,
					TowardHub = 0.6,
					Clear = 58,
				},
				-- Îles flottantes au-dessus du plateau, de chaque côté
				Sky = {
					PerSide = 3,
					Assets = { { "FloatingGarden", 1 }, { "FloatingShrine", 1 } },
					Depth = { 20, 95 }, -- distance derrière le bord du plateau
					Height = { 22, 60 }, -- au-dessus du plateau
					Scale = 1.6,
					TowardHub = 0.5,
				},
				-- Final du jeu : le palais céleste remplace le milieu du mur du fond (tools/stud/paradise_props.py,
				-- pivot au bout du couloir, échelle 1 pour épouser le canyon)
				Finale = {
					Asset = "CelestialPalace",
					Scale = 1,
					Depth = 64, -- le plateau continue de chaque côté jusqu'à la terrasse du palais
					-- Porte et fenêtres de lumière (positions dans le repère du modèle : x, hauteur, profondeur)
					Glow = {
						Color = "#FFF0B0",
						Lamp = { Range = 60, Brightness = 2 }, -- lampe de la porte
						Plates = {
							{ Size = { 15.6, 29.4, 0.4 }, At = { 0, 62, -73.55 } },
							{ Size = { 2.2, 5.6, 0.4 }, At = { -27.4, 59, -75.3 } },
							{ Size = { 2.2, 5.6, 0.4 }, At = { 27.4, 59, -75.3 } },
							{ Size = { 2.2, 5.6, 0.4 }, At = { -27.4, 79, -75.3 } },
							{ Size = { 2.2, 5.6, 0.4 }, At = { 27.4, 79, -75.3 } },
						},
					},
					-- Eau qui tombe sur les trois gradins de chaque côté de l'escalier
					Flows = {
						{
							Count = 9,
							X = -29.4,
							Width = 6.4,
							Out = -15.0,
							Bottom = 0.7,
							Top = 15.7,
							Size = FALL_SIZE,
							Colors = { "WarmWhite" },
							StudsPerSecond = 14,
						},
						{
							Count = 9,
							X = -29.4,
							Width = 6.4,
							Out = -31.0,
							Bottom = 15.7,
							Top = 30.7,
							Size = FALL_SIZE,
							Colors = { "WarmWhite" },
							StudsPerSecond = 14,
						},
						{
							Count = 9,
							X = -29.4,
							Width = 6.4,
							Out = -47.0,
							Bottom = 30.7,
							Top = 45.7,
							Size = FALL_SIZE,
							Colors = { "WarmWhite" },
							StudsPerSecond = 14,
						},
						{
							Count = 9,
							X = 29.4,
							Width = 6.4,
							Out = -15.0,
							Bottom = 0.7,
							Top = 15.7,
							Size = FALL_SIZE,
							Colors = { "WarmWhite" },
							StudsPerSecond = 14,
						},
						{
							Count = 9,
							X = 29.4,
							Width = 6.4,
							Out = -31.0,
							Bottom = 15.7,
							Top = 30.7,
							Size = FALL_SIZE,
							Colors = { "WarmWhite" },
							StudsPerSecond = 14,
						},
						{
							Count = 9,
							X = 29.4,
							Width = 6.4,
							Out = -47.0,
							Bottom = 30.7,
							Top = 45.7,
							Size = FALL_SIZE,
							Colors = { "WarmWhite" },
							StudsPerSecond = 14,
						},
					},
				},
			},
		},
	},
}

-- Tenons Roblox (surfaces « Studs » en Plastic) sur toutes les pièces du décor (doc 03 §1 « Matière »).
-- Pas de MaterialVariant à texture : en jeu, le client l'affiche sans la couleur de la pièce.
World.Studs = true

World.WalkSpeed = 24 -- vitesse de marche du joueur (Roblox : 16)

World.Hub = {
	FloorY = 15, -- sol du hub au-dessus du sol du couloir (la bande de lancement surplombe le canyon)
	-- Le long de X. 24 studs de plus que la rangée de bases : le mannequin de la dernière ne touche pas les classements
	Width = 264,
	Depth = 135, -- le long de +Z, depuis l'entrée du canyon
	GroundThickness = 4,
	FrontWallDepth = 12, -- épaisseur du mur de falaise de part et d'autre de l'entrée du canyon
	-- Chaque couleur du décor en deux tons qui alternent : un foncé, un clair (sol, falaises, herbe)
	Tones = { Dark = -0.07, Light = 0.07 },
	LawnTile = 8, -- dalles du sol de la cuvette, en damier foncé / clair
	-- Falaises du hub : blocs de terre en damier foncé / clair, un sur deux en relief, herbe en dents
	Facade = {
		Rows = 6, -- rangées de blocs entre le sol du hub et l'herbe
		Flat = 0.1, -- épaisseur des blocs à fleur du mur
		Relief = 0.35, -- saillie d'un bloc sur deux
		Bump = 0.45, -- saillie en plus de quelques blocs
		BumpChance = 0.12,
	},
	DripHeights = { 2, 5, 3, 7, 2, 4 }, -- hauteur des dents d'herbe, tirée au hasard
	DripDepth = 1.3,
	DripMaxShare = 0.25, -- une dent descend au plus du quart de la hauteur du mur (marches basses)
	-- Pointe sous une dent d'herbe : plus étroite, décalée, parfois en deux crans (forme irrégulière)
	DripTip = { Chance = 0.6, Share = { 0.35, 0.6 }, Heights = { 1, 2 }, SecondChance = 0.35 },
	-- L'herbe des marches basses du mur avant : un damier de carreaux foncés / clairs, à fleur
	StepTile = 4,
	-- Ni dent ni liane ne descend sous le haut des stands (hauteur au-dessus du sol du hub)
	StandClear = { BladeShop = 14, SellStand = 17, Margin = 4 },
	-- Lianes qui pendent de l'herbe des falaises : une tige de blocs qui ondule, quelques feuilles
	Vines = {
		Chance = 0.3, -- une colonne sur ~3 porte une liane
		Segments = { 3, 9 },
		SegmentHeight = 1.2,
		Width = 0.6,
		Depth = 1.1, -- devant les blocs en relief
		Sway = 0.25, -- écart d'un segment sur deux
		LeafChance = 0.45,
		LeafSize = 1.1,
		FloorGap = 3, -- la liane s'arrête au moins à cette hauteur au-dessus du sol du hub
		BoardMargin = 2, -- dents et lianes s'arrêtent au-dessus des panneaux des murs latéraux
	},
	-- Murs invisibles tout autour de la cuvette (bord du canyon, haut des falaises), du sol du hub jusqu'à cette
	-- hauteur : ni saut ni escalade ne sort du hub vers le plateau ou le couloir
	-- Dossiers du lobby que les joueurs traversent (LobbyService) ; le reste (sol, falaises, murs du tour) est solide
	Passable = { "Plots", "Center", "Boards", "WallFoot" },
	GuardHeight = 300,
	GuardThickness = 2,

	-- Bande de lancement commune, en travers de l'entrée du canyon (doc 02 §4.1)
	LaunchStrip = {
		Depth = 8,
		Thickness = 0.3,
		EdgeWidth = 1,
		TileShade = -0.07, -- une dalle sur deux, plus sombre
		ChevronSize = 0.8, -- carrés des chevrons peints, pointés vers le canyon
	},

	-- Plots : une rangée face au canyon
	PlotCount = 6,
	PlotSpacing = 40, -- d'un centre à l'autre
	PlotSize = 38,
	PlotFrontZ = 60, -- côté portillon de la rangée (pelouse centrale entre 0 et PlotFrontZ)
	FenceHeight = 3.5,
	FencePostSpacing = 6.5,
	FenceRailHeights = { 1.2, 2.6 },
	GateWidth = 10,
	SignOffsetX = 9, -- de chaque côté du portillon : panneau du mannequin, et celui de la base en face (doc 02 §10)
	BaseReach = 2, -- les modèles de base (PlotBases) avancent d'autant devant la clôture, près du portillon
	SignGap = 3.1, -- du panneau à la clôture : devant les piliers d'entrée de toutes les bases
	SignTurnDegrees = 5, -- à peine tournés vers le portillon : plus, ils débordent dans la caméra d'entraînement
	-- Coin d'entraînement, à droite du portillon : centre du cercle au sol (X local, Front = distance
	-- à la clôture) ; Clear = pelouse gardée libre devant la clôture (le mannequin y recule)
	DummySpot = { X = 15.5, Front = 9, Clear = 26.5 },
	PlotReturnFront = 8, -- retour de capture : devant le portillon, face à la base
	PlotSpawnFront = 5, -- le joueur apparaît devant le portillon de son plot, face au canyon

	-- Stands adossés au mur avant, de part et d'autre de l'entrée du canyon
	BladeShopX = 60,
	SellStandX = -60,
	SellStandScale = 0.7, -- petite boutique : le stand de vente est réduit d'autant (pas son vendeur)
	-- Vendeur : perso de base de Roblox (bras et tête jaunes, haut bleu, jambes vertes) et son animation
	-- de repos (celle de Roblox pour les rigs R6)
	Seller = {
		Skin = "#F5CD30",
		Shirt = "#0D69AC",
		Legs = "#A4BD47",
		Idle = "rbxassetid://180435571",
		Light = 2, -- lampe devant lui, sous l'auvent
	},
	StandWidth = 18,
	StandDepth = 7,
	StandHeight = 11,
	StandLabel = { Height = 3.2, Gap = 1.1 }, -- nom flottant d'un stand : hauteur, écart avec la toile (studs)
	StandZoneDepth = 8, -- zone d'interaction au sol devant le stand
	StandZoneHeight = 8, -- le joueur est « au stand » jusqu'à cette hauteur au-dessus de la zone
	StandCheckSeconds = 0.2, -- fréquence de vérification (client) : entrer dans la zone ouvre le menu du stand
	-- Coffre gratuit : à peu près la taille du joueur, à droite du Blade Shop, tourné vers la bande de lancement
	-- (Yaw < 0). À Noël, le grand sapin est juste après (Config/Season)
	FreeChest = {
		X = 77,
		Z = 8,
		Width = 6.4,
		Height = 5,
		Depth = 4.8,
		Scale = 1.08, -- du modèle de ReplicatedStorage/Assets/Chests/Free
		Yaw = -20,
		PromptDistance = 13,
		LeaveDistance = 22,
		Label = { Width = 13, Height = 2.6, Gap = 0.9 },
	},
	-- Kitsu, le gardien des quêtes du jour (doc 02 §14), entre le stand de vente et la bande
	Quests = {
		X = -43,
		Z = 8.6,
		Yaw = 14, -- tourné vers la bande de lancement
		Height = 8.2, -- du sol à la pointe des oreilles
		Board = { X = -43, Z = 3.6, Scale = 0.86, Width = 13, Height = 9, Depth = 1.6 }, -- son panneau, contre le mur
		Label = { Width = 17, Height = 3.2, Gap = 0.5 }, -- nom flottant, au-dessus du toit du panneau
		PromptDistance = 14,
		LeaveDistance = 24, -- plus loin, son menu se ferme
		Chest = { Ahead = 6, Side = 5.8 }, -- où tombent les coffres de quête : devant lui, sur le côté, pour qu’on le voie
	},
	-- Modèles finis (kit stud, doc 03 §1) dans ServerStorage/Assets/Props : leur pivot est le repère du
	-- stand ou du coffre. Absents, le constructeur garde la version en blocs.
	PropAssets = { BladeShop = "BladeStallFrame", QuestBoard = "QuestBoard", Kitsu = "Kitsu" },
	-- Toile du Blade Shop : des pans posés sur les poutres du modèle fini, que le vent fait bouger.
	-- Positions dans le repère du stand (avant = -Z, hauteur au-dessus du sol du hub).
	BladeAwning = {
		Stripes = 5,
		Segments = 4, -- pans par bande, du mur vers l'avant
		Width = 21,
		Back = { Y = 12.55, Z = 3 }, -- dessous de la toile, contre le mur
		Front = { Y = 9.76, Z = -7.1 }, -- dessous de la toile, bord avant
		Thickness = 0.6,
		Overlap = 0.2, -- un pan mord sur le suivant : pas de jour quand la toile ondule
		Lip = { Height = 1.4, Depth = 0.45 }, -- bord qui pend
	},

	-- Panneaux sur les murs latéraux
	-- Classements (Config/Leaderboards) : Height et Bottom, haut du cadre, servent aussi aux dents de la falaise
	Leaderboards = {
		Count = 3,
		FirstZ = 14.4,
		Spacing = 15.6,
		Width = 13.8,
		Height = 18.2,
		Bottom = 1,
		Dais = { Height = 1, Depth = 4.4 }, -- estrade de pierre commune
		Frame = 1, -- largeur des barres du cadre
		Screen = { Width = 11.8, Height = 16.2 }, -- affiche (UI du client)
		Header = { Width = 14, Height = 3.2, Over = 0.6 }, -- bandeau ; Over : ce qu'il recouvre du cadre
		Post = { Width = 1.2, Base = 1.9, Height = 13, Z = 2.4 },
		Emblem = { Unit = 0.52, Depth = 1.1, Outline = 0.3 },
	},
	EventBoard = {
		Z = 30,
		Width = 34,
		Height = 18,
		Bottom = 2,
		Screen = { Width = 30, Height = 12.6, Y = 1 }, -- affiche (UI du client), hauteur depuis le bas du cadre
		Sign = { Width = 17, Height = 3.2, Y = 14.4 }, -- pancarte « ÉVÉNEMENTS », sous la toile
		Stripes = 10, -- bandes de la toile
	},

	Spawn = { X = 0, Z = 30, Size = 8 },

	-- Décor au pied des falaises et sur la pelouse
	Decor = {
		Seed = 20261204, -- le décor est le même à chaque reconstruction
		LawnTufts = 38, -- touffes d'herbe sur la pelouse centrale
		BackTufts = 34, -- et derrière les plots
		Tuft = {
			Blades = { 5, 8 },
			Height = { 0.9, 2.1 },
			Width = 0.36,
			-- Plus foncés que la pelouse, très claire au soleil : les brins s'en détachent
			Colors = { "#2FA31A", "#23860F", "#3DB526", "#2A9316", "#4CC631" },
			Spread = 0.8, -- rayon de la touffe
			Lean = 14, -- les brins s'ouvrent vers l'extérieur (degrés)
			Sway = 20, -- penchés par une rafale (degrés)
		},
		Bushes = 8,
		Rocks = 4,
	},

	-- Nature sur les hauteurs, tout autour de la cuvette (HubHeights) : petites plantes au bord des
	-- falaises, arbres derrière, collines et grands arbres au fond. Modèles finis de la Prairie.
	-- `From`, `To` : distance au bord de la falaise. `Share` : part de la largeur du modèle qui compte
	-- pour l'écart entre deux. `Sway` : degrés en rafale. Listes : { nom du modèle, poids du tirage }.
	Heights = {
		Seed = 20261212, -- tirage à part : le reste du hub ne change pas
		Folder = "Meadow",
		ScaleJitter = 0.18,
		FrontReach = 70, -- les côtés vont jusqu'à cette distance devant la cuvette, le long du couloir
		EdgeClear = 2, -- rien à moins de cette distance du bord extérieur du plateau
		Tries = 250, -- essais par élément avant d'abandonner
		Hills = {
			Count = 13,
			From = 18,
			Width = { 26, 44 },
			Depth = { 20, 30 },
			StepHeight = 7, -- assez haut pour se voir depuis la pelouse, par-dessus la falaise
			StepInset = 5,
			Steps = { 2, 3 },
			Cap = 1.4, -- herbe en haut de chaque marche
			Gap = 5,
		},
		Layers = {
			{
				Name = "Far",
				Count = 62,
				From = 14,
				To = 70,
				Gap = 0.5,
				Share = 0.8,
				Scale = 1.75,
				Sway = 0.7,
				Assets = { { "RoundTree", 3 }, { "BlossomTree", 2 } },
			},
			{
				Name = "Near",
				Count = 44,
				From = 2,
				To = 20,
				Gap = 1,
				Share = 0.8,
				Scale = 1.25,
				Sway = 1.1,
				Assets = { { "RoundTree", 3 }, { "BlossomTree", 2 } },
			},
			{
				Name = "Edge",
				Count = 105,
				From = 0.3,
				To = 12,
				Gap = 0.3,
				Share = 0.75,
				Scale = 1.35,
				Sway = 1.6,
				Assets = { { "Bush", 4 }, { "FlowerPatch", 4 }, { "Rock", 2 } },
			},
		},
		Still = { "Rock" }, -- le vent ne les fait pas bouger
		-- Marches du mur avant, de chaque côté du canyon : une plante par marche
		Steps = { Scale = 1, Sway = 1.6, Assets = { { "Bush", 2 }, { "FlowerPatch", 3 } } },
	},
}

return World
