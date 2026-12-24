--!strict
-- Panneau de rappel du lobby (doc 13 §4) : il ouvre la fenêtre « me prévenir » de Roblox pour le prochain event publié
-- sur la page du jeu, et donne une petite récompense, une fois par rendez-vous (Shared/SeasonMath.next).
-- Roblox refuse un rappel dès que l'event a commencé : le panneau n'existe qu'avant.

local Reminder = {}

-- Config/Quests, Reward : suit le revenu du joueur, avec un minimum pour un débutant
Reminder.Reward = { Minutes = 10, Floor = 180, Least = 1_500 }

-- Devant la bande de lancement, à droite : visible des bases sans cacher le coffre gratuit ni le milieu du canyon
Reminder.X = 20
Reminder.Z = 14
Reminder.Yaw = -8 -- tourné vers le milieu des bases
Reminder.PromptDistance = 15
Reminder.ClaimDistance = 40 -- vérifié par le serveur (studs)
Reminder.Poll = 60 -- secondes entre deux lectures des events du jeu

Reminder.Board = {
	Width = 10, -- affiche (studs)
	Height = 6.4,
	Bottom = 3, -- du sol au bas de l'affiche
	Frame = 0.6, -- bord rouge autour
	Post = { Width = 1.3, Blocks = 9 }, -- poteaux en sucre d'orge : cubes rouges et blancs
	Colors = {
		Red = "#E3263A",
		White = "#FFFFFF",
		Frame = "#B51E30",
		Gold = "#FFC233",
		Snow = "#EAF4FF",
	},
	-- Neige sur le toit : X, largeur, hauteur
	Snow = { { -3.6, 3.8, 0.9 }, { -0.4, 3, 0.6 }, { 3.2, 4.6, 1 }, { -3.9, 2, 1.4 }, { 3.8, 2.2, 1.5 } },
	-- Cadeaux posés au pied (Assets/Christmas) : X, Z, taille
	Gifts = {
		{ Name = "GiftRed", X = -4.4, Z = -2.4, Size = 2.5 },
		{ Name = "GiftGold", X = 4.6, Z = -2.2, Size = 2.1 },
	},
}

return Reminder
