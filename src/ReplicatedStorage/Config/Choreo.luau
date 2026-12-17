--!strict
-- Chorégraphies d'entraînement, une par catégorie d'arme (doc 05 §5, doc 07 §1 E). Elles ne servent
-- qu'au mannequin du hub : enchaînement sans temps mort, mannequin tout proche, jamais la technique
-- signature. Les attaques des biomes sont un autre jeu de mouvements.
-- Durées et repères de chaque animation : Config/ChoreoClips (généré depuis tools/anim).
-- Le spectacle n'a aucun effet sur les gains : le serveur compte les coups de son côté.

export type Phrase = {
	Clip: string,
	From: number, -- série minimale (x1, x1,05, x1,1…) pour qu'elle sorte
	Replaces: string?, -- à partir de From, elle prend la place de cette phrase
}

export type Set = {
	Entry: string, -- mise en garde, qui finit par un premier coup
	Guard: string, -- garde en boucle, sous les phrases (elle ne se voit que si l'une tarde à charger)
	Phrases: { Phrase }, -- chacune commence et finit au contact du mannequin : elles s'enchaînent dans tous les ordres
}

export type BoostLook = {
	Fill: string,
	Outline: string,
	Sparkles: string,
	Strands: string,
	Glow: string,
	Impact: string,
	Crescent: string,
	CrescentTint: string,
}

local Choreo = {}

Choreo.Sets = {
	-- Couteau : agile et joueur, prise inversée, il ne tient pas en place
	Knife = {
		Entry = "KnifeEnter",
		Guard = "KnifeReady",
		Phrases = {
			{ Clip = "KnifeRush", From = 1 }, -- rafale, traversée, rafale dans le dos, lame plantée
			{ Clip = "KnifeStick", From = 1 }, -- lame lancée, arrachée en passant, salto
			{ Clip = "KnifeSlither", From = 1 }, -- d'un côté à l'autre, passage au ras du sol
			{ Clip = "KnifeRushPlus", From = 1.05, Replaces = "KnifeRush" }, -- rafale de six, tour, salto
			{ Clip = "KnifeSwarm", From = 1.1 }, -- traversées et saltos de tous les côtés, rafale de huit
		},
	},
	-- Machette : brute de jungle, il débroussaille sans s'arrêter
	Machete = {
		Entry = "MacheteEnter",
		Guard = "MacheteReady",
		Phrases = {
			{ Clip = "MacheteClear", From = 1 }, -- taillades qui tournent autour du mannequin, hachoir
			{ Clip = "MacheteSlide", From = 1 }, -- passage au ras du sol, montante, hachoir, retour
			{ Clip = "MacheteTwister", From = 1 }, -- deux tours lame tendue, hachoir
			{ Clip = "MacheteClearPlus", From = 1.05, Replaces = "MacheteClear" }, -- huit taillades d'affilée
			{ Clip = "MacheteHurricane", From = 1.1 }, -- tours en l'air, trois traversées
		},
	},
	-- Hache : la cognée, et la hache qui tourne autour du mannequin puis revient dans la main
	Axe = {
		Entry = "AxeEnter",
		Guard = "AxeReady",
		Phrases = {
			{ Clip = "AxeHew", From = 1 }, -- abattu des deux côtés, arraché, sauté, cogné
			{ Clip = "AxeOrbitShort", From = 1 }, -- deux tours du mannequin, coup de pied pendant ce temps
			{ Clip = "AxeCross", From = 1 }, -- traversée, cognée dans le dos, salto
			{ Clip = "AxeHewPlus", From = 1.05, Replaces = "AxeHew" }, -- toupie de bûcheron
			{ Clip = "AxeTempest", From = 1.1 }, -- trois tours du mannequin, toupie en l'air, salto
		},
	},
	-- Katana : l'éclair ; il rengaine pendant que les coupes éclatent encore
	Katana = {
		Entry = "KatanaEnter",
		Guard = "KatanaReady",
		Phrases = {
			{ Clip = "KatanaWaltz", From = 1 }, -- six coupes liées, la dernière tombe du ciel
			{ Clip = "KatanaLightning", From = 1 }, -- quatre traversées, rengainé, les coupes éclatent, dégainé
			{ Clip = "KatanaMoon", From = 1 }, -- tour complet, salto, traversée
			{ Clip = "KatanaWaltzPlus", From = 1.05, Replaces = "KatanaWaltz" }, -- douze coupes
			{ Clip = "KatanaTempest", From = 1.1 }, -- tours en l'air, six traversées, pluie de coupes
		},
	},
	-- Épée géante : le poids ; chaque coup lance le suivant
	Greatsword = {
		Entry = "GreatswordEnter",
		Guard = "GreatswordReady",
		Phrases = {
			{ Clip = "GreatswordHammer", From = 1 }, -- fauchages, montant qui le soulève, l'épée s'abat
			{ Clip = "GreatswordWheel", From = 1 }, -- deux tours emportés, abattu
			{ Clip = "GreatswordPlow", From = 1 }, -- traversées lame traînante, abattus
			{ Clip = "GreatswordHammerPlus", From = 1.05, Replaces = "GreatswordHammer" }, -- marteau enragé
			{ Clip = "GreatswordCataclysm", From = 1.1 }, -- toupie en l'air, salto, abattus
		},
	},
	-- Faux : rotation et allonge, la lame accroche à chaque passage
	Scythe = {
		Entry = "ScytheEnter",
		Guard = "ScytheReady",
		Phrases = {
			{ Clip = "ScytheHarvest", From = 1 }, -- balayages croisés, la pointe soulève puis tombe
			{ Clip = "ScytheWhirl", From = 1 }, -- hélice de deux tours, puis un en l'air
			{ Clip = "ScytheLeap", From = 1 }, -- salto, fauchée dans le dos, traversée
			{ Clip = "ScytheHarvestPlus", From = 1.05, Replaces = "ScytheHarvest" }, -- ronde, trois tours
			{ Clip = "ScytheReaper", From = 1.1 }, -- quatre tours en l'air, salto, moisson
		},
	},
	-- Doubles lames : rythme et acrobaties
	Dual = {
		Entry = "DualEnter",
		Guard = "DualReady",
		Phrases = {
			{ Clip = "DualRoll", From = 1 }, -- tambour gauche-droite autour de lui, croix
			{ Clip = "DualSpiral", From = 1 }, -- vrille, traversées
			{ Clip = "DualVault", From = 1 }, -- saltos aller et retour
			{ Clip = "DualRollPlus", From = 1.05, Replaces = "DualRoll" }, -- seize coups de tambour
			{ Clip = "DualMaelstrom", From = 1.1 }, -- vrille en l'air, saltos, rafale
		},
	},
} :: { [string]: Set }

-- Les catégories sans chorégraphie gardent les gestes provisoires (TrainingController/Swing)

-- Ids des animations publiées (nom du clip -> "rbxassetid://…"), publiées par le compte de Chouaib.
-- Un clip absent d'ici est joué dans Studio depuis sa KeyframeSequence (ReplicatedStorage[KeyframeFolder]) :
-- visible du seul joueur, et seulement dans Studio. Après une retouche d'un clip, republier et remplacer l'id.
-- Les brouillons vivent dans ServerStorage[KeyframeFolder] : y laisser les clips, n'en mettre dans ReplicatedStorage
-- que le temps d'un essai (les 63 clips y faisaient 73 000 objets, envoyés à chaque joueur avant tout le reste).
Choreo.AnimationIds = {
	AxeCross = "rbxassetid://84139804771298",
	AxeEnter = "rbxassetid://124417077075926",
	AxeHew = "rbxassetid://86153838865462",
	AxeHewPlus = "rbxassetid://100322113914806",
	AxeOrbitShort = "rbxassetid://94428099014810",
	AxeReady = "rbxassetid://92731433995328",
	AxeTempest = "rbxassetid://132785673682601",
	DualEnter = "rbxassetid://111262666227822",
	DualMaelstrom = "rbxassetid://87454863277471",
	DualReady = "rbxassetid://85280052565080",
	DualRoll = "rbxassetid://99892511942280",
	DualRollPlus = "rbxassetid://111245916929294",
	DualSpiral = "rbxassetid://82304009699959",
	DualVault = "rbxassetid://80968412300833",
	GreatswordCataclysm = "rbxassetid://94183176973719",
	GreatswordEnter = "rbxassetid://140689126229684",
	GreatswordHammer = "rbxassetid://80046366130847",
	GreatswordHammerPlus = "rbxassetid://104337475113020",
	GreatswordPlow = "rbxassetid://101669779102113",
	GreatswordReady = "rbxassetid://132014220689333",
	GreatswordWheel = "rbxassetid://109671712145495",
	KatanaEnter = "rbxassetid://115776662671660",
	KatanaLightning = "rbxassetid://103429966398436",
	KatanaMoon = "rbxassetid://78771844994331",
	KatanaReady = "rbxassetid://107325790325756",
	KatanaTempest = "rbxassetid://87368170321376",
	KatanaWaltz = "rbxassetid://138933114746004",
	KatanaWaltzPlus = "rbxassetid://107945365339358",
	KnifeEnter = "rbxassetid://81245019547272",
	KnifeReady = "rbxassetid://112524359431977",
	KnifeRush = "rbxassetid://83273248277608",
	KnifeRushPlus = "rbxassetid://112767083124999",
	KnifeSlither = "rbxassetid://87624074568648",
	KnifeStick = "rbxassetid://74579734363976",
	KnifeSwarm = "rbxassetid://107055827431487",
	MacheteClear = "rbxassetid://120188000484971",
	MacheteClearPlus = "rbxassetid://99394446320257",
	MacheteEnter = "rbxassetid://83820745214904",
	MacheteHurricane = "rbxassetid://121911657127850",
	MacheteReady = "rbxassetid://109303104303007",
	MacheteSlide = "rbxassetid://80993777237811",
	MacheteTwister = "rbxassetid://120391288190608",
	ScytheEnter = "rbxassetid://85363712704006",
	ScytheHarvest = "rbxassetid://82289362642508",
	ScytheHarvestPlus = "rbxassetid://118891220447993",
	ScytheLeap = "rbxassetid://133248336048975",
	ScytheReady = "rbxassetid://118273595234753",
	ScytheReaper = "rbxassetid://96511915292786",
	ScytheWhirl = "rbxassetid://118355306508753",
} :: { [string]: string }
Choreo.KeyframeFolder = "TrainingAnimations"

Choreo.FadeSeconds = 0.12 -- fondu d'une animation à l'autre
Choreo.ChainEarly = 0.14 -- la phrase suivante part tant avant la fin de la précédente (s), en fondu
Choreo.PlaySpeed = 1 -- vitesse des phrases
Choreo.BoostSpeed = 2 -- pendant le x2 (ou le x3), le joueur va deux fois plus vite (décision du 5 déc.)
-- Arrêt sur image à l'impact (s), divisé par la vitesse de lecture : assez pour sentir le coup, trop court
-- pour se voir comme une pause. Heavy : la finition d'une phrase. MinGap : deux coups plus serrés que ça (s) ne
-- font pas d'arrêt, la rafale reste fluide
Choreo.HitStop = { Hit = 0.02, Heavy = 0.07, MinGap = 0.12 }

-- Montée en puissance avec la série : chaque palier allonge la traînée, grossit les impacts et les éclats,
-- allume des braises de la couleur de la lame autour du joueur et ouvre un peu plus le champ
export type Power = {
	From: number, -- série à partir de laquelle il s'applique
	Trail: number, -- longueur de la traînée de lame
	Impact: number, -- taille des coupes et de l'éclat
	Shake: number, -- force des secousses
	Chunks: number, -- nombre d'éclats
	Embers: number, -- braises par seconde autour du joueur
	Ghosts: number, -- silhouettes laissées par une ruée
	Fov: number, -- champ ouvert en plus (degrés)
}
Choreo.Power = {
	{ From = 1, Trail = 1, Impact = 1, Shake = 1, Chunks = 1, Embers = 0, Ghosts = 2, Fov = 0 },
	{ From = 1.05, Trail = 1.2, Impact = 1.12, Shake = 1.15, Chunks = 1.3, Embers = 8, Ghosts = 3, Fov = 2 },
	{ From = 1.1, Trail = 1.35, Impact = 1.25, Shake = 1.3, Chunks = 1.6, Embers = 18, Ghosts = 4, Fov = 4 },
	{ From = 1.2, Trail = 1.5, Impact = 1.4, Shake = 1.45, Chunks = 2, Embers = 30, Ghosts = 5, Fov = 6 },
} :: { Power }

-- Caméra de l'entraînement (TrainingController/TrainingCamera). Cadrages dans le repère de la mise en
-- garde : Back derrière le joueur, Side < 0 du côté du portillon (jamais dans la falaise au bout de
-- la rangée), Height et LookUp depuis le centre du personnage, Focus : point visé entre le joueur (0)
-- et le mannequin (1), Fov en degrés. Le 1er est celui de l'arrivée (derrière l'épaule, comme le jeu
-- de référence) ; ensuite un autre au hasard toutes les ChangeEvery phrases, en glissant.
Choreo.Camera = {
	IntroSeconds = 0.6,
	-- Surtout de côté : le joueur frappe collé au mannequin, vu de face ou de dos l'un cacherait l'autre
	Angles = {
		{ Back = 3, Side = -11, Height = 3.6, LookUp = 0.3, Focus = 0.8, Fov = 68 }, -- derrière l'épaule
		{ Back = -3.5, Side = -13, Height = 1.2, LookUp = 0.8, Focus = 0.85, Fov = 64 }, -- rasant, de côté
		{ Back = 0, Side = -11, Height = 8, LookUp = -0.1, Focus = 0.85, Fov = 60 }, -- plongée large
		{ Back = -11, Side = -14, Height = 2.8, LookUp = 0.5, Focus = 0.85, Fov = 58 }, -- trois-quarts avant
	},
	-- Derrière le cercle il y a la clôture de la base (World.Plots, DummySpot.Front) : Back reste en deçà, ou bien au-dessus
	ChangeEvery = 2, -- phrases par cadrage
	Glide = 2.2, -- vitesse du glissement d'un cadrage à l'autre (lissage, 1/s)
	Sway = { Degrees = 4, Period = 10 }, -- lente dérive autour du point visé
	SpeedFov = { Max = 4, From = 20, To = 60 }, -- le champ s'ouvre pendant les ruées (degrés, studs/s)
	HitZoom = { Fov = 1.2, Seconds = 0.12, BoostScale = 1.5, HeavyScale = 4 }, -- coup de zoom à chaque impact
	BoostPunch = { Fov = 14, Seconds = 0.7 }, -- grand coup de zoom quand la bulle x2 est cliquée
	PowerPunch = { Fov = 8, Seconds = 0.45 }, -- la série passe un palier de puissance
	-- Elle suit un peu le corps (0 : fixe, 1 : collée) : il tourne tout près du mannequin, elle bouge à peine
	Follow = 0.12,
	Smooth = 4,
	-- Petite secousse à chaque impact (studs, s, Hz) ; un peu plus forte pendant le x2, franche sur la finition
	HitShake = {
		Amplitude = 0.05,
		Seconds = 0.1,
		Frequency = 28,
		BoostScale = 1.5,
		HeavyScale = 4.5,
		HeavySeconds = 0.26,
	},
}

-- Textures des effets (dessinées par tools/vfx/slash_textures.py).
-- Images publiées ; pour essayer une retouche, l'aperçu local (rbxasset://textures/ropilot/…) peut
-- les remplacer le temps du réglage.
Choreo.FxTextures = {
	DashStrands = "rbxassetid://116457313358825", -- filaments de la traînée de ruée
	DashGlow = "rbxassetid://106310607252415", -- halo sous les filaments
	Sparkle = "rbxassetid://130549754202306", -- étincelle semée derrière la ruée
	CrescentGray = "rbxassetid://101817270269688", -- croissant d'impact (4x4), normal
	CrescentViolet = "rbxassetid://109538019621473", -- croissant d'impact (4x4), x2
}

-- Lame tenue hors des séquences (HeldBladeController) : de combien la pointe se relève par rapport à
-- l'horizontale, bras le long du corps (degrés), par catégorie. Les longues armes montent plus, pour
-- ne pas planter leur pointe dans le décor ni leur pommeau dans la jambe
Choreo.Held = {
	Tilt = { Default = 30, Axe = 50, Greatsword = 55, Scythe = 70 } :: { [string]: number },
}

-- Port de la lame hors des séquences (CarryController) : repos et course par catégorie d'arme, faits
-- dans tools/anim/carry.py. La lame y est tenue comme à l'entraînement (pas d'inclinaison
-- Held.Tilt) : c'est l'animation qui la pose. Sans entrée pour sa catégorie, le perso garde le repos
-- et la course de Roblox, lame pointe relevée.
export type CarryMotion = {
	Idle: string, -- repos en boucle (priorité Idle)
	Run: string, -- course sur place en boucle (priorité Movement)
	RunSpeed: number, -- vitesse pour laquelle la course a été faite (studs/s)
	AirAt: number, -- en l'air : course figée à cette part du cycle
}
-- Variante des grandes lames de la catégorie : celles dont la pointe est à MinReach studs ou plus de
-- la main la prennent à la place du repos et de la course de base
export type CarryBig = {
	MinReach: number,
	Idle: string,
	Run: string,
	RunSpeed: number,
	AirAt: number,
}
export type CarrySet = {
	Idle: string, -- repos en boucle (priorité Idle)
	Run: string, -- course sur place en boucle (priorité Movement)
	RunSpeed: number, -- vitesse pour laquelle la course a été faite (studs/s) : elle suit la vraie
	AirAt: number, -- en l'air (saut, chute) : course figée à cette part du cycle, les deux pieds levés
	-- Selon la taille : une lame dont la pointe est à moins de Length studs de la main (la longueur
	-- pour laquelle l'animation est faite) a la pointe tournée de PerStud degrés par stud manquant
	-- vers le dos de la lame
	Short: { Length: number, PerStud: number }?,
	Big: CarryBig?,
	-- Prise inversée (comme à l'entraînement) : la lame sort du poing côté petit doigt
	Reverse: boolean?,
}
Choreo.Carry = {
	Sets = {
		-- Sur l'épaule droite, lame vers l'arrière à 40°, bras gauche libre ; foulées appuyées
		Greatsword = {
			Idle = "rbxassetid://120809979757939", -- CarryGreatswordIdle
			Run = "rbxassetid://88258157978575", -- CarryGreatswordRun
			RunSpeed = 24,
			AirAt = 0.45,
		},
		-- Porté devant lui, bras détendu : main basse sur le côté de la cuisse, lame vers l'avant relevée
		-- de 30°, tranchant en bas, le manche passe à l'extérieur de la jambe ; en course, la pointe mène
		Katana = {
			Idle = "rbxassetid://129890130863504", -- CarryKatanaIdle
			Run = "rbxassetid://82103340641835", -- CarryKatanaRun
			RunSpeed = 24,
			AirAt = 0.43,
			-- Tranchant en bas : le dos est en haut, les courtes sont tenues plus droites, comme un
			-- poignard (Wakizashi, 3,5 : 12° plus haut que la Forgée-des-Étoiles)
			Short = { Length = 5, PerStud = 8 },
		},
		-- Petites : comme le katana, bras détendu, main basse sur le côté, tête haute devant lui, manche
		-- relevé de 30° ; grandes : port du bûcheron, manche sur l'épaule droite, tête à plat derrière
		Axe = {
			Idle = "rbxassetid://131454544811852", -- CarryAxeIdle
			Run = "rbxassetid://134452650082133", -- CarryAxeRun
			RunSpeed = 24,
			AirAt = 0.43,
			-- Hachette 2,0 et Nord 2,5 : à la main ; Colosse 3,1 et Éclipse 3,9 : sur l'épaule
			Big = {
				MinReach = 2.8,
				Idle = "rbxassetid://84751955678721", -- CarryBigAxeIdle
				Run = "rbxassetid://87292538711700", -- CarryBigAxeRun
				RunSpeed = 24,
				AirAt = 0.45,
			},
		},
		-- Prise inversée, bras détendu, poing sur le côté de la cuisse, la lame vers l'arrière, un peu
		-- vers le bas, le long de la jambe ; en course, le coude un peu plus plié
		Knife = {
			Idle = "rbxassetid://140281156228557", -- CarryKnifeIdle
			Run = "rbxassetid://83947887085727", -- CarryKnifeRun
			RunSpeed = 24,
			AirAt = 0.43,
			Reverse = true,
		},
		-- Sur l'épaule pour toutes (choix de Chouaib) : main devant l'épaule droite, lame à plat posée
		-- sur l'épaule, qui monte vers l'arrière à 40° ; bras gauche libre
		Machete = {
			Idle = "rbxassetid://102019262947211", -- CarryMacheteIdle
			Run = "rbxassetid://126500259907630", -- CarryMacheteRun
			RunSpeed = 24,
			AirAt = 0.43,
		},
		-- La faucheuse : la faux debout à côté de lui, tenue d'une main à la poitrine, talon près du sol,
		-- lame au-dessus de la tête tournée vers l'avant ; en course, le manche penche de 35°
		Scythe = {
			Idle = "rbxassetid://104630624501775", -- CarryScytheIdle
			Run = "rbxassetid://107386095076623", -- CarryScytheRun
			RunSpeed = 24,
			AirAt = 0.45,
		},
		-- Une lame dans chaque main : au repos les deux bras pendent, lames devant lui relevées de 25° ;
		-- en course, la course du ninja, les deux bras tendus en arrière, lames derrière lui
		Dual = {
			Idle = "rbxassetid://70383249902647", -- CarryDualIdle
			Run = "rbxassetid://81376572220641", -- CarryDualRun
			RunSpeed = 24,
			AirAt = 0.43,
		},
	} :: { [string]: CarrySet },
	MinSpeed = 1.5, -- en dessous (studs/s), il est au repos
	SpeedScale = { 0.6, 1.4 }, -- bornes de l'accélération de la course
	Fade = 0.15, -- fondu entre repos et course (s)
}

-- Contour sombre autour de son propre perso, comme celui du mannequin (Config/Dummies.Outline). Aucun
-- remplissage : un voile, même léger, assombrit le perso
Choreo.PlayerOutline = { Color = "#0B0E1A", Transparency = 0 }

-- Couleurs du bonus en cours, par multiplicateur : x2 violet, x3 orange feu (couleurs des bulles)
Choreo.BoostLooks = {
	[2] = {
		Fill = "#8A3FFC", -- voile sur le personnage
		Outline = "#F2DEFF",
		Sparkles = "#D9A8FF",
		Strands = "#D6ECFF", -- traînée du corps : filaments…
		Glow = "#2F7DFF", -- …et halo
		Impact = "#E9B8FF", -- étoile et étincelles de la coupe
		Crescent = "CrescentViolet", -- texture du croissant (FxTextures)…
		CrescentTint = "#FFFFFF", -- …et sa teinte
	},
	[3] = {
		Fill = "#FF6A2B",
		Outline = "#FFE9C9",
		Sparkles = "#FFC27A",
		Strands = "#FFE6C7",
		Glow = "#FF6A2B",
		Impact = "#FFD08A",
		Crescent = "CrescentGray",
		CrescentTint = "#FF8A2B",
	},
} :: { [number]: BoostLook }

-- Bulle x2 cliquée : le joueur est recouvert de violet (Highlight sur tout le personnage, lame
-- comprise) avec des étincelles violettes qui montent du torse, jusqu'au dernier coup x2 montré.
-- À l'allumage, un flash plus opaque qui retombe et une gerbe d'étincelles
Choreo.BoostAura = {
	FillTransparency = 0.35, -- voile coloré tenu
	PopTransparency = 0.1, -- flash à l'allumage…
	PopSeconds = 0.35, -- …qui retombe en ce temps
	OutlineTransparency = 0,
	FadeSeconds = 0.3, -- extinction après le dernier coup du bonus
	Sparkles = {
		Rate = 26,
		Burst = 16, -- à l'allumage
		Size = 0.65,
		Lifetime = { 0.45, 0.75 },
		Speed = { 1.5, 3.5 },
		Rise = 6, -- accélération vers le haut (studs/s²)
		LightEmission = 1,
	},
}

-- Traînée du corps quand il se déplace vite (ruées, éclairs, sauts, saltos) : des filaments de
-- lumière qui partent du torse, des mains et des pieds, sur un halo, et des étincelles semées.
-- Blanche en normal, bleue pendant le x2, orange pendant le x3 (BoostLooks). Elle suit la vitesse mesurée du bassin
-- (pas les repères) : tout déplacement rapide en laisse une.
Choreo.DashTrail = {
	MinSpeed = 14, -- studs/s : au-dessus, la traînée s'allume…
	Linger = 0.06, -- …et s'éteint après ce temps sous MinSpeed × 0,6
	Lifetime = 0.42, -- durée de vie des filaments (la queue s'efface et s'amincit)
	TailWidth = 0.25, -- largeur de la queue (× la tête)
	Color = "#FFFFFF", -- filaments
	GlowColor = "#C9D2E0", -- halo
	Strands = { Transparency = 0, LightEmission = 0.2 },
	Glow = { Scale = 1.8, Transparency = 0.6, LightEmission = 0.3 }, -- largeur (× le filament)
	-- Points du corps qui laissent un filament : partie, largeur du filament (studs)
	Points = {
		{ Part = "UpperTorso", Width = 1.6 },
		{ Part = "LowerTorso", Width = 1.2 },
		{ Part = "RightHand", Width = 0.7 },
		{ Part = "LeftHand", Width = 0.7 },
		{ Part = "RightFoot", Width = 0.7 },
		{ Part = "LeftFoot", Width = 0.7 },
	},
	Sparkles = {
		Rate = 45,
		Size = { 0.7, 0 }, -- au début, à la fin
		Lifetime = { 0.3, 0.5 },
		Speed = { 1, 3 }, -- vers l'arrière, un peu dispersées
		Box = { 2.6, 3.6, 2.6 }, -- volume autour du corps où elles naissent
		LightEmission = 1,
	},
}

-- Réglages de cette traînée pendant l'entraînement : il tourne sans arrêt autour du mannequin, seules les
-- traversées et les saltos en laissent une, courte, de la couleur de la lame
Choreo.TrainTrail = { MinSpeed = 34, Lifetime = 0.2 }

-- Silhouettes de la couleur de la lame laissées par une ruée ou un salto (TrainingController/Ghosts)
Choreo.Ghosts = {
	Every = 0.045, -- une toutes les… (s)
	Seconds = 0.26, -- durée d'une silhouette
	Transparency = 0.45, -- à l'apparition
	Delay = 0.07, -- elle n'apparaît qu'une fois le corps parti (s)…
	MinGap = 1.6, -- …et s'il est déjà à cette distance (studs) : jamais par-dessus lui
	Pool = 6, -- au plus à la fois
	MinFps = 35, -- en dessous, l'appareil peine : plus de silhouettes
}

-- Effets des impacts (TrainingController/WeaponFx). Couleurs : la palette de la lame (Config/Impacts.Blades).
-- Dessins : Config/Impacts.Textures, et la planche animée du croissant (FxTextures)
Choreo.Slash = {
	-- Hauteur de la coupe sur le mannequin : celle de la lame, entre ces parts de sa hauteur
	Height = { 0.32, 0.8 },
	-- Au-delà de cette distance (studs) entre la lame et le mannequin, la coupe n'est pas la sienne (hache en
	-- vol, coupes retardées du katana) : son sens vient de Angles, à tour de rôle (degrés)
	OwnReach = 4.5,
	Angles = { 20, 155, -35, 200, 70, -110 },
	Jitter = 8,
	MinGap = 0.045, -- deux coupes plus rapprochées n'en font qu'une (s)
	ZOffset = 4, -- devant le mannequin et devant le joueur
	-- Coup normal : un croissant qui se trace dans le sens de la lame puis s'effiloche
	Crescent = {
		Seconds = 0.24,
		Size = { 5, 6.2 }, -- au début, à la fin (studs)
		-- Dessin de la planche (tools/vfx/slash_textures.py) : partie la plus épaisse de l'arc, à cet
		-- angle et à ce rayon (en demi-taille de l'image) ; c'est elle qui passe sur le mannequin
		MidDegrees = -55,
		MidRadius = 0.5,
	},
	-- Finition : un très grand croissant, un trait de lumière effilé dans le sens de la coupe, un éclat derrière
	Heavy = {
		Crescent = { Scale = 1.7, Seconds = 0.3 },
		Streak = { Size = { 6, 10 }, Squash = 2.4, Seconds = 0.2 },
		Burst = { Size = { 3, 6.5 }, Seconds = 0.16 },
	},
	Glow = 0.3, -- part de lumière ajoutée des croissants : leurs bords ne virent pas au noir
	-- Étincelles qui filent dans le sens de la coupe
	Sparks = {
		Count = 4,
		HeavyCount = 14,
		Size = 0.6,
		Squash = 1.6, -- étirées dans le sens de leur vitesse
		Lifetime = { 0.16, 0.3 },
		Speed = { 18, 34 },
		Spread = 24,
		Drag = 7,
	},
	-- Cubes arrachés au mannequin, de la couleur de son socle (TrainingController/Chunks)
	Chunks = {
		Count = 2,
		HeavyCount = 8,
		GroundCount = 10, -- l'arme frappe le sol : ils giclent à ras de terre
		LandCount = 5, -- il retombe
		Size = { 0.22, 0.5 },
		Speed = { 12, 26 },
		Up = { 8, 18 },
		Gravity = 70,
		Seconds = { 0.45, 0.8 },
		Pool = 40, -- au plus à la fois
	},
	-- Fissures au sol sous un coup abattu
	Cracks = { Size = 8, Seconds = 0.9, Color = "#23301B", Transparency = 0.15, Pool = 3 },
	-- Les autres joueurs : leurs coups font une coupe et des éclats, si on est assez près (studs)
	OthersWithin = 70,
}

-- Lame tenue par code (TrainingController/Blade) : tours entre les doigts, lancers, rattrapés
Choreo.Blade = {
	SpinTurnsPerSecond = 3, -- tours entre les doigts
	FlightTurnsPerSecond = 4, -- tours en vol (lancer, lancer en l'air)
	TossHeight = 7, -- hauteur du lancer en l'air au-dessus de la main (studs)
	StickHeight = 3, -- hauteur où elle se plante dans le mannequin, depuis le sol
	StickBack = 1.6, -- la poignée s'arrête à cette distance du centre du mannequin, côté joueur
	SheatheSeconds = 0.08, -- elle disparaît à la hanche (et réapparaît en dégainant)
	-- Hache qui tourne autour du mannequin et revient
	OrbitRadius = 2.1, -- rayon des tours (studs)
	OrbitLapSeconds = 0.28, -- un tour par tranche de vol de cette durée
	OrbitHeight = 3.6, -- hauteur des tours depuis le sol (studs)
}

return Choreo
