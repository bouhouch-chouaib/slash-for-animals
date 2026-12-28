--!strict
-- Tutoriel du nouveau joueur (doc 02 §15) : les étapes, ce qu'il attrape, et les flèches qui le guident.
-- Le serveur fait avancer l'étape (TutorialService) d'après ce que le joueur a vraiment fait ; le client montre le
-- chemin (TutorialController). Calculs : Shared/TutorialMath. Textes : Shared/Strings, clés « Tutorial.* ».

local Tutorial = {}

-- Valeur sauvegardée dans TutorialStep
Tutorial.Steps = {
	Hunt = 1, -- aller au couloir et lancer sa lame
	Place = 2, -- poser l'animal dans sa base
	Dummy = 3, -- acheter le premier mannequin
	Train = 4, -- entrer dans le cercle, s'entraîner un peu, puis QUITTER
	Blade = 5, -- acheter une lame
	HuntAgain = 6, -- retour au couloir, en Sniper
	Home = 7, -- l'animal est pris : la fin se joue devant la base
	Done = 99,
}

-- Étapes où la jauge s'ouvre, et le mode imposé
Tutorial.Modes = {
	[Tutorial.Steps.Hunt] = "Throw",
	[Tutorial.Steps.HuntAgain] = "Sniper",
} :: { [number]: string }

-- Seuls achats possibles pendant le tutoriel (Remote Purchase), chacun à son étape
Tutorial.Purchases = {
	[Tutorial.Steps.Dummy] = "Dummy",
	[Tutorial.Steps.Blade] = "Blade",
} :: { [number]: string }

-- Menus ouverts dès le tutoriel (23 déc., demande de Chouaib) : le joueur voit tout de suite ce que le jeu contient.
-- Il peut les regarder quand il veut ; les flèches reviennent quand il les ferme.
Tutorial.Menus = { Shop = true, Index = true, Animals = true } :: { [string]: boolean }

-- Première prise, la même pour tous : 4,5 $/s (Poussin 1 $/s × Or 3 × Big 1,5)
Tutorial.FirstCatch = { Id = "Chick", Mutation = "Gold", Size = "Big" }

-- Deuxième prise, au Sniper : l'animal qu'il a choisi sort toujours Arc-en-ciel, à la taille normale (28 déc., demande de
-- Chouaib : un moment rare dès le début ; en ligne, 4 % des joueurs seulement en avaient déjà eu un)
Tutorial.SecondCatch = { Mutation = "Rainbow", Size = "Normal" }

Tutorial.Blade = "HunterKnife" -- lame montrée dans la boutique
Tutorial.LeaveRange = 10 -- Range à atteindre avant que QUITTER apparaisse

-- Le nouveau joueur apparaît à cette distance derrière la bande de lancement (studs), face au couloir : il voit la ligne,
-- et comprend en marchant dessus que c'est là qu'on lance
Tutorial.SpawnBehind = 12

-- Première marche : le but est décalé de ça vers le milieu de la bande (studs). Tout droit, les flèches au sol
-- seraient cachées par son propre corps
Tutorial.StripAside = 9

-- Débutant : jusqu'à ce biome, il n'avance que par la boucle du jeu (Shared/Beginner). Ces menus lui disent d'attendre ;
-- les offres, les cadeaux du traîneau et les baies ne se montrent pas.
Tutorial.Beginner = {
	-- La Savane arrive dès 2 min (27 déc.) : on attend le biome d'après, pour ne pas couper l'enchaînement. Nommé aussi dans
	-- le texte Notify.Beginner
	Until = "Jungle",
	Later = { FreeChest = true, Quests = true, CandyMachine = true } :: { [string]: boolean },
}

-- Ombre sur tout ce qui ne sert pas à l'étape ; reste éclairé le bouton à toucher, ou l'endroit où aller
Tutorial.Light = {
	Dark = 0.62, -- part de noir
	Layers = 6,
	Soft = 6, -- bord adouci : d'une couche à l'autre (pixels de la maquette)
	Pad = 12, -- autour du but
	Round = 60,
	Fade = 0.35, -- secondes
	Follow = 9, -- vitesse à laquelle la lumière rejoint le but
	-- Ce qui est éclairé autour de chaque but (studs)
	Strip = { Width = 26, Height = 5, Depth = 9 },
	Plot = { Width = 38, Height = 9, Depth = 38 },
	Sign = { Width = 8, Height = 6, Depth = 3 },
	Ring = { Width = 11, Height = 8, Depth = 11 },
	Shop = { Width = 24, Height = 15, Depth = 16 },
}

-- Au départ, la caméra se place derrière le joueur, face au couloir (studs)
Tutorial.Camera = {
	Back = 16,
	Up = 11,
	Ahead = 22,
	-- Retour d'une capture : de trois quarts, pour voir le chemin entrer dans la base derrière l'animal porté
	Home = { Side = 11, Up = 11, Back = 13, LookUp = -1, LookAhead = 14 },
	-- Nouveau but : la caméra se tourne vers lui, s'il est à plus de `From` degrés du centre de l'image
	Turn = { Seconds = 0.8, From = 25, Pitch = -16 },
}

-- Chemin de flèches posées au sol, du joueur à son but (studs)
Tutorial.Trail = {
	Color = "#FFD21F",
	Edge = "#5A3A00",
	Width = 2.6, -- base du triangle
	Length = 2, -- de la base à la pointe
	Border = 0.36, -- bord foncé, tout autour
	Thick = 0.12,
	Lift = 0.14, -- au-dessus du sol
	Gap = 4, -- entre deux flèches
	Speed = 5, -- elles avancent vers le but (studs/s)
	Start = 3.5, -- la première, devant les pieds du joueur
	Stop = 3, -- la dernière, avant le but
	Fade = 4, -- elles grandissent et rétrécissent sur cette longueur, aux deux bouts
	Max = 60,
	GateMargin = 3, -- le chemin passe le portillon à cette distance de la clôture
}

-- Grosse flèche qui rebondit au-dessus du but
Tutorial.Pointer = {
	Image = "rbxassetid://103195849252375", -- tools/ui/tutorial_arrow.py
	Size = 3.6, -- studs
	Bob = 0.9,
	BobSeconds = 0.9,
	MinPixels = 46, -- de loin, elle ne devient jamais plus petite que ça
	PhonePixels = 32, -- …sur téléphone : elle laisse la place au texte, juste au-dessus
	Height = { Strip = 3, Plot = 3, Sign = 5.5, Ring = 3, Shop = 8 }, -- au-dessus du sol, selon le but
	Prey = 54, -- au-dessus des animaux à portée, en Sniper (pixels de la maquette)
	PreyGap = 44, -- au-dessus de la tête, pour laisser voir la rareté
}

-- Au doigt, tant qu'il n'a pas marché : le joystick éclairé, et la main qui le pousse vers l'avant
Tutorial.Stick = {
	Again = 5, -- secondes sans marcher : elle revient
	Seconds = 1.5, -- un geste
	PushPart = 0.45, -- part du geste où la main monte…
	HoldPart = 0.75, -- …puis reste en haut jusque-là
	Travel = 0.55, -- part du joystick parcourue
	Knob = 0.5, -- taille du rond, part du joystick
	RingClear = 0.55, -- transparence du fond
	Border = 3,
	Text = { Width = 250, Height = 130, Size = 62, Beside = 0.85 }, -- Beside : à droite du joystick (part de sa largeur)
}

-- Textes et main qui appuie (pixels de la maquette 1920×1080)
Tutorial.Hud = {
	Y = 0.13, -- part de l'écran ; sur un petit écran, il se glisse entre les boutons de Roblox, sur deux lignes
	TopGap = 8, -- autour de lui dans cette bande (pixels de l'écran)
	BesideGap = 24, -- à gauche de la jauge : la place de ses chiffres
	AboveButton = 4, -- pendant l'entraînement : jeu entre le texte et le bouton QUITTER, dessous
	TextSize = 84,
	Height = 100,
	Width = 1500,
	Pulse = 1.06, -- il respire
	PulseSeconds = 0.7,
	Hand = { Size = 130, Press = 0.82, Seconds = 0.45, X = 0.27, Y = 0.04 }, -- X, Y : bout de l'index dans l'icône
	CloseShop = 1.2, -- secondes entre l'achat de la lame et la fermeture de la boutique
	Done = {
		Below = 214, -- du haut du message de prise au milieu de la barre
		Width = 820,
		Height = 104,
		TextSize = 62,
		Seconds = 4.5,
		Next = { Height = 56, TextSize = 44 }, -- dessous : le prochain biome à atteindre
		Confetti = 90,
		Colors = { "#FFD23F", "#2BD94A", "#2F9BFF", "#FF4F8B", "#8A3FFC", "#FF6A2B" },
	},
}

return Tutorial
