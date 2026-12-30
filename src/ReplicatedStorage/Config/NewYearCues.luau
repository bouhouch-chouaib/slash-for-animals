--!strict
-- Partition sonore du Nouvel An (doc 14 §13) : le combat du titan, ses deux cinématiques, la fin, le portail, les feux
-- d'artifice et l'épée Bouquet Final. Même écriture que Config/SoundCues, qui la reprend telle quelle.
-- Trois familles : la MACHINE (vérins, moteurs, tôle), l'HORLOGE (tic-tac, remontoir, cloches) et la FÊTE (fusées,
-- crépitements, foule, langues de belle-mère). Tout vient de la banque gratuite de Roblox (Pro Sound Effects, APM) ; force
-- et attaque mesurées dans Studio (AudioPlayer:GetWaveformAsync).

local NewYearCues = {}

-- `Season` : chargé seulement pendant cette saison (ou à la première écoute)
NewYearCues.Sources = {
	-- Feux d'artifice : l'épée s'en sert toute l'année
	Whistler = { Id = 9114447096, Peak = -18, From = 0.33 }, -- la fusée qui siffle
	Whistler2 = { Id = 9114447104, Peak = -22, From = 0.29 },
	Mortar = { Id = 9114361763, Peak = -5, From = 1.33, For = 1.1 }, -- l'éclat, sec et énorme
	Mortar2 = { Id = 9114361755, Peak = -5, From = 1.52, For = 1.1 },
	FarBoom = { Id = 9114361853, Peak = -19, For = 1.4 }, -- le même, loin
	FarBoom2 = { Id = 9114362396, Peak = -19, For = 1.2 },
	Pinwheel = { Id = 9114447505, Peak = -17, From = 0.67 }, -- moulinet d'étincelles
	Pinwheel2 = { Id = 9114447277, Peak = -25, From = 0.42 },
	Crackle = { Id = 9125423738, Peak = -11, From = 0.24 }, -- pluie de petits éclats
	Crackle2 = { Id = 9125423671, Peak = -11, From = 0.36 },
	Crowd = { Id = 9120974515, Peak = -15, From = 0.44, For = 3.6 }, -- « Ouaaais ! »
	Blower = { Id = 9117241274, Peak = -21, From = 0.03 }, -- langues de belle-mère
	Blower2 = { Id = 9117241455, Peak = -18, From = 0.28 },
	Blower3 = { Id = 9117240781, Peak = -19, From = 0.44 },

	-- La machine
	GiantMotor = { Id = 9114583242, Peak = -15, From = 0.37, Season = "NewYear" },
	MotorStart = { Id = 9114583503, Peak = -12, From = 0.11, Season = "NewYear" },
	MotorDie = { Id = 9117873165, Peak = -17, From = 0.72, Season = "NewYear" },
	ServoStop = { Id = 9125925576, Peak = -12, From = 0.08, Season = "NewYear" },
	ServoStop2 = { Id = 9125925575, Peak = -10, From = 0.08, Season = "NewYear" },
	Hydraulic = { Id = 9114854551, Peak = -8, From = 0.16, Season = "NewYear" },
	Steam = { Id = 9119623101, Peak = -10, From = 0.04, Season = "NewYear" },
	Steam2 = { Id = 9119622670, Peak = -10, From = 0.06, Season = "NewYear" },
	BigFoot = { Id = 9116477734, Peak = -8, From = 0.12, Season = "NewYear" },
	MetalCrash = { Id = 9118269317, Peak = -5, From = 0.04, For = 1.7, Season = "NewYear" },
	Hull = { Id = 9116892199, Peak = -15, From = 0.32, For = 3, Season = "NewYear" }, -- coque de navire
	Screech = { Id = 9116824990, Peak = -17, From = 0.77, Season = "NewYear" },
	Scream = { Id = 9118307005, Peak = -4, From = 0.22, Season = "NewYear" }, -- le rugissement
	Scream2 = { Id = 9118308291, Peak = -4, From = 0.8, Season = "NewYear" },
	Plate = { Id = 9118296268, Peak = -5, From = 0.08, Season = "NewYear" }, -- un coup sur sa tôle
	Plate2 = { Id = 9118296809, Peak = -6, From = 0.04, Season = "NewYear" },
	Charger = { Id = 9117297453, Peak = -18, Land = 1.62, Season = "NewYear" }, -- le rayon se charge
	Turbine = { Id = 9125772427, Peak = -12, Land = 4.6, Season = "NewYear" },
	Cannon = { Id = 9116233551, Peak = -12, From = 0.58, Season = "NewYear" },
	Zap = { Id = 9116274992, Peak = -12, From = 0.12, Season = "NewYear" },
	Zap2 = { Id = 9116272374, Peak = -12, From = 0.11, Season = "NewYear" },
	Zap3 = { Id = 9116277527, Peak = -9, From = 0.1, Season = "NewYear" },
	Tesla = { Id = 9119992534, Peak = -18, From = 0.07, Season = "NewYear" },

	-- L'horloge
	Clock = { Id = 1835331450, Peak = -25, From = 0.12, Season = "NewYear" }, -- un tic par seconde, à peu près
	Winder = { Id = 9118046160, Peak = -15, From = 0.14, Season = "NewYear" }, -- remontoir
	Church = { Id = 9113804175, Peak = -21, For = 3, Season = "NewYear" },
	DeepBell = { Id = 9126005605, Peak = -24, From = 0.24, For = 6, Season = "NewYear" }, -- la cloche du titan

	-- Petites choses
	Zoom = { Id = 9125647922, Peak = -15, From = 0.16, Season = "NewYear" },
	Suck = { Id = 9120767439, Peak = -14, Land = 2.92, Season = "NewYear" },
	Boink = { Id = 9116421639, Peak = -10, Season = "NewYear" },
	Comic = { Id = 9113854388, Peak = -17, Season = "NewYear" },
	Glow = { Id = 9116395089, Peak = -33, Season = "NewYear" },
	Glow2 = { Id = 9116395085, Peak = -34, Season = "NewYear" },
	Shatter = { Id = 9114590265, Peak = -15, From = 0.52, For = 2, Season = "NewYear" },
} :: { [string]: any }

NewYearCues.List = {
	------------------------------------------------------------------------------------------------
	-- L'arène

	-- Le fond : le vent d'orage, et son horloge qui tourne
	boss_ambience = {
		Loop = true,
		Layers = {
			{ Sound = "Wind", Level = 0.2, Speed = 0.8, Bus = "Bed", Through = true },
			{ Sound = "Clock", Level = 0.16, Bus = "Bed", Through = true },
		},
	},
	-- La foudre au loin : on la voit, puis on l'entend
	boss_thunder = {
		Layers = {
			{
				Sound = "Thunder",
				Others = { "Thunder2", "Thunder3" },
				Level = 0.24,
				Speed = 0.72,
				Vary = 0.1,
				At = 0.7,
				Bus = "Bed",
			},
		},
	},
	-- 3, 2, 1 : un coup de cloche sur un tambour
	boss_count = {
		Layers = {
			{ Sound = "Taiko", Level = 0.75, For = 0.8 },
			{ Sound = "Church", Level = 0.4, For = 0.8 },
			{ Sound = "Winder", Level = 0.25, For = 0.3 },
		},
	},
	boss_begin = {
		Hush = 0.04,
		Layers = {
			{ Sound = "Orchestra", Level = 0.8 },
			{ Sound = "Braam", Level = 0.7 },
			{ Sound = "Taiko", Level = 0.8 },
			{ Sound = "Church", Level = 0.6, Bus = "Space" },
			{ Sound = "SineShort", Level = 0.8 },
		},
	},
	boss_wave = {
		Layers = {
			{ Sound = "TaikoHit", Level = 0.8 },
			{ Sound = "Braam", Level = 0.45, Speed = 1.15, For = 1.1 },
			{ Sound = "Winder", Level = 0.35, For = 0.6 },
		},
	},

	------------------------------------------------------------------------------------------------
	-- Le joueur. Un coup toutes les demi-secondes : court, varié, jamais lourd

	boss_swing = {
		Layers = {
			{ Sound = "Swish", Others = { "Airy", "Whip" }, Level = 0.34, Speed = 1.05, Vary = 0.08 },
		},
	},
	boss_hit = {
		Layers = {
			{ Sound = "Plate2", Others = { "Plate" }, Level = 0.42, Speed = 1.1, Vary = 0.1, For = 0.32 },
			{ Sound = "Clang", Level = 0.24, Speed = 1.15, Vary = 0.12, For = 0.35 },
			{ Sound = "Thud", Level = 0.42, Vary = 0.08 },
			{ Sound = "Arc", Level = 0.12, Speed = 1.3, Vary = 0.15, For = 0.16 },
		},
	},
	-- Sur son cœur à nu : la même chose, et il sonne comme une cloche
	boss_hit_hot = {
		Layers = {
			{ Sound = "Bang", Level = 0.42, Speed = 1.2, Vary = 0.06, For = 0.4 },
			{ Sound = "Kick2", Level = 0.6 },
			{ Sound = "Church", Level = 0.34, Speed = 1.5, Vary = 0.04, For = 0.7 },
			{ Sound = "Steam", Level = 0.2, Speed = 1.2, At = 0.04, For = 0.3 },
		},
	},
	boss_roll = {
		Layers = {
			{ Sound = "Lunge", Level = 0.42, Speed = 1.25, Vary = 0.06 },
			{ Sound = "Airy", Level = 0.34, Speed = 0.95, At = 0.04 },
		},
	},
	-- Esquivé de justesse : le temps chante
	boss_dodge = {
		Layers = {
			{ Sound = "Zoom", Level = 0.46, Speed = 1.25, For = 0.4 },
			{ Sound = "Glint", Level = 0.7, Speed = 1.25, Bus = "Space" },
			{ Sound = "SmallBell", Level = 0.62, Speed = 1.7, At = 0.05, For = 0.9 },
		},
	},
	boss_touched = {
		Layers = {
			{ Sound = "Zap3", Level = 0.55, For = 0.6, Fade = 0.3 },
			{ Sound = "Thud", Level = 0.85 },
			{ Sound = "Pressure", Level = 0.55 },
			{ Sound = "Kick", Level = 0.75 },
			{ Sound = "SineShort", Level = 0.5 },
		},
	},

	------------------------------------------------------------------------------------------------
	-- Ses attaques : l'annonce monte et s'arrête net sur le coup (`lead`), puis le coup. La musique continue

	-- L'épée se lève au-dessus du milieu, frappe, et l'onde court sur le sol
	boss_shock = {
		Flow = true,
		Layers = {
			{ Sound = "Hydraulic", Level = 0.5, Speed = 0.8 },
			{ Sound = "RiseLow", Level = 0.42 },
			{ Sound = "Suck", Level = 0.4 },
			{ Sound = "HeavyAir", Level = 0.5, At = 0.5, Speed = 0.85 },
		},
	},
	boss_shock_go = {
		Layers = {
			{ Sound = "Deep", Level = 0.95 },
			{ Sound = "MetalCrash", Level = 0.6, Speed = 0.85 },
			{ Sound = "Bang", Level = 0.7, Speed = 0.72 },
			{ Sound = "Sine", Level = 0.85 },
			{ Sound = "Rubble", Level = 0.5, At = 0.05 },
			{ Sound = "Warp", Level = 0.6, At = 0.1 },
			{ Sound = "Tesla", Level = 0.32, At = 0.12, For = 1.3, Fade = 0.7 },
		},
	},
	boss_bolts = {
		Flow = true,
		Layers = {
			{ Sound = "Tesla", Level = 0.4, Speed = 1.1, For = 1.2, Fade = 0.08 },
			{ Sound = "RiseGritty", Level = 0.3, Speed = 1.2 },
			{ Sound = "ServoStop", Level = 0.3 },
		},
	},
	boss_bolts_go = {
		Layers = {
			{ Sound = "Zap3", Level = 0.8, For = 0.8, Fade = 0.4 },
			{ Sound = "Zap2", Level = 0.4, Speed = 1.15, At = 0.07, For = 0.6, Fade = 0.3 },
			{ Sound = "Snare", Level = 0.75 },
			{ Sound = "Thud", Level = 0.95 },
			{ Sound = "Thunder2", Level = 0.5, At = 0.05, For = 1.7, Fade = 0.9 },
			{ Sound = "SineShort", Level = 0.7 },
		},
	},
	-- Le rayon : la turbine s'emballe, puis il tire pendant 1,7 s
	boss_beam = {
		Layers = {
			{ Sound = "Charger", Level = 0.55 },
			{ Sound = "Turbine", Level = 0.55 },
			{ Sound = "RiseStutter", Level = 0.35 },
			{ Sound = "MotorStart", Level = 0.4, For = 0.9, Fade = 0.1 },
		},
	},
	boss_beam_go = {
		Hush = 0.03,
		Layers = {
			{ Sound = "Cannon", Level = 0.8, For = 1, Fade = 0.5 },
			{ Sound = "Warp", Level = 0.8 },
			{ Sound = "Sine", Level = 0.8 },
			{ Sound = "Zap", Level = 0.5, For = 1.75, Fade = 0.2 },
			{ Sound = "Drone", Level = 0.7, For = 1.75, Fade = 0.2 },
			{ Sound = "FireRoar", Level = 0.55, For = 1.75, Fade = 0.3 },
			{ Sound = "ServoStop2", Level = 0.4, At = 1.7 },
			{ Sound = "Steam2", Level = 0.45, At = 1.85 },
		},
	},
	-- La main quitte l'arène, reste en l'air, s'abat
	boss_claw = {
		Flow = true,
		Layers = {
			{ Sound = "Hydraulic", Level = 0.55, Speed = 0.72 },
			{ Sound = "ServoStop2", Level = 0.32, At = 0.1, Speed = 0.85 },
			{ Sound = "RiseLow", Level = 0.4 },
			{ Sound = "HeavyAir", Level = 0.6, At = 0.82, Speed = 0.8 },
		},
	},
	boss_claw_go = {
		Layers = {
			{ Sound = "MetalCrash", Level = 0.8 },
			{ Sound = "BigFoot", Level = 1 },
			{ Sound = "Deep", Level = 0.85 },
			{ Sound = "Rubble", Level = 0.55, At = 0.04 },
			{ Sound = "Hull", Level = 0.35, Speed = 0.8, At = 0.1 },
			{ Sound = "Steam", Level = 0.35, At = 0.45 },
		},
	},
	boss_sword = {
		Flow = true,
		Layers = {
			{ Sound = "Unsheath", Level = 0.6, Speed = 0.7 },
			{ Sound = "RiseMetal", Level = 0.42 },
			{ Sound = "Hydraulic", Level = 0.35, Speed = 0.9 },
			{ Sound = "HeavyAir", Level = 0.6, At = 0.82, Speed = 0.9 },
		},
	},
	boss_sword_go = {
		Layers = {
			{ Sound = "Bang", Level = 0.85, Speed = 0.78 },
			{ Sound = "Slam", Level = 0.85 },
			{ Sound = "Ring", Level = 0.5, Speed = 0.62, For = 1.6, Bus = "Space" },
			{ Sound = "Rock", Level = 0.7 },
			{ Sound = "Sine", Level = 0.7 },
			{ Sound = "Rubble", Level = 0.45, At = 0.05 },
		},
	},
	-- Il surchauffe : le moteur s'étouffe, la vapeur sort de partout…
	boss_hot = {
		Hush = 0.05,
		Layers = {
			{ Sound = "MotorDie", Level = 0.7, Speed = 0.8 },
			{ Sound = "Screech", Level = 0.4, Speed = 0.8, For = 1.2, Fade = 0.6 },
			{ Sound = "Steam", Level = 0.6 },
			{ Sound = "Steam2", Level = 0.5, At = 0.22 },
			{ Sound = "Church", Level = 0.5, Speed = 0.6, Bus = "Space" },
		},
	},
	-- … et il tombe à genoux, une demi-seconde plus tard
	boss_fall = {
		Layers = {
			{ Sound = "MetalCrash", Level = 0.95, At = 0.52, Speed = 0.8 },
			{ Sound = "BigFoot", Level = 1, At = 0.52 },
			{ Sound = "Deep", Level = 0.9, At = 0.53 },
			{ Sound = "Hull", Level = 0.5, At = 0.6, Speed = 0.7 },
			{ Sound = "Steam", Level = 0.4, At = 1.1, Speed = 0.9 },
			{ Sound = "Steam2", Level = 0.32, At = 2 },
			{ Sound = "Steam", Level = 0.28, At = 2.9, Speed = 1.1 },
		},
	},
	-- Son horloge repart : il se relève
	boss_restart = {
		Layers = {
			{ Sound = "Winder", Level = 0.5, Speed = 1.2, For = 0.7 },
			{ Sound = "MotorStart", Level = 0.6 },
			{ Sound = "Hydraulic", Level = 0.45, Speed = 0.75, At = 0.15 },
			{ Sound = "Braam", Level = 0.35, Speed = 0.8, At = 0.2 },
		},
	},

	------------------------------------------------------------------------------------------------
	-- Les animaux remontés à la clé

	boss_mob_land = {
		Layers = {
			{ Sound = "Zap2", Level = 0.55, For = 0.6, Fade = 0.3, Vary = 0.08 },
			{ Sound = "Snare", Level = 0.4, Speed = 1.15 },
			{ Sound = "Thud", Level = 0.65 },
			{ Sound = "Winder", Level = 0.25, At = 0.2, For = 0.5 },
		},
	},
	boss_mob_hit = {
		Layers = {
			{ Sound = "Plate2", Level = 0.26, Speed = 1.35, Vary = 0.1, For = 0.22 },
			{ Sound = "Thud", Level = 0.5, Vary = 0.08 },
			{ Sound = "Pop", Level = 0.22, Speed = 0.8, Vary = 0.1 },
		},
	},
	boss_mob_charge = {
		Flow = true,
		Layers = {
			{ Sound = "Winder", Level = 0.6, Speed = 1.25, For = 0.8 },
			{ Sound = "Gear", Level = 0.45, Speed = 1.2, For = 0.6 },
		},
	},
	boss_mob_dash = {
		Layers = { { Sound = "Lunge", Level = 0.5, Speed = 1.1 }, { Sound = "Zoom", Level = 0.3, For = 0.5 } },
	},
	boss_mob_brace = {
		Flow = true,
		Layers = {
			{ Sound = "Winder", Level = 0.45, Speed = 0.8, For = 1 },
			{ Sound = "Hydraulic", Level = 0.3, Speed = 1.1 },
		},
	},
	boss_mob_ram = {
		Layers = {
			{ Sound = "BigFoot", Level = 0.8, Speed = 1.15 },
			{ Sound = "Plate", Level = 0.5, For = 0.6 },
			{ Sound = "HeavyAir", Level = 0.5 },
			{ Sound = "Rubble", Level = 0.3 },
		},
	},
	-- Libre : le ressort saute, et il redevient lui-même
	boss_freed = {
		Layers = {
			{ Sound = "Boink", Level = 0.32, Speed = 1.15, Vary = 0.06 },
			{ Sound = "Pop", Level = 0.5 },
			{ Sound = "Glow2", Level = 0.24 },
			{ Sound = "SmallBell", Level = 0.42, Speed = 1.5, At = 0.08 },
			{ Sound = "Crackle", Level = 0.22, Speed = 1.3, At = 0.05, For = 0.5 },
		},
	},

	------------------------------------------------------------------------------------------------
	-- L'issue

	boss_won = {
		Layers = {
			{ Sound = "BigWin", Level = 0.7 },
			{ Sound = "Crowd", Level = 0.7, At = 0.1 },
			{ Sound = "Mortar", Level = 0.45, At = 0.05 },
			{ Sound = "Crackle", Level = 0.4, At = 0.35 },
			{ Sound = "Blower", Level = 0.35, At = 0.5 },
		},
	},
	boss_score = {
		Layers = { { Sound = "Tick", Level = 0.35 }, { Sound = "SmallBell", Level = 0.21, Speed = 1.5, For = 0.5 } },
	},
	boss_egg = {
		Layers = {
			{ Sound = "Pop", Level = 0.7 },
			{ Sound = "BigWin", Level = 0.6, At = 0.04 },
			{ Sound = "Shimmer", Level = 0.5 },
			{ Sound = "Blower2", Level = 0.35, At = 0.3 },
			{ Sound = "Crackle2", Level = 0.35, At = 0.12 },
		},
	},
	-- Minuit n'est pas venu : son horloge ralentit et s'éloigne
	boss_lost = {
		Layers = {
			{ Sound = "Braam", Level = 0.6, Speed = 0.75 },
			{ Sound = "MotorDie", Level = 0.6, Speed = 0.7, At = 0.1 },
			{ Sound = "DeepBell", Level = 0.5, Speed = 0.8, Bus = "Space" },
			{ Sound = "Clock", Level = 0.3, Speed = 0.7, At = 0.8, For = 3, Fade = 1.5 },
		},
	},

	------------------------------------------------------------------------------------------------
	-- Son arrivée (Config/BossScene.Clips.Arrive)

	-- Le professeur parle dans l'orage ; l'horloge tourne
	boss_scene_storm = {
		Layers = {
			{ Sound = "Wind", Level = 0.35, For = 2.3, Fade = 0.2 },
			{ Sound = "Thunder", Level = 0.6, Speed = 0.8 },
			{ Sound = "Clock", Level = 0.45, For = 2.2, Fade = 0.1 },
			{ Sound = "DeepBell", Level = 0.4, At = 0.15, For = 2.2, Fade = 0.6 },
		},
	},
	-- La foudre tombe dans l'arène, et quelque chose se réveille dessous
	boss_scene_strike = {
		Hush = 0.04,
		Layers = {
			{ Sound = "Zap3", Level = 0.9, For = 1, Fade = 0.6 },
			{ Sound = "Snare", Level = 0.95 },
			{ Sound = "Thunder2", Level = 0.8 },
			{ Sound = "Sine", Level = 0.8 },
			{ Sound = "GiantMotor", Level = 0.5, Speed = 0.7, At = 0.25, For = 3, Fade = 1 },
			{ Sound = "Quake", Level = 0.5, At = 0.2 },
		},
	},
	-- Sa main agrippe le bord
	boss_scene_grab = {
		Layers = {
			{ Sound = "MetalCrash", Level = 1, Speed = 0.8 },
			{ Sound = "BigFoot", Level = 1.1 },
			{ Sound = "Deep", Level = 1 },
			{ Sound = "Rock", Level = 0.7 },
			{ Sound = "Rubble", Level = 0.65, At = 0.05 },
			{ Sound = "Braam", Level = 0.75, Speed = 0.85, At = 0.05 },
			{ Sound = "Hull", Level = 0.5, Speed = 0.65, At = 0.3 },
		},
	},
	-- Le professeur saute dans sa machine…
	boss_scene_leap = {
		Layers = {
			{ Sound = "Lunge", Level = 0.55, Speed = 1.15 },
			{ Sound = "Zoom", Level = 0.4, Bus = "Space" },
			{ Sound = "Twirl", Level = 0.4, Speed = 1.2, At = 0.1, For = 0.8 },
		},
	},
	-- … la trappe claque, tout s'allume
	boss_scene_board = {
		Layers = {
			{ Sound = "Clang", Level = 0.7, Speed = 0.8 },
			{ Sound = "ServoStop2", Level = 0.6 },
			{ Sound = "Winder", Level = 0.5, At = 0.1, For = 0.75, Fade = 0.05 },
			{ Sound = "Turbine", Level = 0.6 },
			{ Sound = "RiseGritty", Level = 0.4 },
		},
	},
	boss_scene_roar = {
		Hush = 0.05,
		Layers = {
			{ Sound = "Scream", Level = 0.85, Speed = 0.62, Bus = "Space" },
			{ Sound = "Scream2", Level = 0.5, Speed = 0.5, At = 0.08 },
			{ Sound = "Braam", Level = 1 },
			{ Sound = "Deep", Level = 1 },
			{ Sound = "Hellion", Level = 0.6 },
			{ Sound = "Thunder3", Level = 0.7 },
			{ Sound = "Sine", Level = 0.95 },
		},
	},
	boss_scene_stomp = {
		Layers = {
			{ Sound = "BigFoot", Level = 1.1 },
			{ Sound = "MetalCrash", Level = 0.7, Speed = 0.9 },
			{ Sound = "Slam", Level = 0.85 },
			{ Sound = "Quake", Level = 0.5 },
			{ Sound = "Steam", Level = 0.4, At = 0.25 },
		},
	},

	-- Sa fin (Clips.Defeat) : tout se dérègle…
	boss_end_break = {
		Hush = 0.05,
		Layers = {
			{ Sound = "Bang", Level = 0.95, Speed = 0.8 },
			{ Sound = "MetalCrash", Level = 0.8 },
			{ Sound = "Scream2", Level = 0.5, Speed = 0.65, Bus = "Space" },
			{ Sound = "Zap", Level = 0.4, For = 2.5, Fade = 0.1 },
			{ Sound = "Winder", Level = 0.45, Speed = 1.4, At = 0.3, For = 2.2, Fade = 0.1 },
			{ Sound = "Steam2", Level = 0.4, At = 0.8 },
			{ Sound = "RiseSub", Level = 0.6 },
			{ Sound = "Turbine", Level = 0.5 },
		},
	},
	-- … l'aiguille passe à minuit : un clac, puis plus rien
	boss_end_midnight = {
		Hush = 0.02,
		Silence = true,
		Layers = {
			{ Sound = "Tick", Level = 0.5, Speed = 0.8 },
			{ Sound = "Knock", Level = 0.27, Speed = 1.2, For = 0.12 },
		},
	},
	boss_end_blast = {
		Hush = 0.02,
		Silence = true,
		Layers = {
			{ Sound = "Mortar", Level = 1.15, Speed = 0.8 },
			{ Sound = "Deep", Level = 1.1 },
			{ Sound = "Warp", Level = 1 },
			{ Sound = "Sine", Level = 1 },
			{ Sound = "Orchestra", Level = 0.9, Speed = 0.9 },
			{ Sound = "MetalCrash", Level = 0.8, At = 0.12, Speed = 0.8 },
			{ Sound = "Mortar2", Level = 0.8, At = 0.3 },
			{ Sound = "DeepBell", Level = 0.9, At = 0.1, Bus = "Space" },
		},
	},
	boss_end_sword = {
		Layers = {
			{ Sound = "Bang", Level = 1, Speed = 0.8 },
			{ Sound = "Ring", Level = 0.8, Speed = 0.7, Bus = "Space" },
			{ Sound = "Rock", Level = 0.8 },
			{ Sound = "Thud", Level = 1 },
			{ Sound = "Rubble", Level = 0.5, At = 0.05 },
		},
	},
	-- Le ciel de 2027
	boss_end_sky = {
		Layers = {
			{ Sound = "Whistler", Level = 0.35, Speed = 0.9, For = 0.5, Bend = 1.4 },
			{ Sound = "Mortar", Level = 0.6, At = 0.4 },
			{ Sound = "Crackle", Level = 0.6, At = 0.7 },
			{ Sound = "Mortar2", Level = 0.5, At = 0.95 },
			{ Sound = "Crackle2", Level = 0.5, At = 1.3 },
			{ Sound = "Pinwheel", Level = 0.4, At = 0.8, For = 2.2, Fade = 1 },
			{ Sound = "Triumph", Level = 0.5, At = 0.1 },
		},
	},

	------------------------------------------------------------------------------------------------
	-- La suite (Config/BossFinale), plan par plan

	-- 1. Le feu d'artifice derrière lui, aux heures de BossFinale.Sky.Bouquets
	finale_sky = {
		Layers = {
			{ Sound = "FarBoom", Level = 0.5, At = 0.1 },
			{ Sound = "FarBoom2", Level = 0.42, At = 0.35, Speed = 1.1 },
			{ Sound = "Crackle", Level = 0.12, At = 0.7, Speed = 0.9 },
			{ Sound = "FarBoom", Level = 0.45, At = 1.15, Speed = 0.9 },
			{ Sound = "FarBoom2", Level = 0.4, At = 1.9 },
			{ Sound = "Crackle2", Level = 0.12, At = 2.2 },
			{ Sound = "FarBoom", Level = 0.4, At = 2.7, Speed = 1.12 },
			{ Sound = "FarBoom2", Level = 0.4, At = 3.5, Speed = 0.92 },
		},
	},
	finale_wipe = {
		Layers = {
			{ Sound = "Swish", Level = 0.34, Speed = 0.9 },
			{ Sound = "Sharp", Level = 0.26, Speed = 1.5, At = 0.32 },
			{ Sound = "Glint", Level = 0.3, Speed = 1.3, At = 0.36 },
		},
	},
	finale_light = {
		Layers = { { Sound = "Shimmer", Level = 0.45 }, { Sound = "Glow", Level = 0.22 } },
	},

	-- 2. L'épée se dissout en étincelles ; un rayon s'ouvre ; l'œuf descend
	finale_melt = {
		Layers = {
			{ Sound = "Fall", Level = 0.6 },
			{ Sound = "Glow2", Level = 0.24, Speed = 0.9 },
			{ Sound = "Pinwheel2", Level = 0.25, For = 1.4, Fade = 0.7 },
		},
	},
	finale_ray = {
		Layers = {
			{ Sound = "ChoirOpen", Level = 0.6, For = 4, Fade = 1.6, Bus = "Space" },
			{ Sound = "Spell", Level = 0.45, Bus = "Space" },
			{ Sound = "HeavyAir", Level = 0.4, Speed = 0.8 },
			{ Sound = "SineShort", Level = 0.5 },
		},
	},
	finale_descend = {
		Layers = {
			{ Sound = "Bloom", Level = 0.4 },
			{ Sound = "Glow", Level = 0.22, At = 0.5 },
			{ Sound = "Shimmer", Level = 0.4, At = 1, Speed = 0.9 },
			{ Sound = "Glow2", Level = 0.22, At = 1.6 },
		},
	},

	-- 3. Il l'attrape, plie sous son poids, le serre contre lui ; le sol gronde
	finale_catch = {
		Layers = {
			{ Sound = "Thud", Level = 0.65 },
			{ Sound = "Pop", Level = 0.35, Speed = 0.8 },
			{ Sound = "Glow", Level = 0.24 },
			{ Sound = "Adventure", Level = 0.4, At = 0.1, For = 1.2, Fade = 0.5 },
		},
	},
	finale_hug = {
		Layers = {
			{ Sound = "SmallBell", Level = 0.35, Speed = 1.5 },
			{ Sound = "Glow2", Level = 0.22 },
			{ Sound = "Egg", Level = 0.25 },
		},
	},
	finale_rumble = {
		Layers = {
			{ Sound = "Quake", Level = 0.55, Speed = 0.7 },
			{ Sound = "RiseSub", Level = 0.6 },
			{ Sound = "Rubble", Level = 0.35, At = 0.3, Speed = 0.8 },
		},
	},

	-- 4. L'arène casse, tout s'envole au ralenti, puis tombe
	finale_crack = {
		Layers = {
			{ Sound = "RockCrack", Level = 0.35 },
			{ Sound = "Rock", Level = 0.6 },
			{ Sound = "WoodSnap", Level = 0.3, Speed = 0.7, At = 0.2 },
			{ Sound = "Rubble", Level = 0.4, At = 0.1 },
		},
	},
	finale_shatter = {
		Hush = 0.03,
		Layers = {
			{ Sound = "Deep", Level = 1.1 },
			{ Sound = "Mortar", Level = 0.8, Speed = 0.75 },
			{ Sound = "Quake", Level = 0.8 },
			{ Sound = "Rock", Level = 0.9, Speed = 0.85 },
			{ Sound = "Shatter", Level = 0.6, At = 0.05 },
			{ Sound = "Warp", Level = 0.7 },
			-- Le ralenti
			{ Sound = "Wind", Level = 0.35, Speed = 0.6, At = 0.5, For = 2.1, Fade = 0.5 },
			{ Sound = "ChoirOpen", Level = 0.3, At = 0.5, For = 2.1, Fade = 0.9, Bus = "Space" },
		},
	},
	finale_drop = {
		Layers = {
			{ Sound = "HeavyAir", Level = 0.6 },
			{ Sound = "Zoom", Level = 0.4, Speed = 0.7 },
			{ Sound = "Howl", Level = 0.5, At = 0.15, For = 1.6, Fade = 0.6 },
		},
	},

	-- 5. La chute
	finale_fall = {
		Layers = {
			{ Sound = "Howl", Level = 0.75, For = 3.9, Fade = 0.1 },
			{ Sound = "Wind", Level = 0.6, Speed = 1.25, For = 3.9, Fade = 0.1 },
			{ Sound = "Hero", Level = 0.6, At = 0.15 },
			{ Sound = "Airy", Level = 0.4, At = 0.9, Speed = 0.8 }, -- un nuage
			{ Sound = "Airy", Level = 0.4, At = 1.9, Speed = 0.9 },
		},
	},
	finale_reach = {
		Layers = {
			{ Sound = "RiseLow", Level = 0.5 },
			{ Sound = "Suck", Level = 0.45 },
			{ Sound = "Doppler", Level = 0.4 },
		},
	},

	-- 6. Le sol, et trente-six chandelles
	finale_crash = {
		Hush = 0.02,
		Layers = {
			{ Sound = "Deep", Level = 1.1 },
			{ Sound = "BigFoot", Level = 1 },
			{ Sound = "Thud", Level = 1.1 },
			{ Sound = "Rubble", Level = 0.7, At = 0.03 },
			{ Sound = "Rock", Level = 0.6 },
			{ Sound = "Poof", Level = 0.5, At = 0.1 },
			{ Sound = "Sine", Level = 0.8 },
		},
	},
	finale_dizzy = {
		Layers = {
			{ Sound = "SmallBell", Level = 0.54, Speed = 1.9 },
			{ Sound = "Comic", Level = 0.54, Speed = 1.15, At = 0.35 },
			{ Sound = "SmallBell", Level = 0.5, Speed = 1.65, At = 0.75 },
			{ Sound = "Comic", Level = 0.47, Speed = 1.35, At = 1.15 },
			{ Sound = "SmallBell", Level = 0.43, Speed = 1.9, At = 1.55 },
		},
	},
	finale_shake = {
		Layers = {
			{ Sound = "Swish", Level = 0.39, Speed = 1.1 },
			{ Sound = "Swish", Level = 0.39, Speed = 1.2, At = 0.17 },
			{ Sound = "Swish", Level = 0.34, Speed = 1.3, At = 0.33 },
		},
	},

	-- 7. Il se retourne : l'œuf géant
	finale_turn = {
		Layers = { { Sound = "Airy", Level = 0.42 }, { Sound = "HeavyAir", Level = 0.4, Speed = 0.8, At = 0.1 } },
	},
	finale_giant = {
		Layers = {
			{ Sound = "Orchestra", Level = 0.85 },
			{ Sound = "Braam", Level = 0.45, Speed = 1.1 },
			{ Sound = "ChoirOpen", Level = 0.6, For = 2, Fade = 0.7, Bus = "Space" },
			{ Sound = "Sine", Level = 0.7 },
			{ Sound = "Shimmer", Level = 0.5, At = 0.1 },
			{ Sound = "Church", Level = 0.5, Bus = "Space" },
		},
	},

	-- 8. Les trois coups, de plus en plus forts
	finale_swing = {
		Layers = { { Sound = "Slash", Level = 0.5, Vary = 0.05 }, { Sound = "Airy", Level = 0.35, Speed = 0.9 } },
	},
	finale_hit_1 = {
		Layers = {
			{ Sound = "Thud", Level = 0.8 },
			{ Sound = "Egg", Level = 0.6 },
			{ Sound = "Rock", Level = 0.4, Speed = 1.2 },
			{ Sound = "Church", Level = 0.35, Speed = 1.2, For = 1 },
		},
	},
	finale_hit_2 = {
		Layers = {
			{ Sound = "Thud", Level = 0.95 },
			{ Sound = "Kick2", Level = 0.7 },
			{ Sound = "Egg2", Level = 0.7 },
			{ Sound = "Shatter", Level = 0.35, Speed = 1.2 },
			{ Sound = "Church", Level = 0.42, Speed = 1.35, For = 1 },
		},
	},
	finale_hit_3 = {
		Layers = {
			{ Sound = "Deep", Level = 0.95 },
			{ Sound = "Thud", Level = 1 },
			{ Sound = "Egg3", Level = 0.8 },
			{ Sound = "Shatter", Level = 0.6 },
			{ Sound = "Church", Level = 0.5, Speed = 1.6, Bus = "Space" },
		},
	},

	-- 9. L'éclosion : il tremble, éclate, la roue tourne, choisit
	finale_tremble = {
		Layers = {
			{ Sound = "RiseStutter", Level = 0.5 },
			{ Sound = "RiseSub", Level = 0.6 },
			{ Sound = "RockCrack", Level = 0.35 },
			{ Sound = "Winder", Level = 0.35, Speed = 1.1, For = 1.4, Fade = 0.05 },
		},
	},
	finale_burst = {
		Hush = 0.03,
		Silence = true,
		Layers = {
			{ Sound = "Mortar", Level = 1.05 },
			{ Sound = "Deep", Level = 1 },
			{ Sound = "Orchestra", Level = 0.9 },
			{ Sound = "Shatter", Level = 0.8 },
			{ Sound = "Warp", Level = 0.7 },
			{ Sound = "Crackle", Level = 0.6, At = 0.25 },
			{ Sound = "Fall", Level = 0.5, At = 0.2 },
		},
	},
	finale_spin = {
		Layers = {
			{ Sound = "Zoom", Level = 0.4, Speed = 0.8 },
			{ Sound = "Twirl", Level = 0.4, For = 2, Fade = 1 },
			{ Sound = "Pinwheel", Level = 0.3, For = 3.4, Fade = 1.6 },
		},
	},
	finale_tick = { Layers = { { Sound = "Tick", Level = 0.31 }, { Sound = "Glint", Level = 0.12, Speed = 1.4 } } },
	finale_stop = {
		Hush = 0.06,
		Layers = {
			{ Sound = "Knock", Level = 0.8 },
			{ Sound = "SmallBell", Level = 0.6 },
			{ Sound = "Win", Level = 0.45, At = 0.05 },
			{ Sound = "Suck", Level = 0.5 },
		},
	},
	finale_reveal = {
		Hush = 0.03,
		Silence = true,
		Layers = {
			{ Sound = "Orchestra", Level = 1 },
			{ Sound = "BigWin", Level = 0.8 },
			{ Sound = "Mortar2", Level = 0.7 },
			{ Sound = "Sine", Level = 0.9 },
			{ Sound = "Shimmer", Level = 0.6, At = 0.05 },
			{ Sound = "Crackle2", Level = 0.6, At = 0.2 },
			{ Sound = "Crowd", Level = 0.6, At = 0.25 },
		},
	},
	finale_land = {
		Layers = { { Sound = "Thud", Level = 0.85 }, { Sound = "Poof", Level = 0.5 }, { Sound = "Boink", Level = 0.2 } },
	},
	-- Sa fiche, et la fête
	finale_name = {
		Layers = {
			{ Sound = "Winner", Level = 0.55 },
			{ Sound = "Blower2", Level = 0.4, At = 0.1 },
			{ Sound = "Blower3", Level = 0.35, At = 0.7 },
			{ Sound = "Mortar", Level = 0.35, At = 0.5 },
			{ Sound = "Crackle", Level = 0.35, At = 0.8 },
		},
	},

	------------------------------------------------------------------------------------------------
	-- Le portail

	-- Les dix dernières secondes : la hauteur monte à chaque coup
	portal_beat = {
		Reach = 60,
		Layers = {
			{ Sound = "Knock", Level = 0.45, Speed = 0.8 },
			{ Sound = "Church", Level = 0.38, Speed = 1.1, For = 0.8 },
			{ Sound = "Winder", Level = 0.19, For = 0.3 },
		},
	},
	portal_open = {
		Reach = 80,
		Layers = {
			{ Sound = "Church", Level = 0.9, Bus = "Space" },
			{ Sound = "MotorStart", Level = 0.5 },
			{ Sound = "Warp", Level = 0.7 },
			{ Sound = "SpellBurst", Level = 0.5, Bus = "Space" },
			{ Sound = "Winder", Level = 0.35, For = 1.2, Fade = 0.5 },
			{ Sound = "Shimmer", Level = 0.5, At = 0.25 },
			{ Sound = "Crowd", Level = 0.4, At = 0.4 },
		},
	},
	portal_close = {
		Reach = 60,
		Layers = {
			{ Sound = "MotorDie", Level = 0.6 },
			{ Sound = "Suck", Level = 0.4 },
			{ Sound = "Hull", Level = 0.4, At = 0.9 },
			{ Sound = "Church", Level = 0.5, Speed = 0.75, At = 0.95 },
		},
	},
	-- Les annonces, où que soit le joueur : jamais fortes
	portal_soon = {
		Layers = {
			{ Sound = "Church", Level = 0.36 },
			{ Sound = "Clock", Level = 0.24, At = 0.4, For = 2.2, Fade = 0.6 },
		},
	},
	portal_call = {
		Layers = {
			{ Sound = "Church", Level = 0.38 },
			{ Sound = "Blower", Level = 0.26, At = 0.2 },
			{ Sound = "FarBoom", Level = 0.38, At = 0.35 },
			{ Sound = "Crackle", Level = 0.15, At = 0.6 },
		},
	},

	------------------------------------------------------------------------------------------------
	-- Les feux d'artifice du lobby (Config/Fireworks)

	firework_launch = {
		Reach = 110,
		Layers = {
			{ Sound = "FarBoom2", Level = 0.4, Speed = 1.3, For = 0.35 },
			{
				Sound = "Whistler",
				Others = { "Whistler2" },
				Level = 0.34,
				Speed = 0.85,
				Vary = 0.12,
				For = 0.74,
				Fade = 0.06,
				Bend = 1.45,
			},
		},
	},
	firework_burst = {
		Reach = 110,
		Layers = {
			{ Sound = "Mortar", Others = { "Mortar2" }, Level = 0.6, Vary = 0.1 },
			{ Sound = "FarBoom", Level = 0.45, Vary = 0.1 },
			{ Sound = "Crackle", Others = { "Crackle2" }, Level = 0.36, Vary = 0.12, At = 0.5 },
		},
	},
	-- Minuit : la grande cloche, les coups, la foule
	midnight_bells = {
		Layers = {
			{ Sound = "DeepBell", Level = 0.9, Bus = "Space" },
			{ Sound = "Church", Level = 0.8 },
			{ Sound = "Church", Level = 0.7, At = 1.7 },
			{ Sound = "Church", Level = 0.7, At = 3.4 },
			{ Sound = "Church", Level = 0.7, At = 5.1 },
			{ Sound = "Crowd", Level = 0.8, At = 0.35 },
			{ Sound = "Blower2", Level = 0.4, At = 1.2 },
			{ Sound = "Blower3", Level = 0.4, At = 2.6 },
		},
	},
	-- Une résolution tenue
	resolution_kept = {
		Layers = {
			{ Sound = "SmallBell", Level = 0.6, Speed = 1.25 },
			{ Sound = "Win", Level = 0.5, At = 0.06 },
			{ Sound = "Blower", Level = 0.36, At = 0.12 },
			{ Sound = "Crackle2", Level = 0.25, At = 0.25 },
		},
	},

	------------------------------------------------------------------------------------------------
	-- L'épée Bouquet Final, hors de son lancer

	-- En main, une étincelle de temps en temps : à peine audible
	sword_pop = {
		Layers = {
			{ Sound = "Whistler2", Level = 0.07, Speed = 1.4, Vary = 0.15, For = 0.32, Bend = 1.4 },
			{ Sound = "Crackle2", Level = 0.17, Speed = 1.5, Vary = 0.15, At = 0.36, For = 0.5 },
		},
	},
	-- Elle sort du coffre
	sword_reveal = {
		Hush = 0.05,
		Layers = {
			{ Sound = "Unsheath", Level = 0.6 },
			{ Sound = "Ring", Level = 0.5, Speed = 1.1, Bus = "Space" },
			{ Sound = "Orchestra", Level = 0.8 },
			{ Sound = "BigWin", Level = 0.6, At = 0.1 },
			{ Sound = "Mortar", Level = 0.6, At = 0.4 },
			{ Sound = "Crackle", Level = 0.5, At = 0.7 },
			{ Sound = "Pinwheel", Level = 0.45, At = 0.3, For = 3, Fade = 1.4 },
			{ Sound = "Crowd", Level = 0.4, At = 0.6 },
		},
	},
} :: { [string]: any }

-- Son lancer, au volume des attaques : la mèche, le sifflement qui monte, le silence, l'explosion, le crépitement
NewYearCues.Attack = {
	sword_fuse = {
		Layers = {
			{ Sound = "Pinwheel", Level = 0.7, Speed = 1.1, For = 1.1, Fade = 0.4 },
			{ Sound = "Shing", Level = 0.6 },
			{ Sound = "Lunge", Level = 0.6, Speed = 1.1 },
			{ Sound = "Kick2", Level = 0.7 },
			{ Sound = "Crackle2", Level = 0.4, Speed = 1.2, At = 0.05 },
		},
	},
	sword_whistle = {
		Layers = {
			{ Sound = "Whistler", Level = 0.8, Speed = 0.8, Bend = 1.9 },
			{ Sound = "Whistler2", Level = 0.4, Speed = 0.6, Bend = 1.9 },
			{ Sound = "RiseMetal", Level = 0.35 },
			{ Sound = "RiseLow", Level = 0.35 },
			{ Sound = "HeavyAir", Level = 0.55 },
			{ Sound = "Pinwheel2", Level = 0.4 },
		},
	},
	-- Tout en haut : un point de lumière, puis les fusées répondent
	sword_sky = {
		Hush = 0.02,
		Layers = {
			{ Sound = "FarBoom", Level = 0.6 },
			{ Sound = "Shimmer", Level = 0.5, Bus = "Space" },
			{ Sound = "Glint", Level = 0.5, Speed = 0.9, Bus = "Space" },
			{ Sound = "Pinwheel", Level = 0.35, At = 0.1, For = 1.4, Fade = 0.6 },
		},
	},
	sword_rocket = {
		Layers = {
			{
				Sound = "Whistler",
				Others = { "Whistler2" },
				Level = 0.3,
				Speed = 1.15,
				Vary = 0.1,
				For = 0.42,
				Fade = 0.05,
				Bend = 1.5,
			},
			{ Sound = "FarBoom2", Others = { "FarBoom" }, Level = 0.6, Speed = 1.15, Vary = 0.1, At = 0.42 },
			{ Sound = "Crackle", Others = { "Crackle2" }, Level = 0.22, Speed = 1.25, At = 0.55, For = 0.7 },
		},
	},
	-- On parle au professeur : son sceptre grésille
	professor_talk = {
		Layers = {
			{ Sound = "Zap3", Level = 0.3, Speed = 1.15, Vary = 0.08, For = 0.5, Fade = 0.3 },
			{ Sound = "Tesla", Level = 0.22, Speed = 1.1, For = 1, Fade = 0.6 },
		},
	},
	sword_finale = {
		Hush = 0.02,
		Layers = {
			{ Sound = "Mortar", Level = 1.15 },
			{ Sound = "Deep", Level = 1.1 },
			{ Sound = "Warp", Level = 0.9 },
			{ Sound = "Sine", Level = 0.95 },
			{ Sound = "Orchestra", Level = 0.8, Speed = 1.05 },
			{ Sound = "Mortar2", Level = 0.85, At = 0.4 },
			{ Sound = "Crackle", Level = 0.8, At = 0.55 },
			{ Sound = "Pinwheel", Level = 0.8, At = 0.6, For = 2.8, Fade = 1.4 },
		},
	},
} :: { [string]: any }

return NewYearCues
