--!strict
-- Plateforme, jauge 0–25, modes Lancer et Sniper, paliers d'attaque (doc 05 §6, doc 02 §4 à §8).

local Launch = {}

-- Modes ouverts au joueur. Un mode fermé garde sa tuile, avec la pastille « bientôt ».
Launch.Modes = { Throw = true, Sniper = true } :: { [string]: boolean }

Launch.Gauge = {
	Max = 25, -- fin de la jauge
	PowerMax = 20, -- valeur qui donne 100 % de la Range
	SweepTime = 1.2, -- temps pour traverser toute la barre à la vitesse normale (s)
	ExceptionalWidth = 0.12, -- part de la hauteur de la barre occupée par 20 → 25
	ExceptionalSpeed = 1.6, -- vitesse du curseur dans cette zone (×)
	LeadSeconds = 0.3, -- le curseur part ce délai après la demande : client et serveur démarrent ensemble
	MaxSeconds = 60, -- au-delà, la jauge est annulée ; le client en redemande une avant
	ArmSeconds = 0.15, -- un appui plus tôt après le départ du curseur est ignoré (clic en arrivant)
	RetrySeconds = 0.3, -- le serveur a refusé (bande, délai entre deux lancers) : nouvel essai après ça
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
	Window = 2.0, -- temps pour appuyer (s)
	DistanceMult = 1.10, -- distance en plus si réussi, même plafond
	MinGain = 2, -- pas de rebond proposé s'il ferait gagner moins que ça (studs)
	FlightSeconds = 0.6, -- la lame repart ce temps-là plus loin
}

-- Mode Lancer : déroulé compté par le serveur (un client modifié ne peut pas l'accélérer)
Launch.Throw = {
	-- Les rouleaux de chance d'abord (doc 07 §B1), puis le geste et le vol, selon la lame et la jauge (Config/LancerTiers)
	WindupSeconds = 1.9, -- du clic sur la jauge au début du geste, au moins
	ResolveLead = 0.3, -- le client demande le résultat un peu avant l'impact, pour l'avoir à temps
	FlightMin = 1.5, -- durée du vol pour un lancer au pied de la base (s)…
	FlightMax = 2.5, -- …et pour un lancer au fond de la 3ᵉ zone (Launch.Lane)
	LateralSpread = 0.55, -- la lame tombe dans cette part de la demi-largeur du couloir
	ResolveGrace = 0.5, -- tolérance réseau sur les délais (s)
	ResolveTimeout = 6, -- sans nouvelles du client après le vol, le serveur conclut seul (s)
	Cooldown = 0.5, -- entre la fin d'un lancer et la jauge suivante (s)
}

-- Spectacle côté client (aucun effet sur le résultat)
Launch.Show = {
	-- Sur la bande : caméra basse derrière l'épaule droite, le perso à gauche, la jauge à droite.
	-- Distances depuis le centre du perso (studs), angles en degrés (vers le bas, vers la gauche)
	GaugeCamera = {
		Side = 1.9,
		Height = 3,
		Back = 4.4,
		Pitch = 18,
		Yaw = 5.3,
		Fov = 70,
		TweenSeconds = 0.45, -- retour de la caméra après un lancer
	},
	-- Scène de préparation, entre le passage de la ligne et la jauge (doc 07 §A). Distances en studs
	-- depuis le centre du perso, angles en degrés autour de lui (0 : en face, 90 : son flanc gauche)
	Prep = {
		FadeSeconds = 0.14, -- chaque fondu au noir
		BlackSeconds = 0.1, -- noir complet entre deux plans
		Seconds = 2.05, -- toute la scène, fondus compris
		HideRadius = 9, -- les autres joueurs aussi près du centre de la bande sont cachés à l'écran (studs)
		TossAt = 0.7, -- la lame part en l'air…
		TossSeconds = 0.68, -- …et retombe dans la main
		TossHeight = 5.5,
		TossTurns = 2, -- tours entiers : elle revient dans le bon sens
		WindSeconds = 0.3, -- élan du bras avant de la lancer
		AimSeconds = 0.12, -- rattrapée, elle pointe vers le couloir
		TurnAt = 1.05, -- la caméra quitte la face pour le côté, jusqu'à la lame rattrapée
		Follow = 0.8, -- part du regard qui suit la lame en l'air
		FollowSeconds = 0.2,
		Push = 0.6, -- la caméra avance un peu pendant la scène
		Front = { Angle = -10, Distance = 11, Height = -1.2, LookY = 0.3, Fov = 55 },
		Side = { Angle = 66, Distance = 10.5, Height = 0.6, LookY = -0.1, Ahead = 2, Fov = 55 },
		Light = { Brightness = 1.1, Range = 22 }, -- lumière d'appoint à la caméra : il est à contre-jour
		Shake = { Amplitude = 0.12, Seconds = 0.2 },
		Burst = { Count = 8, Size = 0.22 },
		SkipAfter = 0.35, -- un appui plus tôt ne passe pas la scène (le joueur courait encore)
		ExitDistance = 7, -- en quittant, le perso est posé à cette distance de la bande, côté hub
	},
	ResultSeconds = 0.9, -- la valeur de jauge reste affichée, puis la jauge laisse la place aux dés
	Arc = { Min = 4, Max = 8 }, -- hauteur de la cloche au-dessus de la main (studs), selon la distance
	-- Bandeau du biome : ceux qu'on traverse, puis celui d'arrivée, `LeadSeconds` avant la fin du vol. `Bump` : quand
	-- un nom en remplace un autre, le bandeau repart de ces px plus haut
	Banner = { InSeconds = 0.25, StaySeconds = 1, OutSeconds = 0.2, LeadSeconds = 0.5, HoldSeconds = 0.22, Bump = 26 },
	SpeedLines = { Count = 10, EverySeconds = 0.06 },
	Rebound = { SlowMo = 0.25, HopHeight = 3.5, RockBefore = 5, DropSeconds = 0.3, Arc = 3 },
	Reveal = {
		Seconds = 2.2, -- l'animal touché reste à l'écran
		PopSeconds = 0.25,
		Camera = { Side = 4, Height = 3, Back = 9, TweenSeconds = 0.35 },
	},
	-- Mur rouge à la limite de la Range (Launch.Wall), avec « RANGE MAX » au-dessus. Mesures en studs
	Marker = {
		Height = 24,
		Thickness = 0.5,
		LabelHeight = 28,
		Pane = 0.3, -- transparence du mur au sol ; il s'efface vers le haut
		Rail = 0.9, -- trait lumineux au sol et sur les bords
		Stripe = { Width = 5, Gap = 5, Transparency = 0.72, Speed = 3 }, -- bandes en biais qui défilent (studs, studs/s)
	},
}

-- Limite de la Range : un peu après le point où l'on tombe à pleine puissance, pour qu'une paire de portes au moins
-- soit toujours à portée. En Sniper, un animal au-delà est « trop loin ». Slack : tolérance du serveur (studs)
Launch.Wall = { Ahead = 16, Slack = 4 }

-- Durée du vol et cloche de la lame : au plus grand dès la fin de la 3ᵉ zone, sinon les premiers vols seraient trop
-- courts. Les paliers d'animation, eux, suivent la lame et la jauge (Launch.ShowTiers). Au-delà, jusqu'à FarSeconds de plus
-- au bout du dernier biome, le temps de voir défiler les biomes.
Launch.Lane = { ShowZones = 3, FarSeconds = 1.5 }

-- Animaux du couloir : ils sortent d'une porte et traversent jusqu'à celle d'en face, les mêmes pour tous les joueurs
-- (Shared/LaneTraffic). En Sniper, ce sont eux qu'on vise. Rolls.DoorPairs dit lesquels passent à chaque porte, les
-- poids de Config/Rolls à quelle fréquence ; chacun a sa façon de traverser (Config/AnimalMoves).
Launch.Ambient = {
	Flow = 0.34, -- départs par seconde, par paire de portes
	SceneRadius = 26, -- mode Lancer : les autres s'arrêtent à cette distance de l'animal frappé (studs)
	ActiveDistance = 260, -- biome à moins de cette distance de la caméra : ses animaux y sont
	SleepDistance = 400, -- plus loin que ça, on les enlève
}

Launch.Sniper = {
	-- Visée sans limite de temps (17 déc., demande d'Alexandre) : le joueur vise tant qu'il veut, et peut annuler
	-- (bouton RETOUR, retour au hub sans capture). Les animaux gardent leur vitesse normale.
	FocusSeconds = 7, -- durée de la lente avancée du point de vue pendant la visée (s) ; il s'arrête ensuite. Ne limite plus le choix
	AimIdleSeconds = 180, -- visée laissée sans tir ni annulation : annulée d'office après ce temps (s), comme RETOUR
	TimeoutPick = "Uniform", -- sans clic : animal au hasard parmi ceux à portée devant le joueur
	AimAssistPx = 80, -- rayon de l'aimant de visée (mobile, manette), en px à 1080p
	PcHitboxScale = 1.5, -- agrandissement de la zone de clic sur PC
	-- Visée au doigt (23 déc.) : on glisse pour bouger le viseur, on tape pour tirer
	Finger = {
		Gain = 1.35, -- le viseur parcourt autant de fois le chemin du doigt
		TapSeconds = 0.35, -- un toucher plus court que ça…
		TapPx = 14, -- …et qui bouge moins que ça est un tir
		Keep = 1.25, -- l'animal visé est lâché au-delà de cette part de l'aimant
		Switch = 0.75, -- un autre animal ne prend la place que s'il est nettement plus près (part de la distance)
		DragPull = 0.6, -- pendant le glissé, l'aimant ne tire le viseur que d'autant : on le voit bouger
		Pull = 18, -- vitesse de l'aimant (par seconde)
	},
	MinHitPx = 26, -- rayon minimal de la zone de clic d'un animal lointain, en px à 1080p

	-- Déroulé compté par le serveur (un client modifié ne peut ni l'accélérer ni le rallonger)
	-- L'élan avant le décollage dépend de la lame et de la jauge : Config/DashTiers.Windup
	FlightMin = 1.3, -- durée du saut jusqu'au point de concentration, au pied de la base (s)…
	FlightMax = 2.4, -- …et au fond de la 3ᵉ zone (Launch.Lane)
	LateralSpread = 0.25, -- le point d'arrivée tombe dans cette part de la demi-largeur du couloir
	SelectGrace = 0.5, -- tolérance réseau sur le chrono (s)
	SelectTimeout = 4, -- marge de plus après AimIdleSeconds : sans nouvelles du client, le serveur annule seul (s)
	-- Après le choix, le serveur ramène le joueur à son plot au plus tard (s) : plus long que la
	-- plus longue cinématique (dés, palier 5, mutation, œuf, 6 crans de taille, révélation laissée
	-- sans clic ; vérifié par CaptureTest)
	ReturnTimeout = 46,
	Cooldown = 0.5, -- entre le retour au plot et la jauge suivante (s)

	-- Point de vue du mode concentration : au-dessus et en arrière du point d'arrivée, assez large pour voir
	-- plusieurs paires de portes
	Focus = {
		Back = 56, -- recul par rapport au point d'arrivée (studs)…
		Height = 25, -- …et hauteur au-dessus du sol du couloir (sous les arches)
		MinAdvance = 0.5, -- saut très court : on avance quand même d'autant depuis la bande
		GlideForward = 12, -- pendant la visée, le joueur avance encore de ça…
		GlideDrop = 4, -- …et descend de ça
		LookAhead = 18, -- le regard vise un peu au-delà du point d'arrivée
		Fov = 56, -- champ vertical en 1re personne
	},

	-- Barre de recul (22 déc., demande de Chouaib) : pendant la visée, le joueur ramène son point de vue en arrière
	-- pour prendre un animal d'un biome déjà passé, jusqu'au tout premier (23 déc.)
	Rewind = {
		MinEye = 4, -- jamais plus près de l'entrée du couloir (studs)
		Ahead = 150, -- reculé, un animal tiré au hasard est pris au plus à cette distance devant lui (studs)
	},
}

-- Spectacle du mode Sniper côté client (aucun effet sur le résultat) ; décollage : Config/DashConfig ;
-- visée et verrouillage : Config/SniperFocus
Launch.SniperShow = {
	ChaseCamera = { Back = 12, Height = 3.5, LookAhead = 14, Roll = 6 }, -- caméra derrière le joueur
	EyeHeight = 1.5, -- des pieds de la racine du perso aux yeux (studs)
	DiveSeconds = 0.5, -- le joueur fond sur l'animal
	BodyShowDistance = 7, -- le corps réapparaît quand la caméra s'en est éloignée d'autant (studs)
	Stand = { Back = 1.5, Side = 4 }, -- où le joueur se pose : un peu avant l'œuf, à côté de lui
}

-- Fin d'une capture, dans les deux modes (doc 07 §D) : noir, le joueur est devant sa base avec l'animal dans les mains
Launch.Return = {
	FadeSeconds = 0.3,
	WaitSeconds = 8, -- attente de la téléportation, au plus, avant de rouvrir l'image…
	RetrySeconds = 2, -- …en la redemandant au serveur à ce rythme
	StreamSeconds = 1, -- le serveur attend au plus ce temps que le hub soit rechargé, puis le ramène
	PrizeSeconds = 1, -- puis de l'animal dans les mains
	BlackSeconds = 0.25, -- les bras se lèvent avant que l'image revienne
	Slack = 8, -- il est rentré quand il est à cette distance de sa base (studs)
	-- Caméra derrière lui, tournée vers sa base. Elle recule pour que l'animal tienne à l'écran :
	-- (sa hauteur + Body) × PerStud, entre Back et Most (studs)
	Camera = { Back = 14, Most = 45, Body = 6, PerStud = 1.3, Height = 7, LookHeight = 3, LookAhead = 12 },
}

-- Paliers du spectacle (doc 02 §8 ; demande de Chouaib du 17 déc.) : la lame et la jauge décident. Les 25 lames donnent le
-- palier de départ, un de plus toutes les `Blades` lames ; une jauge arrêtée avant `Weak` en enlève un,
-- l'EXCEPTIONNEL en ajoute un (GaugeMath.showTier). Le même numéro choisit le geste et le vol du Lancer
-- (Config/LancerTiers), le décollage du Sniper (Config/DashTiers) et l'attaque (5 : l'apocalypse, Config/Apex).
Launch.ShowTiers = {
	Blades = 5,
	Weak = 15,
	Count = 5,
	-- Les animaux d'événement ne sont d'aucun biome : toujours la plus grande attaque, où qu'ils passent
	EventRarities = { Weather = true, Mystery = true } :: { [string]: boolean },
}

-- Toast de capture (doc 07 §D) : à partir de ces cotes, « QUELLE CHANCE ! », puis annonce à
-- tout le serveur
Launch.Catch = { LuckyOneIn = 1_000, AnnounceOneIn = 10_000 }

-- Réglage « Distance visée » (doc 02 §4, doc 04 §4.7)
Launch.TargetRange = {
	StepsPerBiome = 5, -- crans du curseur dans chaque biome
	-- Les flèches visent ce point du biome : loin (animaux plus rares), mais assez en retrait pour que
	-- l'EXCEPTIONNEL et le REBOND réunis n'en fassent pas sortir (vérifié par LaunchTest)
	BiomeAim = 0.7,
}

return Launch
