--!strict
-- Cinématique de capture (doc 07 §C1, doc 04 §5) : durées et mesures du spectacle joué par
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
	NameAt: number?, -- nom de la technique (paliers 3 et 4)
	NameSeconds: number?,
	Ghosts: boolean?, -- images rémanentes du joueur à chaque coup
	SplitAt: number?, -- l'écran se fend en deux (palier 4)
	Rays: boolean?, -- fond de rayons à la couleur de la lame (palier 4)
	Silence: number?, -- tout s'arrête juste avant le coup final (palier 4)
}

local Cinematic = {}

-- Bandes cinéma : part de la hauteur de l'écran, en haut et en bas
Cinematic.Bars = { Height = 0.12, Seconds = 0.25 }

-- Coup de pinceau : trait d'encre noir et orange qui balaie l'écran
Cinematic.Brush = { Seconds = 0.35, FadeSeconds = 0.2, Width = 1500, Height = 150, Rotation = -5 }

-- Bouton PASSER, dans la bande noire du bas, à droite
Cinematic.Skip = { Width = 150, Height = 44, Margin = 28, TextSize = 24 }

-- Tirage de la chance, façon rouleaux de machine à sous : un rouleau par dé de la lame
-- (Config/Blades.Dice), dont les chiffres sont les faces de ce type de dé (Config/Rolls.DiceFaces).
-- Une meilleure lame a donc plus de rouleaux, et de plus gros chiffres dessus.
Cinematic.Reels = {
	TitleSize = 80, -- « CHANCE x1 »
	TitleY = 0.2, -- positions verticales, en part de la hauteur de l'écran
	RowY = 0.5,
	TotalY = 0.5,
	DockY = 0.06, -- le total remonte ici (dans la bande du haut) et y reste
	StartAt = 0.3, -- les rouleaux se mettent à tourner
	RollSeconds = 0.6, -- le premier s'arrête après…
	Stagger = 0.15, -- …puis un rouleau tous les…
	Speed = 16, -- chiffres par seconde à pleine vitesse
	SlowSeconds = 0.3, -- freinage avant l'arrêt
	Bounce = 0.18, -- à l'arrêt, la bande dépasse d'autant (en chiffres) puis revient…
	BounceSeconds = 0.14, -- …en
	TotalAt = 1.6, -- le total apparaît au centre
	DockAt = 1.75, -- puis remonte en haut
	EndAt = 1.9, -- fin du tirage : l'attaque (ou le lancer) commence
	Width = 112, -- fenêtre d'un rouleau
	Height = 150,
	CellHeight = 96, -- hauteur d'un chiffre sur la bande : on voit la moitié de ses voisins
	DigitSize = 84,
	Gap = 18,
	Padding = 20, -- bord du boîtier autour des rouleaux
	MaxRowWidth = 0.84, -- beaucoup de rouleaux : la machine rétrécit pour tenir dans cette part de l'écran
	MultSize = 56, -- « x5 » au-dessus de chaque rouleau
	TotalSize = 140,
	DockScale = 0.42, -- taille du total une fois en haut
	GoldAt = 10, -- total doré à partir de…
	RainbowAt = 100, -- …et arc-en-ciel à partir de
	-- Couleurs des rouleaux selon le type de dé (palette doc 03 §2) : fond, chiffres
	Colors = {
		Normal = { Fill = "#FFF8EC", Text = "#0B0E1A" },
		Gold = { Fill = "#FFD23F", Text = "#0B0E1A" },
		Rainbow = { Fill = "#FF7BD5", Text = "#FFF8EC" },
		Void = { Fill = "#2A2D3A", Text = "#A24BFF" },
		Glitch = { Fill = "#5B2BFF", Text = "#3BE36B" },
	} :: { [string]: { Fill: string, Text: string } },
	ExceptionalMult = { Fill = "#FFD23F", Text = "#0B0E1A" }, -- jeton « x2 » doré
}

-- Attaque : l'attaquant (la lame en Lancer, le joueur en Sniper) traverse l'animal à chaque coup
Cinematic.Attack = {
	-- Caméra de l'attaque, par rapport à l'animal : de côté, au-dessus, en arrière
	-- (× la taille de l'animal au-delà de 3 studs de haut) ; WallMargin : distance aux falaises
	Camera = { Side = 5, Height = 3, Back = 11, TweenSeconds = 0.3, WallMargin = 3 },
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
	NameSize = 110, -- nom de la technique
	NameY = 0.26,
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
	-- 3. Technique : le nom en grand, puis une rafale pendant que la caméra tourne
	{
		Seconds = 3.2,
		NameAt = 0.1,
		NameSeconds = 1.3,
		Orbit = 1,
		Ghosts = true,
		Hits = {
			{ At = 1.35, Angle = 170, Pitch = 15 },
			{ At = 1.65, Angle = 60, Pitch = 30 },
			{ At = 1.95, Angle = 290, Pitch = 10 },
			{ At = 2.25, Angle = 130, Pitch = 45 },
			{ At = 2.55, Angle = 20, Pitch = 20 },
			{ At = 2.9, Angle = 90, Pitch = 70, Heavy = true, Hold = 0.2 },
		},
	},
	-- 4. Ultime : approche au ralenti, l'écran se fend, version longue, silence avant le coup final
	{
		Seconds = 4.5,
		SplitAt = 0.45,
		Rays = true,
		NameAt = 1.25,
		NameSeconds = 1.3,
		Orbit = 1,
		Ghosts = true,
		Silence = 0.3,
		Hits = {
			{ At = 0.75, Angle = 0, Pitch = 10, Seconds = 1.1, Heavy = true },
			{ At = 2.2, Angle = 170, Pitch = 15 },
			{ At = 2.45, Angle = 50, Pitch = 35 },
			{ At = 2.7, Angle = 280, Pitch = 10 },
			{ At = 2.95, Angle = 120, Pitch = 50 },
			{ At = 3.2, Angle = 220, Pitch = 20 },
			{ At = 3.45, Angle = 330, Pitch = 40 },
			{ At = 3.7, Angle = 90, Pitch = 60 },
			{ At = 3.95, Angle = 190, Pitch = 25, Heavy = true },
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

-- Présentation PROVISOIRE de la prise après l'éclatement (remplacée à l'étape 7 par la
-- mutation, l'œuf et la révélation) : l'animal réapparaît avec sa mutation et sa taille
Cinematic.Reveal = {
	Delay = 0.55, -- après l'éclatement
	PopSeconds = 0.3,
	Seconds = 2.4,
	SkippedSeconds = 1.6, -- après PASSER
	Camera = { Side = 3.5, Height = 3, Back = 9, TweenSeconds = 0.4 },
	TagRoom = 2.2, -- la caméra vise plus haut que l'animal : son étiquette reste dans le cadre
}

-- Fin : la caméra revient au joueur (mode Lancer ; en Sniper, fondu puis retour au plot)
Cinematic.Return = { Seconds = 0.4 }

-- Écart entre deux rouleaux qui s'arrêtent : `Stagger`, ou moins s'il y en a trop pour que le
-- dernier soit arrêté avant le total. `count` : nombre de rouleaux, jeton « x2 » compris.
function Cinematic.reelStagger(count: number): number
	local reels = Cinematic.Reels
	if count <= 1 then
		return reels.Stagger
	end
	return math.min(reels.Stagger, (reels.TotalAt - reels.StartAt - reels.RollSeconds) / (count - 1))
end

-- Durée de la cinématique à partir de l'impact ou du verrouillage, PASSER non compris
function Cinematic.duration(tier: number, withDice: boolean): number
	local t = Cinematic.Tiers[tier]
	local finisher = Cinematic.Finisher
	return (if withDice then Cinematic.Reels.EndAt else 0)
		+ t.Seconds
		+ (t.Silence or 0)
		+ finisher.Lead
		+ finisher.Freeze
		+ finisher.WhiteSeconds
		+ Cinematic.Reveal.Delay
		+ Cinematic.Reveal.Seconds
end

return Cinematic
