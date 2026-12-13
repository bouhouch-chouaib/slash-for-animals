--!strict
-- Chorégraphies d'entraînement, une par catégorie d'arme (doc 05 §5, doc 07 §1 E). Elles ne servent
-- qu'au mannequin du hub : boucle infinie, mannequin à 14 studs, jamais la technique signature,
-- caméra et effets légers. Les attaques des biomes sont un autre jeu de mouvements.
-- Durées et repères de chaque animation : Config/ChoreoClips (généré depuis tools/anim).
-- Le spectacle n'a aucun effet sur les gains : le serveur compte les coups de son côté.

export type Phrase = {
	Clip: string,
	From: number, -- série minimale (x1, x1,5, x2…) pour qu'elle sorte
	Replaces: string?, -- à partir de From, elle prend la place de cette phrase
}

export type Set = {
	Entry: string, -- mise en garde
	Guard: string, -- garde en boucle, sous les phrases
	Phrases: { Phrase },
	Tricks: { string }, -- tours sans coup, pour souffler
	TrickEvery: { Min: number, Max: number }, -- un tour toutes les Min à Max phrases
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
	-- Couteau : agile et joueur, prise inversée, beaucoup de déplacements
	Knife = {
		Entry = "KnifeEntry",
		Guard = "KnifeGuard",
		Phrases = {
			{ Clip = "KnifeDash", From = 1 }, -- ruée-rafale, salto arrière
			{ Clip = "KnifeThrow", From = 1 }, -- lancer-rappel
			{ Clip = "KnifeSlalom", From = 1 }, -- slalom, glissade au sol
			{ Clip = "KnifeDashPlus", From = 1.5, Replaces = "KnifeDash" }, -- rafale de cinq
			{ Clip = "KnifeLeap", From = 2 }, -- saut par-dessus, rafale de six dans son dos
		},
		Tricks = { "KnifeTrick" },
		TrickEvery = { Min = 3, Max = 4 },
	},
	-- Machette : brute de jungle, de vrais pas (il marche et court, pas de ruée)
	Machete = {
		Entry = "MacheteEntry",
		Guard = "MacheteGuard",
		Phrases = {
			{ Clip = "MacheteClear", From = 1 }, -- débroussaillage : deux taillades, un revers
			{ Clip = "MacheteSlide", From = 1 }, -- glissade au sol, coup montant
			{ Clip = "MacheteChop", From = 1 }, -- frappe sautée plantée, arrachée
			{ Clip = "MacheteClearPlus", From = 1.5, Replaces = "MacheteClear" }, -- quatre taillades
			{ Clip = "MacheteTornado", From = 2 }, -- tornade de trois tours
		},
		Tricks = { "MacheteTrick" }, -- plat de la lame tapé au sol
		TrickEvery = { Min = 3, Max = 4 },
	},
	-- Hache : lancer et retour (elle revient toujours dans la main)
	Axe = {
		Entry = "AxeEntry",
		Guard = "AxeGuard",
		Phrases = {
			{ Clip = "AxeBoomerang", From = 1 }, -- boomerang vertical, rattrapé en pivotant
			{ Clip = "AxeSidearm", From = 1 }, -- lancer de côté : frappe à l'aller et au retour
			{ Clip = "AxeLeap", From = 1 }, -- bond, frappe plantée, arrachée du pied, salto
			{ Clip = "AxeBoomerangPlus", From = 1.5, Replaces = "AxeBoomerang" }, -- relancée dans le pivot
			{ Clip = "AxeOrbit", From = 2 }, -- trois tours du mannequin avant de revenir
		},
		Tricks = { "AxeTrick" }, -- lancée par-dessus l'épaule, rattrapée dans le dos sans regarder
		TrickEvery = { Min = 3, Max = 4 },
	},
	-- Katana : immobilité, puis l'éclair (rengainé, dégainé : fourreau à la hanche gauche)
	Katana = {
		Entry = "KatanaEntry",
		Guard = "KatanaGuard",
		Phrases = {
			{ Clip = "KatanaFlash", From = 1 }, -- traversée éclair, « tchak », les coups tombent après
			{ Clip = "KatanaDraw", From = 1 }, -- dégainage, lame d'air le long du rail
			{ Clip = "KatanaCombo", From = 1 }, -- combo en trois coups
			{ Clip = "KatanaComboPlus", From = 1.5, Replaces = "KatanaCombo" }, -- cinq coups
			{ Clip = "KatanaStorm", From = 2 }, -- images multiples, des dizaines de traits au rengainage
		},
		Tricks = { "KatanaTrick" }, -- lame secouée d'un coup sec, rengainée, redégainée
		TrickEvery = { Min = 3, Max = 4 },
	},
	-- Épée géante : le poids ; peu d'impacts, gains groupés (elle l'emporte, il doit la freiner)
	Greatsword = {
		Entry = "GreatswordEntry",
		Guard = "GreatswordGuard",
		Phrases = {
			{ Clip = "GreatswordCharge", From = 1 }, -- charge en traînant la lame, coup montant
			{ Clip = "GreatswordLeap", From = 1 }, -- grand saut, onde de choc le long du rail
			{ Clip = "GreatswordSpin", From = 1 }, -- tour emporté, il titube
			{ Clip = "GreatswordChargePlus", From = 1.5, Replaces = "GreatswordCharge" }, -- montant, abattu, fauchage
			{ Clip = "GreatswordFury", From = 2 }, -- double onde, deux tours emportés
		},
		Tricks = { "GreatswordTrick" }, -- épée sur l'épaule, la nuque craque
		TrickEvery = { Min = 3, Max = 4 },
	},
	-- Faux : rotation et allonge ; la lame accroche en passant, le manche sert de perche
	Scythe = {
		Entry = "ScytheEntry",
		Guard = "ScytheGuard",
		Phrases = {
			{ Clip = "ScytheHelix", From = 1 }, -- hélice de deux tours, la lame accroche, il tire
			{ Clip = "ScytheCrescent", From = 1 }, -- balayage sauté, croissant d'énergie le long du rail
			{ Clip = "ScytheVault", From = 1 }, -- saut à la perche par-dessus le mannequin, fauchée en passant
			{ Clip = "ScytheHelixPlus", From = 1.5, Replaces = "ScytheHelix" }, -- trois tours
			{ Clip = "ScytheCircle", From = 2 }, -- cercle de croissants
		},
		Tricks = { "ScytheTrick" }, -- faux roulée autour de la nuque
		TrickEvery = { Min = 3, Max = 4 },
	},
	-- Doubles lames : rythme et acrobaties (tambour gauche-droite, vrilles, roue, saltos)
	Dual = {
		Entry = "DualEntry",
		Guard = "DualGuard",
		Phrases = {
			{ Clip = "DualDrill", From = 1 }, -- vrille qui traverse, il revient en contournant
			{ Clip = "DualDrum", From = 1 }, -- tambour gauche-droite fini en X
			{ Clip = "DualWheel", From = 1 }, -- roue, X, saltos arrière
			{ Clip = "DualDrumPlus", From = 1.5, Replaces = "DualDrum" }, -- dix coups avant le X
			{ Clip = "DualStorm", From = 2 }, -- la vrille reste sur le mannequin
		},
		Tricks = { "DualTrick" }, -- lames lancées croisées, rattrapées en changeant de main
		TrickEvery = { Min = 3, Max = 4 },
	},
} :: { [string]: Set }

-- Les catégories sans chorégraphie gardent les gestes provisoires (TrainingController/Swing)

-- Ids des animations publiées (nom du clip -> "rbxassetid://…"), publiées par le compte de Chouaib.
-- Un clip absent d'ici est joué dans Studio depuis sa KeyframeSequence (ReplicatedStorage[KeyframeFolder]) :
-- visible du seul joueur, et seulement dans Studio. Après une retouche d'un clip, republier et remplacer l'id.
-- Les clips « Exit » (lame rangée) ne sont plus joués : QUITTER libère tout de suite (12 déc.).
Choreo.AnimationIds = {
	KnifeEntry = "rbxassetid://113192106775868",
	KnifeGuard = "rbxassetid://75307693572536",
	KnifeDash = "rbxassetid://97711217639675",
	KnifeDashPlus = "rbxassetid://129327360489486",
	KnifeThrow = "rbxassetid://132759010311811",
	KnifeSlalom = "rbxassetid://121526285788554",
	KnifeTrick = "rbxassetid://114314355460110",
	KnifeLeap = "rbxassetid://125986321950730",
	KnifeExit = "rbxassetid://136364128232515",
	MacheteEntry = "rbxassetid://140553097367979",
	MacheteGuard = "rbxassetid://91099939151609",
	MacheteClear = "rbxassetid://134770019227054",
	MacheteClearPlus = "rbxassetid://70843901850146",
	MacheteSlide = "rbxassetid://88573934157696",
	MacheteChop = "rbxassetid://136488533879120",
	MacheteTrick = "rbxassetid://113101558504618",
	MacheteTornado = "rbxassetid://102404665016311",
	MacheteExit = "rbxassetid://126418212785850",
	KatanaEntry = "rbxassetid://109010432381299",
	KatanaGuard = "rbxassetid://123274657225713",
	KatanaFlash = "rbxassetid://81818071089819",
	KatanaDraw = "rbxassetid://87089437462740",
	KatanaCombo = "rbxassetid://99657031716114",
	KatanaComboPlus = "rbxassetid://132372858222018",
	KatanaTrick = "rbxassetid://73007332795221",
	KatanaStorm = "rbxassetid://121081068131313",
	KatanaExit = "rbxassetid://78311363433757",
	GreatswordEntry = "rbxassetid://117503558344602",
	GreatswordGuard = "rbxassetid://93840614435105",
	GreatswordCharge = "rbxassetid://102998596131077",
	GreatswordChargePlus = "rbxassetid://74183299921333",
	GreatswordLeap = "rbxassetid://124048487322005",
	GreatswordSpin = "rbxassetid://137530314366199",
	GreatswordTrick = "rbxassetid://126294347660381",
	GreatswordFury = "rbxassetid://127982943406858",
	GreatswordExit = "rbxassetid://84849390673175",
	ScytheEntry = "rbxassetid://76614384602091",
	ScytheGuard = "rbxassetid://117139956000278",
	ScytheHelix = "rbxassetid://113677133388989",
	ScytheHelixPlus = "rbxassetid://83352398176573",
	ScytheCrescent = "rbxassetid://97640859598059",
	ScytheVault = "rbxassetid://130413151956531",
	ScytheTrick = "rbxassetid://99706709578299",
	ScytheCircle = "rbxassetid://73846487373127",
	ScytheExit = "rbxassetid://91482905362352",
	DualEntry = "rbxassetid://128855314751984",
	DualGuard = "rbxassetid://107595767490294",
	DualDrill = "rbxassetid://87554771701756",
	DualDrum = "rbxassetid://127563730198498",
	DualDrumPlus = "rbxassetid://73917802060249",
	DualWheel = "rbxassetid://118045352053525",
	DualTrick = "rbxassetid://116665706925776",
	DualStorm = "rbxassetid://134687686453279",
	DualExit = "rbxassetid://108839407004486",
	AxeEntry = "rbxassetid://93752264039375",
	AxeGuard = "rbxassetid://89268598875744",
	AxeBoomerang = "rbxassetid://80131503377891",
	AxeBoomerangPlus = "rbxassetid://131199098660342",
	AxeSidearm = "rbxassetid://134184842081872",
	AxeLeap = "rbxassetid://87122702910242",
	AxeTrick = "rbxassetid://109557800035242",
	AxeOrbit = "rbxassetid://84028491877985",
	AxeExit = "rbxassetid://113758574429018",
} :: { [string]: string }
Choreo.KeyframeFolder = "TrainingAnimations"

Choreo.FadeSeconds = 0.12 -- fondu d'une animation à l'autre
Choreo.GuardPause = { Min = 0, Max = 0 } -- garde entre deux phrases (s) : aucune, ça enchaîne
Choreo.ChainEarly = 0.25 -- la phrase suivante part tant avant la fin de la précédente (s), en fondu
Choreo.PlaySpeed = 1 -- vitesse des phrases
Choreo.BoostSpeed = 2 -- pendant le x2 (ou le x3), le joueur va deux fois plus vite (décision du 5 déc.)
Choreo.HitStop = 0.06 -- arrêt sur image à l'impact (s)

-- Caméra de l'entraînement (TrainingController/TrainingCamera). Cadrages dans le repère de la mise en
-- garde : Back derrière le joueur, Side < 0 du côté du portillon (jamais dans la falaise au bout de
-- la rangée), Height et LookUp depuis le centre du personnage, Focus : point visé entre le joueur (0)
-- et le mannequin (1), Fov en degrés. Le 1er est celui de l'arrivée (derrière l'épaule, comme le jeu
-- de référence) ; ensuite un autre au hasard toutes les ChangeEvery phrases, en glissant.
Choreo.Camera = {
	IntroSeconds = 0.6,
	Angles = {
		{ Back = 5, Side = -3.5, Height = 3, LookUp = 1, Focus = 0.6, Fov = 70 }, -- derrière l'épaule
		{ Back = 2.5, Side = -6.5, Height = 1.2, LookUp = 1.6, Focus = 0.5, Fov = 66 }, -- rasant, de côté
		{ Back = 7.5, Side = -2.5, Height = 5.5, LookUp = 0.5, Focus = 0.65, Fov = 58 }, -- plongée large
		{ Back = -2, Side = -7, Height = 2.2, LookUp = 1.2, Focus = 0.5, Fov = 68 }, -- trois-quarts avant
	},
	ChangeEvery = 2, -- phrases par cadrage
	Glide = 2.2, -- vitesse du glissement d'un cadrage à l'autre (lissage, 1/s)
	Sway = { Degrees = 4, Period = 10 }, -- lente dérive autour du point visé
	SpeedFov = { Max = 6, From = 12, To = 34 }, -- le champ s'ouvre pendant les ruées (degrés, studs/s)
	HitZoom = { Fov = 2.5, Seconds = 0.16, BoostScale = 1.6 }, -- coup de zoom à chaque impact
	BoostPunch = { Fov = 14, Seconds = 0.7 }, -- grand coup de zoom quand la bulle x2 est cliquée
	-- Elle suit un peu le corps quand il part vers le mannequin (0 : fixe, 1 : collée)
	Follow = 0.4,
	Smooth = 6,
	-- Petite secousse à chaque impact (studs, s, Hz) ; un peu plus forte pendant le x2
	HitShake = { Amplitude = 0.07, Seconds = 0.12, Frequency = 28, BoostScale = 1.5 },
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

-- Croissant de coupe qui traverse le mannequin à l'impact, tourné un peu différemment à chaque coup (la
-- traînée de la lame est dans Config/BladeAuras.Trail)
Choreo.Slash = {
	Crescent = {
		Seconds = 0.3, -- la planche se joue une fois
		LightEmission = 0,
		BoostLightEmission = 0.35,
		Size = { 4.6, 5.6 }, -- au début, à la fin (studs) : à peu près la largeur du mannequin
		Height = 0.5, -- il traverse le mannequin à cette fraction de sa hauteur (le torse)
		ZOffset = 4, -- avancé vers la caméra : devant le mannequin et devant le joueur qui frappe
		-- Angle de la coupe (degrés, anti-horaire, 0 : la texture telle qu'elle est dessinée), un par
		-- coup à tour de rôle, plus un écart au hasard
		Angles = { 0, 140, -35, 190, 60, -90 },
		Jitter = 15,
		Shift = 0.2, -- décalage au hasard du point de coupe (studs)
		-- Dessin de la texture (tools/vfx/slash_textures.py) : partie la plus épaisse de l'arc, à cet
		-- angle et à ce rayon (en demi-taille de l'image) ; c'est elle qui passe sur le mannequin
		MidDegrees = -55,
		MidRadius = 0.5,
	},
	-- Éclat au point de coupe, bref et petit (texture Sparkle) : une étoile qui s'ouvre et se ferme,
	-- et quelques étincelles qui filent dans le sens de la coupe
	Impact = {
		Color = "#FFFFFF",
		Star = { Size = 2.2, Seconds = 0.12 },
		Sparks = { Count = 5, Size = 0.55, Lifetime = { 0.16, 0.26 }, Speed = { 14, 22 }, Spread = 35, Drag = 9 },
		-- Petits éclats rouges qui jaillissent du point de coupe et retombent (tous les coups, x2 compris)
		Bits = {
			Count = 8,
			Color = "#FF3B3B",
			EndColor = "#B3122A",
			Size = 0.6,
			Squash = 0.5, -- un peu allongés dans le sens de leur vitesse
			Lifetime = { 0.25, 0.4 },
			Speed = { 10, 17 },
			Spread = 75, -- autour de la verticale
			Gravity = 70,
			Drag = 2.5,
			LightEmission = 0,
			Forward = 1.5, -- naissent devant le mannequin, côté caméra (studs)
		},
		ZOffset = 4.5, -- devant le croissant
	},
}

-- Lame tenue par code (TrainingController/Blade) : tours entre les doigts, lancers, rattrapés
Choreo.Blade = {
	SpinTurnsPerSecond = 3, -- tours entre les doigts
	FlightTurnsPerSecond = 4, -- tours en vol (lancer, lancer en l'air)
	TossHeight = 7, -- hauteur du lancer en l'air au-dessus de la main (studs)
	StickHeight = 3, -- hauteur où elle se plante dans le mannequin, depuis le sol
	StickBack = 1.6, -- la poignée s'arrête à cette distance du centre du mannequin, côté joueur
	SheatheSeconds = 0.15, -- elle disparaît à la hanche (et réapparaît en dégainant)
	-- Vols qui reviennent (hache) : boomerang vertical, lancer de côté, tours autour du mannequin
	BoomerangHeight = 3, -- le boomerang monte de… au milieu de sa course (studs)
	SidearmWidth = 4.5, -- le lancer de côté s'écarte de… sur le côté (studs)
	OrbitRadius = 3.2, -- rayon des tours autour du mannequin (studs)
	OrbitLaps = 3,
	OrbitHeight = 3, -- hauteur des tours depuis le sol (studs)
	-- Faux roulée autour de la nuque : rayon du cercle, tours
	RollRadius = 1.3,
	RollTurns = 1,
}

return Choreo
