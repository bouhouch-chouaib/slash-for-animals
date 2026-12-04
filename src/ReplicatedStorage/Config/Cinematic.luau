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

-- Suite commune après l'éclatement (doc 07 §C2) : mutation, œuf, crans de taille, révélation.

-- Révélation de la mutation, seulement s'il y en a une : la silhouette de l'animal réapparaît,
-- teintée, avec le nom de la mutation en grand et une première cote
Cinematic.Mutation = {
	Delay = 0.3, -- après l'éclatement
	Seconds = 1.2, -- puis l'œuf sort
	PopSeconds = 0.25,
	NameSize = 110,
	NameY = 0.24,
	OddsSize = 44, -- première cote, sous le nom de la mutation
	OddsY = 0.335,
	SparkCount = 14,
	RainbowSeconds = 0.12, -- Arc-en-ciel : les teintes glissent d'un bloc au suivant
	-- Look : hauteur visée, en part de la hauteur de l'animal
	Camera = { Side = 1.6, Height = 1.2, Back = 5.5, Look = 0.7, TweenSeconds = 0.35 },
}

-- Œuf : il sort de la silhouette (ou du point d'éclatement), se pose à côté, monte en taille
-- cran par cran, tremble trois fois, puis éclate
Cinematic.Egg = {
	Delay = 0.3, -- après l'éclatement, quand il n'y a pas de mutation à montrer
	Height = 2.2, -- studs, × la taille de l'animal au-delà de 3 studs de haut
	Gap = 0.9, -- espace entre la silhouette et l'œuf
	PopSeconds = 0.5, -- saut hors de la silhouette, jusqu'à ce qu'il soit posé
	JumpHeight = 2,
	FirstStepAt = 0.7, -- premier cran de taille (ou premier tremblement), après la sortie de l'œuf
	StepSeconds = 0.8, -- puis un cran tous les…
	StepGrow = 0.07, -- l'œuf grossit d'autant à chaque cran
	GrowSeconds = 0.2,
	StepWobble = 0.3, -- petit tremblement de l'œuf à chaque cran (secondes)
	RankPitch = 0.08, -- le son du cran monte d'autant à chaque fois
	Bounce = { At = 0.72, Height = 0.18 }, -- petit rebond à l'arrivée : part du saut, part de sa hauteur
	CountSeconds = 0.35, -- la cote défile jusqu'à sa nouvelle valeur
	ShakeSeconds = 0.5, -- un tremblement
	ShakeAngles = { 5, 9, 14 }, -- trois tremblements de plus en plus forts (degrés)
	ShakeFrequency = 8, -- allers-retours par seconde
	ShakeRest = 0.3, -- part de chaque tremblement où l'œuf se repose
	HatchSeconds = 0.25, -- fissure verticale et flash, puis l'œuf éclate
	SparkCount = 6,
	-- Raretés dont l'œuf se pare d'une bande dorée au premier tremblement (Légendaire et plus)
	GoldBand = { Legendary = true, Mythic = true, Secret = true, Divine = true, Cosmic = true } :: { [string]: boolean },
	-- Caméra de l'œuf ; à chaque cran elle change de côté en StepSeconds : Swing degrés vers la
	-- droite, puis SwingBack vers la gauche (moins loin : le joueur du mode Sniper est de ce côté)
	Camera = {
		Side = 1.5,
		Height = 1.2,
		Back = 5.5,
		Look = 0.75,
		TweenSeconds = 0.35,
		Swing = 16,
		SwingBack = 5,
		StepSeconds = 0.25,
	},
	Rays = { Count = 12, Size = 3.4, Seconds = 8, Transparency = 0.5 }, -- Size : × la hauteur de l'œuf
	OddsTag = { Width = 6, Height = 1, Gap = 0.25 }, -- cote au-dessus de l'œuf (studs)
	SizeLabel = { TextSize = 64, Y = 0.8 }, -- taille, en bas de l'écran
	SizePop = { TextSize = 96, X = 0.2, Y = 0.42, Rotation = 8, Seconds = 0.75 }, -- gros « BIG! » sur le côté
}

-- Révélation : l'animal apparaît face à la caméra, son nom s'écrit lettre par lettre
Cinematic.Reveal = {
	Delay = 0.3, -- après l'éclatement de l'œuf
	PopSeconds = 0.3,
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
	SideClear = 2.5, -- un gros animal se décale pour laisser cette place au joueur posé à côté (studs)
	ConfettiEvery = 0.25,
	-- Caméra face à l'animal, en parts de sa hauteur ; elle avance doucement (Dolly : part de Back à la fin)
	Camera = { Back = 3, EyeHeight = 0.75, LookHeight = 0.55, TweenSeconds = 0.4, Dolly = 0.9, DollySeconds = 6 },
	Rays = { Count = 14, Size = 4, Seconds = 10, Transparency = 0.45 }, -- Size : × la hauteur de l'animal
	Confetti = { Bursts = 3, Count = 10, Size = 0.3 },
}

-- Règle du doc 01 : jamais plus longtemps sans nouvel événement à l'écran (vérifié par CaptureTest)
Cinematic.MaxQuiet = 1.5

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

export type Outcome = {
	MutationAt: number?, -- la silhouette teintée (nil sans mutation)
	EggAt: number, -- l'œuf sort
	StepAt: { number }, -- chaque cran de taille
	ShakeAt: { number }, -- chaque tremblement
	HatchAt: number, -- fissure verticale et flash
	RevealAt: number, -- l'animal apparaît
	ContinueAt: number, -- « CLIQUE POUR CONTINUER »
}

-- Moments de la suite commune, en secondes depuis l'éclatement de l'animal.
-- `sizeSteps` : nombre de crans de taille gagnés (0 pour une taille Normal).
function Cinematic.outcome(mutated: boolean, sizeSteps: number): Outcome
	local egg, reveal = Cinematic.Egg, Cinematic.Reveal
	local eggAt = if mutated then Cinematic.Mutation.Delay + Cinematic.Mutation.Seconds else egg.Delay
	local stepAt = table.create(sizeSteps)
	for index = 1, sizeSteps do
		stepAt[index] = eggAt + egg.FirstStepAt + (index - 1) * egg.StepSeconds
	end
	local shakeStart = if sizeSteps > 0 then stepAt[sizeSteps] + egg.StepSeconds else eggAt + egg.FirstStepAt
	local shakeAt = table.create(#egg.ShakeAngles)
	for index = 1, #egg.ShakeAngles do
		shakeAt[index] = shakeStart + (index - 1) * egg.ShakeSeconds
	end
	local hatchAt = shakeStart + #egg.ShakeAngles * egg.ShakeSeconds
	local revealAt = hatchAt + egg.HatchSeconds + reveal.Delay
	return {
		MutationAt = if mutated then Cinematic.Mutation.Delay else nil,
		EggAt = eggAt,
		StepAt = stepAt,
		ShakeAt = shakeAt,
		HatchAt = hatchAt,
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
-- CONTINUER » (PASSER et temps de réaction du joueur non compris)
function Cinematic.duration(tier: number, withDice: boolean, mutated: boolean?, sizeSteps: number?): number
	return (if withDice then Cinematic.Reels.EndAt else 0)
		+ Cinematic.shatterAt(tier)
		+ Cinematic.outcome(mutated == true, sizeSteps or 0).ContinueAt
end

-- Tous les moments où quelque chose de nouveau arrive à l'écran, dans l'ordre, depuis le début
-- de la cinématique (sert à vérifier Cinematic.MaxQuiet)
function Cinematic.events(tier: number, withDice: boolean, mutated: boolean, sizeSteps: number): { number }
	local reels, finisher = Cinematic.Reels, Cinematic.Finisher
	local t = Cinematic.Tiers[tier]
	local events = { 0 }
	local start = 0
	if withDice then
		table.insert(events, reels.StartAt)
		table.insert(events, reels.StartAt + reels.RollSeconds)
		table.insert(events, reels.TotalAt)
		start = reels.EndAt
		table.insert(events, start)
	end
	for _, at in { t.NameAt, t.SplitAt } :: { number? } do
		if at then
			table.insert(events, start + at)
		end
	end
	for _, hit in t.Hits do
		table.insert(events, start + hit.At)
	end
	local contact = t.Seconds + (t.Silence or 0) + finisher.Lead
	table.insert(events, start + contact)
	local shatter = start + Cinematic.shatterAt(tier)
	table.insert(events, shatter)
	local outcome = Cinematic.outcome(mutated, sizeSteps)
	if outcome.MutationAt then
		table.insert(events, shatter + outcome.MutationAt)
	end
	table.insert(events, shatter + outcome.EggAt)
	for _, at in outcome.StepAt do
		table.insert(events, shatter + at)
	end
	for _, at in outcome.ShakeAt do
		table.insert(events, shatter + at)
	end
	table.insert(events, shatter + outcome.HatchAt)
	table.insert(events, shatter + outcome.RevealAt)
	table.insert(events, shatter + outcome.ContinueAt)
	table.sort(events)
	return events
end

return Cinematic
