--!strict
-- Kitsu, le gardien des quêtes du jour (doc 02 §14) : comment il bouge chez le joueur. Angles en degrés, temps en
-- secondes. Sa place dans le hub est dans Config/World (Hub.Quests).

local QuestGiver = {}

QuestGiver.ShowDistance = 130 -- plus loin, il ne bouge plus (studs)
QuestGiver.LookDistance = 45 -- il suit des yeux le joueur jusque-là
QuestGiver.GreetDistance = 22 -- il salue quand on arrive
QuestGiver.GreetAgain = 25 -- pas deux saluts en moins de tant de secondes

QuestGiver.Breath = { Seconds = 2.6, Body = 1.6, Head = 1.2, Arm = 3 }
QuestGiver.Tail = { Seconds = 2.2, Base = 12, Tip = 18, Lag = 0.35 } -- Lag : retard du bout, en part de tour
QuestGiver.Ear = { Every = { 2.5, 6 }, Seconds = 0.22, Angle = 16 }
QuestGiver.Look = { Yaw = 50, Pitch = 18, Speed = 6, Lean = 0.22 } -- Lean : part du regard que suit le buste

QuestGiver.Wave = { Seconds = 1.7, Raise = 150, Swing = 16, Times = 4 }
QuestGiver.Talk = { Seconds = 1.4, Nod = 7, Arm = 24, Frequency = 2.4 }
QuestGiver.Cheer = { Seconds = 0.9, Jumps = 2, Height = 1.7, Raise = 160 }

-- « ! » au-dessus de sa tête quand un coffre attend
QuestGiver.Mark = { Size = 2.1, Gap = 1.5, Bob = 0.28, BobSeconds = 1.3, MaxDistance = 220 }

-- Coffre gratuit fermé : il sautille de temps en temps
QuestGiver.ChestHop = { Every = 3.4, Seconds = 0.55, Height = 0.4, Roll = 5, Lid = 9, ShowDistance = 110 }

QuestGiver.LetterSeconds = 0.022 -- sa bulle s'écrit lettre par lettre

-- Pendant l'event de Noël (doc 13 §5), chez le joueur : le Père Noël à la place de Kitsu, un chalet à la place de son
-- panneau. Modèles : ReplicatedStorage/Assets/Christmas ; absents, Kitsu reste. Sign : hauteur du nom flottant
QuestGiver.Santa = {
	Model = "Santa",
	Height = 8.8,
	Laugh = { 45, 110 }, -- « Ho ho ho ! » au loin, au hasard entre ces deux durées (secondes)
	House = { Model = "SantaChalet", X = -43, Z = 3.2, Yaw = 180, Height = 17.35, Sign = 19.2 },
}

-- Pendant le Nouvel An (doc 14 §11), le Professeur Minuit à la place de Kitsu. Modèle : tools/sculpt/install_giver.lua ;
-- absent, Kitsu reste. Son bras gauche tient son sceptre : Free le laisse en bas quand il est content. Raise : hauteur du
-- bras droit, déjà plié
QuestGiver.Professor = {
	Model = "ProfessorMidnight",
	Height = 9.6,
	Raise = 70,
	Free = 14,
	Picture = 9, -- hauteur du modèle dans le menu
}

return QuestGiver
