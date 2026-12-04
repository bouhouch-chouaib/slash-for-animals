--!strict
-- Plot, revenu, revente, argent de départ (doc 05 §8, doc 02 §10).

local Plot = {}

Plot.StartCash = 15 -- argent reçu au tout début (tutoriel)
Plot.StartSlots = 8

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
	PulseSeconds = 0.6, -- l'emplacement libre le plus proche pulse
	PulseColor = "#FFD23F",
}

Plot.AnimalLabelDistance = 150 -- au-delà, les étiquettes et l'Idle des animaux posés sont coupés (doc 06 §5)

return Plot
