--!strict
-- Mannequins d'entraînement (doc 05 §7, doc 02 §11).
-- Un mannequin par plot, amélioré sur place. Coups automatiques, série, bulle x2.
-- Noms affichés : Shared/Strings, clé "Dummy.<Id>".

export type Dummy = {
	Id: string,
	Level: number, -- valeur sauvegardée dans DummyLevel
	Price: number,
	Gain: number, -- Range gagnée par coup, avant série et boosts
	Debris: string, -- matière, pour le son d'impact (dummy_hit_<Debris>)
	V0: boolean,
}

local Dummies = {}

Dummies.List = {
	{ Id = "StrawBale", Level = 1, Price = 1, Gain = 1, Debris = "Straw", V0 = true },
	{ Id = "WoodenDummy", Level = 2, Price = 1_500, Gain = 3, Debris = "Wood", V0 = true },
	{ Id = "BambooPost", Level = 3, Price = 15_000, Gain = 10, Debris = "Bamboo", V0 = true },
	{ Id = "StoneGolem", Level = 4, Price = 250_000, Gain = 25, Debris = "Stone", V0 = true },
	{ Id = "DojoArmor", Level = 5, Price = 4e6, Gain = 60, Debris = "Metal", V0 = false },
	{ Id = "CrystalTotem", Level = 6, Price = 60e6, Gain = 150, Debris = "Crystal", V0 = false },
	{ Id = "BronzeAutomaton", Level = 7, Price = 1e9, Gain = 400, Debris = "Bronze", V0 = false },
	{ Id = "MagmaGolem", Level = 8, Price = 15e9, Gain = 1_000, Debris = "Magma", V0 = false },
} :: { Dummy }

-- Un coup automatique toutes les X secondes, compté par le serveur
Dummies.StrikeInterval = 0.45
Dummies.StrikesPerSet = 3 -- coups de la variante entraînement d'un set d'attaque, joués en boucle

-- Distance d'affichage du prompt « ACHETER » du panneau d'amélioration
Dummies.SignPromptDistance = 8
-- Pendant la séance le joueur est figé au centre du cercle et ne sort qu'avec QUITTER. Filet de
-- sécurité : s'il se retrouve plus loin que ça du centre (téléporté…), la séance s'arrête.
Dummies.StopDistance = 16

-- Cercle en pointillés au sol, devant le plot (World.Hub.DummySpot = son centre) : entrer dedans
-- lance l'entraînement. Le joueur se met en garde au centre, face à la pelouse.
Dummies.Ring = {
	Radius = 4,
	Dashes = 16,
	DashShare = 0.55, -- part du tour couverte par les traits (le reste : les trous)
	Width = 0.45,
	Thickness = 0.1,
	Color = "#FFFFFF",
	-- Marge acceptée par le serveur au-delà du rayon : il voit le joueur avec un temps de retard
	-- (à 24 studs/s, 0,1 s de latence = 2,4 studs)
	EnterTolerance = 3,
	CheckSeconds = 0.1, -- fréquence de vérification côté client
	RetrySeconds = 0.25, -- si le serveur refuse (pas encore dans le cercle de son point de vue)…
	MaxRetries = 8, -- …le client redemande tant qu'il est dedans, jusqu'à ce nombre d'essais
}
-- Au repos, le mannequin attend au bord du cercle, côté pelouse, tout près du joueur. Quand
-- l'entraînement commence, il glisse sur son rail jusqu'à sa place de combat, loin du joueur (les
-- gestes du personnage seront faits pour cette distance), puis les coups partent.
Dummies.RestDistance = 3 -- du centre du cercle au mannequin, au repos
Dummies.StandDistance = 14 -- du centre du cercle au mannequin, pendant l'entraînement

-- Rail façon rail de placard, du bord du cercle à la place de combat : une bande de métal encastrée
-- dans le sol avec une fente sombre au milieu ; le socle glisse dessus, centré sur la fente
Dummies.Rail = {
	Height = 0.04, -- le dessus de la bande dépasse à peine du sol ; le socle est posé dessus
	Sink = 0.3, -- partie enfoncée dans le sol
	Width = 0.9, -- largeur de la bande de métal
	SlotWidth = 0.25, -- largeur de la fente au milieu
	SlotLift = 0.01, -- la fente dépasse d'un rien la bande (pas de scintillement)
	Margin = 0.6, -- le rail dépasse du socle à chaque bout
	Colors = { Metal = "#9DA3B4", Slot = "#2B2D36" },
}

-- Glissade du mannequin sur le rail (spectacle client, mêmes chiffres pour tous les joueurs) :
-- une poussée d'un coup, puis le frottement du socle sur le rail le freine ; il arrive encore
-- lancé, la butée l'arrête en ressort. Son corps, pivot aux pieds, encaisse l'inertie : il part
-- vers l'avant au départ, bascule vers l'arrière au freinage et oscille avant de se redresser.
Dummies.Slide = {
	Friction = 40, -- décélération due au frottement (studs/s²)
	ArriveSpeed = 6, -- vitesse qui lui reste en arrivant à sa place (studs/s)
	StopFrequency = 14, -- ressort de la butée (rad/s)…
	StopDamping = 0.35, -- …et son amortissement (1 = sans rebond)
	SettleSeconds = 0.3, -- marge pour le rebond avant le premier coup
	LeanGain = 0.075, -- bascule du corps par studs/s² d'accélération du socle
	LeanFrequency = 9, -- le corps revient droit en ressort (rad/s)…
	LeanDamping = 0.18, -- …en oscillant un peu
	MaxLeanDegrees = 22,
}

-- Socle sous le mannequin : il change avec le mannequin (couleurs dans Plinths, par Id)
Dummies.Plinth = { Size = 3.6, Height = 0.6, TopHeight = 0.25, Inset = 0.3, Stud = 0.7 }
Dummies.Plinths = {
	StrawBale = { Side = "#B39A62", Top = "#CDB57E", Trim = "#76461C" }, -- caisse de bois clair
	WoodenDummy = { Side = "#8A5A3C", Top = "#B39A62", Trim = "#4E2E14" }, -- planches sombres
	BambooPost = { Side = "#5E9E3A", Top = "#9BCB5A", Trim = "#3F6B26" }, -- lattes de bambou
	StoneGolem = { Side = "#7C7F8C", Top = "#A7A9B4", Trim = "#55586A" }, -- pierre taillée
	DojoArmor = { Side = "#B0302A", Top = "#E0503F", Trim = "#F2C14E" }, -- laque rouge et or
	CrystalTotem = { Side = "#6A35C8", Top = "#A97BFF", Trim = "#E3D3FF" },
	BronzeAutomaton = { Side = "#9A5E2C", Top = "#C88A4A", Trim = "#5E3818" },
	MagmaGolem = { Side = "#3A2A28", Top = "#5A3A32", Trim = "#FF6A2B" },
}
-- Tous les mannequins ont la même hauteur, un peu plus grands que le personnage (doc 05 §7)
Dummies.Height = 6
-- Contour sombre autour du mannequin et de son socle, comme dans le jeu de référence (Highlight
-- sans remplissage ; le flash d'impact passe par le même Highlight)
Dummies.Outline = { Color = "#0B0E1A", Transparency = 0 }

-- Série : gains de plus en plus grands tant que l'entraînement continue
Dummies.Streak = {
	Start = 1,
	Step = 0.1, -- ajouté au multiplicateur…
	StepSeconds = 10, -- …toutes les 10 s d'entraînement continu
	Max = 3,
	GoldFrom = 2, -- les « +X » deviennent dorés à partir de cette série
}

-- Bulle x2 à cliquer
Dummies.Bubble = {
	Mult = 2,
	-- Une fois cliquée : les 2 à 3 prochains coups comptent double (tirés par le serveur), pas une durée
	Strikes = { Min = 2, Max = 3 },
	FirstDelay = 7, -- première bulle 7 s après le début de la séance…
	Interval = 7, -- …puis une toutes les 7 s (d'une apparition à la suivante)
	Lifetime = 3, -- temps pour la cliquer
	Grace = 0.3, -- tolérance réseau sur l'expiration (s)
	-- Zone de l'écran où la bulle peut apparaître (0 à 1)
	Area = { MinX = 0.2, MaxX = 0.8, MinY = 0.28, MaxY = 0.62 },
}

-- Spectacle côté client (aucun effet sur les gains)
Dummies.Show = {
	ImpactDelay = 0.14, -- du début du geste à l'impact (s)
	-- Physique du coup : le corps pivote aux pieds et recule, deux ressorts amortis. Chaque coup
	-- ajoute une impulsion (les coups rapprochés s'additionnent), dans le sens où il est poussé : loin
	-- du joueur, et dans le sens de la coupe pour la part Sweep
	Impact = {
		Tilt = { Frequency = 12, Damping = 0.3, Kick = 3.4, MaxDegrees = 28 }, -- rad/s, -, rad/s par coup
		Recoil = { Frequency = 16, Damping = 0.5, Kick = 9, Max = 0.6 }, -- recul du corps (studs/s par coup, studs)
		Sweep = 0.55, -- part de la poussée dans le sens de la coupe (le reste : vers l'arrière)
		BoostScale = 1.25, -- coups du x2 un peu plus forts
		-- Coups des autres joueurs (pas de sens connu) : à tour de rôle, en arrière (x) et sur le côté (z)
		Directions = { { 0.7, -0.7 }, { 0.2, 1 }, { 1, 0 } },
		-- Flash blanc sur tout le mannequin, très court : on voit le coup « porter »
		Flash = { Color = "#FFFFFF", Transparency = 0.25, Seconds = 0.09 },
	},
	BoostTextScale = 1.4, -- « +X » plus gros pendant le x2
	MaxTrailScale = 1.8, -- traînée plus épaisse à la série max
}

Dummies.ByLevel = {} :: { [number]: Dummy }
Dummies.ById = {} :: { [string]: Dummy }
for _, dummy in Dummies.List do
	Dummies.ByLevel[dummy.Level] = dummy
	Dummies.ById[dummy.Id] = dummy
end

return Dummies
