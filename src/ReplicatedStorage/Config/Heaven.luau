--!strict
-- L'attaque des Ailes du Paradis (doc 07 §C1) : ce qui n'existe que pour cette lame. Les plans et le vol sont dans
-- Config/ThrowScenes, comme pour les autres ; ici, les ailes, la porte du ciel, les épées de lumière et les plumes,
-- jouées par ThrowScene/Heaven. Longueurs en studs. Module pur.

export type Row = {
	Count: number,
	From: number, -- première plume : part du bras, de l'épaule (0) au bout (1)
	Long: number, -- longueur de la plus longue, en parts de l'aile
	Wide: number, -- largeur, en parts de sa longueur
	Over: number, -- devant (positif) ou derrière les autres rangs, en parts de l'aile
	Gold: boolean?, -- plumes d'or, sans texture
}

local Heaven = {}

-- Dessinées par tools/vfx/heaven_scene.py, publiées le 16 déc. 2026
Heaven.Textures = {
	Glory = "rbxassetid://84031389102873",
	Rosette = "rbxassetid://112962052549304",
	Shaft = "rbxassetid://123151315177329",
	Clouds = "rbxassetid://124585370906004", -- 2 x 2 nuages
	Nova = "rbxassetid://95672935215696",
} :: { [string]: string }
Heaven.CloudCell = 512 -- pixels

-- Une aile : des plumes 3D (Assets/Effects/Heaven/Plume) rangées le long d'un bras, qui s'ouvrent en éventail. Points
-- du bras { vers l'extérieur, en haut }, en parts de l'aile ; angles en degrés (0 : vers l'extérieur, 90 : en haut)
Heaven.Wing = {
	Open = { { 0.03, 0.02 }, { 0.2, 0.27 }, { 0.43, 0.38 }, { 0.62, 0.43 } },
	Folded = { { 0.03, 0.02 }, { 0.1, 0.3 }, { 0.17, 0.42 }, { 0.22, 0.4 } },
	Fan = { -98, 50 }, -- angle des plumes ouvertes, de l'épaule au bout de l'aile
	Bend = 1.25, -- plus haut : le bas de l'éventail est plus serré
	Rest = { -100, -84 }, -- repliées
	Lag = 0.35, -- le bout s'ouvre après l'épaule
	Sweep = 16, -- les ailes partent un peu vers l'arrière (degrés)
	Beat = { Degrees = 7, PerSecond = 0.55 }, -- battement au repos
	Rows = {
		{ Count = 12, From = 0.1, Long = 0.52, Wide = 0.4, Over = -0.045 }, -- le dos de l'aile
		{ Count = 12, From = 0.1, Long = 0.7, Wide = 0.26, Over = -0.02, Gold = true },
		{ Count = 13, From = 0.1, Long = 0.64, Wide = 0.36, Over = 0 },
		{ Count = 10, From = 0.14, Long = 0.37, Wide = 0.46, Over = 0.03 },
		{ Count = 8, From = 0.18, Long = 0.2, Wide = 0.6, Over = 0.055 },
	} :: { Row },
	Gold = "#D9822B", -- les pointes dorées, et l'auréole
	Veil = { Color = "#FFF6E2", Clear = 0.5 }, -- ailes de lumière (la lame) : blanches même dans l'ombre
}

-- Les ailes du joueur : elles s'ouvrent avant l'élan, à demi repliées quand il se pose, grandes ouvertes à l'explosion
Heaven.Seraph = {
	Size = 7,
	At = { 0, 0.35, 0.55 }, -- depuis le torse
	Delay = 0.16, -- après le début du plan
	OpenSeconds = 0.6,
	Lift = 16, -- ouvertes, elles se relèvent (degrés)
	Landed = 0.35, -- ouverture quand il est posé
	Halo = { Radius = 1.35, At = { 0, 0.3, 0.75 }, Turns = 0.06 }, -- depuis la tête
	Glory = { Size = 30, Back = 5 },
	Light = { Color = "#FFE3A0", Brightness = 0.5, Range = 18 },
}

-- Le ciel s'ouvre au-dessus de l'animal. Tout grandit avec son échelle
Heaven.Gate = {
	Above = 25, -- au-dessus de la lame en attente
	OpenSeconds = 0.85,
	Rosettes = {
		{ Size = 78, Up = 0, Turns = 0.045 },
		{ Size = 40, Up = -5, Turns = -0.09 },
	},
	Glory = { Size = 150, Up = 8 },
	Clouds = { Count = 22, Radius = { 14, 50 }, Spread = 26, Size = { 30, 52 }, Rise = 14, Turns = 0.012 },
	Shafts = { Count = 9, Radius = 13, Foot = 17, Width = { 5, 12 }, Clear = 0.62, Behind = 16 }, -- Behind : reculés, la lame passe devant
	Center = 20, -- largeur du grand rai, au milieu
	-- Une mer de nuages sous la lame, percée au milieu : on n'y voit que l'animal. Le temps des plans du ciel
	Floor = { Count = 36, Up = 20, Hole = 24, Edge = 100, Size = { 40, 60 }, Rise = 5, Turns = 0.02 },
}

-- La lame devenue géante : ses ailes de lumière, son auréole
Heaven.Aegis = {
	Size = 5.4, -- longueur d'une aile, × la taille de la lame
	At = 1.3, -- où elles s'attachent, depuis la prise, vers la pointe
	Delay = 0.28,
	OpenSeconds = 0.75,
	Dive = { Open = 0.5, Lift = 62 }, -- en plongée elles se relèvent
	Light = { Color = "#FFF1D0", Brightness = 1.1, Range = 46 },
	SnapSeconds = 0.22, -- elles claquent, grandes ouvertes, à l'impact
	Halo = { Radius = 3.1, Turns = 0.07 },
	Far = { Size = 62, Up = 10, Glory = 130, Seconds = 0.5 }, -- vue de loin : une paire immense autour de la colonne de lumière
}

-- Huit lames comme elle, en couronne, qui tombent avec elle
Heaven.Choir = {
	Count = 8,
	Radius = 17,
	Scale = 2.1,
	Delay = 0.5,
	Each = 0.07,
	AppearSeconds = 0.22,
	DiveSeconds = 0.3,
	DiveEach = 0.03,
	Plant = 1.7, -- rayon où elles se plantent, en rayons de la scène…
	Arc = 200, -- …sur cet arc (degrés), derrière l'animal : rien entre lui et la caméra
	Depth = 0.3,
}

-- Plumes soufflées à chaque grand moment. Size : longueurs ; Speed : élan du départ ; Fall : studs par seconde
Heaven.Plumes = {
	Near = 9, -- plus près de la caméra (studs), une plume boucherait le plan : elle disparaît
	Count = 80,
	Size = { 0.7, 1.5 },
	Fall = { 1.6, 3.2 },
	Drag = 2.6,
	Sway = 1.1,
	Seconds = 3.2,
	Bursts = {
		Wings = { Count = 26, Radius = 2, Speed = { 5, 15 }, Size = 0.55 },
		Mark = { Count = 34, Radius = 12, Speed = { 4, 18 }, Size = 2.6 },
		Quake = { Count = 80, Radius = 7, Speed = { 18, 48 }, Size = 0.9 },
		Blast = { Count = 80, Radius = 4, Speed = { 22, 60 }, Size = 0.85 },
	} :: { [string]: { Count: number, Radius: number, Speed: { number }, Size: number } },
}

-- L'impact : la rosace s'imprime au sol, une étoile éclate
Heaven.Quake = {
	Rosette = { Radii = 5.2, Seconds = 0.35, Turns = 0.05, FadeSeconds = 0.5 }, -- Radii : largeur, en rayons de la scène
	Nova = { Size = 70, Blast = 1.5, Seconds = 0.6, Light = 1.6 },
}

return Heaven
