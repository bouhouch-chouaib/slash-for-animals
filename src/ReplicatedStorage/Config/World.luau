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
}

World.BiomeCheckSeconds = 0.2 -- fréquence de vérification du biome où se trouve la caméra

World.Plateau = {
	HalfWidth = 190, -- demi-largeur du plateau d'herbe, hub et couloir compris
	BackMargin = 60, -- plateau derrière le hub
}

World.Lane = {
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

World.Hub = {
	FloorY = 15, -- sol du hub au-dessus du sol du couloir (la bande de lancement surplombe le canyon)
	Width = 240, -- le long de X
	Depth = 135, -- le long de +Z, depuis l'entrée du canyon
	GroundThickness = 4,
	FrontWallDepth = 12, -- épaisseur du mur de falaise de part et d'autre de l'entrée du canyon
	DripWidth = 6, -- herbe qui déborde en dents irrégulières en haut des falaises du hub
	DripHeights = { 2, 5, 3, 7, 2, 4 },
	DripDepth = 1,
	GuardHeight = 24, -- mur invisible au bord du canyon

	-- Bande de lancement commune, en travers de l'entrée du canyon (doc 02 §4.1)
	LaunchStrip = { Depth = 8, Thickness = 0.3, EdgeWidth = 1 },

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
	DummySpot = { X = -13, Front = 8, Size = 8 }, -- socle du mannequin, devant le plot (étape 3)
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
	FreeChest = { X = 42, Z = 5, Width = 5, Height = 4, Depth = 4 },

	-- Panneaux sur les murs latéraux
	Leaderboards = { Count = 3, FirstZ = 14, Spacing = 14, Width = 11, Height = 15, Bottom = 2 },
	EventBoard = { Z = 30, Width = 34, Height = 18, Bottom = 2 },

	Spawn = { X = 0, Z = 30, Size = 8 },
}

return World
