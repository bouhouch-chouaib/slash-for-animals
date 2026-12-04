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

Plot.AnimalLabelDistance = 150 -- au-delà, les étiquettes et l'Idle des animaux posés sont coupés (doc 06 §5)

return Plot
