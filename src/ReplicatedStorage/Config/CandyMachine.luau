--!strict
-- Machine du pôle Nord (doc 13 §6) : contre des sucres d'orge, un animal y passe et ressort en « Sucre d'orge » (revenu :
-- Rolls.CandyMult ; rayures : MutationGlow.Candy). Prise dans la glace jusqu'à l'étape 2 de l'event. Elle est posée par
-- Config/Season.Props. Distances en studs, temps en secondes ; dans le repère de la machine, elle regarde vers -Z,
-- l'entrée est du côté -X, la sortie du côté +X.

local CandyMachine = {}

CandyMachine.Season = "Christmas"
CandyMachine.Stage = 2 -- étape de l'event où elle dégèle
CandyMachine.Prop = "NorthPoleMachine"
CandyMachine.Cost = 60 -- sucres d'orge : environ une heure de jeu

CandyMachine.Front = 9 -- le joueur se tient devant, à cette distance du centre
CandyMachine.PromptDistance = 13
CandyMachine.LeaveDistance = 24 -- s'éloigner de la machine ferme le menu
CandyMachine.ServerDistance = 34 -- vérifié par le serveur, avec de la marge

-- Panneau au-dessus d'elle
CandyMachine.Sign = { Height = 22.4, Width = 20, Tall = 5, MaxDistance = 170 }

-- Le dégel, vu par ceux qui sont là à l'heure
CandyMachine.Thaw = { Seconds = 3.2, Shake = 0.1, Drops = 26, Steam = "#EAF8FF" }

-- La scène : il monte sur le tapis, la machine s'emballe, un silence, puis il jaillit de l'autre côté
CandyMachine.Scene = {
	HideRadius = 60, -- joueurs cachés autour
	Animal = { Belt = 3.3, Long = 4.6, Shown = 7 }, -- hauteur (et longueur) sur le tapis, puis hauteur devant nous
	-- Il attend au sol, saute sur le tapis, entre ; ressort et se pose devant
	Wait = { -11, 0, -5.5 },
	Belt = { -8.4, 3.2, 0 },
	Inside = { -3.4, 3.2, 0 },
	Exit = { 6, 4.6, 0 },
	Land = { 6.2, 0, -14 },
	Stack = { 0, 19.6, 0 }, -- bouche de la cheminée : les sucres d'orge y tombent, la vapeur en sort
	-- Caméra : sa place et ce qu'elle regarde : près du tapis quand il entre, face à la chaudière qui s'emballe, puis
	-- devant l'animal
	From = { Eye = { -8, 6, -14.5 }, At = { -7.6, 4, 0 }, Fov = 50 },
	PassAt = 1.35,
	PassSeconds = 0.6,
	Front = { Eye = { -2, 8, -31 }, At = { -0.5, 9, 0 }, Fov = 48 },
	Push = { Eye = { 1, 8, -27 }, At = { 0, 9, 0 }, Fov = 46 },
	Reveal = { Eye = { 0, 5, -31 }, At = { 2.4, 4.3, -14 }, Fov = 44 },

	JumpAt = 0.35,
	JumpSeconds = 0.45,
	JumpHeight = 4,
	RideAt = 1.05,
	RideSeconds = 0.75,
	Pour = { At = 1.65, Canes = 12, Every = 0.07, Seconds = 0.6, Size = 2.4, Rise = 5 },
	-- Coups de la chaudière, de plus en plus serrés ; elle bondit à chacun
	Beats = { 1.9, 2.45, 2.9, 3.25, 3.53, 3.75, 3.92 },
	Beat = { Seconds = 0.24, Height = 0.5, Tilt = 2.4, Swell = 0.045, Shake = 0.16 },
	HushAt = 4.1,
	BurstAt = 4.42,
	FlySeconds = 0.62,
	FlyHeight = 5,
	SwingSeconds = 0.55, -- la caméra passe de la machine à l'animal
	TextAt = 5.2,
	TextSpot = { 0.69, 0.84 }, -- milieu du bas du texte, à côté de l'animal et au-dessus de la bande noire
	SkipAt = 5.6, -- dès là, un clic termine
	Seconds = 8.2,
	Colors = { "#E3263A", "#FFFFFF" },
}

return CandyMachine
