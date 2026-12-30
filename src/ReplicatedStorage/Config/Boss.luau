--!strict
-- Boss du Nouvel An (doc 14) : dates, horaire du portail, dégâts, vie, roulade, étourdissement, attaques.
-- Les calculs sont dans Shared/BossMath, les mêmes pour le serveur et le client. Les gestes du titan sont dans
-- Config/BossScene ; ici, seulement ce qui change le combat.
-- Durées en secondes, distances en studs, heures en secondes Unix.

export type Pet = { Id: string, Chances: { [string]: number }, Wins: number?, Mutation: string? }

local Boss = {}

-- Tout l'event du Nouvel An : les mêmes heures que sa saison (Config/Season), pendant que Noël est en pause
Boss.OpensAt = 1798743600 -- jeudi 31 déc. 2026, 20 h (Paris)
Boss.EndsAt = 1798887600 -- samedi 2 janv. 2027, midi (Paris)
Boss.ShowsAt = Boss.OpensAt -- le portail se voit dans le lobby, fermé, dès cette heure

-- Secours : clé de configuration en ligne (Creator Hub > Configs), « on », « off » ou « auto », sans republier
Boss.Switch = "BossMode"

-- Le portail s'ouvre toutes les 10 minutes, à partir de l'heure pile : une fois exactement à minuit
Boss.Portal = {
	Period = 600,
	Offset = 0,
	OpenSeconds = 45,
	Soon = 60, -- annonce avant l'ouverture
	Beat = 10, -- les dernières secondes s'entendent
	-- Sa place dans le lobby, au sol : à gauche, contre le mur, là où était la machine du pôle Nord, face aux bases
	X = -66,
	Z = 10,
	Yaw = 180,
	Front = 9, -- la touche pour entrer est devant lui…
	Distance = 8, -- …et se voit de si loin ; pas depuis la ligne de lancement
	Slack = 8, -- tolérance du serveur sur cette distance
}

-- Un combat : on n'est posé dans l'arène qu'une fois chargée chez soi
Boss.Flow = {
	LoadSeconds = 20, -- au-delà, le joueur reste au lobby
	MeshSeconds = 10, -- attente des maillages et des textures au plus : le sol est là, le reste finit d'arriver
	LoadNotice = 1, -- s'il attend plus que ça, on lui dit que l'arène arrive
	-- L'entrée du titan, puis sa fin, durent ce que disent leurs gestes (Config/BossScene.Clips). Elles partent un peu après
	-- l'annonce du serveur : même celui qui est loin en voit le début
	ArriveLead = 0.6,
	DefeatLead = 0.25,
	ReadySeconds = 3, -- compte à rebours
	FightSeconds = 150,
	EndSeconds = 7, -- victoire ou fuite : le temps de lire son score, puis retour devant sa base
	StreamSeconds = 1.5, -- au retour, attente du lobby au plus
	FirstAttack = 2.2, -- temps de courir jusqu'à la main
}

-- Une lame plus avancée frappe plus fort, sans écraser les autres : 10 à 50 environ sur les 25 lames
Boss.Damage = { Base = 10, Growth = 1.07, Hot = 2 }

Boss.Swing = {
	Interval = 0.5, -- maintenir ou cliquer : jamais plus vite
	Reach = 9, -- depuis le bord de la main ou de l'épée
	ReachSlack = 5, -- tolérance du serveur
	Burst = 2, -- coups que le réseau peut livrer d'un bloc
	Face = 16, -- plus près que ça, le joueur se tourne vers ce qu'il frappe
}

-- Vie du boss, en coups de la lame de chaque joueur présent
-- Assez pour qu'on perde sans jamais esquiver, et qu'un bon joueur gagne en 1 min 30 environ (BossTest le vérifie)
Boss.Health = { HitsPerPlayer = 195 }

Boss.Roll = { Distance = 14, Seconds = 0.35, Safe = 0.35, Cooldown = 1 }

-- Touché : projeté, étourdi, puis protégé
Boss.Touch = { Stun = 1.5, Protect = 0.8, Knock = 20, KnockSeconds = 0.4 }

-- L'esquive est jugée sur l'écran du joueur, puis vérifiée par le serveur (doc 14 §7)
Boss.Judge = {
	LateGrace = 0.1, -- une roulade partie si peu après le contact compte encore
	Margin = 0.3, -- marge du serveur, en plus du trajet
	MaxPing = 0.7, -- trajet pris en compte au plus
	Settle = 2, -- le serveur juge ce temps-là après l'attaque : les messages en retard sont arrivés
	MaxPressAge = 2, -- une action annoncée plus vieille prend l'heure de réception
	ClockSlack = 0.25, -- avance tolérée de l'horloge du client
	CooldownSlack = 0.1,
	SampleSeconds = 0.05, -- positions gardées par le serveur
	HistorySeconds = 8,
}

Boss.Attacks = {
	Lead = 0.4, -- chaque attaque part au client avec cette avance : l'annonce est entière malgré le trajet
	Every = 3, -- entre deux attaques, hors surchauffe
	EveryLow = 2.4, -- la même chose quand il n'a presque plus de vie : il s'énerve peu à peu
	AfterHot = 0.7, -- après une surchauffe : il a le temps de se relever
	-- Suite : la main et l'épée à tour de rôle, des éclairs après chacune, une onde de temps en temps
	BeforeShock = 2, -- autres attaques avant une onde, au moins
	MostBeforeShock = 4,
	ShockChance = 0.4,
	BoltsAgain = 0.2, -- deux volées de suite
	BeamChance = 0.2, -- au lieu d'une onde ou d'un bras : une fois entre deux ondes, jamais avant la première
	MostBeforeBeam = 2, -- après deux ondes sans rayon, il en vient un à la place de la troisième
	AfterBeam = 0.3, -- il a ramené ses bras
	-- Sous cette part de vie, la main et l'épée frappent l'une après l'autre
	DoubleBelow = 0.5,
	DoubleGap = 1.9, -- la première est tombée : on a vu où se mettre avant la seconde
	AfterDouble = 1.6,
}

-- L'épée frappe le milieu de l'arène : un anneau en part. Sauter par-dessus ou rouler quand il arrive. Mêmes temps que le geste `Shock` de
-- Config/BossScene
Boss.Shock = {
	Warn = 0.9,
	Speed = 32, -- plus vite que la marche (World.WalkSpeed), sinon on fuit au lieu de rouler
	Width = 2,
	Body = 0.6, -- épaisseur du joueur, un peu plus fine que nature : le doute lui profite
	Height = 2.6, -- telle qu'on la voit
	Clear = 1.4, -- les pieds plus haut que ça : il est passé par-dessus
	From = 4, -- son rayon au départ
	To = 49, -- jusqu'au bord
	Stuck = 1.05, -- l'épée reste plantée
	Back = 1.45,
	Blade = { X = -2.5, Z = 2.5, Axis = { X = 0.82, Z = 0.57 }, Width = 6, Length = 26 }, -- la partie basse de la lame
}

-- Après chaque onde, le titan surchauffe : il s'effondre, son cœur-horloge arrive à hauteur de joueur. Il ne se frappe qu'à ce
-- moment, et les coups comptent double. Le geste est `Overheat` de Config/BossScene, mêmes temps (BossTest compare)
Boss.Overheat = {
	After = 1.05, -- après l'onde : l'épée se libère. L'anneau est au bord quand il arrive au sol
	Down = 0.55, -- à terre, depuis le début du geste
	Up = 4.55,
	Seconds = 5.6,
	-- À terre : le cœur, et le buste autour qui barre le bord de l'arène. Places comme pour la main
	Heart = { X = 1, Z = -34, Width = 24, Length = 16 },
	Torso = { X = 0, Z = -50, Width = 90, Length = 27 },
}

-- Le rayon : il écarte les bras, puis son cœur tire et balaie l'arène d'un côté à l'autre. Rouler quand il arrive. Mêmes temps et
-- mêmes tailles que le geste `Beam` et `Ray` de Config/BossScene (BossTest compare). Pendant ce temps, sa main n'est plus là
Boss.Beam = {
	Warn = 1,
	Seconds = 1.7,
	Back = 3, -- depuis le tir : ses bras sont revenus
	Pivot = { X = 0, Z = -27 }, -- il tourne autour de ce point, depuis le centre du sol
	Half = 80, -- degrés de chaque côté
	Reach = 82,
	Radius = 4.5,
	Forgive = 0.7,
	Lift = 0.5, -- la main s'en va, puis se repose
	Lower = 0.75,
}

-- Des éclairs tombent, un cercle sous chaque joueur et quelques-uns au hasard : sortir du cercle
Boss.Bolts = {
	Warn = 1.2,
	Radius = 7, -- comme Config/BossFx.Bolts.Radius, qui la dessine
	Forgive = 0.7, -- le cercle touche un peu moins large que dessiné
	Extra = 5,
	Gap = 5, -- passage toujours libre autour du cercle d'un joueur
	Tries = 12,
}

-- Le titan reste au bord de l'arène (Z négatif), seuls ses bras bougent (doc 14 §5, mesures du vrai modèle). Places depuis le
-- centre du sol ; X positifs : la droite des joueurs qui lui font face.
-- Sa main gauche est posée sur l'arène : c'est là qu'on frappe, à tout moment
Boss.Hand = {
	X = 32,
	Z = -22,
	Width = 34,
	Length = 30,
	Lift = 42, -- hauteur quand elle est levée
	Low = 0.05, -- plus haut que cette part de Lift, la lame ne l'atteint pas
	-- Ce qui est au sol (la main, l'épée, le corps effondré) écarte les joueurs
	Push = 1.5,
	PushSpeed = 60, -- studs par seconde : elles glissent le joueur dehors sans le téléporter
}

-- La main s'écrase sur un joueur : sortir du rectangle, ou rouler. Elle reste coincée ensuite, et les coups comptent double
Boss.Claw = {
	Warn = 1.2,
	Width = 36,
	Length = 32,
	Forgive = 0.7, -- touche un peu moins large que dessiné
	-- Jusqu'où va le bras gauche : la main reste à Reach de ce point, et à Room du centre
	From = { X = 37.6, Z = -54.8 },
	Reach = 70,
	Room = 36,
	Stuck = 2.2,
	Back = 0.8, -- retour à sa place, en l'air
}

-- L'épée, dans sa main droite, tranche l'arène en ligne à travers un joueur, et reste plantée : on ne l'atteint qu'à ce moment,
-- et les coups comptent double
Boss.Sword = {
	Warn = 0.95,
	Width = 12,
	Length = 54,
	Forgive = 0.7,
	From = { X = -57.6, Z = -68.8 }, -- l'épaule droite : la lame tombe sur la ligne qui en part
	Past = 14, -- la pointe dépasse le joueur
	Near = 95, -- la pointe, depuis l'épaule : au moins, au plus
	Far = 138,
	Blade = 5, -- épaisseur de la lame plantée
	Stuck = 2.2,
	Back = 0.8,
}

-- Les deux vagues d'avant le boss (Shared/BossWave) : des animaux du jeu, électrisés. On y apprend à frapper et à rouler ;
-- leurs charges évitées ne comptent pas dans le score, les coups si
Boss.Waves = {
	-- Seconds : au plus ; ceux qui restent disparaissent, et la suite arrive
	-- Small, Big : combien par joueur, de chaque sorte (Boss.Mobs) ; LeastBig : même seul
	-- Together : en même temps, par joueur ; More : et en plus, quel que soit le nombre de joueurs
	{ Seconds = 45, Small = 4, Big = 0, LeastBig = 0, Together = 2, More = 0 },
	{ Seconds = 60, Small = 4, Big = 1, LeastBig = 2, Together = 2, More = 1 },
}
Boss.Wave = {
	Every = 0.7, -- entre deux arrivées, au moins
	Step = 0.6, -- durée d'un trajet : ensuite, il regarde de nouveau où est sa cible
	Least = 0.25,
	Turn = 0.7, -- il tourne autour de sa cible (radians par trajet)
	Gap = 1.7, -- entre deux charges sur le même joueur
	Space = 1, -- entre deux monstres, de bord à bord
	Edge = 3, -- loin du bord de l'arène
	-- Arrivée : sur ce cercle, au moins à Away des joueurs, Land secondes sur place
	Ring = 34,
	Away = 20,
	Land = 0.9,
	Tries = 10,
	Rest = 1.6, -- tous libérés : le temps de voir partir le dernier, avant la vague suivante ou l'entrée du titan
	Keep = 1.5, -- trajets finis, gardés pour vérifier les coups en retard
	Ahead = 6, -- prochains animaux annoncés aux joueurs, pour que leurs modèles se chargent avant qu'ils arrivent
}

-- Les monstres. Chaque joueur amène les siens : des animaux du dernier biome qu'il a débloqué, tirés au hasard. Les nouveaux
-- voient donc ceux des biomes qui les attendent. Hits : vie, en coups de la lame moyenne des joueurs présents
Boss.Mobs = {
	Small = {
		Ranks = { 0, 5 }, -- rangs de ses animaux dans leur biome (Config/Animals)
		-- Tous à la même taille, pour qu'on reconnaisse sa sorte : au plus Tall de haut et Wide de long, en studs
		Tall = 6,
		Wide = 9.5,
		Hits = 4,
		Body = 2.5, -- rayon du corps
		Speed = 15, -- moins vite que le joueur (World.WalkSpeed)
		Stop = 12, -- il approche jusque-là, puis tourne autour
		From = 17, -- plus près que ça, il peut charger
		Move = "Charge", -- sa charge, plus bas
		Tired = 1.3, -- essoufflé après une charge : c'est là qu'on le frappe
	},
	-- Le costaud : plus lent, trois fois plus de vie, une charge plus large mais annoncée plus longtemps
	Big = {
		Ranks = { 6, 7 }, -- les deux plus rares du biome
		Tall = 11,
		Wide = 13.6,
		Hits = 12,
		Body = 4,
		Speed = 11,
		Stop = 15,
		From = 21,
		Move = "Ram",
		Tired = 2.2,
		Shake = 0.5, -- le sol tremble quand il arrive et quand il fonce
	},
}

-- Un monstre fonce tout droit à travers un joueur : sortir de la bande, ou rouler
Boss.Charge = {
	Warn = 0.8,
	Width = 7,
	Length = 24, -- au plus
	Past = 2, -- la bande dépasse un peu le bord de l'arène : pas de cachette contre le mur
	Forgive = 0.7,
	Run = 0.36, -- durée de la course, dont le milieu est l'heure du coup
}
Boss.Ram = {
	Warn = 1.1,
	Width = 11,
	Length = 32,
	Past = 2,
	Forgive = 0.7,
	Run = 0.5,
}

-- Score personnel, sur 100. On compte les coups, pas les dégâts : une petite lame donne le même score
Boss.Score = {
	Hits = 60, -- points des coups…
	FullHits = 100, -- …tous gagnés à ce nombre
	Dodges = 40, -- points des esquives : la part des attaques évitées…
	HitsForDodges = 30, -- …qui ne compte en entier qu'à partir de tant de coups : rester dans un coin ne rapporte rien
}

-- L'Œuf 2027 : le meilleur que son score mérite, du plus petit au plus grand. Ce qu'il contient : Config/Quests, Eggs.
-- Sous le premier score, pas d'œuf, et la victoire ne compte pas. Boss enfui : toujours le premier
Boss.Eggs = {
	{ Id = "YearBronze", Score = 10 },
	{ Id = "YearSilver", Score = 40, Big = true },
	{ Id = "YearGold", Score = 70, Big = true },
	{ Id = "YearMidnight", Score = 90, Big = true },
} :: { { Id: string, Score: number, Big: boolean? } }
Boss.BigPerDay = 3 -- gros œufs par jour (UTC, comme les quêtes) ; ensuite, toujours le premier
Boss.EggLook = "NewYearEgg" -- son modèle (Assets/Eggs) ; absent : l'œuf de l'espèce

-- Les six animaux de 2027 : un Œuf 2027 en contient toujours un. `Chances` : celle de sortir de chaque œuf, le total de
-- chaque œuf fait 1. Avec `Wins` : garanti une fois à cette victoire, même si on l'a déjà eu, avec au moins la mutation
-- `Mutation` ; et jamais dans l'œuf d'un boss enfui. Deux animaux dus à la même victoire : le premier de la liste, l'autre
-- à la suivante. Leurs Ids sont dans les sauvegardes : ne plus les changer après la sortie
Boss.Pets = {
	{
		Id = "RocketPorcupine", -- le plus courant : il remplace aussi, dans l'œuf d'un boss enfui, ceux qui n'y sont pas
		Chances = { YearBronze = 0.55, YearSilver = 0.42, YearGold = 0.3, YearMidnight = 0.2 },
	},
	{
		Id = "DiscoPanda",
		Chances = { YearBronze = 0.28, YearSilver = 0.3, YearGold = 0.28, YearMidnight = 0.24 },
	},
	{
		Id = "DawnRooster",
		Chances = { YearBronze = 0.11, YearSilver = 0.16, YearGold = 0.21, YearMidnight = 0.23 },
	},
	{
		Id = "HourglassCobra",
		Chances = { YearBronze = 0.05, YearSilver = 0.09, YearGold = 0.14, YearMidnight = 0.18 },
	},
	{
		Id = "ClockOwl",
		Wins = 5,
		Mutation = "Gold",
		Chances = { YearBronze = 0.01, YearSilver = 0.03, YearGold = 0.05, YearMidnight = 0.1 },
	},
	{
		Id = "MiniTitan",
		Wins = 12,
		Mutation = "Gold",
		Chances = { YearGold = 0.02, YearMidnight = 0.05 },
	},
} :: { Pet }

Boss.Arena = {
	X = 0,
	Y = 60,
	Z = 3000, -- derrière le lobby, loin de la carte
	Radius = 45,
	SpawnAt = 32, -- les joueurs arrivent en arc, face au boss
	WallHeight = 60,
	FallDepth = 25, -- plus bas, on est remis dans l'arène
	StepSeconds = 0.1, -- états envoyés aux joueurs
}

-- Noms des sons (Config/NewYearCues). `XGo` : l'attaque X touche le sol
Boss.Sounds = {
	Ambience = "boss_ambience", -- tourne pendant tout le combat
	Thunder = "boss_thunder",
	Tick = "boss_count", -- 3, 2, 1
	Begin = "boss_begin",
	Wave = "boss_wave",
	-- Le joueur
	Swing = "boss_swing",
	Hit = "boss_hit",
	HitHot = "boss_hit_hot",
	Roll = "boss_roll",
	Dodge = "boss_dodge",
	Touched = "boss_touched",
	-- Le titan
	Shock = "boss_shock",
	ShockGo = "boss_shock_go",
	Bolts = "boss_bolts",
	BoltsGo = "boss_bolts_go",
	Beam = "boss_beam",
	BeamGo = "boss_beam_go",
	Claw = "boss_claw",
	ClawGo = "boss_claw_go",
	Sword = "boss_sword",
	SwordGo = "boss_sword_go",
	Hot = "boss_hot",
	Fall = "boss_fall",
	Cool = "boss_restart", -- il se relève
	-- Les animaux remontés
	Charge = "boss_mob_charge",
	ChargeGo = "boss_mob_dash",
	Ram = "boss_mob_brace",
	RamGo = "boss_mob_ram",
	Land = "boss_mob_land", -- la foudre le dépose
	HitMob = "boss_mob_hit",
	Freed = "boss_freed", -- l'animal redevient lui-même
	-- L'issue
	Won = "boss_won",
	Lost = "boss_lost",
	Score = "boss_score", -- chaque ligne du score
	Egg = "boss_egg",
	NoEgg = "boss_score", -- pas d'œuf cette fois
	-- Le portail
	Soon = "portal_soon",
	Open = "portal_call",
}

return Boss
