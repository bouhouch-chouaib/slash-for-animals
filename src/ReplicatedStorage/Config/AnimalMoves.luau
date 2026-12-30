--!strict
-- Comment chaque animal traverse le couloir, d'une porte à celle d'en face (doc 05 §3 bis) : vitesse, trajet,
-- rythme. Chacun est seul, jamais en troupeau. Joué par Shared/Crossing (trajet) et AmbientController ; le geste de la marche est dans
-- Config/AnimalAnims. Aucun lien avec les tirages du serveur.

export type Range = { number } -- { min, max }
export type Move = {
	Speed: number, -- allure normale (studs/s)
	-- Trajet : Straight (tout droit), Wave (il serpente), Zigzag (il change de côté d'un coup), Arc (un grand
	-- détour), Loop (un tour sur lui-même au milieu)
	Path: string,
	Amp: number?, -- écart au plus droit (studs) ; rayon du tour pour Loop
	Turns: number?, -- allers-retours du trajet pour Wave et Zigzag
	-- Rythme : il avance Go secondes, puis s'arrête Stop secondes (gestes de sa vie sur place). Sans Stop,
	-- il traverse d'une traite
	Go: Range?,
	Stop: Range?,
	-- Pointe de vitesse, à la place d'une allure normale une fois sur Chance
	Dash: { Chance: number, Mult: number }?,
	-- Il avance par bonds : Rest secondes au sol tous les Every cycles de son animation
	Hop: { Every: number, Rest: number }?,
	Drift: number?, -- écart de côté qui lui est propre (sinon AnimalMoves.Drift) : moins, pour les plus longs
}

local AnimalMoves = {}

AnimalMoves.LanePace = 1.15 -- dans le couloir, tous vont un peu plus vite que leur allure (23 déc.) ; pas dans la base
AnimalMoves.Accel = 5 -- il atteint son allure en 1/Accel seconde environ
AnimalMoves.DoorClear = 0.18 -- au début et à la fin du trajet (part), tout droit et sans arrêt : il passe la porte
AnimalMoves.Drift = 12 -- entre les portes, chaque traversée s'écarte au plus d'autant d'un côté, loin des autres
AnimalMoves.Inside = 1.5 -- il part et finit dans le noir de la porte, d'autant derrière la falaise (studs)

AnimalMoves.ById = {
	-- Prairie
	-- Il serpente et s'arrête picorer tous les trois pas
	Chick = {
		Speed = 4.6,
		Path = "Wave",
		Amp = 3,
		Turns = 2,
		Go = { 1.6, 3.2 },
		Stop = { 0.7, 1.6 },
	},
	-- Bonds vifs en zigzag, oreilles aux aguets entre deux courses
	Bunny = {
		Speed = 10,
		Path = "Zigzag",
		Amp = 5,
		Turns = 2,
		Go = { 1, 2.2 },
		Stop = { 0.8, 2 },
		Hop = { Every = 1, Rest = 0.08 },
	},
	-- Un grand saut, elle se pose, elle repart
	Frog = { Speed = 9, Path = "Zigzag", Amp = 3, Turns = 1.5, Hop = { Every = 1, Rest = 0.55 } },
	-- Il avance au pas et s'arrête longtemps brouter
	Sheep = {
		Speed = 4.4,
		Path = "Wave",
		Amp = 2.5,
		Turns = 0.75,
		Go = { 2.5, 4.5 },
		Stop = { 2, 3.6 },
	},
	-- Il trottine de travers, le nez au sol, et s'emballe parfois
	Pig = {
		Speed = 6,
		Path = "Wave",
		Amp = 6,
		Turns = 1.5,
		Go = { 1.5, 3 },
		Stop = { 1, 2.4 },
		Dash = { Chance = 0.3, Mult = 2 },
	},
	-- Il se faufile, s'arrête pour écouter, puis file
	Fox = {
		Speed = 6,
		Path = "Arc",
		Amp = 9,
		Go = { 1.2, 2.2 },
		Stop = { 0.8, 1.8 },
		Dash = { Chance = 0.5, Mult = 2.6 },
	},
	-- Au trot, il fait un tour de manège au milieu
	Pony = { Speed = 12, Path = "Loop", Amp = 6.5 },
	-- Il avance lentement, tête haute, et se fige longtemps
	GladeStag = { Speed = 6, Path = "Arc", Amp = 4, Go = { 3, 4.5 }, Stop = { 2.5, 4 } },

	-- Savane
	-- Courses très courtes, puis il se dresse et guette
	Meerkat = {
		Speed = 9,
		Path = "Straight",
		Go = { 0.7, 1.4 },
		Stop = { 0.8, 2 },
	},
	-- Trot raide tout droit, et il fonce
	Warthog = {
		Speed = 8,
		Path = "Straight",
		Go = { 1.4, 2.6 },
		Stop = { 0.6, 1.4 },
		Dash = { Chance = 0.4, Mult = 2 },
	},
	-- Trot régulier, sans s'arrêter
	Zebra = { Speed = 9.5, Path = "Wave", Amp = 4, Turns = 1 },
	-- La plus rapide : grandes enjambées en zigzag, d'une traite
	Ostrich = { Speed = 19, Path = "Zigzag", Amp = 8, Turns = 1.5 },
	-- Un long détour sans se presser, une pause pour regarder au loin
	Giraffe = { Speed = 7, Path = "Arc", Amp = 10, Go = { 4, 6 }, Stop = { 2, 3.5 } },
	-- Il marche, gratte le sol, puis charge
	Rhino = {
		Speed = 5,
		Path = "Straight",
		Go = { 1.5, 2.2 },
		Stop = { 1.2, 2 },
		Dash = { Chance = 0.6, Mult = 3.6 },
	},
	-- Lent et lourd, rien ne l'arrête longtemps
	Elephant = { Speed = 4.6, Path = "Wave", Amp = 3, Turns = 0.5, Go = { 5, 7 }, Stop = { 2, 3.5 } },
	-- Il rôde en large courbe et s'arrête au milieu
	SolarLion = { Speed = 6.5, Path = "Arc", Amp = 11, Go = { 3, 4.5 }, Stop = { 2.5, 4 } },

	-- Jungle
	-- Petits bonds nerveux dans tous les sens
	DartFrog = {
		Speed = 8,
		Path = "Zigzag",
		Amp = 6,
		Turns = 3,
		Hop = { Every = 1, Rest = 0.3 },
	},
	-- Sauts pattes jointes, il dodeline du bec à chaque pause
	Toucan = {
		Speed = 6,
		Path = "Wave",
		Amp = 5,
		Turns = 1.5,
		Go = { 1, 2 },
		Stop = { 0.8, 1.8 },
		Hop = { Every = 1, Rest = 0.12 },
	},
	-- Très, très lent
	Sloth = { Speed = 2, Path = "Straight", Go = { 6, 10 }, Stop = { 1.5, 3 } },
	-- Il court, fait le tour de quelque chose, s'arrête grignoter
	Monkey = {
		Speed = 11,
		Path = "Loop",
		Amp = 6,
		Go = { 1.2, 2.4 },
		Stop = { 0.8, 2 },
	},
	-- Il flâne en reniflant
	Tapir = { Speed = 5, Path = "Wave", Amp = 6, Turns = 1, Go = { 2, 3.5 }, Stop = { 1.5, 3 } },
	-- Elle rampe, se fige, bondit
	NightPanther = {
		Speed = 5.5,
		Path = "Arc",
		Amp = 8,
		Go = { 1.5, 2.5 },
		Stop = { 0.8, 1.6 },
		Dash = { Chance = 0.5, Mult = 3.2 },
	},
	-- Pas souple en grand S, sûr de lui
	Tiger = { Speed = 7, Path = "Wave", Amp = 8, Turns = 1, Go = { 3, 5 }, Stop = { 1.5, 3 } },
	-- Il avance droit, s'arrête, repart en chargeant
	JadeGorilla = {
		Speed = 6,
		Path = "Straight",
		Go = { 2, 3.2 },
		Stop = { 1.8, 3 },
		Dash = { Chance = 0.35, Mult = 2.4 },
	},

	-- Désert
	-- Petits bonds rapides en zigzag, elle s'arrête guetter
	Jerboa = {
		Speed = 8.5,
		Path = "Zigzag",
		Amp = 5,
		Turns = 2.5,
		Go = { 1.2, 2.4 },
		Stop = { 0.6, 1.4 },
		Hop = { Every = 1, Rest = 0.1 },
	},
	-- Trot léger qui ondule, il s'arrête dresser les oreilles
	Fennec = { Speed = 8.2, Path = "Wave", Amp = 4, Turns = 2, Go = { 1.5, 3 }, Stop = { 0.8, 1.8 } },
	-- Il se fige, puis file tout droit sur ses pattes arrière
	FrilledLizard = {
		Speed = 7,
		Path = "Straight",
		Go = { 1, 2 },
		Stop = { 1, 2 },
		Dash = { Chance = 0.5, Mult = 2.8 },
	},
	-- Très lente, elle ne s'arrête presque pas
	DesertTortoise = { Speed = 1.8, Path = "Straight", Go = { 4, 7 }, Stop = { 1.5, 3 } },
	-- Il traverse d'un pas ample et balancé
	Dromedary = { Speed = 5.5, Path = "Wave", Amp = 3, Turns = 1, Go = { 4, 6 }, Stop = { 1.5, 2.5 } },
	-- Il ondule en grands S
	Rattlesnake = { Speed = 4.5, Path = "Wave", Amp = 7, Turns = 3, Go = { 2, 3.5 }, Stop = { 1, 2 } },
	-- Elle fait un grand détour, lentement, et s'arrête souvent
	MummyCat = { Speed = 4, Path = "Arc", Amp = 7, Go = { 2, 3 }, Stop = { 1.5, 3 } },
	-- Il zigzague, se fige, puis fonce
	AmberScorpion = {
		Speed = 6.5,
		Path = "Zigzag",
		Amp = 4,
		Turns = 1,
		Go = { 1.5, 2.5 },
		Stop = { 1, 2 },
		Dash = { Chance = 0.3, Mult = 2.2 },
	},

	-- Toundra
	-- Il file par petits bonds en zigzag et s'arrête grignoter
	Lemming = {
		Speed = 7.2,
		Path = "Zigzag",
		Amp = 3.5,
		Turns = 3,
		Go = { 1, 2 },
		Stop = { 0.8, 1.6 },
		Hop = { Every = 1, Rest = 0.08 },
	},
	-- Il sautille tout droit et s'arrête tourner la tête
	SnowyOwl = { Speed = 4.8, Path = "Straight", Go = { 1.2, 2.2 }, Stop = { 1, 2 }, Hop = { Every = 1, Rest = 0.15 } },
	-- Il se dandine en ondulant, puis glisse sur le ventre
	Penguin = {
		Speed = 3.4,
		Path = "Wave",
		Amp = 2.5,
		Turns = 3,
		Go = { 2, 4 },
		Stop = { 1, 2 },
		Dash = { Chance = 0.35, Mult = 2.6 },
	},
	-- Il avance en se tortillant sur le ventre, par à-coups
	SealPup = { Speed = 2.6, Path = "Straight", Go = { 1, 2 }, Stop = { 1, 2 }, Hop = { Every = 1, Rest = 0.25 } },
	-- Il fait un grand détour au trot, tête haute
	Reindeer = { Speed = 6.8, Path = "Arc", Amp = 5, Go = { 3, 5 }, Stop = { 1, 2 } },
	-- Il traverse d'un pas lourd qui balance
	PolarBear = { Speed = 4.6, Path = "Wave", Amp = 4, Turns = 1, Go = { 3, 5 }, Stop = { 1.5, 2.5 } },
	-- Très lent, il traverse d'un pas majestueux
	FrostMammoth = { Speed = 3.6, Path = "Straight", Go = { 4, 7 }, Stop = { 2, 3 } },
	-- Il traverse tout droit d'un pas lourd, et s'arrête longtemps pour souffler ses flocons
	FrostDragon = { Speed = 4.2, Path = "Straight", Go = { 3, 5 }, Stop = { 2.5, 3.5 } },

	-- Marais (à régler à mesure que chaque animal est modélisé)
	-- Il glisse tout doucement, tout droit, et s'arrête souvent regarder autour de lui
	LilySnail = { Speed = 2.4, Path = "Straight", Go = { 3, 5 }, Stop = { 1.5, 3 } },
	-- Il trottine en se dandinant, avec des petites pointes de vitesse
	Beaver = {
		Speed = 4.6,
		Path = "Wave",
		Amp = 2,
		Turns = 2,
		Go = { 2, 3.5 },
		Stop = { 1, 2 },
		Dash = { Chance = 0.3, Mult = 2 },
	},
	-- Elle vole en zigzags vifs et s'arrête en vol sur place
	GiantDragonfly = { Speed = 8.5, Path = "Zigzag", Amp = 4.5, Turns = 3, Go = { 1, 2 }, Stop = { 0.6, 1.2 } },
	-- Il marche à grandes enjambées lentes et s'arrête longtemps, aux aguets
	GreyHeron = { Speed = 4, Path = "Straight", Go = { 1.5, 2.5 }, Stop = { 1.5, 3 } },
	-- Il rampe en ondulant, puis fonce d'un coup
	Alligator = {
		Speed = 3.2,
		Path = "Wave",
		Amp = 3,
		Turns = 2,
		Go = { 2, 4 },
		Stop = { 1.5, 2.5 },
		Dash = { Chance = 0.4, Mult = 3 },
	},
	-- Il avance d'un pas lourd et s'arrête bâiller
	SwampHippo = { Speed = 3.4, Path = "Straight", Go = { 3, 5 }, Stop = { 2, 3 } },
	-- Il marche lentement sur ses racines, tout droit
	ElderWillow = { Speed = 2.8, Path = "Straight", Go = { 4, 6 }, Stop = { 2, 3 } },
	-- Elle serpente lentement, ses trois têtes aux aguets
	SwampHydra = { Speed = 3.8, Path = "Wave", Amp = 3, Turns = 1, Go = { 3, 5 }, Stop = { 2, 3 } },

	-- Récif
	-- Il nage en ondulant à travers le couloir, avec des fuites rapides, et s'arrête flotter
	Clownfish = {
		Speed = 5.6,
		Path = "Wave",
		Amp = 4,
		Turns = 2,
		Go = { 2, 3.5 },
		Stop = { 1, 2 },
		Dash = { Chance = 0.4, Mult = 2 },
	},
	-- Il se dandine sans se presser, en grandes courbes, et s'arrête souvent
	Axolotl = { Speed = 3.6, Path = "Wave", Amp = 3, Turns = 1, Go = { 2.5, 4 }, Stop = { 1.5, 3 } },
	-- Il flotte droit devant lui, s'arrête, repart
	Seahorse = { Speed = 4.4, Path = "Wave", Amp = 2.5, Turns = 1.5, Go = { 2, 3.5 }, Stop = { 1.5, 2.5 } },
	-- Elle plane en grandes courbes lentes et ne s'arrête presque pas
	SeaTurtle = { Speed = 5.2, Path = "Wave", Amp = 3.5, Turns = 1, Go = { 4, 7 }, Stop = { 1, 1.8 } },
	-- Il avance par poussées, en zigzags souples, et s'arrête pour éclairer autour de lui
	Octopus = { Speed = 6.5, Path = "Wave", Amp = 3, Turns = 2, Go = { 3, 5 }, Stop = { 1.5, 3 } },
	-- Elle plane en très grandes courbes, vite et presque sans s'arrêter
	MantaRay = { Speed = 8, Path = "Wave", Amp = 4, Turns = 1, Go = { 5, 8 }, Stop = { 1, 1.6 } },
	-- Il patrouille vite, et fonce parfois d'un coup
	Hammerhead = {
		Speed = 8,
		Path = "Wave",
		Amp = 3,
		Turns = 1.5,
		Go = { 4, 6 },
		Stop = { 1, 1.8 },
		Dash = { Chance = 0.35, Mult = 1.8 },
	},
	-- Le roi du Récif : trop grand pour zigzaguer, il avance droit sans se presser, et s'arrête pour toiser
	CoralLeviathan = { Speed = 5.5, Path = "Straight", Drift = 9, Go = { 5, 7 }, Stop = { 1.5, 2.5 } },

	-- Volcan
	-- Elle court par à-coups : une pointe, un arrêt net, elle repart en changeant de côté
	FireSalamander = {
		Speed = 6,
		Path = "Wave",
		Amp = 3.5,
		Turns = 2,
		Go = { 0.8, 1.8 },
		Stop = { 0.8, 2 },
		Dash = { Chance = 0.5, Mult = 1.8 },
	},
	-- Il trottine presque droit, puis s'arrête assez longtemps pour se mettre en boule
	BasaltArmadillo = { Speed = 4.4, Path = "Wave", Amp = 2, Turns = 1, Go = { 2, 3.5 }, Stop = { 2, 4 } },
	-- Elle vole en larges zigzags et s'arrête en vol sur place
	AshBat = { Speed = 8, Path = "Zigzag", Amp = 4, Turns = 2, Go = { 2, 3.5 }, Stop = { 0.8, 1.6 } },
	-- Il marche droit, d'un pas lourd, et part parfois en charge
	ObsidianRam = {
		Speed = 4.6,
		Path = "Straight",
		Go = { 2, 3.5 },
		Stop = { 1, 2 },
		Dash = { Chance = 0.35, Mult = 2.4 },
	},
	-- Elle détale en petits zigzags paniqués, puis s'arrête net pour crier
	Mandrake = { Speed = 5, Path = "Zigzag", Amp = 3, Turns = 2, Go = { 1.5, 3 }, Stop = { 1.5, 3 } },
	-- Il trottine en zigzag large, et s'arrête souvent : c'est lourd, un volcan
	VolcanoCrab = { Speed = 5, Path = "Zigzag", Amp = 2.5, Turns = 1, Go = { 2, 3.5 }, Stop = { 1, 2 } },
	-- Il rôde en longues courbes, s'arrête pour flairer, et part parfois en chasse
	BlueflameWolf = {
		Speed = 6.5,
		Path = "Wave",
		Amp = 3,
		Turns = 0.75,
		Go = { 2, 3.5 },
		Stop = { 1, 2.2 },
		Dash = { Chance = 0.35, Mult = 2 },
	},
	-- Il traverse en vol, en grande courbe, et se pose parfois, le temps d'un regard
	Phoenix = { Speed = 9, Path = "Arc", Amp = 6, Drift = 7.5, Go = { 3, 5 }, Stop = { 1.5, 3 } },
	-- Il traverse tout droit, d'un pas qui ébranle le sol, et charge parfois d'un coup
	MagmaBehemoth = {
		Speed = 5.2,
		Path = "Straight",
		Drift = 8,
		Go = { 3, 4.5 },
		Stop = { 1.5, 3 },
		Dash = { Chance = 0.35, Mult = 2.4 },
	},
	-- Il avance droit, lentement, d'un pas lourd, et s'arrête longtemps pour regarder autour de lui
	MossGolem = { Speed = 3.2, Path = "Straight", Go = { 2, 3.5 }, Stop = { 2.5, 4 } },
	-- Il ondule en larges S, et s'arrête pour se dresser et fixer
	Basilisk = { Speed = 4.2, Path = "Wave", Amp = 3.5, Turns = 2, Go = { 2, 3.5 }, Stop = { 1.5, 3 } },
	-- Il avance d'un pas noble en large courbe, et s'arrête la tête haute pour regarder au loin
	Griffin = { Speed = 5.5, Path = "Arc", Amp = 6, Go = { 3, 5 }, Stop = { 2, 3.5 } },
	-- Elle rôde d'un côté à l'autre comme un fauve, puis s'arrête pour se chamailler
	Chimera = { Speed = 5.8, Path = "Zigzag", Amp = 4, Turns = 1, Go = { 2, 3.5 }, Stop = { 2, 3.5 } },
	-- Elle avance par petits bonds lourds de statue en large courbe, puis se pose pour jouer avec sa boule
	JadeLion = {
		Speed = 4.4,
		Path = "Arc",
		Amp = 4,
		Go = { 2.5, 4 },
		Stop = { 2, 3.5 },
		Hop = { Every = 1, Rest = 0.35 },
	},
	-- Elle avance lourdement en ondulant, et parfois charge d'un coup, gueule ouverte
	Devourer = {
		Speed = 4.8,
		Path = "Wave",
		Amp = 2.5,
		Turns = 2,
		Go = { 2, 4 },
		Stop = { 1.5, 3 },
		Dash = { Chance = 0.25, Mult = 1.8 },
	},
	-- Le roi des Ruines glisse sans se presser en très large courbe, et s'arrête pour déployer ses ailes
	FeatheredSerpent = { Speed = 4.6, Path = "Arc", Amp = 5, Go = { 3, 5 }, Stop = { 2.5, 4 } },
	-- Cimes célestes
	-- De grands bonds en serpentant, ailes battantes ; il s'arrête bomber le torse
	Wolpertinger = {
		Speed = 8.2,
		Path = "Wave",
		Amp = 4.5,
		Turns = 2.5,
		Go = { 1.5, 3 },
		Stop = { 1, 2 },
		Hop = { Every = 1, Rest = 0.14 },
	},
	-- Il se dandine en zigzag, trop lourd pour aller vite ; il s'arrête souvent picorer
	Alicanto = {
		Speed = 4.8,
		Path = "Zigzag",
		Amp = 3.5,
		Turns = 2,
		Go = { 1.5, 2.5 },
		Stop = { 1.5, 2.5 },
	},
	-- Elle boite en large courbe, comme autour d'une montagne, et s'arrête souvent essayer de tenir droit
	Dahu = { Speed = 4.9, Path = "Arc", Amp = 7, Go = { 2, 3.5 }, Stop = { 2, 4 } },
	-- Il traverse au grand galop en large courbe, parfois d'un coup d'ailes, et s'arrête se cabrer
	Pegasus = {
		Speed = 9.4,
		Path = "Arc",
		Amp = 8,
		Go = { 2.5, 4 },
		Stop = { 2, 4 },
		Dash = { Chance = 0.3, Mult = 1.5 },
	},
	-- Elle traverse lentement en flottant, d'une seule longue vague, et s'arrête souffler son arc-en-ciel
	CloudWhale = { Speed = 4.3, Path = "Wave", Amp = 3, Turns = 0.5, Go = { 5, 7 }, Stop = { 2, 4 } },
	-- Il traverse en chasseur, d'un bord à l'autre, et charge souvent d'un coup comme la foudre
	ThunderTiger = {
		Speed = 6.3,
		Path = "Wave",
		Amp = 6,
		Turns = 1,
		Go = { 2.5, 4 },
		Stop = { 2, 4 },
		Dash = { Chance = 0.4, Mult = 2 },
	},
	-- Il traverse en vol, en large courbe, et se pose parfois crier sa colère
	StormRoc = { Speed = 8.2, Path = "Arc", Amp = 5, Drift = 7, Go = { 3.5, 5.5 }, Stop = { 2, 4 } },
	-- Le roi des Cimes traverse en vol, sans se presser, et s'arrête pour rugir
	ZenithDragon = { Speed = 7.2, Path = "Wave", Amp = 4, Turns = 1, Drift = 7, Go = { 4, 6 }, Stop = { 3, 5 } },
	-- Royaume d'ombre
	-- Il trottine en se dandinant d'un bord à l'autre, et s'arrête souvent pour faire le pitre
	LittleSkeleton = { Speed = 4.4, Path = "Wave", Amp = 2.5, Turns = 3, Go = { 1.5, 3 }, Stop = { 1.5, 3 } },
	-- Il flotte en glissant et fait un tour sur lui-même au milieu, puis s'arrête faire peur
	SheetGhost = { Speed = 5.2, Path = "Loop", Amp = 5, Go = { 2, 3.5 }, Stop = { 1.5, 3 } },
	-- Il traîne les pieds tout droit, lentement, et s'arrête souvent (il perd son bras)
	StitchedZombie = { Speed = 3.3, Path = "Straight", Go = { 2.5, 4 }, Stop = { 1.5, 3 } },
	-- Il sautille de travers en zigzag, mou comme un pantin
	PumpkinScarecrow = { Speed = 4.6, Path = "Zigzag", Amp = 3.5, Go = { 2, 3.5 }, Stop = { 1.5, 3 } },
	-- Il fait un grand détour en se pavanant, cape au vent, et s'arrête faire son numéro
	LittleVampire = { Speed = 4.4, Path = "Arc", Amp = 5, Go = { 2.5, 4 }, Stop = { 2, 3.5 } },
	-- Elle erre lentement en flottant, d'un bord à l'autre, et s'arrête longtemps chercher autour d'elle
	WhiteLady = { Speed = 3, Path = "Wave", Amp = 3.5, Turns = 2, Go = { 3, 4.5 }, Stop = { 2.5, 4 } },
	-- Il charge tout droit au galop, et repart parfois plus vite encore, l'épée pointée devant
	HeadlessRider = {
		Speed = 6.6,
		Path = "Straight",
		Drift = 9,
		Go = { 2.5, 4 },
		Stop = { 2, 3.5 },
		Dash = { Chance = 0.45, Mult = 2.2 },
	},
	-- Il avance d'un pas lourd en grand arc, en roi, et s'arrête longtemps pour cracher le feu
	BoneDragon = { Speed = 4, Path = "Arc", Amp = 4, Go = { 2.5, 4 }, Stop = { 2.5, 4 } },
	-- Cosmos
	-- Il trottine en serpentant, file parfois d'un coup, et s'arrête faire coucou
	LittleAlien = {
		Speed = 4.8,
		Path = "Wave",
		Amp = 3,
		Turns = 2,
		Go = { 1.5, 3 },
		Stop = { 2, 3.5 },
		Dash = { Chance = 0.25, Mult = 1.7 },
	},
	-- Il trotte, et ses réacteurs le font filer d'un coup une fois sur trois
	AstroPup = {
		Speed = 6.2,
		Path = "Wave",
		Amp = 3,
		Turns = 1,
		Go = { 2, 4 },
		Stop = { 2, 4 },
		Dash = { Chance = 0.35, Mult = 1.8 },
	},
	-- Elle nage par petites poussées, en larges courbes, et s'arrête souvent flotter sur place
	NebulaJelly = { Speed = 4.4, Path = "Wave", Amp = 4, Turns = 1, Go = { 3, 5 }, Stop = { 2, 4 } },
	-- Il trottine derrière sa lune, s'arrête pour la guetter, et lui court parfois après
	PlanetCat = {
		Speed = 4.6,
		Path = "Wave",
		Amp = 3,
		Turns = 1,
		Go = { 2.5, 4.5 },
		Stop = { 2, 4 },
		Dash = { Chance = 0.3, Mult = 1.7 },
	},
	-- Il se pavane en long virage et s'arrête souvent pour faire la roue
	GalaxyPeacock = { Speed = 4.8, Path = "Arc", Amp = 4, Drift = 5, Go = { 2.5, 4 }, Stop = { 3.5, 6 } },
	-- Elle avance à pas lents, se fige longtemps, puis file parfois d'un coup
	CometMantis = {
		Speed = 4.2,
		Path = "Zigzag",
		Amp = 2.5,
		Turns = 1,
		Go = { 1.5, 3 },
		Stop = { 3, 5.5 },
		Dash = { Chance = 0.35, Mult = 2.4 },
		Drift = 5,
	},
	-- Il trotte, s'arrête le temps de tirer une flèche, et repart parfois au galop
	StarCentaur = {
		Speed = 7,
		Path = "Arc",
		Amp = 4,
		Go = { 2.5, 4.5 },
		Stop = { 5.8, 8.4 },
		Dash = { Chance = 0.35, Mult = 2 },
		Drift = 7,
	},
	-- Il avance en roi, d'un pas lourd, et s'arrête le temps d'avaler ses planètes, de rugir et de les recracher
	StarDevourer = { Speed = 4.4, Path = "Arc", Amp = 6, Go = { 3, 5 }, Stop = { 6.4, 8.6 } },
	-- Château
	-- Il trottine en serpentant comme un petit chien, le couvercle qui claque, et s'arrête souvent
	Mimic = { Speed = 4.8, Path = "Wave", Amp = 2, Turns = 3, Go = { 1.5, 3 }, Stop = { 1.5, 3 } },
	-- Elle trotte en changeant de côté d'un coup, comme une chèvre, et s'arrête croiser les cornes
	Yale = { Speed = 5.4, Path = "Zigzag", Amp = 3.5, Turns = 2, Go = { 2, 3.5 }, Stop = { 2, 3.5 } },
	-- Il ondule en serpentant large, et s'arrête souvent : ses deux têtes se chamaillent
	Amphisbaena = { Speed = 4.4, Path = "Wave", Amp = 3, Turns = 3, Go = { 2.5, 4 }, Stop = { 2, 3.5 } },
	-- Elle sautille avec sa corniche, un bond après l'autre, et se refige souvent en statue
	Gargoyle = {
		Speed = 5,
		Path = "Wave",
		Amp = 2.5,
		Turns = 1,
		Go = { 2, 3.5 },
		Stop = { 2.5, 4 },
		Hop = { Every = 1, Rest = 0.35 },
	},
	-- Elle trotte en grand détour, part parfois au galop, et s'arrête faire la belle
	Unicorn = {
		Speed = 7,
		Path = "Arc",
		Amp = 5,
		Go = { 2.5, 4 },
		Stop = { 2, 3 },
		Dash = { Chance = 0.33, Mult = 1.8 },
	},
	-- Elle rôde en zigzag à pas lourds, s'arrête à l'affût, et bondit parfois d'un coup
	Gevaudan = {
		Speed = 6,
		Path = "Zigzag",
		Amp = 4,
		Turns = 2.5,
		Go = { 1.5, 3 },
		Stop = { 1.5, 2.5 },
		Dash = { Chance = 0.5, Mult = 2.2 },
	},
	-- Japon féodal
	-- Il bondit en zigzag sur une jambe, et s'arrête sauter en l'air pour redescendre en planant
	HauntedUmbrella = {
		Speed = 6.5,
		Path = "Zigzag",
		Amp = 4,
		Turns = 2.5,
		Go = { 1.5, 3 },
		Stop = { 4.5, 6.5 },
		Hop = { Every = 1, Rest = 0.16 },
	},
	-- Il se dandine en ondulant, et s'arrête longtemps jouer du tambour
	TanukiDrum = {
		Speed = 4.2,
		Path = "Wave",
		Amp = 3,
		Turns = 2,
		Go = { 2, 3.5 },
		Stop = { 5, 7 },
	},
	-- Elle file par bonds en zigzag, avec des pointes de vitesse, et s'arrête tourner en tourbillon
	WindWeasel = {
		Speed = 9.8,
		Path = "Zigzag",
		Amp = 5,
		Turns = 3,
		Go = { 1.5, 3 },
		Stop = { 3, 6 },
		Dash = { Chance = 0.4, Mult = 1.6 },
	},
	-- Il avance tout droit d'un pas lourd, charge souvent, et s'arrête saluer et s'envoler
	SamuraiBeetle = {
		Speed = 5.6,
		Path = "Straight",
		Go = { 2, 3.5 },
		Stop = { 4, 7 },
		Dash = { Chance = 0.5, Mult = 1.9 },
	},
	-- Il serpente lentement, le ventre au sol, et s'arrête longtemps faire trembler la terre
	QuakeCatfish = {
		Speed = 5.2,
		Path = "Wave",
		Amp = 4,
		Turns = 2,
		Go = { 2.5, 4 },
		Stop = { 4, 7 },
		Dash = { Chance = 0.25, Mult = 1.6 },
	},
	-- Il patrouille d'un pas sûr en grande courbe, s'arrête longtemps, et part parfois en courant
	Tengu = {
		Speed = 6.2,
		Path = "Arc",
		Amp = 9,
		Go = { 2.5, 4 },
		Stop = { 4, 7 },
		Dash = { Chance = 0.35, Mult = 1.7 },
	},
	-- Elle avance par à-coups en changeant de côté, se fige longtemps à l'affût, et fonce une fois sur deux
	DemonSpider = {
		Speed = 5.4,
		Path = "Zigzag",
		Amp = 6,
		Turns = 1.5,
		Go = { 1.5, 2.8 },
		Stop = { 5.6, 8 },
		Dash = { Chance = 0.5, Mult = 2 },
	},
	-- La reine traverse en une seule grande ondulation, sans se presser, et s'arrête le temps de lancer ses neuf flammes
	NineTailedVixen = {
		Speed = 6.4,
		Path = "Wave",
		Amp = 6,
		Turns = 1,
		Go = { 3, 5 },
		Stop = { 6.4, 8.6 },
	},
	-- Il flotte en petites boucles curieuses, et s'arrête longtemps se gonfler et rebondir
	Pufferfish = {
		Speed = 5.4,
		Path = "Loop",
		Amp = 4,
		Go = { 2, 3.5 },
		Stop = { 4.5, 7 },
	},
	-- Il se dandine en zigzag comme un voleur qui file, et s'arrête jongler avec sa gemme
	ThiefPelican = {
		Speed = 5.2,
		Path = "Zigzag",
		Amp = 4.5,
		Turns = 1.5,
		Go = { 1.8, 3.2 },
		Stop = { 4, 7 },
		Dash = { Chance = 0.35, Mult = 1.6 },
	},
	-- Il fait sa ronde à petits pas pressés, en ondulant, et s'arrête longtemps réparer une fuite
	ShipKobold = {
		Speed = 4.6,
		Path = "Wave",
		Amp = 3.5,
		Turns = 2.5,
		Go = { 2, 3.5 },
		Stop = { 5, 7.5 },
	},
	-- Il traverse en zigzag, d'attaque en esquive, avec des fentes rapides, et s'arrête longtemps faire son numéro d'escrime
	DuelistNarwhal = {
		Speed = 6.6,
		Path = "Zigzag",
		Amp = 4,
		Turns = 2,
		Go = { 1.8, 3.2 },
		Stop = { 4, 7 },
		Dash = { Chance = 0.4, Mult = 2 },
	},
	-- Le colosse avance droit et lourdement, et s'arrête longtemps pour tirer au canon
	CannoneerWalrus = {
		Speed = 4.1,
		Path = "Straight",
		Drift = 7,
		Go = { 3.5, 5.5 },
		Stop = { 4.5, 7.5 },
	},
	-- Elle glisse en larges ondulations, s'arrête longtemps, et file parfois d'un coup
	Melusine = {
		Speed = 5.8,
		Path = "Wave",
		Amp = 5,
		Turns = 2.5,
		Go = { 2.5, 4 },
		Stop = { 4, 7 },
		Dash = { Chance = 0.3, Mult = 1.8 },
	},
	-- Le roi du Château avance tout droit d'un pas lourd, s'arrête longtemps, et charge souvent
	Tarasque = {
		Speed = 4.3,
		Path = "Straight",
		Go = { 2.5, 4 },
		Stop = { 4, 7 },
		Dash = { Chance = 0.4, Mult = 2.4 },
	},
	-- Le biscuit qui s'enfuit : il court vite en changeant de côté, s'arrête à peine, et file souvent d'un coup
	GingerbreadMan = {
		Speed = 10.5,
		Path = "Zigzag",
		Amp = 5,
		Turns = 2,
		Go = { 2, 3.5 },
		Stop = { 0.6, 1.2 },
		Dash = { Chance = 0.35, Mult = 1.8 },
	},
	-- Elle avance par petits bonds en zigzag, et s'arrête souvent pour trembler
	WobblyJelly = {
		Speed = 4.7,
		Path = "Zigzag",
		Amp = 2,
		Turns = 2.5,
		Go = { 1.5, 3 },
		Stop = { 1.5, 3 },
		Hop = { Every = 1, Rest = 0.3 },
	},
	-- Elle rampe droit devant elle, lourde, et s'arrête longtemps à l'affût derrière son leurre
	WreckAngler = {
		Speed = 3.8,
		Path = "Straight",
		Drift = 6,
		Go = { 3, 5 },
		Stop = { 5, 8 },
	},
	-- Elle décrit un grand tour sur elle-même, comme le tourbillon qu'elle est, et s'arrête longtemps plonger et rejaillir
	Charybdis = {
		Speed = 5.6,
		Path = "Loop",
		Amp = 6.5,
		Go = { 3, 5 },
		Stop = { 4.5, 7 },
	},
	-- La fée volette en boucles, se pose un instant puis repart
	SugarPlumFairy = {
		Speed = 6.4,
		Path = "Loop",
		Amp = 4,
		Go = { 2, 3.5 },
		Stop = { 1.2, 2.5 },
	},
	-- Le grand yéti avance lourdement en ondulant, s'arrête longtemps et charge parfois
	CottonYeti = {
		Speed = 4.9,
		Path = "Wave",
		Amp = 3,
		Turns = 1.5,
		Go = { 3, 5 },
		Stop = { 1.5, 3 },
		Dash = { Chance = 0.25, Mult = 1.6 },
	},
	-- Le Krampus avance d'un pas lourd et droit, s'arrête pour menacer et fonce parfois
	CandyKrampus = {
		Speed = 5.8,
		Path = "Straight",
		Go = { 2.5, 4 },
		Stop = { 1.2, 2.2 },
		Dash = { Chance = 0.3, Mult = 1.9 },
	},
	-- La manticore rôde en arc de cercle, guette longtemps puis bondit
	SourManticore = {
		Speed = 7.2,
		Path = "Arc",
		Amp = 5,
		Go = { 2, 3.5 },
		Stop = { 2, 3.5 },
		Dash = { Chance = 0.4, Mult = 2 },
	},
	-- Il louvoie comme un voilier contre le vent, lourd, et s'arrête le temps d'une bordée
	CursedGalleon = {
		Speed = 4.8,
		Path = "Wave",
		Amp = 5,
		Turns = 1,
		Go = { 3.5, 5.5 },
		Stop = { 7, 8.5 },
		Drift = 6,
	},
	-- La Maison se dandine en zigzag sur ses pattes d'oiseau et s'arrête souvent pour fumer
	GingerbreadHouse = {
		Speed = 4.4,
		Path = "Zigzag",
		Amp = 2.5,
		Turns = 2,
		Go = { 1.5, 3 },
		Stop = { 1.5, 2.8 },
	},
	-- Le Dragon traverse lentement, fait un grand tour sur lui-même au milieu du couloir et s'arrête pour parader
	SugarDragon = {
		Speed = 6.8,
		Path = "Loop",
		Amp = 6,
		Go = { 3, 5 },
		Stop = { 2, 3.5 },
		Drift = 6,
	},
	-- Le Compsognathus serpente au pas de course et pique parfois un sprint
	FernCompso = {
		Speed = 7.5,
		Path = "Wave",
		Amp = 3,
		Turns = 3,
		Go = { 1.2, 2.4 },
		Stop = { 1, 2 },
		Dash = { Chance = 0.35, Mult = 1.8 },
	},
	-- Le Pachycéphalosaure avance droit et lourdement, et fonce parfois tête baissée
	GeodePachy = {
		Speed = 5.4,
		Path = "Straight",
		Go = { 1.8, 3.2 },
		Stop = { 1.4, 2.8 },
		Dash = { Chance = 0.45, Mult = 2.4 },
	},
	-- Le Parasaurolophus avance d'un pas tranquille en décrivant de grandes courbes
	FlutePara = {
		Speed = 4.7,
		Path = "Arc",
		Amp = 4,
		Go = { 2, 3.5 },
		Stop = { 1.5, 3 },
	},
	-- Le Stégosaure avance droit, lentement et lourdement
	AmberStego = {
		Speed = 3.5,
		Path = "Straight",
		Go = { 3, 5 },
		Stop = { 2, 3.5 },
	},
	-- L'Ankylosaure avance droit, très lentement, comme un char
	BasaltAnky = {
		Speed = 2.5,
		Path = "Straight",
		Go = { 3, 5.5 },
		Stop = { 2.5, 4 },
	},
	-- Le Ptéranodon avance à grandes enjambées en zigzag
	StormPtera = {
		Speed = 5.2,
		Path = "Wave",
		Amp = 3,
		Turns = 2,
		Go = { 2, 3.5 },
		Stop = { 1.5, 3 },
	},
	-- Le Spinosaure avance à grands pas, en larges courbes comme un nageur
	TideSpino = {
		Speed = 4.6,
		Path = "Arc",
		Amp = 3.5,
		Go = { 2.5, 4 },
		Stop = { 2, 3.5 },
	},
	-- Le Brachiosaure avance droit, lentement, d'un pas de géant
	ForestBrachio = {
		Speed = 2.9,
		Path = "Straight",
		Go = { 3.5, 6 },
		Stop = { 2.5, 4.5 },
	},
	-- Le Chat glitch trottine en changeant de côté d'un coup, comme un écran qui saute
	GlitchCat = {
		Speed = 7,
		Path = "Zigzag",
		Amp = 3,
		Turns = 3,
		Go = { 1.2, 2.2 },
		Stop = { 1.0, 2.0 },
		Dash = { Chance = 0.4, Mult = 2.2 },
	},
	-- Le Gremlin des câbles trottine en serpentant, l'air sournois, et s'arrête souvent
	CableGremlin = {
		Speed = 5.8,
		Path = "Wave",
		Amp = 2.5,
		Turns = 2,
		Go = { 1.0, 2.0 },
		Stop = { 1.2, 2.4 },
		Dash = { Chance = 0.3, Mult = 2.0 },
	},
	-- L'Homme-papillon se dandine en battant des ailes et fait parfois une boucle, attiré par une lumière
	NeonMothman = {
		Speed = 6.2,
		Path = "Loop",
		Amp = 3.5,
		Go = { 1.5, 3.0 },
		Stop = { 1.0, 2.2 },
		Dash = { Chance = 0.3, Mult = 1.8 },
	},
	-- La borne du Génie avance par petits sauts en décrivant une grande courbe, le génie bras croisés
	SignGenie = {
		Speed = 5,
		Path = "Arc",
		Amp = 3,
		Go = { 2.0, 3.5 },
		Stop = { 1.5, 3.0 },
		Dash = { Chance = 0.2, Mult = 1.6 },
	},
	-- Le Raijū file en zigzag comme un éclair, avec de brusques accélérations
	Raiju = {
		Speed = 8,
		Path = "Zigzag",
		Amp = 3.5,
		Turns = 2,
		Go = { 1.2, 2.4 },
		Stop = { 0.8, 1.6 },
		Dash = { Chance = 0.4, Mult = 2.2 },
	},
	-- Le Minotaure avance lourdement tout droit, puis charge tête baissée
	ArcadeMinotaur = {
		Speed = 6.3,
		Path = "Straight",
		Go = { 2.5, 4.0 },
		Stop = { 1.2, 2.2 },
		Dash = { Chance = 0.45, Mult = 2.4 },
	},
	-- Le Sphinx avance d'un pas lent et souverain, en grandes vagues
	ScreenSphinx = {
		Speed = 4.4,
		Path = "Wave",
		Amp = 4.5,
		Turns = 1,
		Go = { 3.0, 5.0 },
		Stop = { 2.0, 3.2 },
	},
	-- Le Mécha avance lourdement tout droit, avec de brèves poussées de ses tuyères
	GiantMecha = {
		Speed = 4.7,
		Path = "Straight",
		Go = { 3.0, 5.0 },
		Stop = { 1.5, 2.6 },
		Dash = { Chance = 0.3, Mult = 1.8 },
	},

	-- Événements météo (Config/Weather) : annoncés à tous, ils restent longtemps en vue, au milieu du couloir
	-- Le Hérisson-glaçon trottine en serpentant, puis part d'un coup comme une boule de neige
	IcicleHedgehog = {
		Speed = 5.4,
		Path = "Wave",
		Amp = 3.5,
		Turns = 2,
		Go = { 1.5, 2.6 },
		Stop = { 1.2, 2.2 },
		Dash = { Chance = 0.35, Mult = 2.4 },
	},
	-- Le Yack du blizzard charge tout droit, puis s'arrête souffler
	BlizzardYak = {
		Speed = 5,
		Path = "Straight",
		Go = { 2.5, 4 },
		Stop = { 2, 3.2 },
		Dash = { Chance = 0.3, Mult = 1.9 },
	},
	-- Le Pangolin météore fait un grand détour, le nez au sol
	MeteorPangolin = { Speed = 4.9, Path = "Arc", Amp = 6, Go = { 2, 3.4 }, Stop = { 1.3, 2.4 } },
	-- Le Tamanoir-comète avance en larges courbes, sa queue de comète derrière lui
	CometAnteater = { Speed = 4.5, Path = "Wave", Amp = 5, Turns = 1, Go = { 2.6, 4.4 }, Stop = { 1.8, 3 } },
	-- Le Diablotin trottine en petits zigzags serrés, comme un farceur qui cherche une bêtise à faire
	MarshmallowImp = {
		Speed = 5.6,
		Path = "Zigzag",
		Amp = 2.2,
		Turns = 3,
		Go = { 1.5, 3.0 },
		Stop = { 1.2, 2.4 },
	},
	-- Le Feu follet file en boucles au ras du sol, avec de brusques accélérations
	WillOWisp = {
		Speed = 6.8,
		Path = "Loop",
		Amp = 4.2,
		Go = { 1.5, 2.8 },
		Stop = { 0.8, 1.6 },
		Dash = { Chance = 0.35, Mult = 1.9 },
	},
	-- Le Kobold trotte droit devant d'un pas lourd, s'arrête souvent pour souffler
	ForgeKobold = {
		Speed = 4.9,
		Path = "Straight",
		Go = { 1.6, 2.8 },
		Stop = { 1.4, 2.6 },
	},
	-- Le Passeur glisse en longues courbes lentes, comme sur une eau calme
	StyxFerryman = {
		Speed = 5.1,
		Path = "Wave",
		Amp = 3.5,
		Turns = 1,
		Drift = 9,
		Go = { 3.0, 5.0 },
		Stop = { 1.5, 2.5 },
	},
	ErrorChameleon = {
		Speed = 4.3,
		Path = "Zigzag",
		Amp = 3,
		Turns = 2,
		Go = { 1.2, 2.4 },
		Stop = { 1.2, 2.4 },
		Dash = { Chance = 0.4, Mult = 3 },
	},
	JumbledPlatypus = {
		Speed = 5.1,
		Path = "Loop",
		Amp = 5,
		Go = { 1.6, 3 },
		Stop = { 1, 2 },
	},
	TrojanHorse = {
		Speed = 5.2,
		Path = "Straight",
		Go = { 2.6, 4.2 },
		Stop = { 2, 3.4 },
		Dash = { Chance = 0.2, Mult = 2.2 },
	},
	DesyncCerberus = {
		Speed = 5.6,
		Path = "Arc",
		Amp = 4,
		Go = { 2.4, 4 },
		Stop = { 1.8, 3.2 },
		Dash = { Chance = 0.35, Mult = 2 },
	},
	-- Le Cauchemar trotte fièrement tout droit, avec de brusques élans
	Nightmare = {
		Speed = 6.4,
		Path = "Straight",
		Drift = 9,
		Go = { 2.5, 4.0 },
		Stop = { 1.4, 2.4 },
		Dash = { Chance = 0.35, Mult = 1.9 },
	},
	-- Le Cyclope avance lourdement tout droit, en se balançant
	ForgeCyclops = {
		Speed = 4.25,
		Path = "Straight",
		Go = { 3.0, 5.0 },
		Stop = { 1.6, 2.8 },
	},
	-- L'Hécatonchire avance d'un pas lourd, en traînant ses boulets, et s'arrête souvent
	Hecatoncheir = {
		Speed = 3.7,
		Path = "Straight",
		Drift = 6,
		Go = { 2.4, 4.0 },
		Stop = { 2.0, 3.2 },
	},
	-- Le Cerbère patrouille en grand détour, au trot, avec une pointe de vitesse de temps en temps
	Cerberus = {
		Speed = 5.6,
		Path = "Arc",
		Amp = 5,
		Drift = 6,
		Go = { 3.0, 5.0 },
		Stop = { 1.2, 2.2 },
		Dash = { Chance = 0.25, Mult = 1.6 },
	},
	-- Le Chaton chérubin trotte en zigzag, s'arrête pour guetter et repart d'un bond
	CherubKitten = {
		Speed = 6.4,
		Path = "Zigzag",
		Amp = 2.4,
		Turns = 2,
		Go = { 1.2, 2.4 },
		Stop = { 1.0, 2.2 },
		Dash = { Chance = 0.3, Mult = 1.8 },
	},
	-- L'Angelot se dandine en serpentant, ailes qui frétillent, et s'arrête souvent
	LittleAngel = {
		Speed = 4.4,
		Path = "Wave",
		Amp = 1.8,
		Turns = 2,
		Go = { 1.6, 3.0 },
		Stop = { 1.2, 2.4 },
	},
	-- Le Sanglier-hache fonce en larges zigzags, tête basse
	AxeBoar = {
		Speed = 6.2,
		Path = "Zigzag",
		Amp = 5,
		Turns = 2,
		Go = { 1.8, 3.2 },
		Stop = { 1.6, 2.8 },
		Dash = { Chance = 0.4, Mult = 2.4 },
	},
	-- Le Faucon-sabre plane au ras du sol en une grande courbe
	SaberFalcon = {
		Speed = 8.4,
		Path = "Arc",
		Amp = 9,
		Go = { 2.4, 4.2 },
		Stop = { 1.4, 2.6 },
		Dash = { Chance = 0.3, Mult = 1.9 },
	},
	-- L'Ours aux mille épées avance droit devant lui, sans se presser
	ThousandSwordBear = {
		Speed = 3.9,
		Path = "Straight",
		Go = { 3.2, 5.4 },
		Stop = { 2.4, 4.2 },
	},
	-- Le Qilin d'or trotte en larges courbes, s'arrête longtemps, tête haute
	GoldenQilin = {
		Speed = 5.8,
		Path = "Arc",
		Amp = 6,
		Go = { 2.2, 3.6 },
		Stop = { 1.8, 3.2 },
	},
	-- Le Lamassu avance lentement tout droit, en gardien, et fait de longues haltes
	Lamassu = {
		Speed = 3.65,
		Path = "Straight",
		Go = { 3.0, 5.0 },
		Stop = { 2.4, 4.0 },
	},
	-- Il avance droit, d'un pas lourd et régulier, et s'arrête longtemps monter la garde
	CelestialPaladin = {
		Speed = 3.1,
		Path = "Straight",
		Go = { 3, 5 },
		Stop = { 2.5, 4 },
	},
	-- Elle roule en ondulant doucement, comme une roue lâchée sur une pente, et s'arrête flotter un moment
	CelestialWheel = {
		Speed = 5.3,
		Path = "Wave",
		Amp = 3,
		Turns = 1,
		Go = { 3, 5 },
		Stop = { 2, 3.5 },
	},
	-- Il avance d'un pas de guerrier, en arc large, et s'arrête droit, l'épée levée devant lui
	Seraph = {
		Speed = 3.3,
		Path = "Arc",
		Amp = 5,
		Go = { 3, 5 },
		Stop = { 2.5, 4 },
	},
	-- Il glisse lentement tout droit sur son trône, majestueux, et s'arrête longtemps
	CelestialSovereign = {
		Speed = 2.2,
		Path = "Straight",
		Go = { 3, 5 },
		Stop = { 3, 5 },
	},
	-- De petits bonds pressés en serpentant ; il s'arrête, l'air de garder le coin
	WreathRobin = {
		Speed = 6.4,
		Path = "Wave",
		Amp = 4,
		Turns = 2.5,
		Go = { 1.4, 2.8 },
		Stop = { 1, 2.2 },
		Hop = { Every = 1, Rest = 0.1 },
	},
	-- Il avance tout droit, sans se presser : c'est aux autres de s'écarter
	FirMoose = {
		Speed = 4.7,
		Path = "Straight",
		Go = { 2.8, 4.4 },
		Stop = { 2.2, 3.4 },
		Dash = { Chance = 0.2, Mult = 1.7 },
	},
	-- Elle se dandine en grands virages et s'arrête surveiller les environs
	ParcelGoose = {
		Speed = 5.6,
		Path = "Wave",
		Amp = 5,
		Turns = 1.5,
		Go = { 1.6, 3 },
		Stop = { 1.2, 2.4 },
		Dash = { Chance = 0.25, Mult = 1.8 },
	},
	-- Il défile au pas, tourne d'un coup, s'arrête au garde-à-vous
	NutcrackerSquirrel = {
		Speed = 6.2,
		Path = "Zigzag",
		Amp = 5,
		Turns = 1,
		Go = { 2, 3.2 },
		Stop = { 1.4, 2.4 },
	},
	-- Très lente, elle fait un grand détour et se repose souvent
	SnowglobeTortoise = {
		Speed = 3.8,
		Path = "Arc",
		Amp = 5,
		Go = { 2.6, 4 },
		Stop = { 2, 3.2 },
	},
	-- Il avance lourdement, droit devant, et charge d'un coup, toutes cloches dehors
	ChimeOx = {
		Speed = 4.4,
		Path = "Straight",
		Go = { 2.4, 4 },
		Stop = { 2.2, 3.4 },
		Dash = { Chance = 0.3, Mult = 2 },
	},
	-- Un pas lourd de gardien, un grand détour, et de longs arrêts à guetter l'heure
	ClockOwl = {
		Speed = 4.5,
		Path = "Arc",
		Amp = 3,
		Go = { 2.6, 4.2 },
		Stop = { 2.4, 3.8 },
		Dash = { Chance = 0.2, Mult = 1.8 },
	},
	-- Il avance comme le boss : lent et lourd, tout droit, avec de longs arrêts pour faire peur
	MiniTitan = {
		Speed = 4,
		Path = "Straight",
		Go = { 3, 4.8 },
		Stop = { 2.4, 3.8 },
		Dash = { Chance = 0.2, Mult = 1.7 },
	},
	-- Il trottine d'un côté à l'autre, et file dès qu'une fusée le chauffe
	RocketPorcupine = {
		Speed = 5.7,
		Path = "Zigzag",
		Amp = 4,
		Turns = 3,
		Go = { 1.8, 3.4 },
		Stop = { 1.6, 2.8 },
		Dash = { Chance = 0.45, Mult = 2.1 },
	},
	-- Il danse en marchant : de grands lacets, et des arrêts pour marquer le rythme
	DiscoPanda = {
		Speed = 4.35,
		Path = "Wave",
		Amp = 3.5,
		Turns = 3,
		Go = { 2.2, 3.8 },
		Stop = { 2, 3.4 },
		Dash = { Chance = 0.25, Mult = 1.7 },
	},
	-- Il défile tout droit, le torse bombé, et s'arrête souvent pour surveiller son monde
	DawnRooster = {
		Speed = 4.9,
		Path = "Straight",
		Go = { 1.6, 3 },
		Stop = { 1.4, 2.6 },
		Dash = { Chance = 0.3, Mult = 2.2 },
	},
	-- Il glisse en longues courbes et se fige pour hypnotiser
	HourglassCobra = {
		Speed = 4.15,
		Path = "Wave",
		Amp = 5,
		Turns = 2,
		Go = { 2.4, 4 },
		Stop = { 2.2, 3.6 },
		Dash = { Chance = 0.35, Mult = 2.4 },
	},
} :: { [string]: Move }

return AnimalMoves
