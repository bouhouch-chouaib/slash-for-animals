--!strict
-- Plateforme, jauge 0–25, modes Lancer et Sniper, paliers d'attaque (doc 05 §6, doc 02 §4 à §8).

local Launch = {}

-- Modes ouverts au joueur. Un mode fermé garde sa tuile, avec la pastille « bientôt ».
Launch.Modes = { Throw = true, Sniper = true } :: { [string]: boolean }

Launch.Gauge = {
	Max = 25, -- fin de la jauge
	PowerMax = 20, -- valeur qui donne 100 % de la Range
	SweepTime = 1.2, -- temps pour traverser toute la barre à la vitesse normale (s)
	ExceptionalWidth = 0.12, -- part de la largeur de la barre occupée par 20 → 25
	ExceptionalSpeed = 1.6, -- vitesse du curseur dans cette zone (×)
	LeadSeconds = 0.3, -- le curseur part ce délai après la demande : client et serveur démarrent ensemble
	MaxSeconds = 20, -- au-delà, la jauge est annulée
	MaxPingCompensation = 0.15, -- demi-ping retiré à l'heure de réception, plafonné (s)
	FrameCompensation = 0.033, -- une image côté client + une côté serveur avant que la demande soit lue (mesuré)
	Ticks = { 0, 5, 10, 15, 20 }, -- graduations affichées
}

-- Bande de lancement : tolérance autour du Pad pour accepter un lancer (studs)
Launch.Strip = { Margin = 2, HeightBelow = 3, HeightAbove = 10 }

Launch.Exceptional = {
	LuckMult = 2, -- multiplie L
	DistanceMult = 1.15, -- multiplie la Range, plafonné au dernier biome débloqué
}

Launch.Rebound = {
	Chance = 0.25, -- probabilité qu'un lancer propose le REBOND
	Window = 1.0, -- temps pour appuyer (s)
	DistanceMult = 1.10, -- distance en plus si réussi, même plafond
	MinGain = 2, -- pas de rebond proposé s'il ferait gagner moins que ça (studs)
	FlightSeconds = 0.6, -- la lame repart ce temps-là plus loin
}

-- Mode Lancer : déroulé compté par le serveur (un client modifié ne peut pas l'accélérer)
Launch.Throw = {
	-- Les dés roulent pendant l'élan (doc 07 §B1) : dés de 0 à 1,6 s, puis geste de lancer
	WindupSeconds = 1.9, -- du clic sur la jauge au départ de la lame
	ThrowSeconds = 0.3, -- fin de l'élan : le bras part vers l'avant et lâche la lame
	ResolveLead = 0.3, -- le client demande le résultat un peu avant l'impact, pour l'avoir à temps
	FlightMin = 1.5, -- durée du vol pour un lancer au pied de la base (s)…
	FlightMax = 2.5, -- …et pour un lancer au fond du dernier biome jouable
	LateralSpread = 0.55, -- la lame tombe dans cette part de la demi-largeur du couloir
	ResolveGrace = 0.5, -- tolérance réseau sur les délais (s)
	ResolveTimeout = 6, -- sans nouvelles du client après le vol, le serveur conclut seul (s)
	Cooldown = 0.5, -- entre la fin d'un lancer et la jauge suivante (s)
}

-- Spectacle côté client (aucun effet sur le résultat)
Launch.Show = {
	GaugeCamera = { Back = 13, Height = 6.5, LookAhead = 60, LookDown = 6, TweenSeconds = 0.4 },
	ResultSeconds = 0.55, -- la valeur de jauge reste affichée avant le geste
	Arc = { Min = 4, Max = 8 }, -- hauteur de la cloche au-dessus de la main (studs), selon la distance
	BladeScale = 2.2, -- la lame en vol est grossie pour rester lisible
	SpinPerSecond = 2.5, -- tours par seconde
	TrailSeconds = 0.12, -- durée de la traînée de la lame en vol
	TrailWidth = 0.6, -- largeur de la traînée (studs)
	FollowCamera = { Back = 11, Height = 3.5, LookAhead = 10, BlendSeconds = 0.35 },
	Banner = { InSeconds = 0.25, StaySeconds = 1, OutSeconds = 0.2 },
	SpeedLines = { Count = 10, EverySeconds = 0.06 },
	Rebound = { SlowMo = 0.25, HopHeight = 3.5, ButtonSize = 180, RockBefore = 5, DropSeconds = 0.3, Arc = 3 },
	Reveal = {
		Seconds = 2.2, -- l'animal touché reste à l'écran
		PopSeconds = 0.25,
		Camera = { Side = 4, Height = 3, Back = 9, TweenSeconds = 0.35 },
	},
	Marker = { Height = 26, Width = 1.2, LabelHeight = 30 }, -- repère « RANGE MAX » dans le couloir
}

-- Animaux d'ambiance du couloir (décor, créés par le client, sans lien avec les tirages)
Launch.Ambient = {
	PerZone = 4,
	MaxRank = 3, -- seulement les espèces courantes
	WallMargin = 8, -- distance aux falaises (studs)
	WanderRadius = 14,
	Speed = 3.5, -- studs/s
	PauseMin = 1.5,
	PauseMax = 4,
	ActiveDistance = 450, -- au-delà, ils ne bougent pas
}

Launch.Sniper = {
	SlowMoDuration = 7, -- durée réelle du mode concentration (s)
	TimeScale = 0.2, -- vitesse du monde pendant le ralenti
	AnimalCount = 7, -- animaux autour du point d'arrivée
	GuaranteedMaxRank = 2, -- au moins un des animaux a ce rang ou moins
	TimeoutPick = "Uniform", -- sans clic : animal au hasard parmi les présents
	AimAssistPx = 80, -- rayon de l'aimant de visée (mobile, manette), en px à 1080p
	PcHitboxScale = 1.5, -- agrandissement de la zone de clic sur PC
	MinHitPx = 26, -- rayon minimal de la zone de clic d'un animal lointain, en px à 1080p

	-- Déroulé compté par le serveur (un client modifié ne peut ni l'accélérer ni le rallonger)
	WindupSeconds = 0.9, -- valeur de jauge affichée + élan, avant le décollage
	FlightMin = 1.3, -- durée du saut jusqu'au point de concentration, au pied de la base (s)…
	FlightMax = 2.4, -- …et au fond du dernier biome jouable
	LateralSpread = 0.25, -- le point d'arrivée tombe dans cette part de la demi-largeur du couloir
	SelectGrace = 0.5, -- tolérance réseau sur le chrono (s)
	SelectTimeout = 4, -- sans nouvelles du client après le chrono, le serveur choisit seul (s)
	-- Après le choix, le serveur ramène le joueur à son plot au plus tard (s) : plus long que la
	-- plus longue cinématique (dés, palier 4, mutation, œuf, 6 crans de taille, révélation laissée
	-- sans clic ; vérifié par CaptureTest)
	ReturnTimeout = 34,
	Cooldown = 0.5, -- entre le retour au plot et la jauge suivante (s)

	-- Animaux autour du point d'arrivée (doc 06 §4)
	Scatter = {
		MinRadius = 15,
		MaxRadius = 45,
		MinSpacing = 9, -- entre deux animaux (studs)
		-- Écart à l'écran entre deux animaux, en demi-hauteurs d'écran : en dessous des deux à la
		-- fois, les étiquettes se chevaucheraient
		ScreenGapX = 0.36,
		ScreenGapY = 0.12,
		WallMargin = 8, -- distance aux falaises
		ZoneMargin = 6, -- distance aux arches : les animaux restent dans leur biome
		Tries = 600, -- essais par animal avant d'assouplir les règles
	},

	-- Point de vue du mode concentration : au-dessus et en arrière du point d'arrivée. Le serveur
	-- ne garde que des places visibles d'ici, au début comme à la fin du ralenti.
	Focus = {
		Back = 42, -- recul par rapport au point d'arrivée (studs)…
		Height = 22, -- …et hauteur au-dessus du sol du couloir (sous les arches)
		MinAdvance = 6, -- saut très court : on avance quand même d'autant depuis la bande
		GlideForward = 12, -- pendant le ralenti, le joueur avance encore de ça…
		GlideDrop = 6, -- …et descend de ça
		LookAhead = 8, -- le regard vise un peu au-delà du point d'arrivée
		Fov = 45, -- champ vertical en 1re personne (la « lunette »)
		SafeAspect = 4 / 3, -- écran le plus étroit pris en compte (tablette)
		SafeX = 0.88, -- part du demi-écran où un animal peut se trouver, en largeur…
		SafeTop = 0.7, -- …vers le haut (il faut la place de l'étiquette et du titre)…
		SafeBottom = 0.86, -- …et vers le bas
	},
}

-- Spectacle du mode Sniper côté client (aucun effet sur le résultat)
Launch.SniperShow = {
	FlightFov = 85, -- pendant le saut (70 au repos)
	FovSeconds = 0.3,
	Bump = 2.5, -- petite cloche en plus au milieu du saut (studs) ; le saut passe sous les arches
	ChaseCamera = { Back = 12, Height = 3.5, LookAhead = 14, Roll = 6 }, -- caméra derrière le joueur
	Flip = { From = 0.3, To = 0.75 }, -- la vrille occupe cette part du saut
	EyeHeight = 1.5, -- des pieds de la racine du perso aux yeux (studs)
	EnterSeconds = 0.4, -- passage en 1re personne
	Saturation = -0.55, -- couleurs pendant la concentration
	Brightness = -0.05,
	Wander = { Radius = 2.5, Speed = 3.5, PauseMin = 0.6, PauseMax = 2 }, -- les 7 animaux (vitesse avant ralenti)
	Tag = { Width = 190, Height = 34, HoverHeight = 86 }, -- étiquette de rareté, en px
	Reticle = { Size = 44, RingStart = 3.2, Thickness = 3, StickSpeed = 900 }, -- px ; manette : px/s
	LockSeconds = 0.25, -- la marque rouge se resserre sur l'animal
	LockStart = 3,
	DiveSeconds = 0.5, -- le joueur fond sur l'animal
	BodyShowDistance = 7, -- le corps réapparaît quand la caméra s'en est éloignée d'autant (studs)
	Stand = { Back = 1.5, Side = 4 }, -- où le joueur se pose : un peu avant l'animal, à côté de lui
	FadeSeconds = 0.3, -- fondu au noir du retour au plot
	ReturnWaitSeconds = 3, -- attente de la téléportation avant de rouvrir l'image
}

-- Paliers d'attaque : le plus haut palier dont une condition est remplie (doc 02 §8)
Launch.AttackTiers = {
	{ Tier = 2, MinOneIn = 100, MinLuck = 50 },
	{ Tier = 3, MinOneIn = 1_000, MinLuck = 500 },
	{ Tier = 4, MinOneIn = 10_000, MinLuck = math.huge }, -- le palier 4 ne vient que de la cote
}

-- Toast de capture (doc 07 §D) : à partir de ces cotes, « QUELLE CHANCE ! », puis annonce à
-- tout le serveur
Launch.Catch = { LuckyOneIn = 1_000, AnnounceOneIn = 10_000 }

-- Réglage « Distance visée » (doc 02 §4, doc 04 §4.7) : part de sa Range que le joueur utilise
Launch.TargetDistance = { Min = 0, Steps = 20 }

return Launch
