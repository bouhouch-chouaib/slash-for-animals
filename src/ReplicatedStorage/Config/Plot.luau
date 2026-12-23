--!strict
-- Plot, revenu, revente, argent de départ (doc 05 §8, doc 02 §10).

local Plot = {}

Plot.StartCash = 15 -- argent reçu au tout début (tutoriel)

-- Niveaux de la base : animaux posés au plus, et prix du passage à ce niveau : Savane, Toundra, Ruines, Japon féodal
-- (rééquilibrés le 17 déc., doc 05 §8). Chaque niveau a son modèle (Builders/WorldBuilder/PlotBases, couleurs : Config/PlotBases) et
-- son nom (Strings, Base.<Id>). Les places sont sauvegardées (PlotSlots) : le niveau s'en déduit.
-- Depth : longueur de la base, du portillon au fond (studs). Chaque niveau l'agrandit vers l'arrière, sur l'herbe laissée
-- libre derrière les bases (23 déc., demande de Chouaib) ; la façade et le portillon ne bougent pas
export type Level = { Id: string, Slots: number, Price: number, Depth: number }
Plot.Levels = {
	{ Id = "Pen", Slots = 8, Price = 0, Depth = 38 },
	{ Id = "Ranch", Slots = 10, Price = 80_000, Depth = 46 },
	{ Id = "Manor", Slots = 12, Price = 20e9, Depth = 54 },
	{ Id = "Palace", Slots = 14, Price = 60e15, Depth = 62 },
	{ Id = "Celestial", Slots = 16, Price = 7e24, Depth = 70 },
} :: { Level }
Plot.StartSlots = Plot.Levels[1].Slots

-- Amélioration : le nouveau modèle sort du sol pièce par pièce, du portillon vers le fond (BaseController)
Plot.Upgrade = {
	PromptDistance = 9, -- du panneau (studs)
	ClickDistance = 40, -- le prix du panneau se clique aussi, de plus loin que la touche E (studs)
	FreshSeconds = 4, -- une base achetée il y a plus longtemps apparaît sans spectacle
	Seconds = 0.45, -- montée d'une pièce
	Sweep = 0.9, -- du portillon au fond
	Climb = 0.5, -- du bas vers le haut
	Tall = 16, -- hauteur où la montée finit (studs)
	Puffs = 8,
	PuffCubes = 4,
	Dust = "#F4EBD8",
}

Plot.SellSeconds = 60 -- prix de revente = 60 s du revenu de l'animal
Plot.IncomeTick = 1 -- le revenu tombe chaque seconde
-- Hors ligne, les animaux posés continuent de rapporter (OfflineService)
Plot.Offline = {
	Share = 1, -- part du revenu normal
	MaxSeconds = 12 * 3600, -- une absence ne paie pas au-delà
	PanelSeconds = 60, -- plus courte : versée sans panneau
}
Plot.CoinPopEvery = 5 -- « +$X » au-dessus du plot toutes les 5 s

-- Animal en main (doc 02 §10) : le joueur le porte au-dessus de sa tête, bras levés, jusqu'à le poser dans sa base
Plot.Hold = {
	-- Pose des bras, en degrés : x vers l'avant (+ lève le bras), y, z
	Arms = {
		RightShoulder = { 172, 0, 10 },
		LeftShoulder = { 172, 0, -10 },
		RightElbow = { 12, 0, 0 },
		LeftElbow = { 12, 0, 0 },
		RightWrist = { 0, 0, 0 },
		LeftWrist = { 0, 0, 0 },
	},
	RaiseSeconds = 0.18, -- les bras se lèvent
	PalmGap = 0.35, -- ses pattes sont juste au-dessus des mains (studs)
	Sway = { Degrees = 5, Speed = 9, Lean = 7, Ease = 8 }, -- il ballotte en courant, et penche en arrière
	AppearSeconds = 0.3,
}

-- Pose : un cercle au sol montre où il ira (sous la souris dans la base, sinon devant le joueur)
Plot.Place = {
	Reach = 29, -- à cette distance de sa clôture, on peut poser (studs)
	ServerSlack = 12, -- marge du serveur (latence)
	Margin = 2, -- entre le cercle et la clôture
	MouseMargin = 7, -- la souris peut dépasser la clôture d'autant : le cercle reste au bord
	Ahead = 9, -- sans souris sur la base : devant le joueur
	ArmSeconds = 0.35, -- un clic ne compte pas tout de suite après la prise en main
	Circle = { Min = 4.5, Most = 18, Share = 1.5, Follow = 22, Pulse = 0.06 }, -- diamètre : part de sa longueur
	-- Il saute des mains jusqu'au cercle
	Toss = { Seconds = 0.5, Height = 5, HeightShare = 0.25, Dust = 12, Cube = 0.6, Color = "#F4EBD8" },
}

-- Les animaux posés se promènent où ils veulent dans la clôture (Shared/Roam), à leur façon (Config/AnimalMoves)
Plot.Roam = {
	Margin = 0.8, -- entre l'animal et la clôture (studs)
	MinRoom = 5, -- …mais un colosse a toujours de quoi marcher autour du centre : il dépasse un peu
	Leap = 0.6, -- un bond ne dépasse pas cette part de leur espace : un sauteur géant fait des bonds plus courts
	Pace = 0.6, -- part de leur allure du couloir : ils flânent
	MaxSpeed = 9, -- même l'Autruche, même en pleine course (studs/s)
	EnterSpeed = 12, -- il entre derrière le joueur
	Stop = { 1, 2.5 }, -- arrêt de ceux qui ne s'arrêtent jamais dans le couloir (secondes)
	StopMult = 1.7, -- ils s'arrêtent plus longtemps que dans le couloir
	TurnDegrees = 170, -- demi-tour par seconde, pour un animal de 6 studs (les géants tournent plus lentement)
	Accel = 4,
	Tries = 6, -- endroits comparés avant de partir : il choisit le plus dégagé
	Touch = 0.6, -- deux animaux s'approchent jusqu'à cette part de leurs demi-longueurs
	Crowd = 0.5, -- …sans jamais exiger plus que cette part de leur espace : les colosses se frôlent
	Under = 2, -- un animal tant de fois plus petit passe sous l'autre
	TripSeconds = 9, -- au-delà, il s'arrête où il est
	Patience = 4, -- route barrée tant de fois de suite : il passe quand même
}

-- Réglage « Petits animaux » : chez ce joueur, aucun animal de base ou porté ne dépasse cette hauteur
Plot.SmallAnimals = {
	Height = 3.5, -- studs (un joueur en fait 5)
	PerSecond = 5, -- vitesse du changement de taille : le plus gros rapetisse en 0,4 s
}

-- Un grand animal entre la caméra et le joueur devient transparent (chez ce joueur)
Plot.SeeThrough = {
	MinHeight = 7, -- les plus petits ne cachent rien (studs)
	Reach = 0.8, -- part de sa demi-longueur qui compte
	HeldEyes = 4, -- porté au-dessus de la tête : des pieds de l'animal au buste du joueur
	Fade = 0.75,
	PerSecond = 4,
}

Plot.AnimalLabelDistance = 150 -- au-delà, les étiquettes et l'Idle des animaux posés sont coupés (doc 06 §5)

return Plot
