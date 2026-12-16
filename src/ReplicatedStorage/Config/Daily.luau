--!strict
-- Récompenses du jour (doc 02 §14) : une par jour de connexion, sept jours, puis on recommence au jour 1. Elles suivent
-- la progression du joueur, comme les coffres de Kitsu (Config/Quests, Reward). Un jour raté ramène au jour 1.
-- Même jour que les quêtes : minuit UTC pour tous (Quests.DaySeconds), à l'heure du serveur.

local Daily = {}

Daily.Days = {
	{ Minutes = 10, Floor = 150, Least = 1_000 }, -- argent
	{ Egg = "DailySmall" }, -- demande de Chouaib : un œuf dès le lendemain
	{ LuckySlash = 1 },
	{ Minutes = 30, Floor = 480, Least = 5_000 },
	{ Boost = 900 }, -- x2 Range, en secondes de jeu
	{ LuckySlash = 2 },
	{ Egg = "Daily" }, -- le géant
}

Daily.MissedAllowed = 0 -- jours ratés de suite qui ne cassent pas la série

-- Le panneau s'ouvre seul, une fois par connexion, quand l'écran est libre depuis tant de secondes.
-- Calm : moins que les offres Robux (Products.Moments.Popup), pour que le cadeau passe avant
Daily.Popup = { Calm = 0.75, AfterTutorial = 20 }

return Daily
