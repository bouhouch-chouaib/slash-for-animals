--!strict
-- La flamme du jour (doc 02 §14, idée de Chouaib du 27 déc.) : chaque jour, un œuf mystère éclot devant la base du
-- joueur. Le faire éclore ravive sa flamme : un jour de plus. Plus elle dure, plus l'œuf est rare, et plus elle augmente
-- tout ce qu'il gagne. Même jour que les quêtes : minuit UTC pour tous (Quests.DaySeconds), à l'heure du serveur.
-- L'œuf devant la base : Config/BaseEgg. Ce qu'il contient : Config/Quests, Eggs. Ses couleurs : Theme.Daily.Eggs.

export type Egg = {
	Id: string, -- Quests.Eggs et Theme.Daily.Eggs
	Every: number?, -- grand œuf : tous les tant de jours…
	From: number?, -- …sinon, l'œuf de tous les jours à partir de celui-là
	Look: string?, -- œuf de la scène d'éclosion (Assets/Eggs) ; nil : celui de l'animal
}

local Daily = {}

-- Un jour raté affaiblit la flamme sans l'éteindre : elle perd tant de jours, sans jamais descendre sous le premier
Daily.Weaken = 2

-- Le gel (idée d'Alexandre, 2 janv. 2027) : le premier jour raté ne fait pas reculer la flamme. Un seul en réserve, donné
-- d'avance ; une fois servi, il revient après tant d'œufs ouverts sans rater un jour, celui du retour compris
Daily.FreezeDays = 3

-- Le premier qui convient au jour de la flamme. Un grand œuf n'est donné qu'une fois par jour de flamme atteint :
-- la laisser faiblir puis la remonter ne le redonne pas (Daily.Best dans la sauvegarde)
Daily.Eggs = {
	{ Id = "FlameDiamond", Every = 30, Look = "DiamondEgg" },
	{ Id = "FlameRainbow", Every = 14, Look = "RainbowEgg" },
	{ Id = "FlameGiant", Every = 7 },
	{ Id = "FlameWild", From = 15 },
	{ Id = "FlameHot", From = 5 },
	{ Id = "FlameWarm", From = 3 },
	{ Id = "FlameSpark", From = 1 },
} :: { Egg }

-- Bonus d'argent et de Range tant que la flamme en est à ce jour, ou plus loin
Daily.Bonus = {
	{ From = 1, Share = 0 },
	{ From = 2, Share = 0.1 },
	{ From = 3, Share = 0.15 },
	{ From = 5, Share = 0.2 },
	{ From = 7, Share = 0.3 },
	{ From = 14, Share = 0.4 },
	{ From = 30, Share = 0.5 },
}

Daily.Page = 30 -- jours d'une frise ; au-delà, la suivante commence

-- L'écran s'ouvre seul, une fois par connexion, quand l'œuf est prêt et l'écran libre depuis tant de secondes. Moins que
-- les offres Robux (Products.Moments.Popup), pour que le cadeau passe avant
-- First : il s'ouvre aussi une seule fois après le tutoriel, sa deuxième prise posée, pour qu'il voie l'œuf de demain
Daily.Popup = { Calm = 0.75, First = 1 }

return Daily
