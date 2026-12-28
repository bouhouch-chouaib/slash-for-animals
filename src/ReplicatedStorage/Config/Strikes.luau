--!strict
-- Effets de combat (doc 07 §C1, doc 03 §4) : un seul style pour toutes les lames, le « jouet 3D ». Des formes
-- géométriques nettes, opaques, posées dans le monde, qui changent d'étape comme un dessin animé puis s'amincissent ;
-- rien ne fond, rien ne coule. Formes : tools/vfx/toon_meshes.py, rangées sous ReplicatedStorage/Assets/Vfx.
-- Règle Roblox : jamais de rouge, de goutte, d'éclaboussure ni de flaque au moment du coup (Tests/ThrowTest).
-- Un moment = une liste de couches ; les tailles sont en « portées » (la taille de l'animal à l'écran).

export type Range = { number } -- du début à la fin de la couche ; une seule valeur : fixe
export type Layer = {
	Kind: string, -- Flip, Pieces, Puffs, Twinkles, Orbit, Line, Flash
	At: number, -- secondes après le début du moment
	Seconds: number,
	Color: string?, -- clé de la palette
	Colors: { string }?, -- Pieces : à tour de rôle
	-- Flip : une forme animée
	Set: string?,
	Size: Range?,
	Place: string?, -- Face (vers la caméra), Ground (à plat au sol), Way (en travers du vol)
	Depth: number?, -- Face : derrière (+) ou devant (-) l'animal
	Roll: Range?, -- degrés
	Lean: number?, -- bascule du plan (degrés)
	Flat: number?, -- × l'épaisseur
	High: number?, -- plus haut que le point
	-- Pieces, Puffs, Twinkles
	Mesh: string?,
	Count: number?,
	Reach: Range?, -- distance parcourue
	Up: Range?, -- part vers le haut
	Hop: number?, -- bosse de la trajectoire
	Spin: number?, -- tours
	Stretch: number?, -- × la longueur
	Long: number?, -- Line : longueur
	Wide: number?,
	Angle: number?,
}
export type Stage = { Mesh: string, Until: number } -- jusqu'à cette part de la durée

local Strikes = {}

-- Étapes des formes animées. Peu d'images, tenues : c'est ce qui donne l'air dessiné
Strikes.Sets = {
	Arc = {
		{ Mesh = "Arc1", Until = 0.12 },
		{ Mesh = "Arc2", Until = 0.4 },
		{ Mesh = "Arc3", Until = 0.6 },
		{ Mesh = "Arc4", Until = 0.8 },
		{ Mesh = "Arc5", Until = 1 },
	},
	ArcCore = {
		{ Mesh = "ArcCore1", Until = 0.12 },
		{ Mesh = "ArcCore2", Until = 0.4 },
		{ Mesh = "ArcCore3", Until = 0.6 },
		{ Mesh = "ArcCore4", Until = 0.8 },
	},
	Star = {
		{ Mesh = "Star1", Until = 0.1 },
		{ Mesh = "Star2", Until = 0.38 },
		{ Mesh = "Star3", Until = 0.56 },
		{ Mesh = "Star4", Until = 0.8 },
		{ Mesh = "Star5", Until = 1 },
	},
	StarCore = {
		{ Mesh = "StarCore1", Until = 0.1 },
		{ Mesh = "StarCore2", Until = 0.36 },
	},
	Gather = { { Mesh = "Ring3", Until = 0.4 }, { Mesh = "Ring2", Until = 0.8 }, { Mesh = "Ring1", Until = 1 } },
	Flare = { { Mesh = "StarCore2", Until = 1 } },
	Ring = {
		{ Mesh = "Ring1", Until = 0.25 },
		{ Mesh = "Ring2", Until = 0.5 },
		{ Mesh = "Ring3", Until = 0.75 },
		{ Mesh = "Ring4", Until = 1 },
	},
} :: { [string]: { Stage } }

-- Durée des moments qui figent la scène (s). Pierce : la lame touche, cachée par l'étoile ; Blast : le trait et le
-- silence, juste avant que l'animal éclate
Strikes.Seconds = {
	Loose = 0.12,
	Pierce = 0.1,
	Blast = 0.13,
}
Strikes.PierceMore = 0.3 -- le plan du coup dure autant de plus : on voit l'étoile s'ouvrir

Strikes.Moments = {
	-- La lame quitte la main : un éclat et deux anneaux d'air
	Loose = {
		{ Kind = "Flip", Set = "Star", At = 0, Seconds = 0.26, Color = "A", Place = "Face", Size = { 0.35, 0.6 } },
		{
			Kind = "Flip",
			Set = "StarCore",
			At = 0,
			Seconds = 0.26,
			Color = "White",
			Place = "Face",
			Size = { 0.33, 0.5 },
			Depth = -0.12,
		},
		{
			Kind = "Flip",
			Set = "Ring",
			At = 0.02,
			Seconds = 0.34,
			Color = "White",
			Place = "Way",
			Size = { 0.15, 0.75 },
		},
	},
	-- La lame touche : l'étoile claque devant l'animal et le cache, s'ouvre, puis ses pointes s'envolent
	Pierce = {
		{
			Kind = "Flip",
			Set = "Flare",
			At = 0,
			Seconds = 0.07,
			Color = "Flare",
			Place = "Face",
			Size = { 2, 2.7 },
			Depth = -1.3,
			Roll = { 0, 14 },
		},
		{ Kind = "Flash", At = 0, Seconds = 0.26, Color = "White" },
		{
			Kind = "Flip",
			Set = "Star",
			At = 0,
			Seconds = 0.4,
			Color = "B",
			Place = "Face",
			Size = { 0.85, 1.25 },
			Depth = -0.75,
			Roll = { -14, 6 },
		},
		{
			Kind = "Flip",
			Set = "StarCore",
			At = 0,
			Seconds = 0.4,
			Color = "White",
			Place = "Face",
			Size = { 0.85, 1.1 },
			Depth = -0.95,
			Roll = { -14, 2 },
		},
		{
			Kind = "Flip",
			Set = "Arc",
			At = 0.05,
			Seconds = 0.38,
			Color = "A",
			Place = "Face",
			Size = { 1.15, 1.4 },
			Depth = -0.3,
			Roll = { -70, 48 },
			Lean = 28,
		},
		{
			Kind = "Flip",
			Set = "ArcCore",
			At = 0.05,
			Seconds = 0.38,
			Color = "White",
			Place = "Face",
			Size = { 1.16, 1.41 },
			Depth = -0.3,
			Roll = { -70, 48 },
			Lean = 28,
		},
		{
			Kind = "Flip",
			Set = "Ring",
			At = 0.03,
			Seconds = 0.42,
			Color = "White",
			Place = "Ground",
			Size = { 0.4, 1.7 },
			Flat = 0.8,
		},
		{
			Kind = "Twinkles",
			Mesh = "Twinkle",
			At = 0.12,
			Seconds = 0.5,
			Count = 6,
			Color = "White",
			Size = { 0.16, 0.34 },
			Reach = { 0.7, 1.5 },
		},
	},
	-- Il redevient tout blanc et l'air se resserre sur lui : on attend l'éclat
	Blast = {
		{ Kind = "Flash", At = 0, Seconds = 0.4, Color = "White" },
		{
			Kind = "Flip",
			Set = "Gather",
			At = 0,
			Seconds = 0.13,
			Color = "A",
			Place = "Ground",
			Size = { 1.9, 0.35 },
			Flat = 0.8,
		},
	},
	-- Il éclate : étoile, onde au sol, nuages en blocs et étincelles
	Pop = {
		{
			Kind = "Flip",
			Set = "Star",
			At = 0,
			Seconds = 0.44,
			Color = "B",
			Place = "Face",
			Size = { 1.25, 2 },
			Depth = -0.4,
			Roll = { 10, 24 },
		},
		{
			Kind = "Flip",
			Set = "StarCore",
			At = 0,
			Seconds = 0.44,
			Color = "White",
			Place = "Face",
			Size = { 1.25, 1.75 },
			Depth = -0.6,
			Roll = { 10, 20 },
		},
		{
			Kind = "Flip",
			Set = "Ring",
			At = 0.02,
			Seconds = 0.55,
			Color = "White",
			Place = "Ground",
			Size = { 0.6, 3.4 },
			Flat = 0.8,
		},
		{
			Kind = "Flip",
			Set = "Ring",
			At = 0.1,
			Seconds = 0.6,
			Color = "A",
			Place = "Ground",
			Size = { 0.4, 2.5 },
			Flat = 0.8,
		},
		{
			Kind = "Puffs",
			Mesh = "Puff",
			At = 0.04,
			Seconds = 1.05,
			Count = 9,
			Colors = { "White", "White", "Mist" },
			Size = { 0.7, 1.25 },
			Reach = { 0.5, 1.35 },
			Up = { 0, 0.8 },
		},
		{
			Kind = "Pieces",
			Mesh = "Shard",
			At = 0,
			Seconds = 0.42,
			Count = 10,
			Colors = { "White", "B" },
			Size = { 0.5, 0.95 },
			Reach = { 1.5, 2.9 },
			Up = { 0, 1 },
			Stretch = 1,
		},
		{
			Kind = "Twinkles",
			Mesh = "Twinkle",
			At = 0.2,
			Seconds = 0.75,
			Count = 11,
			Color = "White",
			Size = { 0.2, 0.46 },
			Reach = { 0.8, 2.3 },
		},
	},
	-- Il retombe sur le flanc : un anneau de poussière
	Thud = {
		{
			Kind = "Flip",
			Set = "Ring",
			At = 0,
			Seconds = 0.4,
			Color = "A",
			Place = "Ground",
			Size = { 0.5, 1.5 },
			Flat = 0.8,
		},
		{
			Kind = "Puffs",
			Mesh = "Puff",
			At = 0,
			Seconds = 0.5,
			Count = 7,
			Colors = { "White" },
			Size = { 0.25, 0.42 },
			Reach = { 0.6, 1.1 },
			Up = { 0, 0.25 },
		},
	},
	-- La lame géante s'abat (Ailes du Paradis) : la portée remplit l'écran (Strikes.Hits)
	Smite = {
		{ Kind = "Flash", At = 0, Seconds = 0.42, Color = "White" },
		{
			Kind = "Flip",
			Set = "Flare",
			At = 0,
			Seconds = 0.08,
			Color = "Flare",
			Place = "Face",
			Size = { 0.9, 1.3 },
			Depth = -0.6,
			Roll = { 0, 14 },
		},
		{
			Kind = "Flip",
			Set = "Star",
			At = 0,
			Seconds = 0.42,
			Color = "B",
			Place = "Face",
			Size = { 0.7, 1.05 },
			Depth = -0.4,
			Roll = { -12, 8 },
		},
		{
			Kind = "Flip",
			Set = "StarCore",
			At = 0,
			Seconds = 0.42,
			Color = "White",
			Place = "Face",
			Size = { 0.62, 0.85 },
			Depth = -0.5,
			Roll = { -12, 4 },
		},
		{
			Kind = "Flip",
			Set = "Ring",
			At = 0.02,
			Seconds = 0.4,
			Color = "White",
			Place = "Ground",
			Size = { 0.3, 1.7 },
			Flat = 0.8,
		},
		{
			Kind = "Flip",
			Set = "Ring",
			At = 0.09,
			Seconds = 0.33,
			Color = "A",
			Place = "Ground",
			Size = { 0.3, 1.2 },
			Flat = 0.8,
		},
		{
			Kind = "Pieces",
			Mesh = "Shard",
			At = 0,
			Seconds = 0.4,
			Count = 12,
			Colors = { "White", "B" },
			Size = { 0.3, 0.6 },
			Reach = { 1, 2 },
			Up = { -0.4, 1 },
			Stretch = 1,
		},
		{
			Kind = "Twinkles",
			Mesh = "Twinkle",
			At = 0.1,
			Seconds = 0.32,
			Count = 8,
			Color = "White",
			Size = { 0.12, 0.28 },
			Reach = { 0.5, 1.2 },
		},
	},
	-- L'apocalypse : deux étoiles l'une sur l'autre, deux croissants, tout l'écran
	Apex = {
		{ Kind = "Flash", At = 0, Seconds = 0.62, Color = "White" },
		{
			Kind = "Flip",
			Set = "Flare",
			At = 0,
			Seconds = 0.1,
			Color = "Flare",
			Place = "Face",
			Size = { 1.1, 1.7 },
			Depth = -0.7,
			Roll = { 0, 16 },
		},
		{
			Kind = "Flip",
			Set = "Star",
			At = 0.02,
			Seconds = 0.6,
			Color = "A",
			Place = "Face",
			Size = { 0.9, 1.35 },
			Depth = -0.3,
			Roll = { 20, 44 },
		},
		{
			Kind = "Flip",
			Set = "Star",
			At = 0.08,
			Seconds = 0.54,
			Color = "B",
			Place = "Face",
			Size = { 0.7, 1.05 },
			Depth = -0.4,
			Roll = { -16, 6 },
		},
		{
			Kind = "Flip",
			Set = "StarCore",
			At = 0.04,
			Seconds = 0.58,
			Color = "White",
			Place = "Face",
			Size = { 0.6, 0.9 },
			Depth = -0.5,
			Roll = { -16, 4 },
		},
		{
			Kind = "Flip",
			Set = "Arc",
			At = 0.06,
			Seconds = 0.5,
			Color = "A",
			Place = "Face",
			Size = { 1.1, 1.5 },
			Depth = -0.2,
			Roll = { -80, 50 },
			Lean = 24,
		},
		{
			Kind = "Flip",
			Set = "Arc",
			At = 0.14,
			Seconds = 0.46,
			Color = "White",
			Place = "Face",
			Size = { 0.9, 1.25 },
			Depth = -0.25,
			Roll = { 100, 230 },
			Lean = 24,
		},
		{
			Kind = "Flip",
			Set = "Ring",
			At = 0.04,
			Seconds = 0.55,
			Color = "White",
			Place = "Ground",
			Size = { 0.3, 1.25 },
			Flat = 0.8,
		},
		{
			Kind = "Flip",
			Set = "Ring",
			At = 0.14,
			Seconds = 0.46,
			Color = "A",
			Place = "Ground",
			Size = { 0.3, 0.95 },
			Flat = 0.8,
		},
		{
			Kind = "Pieces",
			Mesh = "Shard",
			At = 0.02,
			Seconds = 0.56,
			Count = 16,
			Colors = { "White", "B", "A" },
			Size = { 0.3, 0.6 },
			Reach = { 1, 2 },
			Up = { -0.4, 1 },
			Stretch = 1,
		},
		{
			Kind = "Twinkles",
			Mesh = "Twinkle",
			At = 0.16,
			Seconds = 0.46,
			Count = 10,
			Color = "White",
			Size = { 0.12, 0.28 },
			Reach = { 0.6, 1.5 },
		},
	},
	-- L'œuf éclate, aux couleurs de la rareté ou de la mutation
	Hatch = {
		{ Kind = "Flash", At = 0, Seconds = 0.24, Color = "White" },
		{
			Kind = "Flip",
			Set = "Star",
			At = 0,
			Seconds = 0.24,
			Color = "B",
			Place = "Face",
			Size = { 0.5, 0.95 },
			Depth = -0.4,
			Roll = { -10, 10 },
		},
		{
			Kind = "Flip",
			Set = "StarCore",
			At = 0,
			Seconds = 0.24,
			Color = "White",
			Place = "Face",
			Size = { 0.42, 0.75 },
			Depth = -0.5,
			Roll = { -10, 6 },
		},
		{
			Kind = "Flip",
			Set = "Ring",
			At = 0,
			Seconds = 0.24,
			Color = "A",
			Place = "Face",
			Size = { 0.5, 1.2 },
			Depth = -0.2,
		},
		{
			Kind = "Pieces",
			Mesh = "Shard",
			At = 0,
			Seconds = 0.24,
			Count = 12,
			Colors = { "White", "A", "B" },
			Size = { 0.3, 0.6 },
			Reach = { 1, 2 },
			Up = { -0.4, 1 },
			Stretch = 1,
		},
	},
	-- Sonné : de petites étoiles tournent au-dessus de lui jusqu'à la suite. Il n'est pas blessé, il est étourdi
	Dizzy = {
		{
			Kind = "Orbit",
			Mesh = "Twinkle",
			At = 0.05,
			Seconds = 1,
			Count = 5,
			Color = "Star",
			Size = { 0.42 },
			Reach = { 0.62 },
			High = 0.8,
			Spin = 1.5,
		},
	},
	-- La lame se plante : trois bouffées et un anneau, au ras du sol
	Plant = {
		{
			Kind = "Flip",
			Set = "Ring",
			At = 0,
			Seconds = 0.36,
			Color = "White",
			Place = "Ground",
			Size = { 0.2, 0.95 },
			Flat = 0.8,
		},
		{
			Kind = "Puffs",
			Mesh = "Puff",
			At = 0,
			Seconds = 0.5,
			Count = 5,
			Colors = { "White" },
			Size = { 0.2, 0.36 },
			Reach = { 0.3, 0.6 },
			Up = { 0, 0.3 },
		},
	},
} :: { [string]: { Layer } }

-- L'air autour de la lame en vol : une coiffe en hélice, des traits qui défilent, un anneau de temps en temps
Strikes.Flight = {
	-- × la longueur de la lame ; tours par seconde
	Drill = { Size = 1.7, Long = 1.9, Turns = 3.2, Color = "White" },
	-- Croissants qui tournent autour d'elle, en travers du vol. Back : en arrière de la pointe
	Halos = {
		{ Mesh = "Arc3", Size = 1.15, Turns = 3.4, Back = 0.35, Color = "A" },
		{ Mesh = "Arc3", Size = 0.9, Turns = -2.6, Back = 0.75, Color = "White" },
		{ Mesh = "Arc4", Size = 1.45, Turns = 2.2, Back = 0.9, Color = "White" },
	},
	Wake = { Long = 30, Wide = 1.5, Behind = 1.1, GrowSeconds = 0.16 }, -- ruban blanc (studs) ; Behind : × la longueur de la lame
	Streaks = { Every = 0.018, Seconds = 0.2, Out = { 1.6, 5.5 }, Long = { 5, 11 }, Wide = 1.1, Speed = 70 }, -- studs
	Rings = { Every = 0.12, Seconds = 0.32, Size = { 0.7, 2.6 } },
}

-- L'animal touché part en l'air, fait un tour sur lui-même et retombe sur le flanc (Finish.Toss). Up : × sa hauteur
-- Lie, Face : couché sur le flanc, museau vers la caméra (degrés). Stay, Leave : la lame reste plantée, puis repart avant
-- la fin du plan (s). Tremble : vitesse, × sa hauteur
Strikes.Toss = {
	Up = 0.6,
	Seconds = 0.56,
	Turns = 1,
	Back = 0.35,
	Bounce = 0.16,
	BounceSeconds = 0.2,
	Lie = 84,
	Sink = 0.12,
	Face = 32,
	Stay = 0.12,
	Leave = 0.42,
	Tremble = { 95, 0.05 },
}

-- Le Neon de Roblox éclaircit, surtout les teintes pâles : White, part gardée d'un blanc ; Full, d'une couleur pure
Strikes.Glow = { White = 0.64, Full = 0.86, Flame = 0.62 }

-- L'animal qui blanchit garde un peu de son volume
Strikes.FlashSheer = 0.14
-- Formes face à la caméra. Near : part de la distance dont elles avancent au plus ; Fill : hauteurs d'écran au plus
Strikes.Room = { Near = 0.35, Fill = 0.85 }

-- Teintes communes à toutes les lames
Strikes.Common = { White = "#FFFFFF", Mist = "#DCE8F7", Star = "#FFCB38", Flare = "#FFFFFF" } :: { [string]: string }

-- Images d'impact (ThrowScene/Impact) : moment joué, part de la demi-hauteur de l'écran que la portée remplit, et
-- coup de zoom du champ au départ
Strikes.Hits = {
	Loose = { Play = "Loose", Fill = 0.9, Zoom = 0.96 },
	Smite = { Play = "Smite", Fill = 0.85, Zoom = 0.9 },
	Apex = { Play = "Apex", Fill = 0.9, Zoom = 0.86 },
	Blast = { Play = "Hatch", Fill = 0.8, Zoom = 0.94 },
} :: { [string]: { Play: string, Fill: number, Zoom: number } }

-- Petits effets qui vivent seuls (CinematicController/Toon/Loose) : tout le jeu s'en sert
Strikes.Loose = {
	Limit = 260, -- au-delà, on n'en ajoute plus : la scène est déjà pleine
	Sparks = {
		Share = 0.45, -- part des anciens cubes
		Least = 4,
		Most = 14,
		Reach = { 2.5, 12 }, -- studs : fixe, puis × la taille
		Star = 3.2, -- × la taille
		Streak = 3.6,
		Up = { -0.1, 1.2 },
		Seconds = 0.5,
		Light = 0.75,
	},
	Clouds = { Share = 0.45, Least = 4, Most = 11, Size = 0.62, Drift = 0.16, Seconds = 0.7 },
	Star = { From = 0.45, Core = 0.72, Turn = 0.35 },
	Slash = { From = -95, To = 40, Off = 0.8, Lean = 18 }, -- degrés tournés, puis part du rayon jusqu'au centre
	WaveFlat = 0.8, -- épaisseur d'une onde
	EmberLeave = 0.5, -- le cercle de braise s'effile en autant (s)
	Flames = {
		Rate = 11, -- dessins par seconde
		Seconds = 0.95,
		Count = 8,
		Out = { 0.14, 0.4 }, -- × la largeur
		Tall = { 0.2, 0.36 },
		Heart = 0.62,
		Light = "#FFC23D",
		Bright = 1.4,
		Tint = "#FFF3DC", -- posée sur ses teintes : sinon le néon les brûle en blanc
		Smoke = "#FFF1D6",
	},
	Line = { Draw = 0.07, Wide = { 0.42, 0.2 } },
}

-- Ce que Shapes.clean refuse : une teinte dans le rouge ou le rose (0 à 1), et assez vive
Strikes.Red = { From = 0.9, To = 0.055, Rich = 0.42, Gold = 0.12, Value = 0.95 }

return Strikes
