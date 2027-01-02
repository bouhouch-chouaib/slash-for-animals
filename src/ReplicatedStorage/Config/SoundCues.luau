--!strict
-- Partition sonore de la capture (doc 07 §4) : jauge, saut, visée, machine à chance, lancers, œuf, révélation.
-- Un grand moment n'est jamais un seul son : c'est un empilement de couches jouées ensemble (un claquement, un
-- corps, une sous-basse, une traîne). Les sons viennent de la banque gratuite de Roblox (Pro Sound Effects, APM) :
-- rien à publier. Leur attaque, leur force et leur fin ont été mesurées dans Studio (AudioAnalyzer).
-- Joué par SoundController:Play("nom") ; réglages de mixage dans SoundCues.Mix.

local NewYearCues = require("./NewYearCues") -- par chemin : lisible aussi hors de Studio (tests)

export type Source = {
	Id: number,
	Peak: number, -- force mesurée (dB) : sert à mettre tous les sons au même niveau
	From: number?, -- où commencer dans le fichier (s) : le blanc du début est sauté, l'attaque tombe juste
	For: number?, -- sa traîne s'efface après ce temps (s) : sans ça, les graves s'empilent et plus rien ne ressort
	Land: number?, -- sons qui montent : l'instant du fichier où tout s'arrête net, à caler sur l'impact
	Season: string?, -- chargé seulement pendant cette saison (Config/Season) ; sinon, à la première écoute
}
export type Layer = {
	Sound: string, -- nom dans Sources
	Others: { string }?, -- d'autres, qui tournent avec lui à chaque fois
	Level: number, -- 1 = aussi fort qu'un grand impact
	At: number?, -- retard (s)
	Speed: number?, -- hauteur et vitesse
	Vary: number?, -- hauteur tirée à ± cette part
	Skip: number?, -- commence plus loin dans le son (s)
	Bend: number?, -- sa hauteur glisse jusqu'à tant de fois la sienne, le temps de la couche (ou jusqu'à l'impact)
	For: number?, -- coupé après ce temps (s)…
	Fade: number?, -- …en s'effaçant en tant de temps
	Through: boolean?, -- une nappe : les petits Hush d'une scène la laissent passer, seul un Silence l'arrête
	Bus: string?, -- "Hit" (défaut), "Space" (grande réverbération et écho), "Bed" (fond : il s'efface sous les impacts)
}
export type Cue = {
	Layers: { Layer },
	Silence: boolean?, -- ce Hush arrête aussi les couches Through
	Hush: number?, -- d'abord, tout ce qui joue se tait en tant de temps : le silence rend l'impact énorme
	Duck: number?, -- les fonds s'effacent pendant ce temps
	Loop: boolean?, -- tourne jusqu'à ce qu'on l'arrête (SoundController:Loop)
	Flow: boolean?, -- il monte vers un impact, mais la musique continue
	Reach: number?, -- son placé dans le monde : plein volume jusque-là (studs), au lieu de Mix.FullDistance
	Attack: boolean?, -- rempli tout seul : passe par le volume des attaques
}

local SoundCues = {}

-- Mixage : les couches passent par un compresseur (il colle les couches ensemble) puis un limiteur (jamais de
-- saturation, même quand dix impacts tombent à la fois)
SoundCues.Mix = {
	-- Volume final, après le limiteur : les gros chocs tapent tous son plafond, baisser leurs couches ne s'entend pas
	Volume = {
		Attack = 0.55, -- attaques, en Lancer comme en Sniper (SoundCues.Attack)
		Rest = 0.75, -- jauge, saut, visée, machine à chance, œuf, révélation
	},
	Reference = -12, -- dB : force d'une couche de niveau 1
	MaxVolume = 3, -- limite du moteur
	Compressor = { Threshold = -9, Ratio = 2.5, Attack = 0.02, Release = 0.12, MakeupGain = 0 },
	Limiter = { MaxLevel = -1.5, Release = 0.06 },
	Space = {
		Reverb = { DecayTime = 2.6, WetLevel = -5, DryLevel = -1, HighCutFrequency = 9000 },
		Echo = { DelayTime = 0.21, Feedback = 0.32, WetLevel = -11, DryLevel = 0 },
	},
	Duck = { To = 0.22, In = 0.03, Out = 0.5 },
	Fade = 0.12, -- fondu d'une couche coupée, sans autre précision
	Tail = 0.6, -- une traîne s'efface pendant cette part de sa durée (Source.For)
	FullDistance = 25, -- un saut d'un autre joueur : plein volume jusque-là (studs), puis il baisse
	MaxVoices = 46, -- couches en même temps, au plus
}

SoundCues.Sources = {
	-- Impacts : le claquement et le corps
	Deep = { Id = 1843025542, Peak = -6, From = 0.01, For = 1.5 }, -- gros « DON », présent même sur un téléphone
	Slam = { Id = 1843023670, Peak = -5, For = 1.2 },
	Killer = { Id = 1843023298, Peak = -7, For = 1.4 }, -- sec et méchant
	Snare = { Id = 1843023341, Peak = -9, For = 2 }, -- claque de tonnerre
	Brute = { Id = 103410515538241, Peak = -6, From = 0.09, For = 1.2 },
	Thud = { Id = 9114036511, Peak = -3, From = 0.15 },
	Kick = { Id = 9043367283, Peak = -2, From = 0.055 },
	Kick2 = { Id = 9043367506, Peak = -3, From = 0.055 },
	Kick3 = { Id = 9043367382, Peak = -3, From = 0.055 },
	Pressure = { Id = 9117896034, Peak = -3, From = 0.07 },
	Burst = { Id = 9120705982, Peak = -6, From = 0.035 },
	Hellion = { Id = 1843023268, Peak = -5, For = 1.6 },
	Orchestra = { Id = 1843035156, Peak = -8, From = 0.03, For = 2.2 }, -- tout l'orchestre frappe
	Stab = { Id = 9045122943, Peak = -10, From = 0.065 },
	Braam = { Id = 87457247631454, Peak = -5, From = 0.015, For = 1.8 }, -- cuivres géants
	Brass = { Id = 1837831782, Peak = -5, For = 2.4 },
	Magma = { Id = 9039690185, Peak = -9, From = 0.17, For = 2 },
	Taiko = { Id = 9046414923, Peak = -10, From = 0.165, For = 2 },
	TaikoHit = { Id = 9046415691, Peak = -10, From = 0.25 },
	Distant = { Id = 1843024924, Peak = -6, For = 3.5 },
	Gong = { Id = 9125585534, Peak = -12, For = 3 },
	Bell = { Id = 1835336539, Peak = -14, For = 3 },
	SmallBell = { Id = 9113583531, Peak = -15, From = 0.15, For = 1.8 }, -- petite cloche de laiton, vite éteinte
	-- Grelots d'attelage (Pro Sound Effects, « Horse Bells, Sleigh ») et gros paquet de neige
	Sleigh = { Id = 9114826043, Peak = -23, From = 2.4 },
	SleighLong = { Id = 9114826222, Peak = -27 },
	-- Voix du Père Noël : trois « Ho » bien détachés, et une plus longue
	Hoho = { Id = 121307115107222, Peak = -5 },
	HohoLong = { Id = 103240478313225, Peak = -3, From = 0.08 },
	SnowHit = { Id = 9125965330, Peak = -13, From = 0.6 },
	-- Sous-basses
	Sine = { Id = 9043341776, Peak = -4, From = 0.07, For = 1.3 },
	SineShort = { Id = 1837830084, Peak = -6, From = 0.015, For = 0.9 },
	Warp = { Id = 9126102254, Peak = -3, For = 1.7 }, -- explosion qui plie l'air
	-- Air
	Sonic = { Id = 9120769331, Peak = -2, From = 0.27, For = 1 }, -- mur du son
	Lunge = { Id = 12222208, Peak = -3 },
	Slash = { Id = 12222216, Peak = -8, From = 0.38 },
	Swish = { Id = 9119749145, Peak = -10, From = 0.03 },
	Sharp = { Id = 9126013644, Peak = -14, From = 0.11 },
	Airy = { Id = 9126229255, Peak = -7, From = 0.1 },
	Whip = { Id = 9126229488, Peak = -8, From = 0.115 },
	HeavyAir = { Id = 107073250463751, Peak = -5, From = 0.085, For = 1.4 },
	Rip = { Id = 1837834188, Peak = -9, From = 0.15 },
	Spirit = { Id = 9125991243, Peak = -10, From = 0.38 },
	Spirit2 = { Id = 9125989548, Peak = -15, From = 0.43 },
	Doppler = { Id = 9114159710, Peak = -15, From = 0.15 },
	Twirl = { Id = 9113943059, Peak = -14, From = 0.4 }, -- corde qui tournoie : la lame en vol
	Wind = { Id = 15675021174, Peak = -19 },
	Howl = { Id = 9120698415, Peak = -12, From = 0.5 },
	-- Acier
	Shing = { Id = 9116197252, Peak = -9, From = 0.055 },
	Glint = { Id = 9116197039, Peak = -15, From = 0.015 },
	-- Lame qui file sur du métal : moins d'un dixième de seconde, pour les coups d'entraînement (avec Glint)
	Swipe = { Id = 9116196826, Peak = -16, From = 0.018 },
	Swipe2 = { Id = 9116196825, Peak = -19, From = 0.024 },
	Swipe3 = { Id = 9116197041, Peak = -15, From = 0.105 },
	Ring = { Id = 9119747260, Peak = -5, From = 0.24 }, -- la lame qui chante longtemps
	Unsheath = { Id = 12222225, Peak = -12, From = 0.025 },
	Clang = { Id = 9119072660, Peak = -3 },
	Edge = { Id = 9113449244, Peak = -10 },
	Bang = { Id = 9125370141, Peak = -6, From = 0.17 }, -- énorme choc de métal
	Drum = { Id = 9116620542, Peak = -10, From = 0.4 },
	-- Ce qui monte, puis coupe net
	Rise = { Id = 1837834284, Peak = -10, Land = 3.995 },
	RiseLow = { Id = 1837834342, Peak = -10, Land = 3.995 },
	RiseMetal = { Id = 1837834352, Peak = -12, Land = 3.995 },
	RiseGritty = { Id = 1837834373, Peak = -7, Land = 4.085 },
	RiseStutter = { Id = 1837834403, Peak = -11, Land = 2.63 },
	RiseSub = { Id = 1837834257, Peak = -8, Land = 3.39 },
	Inhale = { Id = 9126102694, Peak = -10, Land = 2.6 }, -- tout l'air est aspiré
	-- Éléments
	Thunder = { Id = 9126067628, Peak = -21, From = 0.185 },
	Thunder2 = { Id = 9126067243, Peak = -17, From = 0.21 },
	Thunder3 = { Id = 9126069007, Peak = -20, From = 0.345 },
	Storm = { Id = 9120016037, Peak = -11, From = 0.395, For = 2.6 },
	Arc = { Id = 9116277729, Peak = -11, From = 0.07 },
	FireLick = { Id = 9114444008, Peak = -11, From = 0.625 },
	FireLick2 = { Id = 9114446802, Peak = -19, From = 0.19 },
	Fireball = { Id = 9114428742, Peak = -7, From = 0.025, For = 1.8 },
	FireRoar = { Id = 9114428537, Peak = -7, From = 1.6, For = 2 },
	Quake = { Id = 9114224354, Peak = -10, From = 0.015, For = 1.8 },
	Rubble = { Id = 9114221862, Peak = -17, From = 0.095, For = 1.8 },
	Rock = { Id = 9118613699, Peak = -5, From = 0.105 },
	RockCrack = { Id = 9125869495, Peak = -22 },
	Ice = { Id = 9125611419, Peak = -5, From = 0.33 },
	IceBits = { Id = 9114863352, Peak = -15, From = 0.06 },
	Splash = { Id = 9120585252, Peak = -14, From = 0.15 },
	Wave = { Id = 9114586667, Peak = -4, From = 0.28, For = 2.5 },
	WoodBreak = { Id = 9126242477, Peak = -10, From = 0.195 },
	WoodSnap = { Id = 9113581977, Peak = -19, From = 0.25 },
	-- Magie
	Spell = { Id = 108306323478967, Peak = -3, From = 0.15, For = 1.8 },
	SpellBurst = { Id = 9116384485, Peak = -6, From = 0.115 },
	Poof = { Id = 9125640290, Peak = -17, From = 0.035 },
	Shimmer = { Id = 1841209502, Peak = -12, From = 0.035 },
	-- Chœur d'anges (APM, « Angel Voices ») ; la force est celle de la voix tenue, pas de sa pointe : il naît tout bas et son sommet est à 12 s ; puis le même accord, déjà ouvert
	Choir = { Id = 1846115874, Peak = -14, Land = 12 },
	ChoirOpen = { Id = 1846115874, Peak = -14, From = 11.6 },
	Fall = { Id = 9116418035, Peak = -20, From = 0.73 }, -- pluie d'étincelles
	Bloom = { Id = 9116420641, Peak = -15, From = 1.2 },
	-- Machine
	Reel = { Id = 9119220620, Peak = -20, From = 0.11 },
	Gear = { Id = 9116221175, Peak = -17, From = 0.1 },
	Tick = { Id = 9043367891, Peak = -12, From = 0.055 },
	Knock = { Id = 9043367153, Peak = -6, From = 0.055 },
	Win = { Id = 1846251238, Peak = -13, From = 0.265 },
	BigWin = { Id = 1846251223, Peak = -9, From = 0.435 },
	-- Œuf et révélation
	Egg = { Id = 9113959343, Peak = -19, From = 0.18 },
	Egg2 = { Id = 9113959737, Peak = -24, From = 0.17 },
	Egg3 = { Id = 9113959332, Peak = -20, From = 0.17 },
	Pop = { Id = 9113263649, Peak = -7 },
	Run = { Id = 9043511963, Peak = -10, From = 0.07 },
	Winner = { Id = 1844584698, Peak = -11, From = 0.37 },
	Adventure = { Id = 1841887042, Peak = -11, From = 0.05 },
	Hero = { Id = 1842059783, Peak = -11, From = 0.035 },
	Triumph = { Id = 85130118995016, Peak = -9, From = 0.05 },
	-- Parasites d'une vidéo abîmée (animaux mystère)
	Static1 = { Id = 9120426323, Peak = -9, For = 0.7 },
	Static2 = { Id = 9120425687, Peak = -9, For = 0.9 },
	Static3 = { Id = 9120425434, Peak = -9, For = 1.2 },
	Drone = { Id = 9043356042, Peak = -7, From = 0.3 },
} :: { [string]: Source }

SoundCues.List = {
	------------------------------------------------------------------------------------------------
	-- Jauge

	-- Le curseur entre dans la zone dorée
	gauge_tick = {
		Layers = { { Sound = "Glint", Level = 0.3, Speed = 1.1 }, { Sound = "Tick", Level = 0.28, Speed = 1.3 } },
	},
	gauge_stop = {
		Hush = 0.03,
		Layers = {
			{ Sound = "Kick", Level = 0.9 },
			{ Sound = "Clang", Level = 0.5, Speed = 0.8 },
			{ Sound = "Lunge", Level = 0.5, Speed = 1.15 },
			{ Sound = "Shing", Level = 0.4, Bus = "Space" },
		},
	},
	-- Puis la lame traverse le bambou
	gauge_cut = {
		Layers = {
			{ Sound = "Sharp", Level = 0.5, Speed = 1.2 },
			{ Sound = "WoodSnap", Level = 0.8, Speed = 1.25, At = 0.06 },
			{ Sound = "WoodBreak", Level = 0.45, Speed = 1.5, At = 0.1, For = 0.35, Fade = 0.2 },
		},
	},
	perfect_ding = {
		Layers = {
			{ Sound = "Orchestra", Level = 0.8 },
			{ Sound = "Ring", Level = 0.6, Bus = "Space" },
			{ Sound = "Shimmer", Level = 0.55, At = 0.05 },
			{ Sound = "SineShort", Level = 0.8 },
		},
	},

	------------------------------------------------------------------------------------------------
	-- Saut Sniper : la charge, le sol qui cède, le décollage, le vol

	-- Pendant l'élan : tout monte, et coupe net au décollage (calé tout seul)
	jump_charge = {
		Layers = {
			{ Sound = "RiseLow", Level = 0.4 },
			{ Sound = "RiseMetal", Level = 0.17 },
		},
	},
	jump_charge_max = {
		Layers = {
			{ Sound = "RiseGritty", Level = 0.38 },
			{ Sound = "RiseSub", Level = 0.4 },
			{ Sound = "RiseMetal", Level = 0.25 },
		},
	},
	jump_glint = {
		Layers = { { Sound = "Shing", Level = 0.55, Speed = 1.15, Bus = "Space" }, { Sound = "Glint", Level = 0.4 } },
	},
	jump_crack = {
		Layers = {
			{ Sound = "Rock", Level = 0.8, Speed = 0.85 },
			{ Sound = "Rubble", Level = 0.55 },
			{ Sound = "Kick3", Level = 0.7, Speed = 0.8 },
		},
	},
	jump_go_1 = {
		Layers = { { Sound = "Lunge", Level = 0.7 }, { Sound = "Airy", Level = 0.55 }, { Sound = "Thud", Level = 0.4 } },
	},
	jump_go_2 = {
		Hush = 0.03,
		Layers = {
			{ Sound = "Sonic", Level = 0.9 },
			{ Sound = "Deep", Level = 1 },
			{ Sound = "Lunge", Level = 0.8, Speed = 0.9 },
			{ Sound = "Rubble", Level = 0.35 },
		},
	},
	jump_go_3 = {
		Hush = 0.03,
		Layers = {
			{ Sound = "Sonic", Level = 1 },
			{ Sound = "Deep", Level = 1.1 },
			{ Sound = "Snare", Level = 1, Bus = "Space" },
			{ Sound = "Lunge", Level = 0.8, Speed = 0.85 },
			{ Sound = "HeavyAir", Level = 0.6 },
			{ Sound = "Rock", Level = 0.6 },
			{ Sound = "Sine", Level = 0.6 },
		},
	},
	jump_go_4 = {
		Hush = 0.02,
		Layers = {
			{ Sound = "Sonic", Level = 1.1 },
			{ Sound = "Warp", Level = 0.9 },
			{ Sound = "Deep", Level = 1.2 },
			{ Sound = "Snare", Level = 1.1, Speed = 0.85, Bus = "Space" },
			{ Sound = "Killer", Level = 0.9, Speed = 0.8 },
			{ Sound = "Braam", Level = 0.8, Speed = 1.12 },
			{ Sound = "Quake", Level = 0.6 },
			{ Sound = "HeavyAir", Level = 0.6, Speed = 0.9 },
		},
	},
	flight_wind = {
		Loop = true,
		Layers = { { Sound = "Wind", Level = 0.23, Speed = 1.25, Bus = "Bed" } },
	},
	-- Le vol tend vers la visée : coupé net quand le temps s'arrête
	flight_rise = {
		Layers = {
			{ Sound = "RiseLow", Level = 0.25 },
			{ Sound = "Rise", Level = 0.17 },
		},
	},

	------------------------------------------------------------------------------------------------
	-- Visée : le temps s'arrête, puis le cœur bat

	focus_enter = {
		Hush = 0.02,
		Layers = {
			{ Sound = "Clang", Level = 0.6, Speed = 0.75, Bus = "Space" },
			{ Sound = "Shing", Level = 1.1, Bus = "Space" },
			{ Sound = "Deep", Level = 1.1, Speed = 0.75, Bus = "Space" },
			{ Sound = "Warp", Level = 0.7, Speed = 0.8 },
			{ Sound = "Sine", Level = 0.6, Speed = 0.8 },
			{ Sound = "Ring", Level = 0.5, At = 0.08, Speed = 0.8, Bus = "Space" },
		},
	},
	focus_drone = { Layers = { { Sound = "Drone", Level = 0.14, Speed = 0.75, Bus = "Bed" } } }, -- couvre les 7 s
	-- Cœur : « boum-boum », une fois par seconde, puis il cogne pour les dernières
	focus_heart = {
		Layers = {
			{ Sound = "Kick3", Level = 0.75, Speed = 0.62 },
			{ Sound = "Kick3", Level = 0.51, Speed = 0.54, At = 0.19 },
		},
	},
	focus_beat = {
		Layers = {
			{ Sound = "Kick", Level = 0.85, Speed = 0.62 },
			{ Sound = "Kick3", Level = 0.6, Speed = 0.54, At = 0.17 },
			{ Sound = "Tick", Level = 0.5, Bus = "Space" },
			{ Sound = "TaikoHit", Level = 0.5 },
		},
	},
	hover_tick = {
		Layers = { { Sound = "Sharp", Level = 0.4, Speed = 1.3 }, { Sound = "Glint", Level = 0.28, Speed = 1.25 } },
	},
	-- Trop tard : le viseur court d'un animal à l'autre
	focus_hop = { Layers = { { Sound = "Tick", Level = 0.5 }, { Sound = "Knock", Level = 0.35, Speed = 1.3 } } },
	-- Proie verrouillée : image d'impact, trois croissants qui claquent
	target_lock = {
		Hush = 0.015,
		Layers = {
			{ Sound = "Clang", Level = 1, Bus = "Space" },
			{ Sound = "Killer", Level = 1.1 },
			{ Sound = "Deep", Level = 1.1 },
			{ Sound = "Shing", Level = 1, Bus = "Space" },
			{ Sound = "Swish", Level = 1, At = 0.05, Speed = 0.95 },
			{ Sound = "Swish", Level = 1, At = 0.1, Speed = 1.1 },
			{ Sound = "Braam", Level = 0.8, At = 0.12, Speed = 1.1, For = 1.1, Fade = 0.5 },
		},
	},

	------------------------------------------------------------------------------------------------
	-- Machine à chance

	reel_drop = {
		Layers = {
			{ Sound = "Bang", Level = 0.9, Speed = 0.8 },
			{ Sound = "Slam", Level = 0.7, For = 0.7, Fade = 0.4 },
			{ Sound = "Drum", Level = 0.4, Speed = 0.8 },
		},
	},
	reel_spin = { Loop = true, Layers = { { Sound = "Gear", Level = 0.2, Speed = 1.9, Bus = "Bed" } } },
	-- Un rouleau s'arrête
	dice_land = {
		Layers = {
			{ Sound = "Knock", Level = 0.75 },
			{ Sound = "Reel", Level = 0.5 },
			{ Sound = "Edge", Level = 0.3 },
		},
	},
	-- Le chiffre saute vers le total, puis le percute : un peu plus fort, un peu plus haut à chaque fois
	luck_leap = { Layers = { { Sound = "Whip", Level = 0.4, Speed = 1.3 } } },
	-- Le gel sauve la flamme du jour (UIController/DailyRescue) : il bondit, puis la protège
	freeze_leap = {
		Layers = {
			{ Sound = "Whip", Level = 0.35, Speed = 1.3 },
			{ Sound = "IceBits", Level = 0.35, Speed = 1.3, For = 0.5, Fade = 0.1 },
		},
	},
	freeze_save = {
		Layers = {
			{ Sound = "Ice", Level = 0.9 },
			{ Sound = "IceBits", Level = 0.5, At = 0.08 },
			{ Sound = "Glint", Level = 0.5, At = 0.05, Bus = "Space" },
		},
	},
	luck_dud = { Layers = { { Sound = "Knock", Level = 0.5, Speed = 0.7 } } },
	luck_hit = {
		Duck = 0.2,
		Layers = {
			{ Sound = "Kick", Level = 0.9 },
			{ Sound = "Stab", Level = 0.55 },
			{ Sound = "Lunge", Level = 0.6 },
		},
	},
	luck_hit_2 = {
		Duck = 0.25,
		Layers = {
			{ Sound = "Kick", Level = 1 },
			{ Sound = "Killer", Level = 0.9 },
			{ Sound = "Stab", Level = 0.85 },
			{ Sound = "Clang", Level = 0.6, Bus = "Space" },
		},
	},
	luck_hit_3 = {
		Duck = 0.3,
		Layers = {
			{ Sound = "Deep", Level = 1.1 },
			{ Sound = "Snare", Level = 1, Bus = "Space" },
			{ Sound = "Stab", Level = 1 },
			{ Sound = "Clang", Level = 0.7 },
			{ Sound = "Pressure", Level = 0.6 },
		},
	},
	-- Pendant toute la machine : la tension monte et coupe net sur le total
	luck_rise = { Layers = { { Sound = "RiseStutter", Level = 0.23 }, { Sound = "Rise", Level = 0.17 } } },
	luck_total = {
		Hush = 0.02,
		Layers = {
			{ Sound = "Deep", Level = 1.1 },
			{ Sound = "Orchestra", Level = 1 },
			{ Sound = "Killer", Level = 0.8 },
			{ Sound = "Win", Level = 0.6, At = 0.06 },
			{ Sound = "SineShort", Level = 0.6 },
		},
	},
	luck_big = {
		Hush = 0.02,
		Layers = {
			{ Sound = "Warp", Level = 0.9 },
			{ Sound = "Deep", Level = 1.2 },
			{ Sound = "Killer", Level = 1 },
			{ Sound = "Orchestra", Level = 1.1 },
			{ Sound = "Braam", Level = 1, At = 0.03 },
			{ Sound = "BigWin", Level = 0.7, At = 0.1 },
			{ Sound = "Shimmer", Level = 0.7, At = 0.08 },
		},
	},
	luck_cut = {
		Layers = {
			{ Sound = "Slash", Level = 0.8 },
			{ Sound = "Ring", Level = 0.6, Bus = "Space" },
			{ Sound = "Swish", Level = 0.6 },
		},
	},
} :: { [string]: Cue }

-- Attaques : du regard à l'explosion. Rangées à part pour avoir leur propre volume (Mix.Volume.Attack)
SoundCues.Attack = {
	------------------------------------------------------------------------------------------------
	-- Scènes de lancer

	-- Les yeux : un éclat, et la pression qui tombe
	scene_eyes = {
		Hush = 0.05,
		Layers = {
			{ Sound = "Glint", Level = 0.7, Speed = 0.9, Bus = "Space" },
			{ Sound = "Ring", Level = 0.45, Speed = 1.3, Bus = "Space" },
			{ Sound = "Magma", Level = 0.6, Speed = 0.85, For = 0.9, Fade = 0.5 },
		},
	},
	scene_draw = {
		Layers = {
			{ Sound = "Unsheath", Level = 0.7 },
			{ Sound = "Ring", Level = 0.6, At = 0.12, Bus = "Space" },
			{ Sound = "Kick", Level = 0.6, At = 0.12 },
		},
	},
	-- L'élan : l'air est aspiré vers la lame, coupé net quand elle part (calé tout seul)
	scene_charge = {
		Layers = {
			{ Sound = "RiseGritty", Level = 0.35 },
			{ Sound = "RiseLow", Level = 0.35 },
			{ Sound = "Inhale", Level = 0.3 },
		},
	},
	-- Elle quitte la main : image figée
	scene_loose = {
		Hush = 0.015,
		Layers = {
			{ Sound = "Sonic", Level = 0.95 },
			{ Sound = "Deep", Level = 0.9, Speed = 1.15 },
			{ Sound = "Snare", Level = 1, Bus = "Space" },
			{ Sound = "Lunge", Level = 1.1 },
			{ Sound = "Kick2", Level = 0.7 },
			{ Sound = "Shing", Level = 0.8, Bus = "Space" },
		},
	},
	-- La caméra aspirée derrière la lame, jusqu'à l'animal (calé tout seul)
	scene_chase = {
		Layers = {
			{ Sound = "RiseSub", Level = 0.4 },
			{ Sound = "Rise", Level = 0.3, Speed = 1.2 },
		},
	},
	scene_spin = { Layers = { { Sound = "Twirl", Level = 1.2, Speed = 1.5, For = 0.8, Fade = 0.25 } } },
	-- Elle le traverse : le son s'arrête, puis tout tombe
	scene_pierce = {
		Hush = 0.012,
		Layers = {
			{ Sound = "Killer", Level = 1.2 },
			{ Sound = "Deep", Level = 1.2 },
			{ Sound = "Slash", Level = 1.2, Speed = 0.9 },
			{ Sound = "Clang", Level = 0.9, Speed = 0.9, Bus = "Space" },
			{ Sound = "Snare", Level = 0.9, Bus = "Space" },
			{ Sound = "Ring", Level = 0.8, At = 0.03, Bus = "Space" },
			{ Sound = "Swish", Level = 1, Speed = 0.85 },
			{ Sound = "SineShort", Level = 0.7 },
		},
	},
	-- Un trait de plus, pendant une rafale
	scene_cut = {
		Layers = {
			{ Sound = "Slash", Others = { "Swish", "Lunge" }, Level = 0.75, Vary = 0.08 },
			{ Sound = "Kick", Level = 0.5, Speed = 1.15 },
			{ Sound = "Glint", Level = 0.35, Bus = "Space" },
		},
	},
	scene_again = {
		Layers = {
			{ Sound = "Slash", Level = 1.2 },
			{ Sound = "Killer", Level = 0.9 },
			{ Sound = "Deep", Level = 1, Speed = 1.1 },
			{ Sound = "Ring", Level = 0.7, Speed = 1.1, Bus = "Space" },
		},
	},
	-- Plantée dans le sol
	scene_plant = {
		Layers = {
			{ Sound = "Rock", Level = 0.75 },
			{ Sound = "Edge", Level = 0.4, Bus = "Space" },
			{ Sound = "Rubble", Level = 0.4 },
		},
	},
	scene_soar = {
		Layers = { { Sound = "HeavyAir", Level = 0.8, Speed = 1.3 }, { Sound = "Spirit", Level = 0.6, Speed = 1.2 } },
	},
	scene_crash = {
		Hush = 0.02,
		Layers = {
			{ Sound = "Warp", Level = 0.9 },
			{ Sound = "Deep", Level = 1.2, Speed = 0.8 },
			{ Sound = "Snare", Level = 1.1, Speed = 0.8, Bus = "Space" },
			{ Sound = "Quake", Level = 0.7 },
			{ Sound = "Rock", Level = 1, Speed = 0.8 },
		},
	},
	scene_shock = {
		Layers = {
			{ Sound = "Pressure", Level = 0.8 },
			{ Sound = "Brute", Level = 0.8 },
			{ Sound = "Rubble", Level = 0.4 },
		},
	},
	-- Il se pose, genou à terre
	scene_land = {
		Layers = {
			{ Sound = "Thud", Level = 0.85 },
			{ Sound = "Rock", Level = 0.4, Speed = 1.1 },
			{ Sound = "Airy", Level = 0.35 },
		},
	},
	scene_recall = { Layers = { { Sound = "Twirl", Level = 1.2, Speed = 1.7, For = 0.7, Fade = 0.1 } } },
	scene_grab = {
		Layers = {
			{ Sound = "Knock", Level = 0.6, Speed = 1.1 },
			{ Sound = "Unsheath", Level = 0.5, Speed = 1.2 },
			{ Sound = "Glint", Level = 0.5, Bus = "Space" },
		},
	},
	-- Le silence avant l'explosion : on n'entend plus que l'air qui se vide (calé tout seul)
	scene_hold = { Layers = { { Sound = "Inhale", Level = 0.22 }, { Sound = "RiseLow", Level = 0.14 } } },
	-- L'image d'impact de l'explosion
	scene_burst = {
		Hush = 0.01,
		Layers = {
			{ Sound = "Killer", Level = 1.2 },
			{ Sound = "Deep", Level = 1.1 },
			{ Sound = "Clang", Level = 1, Speed = 0.7, Bus = "Space" },
			{ Sound = "Snare", Level = 0.9, Bus = "Space" },
		},
	},
	-- …puis l'explosion, selon la rareté de la lame
	scene_blast_1 = {
		Layers = {
			{ Sound = "Burst", Level = 1.1 },
			{ Sound = "Deep", Level = 1.2, Speed = 0.85 },
			{ Sound = "Snare", Level = 0.9, Speed = 0.9, Bus = "Space" },
			{ Sound = "SineShort", Level = 0.7 },
		},
	},
	scene_blast_2 = {
		Layers = {
			{ Sound = "Warp", Level = 0.9 },
			{ Sound = "Deep", Level = 1.2, Speed = 0.8 },
			{ Sound = "Snare", Level = 1.1, Speed = 0.8, Bus = "Space" },
			{ Sound = "Burst", Level = 1.1, Speed = 0.85 },
			{ Sound = "Braam", Level = 0.8, At = 0.05 },
			{ Sound = "Quake", Level = 0.5 },
		},
	},
	scene_blast_3 = {
		Layers = {
			{ Sound = "Warp", Level = 1, Speed = 0.9 },
			{ Sound = "Deep", Level = 1.2, Speed = 0.75 },
			{ Sound = "Killer", Level = 1.1, Speed = 0.8 },
			{ Sound = "Snare", Level = 1.2, Speed = 0.7, Bus = "Space" },
			{ Sound = "Braam", Level = 1.1, At = 0.06 },
			{ Sound = "Burst", Level = 1, Speed = 0.75 },
			{ Sound = "Quake", Level = 0.6 },
			{ Sound = "Storm", Level = 0.6, At = 0.1 },
		},
	},
	-- Lame éveillée : l'orchestre par-dessus
	scene_awake = { Layers = { { Sound = "Orchestra", Level = 1 }, { Sound = "Hellion", Level = 0.7 } } },
	-- Vue de très loin
	scene_far = {
		Layers = {
			{ Sound = "Distant", Level = 1 },
			{ Sound = "Quake", Level = 0.8, Speed = 0.8 },
			{ Sound = "Brass", Level = 0.7, Speed = 0.9 },
			{ Sound = "Sine", Level = 0.8, Speed = 0.8 },
		},
	},

	------------------------------------------------------------------------------------------------
	-- Palier 5 (ApexScene) : de grands silences, pour que chaque choc soit énorme

	-- Le temps s'arrête : tout se tait d'un coup, il ne reste qu'une note d'acier
	apex_stop = {
		Hush = 0.02,
		Layers = {
			{ Sound = "Warp", Level = 0.6, Speed = 1.4, For = 0.6, Fade = 0.4 },
			{ Sound = "Ring", Level = 0.7, Speed = 0.7, Bus = "Space" },
			{ Sound = "Glint", Level = 0.6, Speed = 0.7, Bus = "Space" },
			{ Sound = "Drone", Level = 0.25, Speed = 0.8, For = 1.2, Fade = 0.5 },
		},
	},
	apex_raise = {
		Layers = { { Sound = "Inhale", Level = 0.4 }, { Sound = "RiseMetal", Level = 0.35 } },
	},
	apex_climb = {
		Hush = 0.015,
		Layers = {
			{ Sound = "Sonic", Level = 1.1, Speed = 0.9 },
			{ Sound = "Deep", Level = 1.1 },
			{ Sound = "Snare", Level = 1, Bus = "Space" },
			{ Sound = "Pressure", Level = 0.9 },
			{ Sound = "Quake", Level = 0.5 },
			{ Sound = "Shing", Level = 0.8, Bus = "Space" },
		},
	},
	apex_soar = {
		Layers = {
			{ Sound = "RiseGritty", Level = 0.4 },
			{ Sound = "Rise", Level = 0.35, Speed = 1.15 },
			{ Sound = "HeavyAir", Level = 0.9 },
			{ Sound = "Howl", Level = 0.7, Speed = 1.2, For = 1.2, Fade = 0.1 },
		},
	},
	-- L'espace : le vide. Une cloche, très loin
	apex_space = {
		Hush = 0.03,
		Layers = {
			{ Sound = "Bell", Level = 0.4, Speed = 0.6, At = 0.25, Bus = "Space" },
			{ Sound = "Shimmer", Level = 0.25, Speed = 0.6, At = 0.35, Bus = "Space" },
			{ Sound = "Drone", Level = 0.18, Speed = 0.5, For = 1.8, Fade = 0.6 },
		},
	},
	apex_turn = {
		Layers = {
			{ Sound = "Unsheath", Level = 0.7, Speed = 0.7, Bus = "Space" },
			{ Sound = "Ring", Level = 0.6, Speed = 0.8, At = 0.1, Bus = "Space" },
		},
	},
	apex_dive = {
		Layers = {
			{ Sound = "Fireball", Level = 1 },
			{ Sound = "Sonic", Level = 1, Speed = 0.8 },
			{ Sound = "Braam", Level = 0.8 },
			{ Sound = "RiseSub", Level = 0.5 },
		},
	},
	apex_fall = {
		Layers = {
			{ Sound = "FireRoar", Level = 1 },
			{ Sound = "Storm", Level = 0.8, Speed = 1.2 },
			{ Sound = "RiseStutter", Level = 0.4 },
			{ Sound = "RiseGritty", Level = 0.4 },
		},
	},
	-- L'ombre qui tombe : les cuivres, et un grave qui n'en finit pas de monter
	apex_below = {
		Hush = 0.04,
		Layers = {
			{ Sound = "Braam", Level = 1.1, Speed = 0.75 },
			{ Sound = "Brass", Level = 0.7, Speed = 0.7 },
			{ Sound = "Sine", Level = 0.9, Speed = 0.7 },
			{ Sound = "Thunder", Level = 0.6, Speed = 0.8 },
			{ Sound = "RiseLow", Level = 0.5 },
			{ Sound = "Inhale", Level = 0.4 },
		},
	},
	apex_hit = {
		Hush = 0.008,
		Layers = {
			{ Sound = "Bang", Level = 1.2, Speed = 0.7, Bus = "Space" },
			{ Sound = "Deep", Level = 1.2, Speed = 0.7 },
			{ Sound = "Killer", Level = 1.2, Speed = 0.8 },
			{ Sound = "Clang", Level = 1.1, Speed = 0.6, Bus = "Space" },
			{ Sound = "Snare", Level = 1.2, Speed = 0.8, Bus = "Space" },
			{ Sound = "Orchestra", Level = 0.9 },
			{ Sound = "Sine", Level = 1, Speed = 0.8 },
		},
	},
	-- Le trait qui coupe l'image : plus rien d'autre
	apex_cut = {
		Hush = 0.02,
		Layers = {
			{ Sound = "Slash", Level = 1.1, Speed = 0.8 },
			{ Sound = "Ring", Level = 0.9, Speed = 1.2, Bus = "Space" },
			{ Sound = "Sharp", Level = 0.8 },
		},
	},
	apex_blast = {
		Layers = {
			{ Sound = "Warp", Level = 1.2, Speed = 0.8 },
			{ Sound = "Deep", Level = 1.2, Speed = 0.65 },
			{ Sound = "Burst", Level = 1.2, Speed = 0.7 },
			{ Sound = "Hellion", Level = 1, Speed = 0.8 },
			{ Sound = "Snare", Level = 1.2, Speed = 0.6, Bus = "Space" },
			{ Sound = "Orchestra", Level = 1.1 },
			{ Sound = "Quake", Level = 0.8, Speed = 0.8 },
			{ Sound = "Storm", Level = 0.7, At = 0.1 },
		},
	},
	-- Vue de l'espace : étouffée, lointaine, et le chœur du monde qui change
	apex_planet = {
		Hush = 0.06,
		Layers = {
			{ Sound = "Distant", Level = 1, Speed = 0.8, At = 0.12 },
			{ Sound = "Sine", Level = 1, Speed = 0.6, At = 0.12 },
			{ Sound = "Gong", Level = 0.8, Speed = 0.7, At = 0.12, Bus = "Space" },
			{ Sound = "Bloom", Level = 0.8, Speed = 0.8, At = 0.2, Bus = "Space" },
			{ Sound = "Shimmer", Level = 0.6, Speed = 0.8, At = 0.35, Bus = "Space" },
		},
	},
	apex_scar = {
		Layers = {
			{ Sound = "Brass", Level = 0.8, Speed = 0.9 },
			{ Sound = "Rubble", Level = 0.8 },
			{ Sound = "Thunder2", Level = 0.8, Bus = "Space" },
			{ Sound = "Rip", Level = 0.8, Speed = 0.7, Bus = "Space" },
		},
	},

	------------------------------------------------------------------------------------------------
	-- Mutation Diamant (Config/Diamond) : du verre, de la glace, une cloche ; presque pas de coups avant la fin

	-- Un flocon de diamant passe devant ses yeux : le monde s'éteint
	diamond_flake = {
		Hush = 0.12,
		Layers = {
			{ Sound = "Glint", Level = 0.5, Speed = 1.2, At = 0.25, Bus = "Space" },
			{ Sound = "Bell", Level = 0.35, Speed = 1.5, At = 0.3, For = 2, Fade = 0.8, Bus = "Space" },
			{ Sound = "Wind", Level = 0.4, Speed = 0.7, For = 2, Fade = 0.8 },
		},
	},
	-- La lame gèle en plein vol
	diamond_freeze = {
		Hush = 0.02,
		Layers = {
			{ Sound = "Ice", Level = 1 },
			{ Sound = "Ring", Level = 0.5, Speed = 1.3, Bus = "Space" },
			{ Sound = "Sine", Level = 0.5 },
		},
	},
	diamond_frost = {
		Layers = {
			{ Sound = "IceBits", Level = 0.9, Speed = 0.85 },
			{ Sound = "Ice", Level = 0.4, Speed = 1.3, At = 0.2, Bus = "Space" },
			{ Sound = "Drone", Level = 0.2, Speed = 0.6, For = 2, Fade = 0.8 },
		},
	},
	-- Le ciel s'ouvre
	diamond_gate = {
		Duck = 0.6,
		Layers = {
			{ Sound = "Bloom", Level = 0.9, Speed = 0.7 },
			{ Sound = "Gong", Level = 0.5, Speed = 1.2, For = 2.6, Fade = 0.9, Bus = "Space" },
			{ Sound = "Spirit", Level = 0.35, Speed = 0.75, Bus = "Space" },
			{ Sound = "Shimmer", Level = 0.5, Speed = 0.8, At = 0.4, Bus = "Space" },
			-- Le chœur monte pendant toute la descente ; son sommet tombe quand l'animal devient diamant
			{ Sound = "Choir", Level = 1.2, Bus = "Space", Through = true },
		},
	},
	diamond_descend = {
		Layers = {
			{ Sound = "Spirit2", Level = 0.4, Speed = 0.8, Bus = "Space" },
			{ Sound = "Shimmer", Level = 0.5, Speed = 1.1, At = 0.3, Bus = "Space" },
			{ Sound = "Bell", Level = 0.4, Speed = 0.9, At = 0.9, For = 2, Fade = 0.8, Bus = "Space" },
			{ Sound = "Wind", Level = 0.5, Speed = 0.9, For = 2.2, Fade = 0.8 },
		},
	},
	diamond_eyes = {
		Hush = 0.04,
		Layers = {
			{ Sound = "Glint", Level = 0.9, Bus = "Space" },
			{ Sound = "Sine", Level = 0.5, Speed = 0.9 },
		},
	},
	-- Son pied touche le sol : les cristaux jaillissent
	diamond_touch = {
		Hush = 0.03,
		Layers = {
			{ Sound = "Bell", Level = 0.7, Speed = 1.2, For = 2.4, Fade = 0.9, Bus = "Space" },
			{ Sound = "Ice", Level = 1, Speed = 0.9, At = 0.08 },
			{ Sound = "IceBits", Level = 0.8, At = 0.2 },
			{ Sound = "Deep", Level = 0.5, Speed = 0.9, At = 0.08 },
		},
	},
	diamond_choose = {
		Layers = {
			{ Sound = "HeavyAir", Level = 0.6, Speed = 1.1 },
			{ Sound = "Ring", Level = 0.6, Speed = 1.2, At = 0.3, Bus = "Space" },
			{ Sound = "Spirit", Level = 0.5, Speed = 1.2, At = 0.2, Bus = "Space" },
		},
	},
	-- Les éclats fondent sur l'animal : tout monte, puis coupe net
	diamond_whirl = {
		Layers = {
			{ Sound = "RiseMetal", Level = 0.6, Speed = 1.2 },
			{ Sound = "Inhale", Level = 0.6 },
			{ Sound = "Twirl", Level = 0.6, Speed = 1.4, For = 1.4, Fade = 0.3 },
		},
	},
	diamond_turn = {
		Hush = 0.02,
		Layers = {
			{ Sound = "Ice", Level = 1.1, Speed = 0.8 },
			{ Sound = "SpellBurst", Level = 0.7, Speed = 1.2, Bus = "Space" },
			{ Sound = "Shimmer", Level = 0.9, Bus = "Space" },
			{ Sound = "Sine", Level = 0.7 },
		},
	},
	-- Plus rien ne bouge
	diamond_still = {
		Hush = 0.3,
		Silence = true,
		Layers = { { Sound = "Bell", Level = 0.28, Speed = 0.7, At = 0.25, For = 1.2, Fade = 0.5, Bus = "Space" } },
	},
	diamond_close = {
		Hush = 0.02,
		Layers = {
			{ Sound = "Ice", Level = 0.9, Speed = 1.35 },
			{ Sound = "Snare", Level = 0.4, Speed = 1.3 },
		},
	},
	diamond_hit = {
		Hush = 0.01,
		Layers = {
			{ Sound = "Deep", Level = 1.1, Speed = 0.75 },
			{ Sound = "Bang", Level = 0.8, Speed = 1.1, Bus = "Space" },
			{ Sound = "Ice", Level = 1.1, Speed = 0.65 },
			{ Sound = "Orchestra", Level = 0.8, Speed = 1.05 },
			{ Sound = "Sine", Level = 0.9 },
		},
	},
	diamond_blast = {
		Layers = {
			{ Sound = "Warp", Level = 0.9, Speed = 1.1 },
			{ Sound = "Burst", Level = 0.9, Speed = 1.1 },
			{ Sound = "Ice", Level = 1.2, Speed = 0.75 },
			{ Sound = "IceBits", Level = 1, Speed = 0.8, At = 0.1 },
			{ Sound = "Shimmer", Level = 0.9, Speed = 0.9, At = 0.1, Bus = "Space" },
			{ Sound = "Gong", Level = 0.5, Speed = 1.3, For = 2, Fade = 0.8, Bus = "Space" },
			{ Sound = "ChoirOpen", Level = 0.8, At = 0.15, For = 5, Fade = 3, Bus = "Space" }, -- il revient sur la fleur
		},
	},
	-- Elle s'en va en poussière
	diamond_leave = {
		Layers = {
			{ Sound = "Shimmer", Level = 0.7, Speed = 1.3, Bus = "Space" },
			{ Sound = "Spirit2", Level = 0.6, Speed = 1.2, Bus = "Space" },
		},
	},

	------------------------------------------------------------------------------------------------
	-- La matière de chaque lame : `_mark` pendant la technique, `_blast` par-dessus l'explosion

	fire_mark = {
		Layers = {
			{ Sound = "Fireball", Level = 0.55 },
			{ Sound = "FireLick", Level = 0.7 },
			{ Sound = "FireLick2", Level = 0.5, At = 0.15 },
		},
	},
	fire_blast = { Layers = { { Sound = "FireRoar", Level = 0.9 }, { Sound = "FireLick", Level = 0.9, Speed = 0.8 } } },
	fire_spout = {
		Layers = { { Sound = "FireLick", Level = 0.8, Vary = 0.1 }, { Sound = "Pressure", Level = 0.5, Speed = 1.1 } },
	},
	magma_mark = {
		Layers = {
			{ Sound = "Quake", Level = 0.8 },
			{ Sound = "Fireball", Level = 0.6, Speed = 0.8 },
			{ Sound = "Magma", Level = 0.6 },
		},
	},
	magma_blast = {
		Layers = { { Sound = "FireRoar", Level = 1, Speed = 0.85 }, { Sound = "Rock", Level = 0.8, Speed = 0.7 } },
	},
	ice_mark = { Layers = { { Sound = "Ice", Level = 0.8 }, { Sound = "IceBits", Level = 0.5, At = 0.1 } } },
	ice_spike = {
		Layers = {
			{ Sound = "IceBits", Level = 0.5, Vary = 0.1, For = 0.5 },
			{ Sound = "Edge", Level = 0.3, Speed = 1.2 },
		},
	},
	ice_blast = {
		Layers = {
			{ Sound = "Ice", Level = 1, Speed = 0.9 },
			{ Sound = "IceBits", Level = 0.7 },
			{ Sound = "Fall", Level = 0.5 },
		},
	},
	bolt_mark = { Layers = { { Sound = "Arc", Level = 0.6 }, { Sound = "Thunder2", Level = 0.9, Bus = "Space" } } },
	bolt_strike = {
		Layers = {
			{ Sound = "Thunder", Others = { "Thunder2", "Thunder3" }, Level = 1, Vary = 0.1 },
			{ Sound = "Kick", Level = 0.7 },
			{ Sound = "Arc", Level = 0.35, For = 0.3 },
		},
	},
	bolt_blast = {
		Layers = {
			{ Sound = "Storm", Level = 1 },
			{ Sound = "Thunder", Level = 1, Bus = "Space" },
			{ Sound = "Arc", Level = 0.6 },
		},
	},
	wave_mark = {
		Layers = { { Sound = "Splash", Level = 0.8 }, { Sound = "Howl", Level = 0.5, For = 1.4, Fade = 0.5 } },
	},
	wave_blast = { Layers = { { Sound = "Wave", Level = 1.1 }, { Sound = "Splash", Level = 0.8, Speed = 0.8 } } },
	wind_mark = {
		Layers = {
			{ Sound = "Howl", Level = 0.8, Skip = 0.4, Speed = 1.2, For = 1.8, Fade = 0.5 },
			{ Sound = "Doppler", Level = 0.7 },
		},
	},
	wind_blast = { Layers = { { Sound = "HeavyAir", Level = 1 }, { Sound = "Spirit", Level = 0.8 } } },
	leaf_mark = { Layers = { { Sound = "Doppler", Level = 0.6, Speed = 1.2 }, { Sound = "Airy", Level = 0.5 } } },
	wood_mark = { Layers = { { Sound = "WoodBreak", Level = 0.9 }, { Sound = "Kick", Level = 0.7 } } },
	wood_blast = { Layers = { { Sound = "WoodBreak", Level = 1, Speed = 0.8 }, { Sound = "WoodSnap", Level = 0.6 } } },
	stone_mark = { Layers = { { Sound = "Rock", Level = 1 }, { Sound = "Rubble", Level = 0.6 } } },
	stone_spike = { Layers = { { Sound = "Rock", Level = 0.6, Vary = 0.1 }, { Sound = "RockCrack", Level = 0.4 } } },
	stone_blast = { Layers = { { Sound = "Rock", Level = 1, Speed = 0.75 }, { Sound = "Rubble", Level = 0.8 } } },
	iron_mark = { Layers = { { Sound = "Bang", Level = 0.9, Speed = 0.8 }, { Sound = "Drum", Level = 0.6 } } },
	iron_blast = {
		Layers = { { Sound = "Bang", Level = 1, Speed = 0.65 }, { Sound = "Gong", Level = 0.7, Speed = 0.8 } },
	},
	shadow_mark = {
		Layers = { { Sound = "Spirit", Level = 0.8, Speed = 0.8 }, { Sound = "Spirit2", Level = 0.6, At = 0.1 } },
	},
	shadow_blast = { Layers = { { Sound = "Spirit", Level = 1, Speed = 0.65 }, { Sound = "Rip", Level = 0.7 } } },
	moon_mark = {
		Layers = { { Sound = "Shimmer", Level = 0.7, Speed = 0.8, Bus = "Space" }, { Sound = "Spirit2", Level = 0.6 } },
	},
	moon_blast = {
		Layers = { { Sound = "Bell", Level = 0.8, Speed = 0.7, Bus = "Space" }, { Sound = "Spell", Level = 0.7 } },
	},
	soul_mark = {
		Layers = {
			{ Sound = "Bell", Level = 0.8, Speed = 0.55, Bus = "Space" },
			{ Sound = "Spirit", Level = 0.8, Speed = 0.7 },
		},
	},
	crystal_mark = {
		Layers = { { Sound = "Bloom", Level = 0.8 }, { Sound = "Shing", Level = 0.5, Speed = 1.2, Bus = "Space" } },
	},
	crystal_blast = {
		Layers = {
			{ Sound = "SpellBurst", Level = 0.9 },
			{ Sound = "Fall", Level = 0.8 },
			{ Sound = "Ice", Level = 0.5, Speed = 1.2 },
		},
	},
	void_mark = {
		Duck = 0.6,
		Layers = {
			{ Sound = "Spell", Level = 0.8, Speed = 0.6 },
			{ Sound = "Magma", Level = 0.7, Speed = 0.6 },
			{ Sound = "Spirit", Level = 0.6, Speed = 0.5 },
		},
	},
	void_blast = {
		Layers = { { Sound = "Warp", Level = 1, Speed = 0.6 }, { Sound = "Hellion", Level = 0.8, Speed = 0.8 } },
	},
	star_mark = { Layers = { { Sound = "Shimmer", Level = 0.7 }, { Sound = "Spell", Level = 0.7 } } },
	star_strike = { Layers = { { Sound = "Burst", Level = 0.8, Vary = 0.1 }, { Sound = "Kick3", Level = 0.6 } } },
	star_blast = {
		Layers = {
			{ Sound = "SpellBurst", Level = 1 },
			{ Sound = "Shimmer", Level = 0.8 },
			{ Sound = "Triumph", Level = 0.5, For = 2.4, Fade = 1 },
		},
	},
	heaven_mark = {
		Duck = 0.6,
		Layers = {
			{ Sound = "Bloom", Level = 0.8, Speed = 0.8 },
			{ Sound = "Shimmer", Level = 0.8, Bus = "Space" },
			{ Sound = "Spell", Level = 0.6, Speed = 1.15 },
		},
	},
	-- Ses ailes s'ouvrent : l'air claque, puis tout scintille
	heaven_wings = {
		Duck = 0.5,
		Layers = {
			{ Sound = "HeavyAir", Level = 0.9, Speed = 0.9 },
			{ Sound = "Lunge", Level = 0.7, Speed = 0.7, At = 0.06 },
			{ Sound = "Shimmer", Level = 0.8, Bus = "Space", At = 0.1 },
			{ Sound = "Bell", Level = 0.5, Speed = 1.2, Bus = "Space", For = 2, Fade = 0.8 },
		},
	},
	-- Le ciel s'ouvre
	heaven_gate = {
		Duck = 0.8,
		Layers = {
			{ Sound = "Bloom", Level = 1, Speed = 0.65 },
			{ Sound = "Spirit", Level = 0.7, Speed = 0.8, Bus = "Space" },
			{ Sound = "Gong", Level = 0.5, Speed = 1.1, Bus = "Space", For = 2.4, Fade = 0.8 },
		},
	},
	-- Suspendue au-dessus de lui : le monde retient son souffle
	heaven_judge = {
		Duck = 0.5,
		Layers = {
			{ Sound = "Sine", Level = 0.6 },
			{ Sound = "Spirit2", Level = 0.7, Speed = 0.8, Bus = "Space" },
		},
	},
	-- Elle tombe : le son s'achève à l'impact
	heaven_fall = {
		Layers = {
			{ Sound = "Rise", Level = 0.6, Speed = 1.2 },
			{ Sound = "RiseSub", Level = 0.7 },
			{ Sound = "Sonic", Level = 0.6, Speed = 1.2 },
		},
	},
	-- Le jugement
	heaven_smite = {
		Hush = 0.02,
		Layers = {
			{ Sound = "Deep", Level = 1.2, Speed = 0.8 },
			{ Sound = "Orchestra", Level = 1, Speed = 0.9 },
			{ Sound = "Clang", Level = 0.8, Speed = 0.6, Bus = "Space" },
			{ Sound = "Warp", Level = 0.8 },
			{ Sound = "SpellBurst", Level = 0.9, Bus = "Space", At = 0.05 },
		},
	},
	heaven_blast = {
		Layers = {
			{ Sound = "SpellBurst", Level = 1 },
			{ Sound = "Shimmer", Level = 0.9, Bus = "Space" },
			{ Sound = "Triumph", Level = 0.6, For = 2.4, Fade = 1 },
		},
	},
	-- Une copie de la lame apparaît
	blade_appear = {
		Layers = { { Sound = "Unsheath", Level = 0.5, Vary = 0.05 }, { Sound = "Glint", Level = 0.35, Bus = "Space" } },
	},

	------------------------------------------------------------------------------------------------
	-- Lancer vu du couloir (hors scène), et attaque de secours

	-- Vol de la lame lancée : l'air, et la lame qui tourne sur elle-même
	throw_flight = {
		Loop = true,
		Layers = {
			{ Sound = "Wind", Level = 0.3, Speed = 1.35, Bus = "Bed" },
			{ Sound = "Twirl", Level = 1, Speed = 1.5, Bus = "Bed" },
		},
	},
	throw_whoosh = {
		Hush = 0.03,
		Layers = {
			{ Sound = "Sonic", Level = 0.9 },
			{ Sound = "Lunge", Level = 1.1 },
			{ Sound = "Deep", Level = 0.9, Speed = 1.1 },
			{ Sound = "Twirl", Level = 0.5, Speed = 1.4, For = 1.2, Fade = 0.5 },
		},
	},
	biome_chime = { Layers = { { Sound = "Airy", Level = 0.45 }, { Sound = "TaikoHit", Level = 0.45 } } },
	rebound_prompt = {
		Hush = 0.04,
		Layers = {
			{ Sound = "Bang", Level = 0.7 },
			{ Sound = "Ring", Level = 0.6, Bus = "Space" },
			{ Sound = "Warp", Level = 0.5, Speed = 0.8 },
		},
	},
	rebound_hit = {
		Hush = 0.02,
		Layers = {
			{ Sound = "Clang", Level = 0.7, Bus = "Space" },
			{ Sound = "Sonic", Level = 0.9 },
			{ Sound = "Killer", Level = 0.8 },
		},
	},
	slash_1 = { Layers = { { Sound = "Slash", Level = 0.9 }, { Sound = "Kick", Level = 0.7 } } },
	slash_2 = { Layers = { { Sound = "Swish", Level = 0.9 }, { Sound = "Kick2", Level = 0.6 } } },
	slash_3 = {
		Layers = {
			{ Sound = "Lunge", Level = 0.8 },
			{ Sound = "Kick3", Level = 0.7 },
			{ Sound = "Glint", Level = 0.4 },
		},
	},
	slash_heavy = {
		Layers = {
			{ Sound = "Slash", Level = 1, Speed = 0.85 },
			{ Sound = "Killer", Level = 0.9 },
			{ Sound = "Ring", Level = 0.5, Bus = "Space" },
		},
	},
	slash_finisher = {
		Hush = 0.015,
		Layers = {
			{ Sound = "Killer", Level = 1 },
			{ Sound = "Deep", Level = 1 },
			{ Sound = "Ring", Level = 0.8, Bus = "Space" },
		},
	},
	voxel_shatter = {
		Layers = {
			{ Sound = "Warp", Level = 1 },
			{ Sound = "Burst", Level = 0.9 },
			{ Sound = "Pressure", Level = 0.8 },
		},
	},
} :: { [string]: Cue }

-- L'animal pris : le reste de la partition
local after = {
	------------------------------------------------------------------------------------------------
	-- Œuf et révélation

	egg_pop = {
		Layers = {
			{ Sound = "Pop", Level = 0.6, Speed = 0.7 },
			{ Sound = "Poof", Level = 0.6 },
			{ Sound = "Shimmer", Level = 0.4, At = 0.05 },
		},
	},
	egg_shake_1 = { Layers = { { Sound = "Egg", Level = 0.7 }, { Sound = "Kick3", Level = 0.5, Speed = 0.8 } } },
	egg_shake_2 = { Layers = { { Sound = "Egg2", Level = 0.8 }, { Sound = "Kick3", Level = 0.7, Speed = 0.85 } } },
	egg_shake_3 = {
		Layers = {
			{ Sound = "Egg3", Level = 0.9 },
			{ Sound = "Kick", Level = 0.9, Speed = 0.85 },
			{ Sound = "TaikoHit", Level = 0.6 },
		},
	},
	-- La taille monte d'un cran
	rank_up = {
		Layers = {
			{ Sound = "Stab", Level = 0.9 },
			{ Sound = "Killer", Level = 0.6 },
			{ Sound = "Shimmer", Level = 0.5 },
			{ Sound = "SineShort", Level = 0.5 },
		},
	},
	-- L'animal retombe du ciel, s'écrase, puis part en fumée
	animal_fall = { Layers = { { Sound = "Doppler", Level = 0.5 }, { Sound = "HeavyAir", Level = 0.5 } } },
	animal_land = {
		Layers = {
			{ Sound = "Thud", Level = 0.9 },
			{ Sound = "Kick2", Level = 0.6, Speed = 0.8 },
			{ Sound = "Kick3", Level = 0.35, Speed = 1.1, At = 0.22 }, -- le rebond
		},
	},
	animal_poof = {
		Layers = {
			{ Sound = "Poof", Level = 1, Speed = 0.85 },
			{ Sound = "Pop", Level = 0.6, Speed = 0.6 },
			{ Sound = "Airy", Level = 0.4 },
		},
	},
	-- L'œuf gonfle (calé tout seul sur le cran)… ou retombe pour rien
	egg_tense = { Layers = { { Sound = "RiseStutter", Level = 0.4 }, { Sound = "RiseLow", Level = 0.3 } } },
	egg_relax = {
		Hush = 0.04,
		Layers = { { Sound = "Egg", Level = 0.4, Speed = 0.7 }, { Sound = "Kick3", Level = 0.3, Speed = 0.6 } },
	},
	-- L'image d'impact, après le silence
	hatch_impact = {
		Layers = {
			{ Sound = "Killer", Level = 1 },
			{ Sound = "Snare", Level = 0.6 },
			{ Sound = "Sine", Level = 0.7 },
		},
	},
	-- …puis il éclate
	hatch_blast = {
		Hush = 0.02,
		Layers = {
			{ Sound = "Pressure", Level = 1 },
			{ Sound = "Deep", Level = 0.9 },
			{ Sound = "SpellBurst", Level = 0.7 },
			{ Sound = "Egg3", Level = 0.7 },
			{ Sound = "Fall", Level = 0.6, At = 0.05 },
		},
	},
	-- L'animal chez lui : un souffle clair
	nature_in = { Layers = { { Sound = "Bloom", Level = 0.5 }, { Sound = "Shimmer", Level = 0.35 } } },
	mutation_reveal = {
		Layers = {
			{ Sound = "Orchestra", Level = 0.9 },
			{ Sound = "Spell", Level = 0.8 },
			{ Sound = "Bloom", Level = 0.7 },
			{ Sound = "Ring", Level = 0.5, Bus = "Space" },
		},
	},
	reveal_Common = { Layers = { { Sound = "Run", Level = 0.6 }, { Sound = "TaikoHit", Level = 0.5 } } },
	reveal_Uncommon = {
		Layers = { { Sound = "Run", Level = 0.7 }, { Sound = "Win", Level = 0.5 }, { Sound = "TaikoHit", Level = 0.6 } },
	},
	reveal_Rare = {
		Layers = {
			{ Sound = "Winner", Level = 0.7 },
			{ Sound = "Taiko", Level = 0.7 },
			{ Sound = "Shimmer", Level = 0.4 },
		},
	},
	reveal_Epic = {
		Layers = {
			{ Sound = "Adventure", Level = 0.85 },
			{ Sound = "Taiko", Level = 0.8 },
			{ Sound = "Shimmer", Level = 0.5 },
			{ Sound = "Deep", Level = 0.6 },
		},
	},
	reveal_Legendary = {
		Layers = {
			{ Sound = "Hero", Level = 0.9 },
			{ Sound = "Orchestra", Level = 0.8 },
			{ Sound = "Taiko", Level = 0.8 },
			{ Sound = "Shimmer", Level = 0.6 },
			{ Sound = "Deep", Level = 0.8 },
		},
	},
	reveal_Mythic = {
		Layers = {
			{ Sound = "Triumph", Level = 1 },
			{ Sound = "Orchestra", Level = 1 },
			{ Sound = "Braam", Level = 0.7 },
			{ Sound = "Taiko", Level = 0.8 },
			{ Sound = "Bloom", Level = 0.7 },
			{ Sound = "Warp", Level = 0.8 },
		},
	},
	-- Exotique : le jingle du Mythique, plus fort et plus riche (scintillement et grave en plus)
	reveal_Exotic = {
		Layers = {
			{ Sound = "Triumph", Level = 1 },
			{ Sound = "Orchestra", Level = 1 },
			{ Sound = "Braam", Level = 0.9 },
			{ Sound = "Taiko", Level = 0.9 },
			{ Sound = "Bloom", Level = 0.8 },
			{ Sound = "Warp", Level = 0.8 },
			{ Sound = "Shimmer", Level = 0.7 },
			{ Sound = "Deep", Level = 0.8 },
		},
	},
	-- Éthéré : celui de l'Exotique, porté plus haut par un éclat cristallin
	reveal_Ethereal = {
		Layers = {
			{ Sound = "Triumph", Level = 1 },
			{ Sound = "Orchestra", Level = 1 },
			{ Sound = "Braam", Level = 1 },
			{ Sound = "Taiko", Level = 1 },
			{ Sound = "Bloom", Level = 1 },
			{ Sound = "Shimmer", Level = 1 },
			{ Sound = "Glint", Level = 0.8 },
			{ Sound = "Deep", Level = 1 },
		},
	},
	-- Céleste : celui de l'Éthéré, tout à pleine force, l'élan du Warp à la place de l'éclosion (Bloom)
	reveal_Celestial = {
		Layers = {
			{ Sound = "Triumph", Level = 1 },
			{ Sound = "Orchestra", Level = 1 },
			{ Sound = "Braam", Level = 1 },
			{ Sound = "Taiko", Level = 1 },
			{ Sound = "Warp", Level = 1 },
			{ Sound = "Shimmer", Level = 1 },
			{ Sound = "Glint", Level = 1 },
			{ Sound = "Deep", Level = 1 },
		},
	},
	-- Divin : celui du Céleste, un gong de temple à la place des tambours, et une cloche grave qui lui répond
	reveal_Divine = {
		Layers = {
			{ Sound = "Triumph", Level = 1 },
			{ Sound = "Orchestra", Level = 1 },
			{ Sound = "Braam", Level = 1 },
			{ Sound = "Gong", Level = 1 },
			{ Sound = "Warp", Level = 1 },
			{ Sound = "Shimmer", Level = 1 },
			{ Sound = "Deep", Level = 1 },
			{ Sound = "Bell", Level = 0.9, Speed = 0.7, At = 0.35, Bus = "Space" },
		},
	},
	-- Omega : celui du Divin, mais la terre tremble, la cloche descend plus bas et le tonnerre lui répond. Mesuré en
	-- jeu : aussi fort que le Divin au départ, plus fort ensuite
	reveal_Omega = {
		Layers = {
			{ Sound = "Triumph", Level = 1 },
			{ Sound = "Orchestra", Level = 1 },
			{ Sound = "Braam", Level = 1 },
			{ Sound = "Gong", Level = 1 },
			{ Sound = "Shimmer", Level = 1 },
			{ Sound = "Quake", Level = 1, Speed = 0.8 },
			{ Sound = "Bell", Level = 1, Speed = 0.5, At = 0.35, Bus = "Space" },
			{ Sound = "Thunder3", Level = 1, At = 0.35, Bus = "Space" },
		},
	},
	-- Cosmique : celui de l'Omega, mais le ciel s'ouvre au lieu de trembler : un souffle d'espace très grave sous le
	-- gong, puis la cloche et une gerbe de magie qui résonnent au loin
	reveal_Cosmic = {
		Layers = {
			{ Sound = "Triumph", Level = 1 },
			{ Sound = "Orchestra", Level = 1 },
			{ Sound = "Gong", Level = 1, Speed = 0.8 },
			{ Sound = "Shimmer", Level = 1 },
			{ Sound = "Warp", Level = 1, Speed = 0.6 },
			{ Sound = "Drone", Level = 0.9, Speed = 0.7 },
			{ Sound = "Bell", Level = 1, Speed = 0.5, At = 0.35, Bus = "Space" },
			{ Sound = "SpellBurst", Level = 0.9, Speed = 0.8, At = 0.35, Bus = "Space" },
		},
	},
	-- Suprême : le plus fort du jeu. Celui de l'Omega et celui du Cosmique ensemble : la terre tremble sous un gong
	-- plus grave, puis la cloche la plus basse et le tonnerre répondent au loin
	reveal_Supreme = {
		Layers = {
			{ Sound = "Triumph", Level = 1 },
			{ Sound = "Orchestra", Level = 1 },
			{ Sound = "Braam", Level = 1 },
			{ Sound = "Gong", Level = 1, Speed = 0.7 },
			{ Sound = "Shimmer", Level = 1 },
			{ Sound = "Quake", Level = 1, Speed = 0.7 },
			{ Sound = "Bell", Level = 1, Speed = 0.42, At = 0.35, Bus = "Space" },
			{ Sound = "Thunder3", Level = 1, At = 0.35, Bus = "Space" },
		},
	},
	-- Météo : la fanfare, portée par le vent de la tempête ; un éclat de glace, puis le tonnerre au loin
	reveal_Weather = {
		Layers = {
			{ Sound = "Triumph", Level = 1 },
			{ Sound = "Orchestra", Level = 1 },
			{ Sound = "Braam", Level = 0.9 },
			{ Sound = "Taiko", Level = 1 },
			{ Sound = "Shimmer", Level = 0.9 },
			{ Sound = "Howl", Level = 0.7, For = 2.5, Fade = 1 },
			{ Sound = "IceBits", Level = 0.8, At = 0.12, Bus = "Space" },
			{ Sound = "Thunder3", Level = 0.9, At = 0.35, Bus = "Space" },
		},
	},
	-- Mystère : la fanfare arrive hachée par les parasites, puis une cloche très grave, comme un disque ralenti
	reveal_Mystery = {
		Layers = {
			{ Sound = "Static2", Level = 0.5 },
			{ Sound = "Triumph", Level = 1, At = 0.1 },
			{ Sound = "Orchestra", Level = 1, Speed = 0.94, At = 0.1 },
			{ Sound = "Braam", Level = 1 },
			{ Sound = "Warp", Level = 0.9, Speed = 0.7 },
			{ Sound = "Static1", Level = 0.4, Speed = 0.8, At = 0.5 },
			{ Sound = "Bell", Level = 0.9, Speed = 0.5, At = 0.35, Bus = "Space" },
		},
	},
	-- Exclusif (bêtes-lames) : la fanfare, une lame qu'on dégaine, puis deux coups de marteau sur l'enclume
	reveal_Exclusive = {
		Layers = {
			{ Sound = "Triumph", Level = 1 },
			{ Sound = "Orchestra", Level = 1 },
			{ Sound = "Braam", Level = 0.9 },
			{ Sound = "Unsheath", Level = 0.9 },
			{ Sound = "Clang", Level = 0.8, At = 0.16, Bus = "Space" },
			{ Sound = "Clang", Level = 0.9, Speed = 0.75, At = 0.42, Bus = "Space" },
			{ Sound = "Shimmer", Level = 0.8 },
		},
	},
	-- Animaux mystère : quelque chose bugue dans le couloir (MysteryController) ; l'œuf ou l'animal saute (Outcome)
	mystery_guest = {
		Layers = {
			{ Sound = "Static3", Level = 0.5 },
			{ Sound = "Warp", Level = 0.5, Speed = 0.7 },
			{ Sound = "Bell", Level = 0.5, Speed = 0.6, At = 0.4, Bus = "Space" },
		},
	},
	mystery_glitch = {
		Layers = {
			{ Sound = "Static1", Others = { "Static2", "Static3" }, Level = 0.35, Vary = 0.15, For = 0.45, Fade = 0.1 },
		},
	},
	-- Événements météo (WeatherController) : le ciel change, le vent de fond, un météore au sol, l'animal annoncé
	weather_snow = {
		Layers = {
			{ Sound = "Howl", Level = 0.6, Speed = 0.85, For = 3, Fade = 1.2 },
			{ Sound = "Shimmer", Level = 0.8, At = 0.28, Bus = "Space" },
			{ Sound = "IceBits", Level = 0.6, At = 0.35, Bus = "Space" },
			{ Sound = "Bell", Level = 0.6, At = 0.3, Speed = 1.2, Bus = "Space" },
			{ Sound = "Sine", Level = 0.4, At = 0.28, Speed = 0.8 },
		},
	},
	weather_snow_wind = { Loop = true, Layers = { { Sound = "Wind", Level = 0.12, Speed = 0.9, Bus = "Bed" } } },
	------------------------------------------------------------------------------------------------
	-- Cinématique du traîneau (Config/Sleigh) : un silence avant chaque grand moment
	sleigh_night = {
		Hush = 0.15,
		Layers = {
			{ Sound = "Warp", Level = 0.35, Speed = 0.7 },
			{ Sound = "Wind", Level = 0.3, Speed = 0.7, For = 2.6, Fade = 1, Bus = "Bed" },
			{ Sound = "SleighLong", Level = 0.3, At = 0.25, For = 2.6, Fade = 0.5, Bus = "Space" }, -- tout au loin
		},
	},
	sleigh_moon = {
		Layers = {
			{ Sound = "ChoirOpen", Level = 0.55, For = 1.8, Fade = 0.6, Bus = "Space" },
			{ Sound = "Shimmer", Level = 0.7, Speed = 0.8, Bus = "Space" },
			{ Sound = "Bell", Level = 0.5, Speed = 0.8, Bus = "Space" },
			{ Sound = "SleighLong", Level = 0.55, Skip = 3, For = 1.6, Fade = 0.3, Bus = "Space" },
		},
	},
	sleigh_gallop = {
		Layers = {
			{ Sound = "Sonic", Level = 0.5 },
			{ Sound = "SleighLong", Level = 0.8, For = 1, Fade = 0.2 },
			{ Sound = "Sleigh", Level = 0.8, At = 0.75, For = 1.1, Fade = 0.3 },
			{ Sound = "Howl", Level = 0.45, For = 1.7, Fade = 0.4 },
			{ Sound = "TaikoHit", Level = 0.5 },
			{ Sound = "TaikoHit", Level = 0.42, At = 0.37 },
			{ Sound = "TaikoHit", Level = 0.5, At = 0.74 },
			{ Sound = "TaikoHit", Level = 0.42, At = 1.11 },
		},
	},
	sleigh_lights = {
		Layers = {
			{ Sound = "Bell", Level = 0.4, Speed = 0.9, For = 0.5, Fade = 0.3, Bus = "Space" },
			{ Sound = "Bell", Level = 0.4, Speed = 1.01, At = 0.09, For = 0.5, Fade = 0.3, Bus = "Space" },
			{ Sound = "Bell", Level = 0.42, Speed = 1.13, At = 0.18, For = 0.5, Fade = 0.3, Bus = "Space" },
			{ Sound = "Bell", Level = 0.45, Speed = 1.2, At = 0.27, For = 0.5, Fade = 0.3, Bus = "Space" },
			{ Sound = "Bell", Level = 0.48, Speed = 1.35, At = 0.36, For = 0.6, Fade = 0.3, Bus = "Space" },
			{ Sound = "Bell", Level = 0.52, Speed = 1.51, At = 0.45, For = 1, Fade = 0.5, Bus = "Space" },
		},
	},
	sleigh_pass = {
		Layers = {
			{ Sound = "HeavyAir", Level = 0.9 },
			{ Sound = "Deep", Level = 0.8, At = 0.1 },
			{ Sound = "SnowHit", Level = 0.8, At = 0.12 },
			{ Sound = "Sleigh", Level = 0.9, Speed = 0.92, For = 0.7, Fade = 0.25 },
			{ Sound = "Shimmer", Level = 0.9, At = 0.1, Bus = "Space" },
		},
	},
	sleigh_silence = {
		Silence = true,
		Hush = 0.12,
		Layers = { { Sound = "Wind", Level = 0.08, Speed = 0.6, For = 1, Fade = 0.5, Bus = "Bed" } },
	},
	sleigh_gifts = {
		Layers = {
			{ Sound = "Bloom", Level = 0.5, Speed = 0.8 },
			{ Sound = "Pop", Level = 0.35, Speed = 0.8 },
			{ Sound = "Pop", Level = 0.35, Speed = 0.95, At = 0.08 },
			{ Sound = "Pop", Level = 0.35, Speed = 1.1, At = 0.16 },
			{ Sound = "Fall", Level = 0.4, Bus = "Space" },
		},
	},
	sleigh_glint = {
		Layers = { { Sound = "Glint", Level = 0.8 }, { Sound = "Bell", Level = 0.8, Speed = 1.5, Bus = "Space" } },
	},
	-- Cadeaux (GiftController) : il se pose dans le lobby, on le ramasse, son parachute est tranché, il éclate
	gift_land = {
		Layers = {
			{ Sound = "Thud", Level = 0.35, Speed = 1.3 },
			{ Sound = "Bell", Level = 0.4, Speed = 1.6, At = 0.04 },
		},
	},
	gift_pick = { Layers = { { Sound = "Pop", Level = 0.5 }, { Sound = "Glint", Level = 0.5, At = 0.03 } } },
	gift_cut = {
		Layers = {
			{ Sound = "Shing", Level = 0.7 },
			{ Sound = "Swish", Level = 0.8, At = 0.03 },
			{ Sound = "Fall", Level = 0.4, At = 0.08, For = 0.7 },
		},
	},
	-- Cadeau de sucres d'orge : tranché net ; ils rebondissent au sol ; chacun ramassé sonne une note plus haut
	-- (GiftController/Spill) ; le dernier fait tinter une cloche
	gift_slash = {
		Layers = {
			{ Sound = "Shing", Level = 0.8 },
			{ Sound = "Swish", Level = 0.6 },
			{ Sound = "Kick2", Level = 0.45, At = 0.02 },
			{ Sound = "Pop", Level = 0.7, Speed = 0.8, At = 0.06 },
			{ Sound = "Poof", Level = 0.6, At = 0.06 },
			{ Sound = "Shimmer", Level = 0.4, At = 0.1 },
		},
	},
	candy_drop = { Layers = { { Sound = "Tick", Level = 0.22, Speed = 1.2, Vary = 0.2 } } },
	candy_pick = {
		Layers = {
			{ Sound = "Pop", Level = 0.4, Speed = 1.1 },
			{ Sound = "SmallBell", Level = 0.5, For = 0.5, Fade = 0.3 },
			{ Sound = "Glint", Level = 0.3 },
		},
	},
	candy_bit = { Layers = { { Sound = "Pop", Level = 0.22, Speed = 1.5, Vary = 0.15 } } },
	candy_all = {
		Layers = {
			{ Sound = "Bell", Level = 0.75, Speed = 1.5, Bus = "Space" },
			{ Sound = "Win", Level = 0.5, At = 0.04 },
			{ Sound = "Shimmer", Level = 0.45 },
		},
	},
	gift_open = {
		Hush = 0.04,
		Layers = {
			{ Sound = "Pop", Level = 0.8, Speed = 0.8 },
			{ Sound = "Poof", Level = 0.7 },
			{ Sound = "Bell", Level = 0.8, Speed = 1.25, Bus = "Space" },
			{ Sound = "Win", Level = 0.55, At = 0.06 },
			{ Sound = "Shimmer", Level = 0.6, At = 0.05 },
		},
	},
	sleigh_chutes = {
		Layers = {
			{ Sound = "Lunge", Level = 0.5 },
			{ Sound = "Lunge", Level = 0.45, Speed = 1.15, At = 0.05 },
			{ Sound = "Lunge", Level = 0.45, Speed = 0.9, At = 0.1 },
			{ Sound = "Kick2", Level = 0.4 },
		},
	},
	sleigh_away = {
		Layers = {
			{ Sound = "Sonic", Level = 0.7 },
			{ Sound = "Orchestra", Level = 0.5 },
			{ Sound = "Sleigh", Level = 0.8, Speed = 1.05, For = 1.6, Fade = 1, Bus = "Space" },
			{ Sound = "Win", Level = 0.5, At = 0.05 },
		},
	},
	-- « Ho ho ho ! » : quand on lui parle ; au loin dans le ciel, de temps en temps ; pendant la cinématique
	santa_talk = { Layers = { { Sound = "Hoho", Level = 0.9, Vary = 0.03 } } },
	santa_far = {
		Layers = {
			{ Sound = "HohoLong", Others = { "Hoho" }, Level = 0.6, Vary = 0.03, Bus = "Space" },
			{ Sound = "SleighLong", Level = 0.3, At = 0.4, For = 2.6, Fade = 1, Bus = "Space" },
		},
	},
	sleigh_hoho = { Layers = { { Sound = "Hoho", Level = 1, Bus = "Space", Through = true } } },
	sleigh_hoho_away = { Layers = { { Sound = "HohoLong", Level = 1, At = 0.15, Bus = "Space", Through = true } } },
	-- Machine du pôle Nord (CandyController/Show) : les sucres d'orge tombent, elle s'emballe, un silence, il jaillit
	machine_thaw = {
		Layers = {
			{ Sound = "Ice", Level = 0.6 },
			{ Sound = "IceBits", Level = 0.7, At = 0.5 },
			{ Sound = "Quake", Level = 0.3, At = 0.1 },
			{ Sound = "IceBits", Level = 0.7, Speed = 1.15, At = 1.5 },
			{ Sound = "Shimmer", Level = 0.6, At = 2.6 },
			{ Sound = "Bell", Level = 0.7, Speed = 1.1, At = 3, Bus = "Space" },
		},
	},
	machine_cane = { Layers = { { Sound = "Glint", Level = 0.4, Vary = 0.12 }, { Sound = "Tick", Level = 0.5 } } },
	machine_hop = { Layers = { { Sound = "Pop", Level = 0.45, Speed = 1.1 } } },
	machine_start = {
		Layers = {
			{ Sound = "Gear", Level = 0.8 },
			{ Sound = "Bang", Level = 0.35, Speed = 0.8 },
			{ Sound = "Drone", Level = 0.25, At = 0.05, For = 2.1, Fade = 0.1 },
		},
	},
	machine_beat = {
		Layers = {
			{ Sound = "Kick2", Level = 0.6 },
			{ Sound = "Clang", Level = 0.14, Vary = 0.06 },
			{ Sound = "Gear", Level = 0.5 },
		},
	},
	machine_hush = {
		Silence = true,
		Hush = 0.1,
		Layers = { { Sound = "Tick", Level = 0.4, At = 0.1 } },
	},
	machine_burst = {
		Hush = 0.03,
		Layers = {
			{ Sound = "Deep", Level = 0.7 },
			{ Sound = "Pop", Level = 0.9, Speed = 0.7 },
			{ Sound = "Poof", Level = 0.9 },
			{ Sound = "Bell", Level = 0.9, Speed = 1.25, Bus = "Space" },
			{ Sound = "Shimmer", Level = 0.7, At = 0.05 },
			{ Sound = "Sleigh", Level = 0.6, At = 0.05, For = 1.4, Fade = 0.6 },
		},
	},
	machine_land = {
		Layers = {
			{ Sound = "Thud", Level = 0.6 },
			{ Sound = "BigWin", Level = 0.6, At = 0.04 },
		},
	},
	-- Bœuf-carillon (Config/AnimalSounds) : très bas, il vit dans la base des joueurs
	ox_jingle = { Layers = { { Sound = "Sleigh", Level = 0.06, Skip = 0.4, Vary = 0.05, For = 0.5, Fade = 0.3 } } },
	ox_bell = { Layers = { { Sound = "SmallBell", Level = 0.2, Vary = 0.02, For = 1.2, Fade = 0.8 } } },
	ox_peal = {
		Layers = {
			{ Sound = "SmallBell", Level = 0.3, Speed = 0.8 },
			{ Sound = "SmallBell", Level = 0.23, Speed = 1, At = 0.16 },
			{ Sound = "SmallBell", Level = 0.2, Speed = 1.2, At = 0.34 },
		},
	},
	weather_meteors = {
		Layers = {
			{ Sound = "FireRoar", Level = 0.5, For = 2.4, Fade = 1 },
			{ Sound = "Distant", Level = 0.9, At = 0.28, Bus = "Space" },
			{ Sound = "Quake", Level = 0.5, At = 0.3 },
			{ Sound = "Braam", Level = 0.45, At = 0.28, Speed = 0.9 },
		},
	},
	weather_meteors_wind = { Loop = true, Layers = { { Sound = "Wind", Level = 0.08, Speed = 0.65, Bus = "Bed" } } },
	weather_meteor_hit = {
		Layers = {
			{ Sound = "Distant", Level = 0.32, Speed = 1.2, Vary = 0.12, For = 1.4, Fade = 0.6 },
			{ Sound = "Rubble", Level = 0.3, At = 0.04, Vary = 0.1 },
		},
	},
	weather_guest = { Layers = { { Sound = "Glint", Level = 0.6 }, { Sound = "Win", Level = 0.5 } } },
	weather_guest_rare = {
		Layers = {
			{ Sound = "BigWin", Level = 0.6 },
			{ Sound = "Shimmer", Level = 0.7 },
			{ Sound = "Gong", Level = 0.4, Speed = 1.1, Bus = "Space" },
		},
	},
	------------------------------------------------------------------------------------------------
	-- Entraînement : la lame tranche le mannequin, par-dessus le souffle (slash_light) et la matière
	-- (dummy_hit_…). Les coups s'enchaînent : quatre versions tournent, et l'acier reste court

	train_slash = {
		Layers = {
			{ Sound = "Glint", Others = { "Swipe", "Swipe3", "Swipe2" }, Level = 0.6, Vary = 0.06 },
			{ Sound = "Shing", Level = 0.3, Speed = 1.15, Vary = 0.06, For = 0.35, Fade = 0.25 },
		},
	},
	-- Barre de Range : un quart de fait (plus aigu à chaque fois), puis le biome atteint
	train_quarter = {
		Layers = {
			{ Sound = "SineShort", Level = 0.4, Speed = 1.3, For = 0.6, Fade = 0.4 },
			{ Sound = "Shimmer", Level = 0.35, Speed = 1.15, For = 0.9, Fade = 0.6 },
		},
	},
	train_biome = {
		Layers = {
			{ Sound = "Win", Level = 0.5 },
			{ Sound = "Shimmer", Level = 0.5 },
			{ Sound = "SineShort", Level = 0.5 },
		},
	},
	-- Coup lourd, à la fin d'une phrase : plus grave, et l'acier chante plus longtemps
	train_slash_heavy = {
		Layers = {
			{ Sound = "Glint", Others = { "Swipe3" }, Level = 0.75, Speed = 0.85, Vary = 0.05 },
			{ Sound = "Shing", Level = 0.55, Speed = 0.9, Vary = 0.05, For = 0.8, Fade = 0.5 },
		},
	},

	------------------------------------------------------------------------------------------------
	-- Coffres (ChestController) : il tombe, on cogne dessus, il s'ouvre, les lots sortent, l'œuf monte

	chest_fall = { Layers = { { Sound = "Doppler", Level = 0.45, Speed = 1.2 }, { Sound = "Airy", Level = 0.35 } } },
	chest_land = {
		Layers = {
			{ Sound = "Thud", Level = 0.9 },
			{ Sound = "Kick2", Level = 0.6, Speed = 0.85 },
			{ Sound = "WoodSnap", Level = 0.5, Speed = 0.8 },
			{ Sound = "Knock", Level = 0.5, Speed = 0.8, At = 0.16 }, -- le rebond
		},
	},
	chest_knock = {
		Layers = {
			{ Sound = "Knock", Level = 0.7 },
			{ Sound = "WoodSnap", Level = 0.45 },
			{ Sound = "Glint", Level = 0.35, At = 0.04 },
		},
	},
	chest_open = {
		Hush = 0.04,
		Layers = {
			{ Sound = "WoodBreak", Level = 0.5 },
			{ Sound = "Orchestra", Level = 0.7 },
			{ Sound = "SineShort", Level = 0.7 },
			{ Sound = "Win", Level = 0.6, At = 0.06 },
			{ Sound = "Shimmer", Level = 0.6, At = 0.05 },
			{ Sound = "Fall", Level = 0.5, At = 0.25, For = 1.6 },
		},
	},
	chest_reward = {
		Layers = { { Sound = "Glint", Level = 0.55 }, { Sound = "Tick", Level = 0.4 }, { Sound = "Pop", Level = 0.35 } },
	},
	chest_egg = {
		Layers = {
			{ Sound = "Spell", Level = 0.45 },
			{ Sound = "Shimmer", Level = 0.5, Speed = 0.85 },
			{ Sound = "Bloom", Level = 0.4 },
		},
	},

	catch_toast = { Layers = { { Sound = "Glint", Level = 0.4 }, { Sound = "Poof", Level = 0.4 } } },
	catch_lucky = { Layers = { { Sound = "Win", Level = 0.6 }, { Sound = "Shimmer", Level = 0.5 } } },
} :: { [string]: Cue }

-- L'event du Nouvel An a la sienne
for name, source in NewYearCues.Sources do
	SoundCues.Sources[name] = source
end
for name, cue in NewYearCues.List do
	SoundCues.List[name] = cue
end
for name, cue in NewYearCues.Attack do
	SoundCues.Attack[name] = cue
end

for name, cue in SoundCues.Attack do
	cue.Attack = true
	SoundCues.List[name] = cue
end
for name, cue in after do
	SoundCues.List[name] = cue
end

return SoundCues
