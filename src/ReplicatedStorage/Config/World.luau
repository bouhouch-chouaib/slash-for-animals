--!strict
-- Disposition du hub et du couloir-canyon (doc 03 §5, doc 02 §4). Tout est en studs.
-- Repère : l'entrée du canyon est à l'origine, au niveau du sol du couloir. Le couloir part vers -Z.
-- Le hub est une cuvette derrière l'entrée (Z > 0) : son sol est à Hub.FloorY, plus haut que le sol
-- du couloir, et il est entouré de falaises qui montent jusqu'au plateau (Lane.WallHeight).
-- Les positions calculées (plots, zones, terrasses) sont dans Shared/WorldLayout.

local World = {}

-- Tags CollectionService posés par le constructeur et lus par les contrôleurs client
World.Tags = {
	BiomeBounds = "BiomeBounds", -- volumes de zone (attribut BiomeId) → LightingController
	LocalizedText = "LocalizedText", -- textes du décor (attribut TextKey) → WorldTextController
	Plot = "Plot", -- plots (attributs OwnerUserId, OwnerName, Income, DummyLevel) → PlotController
	PlotAnimal = "PlotAnimal", -- animaux posés (attributs Uid, AnimalId, Mutation, Size, Income)
	Dummy = "Dummy", -- mannequins (attributs DummyId, Strikes) → TrainingController
	DummySpin = "DummySpin", -- Motor6D des pièces qui tournent (attribut SpinSpeed) → TrainingController/Spin
}

World.BiomeCheckSeconds = 0.2 -- fréquence de vérification du biome où se trouve la caméra

World.Plateau = {
	HalfWidth = 190, -- demi-largeur du plateau d'herbe, hub et couloir compris
	BackMargin = 60, -- plateau derrière le hub
}

World.Lane = {
	Build = false, -- couloir de test retiré : il sera refait pour s'emboîter dans le mur avant du hub
	Width = 70, -- largeur du couloir entre les falaises
	WallHeight = 45, -- du sol du couloir au plateau
	CliffHeight = 25, -- falaise verticale au bord du couloir (celle des grottes)
	TerraceCount = 4, -- marches d'herbe entre le haut de la falaise et le plateau
	TerraceDepth = 8,
	GrassCap = 2, -- épaisseur de l'herbe sur les falaises et les terrasses
	GrassOverhang = 1, -- débord de l'herbe au-dessus de la falaise
	FloorThickness = 4,
	BandWidth = 8, -- bandes de pelouse tondue
	Transition = 40, -- mélange des bandes de sol entre deux biomes
	CaveSpacing = 60, -- une grotte tous les ~60 studs sur chaque falaise
	CaveWidth = 10,
	CaveHeight = 14,
	CaveTrim = 1.5,
	CaveBoundaryClearance = 30, -- pas de grotte trop près d'une arche-portail
	ArchHeight = 34, -- bas de la poutre de l'arche (la vue vers la Jungle passe dessous)
	ArchBeamHeight = 8,
	ArchDepth = 4,
	ArchPillarWidth = 6,
	EndWallDepth = 10,
	BoundsHeight = 300, -- hauteur des volumes de zone (éclairage)
}

-- Tenons Roblox (surfaces « Studs » en Plastic) sur toutes les pièces du décor (doc 03 §1 « Matière »).
-- Pas de MaterialVariant à texture : en jeu, le client l'affiche sans la couleur de la pièce.
World.Studs = true

World.WalkSpeed = 24 -- vitesse de marche du joueur (Roblox : 16)

World.Hub = {
	FloorY = 15, -- sol du hub au-dessus du sol du couloir (la bande de lancement surplombe le canyon)
	Width = 240, -- le long de X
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
	GuardHeight = 24, -- mur invisible au bord du canyon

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
	SlotColumns = 4,
	SlotRows = 2,
	SlotSize = 6,
	SlotSpacing = 8.5,
	SlotRowsLocalZ = { 3, 12 }, -- rangées d'emplacements (+Z local = fond du plot)
	SignOffsetX = 9, -- panneaux de part et d'autre du portillon (mannequin à gauche, emplacements à droite)
	SignGap = 1.5, -- devant la clôture
	SignTurnDegrees = 15, -- les deux panneaux pivotent un peu vers le portillon
	-- Coin d'entraînement, à droite du portillon : centre du cercle au sol (X local, Front = distance
	-- à la clôture) ; Clear = pelouse gardée libre devant la clôture (le mannequin y recule)
	DummySpot = { X = 15.5, Front = 9, Clear = 26.5 },
	PlotSpawnFront = 5, -- le joueur apparaît devant le portillon de son plot, face au canyon

	-- Stands adossés au mur avant, de part et d'autre de l'entrée du canyon
	BladeShopX = 60,
	SellStandX = -60,
	StandWidth = 18,
	StandDepth = 7,
	StandHeight = 11,
	StandZoneDepth = 8, -- zone d'interaction au sol devant le stand
	StandZoneHeight = 8, -- le joueur est « au stand » jusqu'à cette hauteur au-dessus de la zone
	StandCheckSeconds = 0.2, -- fréquence de vérification (client) : entrer dans la zone ouvre le menu du stand
	-- Coffre gratuit : à peu près la taille du joueur, tourné vers la bande de lancement (Yaw < 0)
	FreeChest = { X = 41, Z = 5, Width = 6.4, Height = 5, Depth = 4.8, Scale = 1.25, Yaw = -20 },
	-- Modèles finis (kit stud, doc 03 §1) dans ServerStorage/Assets/Props : leur pivot est le repère du
	-- stand ou du coffre. Absents, le constructeur garde la version en blocs.
	PropAssets = { BladeShop = "BladeStall", FreeChest = "FreeChest" },

	-- Panneaux sur les murs latéraux
	Leaderboards = { Count = 3, FirstZ = 14, Spacing = 14, Width = 11, Height = 15, Bottom = 2 },
	EventBoard = { Z = 30, Width = 34, Height = 18, Bottom = 2 },

	Spawn = { X = 0, Z = 30, Size = 8 },

	-- Décor : touffes, buissons et rochers (aucun arbre sur le tour des falaises)
	Decor = {
		Seed = 20261204, -- le décor est le même à chaque reconstruction
		LawnTufts = 16, -- touffes seules sur la pelouse centrale
		Bushes = 8,
		Rocks = 4,
	},
}

return World
