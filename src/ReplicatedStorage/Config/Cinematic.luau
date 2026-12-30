--!strict
-- Cinématique de capture (doc 07 §C1 et §C2, doc 04 §5) : durées et mesures du spectacle joué par
-- CinematicController. Rien ici ne change le résultat, que le serveur a déjà décidé.
-- Les paliers sont PROVISOIRES (set Light, formes en blocs) jusqu'aux étapes 9 bis et 10.
-- Tailles d'UI en px de la maquette 1920×1080 ; temps en secondes.

export type Hit = {
	At: number, -- moment où l'attaquant traverse l'animal, depuis le début du palier
	Angle: number, -- d'où il arrive, en degrés autour de l'animal (0 = droite de l'écran, 180 = gauche)
	Pitch: number?, -- et en degrés au-dessus de l'horizontale (90 = du dessus)
	Heavy: boolean?, -- coup appuyé : secousse et son plus forts
	Hold: number?, -- arrêt sur image au moment du contact
	Seconds: number?, -- durée de la traversée (sinon Attack.DashSeconds)
}

export type Tier = {
	Seconds: number, -- durée du palier, avant le coup final
	Hits: { Hit },
	Orbit: number?, -- la caméra fait cette part de tour autour de l'animal pendant le palier
	Ghosts: boolean?, -- images rémanentes du joueur à chaque coup
	SplitAt: number?, -- l'écran se fend en deux (palier 4)
	Rays: boolean?, -- fond de rayons à la couleur de la lame (palier 4)
	Silence: number?, -- tout s'arrête juste avant le coup final (palier 4)
}

local Cinematic = {}

-- Tout ce qui entoure l'animal (caméra, coups, œuf, éclats) grandit avec lui, mais moins vite : un grand
-- animal prend plus de place à l'écran
Cinematic.Scale = { Height = 3, Power = 0.7 }

function Cinematic.scaleFor(height: number): number
	return math.max(1, height / Cinematic.Scale.Height) ^ Cinematic.Scale.Power
end

-- Bandes cinéma : part de la hauteur de l'écran, en haut et en bas
Cinematic.Bars = { Height = 0.12, Seconds = 0.25 }

-- Bouton PASSER, dans la bande noire du bas, à droite. Pendant le tutoriel il arrive un peu après (s) : le joueur voit
-- commencer le spectacle, mais celui qui n'en veut pas n'attend plus la fin (23 déc., un joueur sur sept partait là)
Cinematic.Skip = { Width = 150, Height = 44, Margin = 28, TextSize = 24, TutorialAfter = 3, Phone = 1.6 }

-- Ce que dit un personnage, au milieu de la bande du bas ; un texte trop long rétrécit jusqu'à Least
Cinematic.Line = { Width = 1150, TextSize = 56, Least = 30 }

-- Tirage de la chance (doc 07 §C1) : une machine à chance avec un rouleau par dé de la lame
-- (Config/Blades.Dice), dont les chiffres sont les faces de ce type de dé (Config/Rolls.DiceFaces).
-- À chaque arrêt, le chiffre bondit hors de son rouleau et multiplie le total. Une meilleure lame a donc
-- plus de rouleaux, de plus gros chiffres dessus, et plus de multiplications.
-- Mesures en pixels sur un écran de référence de 1920 × 1080, comptées depuis le centre.
Cinematic.Reels = {
	Atlas = "rbxassetid://133352557851585", -- tools/vfx/reel_machine.py, reel_atlas.py
	Digits = "rbxassetid://126519303048341",
	-- Rectangles dans l'atlas : x, y, largeur, hauteur (deux pixels d'image pour un pixel du jeu)
	Pieces = {
		Crown = { 0, 0, 780, 400 },
		Token = { 782, 0, 240, 240 },
		Gem = { 782, 244, 72, 72 },
		Left = { 0, 404, 210, 618 },
		Module = { 212, 404, 300, 618 },
		Right = { 514, 404, 210, 618 },
		Glass = { 726, 450, 250, 352 },
	} :: { [string]: { number } },
	DigitCell = { 160, 216, 4 }, -- largeur, hauteur, espace ; une colonne par chiffre ; nets, filés, très filés
	Spark = {
		Star = { 0, 664, 256, 256 },
		Halo = { 256, 664, 256, 256 },
		Ring = { 512, 664, 256, 256 },
		Streak = { 768, 664, 256, 256 },
	},

	-- Rythme : complet en Sniper, rapide en Lancer (pendant l'élan)
	Full = {
		Drop = 0.3, -- la machine tombe et s'écrase
		First = 0.95, -- le premier rouleau s'arrête
		Stagger = 0.46, -- puis un tous les…
		Span = 2.7, -- …ou moins, pour que tous s'arrêtent dans ce temps
		Suspense = 0.4, -- le dernier se fait attendre
		Token = 0.5, -- le jeton « x2 » d'un lancer EXCEPTIONNEL, après le dernier
		Total = 0.5, -- le total se jette au centre, après la dernière multiplication
		Hold = 0.85, -- il y reste
		Leave = 0.32, -- puis il est tranché en deux
	},
	Quick = {
		Drop = 0.2,
		First = 0.6,
		Stagger = 0.3,
		Span = 1.5,
		Suspense = 0.1,
		Token = 0.34,
		Total = 0.4,
		Hold = 0.55,
		Leave = 0.25, -- il remonte en haut de l'écran et y reste
	},
	Speed = 19, -- chiffres par seconde à pleine vitesse
	Slow = 0.3, -- freinage avant l'arrêt (plus long sur le dernier : Suspense en plus)
	Recoil = { Seconds = 0.14, Cells = 0.35 }, -- les rouleaux reculent avant de partir
	Bounce = { Cells = 0.2, Decay = 10, Rate = 26 }, -- à l'arrêt, la bande dépasse puis revient
	Drum = { Width = 116, Height = 166, Radius = 108, Step = 1, Digit = 1.0 }, -- Step : angle entre deux chiffres
	Dim = { Full = 0.38, Quick = 0.82 }, -- transparence du voile derrière la machine

	Cap = { Width = 105, Height = 309 }, -- bout de la machine ; tout le reste s'y rapporte
	ModuleWidth = 150,
	WindowY = 130, -- centre des fenêtres, depuis le haut du corps
	GemY = 248,
	GemSize = 36,
	Crown = { Width = 390, Height = 200, Overlap = 31, ScreenY = 0.715, ScreenWidth = 296, ScreenHeight = 58 },
	MachineY = 205,
	TokenSize = 150,
	EquationSize = 54,
	EquationMax = 4, -- chiffres écrits sur l'écran de la machine

	-- Le total, au-dessus de la machine
	Number = {
		Y = -285,
		Size = 1.75, -- × 100 px au départ
		Grow = 0.11, -- de plus à chaque fois que le total double
		Max = 2.7,
		FinalY = -20, -- au centre, à la fin
		Final = 3.6,
		Title = 1.05, -- « CHANCE » au-dessus
		TitleUp = 265,
	},
	-- Le chiffre tiré bondit hors du rouleau et percute le total
	Leap = { Seconds = 0.24, Peak = 1.75, Side = 170, Ghosts = 4 },
	Hit = { Dud = 0.3, Punch = 0.6, Shake = 5, ShakeMore = 2.2, Count = 0.16, Sparks = 9, SparkSeconds = 0.55 },
	Rush = { Seconds = 0.3, From = 0.15, Size = 1.6 }, -- lignes de vitesse sur les bords de l'écran
	HitSounds = { "luck_hit", "luck_hit_2", "luck_hit_3" }, -- un par palier (Stages), le dernier ensuite
	FinalSparks = 26,
	-- Un nouveau palier à chaque total atteint : chiffre (deux couleurs : dégradé), éclat, fond
	Stages = {
		{ At = 1, Text = { "#FFF8EC" }, A = "#2E9BFF", B = "#FFF8EC", Ink = "#12204A" },
		{ At = 4, Text = { "#FFF1A8", "#FFD23F" }, A = "#2FBF5A", B = "#FFD23F", Ink = "#0E2B1C" },
		{ At = 10, Text = { "#FFF6C8", "#FFB300" }, A = "#FF9500", B = "#FFE45C", Ink = "#2A1407" },
		{ At = 40, Text = { "#FFFFFF", "#FF8AE0" }, A = "#7A2BFF", B = "#5BC8FF", Ink = "#12072E" },
		{
			At = 100,
			Text = { "#FFB02E", "#FFE14D", "#4CE05A", "#2E9BFF", "#A24BFF", "#E08AFF" },
			A = "#B45BFF",
			B = "#35C8FF",
			Ink = "#1E1250",
		},
	} :: { { At: number, Text: { string }, A: string, B: string, Ink: string } },
	Dock = { Y = 0.07, Size = 1 }, -- Lancer : sa place en haut de l'écran
	-- Couleurs des rouleaux selon le type de dé (palette doc 03 §2) : fond, texte (boutique), chiffres,
	-- lampe et chiffre qui bondit, bas du fond
	Colors = {
		Normal = { Fill = "#FFF8EC", Text = "#0B0E1A", Digit = "#FF8A1F", Jump = "#FF8A1F", Low = "#F3D9B4" },
		Gold = { Fill = "#FFD23F", Text = "#0B0E1A", Digit = "#FFF8EC", Jump = "#FFD23F", Low = "#FF9A1F" },
		Rainbow = { Fill = "#FF7BD5", Text = "#FFF8EC", Digit = "#FFFFFF", Jump = "#FF7BD5", Low = "#8A4BFF" },
		Void = { Fill = "#2A2D3A", Text = "#A24BFF", Digit = "#C38BFF", Jump = "#C38BFF", Low = "#12082E" },
		Glitch = { Fill = "#5B2BFF", Text = "#3BE36B", Digit = "#5CFF8A", Jump = "#5CFF8A", Low = "#12105A" },
	} :: { [string]: { Fill: string, Text: string, Digit: string, Jump: string, Low: string } },
}

export type ReelTimes = {
	DropAt: number, -- la machine touche le sol
	SpinAt: number,
	StopAt: { number }, -- arrêt de chaque rouleau
	HitAt: { number }, -- chaque multiplication (le jeton « x2 » en dernier)
	TokenAt: number?,
	TotalAt: number, -- le total se jette au centre
	LeaveAt: number,
	EndAt: number, -- fin du tirage : l'attaque (ou le lancer) commence
}

-- Les moments du tirage, pour ce nombre de dés
function Cinematic.reels(count: number, exceptional: boolean, quick: boolean): ReelTimes
	local pace = if quick then Cinematic.Reels.Quick else Cinematic.Reels.Full
	local leap = Cinematic.Reels.Leap.Seconds
	local stagger = if count > 1 then math.min(pace.Stagger, pace.Span / (count - 1)) else 0
	local stopAt, hitAt = table.create(count), table.create(count + 1)
	for index = 1, count do
		stopAt[index] = pace.First + (index - 1) * stagger + (if index == count and count > 1 then pace.Suspense else 0)
		hitAt[index] = stopAt[index] + leap
	end
	local tokenAt = if exceptional then stopAt[count] + pace.Token else nil
	if tokenAt then
		table.insert(hitAt, tokenAt + leap)
	end
	local totalAt = hitAt[#hitAt] + pace.Total
	return {
		DropAt = pace.Drop,
		SpinAt = pace.Drop + 0.05,
		StopAt = stopAt,
		HitAt = hitAt,
		TokenAt = tokenAt,
		TotalAt = totalAt,
		LeaveAt = totalAt + pace.Hold,
		EndAt = totalAt + pace.Hold + pace.Leave,
	}
end

-- Attaque : l'attaquant (la lame en Lancer, le joueur en Sniper) traverse l'animal à chaque coup
Cinematic.Attack = {
	-- Caméra de l'attaque, par rapport à l'animal : de côté, au-dessus, en arrière
	-- (× la taille de l'animal au-delà de 3 studs de haut) ; WallMargin : distance aux falaises
	Camera = { Side = 5, Height = 3, Back = 11, TweenSeconds = 0.3, WallMargin = 3 }, -- WallMargin : aussi avec la falaise du hub
	Reach = 7, -- un coup part de cette distance de l'animal et finit à la même, de l'autre côté
	DashSeconds = 0.16,
	BladeSpin = 4, -- tours par seconde de la lame lancée
	ArcSeconds = 0.28, -- durée de l'arc de slash
	ArcLength = 9, -- longueur de l'arc (studs), × la taille de l'animal
	FlinchSeconds = 0.22, -- l'animal encaisse : il recule, penche, puis revient
	FlinchLean = 14, -- degrés
	SparkCount = 6,
	Shake = { Hit = 0.25, Heavy = 0.6, Finisher = 1.1, Seconds = 0.25, Frequency = 22 }, -- studs
	HoldFov = 4, -- pendant un arrêt sur image, le champ se resserre d'autant
	Ghost = { Seconds = 0.5, Transparency = 0.45 },
	Split = { DrawSeconds = 0.2, StaySeconds = 0.5, OpenSeconds = 0.45, Thickness = 14, Gap = 26, Rotation = -18 },
	Rays = { Count = 14, Seconds = 9, Transparency = 0.72 }, -- un tour en `Seconds`
}

Cinematic.Tiers = {
	-- 1. Coup : un seul coup du set
	{
		Seconds = 1,
		Hits = { { At = 0.55, Angle = 15, Pitch = 25 } },
	},
	-- 2. Combo : gauche, droite, puis du haut avec arrêt sur image
	{
		Seconds = 2,
		Hits = {
			{ At = 0.5, Angle = 170, Pitch = 10 },
			{ At = 0.95, Angle = 10, Pitch = 20 },
			{ At = 1.45, Angle = 80, Pitch = 65, Heavy = true, Hold = 0.3 },
		},
	},
	-- 3. Technique : une rafale pendant que la caméra tourne
	{
		Seconds = 2.3,
		Orbit = 1,
		Ghosts = true,
		Hits = {
			{ At = 0.45, Angle = 170, Pitch = 15 },
			{ At = 0.75, Angle = 60, Pitch = 30 },
			{ At = 1.05, Angle = 290, Pitch = 10 },
			{ At = 1.35, Angle = 130, Pitch = 45 },
			{ At = 1.65, Angle = 20, Pitch = 20 },
			{ At = 2, Angle = 90, Pitch = 70, Heavy = true, Hold = 0.2 },
		},
	},
	-- 4. Ultime : approche au ralenti, l'écran se fend, version longue, silence avant le coup final
	{
		Seconds = 3.9,
		SplitAt = 0.45,
		Rays = true,
		Orbit = 1,
		Ghosts = true,
		Silence = 0.3,
		Hits = {
			{ At = 0.75, Angle = 0, Pitch = 10, Seconds = 1.1, Heavy = true },
			{ At = 1.6, Angle = 170, Pitch = 15 },
			{ At = 1.85, Angle = 50, Pitch = 35 },
			{ At = 2.1, Angle = 280, Pitch = 10 },
			{ At = 2.35, Angle = 120, Pitch = 50 },
			{ At = 2.6, Angle = 220, Pitch = 20 },
			{ At = 2.85, Angle = 330, Pitch = 40 },
			{ At = 3.1, Angle = 90, Pitch = 60 },
			{ At = 3.35, Angle = 190, Pitch = 25, Heavy = true },
		},
	},
	-- 5. Les plus grandes lames : Config/Apex joue sa scène. Cette version-ci ne sert que si le joueur n'a pas de lame
	-- en main
	{
		Seconds = 4.4,
		SplitAt = 0.45,
		Rays = true,
		Orbit = 1.5,
		Ghosts = true,
		Silence = 0.3,
		Hits = {
			{ At = 0.75, Angle = 0, Pitch = 10, Seconds = 1.1, Heavy = true },
			{ At = 1.6, Angle = 170, Pitch = 15 },
			{ At = 1.85, Angle = 50, Pitch = 35 },
			{ At = 2.1, Angle = 280, Pitch = 10 },
			{ At = 2.35, Angle = 120, Pitch = 50 },
			{ At = 2.6, Angle = 220, Pitch = 20 },
			{ At = 2.85, Angle = 330, Pitch = 40 },
			{ At = 3.1, Angle = 90, Pitch = 60 },
			{ At = 3.35, Angle = 200, Pitch = 30 },
			{ At = 3.6, Angle = 20, Pitch = 20 },
			{ At = 3.85, Angle = 190, Pitch = 25, Heavy = true },
		},
	},
} :: { Tier }

-- Coup final, après le palier : arrêt sur image, entaille en travers de l'écran, éclatement
Cinematic.Finisher = {
	Lead = 0.25, -- du début du coup final au contact
	Angle = 35,
	Pitch = 40,
	Freeze = 0.4, -- arrêt sur image au contact
	FovDrop = 10,
	FovSeconds = 0.12,
	Slash = { Seconds = 0.14, StaySeconds = 0.45, FadeSeconds = 0.3, Thickness = 46, Rotation = -32 },
	WhiteSeconds = 0.1, -- l'animal devient blanc…
	Voxels = { Min = 40, Max = 60, Seconds = 1, Speed = 30, Size = 0.22 }, -- …puis éclate
}

-- Suite commune après le coup final (doc 07 §C2, refaite le 14 déc.) : l'animal est projeté en l'air, retombe
-- mort, part en fumée de gros cubes ; l'œuf en sort, se secoue et grandit jusqu'à sa taille, puis éclot. La fiche
-- montre l'animal chez lui, dans la nature (Config/Nature).

-- Mort de l'animal : il retombe en tournant sur lui-même, rebondit et reste sur le dos
Cinematic.Death = {
	FallSeconds = 0.5,
	Height = 1.5, -- d'où il retombe, en part de sa hauteur
	Turns = 1, -- tours en l'air ; il finit sur le dos
	Bounce = { Height = 0.18, Seconds = 0.22 }, -- petit rebond (part de sa hauteur)
	LieSeconds = 0.45, -- de son arrivée au sol à la fumée, rebond compris
	DustCount = 8,
	DustColor = "#FFF8EC",
	Camera = { Side = 1, Height = 1.5, Back = 6, Look = 0.45 }, -- assez loin pour le voir tomber et voir la fumée entière
}

-- Fumée : des nuages en blocs (Toon, forme Puff) qui jaillissent en tournant, puis rapetissent (ils ne s'effacent pas)
Cinematic.Smoke = {
	Count = 26,
	Seconds = 0.95,
	Size = { 0.32, 0.6 }, -- largeur, en part de la hauteur de l'animal…
	Grow = 1.15, -- …puis × Grow
	Spread = 1.05, -- ils s'écartent d'autant (part de la hauteur)
	Rise = 0.75,
	OutShare = 0.35, -- part du temps où ils s'ouvrent ; ensuite ils montent doucement et rapetissent
	Spin = 0.7, -- tours, au plus (radians) : peu : de la fumée, pas des débris
	Colors = { "#FFFFFF", "#F1F3F8", "#D9DEE8", "#C3CAD8" },
}

-- Mutation, seulement s'il y en a une : dès que l'animal sort de l'œuf, son nom en grand et sa cote,
-- puis la fiche de révélation
Cinematic.Mutation = {
	Delay = 0.1, -- après l'apparition de l'animal dans la nature
	Seconds = 1.4, -- puis la fiche
	NameSize = 110,
	NameY = 0.24,
	OddsSize = 44, -- première cote, sous le nom de la mutation
	OddsY = 0.335,
	SparkCount = 14,
	RainbowSeconds = 0.12, -- Arc-en-ciel : les teintes glissent d'un bloc au suivant
}

-- Œuf : il jaillit de la fumée, à la place de l'animal. Avant chaque cran il GONFLE en tremblant (le joueur
-- apprend que « il gonfle » veut dire « ça va monter »), puis il saute à la taille suivante. La dernière fois, il
-- gonfle et retombe pour rien : c'est la taille d'éclosion. Trois craquements de plus en plus rapprochés, un
-- silence, une image d'impact, et il explose
Cinematic.Egg = {
	Delay = 0.16, -- après le début de la fumée
	Height = 2.3, -- studs, × l'échelle de l'animal
	PopSeconds = 0.6, -- il jaillit de la fumée, jusqu'à ce qu'il soit posé
	JumpHeight = 2.4, -- hauteur du saut (studs, × l'échelle)
	RiseFrom = 0.3, -- il part de cette part de la hauteur de l'animal, au milieu de la fumée
	Spins = 1, -- tours sur lui-même pendant le saut
	Bounce = { At = 0.72, Height = 0.18 }, -- petit rebond à l'arrivée : part du saut, part de sa hauteur
	Outline = "#0B0E1A", -- contour noir autour de l'œuf, du début à l'explosion

	FirstStepAt = 1.25, -- premier cran (ou le faux espoir), après l'apparition de l'œuf
	StepSeconds = { 1.3, 1.15, 1, 0.95, 0.9 }, -- d'un cran au suivant : ça s'accélère
	Tense = { Seconds = 0.45, Scale = 1.13, ShakeAngle = 3.5, Frequency = 13 }, -- il gonfle en tremblant avant le cran
	FalseAfter = 1.35, -- du dernier cran au moment où il retombe pour rien
	Relax = { Scale = 0.94, Seconds = 0.16, BackSeconds = 0.22 }, -- il se dégonfle, puis reprend sa taille
	LastAfter = 0.5, -- du faux espoir au premier des derniers craquements
	LastGaps = { 0.36, 0.26 }, -- puis entre ces craquements
	HushAfter = 0.2, -- du dernier craquement au silence
	HushSeconds = 0.16, -- plus un bruit, plus un mouvement
	ImpactSeconds = 0.24, -- (Impacts.Seconds.Blast) image d'impact, juste avant l'explosion

	-- À chaque cran l'œuf prend VRAIMENT la taille de l'animal (Config/Rolls.Sizes) ; la caméra recule de
	-- factor ^ CameraPower : il prend quand même plus de place à l'écran
	CameraPower = 0.5,
	CameraRoom = 1.5, -- …mais jamais moins que factor / CameraRoom : un œuf de 50 studs tient encore dans l'image
	-- Coup de zoom (le champ se resserre d'un coup, puis revient) ; l'œuf gonfle au-delà de sa nouvelle taille,
	-- puis s'y pose ; l'écran se teinte un instant de la couleur de la taille
	Punch = { Fov = 0.7, Scale = 1.2, InSeconds = 0.08, OutSeconds = 0.45 },
	SizeTint = { Transparency = 0.6, Seconds = 0.3 },
	Wobble = { Angle = 3, Frequency = 0.7 }, -- balancement le reste du temps (degrés, allers-retours par seconde)
	RankPitch = 0.08, -- le son du cran monte d'autant à chaque fois
	CountSeconds = 0.35, -- la cote défile jusqu'à sa nouvelle valeur
	ShakeSeconds = 0.44, -- tremblement d'un cran
	ShakeAngles = { 5, 7, 9, 11, 13, 15 }, -- de plus en plus fort à chaque cran (degrés)
	LastShakeAngles = { 9, 13, 18 }, -- et pour les trois derniers craquements
	LastShakeSeconds = 0.24,
	LastFov = { 0.93, 0.86, 0.78 }, -- le champ se resserre à chacun
	ShakeFrequency = 8, -- allers-retours par seconde

	-- Éclats de la coquille (œufs en briques, tools/stud/egg_kit.py) : un par cran, le reste aux trois derniers
	-- craquements. Par les trous sort la lumière, à la couleur de la mutation au tout dernier
	Shards = { Count = 9, Speed = 13, Seconds = 1.1, Cubes = 5, CubeSize = 0.16 },
	Light = {
		Color = "#FFE9A8",
		CoreSize = 0.66, -- boule de lumière dans la coquille, en part de sa hauteur
		Beam = { Length = 1.5, Width = { 0.16, 0.85 }, Transparency = 0.45 }, -- en parts de la hauteur de l'œuf
		Brightness = 2.2,
		Range = 3.5, -- × la hauteur de l'œuf
	},
	CrackLevels = 3, -- fissures dessinées sur les œufs d'avant les briques (Config/Provisional.Egg)

	-- Explosion : un instant pour la voir, puis le blanc couvre l'écran et la scène change (Config/Nature)
	BurstSeconds = 0.22,
	BurstFlash = 0.35, -- transparence du premier éclat
	Leap = { From = 0.3, Toward = 0.45, Pitch = -25 }, -- l'animal bondit : taille au départ, part du chemin vers la caméra
	WhiteSeconds = 0.45,
	SparkCount = 6,
	-- Raretés dont l'œuf provisoire en blocs se pare d'une bande dorée au premier craquement
	GoldBand = {
		Legendary = true,
		Mythic = true,
		Exotic = true,
		Ethereal = true,
		Celestial = true,
		Secret = true,
		Divine = true,
		Omega = true,
		Cosmic = true,
		Supreme = true,
		Weather = true,
		Mystery = true,
		Exclusive = true,
	} :: { [string]: boolean },
	-- Caméra de l'œuf ; à chaque cran elle change de côté en StepSeconds : Swing degrés vers la droite, puis
	-- SwingBack vers la gauche (moins loin : le joueur du mode Sniper est de ce côté)
	Camera = {
		Side = 1.2,
		Height = 0.9,
		Back = 5.2,
		Look = 0.48,
		TweenSeconds = 0.35,
		Swing = 16,
		SwingBack = 8,
		StepSeconds = 0.25,
	},
	Rays = { Count = 12, Size = 3.4, Seconds = 8, Transparency = 0.5 }, -- Size : × la hauteur de l'œuf
	OddsTag = { Width = 3.6, Height = 0.6, Gap = 0.1 }, -- cote juste au-dessus de l'œuf (studs) : reste dans l'image, caméra proche
	SizeLabel = { TextSize = 64, Y = 0.8 }, -- taille, en bas de l'écran
	SizePop = { TextSize = 96, X = 0.2, Y = 0.42, Rotation = 8, Seconds = 0.75 }, -- gros « BIG! » sur le côté
}

-- Révélation : l'animal chez lui (Config/Nature), son nom s'écrit lettre par lettre
Cinematic.Reveal = {
	Delay = 0.55, -- après l'apparition de l'animal (sans mutation ; avec, la fiche suit l'annonce de la mutation)
	WhiteSeconds = 0.6, -- l'animal sort tout blanc, puis prend ses couleurs
	LetterSeconds = 0.03,
	LineSeconds = 0.15, -- rareté, revenu, taille : l'un après l'autre
	ContinueAt = 0.7, -- « CLIQUE POUR CONTINUER »
	AutoSeconds = 6, -- sans clic, la séquence continue toute seule
	NameSize = 110,
	NameY = 0.2,
	RaritySize = 48,
	RarityY = 0.295,
	IncomeSize = 56,
	IncomeY = 0.71,
	SizeSize = 64,
	SizeY = 0.8,
	ContinueSize = 26,
	BlinkSeconds = 0.7,
	-- Gerbes d'éclats en plus autour de l'animal, à la fiche, pour les plus hautes raretés (couleur de la rareté et
	-- blanc) : nombre de gerbes par rareté, écart entre deux (s), cubes par gerbe et leur taille (× l'échelle).
	-- Elles partent au-dessus du dos (BurstRise : part de la hauteur au-dessus du milieu), en alternant les côtés
	-- (BurstSide : part de la hauteur) : du milieu, le corps d'un grand animal les cacherait
	ExtraBursts = {
		Exotic = 4,
		Ethereal = 6,
		Celestial = 8,
		Secret = 10,
		Divine = 12,
		Omega = 14,
		Cosmic = 16,
		Supreme = 18,
		Weather = 10,
		Mystery = 12,
		Exclusive = 12,
	} :: { [string]: number },
	BurstEvery = 0.25,
	BurstCount = 18,
	BurstSize = 0.6,
	BurstRise = 0.5,
	BurstSide = 0.35,
}

-- Toute première capture (25 déc.) : environ deux fois plus courte. Des nouveaux partaient pendant ce spectacle, qu'ils
-- regardaient 20 s après leur tout premier geste. Pas de rouleaux de chance, pas de faux espoir, et la fiche s'en va
-- seule. PASSER est là dès le lancer. Les captures suivantes ne changent pas
Cinematic.First = {
	WindupSeconds = 0.4, -- à la place des rouleaux : le temps d'armer
	FlightSeconds = 1.2,
	Egg = { FirstStepAt = 1.05, LastAfter = 0.4, LastGaps = { 0.28, 0.2 }, HushAfter = 0.12 }, -- (Cinematic.Egg)
	MutationSeconds = 0.9,
	StaySeconds = 1.6, -- la fiche reste ce temps-là, sans attendre de clic (elle suit le joueur dans sa base)
}

-- Règle du doc 01 : jamais plus longtemps sans nouvel événement à l'écran (vérifié par CaptureTest)
Cinematic.MaxQuiet = 1.5

export type Outcome = {
	LandAt: number, -- l'animal retombe au sol
	PoofAt: number, -- il part en fumée
	EggAt: number, -- l'œuf apparaît dans la fumée
	TenseAt: { number }, -- l'œuf gonfle : avant chaque cran, et une dernière fois pour rien
	CrackAt: { number }, -- chaque cran de taille gagné (vide pour une taille Normal)
	FalseAt: number?, -- il retombe pour rien (nil pour la toute première capture)
	LastAt: { number }, -- les trois derniers craquements
	HushAt: number, -- silence
	ImpactAt: number, -- image d'impact
	HatchAt: number, -- l'œuf explose
	AnimalAt: number, -- l'animal apparaît dans la nature, sous le blanc
	MutationAt: number?, -- sa mutation est annoncée en grand (nil sans mutation)
	RevealAt: number, -- la fiche de l'animal
	ContinueAt: number, -- « CLIQUE POUR CONTINUER »
}

-- Fissure dessinée (1 à Egg.CrackLevels) à montrer au craquement `index` sur `count` : les fissures
-- se répartissent sur les craquements, la dernière arrive au dernier
function Cinematic.crackLevel(index: number, count: number): number
	local levels = Cinematic.Egg.CrackLevels
	return math.clamp(math.ceil(index * levels / math.max(count, levels)), 1, levels)
end

-- Éclats qui tombent au craquement `index` (crans puis derniers craquements) : un par cran, le reste partagé
-- entre les derniers. Renvoie le premier et le dernier numéro
function Cinematic.shards(index: number, sizeSteps: number): (number, number)
	local egg = Cinematic.Egg
	if index <= sizeSteps then
		return index, index
	end
	local rest, last = egg.Shards.Count - sizeSteps, #egg.LastGaps + 1
	local rank = index - sizeSteps
	return sizeSteps + math.floor(rest * (rank - 1) / last) + 1, sizeSteps + math.floor(rest * rank / last)
end

-- Moments de la suite commune, en secondes depuis le coup final (l'animal est projeté en l'air).
-- `sizeSteps` : nombre de crans de taille gagnés (0 pour une taille Normal). `first` : toute première capture.
function Cinematic.outcome(mutated: boolean, sizeSteps: number, first: boolean?): Outcome
	local egg, reveal, death = Cinematic.Egg, Cinematic.Reveal, Cinematic.Death
	local poofAt = death.FallSeconds + death.LieSeconds
	local eggAt = poofAt + egg.Delay
	local pace = if first then Cinematic.First.Egg else egg
	local crackAt, tenseAt = {}, {}
	local at = eggAt + pace.FirstStepAt
	for index = 1, sizeSteps do
		crackAt[index] = at
		tenseAt[index] = at - egg.Tense.Seconds
		if index < sizeSteps then
			at += egg.StepSeconds[math.min(index, #egg.StepSeconds)]
		elseif not first then
			at += egg.FalseAfter
		end
	end
	local falseAt = if first then nil else at
	if falseAt then
		table.insert(tenseAt, falseAt - egg.Tense.Seconds)
	end
	local lastAt = { at + pace.LastAfter }
	for index, gap in pace.LastGaps do
		lastAt[index + 1] = lastAt[index] + gap
	end
	local hushAt = lastAt[#lastAt] + pace.HushAfter
	local impactAt = hushAt + egg.HushSeconds
	local hatchAt = impactAt + egg.ImpactSeconds
	local animalAt = hatchAt + egg.BurstSeconds
	local mutationAt = if mutated then animalAt + Cinematic.Mutation.Delay else nil
	local mutationSeconds = if first then Cinematic.First.MutationSeconds else Cinematic.Mutation.Seconds
	local revealAt = if mutationAt then mutationAt + mutationSeconds else animalAt + reveal.Delay
	return {
		LandAt = death.FallSeconds,
		PoofAt = poofAt,
		EggAt = eggAt,
		TenseAt = tenseAt,
		CrackAt = crackAt,
		FalseAt = falseAt,
		LastAt = lastAt,
		HushAt = hushAt,
		ImpactAt = impactAt,
		HatchAt = hatchAt,
		AnimalAt = animalAt,
		MutationAt = mutationAt,
		RevealAt = revealAt,
		ContinueAt = revealAt + reveal.ContinueAt,
	}
end

-- Du début du palier à l'éclatement de l'animal
function Cinematic.shatterAt(tier: number): number
	local t = Cinematic.Tiers[tier]
	local finisher = Cinematic.Finisher
	return t.Seconds + (t.Silence or 0) + finisher.Lead + finisher.Freeze + finisher.WhiteSeconds
end

-- Durée de la cinématique à partir de l'impact ou du verrouillage, jusqu'à « CLIQUE POUR
-- CONTINUER » (PASSER et temps de réaction du joueur non compris). `dice` : nombre de rouleaux, 0 s'ils ont déjà tourné
function Cinematic.duration(tier: number, dice: number, mutated: boolean?, sizeSteps: number?): number
	return (if dice > 0 then Cinematic.reels(dice, false, false).EndAt else 0)
		+ Cinematic.shatterAt(tier)
		+ Cinematic.outcome(mutated == true, sizeSteps or 0).ContinueAt
end

-- Tous les moments où quelque chose de nouveau arrive à l'écran, dans l'ordre, depuis le début
-- de la cinématique (sert à vérifier Cinematic.MaxQuiet)
function Cinematic.events(tier: number, dice: number, mutated: boolean, sizeSteps: number): { number }
	local finisher = Cinematic.Finisher
	local t = Cinematic.Tiers[tier]
	local events = { 0 }
	local start = 0
	if dice > 0 then
		local reels = Cinematic.reels(dice, false, false)
		table.insert(events, reels.DropAt)
		for index, at in reels.HitAt do
			table.insert(events, reels.StopAt[index])
			table.insert(events, at)
		end
		table.insert(events, reels.TotalAt)
		start = reels.EndAt
		table.insert(events, start)
	end
	if t.SplitAt then
		table.insert(events, start + t.SplitAt)
	end
	for _, hit in t.Hits do
		table.insert(events, start + hit.At)
	end
	local contact = t.Seconds + (t.Silence or 0) + finisher.Lead
	table.insert(events, start + contact)
	local shatter = start + Cinematic.shatterAt(tier)
	table.insert(events, shatter)
	local outcome = Cinematic.outcome(mutated, sizeSteps)
	for _, at in { outcome.LandAt, outcome.PoofAt, outcome.EggAt, outcome.FalseAt :: number } do
		table.insert(events, shatter + at)
	end
	for _, list in { outcome.TenseAt, outcome.CrackAt, outcome.LastAt } do
		for _, at in list do
			table.insert(events, shatter + at)
		end
	end
	for _, at in { outcome.HushAt, outcome.ImpactAt, outcome.HatchAt, outcome.AnimalAt } do
		table.insert(events, shatter + at)
	end
	if outcome.MutationAt then
		table.insert(events, shatter + outcome.MutationAt)
	end
	table.insert(events, shatter + outcome.RevealAt)
	table.insert(events, shatter + outcome.ContinueAt)
	table.sort(events)
	return events
end

return Cinematic
