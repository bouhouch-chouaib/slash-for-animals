--!strict
-- Plateforme, jauge 0–25, modes Lancer et Sniper, paliers d'attaque (doc 05 §6, doc 02 §4 à §8).

local Launch = {}

-- Modes ouverts au joueur. Le Sniper arrive à l'étape 5 : d'ici là, sa tuile affiche « bientôt ».
Launch.Modes = { Throw = true, Sniper = false } :: { [string]: boolean }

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
	WindupSeconds = 0.9, -- valeur de jauge affichée + geste de lancer, avant que la lame parte
	ThrowSeconds = 0.12, -- fin de l'élan : le bras part vers l'avant et lâche la lame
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
	TimeoutPick = "Uniform", -- sans clic : animal au hasard parmi les présents
	AimAssistPx = 80, -- rayon de l'aimant de visée (mobile, manette), en px à 1080p
	PcHitboxScale = 1.5, -- agrandissement de la zone de clic sur PC
}

-- Paliers d'attaque : le plus haut palier dont une condition est remplie (doc 02 §8)
Launch.AttackTiers = {
	{ Tier = 2, MinOneIn = 100, MinLuck = 50 },
	{ Tier = 3, MinOneIn = 1_000, MinLuck = 500 },
	{ Tier = 4, MinOneIn = 10_000, MinLuck = math.huge }, -- le palier 4 ne vient que de la cote
}

return Launch
