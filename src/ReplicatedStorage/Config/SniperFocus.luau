--!strict
-- Visée du mode Sniper, « l'œil du chasseur » (doc 02 §6, doc 04 §5, doc 07 §B2) : tout ce qui se voit entre
-- la fin du vol et l'attaque. Aucun effet sur le résultat : les règles (chrono, aimant, mur de la Range,
-- point de vue) sont dans Launch.Sniper.
-- Les tailles en px sont données pour un écran de 1080 px de haut.

local SniperFocus = {}

-- Dessinées par tools/vfx/focus_textures.py ; blanches, elles prennent la couleur de la rareté
SniperFocus.Textures = {
	Ring = "rbxassetid://90351427555914", -- viseur : arcs et lames
	Claw = "rbxassetid://71025345521921", -- griffe de lame et son écho, ouverts vers la droite
	Mark = "rbxassetid://95779233445144", -- cercle au sol sous une proie
	Lines = "rbxassetid://109013900942397", -- lignes de concentration, planche 2x2
	Slash = "rbxassetid://127384565047346", -- trait de lame couché
	Veil = "rbxassetid://113256913206551", -- bords de l'écran assombris
	Pillar = "rbxassetid://106153912267859", -- colonne de lumière des Épiques et plus
}

-- 1. Entrée : l'image se fige, un trait de lame coupe l'écran, l'image s'ouvre en deux sur la 1re personne
SniperFocus.Enter = {
	Freeze = 0.16, -- image figée pendant que le trait traverse l'écran (s)
	Open = 0.42, -- les deux moitiés d'encre s'écartent
	Seconds = 0.45, -- total avant de pouvoir choisir
	Angle = -18, -- pente du trait (degrés)
	WideFov = 62, -- champ à l'ouverture : la vue se resserre ensuite d'un coup
	PushFov = 10, -- pendant l'image figée, la caméra avance un peu
	Settle = 0.55, -- durée du resserrement (s)
}

-- 2. Ambiance : le monde passe au crépuscule, les animaux gardent leur lumière. Réglages posés par-dessus
-- ceux du biome (LightingController:SetMood), sous la classe de chaque effet.
SniperFocus.Mood = {
	Effects = {
		Lighting = {
			Brightness = 0.6,
			Ambient = "#555B76", -- presque neutre : les animaux gardent leurs vraies couleurs
			OutdoorAmbient = "#5C6282",
			ColorShift_Top = "#000000",
		},
		ColorCorrectionEffect = { Saturation = 0.05, Contrast = 0.14 },
	} :: { [string]: { [string]: any } },
}

-- Le point de vue est en arrière du point d'arrivée, souvent dans le biome d'avant : lumière de celui qu'on regarde,
-- tant de studs plus loin
SniperFocus.LightAhead = 45

-- 3. Les animaux
SniperFocus.Prey = {
	View = 180, -- on voit les animaux jusqu'à cette distance devant soi (studs)
	DoorEdge = -1, -- visé seulement une fois sorti de sa porte, d'autant (studs)
	MinScreen = 0.135, -- hauteur minimale à l'écran (part de la hauteur) : un petit est grossi…
	MaxGrow = 1.35, -- …au plus d'autant, le temps de la visée
	-- Un projecteur par animal, posé devant lui côté joueur et presque à l'horizontale : il éclaire son corps
	-- sans noyer le sol. Up : en hauteurs d'animal ; Front : en studs
	Light = { Range = 15, Brightness = 2.1, Angle = 60, Up = 1.15, Front = 6.5, Tint = 0.15 },
	-- Cercle au sol : Size × la longueur de l'animal, ou × Tall de sa hauteur s'il est debout
	Mark = { Size = 1.75, Tall = 0.75, Spin = 14, Lift = 0.06, Transparency = 0.25, HoverSize = 1.25 },
	-- Colonne de lumière à partir de cette rareté : on repère une prise rare d'un coup d'œil
	Pillar = {
		From = {
			Epic = true,
			Legendary = true,
			Mythic = true,
			Exotic = true,
			Ethereal = true,
			Celestial = true,
			Secret = true,
			Divine = true,
			Omega = true,
			Cosmic = true,
			Supreme = true,
			Weather = true,
			Mystery = true,
			Exclusive = true,
		},
		Height = 20,
		Width = 8,
		Transparency = 0.25,
	},
	-- Survolé : il grossit un peu, sans s'arrêter ni se retourner
	-- Au-delà du mur de la Range : sa silhouette rougit (FarFill)
	Hover = { Scale = 1.14, Spring = 14, Fill = 0.86, FarFill = 0.55 },
	-- Choisi : les autres tombent dans l'ombre ; ceux qui boucheraient le gros plan (devant lui, à moins de
	-- Clear degrés) s'effacent
	Others = { Fill = 0.25, Clear = 18 },
}

-- 4. Caméra
SniperFocus.Camera = {
	Breath = { Degrees = 0.22, Seconds = 3.4 }, -- la respiration
	Pan = 1.3, -- le regard suit un peu le viseur (degrés au bord de l'écran)
	HoverFov = 0.84, -- part du champ gardée sur un animal : le point visé ne bouge pas à l'écran
	Follow = 7, -- vitesse à laquelle le regard suit (par seconde)
	Zoom = 9, -- vitesse du zoom (par seconde)
}

-- 5. Viseur
-- Bouton RETOUR de la visée (17 déc.) : bas droite, en part de l'écran
SniperFocus.Back = { X = 0.985, Y = 0.96, Width = 200, Height = 54, PhoneFactor = 1.25 }

-- Barre de recul, au bord gauche (22 déc.) : en haut, le point d'arrivée ; en bas, le plus loin en arrière
-- (Launch.Sniper.Rewind). Un trait par entrée de biome, le nom du biome regardé à côté du curseur.
SniperFocus.Rewind = {
	X = 0.035,
	Y = 0.5,
	Width = 26,
	Height = 420,
	Touch = 90, -- largeur de la zone où l'on attrape la barre
	Knob = { Width = 58, Height = 30 },
	Tick = 4,
	TextSize = 30,
	PhoneFactor = 1.2,
	MinRoom = 30, -- moins de recul possible que ça (studs) : pas de barre
	-- Le recul va jusqu'à la Prairie : plus le joueur est loin, plus tout va vite. Le plus grand des deux compte.
	Notch = { Studs = 24, Room = 1 / 50 }, -- un cran de molette : au moins tant de studs, ou cette part du recul
	Hold = { Speed = 150, Seconds = 7 }, -- flèche ou croix tenue : studs/s, ou tout le recul en tant de secondes
	Follow = 7, -- le point de vue rejoint le curseur (par seconde)…
	Travel = { Speed = 400, Seconds = 1.6 }, -- …sans aller plus vite : studs/s, ou tout le recul en tant de secondes
}

SniperFocus.Reticle = {
	Size = 92,
	Dot = 7,
	Spin = 10, -- degrés par seconde, au repos
	OnTarget = 0.55, -- sur un animal, les lames du viseur se resserrent
	Chrono = { Size = 64, Thickness = 5, Gap = 10 },
	CountSize = 30,
	LastSeconds = 3, -- les dernières secondes passent au rouge et battent
	StickSpeed = 900, -- manette : px/s
	Keep = 1.3, -- un animal visé le reste jusqu'à cette part de sa zone : pas de clignotement
}

-- Les deux croissants qui encadrent la proie. Distances en px, autour de son corps.
SniperFocus.Claws = {
	MinRadius = 46,
	Body = 0.98, -- rayon du cadre, en part du rayon de l'animal
	Tilt = 18, -- degrés : penchés comme le trait de l'entrée
	Inner = 0.74, -- rayon intérieur du croissant dans son image
	White = 0.25, -- part de blanc mêlée à la couleur de rareté
	Far = 70, -- ils arrivent de loin…
	Open = 12, -- …restent entrouverts…
	Beat = 4, -- …et respirent
	Speed = 16,
}

-- 6. Étiquettes
SniperFocus.Tag = {
	TextSize = 25,
	Gap = 12, -- au-dessus de la tête
	Space = 8, -- entre deux étiquettes
	Climb = 45, -- repoussée plus haut que ça par une autre, elle se cache (px) : jamais de pile au fond du couloir
	Margin = 14, -- avec le bord de l'écran
	Card = { Width = 330, MaxWidth = 520, Height = 112, Name = 36, MinName = 26, Line = 25 }, -- s'élargit pour un nom long
	Follow = 18,
}

-- Animal visé au-delà du mur de la Range : « TROP LOIN ! » au-dessus de lui, viseur rouge ; un clic secoue le message
-- `Lift` : au-dessus du viseur, qui le cacherait (px)
SniperFocus.TooFar = { TextSize = 46, Width = 420, Lift = 46, Nudge = 14, Seconds = 0.35 }

SniperFocus.Title = {
	Size = 74,
	Top = 0.085,
	Angle = -3,
	Width = 860,
	Height = 150,
	Stay = 1.5, -- s en haut ; dès StayMin si un animal est visé
	StayMin = 0.7,
	Small = 0.55, -- puis il revient plus petit, tout en bas (Rest), loin des étiquettes
	Rest = 0.93,
}

-- 7. Bords de l'écran
SniperFocus.Edges = {
	Veil = 0.35, -- transparence
	Lines = { Calm = 0.78, Strong = 0.2, CalmScale = 1.3, StrongScale = 1.02, EverySeconds = 0.09 },
}

-- 8. Verrouillage, dès le clic (sans attendre le serveur)
SniperFocus.Lock = {
	Seconds = 0.85, -- du clic au tirage des dés
	-- Image d'impact : tout s'arrête, le monde en encre et couleur de la rareté, la proie blanche ; à ImpactTurn
	-- (part de la durée), la proie prend la couleur et le monde passe en noir et blanc
	ImpactSeconds = 0.14,
	ImpactTurn = 0.55,
	ImpactContrast = 1.1,
	ImpactBrightness = 0.06,
	BannerOutSeconds = 0.2,
	ZoomSeconds = 0.16,
	Fill = 0.4, -- part de la hauteur de l'écran que prend l'animal…
	MinFov = 9,
	Low = 0.3, -- la caméra vise sous son milieu, de cette part de sa hauteur : le nom passe sous lui
	Drift = 0.92, -- …puis la caméra se resserre encore un peu, lentement
	Windup = 0.05, -- les croissants s'écartent avant de claquer
	Snap = 0.07,
	Shake = { Amount = 0.35, Seconds = 0.3 },
	Banner = { At = 0.12, Width = 980, Height = 190, Name = 92, MinName = 40, Line = 36, Y = 0.85, Angle = -3 }, -- nom de la proie, sans fond
}

return SniperFocus
