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

return BossFx
