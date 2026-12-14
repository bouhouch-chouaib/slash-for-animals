--!strict
-- Plot, revenu, revente, argent de départ (doc 05 §8, doc 02 §10).

local Plot = {}

Plot.StartCash = 15 -- argent reçu au tout début (tutoriel)
Plot.StartSlots = 8 -- animaux posés au plus, sans place attitrée : ils se promènent

Plot.Expansions = {
	{ From = 8, To = 10, Price = 20_000 },
	{ From = 10, To = 12, Price = 40e6 },
	{ From = 12, To = 14, Price = 80e9 },
}

Plot.SellSeconds = 60 -- prix de revente = 60 s du revenu de l'animal
Plot.IncomeTick = 1 -- le revenu tombe chaque seconde
Plot.CoinPopEvery = 5 -- « +$X » au-dessus du plot toutes les 5 s

-- Animal capturé : il suit le joueur jusqu'à son plot (doc 02 §10, doc 07 §D)
Plot.Carry = {
	CheckSeconds = 0.2, -- le serveur regarde si le joueur est entré dans son plot
	InsideMargin = 1, -- il doit avoir passé la clôture d'autant (studs)
	InsideHeight = 12, -- et être à peu près au niveau du sol du plot
	Gap = 3.5, -- distance entre le joueur et l'animal, puis d'un animal au suivant (studs)
	MaxShown = 6, -- au-delà, les plus anciens ne sont plus affichés (ils sont quand même posés)
	HopHeight = 0.6, -- petit saut en trottant (studs)…
	HopsPerStud = 0.18, -- …tous les ~5 studs
	AppearSeconds = 0.3,
	HoldSeconds = 45, -- un animal tout juste capturé reste caché au plus ce temps, le temps de sa cinématique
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

-- Réglage « Petits animaux » : chez ce joueur, aucun animal de base ou suiveur ne dépasse cette hauteur
Plot.SmallAnimals = {
	Height = 3.5, -- studs (un joueur en fait 5)
	PerSecond = 5, -- vitesse du changement de taille : le plus gros rapetisse en 0,4 s
}

-- Un grand animal entre la caméra et le joueur devient transparent (chez ce joueur)
Plot.SeeThrough = {
	MinHeight = 7, -- les plus petits ne cachent rien (studs)
	Reach = 0.8, -- part de sa demi-longueur qui compte
	Fade = 0.75,
	PerSecond = 4,
}

Plot.AnimalLabelDistance = 150 -- au-delà, les étiquettes et l'Idle des animaux posés sont coupés (doc 06 §5)

return Plot
