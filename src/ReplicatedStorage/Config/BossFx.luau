--!strict
-- Effets des attaques du boss du Nouvel An (doc 14 §5), joués par Shared/BossFx.
-- Référence de Chouaib (29 déc. 2026) : effets d'animation dorés, une seule teinte chaude, formes nettes qui s'affinent.
-- Les éclairs sont de vraies lignes 3D (Shared/BossArc) ; images : tools/vfx/boss_electric.py et boss_steam.py.
-- Doc 03 : jamais de rouge, aucune forme liquide ; orange pour annoncer, doré et presque blanc quand ça frappe.
-- Distances en studs, dans le repère de l'arène (Config/BossScene).

local BossFx = {}

BossFx.Textures = {
	Bolt = "rbxassetid://95832853528974",
	Column = "rbxassetid://99477735469207",
	Contact = "rbxassetid://109364086344791",
	Pool = "rbxassetid://102122474868063",
	Sliver = "rbxassetid://122972337970151",
	Scar = "rbxassetid://111804924548781",
	Spark = "rbxassetid://86412255822970",
	Seam = "rbxassetid://99723048799901",
	Warning = "rbxassetid://112869510768022",
	Steam = "rbxassetid://140607997243715",
	Cog = "rbxassetid://120157600018980",
	Shard = "rbxassetid://133442015386006",
}

-- Roblox montre une image en rectangle blanc tant qu'il ne l'a pas dessinée en grand : pendant l'annonce de chaque
-- attaque (et `First` secondes quand le boss apparaît), on les dessine toutes devant la caméra, presque invisibles
BossFx.Warm = { First = 4, Seconds = 0.8, Size = 5, Ahead = 6, Transparency = 0.985 }

BossFx.Colors = {
	Warn = Color3.fromRGB(255, 132, 30),
	Hot = Color3.fromRGB(255, 236, 205),
	Ember = Color3.fromRGB(255, 138, 38),
	Cold = Color3.fromRGB(120, 62, 20),
	Light = Color3.fromRGB(255, 204, 92),
	White = Color3.fromRGB(255, 247, 208),
	Fire = Color3.fromRGB(255, 160, 80),
	Smoke = Color3.fromRGB(92, 98, 150),
	Sky = Color3.fromRGB(120, 214, 255),
	Haze = Color3.fromRGB(150, 158, 214),
	Blaze = Color3.fromRGB(255, 178, 36),
	Violet = Color3.fromRGB(196, 150, 255),
}

-- Éclairs : voir le type Style de Shared/BossArc
BossFx.Arcs = {
	-- Du ciel au sol : la colonne de lumière et trois éclairs qui se rejoignent au point d'impact
	Strike = {
		Bolts = 3,
		Nodes = 11,
		Sway = 0.042,
		Wide = 1.4,
		Apart = 11,
		Pinch = "To",
		Forks = 1,
		Fork = 20,
		Column = 26,
		Rate = 12,
	},
	-- Le rayon : la même colonne couchée, les éclairs partent du cœur du titan
	Beam = {
		Bolts = 3,
		Nodes = 10,
		Sway = 0.045,
		Wide = 1.6,
		Apart = 8,
		Pinch = "From",
		Forks = 2,
		Fork = 13,
		Column = 24,
		Rate = 14,
	},
	-- D'un point à l'autre du corps, en surchauffe
	Leak = {
		Bolts = 2,
		Nodes = 6,
		Sway = 0.2,
		Wide = 2,
		Apart = 0,
		Forks = 1,
		Fork = 11,
		Column = 0,
		Rate = 14,
	},
	-- L'explosion : la colonne qui sort de son torse
	Doom = {
		Bolts = 5,
		Nodes = 12,
		Sway = 0.045,
		Wide = 3.6,
		Apart = 34,
		Pinch = "From",
		Forks = 1,
		Fork = 46,
		Column = 84,
		Rate = 12,
	},
	-- Court : branches d'un impact
	Crawl = {
		Bolts = 1,
		Nodes = 4,
		Sway = 0.13,
		Wide = 1.2,
		Apart = 0,
		Taper = true,
		Forks = 1,
		Fork = 7,
		Column = 0,
		Rate = 12,
	},
} :: { [string]: any }

-- Émetteurs. Size et Transparency : { part de la vie, valeur } ; Sheet : planche de 4 × 4 images
BossFx.Emitters = {
	Spark = { -- gerbe d'impact : beaucoup, très fines, blanches puis orangées
		Texture = "Spark",
		Size = { { 0, 0.95 }, { 0.6, 0.6 }, { 1, 0 } },
		Squash = 1.2,
		Life = { 0.35, 1.1 },
		Speed = { 22, 92 },
		Spread = 74,
		Drag = 1.8,
		Fall = 90,
		Along = true,
		Bright = 3,
		Colors = { "White", "Ember" },
	},
	Drip = { -- gerbe qui tombe d'un court-circuit
		Texture = "Spark",
		Size = { { 0, 0.9 }, { 0.7, 0.6 }, { 1, 0 } },
		Squash = 1.2,
		Life = { 0.6, 1.3 },
		Speed = { 8, 34 },
		Spread = 60,
		Drag = 0.8,
		Fall = 80,
		Along = true,
		Bright = 3,
		Colors = { "White", "Ember" },
	},
	Dust = { -- souffle au ras du sol
		Texture = "Steam",
		Sheet = "OneShot",
		Size = { { 0, 7 }, { 1, 11 } },
		Life = { 0.7, 1.2 },
		Speed = { 20, 40 },
		Spread = 82,
		Drag = 3.4,
		Fall = -3,
		Lit = true,
		Tint = Color3.fromRGB(190, 198, 232),
	},
	Jet = { -- vapeur sous pression
		Texture = "Steam",
		Sheet = "OneShot",
		Size = { { 0, 6 }, { 0.5, 14 }, { 1, 17 } },
		Life = { 0.8, 1.25 },
		Speed = { 46, 60 },
		Spread = 7,
		Drag = 2.2,
		Fall = -9,
		Lit = true,
		Tint = Color3.fromRGB(255, 255, 255),
	},
	Wisp = { -- petites bouffées qui montent du métal chaud
		Texture = "Steam",
		Sheet = "OneShot",
		Size = { { 0, 5 }, { 1, 8 } },
		Life = { 1.3, 2 },
		Speed = { 7, 13 },
		Spread = 26,
		Drag = 0.6,
		Fall = -4,
		Lit = true,
		Tint = Color3.fromRGB(196, 204, 230),
	},
	Contact = { -- le point où l'arc touche
		Texture = "Contact",
		Size = { { 0, 9 }, { 0.4, 12 }, { 1, 6 } },
		Transparency = { { 0, 0 }, { 0.4, 0.1 }, { 1, 1 } },
		Life = { 0.1, 0.18 },
		Speed = { 0, 0 },
		Spread = 0,
		Bright = 0.9,
	},
	Sliver = { -- éclats courbes autour de l'impact
		Texture = "Sliver",
		Size = { { 0, 3 }, { 0.3, 5 }, { 1, 0 } },
		Life = { 0.18, 0.4 },
		Speed = { 14, 34 },
		Spread = 70,
		Drag = 3,
	},
	-- Coup reçu : petit, on en voit plusieurs par seconde
	Star = {
		Texture = "Contact",
		Size = { { 0, 5 }, { 0.35, 8 }, { 1, 3 } },
		Life = { 0.1, 0.16 },
		Speed = { 0, 0 },
		Spread = 0,
		Bright = 0.9,
	},
	Cog = {
		Texture = "Cog",
		Size = { { 0, 1.5 }, { 0.8, 1.3 }, { 1, 0 } },
		Life = { 0.6, 1 },
		Speed = { 24, 52 },
		Spread = 62,
		Drag = 0.6,
		Fall = 95,
		Turn = 420,
		Lit = true,
	},
	Shard = {
		Texture = "Shard",
		Size = { { 0, 1.7 }, { 0.8, 1.4 }, { 1, 0 } },
		Life = { 0.5, 0.9 },
		Speed = { 26, 58 },
		Spread = 62,
		Drag = 0.6,
		Fall = 95,
		Turn = 300,
		Lit = true,
	},
	-- Explosion du titan
	Puff = {
		Texture = "Steam",
		Size = { { 0, 9 }, { 1, 24 } },
		Life = { 0.7, 1.1 },
		Speed = { 8, 24 },
		Spread = 180,
		Sheet = "OneShot",
		Drag = 1.6,
		Fall = -6,
		Lit = 0.25,
		Colors = { "White", "Blaze", "Blaze", "Ember" },
	},
	Fire = {
		Texture = "Steam",
		Size = { { 0, 26 }, { 0.4, 58 }, { 1, 74 } },
		Life = { 1.5, 2.6 },
		Speed = { 40, 130 },
		Spread = 180,
		Sheet = "OneShot",
		Drag = 2,
		Fall = -5,
		Lit = 0.25,
		Colors = { "White", "Blaze", "Blaze", "Ember" },
	},
	BigCog = {
		Texture = "Cog",
		Size = { { 0, 8 }, { 0.85, 7 }, { 1, 0 } },
		Life = { 2, 3.4 },
		Speed = { 50, 140 },
		Spread = 180,
		Drag = 0.5,
		Fall = 46,
		Turn = 260,
		Lit = true,
	},
	BigShard = {
		Texture = "Shard",
		Size = { { 0, 9 }, { 0.85, 8 }, { 1, 0 } },
		Life = { 1.8, 3.2 },
		Speed = { 60, 160 },
		Spread = 180,
		Drag = 0.5,
		Fall = 46,
		Turn = 200,
		Lit = true,
	},
	Wave = {
		Texture = "Pool",
		Size = { { 0, 20 }, { 0.35, 190 }, { 1, 320 } },
		Life = { 0.8, 0.8 },
		Speed = { 0, 0 },
		Spread = 0,
		Transparency = { { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } },
		Bright = 1.2,
	},
	Trail = {
		Texture = "Steam",
		Size = { { 0, 12 }, { 1, 20 } },
		Life = { 1, 1.6 },
		Speed = { 2, 8 },
		Spread = 180,
		Sheet = "OneShot",
		Drag = 0.6,
		Fall = -3,
		Lit = true,
		Colors = { "Smoke", "Smoke" },
	},
	Ash = {
		Texture = "Spark",
		Size = { { 0, 0.5 }, { 0.7, 0.45 }, { 1, 0 } },
		Life = { 2.2, 4 },
		Speed = { 3, 9 },
		Spread = 30,
		Drag = 0.4,
		Fall = 5,
		Along = true,
		Bright = 2.2,
		Colors = { "White", "Ember" },
	},
	-- Nuages soulevés par le titan qui sort du vide
	Surge = {
		Texture = "Steam",
		Sheet = "OneShot",
		Size = { { 0, 22 }, { 0.4, 46 }, { 1, 60 } },
		Life = { 1.2, 2.2 },
		Speed = { 24, 62 },
		Spread = 50,
		Drag = 1.3,
		Fall = 14,
		Lit = true,
		Colors = { "Haze", "Smoke" },
	},
	-- Feux d'artifice
	Rocket = {
		Texture = "Spark",
		Size = { { 0, 2.6 }, { 1, 0 } },
		Life = { 0.3, 0.6 },
		Speed = { 2, 10 },
		Spread = 180,
		Drag = 1,
		Fall = 30,
		Along = true,
		Bright = 3,
		Colors = { "White", "Ember" },
	},
	Gold = {
		Texture = "Spark",
		Size = { { 0, 10 }, { 0.6, 7 }, { 1, 0 } },
		Squash = 1,
		Life = { 1.3, 2.1 },
		Speed = { 140, 160 },
		Spread = 180,
		Drag = 2.1,
		Fall = 16,
		Along = true,
		Bright = 1.7,
		Colors = { "Light", "Ember" },
	},
	Blue = {
		Texture = "Spark",
		Size = { { 0, 10 }, { 0.6, 7 }, { 1, 0 } },
		Squash = 1,
		Life = { 1.3, 2.1 },
		Speed = { 140, 160 },
		Spread = 180,
		Drag = 2.1,
		Fall = 16,
		Along = true,
		Bright = 1.7,
		Colors = { "Sky", "Sky" },
	},
	Purple = {
		Texture = "Spark",
		Size = { { 0, 10 }, { 0.6, 7 }, { 1, 0 } },
		Squash = 1,
		Life = { 1.3, 2.1 },
		Speed = { 140, 160 },
		Spread = 180,
		Drag = 2.1,
		Fall = 16,
		Along = true,
		Bright = 1.7,
		Colors = { "Violet", "Violet" },
	},
} :: { [string]: any }

-- Foudre
BossFx.Bolts = {
	Radius = 7, -- du cercle ; à garder égal à celui du combat (Config/Boss)
	Sky = 185, -- hauteur d'où il tombe
	Drift = 26, -- pas juste au-dessus
	Lead = 0.12, -- le précurseur descend, avant l'impact
	-- Secondes après l'impact, force. Une vraie décharge se rallume deux ou trois fois dans le même canal
	Power = { { 0, 1.2 }, { 0.07, 0.35 }, { 0.1, 1 }, { 0.2, 0.45 }, { 0.24, 0.8 }, { 0.46, 0 } },
	Sword = 0.42, -- force de l'arc qui tient l'épée levée
	Crawl = { Count = 7, Reach = { 13, 25 }, Rise = 0.7, Seconds = 0.6 }, -- branches qui jaillissent, une sur deux vers le haut
	Scar = 3.2, -- secondes : la dalle refroidit
	Pool = { Size = 40, Seconds = 0.7 }, -- lumière étalée au sol et anneau qui s'ouvre
	Bursts = { Contact = 1, Sliver = 6, Spark = 22, Dust = 4 },
	Light = { Range = 34, Bright = 1.1, Seconds = 0.45 },
	Flash = 0.1, -- exposition ajoutée ; un seul éclat par attaque, pour ne pas gêner les joueurs sensibles
	FlashSeconds = 0.3,
}

-- Rayon
BossFx.Beam = {
	Grow = 0.12, -- secondes pour atteindre toute sa force
	Reach = 128, -- il sort de l'arène et se perd dans le vide
	Lights = { 16, 42, 68 }, -- distances le long du trait
	Light = { Range = 30, Bright = 0.8 },
	Furrows = 30, -- sillons laissés dans la dalle
	Furrow = { Wide = 9, Long = 46, Cool = 2.4 },
	Rates = { Spark = 160, Dust = 6 },
	Lash = { Count = 5, Every = 0.13, Reach = 13 }, -- arcs qui sautent du trait au sol
	Gather = { Count = 6, Reach = 34 }, -- arcs qui convergent vers le cœur pendant la charge
	Muzzle = { Size = 17, Bright = 1.4 },
}

-- Surchauffe : bouches de vapeur sur le corps (place, direction), et points entre lesquels le courant fuit
BossFx.Overheat = {
	Vents = {
		{ At = Vector3.new(24, 50, -56), Way = Vector3.new(0.75, 0.6, 0.35), Start = 0.55, Beat = 1.15 },
		{ At = Vector3.new(-24, 50, -56), Way = Vector3.new(-0.75, 0.6, 0.35), Start = 0.7, Beat = 1.35 },
		{ At = Vector3.new(50, 66, -72), Way = Vector3.new(0.35, 0.9, -0.1), Start = 0.6, Beat = 1.6 },
		{ At = Vector3.new(-50, 70, -72), Way = Vector3.new(-0.35, 0.9, -0.1), Start = 0.95, Beat = 1.45 },
	},
	JetRate = 20,
	JetShare = 0.55, -- part du battement où la bouche crache
	Leaks = {
		{ Vector3.new(-10, 42, -50), Vector3.new(12, 22, -50) },
		{ Vector3.new(14, 42, -50), Vector3.new(44, 46, -58) },
		{ Vector3.new(-14, 38, -50), Vector3.new(-46, 50, -58) },
		{ Vector3.new(-8, 44, -52), Vector3.new(6, 66, -54) },
		{ Vector3.new(6, 20, -48), Vector3.new(-16, 26, -50) },
	},
	Short = 40, -- étincelles par fuite au court-circuit
	DripRate = 46,
	WispRate = 4,
	Heart = { Range = 46, Bright = 2 },
}

-- L'épée dans les dalles
BossFx.Shock = {
	Bursts = { Spark = 70, Dust = 16, Contact = 2, Sliver = 14 },
	Pool = 74,
	Crawl = 9,
	Light = { Range = 50, Bright = 2.6, Seconds = 0.5 },
}

-- Coup reçu par le titan. `Slots` : coups affichés en même temps ; au-delà, le plus ancien est repris
BossFx.Hit = {
	Slots = 8,
	Bursts = { Star = 1, Spark = 9, Sliver = 2, Cog = 2, Shard = 2 },
	Light = { Range = 22, Bright = 1.6, Seconds = 0.14 },
}

-- La main qui s'abat et l'épée qui tranche. La zone orange au sol est dessinée par le combat, pas ici
BossFx.Claw = {
	Bursts = { Dust = 26, Spark = 54, Contact = 1, Sliver = 10, Shard = 10 },
	Pool = 62,
	Crawl = 6,
	Scar = { Size = 40, Seconds = 2.6 },
	Light = { Range = 46, Bright = 1.6, Seconds = 0.5 },
	Charge = 4, -- éclairs qui courent sur la main levée
	-- Coincée, elle force : un peu de vapeur, puis des étincelles quand elle se libère. Peu, pour ne pas cacher la zone suivante
	Pull = { Rate = 3, Spark = 26, Dust = 3 },
}
BossFx.Sword = {
	Points = 5, -- gerbes le long de la lame, du titan vers la pointe
	Sweep = 0.12, -- secondes pour aller d'un bout à l'autre
	Bursts = { Dust = 4, Spark = 18, Sliver = 4, Shard = 3 },
	Tip = { Contact = 2, Spark = 30 },
	Trail = 6, -- éclairs qui courent sur la lame levée
	Rip = { Bolts = 3, Seconds = 0.55, Apart = 5 }, -- la fente s'illumine dans la dalle
	Seam = { Width = 7, Seconds = 2.8 },
	Light = { Range = 44, Bright = 1.6, Seconds = 0.45 },
	Flash = { Power = 0.08, Seconds = 0.25 },
	Pull = { Rate = 2.5, Spark = 26, Dust = 3 },
}

-- Son entrée
BossFx.Arrive = {
	Staff = Vector3.new(2.8, 0, -10.8), -- où le sceptre frappe le sol
	Knock = { Spark = 34, Contact = 1, Sliver = 8, Dust = 6 },
	-- Du sceptre jusqu'au vide, derrière lui : jamais devant son visage
	Run = { To = { Vector3.new(-40, 0, -58), Vector3.new(0, 0, -64), Vector3.new(40, 0, -58) }, Seconds = 0.6 },
	Pool = 46,
	-- La lumière qui monte du vide, derrière l'arène
	Column = { From = Vector3.new(0, -140, -96), To = Vector3.new(0, 330, -96) },
	Power = { { 0, 0 }, { 0.25, 1.2 }, { 0.9, 0.8 }, { 2.2, 0.5 }, { 2.7, 0 } },
	Surges = { Vector3.new(-56, -16, -66), Vector3.new(0, -20, -58), Vector3.new(56, -16, -66) },
	SurgeRate = 13,
	SurgeSeconds = 1.9,
	Falls = { "Head", "ShoulderL", "ShoulderR", "HaloOut" }, -- la poussière qui tombe de lui pendant qu'il monte
	FallRate = 8,
	Grab = { At = Vector3.new(37, 0.5, -20), Bursts = { Dust = 22, Spark = 44, Contact = 1, Cog = 8, Shard = 8 } },
	Cab = Vector3.new(0, 86.2, -52), -- l'œil de verre, à la place d'origine de la tête
	Board = { Contact = 2, Spark = 60, Sliver = 10 },
	Star = 22,
	Roar = { Wave = 1, Spark = 90, Contact = 2 },
	Sky = Vector3.new(-44, 420, 10), -- d'où tombe la foudre sur l'épée
	Strike = { { 0, 1.3 }, { 0.1, 0.5 }, { 0.16, 1.1 }, { 0.4, 0.7 }, { 0.9, 0 } },
	Flash = { Power = 0.22, Seconds = 0.5 },
	Light = { Range = 50, Bright = 1.4 },
}

-- Sa fin
BossFx.Defeat = {
	-- Petites explosions sur le corps : seconde, place. La dernière se dissipe avant le plan sur l'horloge
	Chain = {
		{ 0.05, Vector3.new(26, 46, -52) },
		{ 0.35, Vector3.new(-36, 58, -56) },
		{ 0.65, Vector3.new(48, 66, -58) },
		{ 0.9, Vector3.new(-26, 16, -50) },
		{ 1.15, Vector3.new(34, 24, -52) },
		{ 1.4, Vector3.new(-54, 70, -58) },
	},
	ChainBursts = { Contact = 1, Puff = 5, Spark = 16, Cog = 4, Shard = 4 },
	Star = { Size = 30, Bright = 3 }, -- le cœur, pendant le silence
	Column = { From = Vector3.new(0, -70, -62), To = Vector3.new(0, 330, -70) },
	Power = { { 0, 0.5 }, { 0.06, 1.4 }, { 0.25, 1 }, { 1.1, 0.85 }, { 1.7, 0 } },
	Core = Vector3.new(0, 46, -62),
	Bursts = { Wave = 1, Fire = 26, BigCog = 16, BigShard = 20, Spark = 120 },
	Light = { Range = 60, Bright = 4 },
	Flash = { Power = 0.3, Seconds = 0.7 },
	Trails = { "Head", "HaloOut", "ShoulderL", "ShoulderR", "LowerL", "LowerR" },
	TrailRate = 9,
	TrailSeconds = 2.6,
	-- L'épée se plante
	Plant = { Spark = 90, Dust = 14, Contact = 2, Sliver = 12 },
	Crawl = 9,
	Pool = 80,
	Scar = 46,
	Smoking = 16, -- fumée derrière le professeur
	Gone = { Size = 120, Seconds = 0.45 }, -- l'étoile où il disparaît
	Ash = { Rate = 34, High = 62, Wide = 110 }, -- braises qui retombent sur l'arène
}

-- Feux d'artifice : les bouquets (seconde après `Fireworks`, place, couleur), puis l'année écrite en éclats dorés, de
-- part et d'autre de l'épée plantée
BossFx.Fireworks = {
	Rise = 0.55, -- secondes de montée de chaque fusée
	Low = -40,
	Bouquets = {
		{ 0, Vector3.new(-215, 250, -190), "Gold" },
		{ 0.18, Vector3.new(210, 262, -200), "Blue" },
		{ 0.45, Vector3.new(0, 330, -210), "Purple" },
		{ 1.05, Vector3.new(-110, 312, -200), "Blue" },
		{ 1.3, Vector3.new(118, 318, -200), "Gold" },
		{ 1.75, Vector3.new(-320, 195, -190), "Purple" },
		{ 2.05, Vector3.new(320, 200, -190), "Gold" },
		{ 2.6, Vector3.new(-40, 340, -210), "Gold" },
		{ 3, Vector3.new(190, 290, -200), "Purple" },
		{ 3.3, Vector3.new(-200, 296, -200), "Blue" },
	},
	Count = 90,
	Year = {
		Digits = { "2", "0", "2", "7" },
		Shapes = {
			["2"] = { "01110", "10001", "00001", "00110", "01000", "10000", "11111" },
			["0"] = { "01110", "10001", "10001", "10001", "10001", "10001", "01110" },
			["7"] = { "11111", "00001", "00010", "00010", "00100", "00100", "00100" },
		},
		Centre = Vector3.new(0, 104, -60),
		Step = 8, -- studs entre deux éclats
		Gap = 11, -- entre deux chiffres
		Middle = 100, -- entre 20 et 27 : la place de l'épée
		Size = 5.4,
		Time = 0.5, -- départ, en secondes après `Fireworks`
		Open = 0.5,
		Hold = 3,
		Fade = 0.9,
	},
}

return BossFx
