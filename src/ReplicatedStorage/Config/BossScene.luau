--!strict
-- Mise en scène du boss du Nouvel An (doc 14 §5) : articulations et gestes du Titan de Minuit.
-- Repère : le centre du sol de l'arène, en studs ; le titan est du côté −Z et regarde vers +Z ; sa gauche est +X.
-- Une pose est lue par Shared/BossPose à partir d'un temps : le serveur et les joueurs obtiennent la même.

-- Une épée : où est la poignée, vers où pointe la lame, et de quel côté regarde son cadran
export type Blade = { Grip: Vector3, Point: Vector3, Face: Vector3 }
-- La main gauche quand elle quitte l'arène : place du poignet, et rotation en degrés
export type Hand = { At: Vector3, Turn: Vector3 }
export type Key = {
	Time: number,
	Ease: string?, -- pour arriver à cette clé : In (accélère), Out (freine), InOut (défaut), Back (dépasse puis revient)
	Idle: boolean?, -- la pose du repos à cet instant, au lieu des valeurs ci-dessous
	Lean: number?, -- degrés : buste vers l'avant
	Twist: number?, -- buste vers sa gauche
	Roll: number?, -- buste penché sur le côté
	Rise: number?, -- studs : le corps monte ou descend
	Nod: number?, -- tête vers le bas
	Look: number?, -- tête vers sa gauche
	Elbow: Vector3?, -- vers où sort le coude droit
	Sword: Blade?,
	Hand: Hand?, -- sans elle, la main reste plantée
	Power: number?, -- 0 à 1 : lumière de l'épée, des yeux et du cœur
	Heat: number?, -- 0 à 1 : les lumières virent au métal chauffé
	Shake: number?, -- degrés : tremblement de la machine
	Dark: number?, -- 1 : toutes ses lumières sont éteintes
	Midnight: number?, -- 1 : l'aiguille des minutes est arrivée à minuit
}
-- `Blast` : secondes où le titan vole en morceaux (voir `Scatter`)
export type Clip = {
	Seconds: number,
	Mirror: boolean?,
	Hidden: boolean?, -- part de sous l'arène au lieu du repos
	Blast: number?,
	Events: { { Name: string, Time: number } },
	Keys: { Key },
}

local BossScene = {}

BossScene.Joints = {
	Waist = Vector3.new(0, -20, -73),
	Neck = Vector3.new(0, 56, -70),
	Halo = Vector3.new(0, 75.2, -94),
	Dial = Vector3.new(0, 32, -59),
	PadL = Vector3.new(52, 44.8, -70.4),
	PadR = Vector3.new(-52, 48.8, -70.4),
	ShoulderL = Vector3.new(57.6, 41.6, -68.8),
	ElbowL = Vector3.new(78.4, 17.6, -56),
	WristL = Vector3.new(52, 10.8, -36),
	ShoulderR = Vector3.new(-57.6, 48, -68.8),
	ElbowR = Vector3.new(-86.4, 46.4, -58.4),
	WristR = Vector3.new(-77.54, 72.34, -42.81),
}

-- L'épée telle qu'elle est modelée
BossScene.Sword = {
	Grip = Vector3.new(-77.14, 79.81, -31.09),
	Point = Vector3.new(0.5985, 0.798, 0.0712),
	Face = Vector3.new(-0.0427, -0.057, 0.9975),
}
BossScene.SwordTip = Vector3.new(-34.4, 136.8, -26)
BossScene.Heart = Vector3.new(0, 32, -50) -- face avant du cœur-horloge : d'où part le rayon, et où on frappe en surchauffe

-- Le rayon : une ligne presque au ras du sol, qui pivote autour d'un point du bord. `Half` : angle de chaque côté
BossScene.Ray = { Pivot = Vector3.new(0, 0, -27), Reach = 82, High = 1.5, Half = 80, Radius = 4.5, From = 1, To = 2.7 }

BossScene.PadFollow = 0.3 -- part du mouvement du bras que suit l'épaulière

-- Repos : un souffle lent et lourd, chaque membre un peu en retard sur le buste
BossScene.Idle = {
	Breath = 4.6, -- secondes
	Lean = { Base = 2, Swing = 1.6 },
	Rise = 1.6,
	Roll = 1.1,
	Twist = 2.2,
	Nod = { Base = 9, Swing = 2 },
	Look = { Swing = 9, Seconds = 11 },
	Sword = { Lift = 3.2, Sway = 4, Lag = 0.7 },
	Power = { Base = 0.12, Swing = 0.1 },
}

-- Rouages : tours par minute. L'aiguille des minutes force vers minuit, puis retombe : l'heure est bloquée à 23:59
BossScene.Clock = {
	HaloIn = 1.6,
	HaloOut = -0.5,
	DialGear = 5,
	Strain = { Seconds = 2.3, Degrees = 6 },
}

-- L'épée plantée au milieu de l'arène, le tranchant dans les dalles
local PLANTED = {
	Grip = Vector3.new(-38.5, 24.5, -23),
	Point = Vector3.new(0.74, -0.42, 0.52),
	Face = Vector3.new(0.58, 0, -0.82),
}

-- Surchauffe : il s'appuie sur son épée, plantée dans le bord de l'arène, hors du passage des joueurs
local CRUTCH = {
	Grip = Vector3.new(-84, 20, -2),
	Point = Vector3.new(0.6, -0.55, 0.3),
	Face = Vector3.new(0.45, 0, -0.9),
}
local WIDE = {
	Grip = Vector3.new(-95, 50, -30),
	Point = Vector3.new(-0.42, 0.86, 0.28),
	Face = Vector3.new(0.3, 0, 0.95),
}
local SKYWARD = {
	Grip = Vector3.new(-62, 112, -40),
	Point = Vector3.new(0.16, 0.98, 0.1),
	Face = Vector3.new(0.2, 0, 0.98),
}

BossScene.Clips = {
	-- Rayon : il écarte les bras, bombe le torse, puis se penche et balaie l'arène avec son cœur.
	-- Les `Twist` et `Look` sont donnés pour un balayage de sa droite vers sa gauche ; l'autre sens les inverse
	Beam = {
		Seconds = 4,
		Mirror = true,
		Events = { { Name = "Charge", Time = 0 }, { Name = "Fire", Time = 1 }, { Name = "Stop", Time = 2.7 } },
		Keys = {
			{ Time = 0, Idle = true },
			{
				Time = 0.6,
				Ease = "Out",
				Lean = -9,
				Twist = -6,
				Roll = 0,
				Rise = 6,
				Nod = 6,
				Look = -4,
				Elbow = Vector3.new(-0.6, -0.8, 0),
				Sword = WIDE,
				Hand = { At = Vector3.new(97, 40, -36), Turn = Vector3.new(-62, 24, -20) },
				Power = 0.8,
				Shake = 0.25,
			},
			{
				Time = 1,
				Ease = "In",
				Lean = 30,
				Twist = -17,
				Roll = -3,
				Rise = -4,
				Nod = -14,
				Look = -8,
				Elbow = Vector3.new(-0.6, -0.5, -0.4),
				Sword = WIDE,
				Hand = { At = Vector3.new(97, 32, -28), Turn = Vector3.new(-70, 28, -26) },
				Power = 1,
				Shake = 0.7,
			},
			{
				Time = 2.7,
				Ease = "InOut",
				Lean = 30,
				Twist = 17,
				Roll = 3,
				Rise = -4,
				Nod = -14,
				Look = 8,
				Elbow = Vector3.new(-0.6, -0.5, -0.4),
				Sword = WIDE,
				Hand = { At = Vector3.new(97, 32, -28), Turn = Vector3.new(-70, 28, -26) },
				Power = 1,
				Heat = 0.35,
				Shake = 0.7,
			},
			{
				Time = 3.25,
				Ease = "Out",
				Lean = 6,
				Twist = 5,
				Roll = 1,
				Rise = 0,
				Nod = 6,
				Look = 3,
				Elbow = Vector3.new(-0.9, -0.3, 0),
				Sword = {
					Grip = Vector3.new(-90, 70, -32),
					Point = Vector3.new(0.1, 0.95, 0.15),
					Face = Vector3.new(0.1, 0, 0.99),
				},
				Hand = { At = Vector3.new(72, 34, -30), Turn = Vector3.new(-18, 8, -8) },
				Power = 0.25,
				Heat = 0.15,
			},
			{ Time = 4, Ease = "InOut", Idle = true },
		},
	},
	-- Foudre : l'épée monte, l'orage la frappe à `Charge`, puis tombe sur les cercles à `Impact` (doc 14 §3 : 1,2 s)
	Bolts = {
		Seconds = 3,
		Events = { { Name = "Raise", Time = 0 }, { Name = "Charge", Time = 0.55 }, { Name = "Impact", Time = 1.2 } },
		Keys = {
			{ Time = 0, Idle = true },
			{
				Time = 0.5,
				Ease = "Out",
				Lean = -6,
				Twist = 4,
				Roll = -3,
				Rise = 7,
				Nod = -4,
				Look = 0,
				Elbow = Vector3.new(-1, 0, 0.2),
				Sword = SKYWARD,
				Power = 0.6,
			},
			{
				Time = 1.1,
				Ease = "InOut",
				Lean = -8,
				Twist = 6,
				Roll = -4,
				Rise = 9,
				Nod = 2,
				Look = -2,
				Elbow = Vector3.new(-1, 0, 0.2),
				Sword = SKYWARD,
				Power = 1,
				Shake = 0.5,
			},
			{
				Time = 1.24,
				Ease = "In",
				Lean = 4,
				Twist = 0,
				Roll = 0,
				Rise = -3,
				Nod = 16,
				Look = 0,
				Elbow = Vector3.new(-1, 0, 0.2),
				Sword = {
					Grip = Vector3.new(-66, 92, -26),
					Point = Vector3.new(0.3, 0.72, 0.62),
					Face = Vector3.new(0.2, -0.6, 0.75),
				},
				Power = 1,
			},
			{
				Time = 1.9,
				Ease = "Out",
				Lean = 5,
				Twist = 0,
				Roll = 0,
				Rise = -2,
				Nod = 15,
				Look = 0,
				Elbow = Vector3.new(-1, 0, 0.1),
				Sword = {
					Grip = Vector3.new(-68, 88, -26),
					Point = Vector3.new(0.34, 0.78, 0.52),
					Face = Vector3.new(0.2, -0.5, 0.8),
				},
				Power = 0.4,
			},
			{ Time = 3, Ease = "InOut", Idle = true },
		},
	},
	-- Surchauffe : un court-circuit le secoue, il s'effondre vers les joueurs, son cœur à hauteur d'homme.
	-- Dégâts doublés de `Down` à `Up`
	Overheat = {
		Seconds = 5.6,
		Events = { { Name = "Short", Time = 0 }, { Name = "Down", Time = 0.55 }, { Name = "Up", Time = 4.55 } },
		Keys = {
			{ Time = 0, Idle = true },
			{
				Time = 0.2,
				Ease = "Out",
				Lean = -7,
				Twist = 6,
				Roll = 5,
				Rise = 4,
				Nod = -16,
				Look = 12,
				Elbow = Vector3.new(-1, 0, 0),
				Sword = {
					Grip = Vector3.new(-88, 74, -28),
					Point = Vector3.new(0.3, 0.9, 0.2),
					Face = Vector3.new(0.1, 0, 0.99),
				},
				Power = 1,
				Heat = 0.4,
				Shake = 2.2,
			},
			{
				Time = 0.55,
				Ease = "In",
				Lean = 35,
				Twist = -4,
				Roll = -5,
				Rise = -5,
				Nod = -2,
				Look = -6,
				Elbow = Vector3.new(-0.8, 0.7, -0.2),
				Sword = CRUTCH,
				Power = 0.5,
				Heat = 0.9,
				Shake = 1.2,
			},
			{
				Time = 0.95,
				Ease = "Back",
				Lean = 32,
				Twist = -3,
				Roll = -4,
				Rise = -4,
				Nod = 0,
				Look = -8,
				Elbow = Vector3.new(-0.8, 0.7, -0.2),
				Sword = CRUTCH,
				Power = 0.3,
				Heat = 1,
				Shake = 0.35,
			},
			{
				Time = 4.55,
				Lean = 33,
				Twist = -1,
				Roll = -2,
				Rise = -4,
				Nod = -4,
				Look = 6,
				Elbow = Vector3.new(-0.8, 0.7, -0.2),
				Sword = CRUTCH,
				Power = 0.15,
				Heat = 0.45,
				Shake = 0.3,
			},
			{
				Time = 4.9,
				Ease = "InOut",
				Lean = 16,
				Twist = 3,
				Roll = 2,
				Rise = 0,
				Nod = 4,
				Look = 4,
				Elbow = Vector3.new(-1, 0.2, 0),
				Sword = {
					Grip = Vector3.new(-88, 48, -14),
					Point = Vector3.new(0.4, 0.75, 0.5),
					Face = Vector3.new(0.4, 0, -0.3),
				},
				Power = 0.6,
				Heat = 0.15,
				Shake = 0.8,
			},
			{ Time = 5.6, Ease = "InOut", Idle = true },
		},
	},
	-- Onde de choc : l'épée monte au-dessus de la tête, tranche l'arène en son milieu, reste plantée, puis remonte.
	-- `Impact` tombe à la fin de l'annonce (doc 14 §3 : 0,9 s)
	Shock = {
		Seconds = 3.4,
		Events = { { Name = "Raise", Time = 0 }, { Name = "Impact", Time = 0.9 }, { Name = "Pull", Time = 1.95 } },
		Keys = {
			{ Time = 0, Idle = true },
			{
				Time = 0.45,
				Ease = "Out",
				Lean = -5,
				Twist = -10,
				Roll = -4,
				Rise = 5,
				Nod = 14,
				Look = 8,
				Elbow = Vector3.new(-1, 0, 0.2),
				Sword = {
					Grip = Vector3.new(-68, 106, -50),
					Point = Vector3.new(0, 0.9, 0.42),
					Face = Vector3.new(0.35, 0, 0.93),
				},
				Power = 0.7,
			},
			{
				Time = 0.68,
				Ease = "InOut",
				Lean = -9,
				Twist = -14,
				Roll = -5,
				Rise = 8,
				Nod = 18,
				Look = 11,
				Elbow = Vector3.new(-1, 0, 0.2),
				Sword = {
					Grip = Vector3.new(-68, 111, -56),
					Point = Vector3.new(-0.12, 0.95, 0.25),
					Face = Vector3.new(0.5, 0, 0.86),
				},
				Power = 1,
			},
			{
				Time = 0.9,
				Ease = "In",
				Lean = 9,
				Twist = 5,
				Roll = 4,
				Rise = -4,
				Nod = 10,
				Look = -4,
				Elbow = Vector3.new(-1, 0.3, 0),
				Sword = {
					Grip = Vector3.new(-38.5, 26, -23),
					Point = Vector3.new(0.74, -0.42, 0.52),
					Face = Vector3.new(0.58, 0, -0.82),
				},
				Power = 1,
			},
			{
				Time = 1.15,
				Ease = "Back",
				Lean = 13,
				Twist = 7,
				Roll = 5,
				Rise = -7,
				Nod = 4,
				Look = -6,
				Elbow = Vector3.new(-1, 0.3, 0),
				Sword = PLANTED,
				Power = 0.55,
			},
			{
				Time = 1.95,
				Ease = "InOut",
				Lean = 11,
				Twist = 6,
				Roll = 4,
				Rise = -6,
				Nod = 6,
				Look = -3,
				Elbow = Vector3.new(-1, 0.3, 0),
				Sword = PLANTED,
				Power = 0.2,
			},
			{
				Time = 2.6,
				Ease = "InOut",
				Lean = 5,
				Twist = -3,
				Roll = 0,
				Rise = -2,
				Nod = 9,
				Look = 2,
				Elbow = Vector3.new(-1, -0.2, 0),
				Sword = {
					Grip = Vector3.new(-72, 58, -20),
					Point = Vector3.new(0.62, 0.45, 0.62),
					Face = Vector3.new(0.7, 0, -0.1),
				},
				Power = 0.15,
			},
			{ Time = 3.4, Ease = "InOut", Idle = true },
		},
	},
	-- Son entrée : il sort du vide, éteint, en s'agrippant au bord de l'arène ; le professeur entre dans son œil de
	-- verre, ses yeux s'allument, il lève son épée sous la foudre. Part caché sous l'arène, finit au repos
	Arrive = {
		Seconds = 8,
		Hidden = true,
		Events = {
			{ Name = "Strike", Time = 2.35 },
			{ Name = "Grab", Time = 3.12 },
			{ Name = "Leap", Time = 4.55 },
			{ Name = "Board", Time = 5.5 },
			{ Name = "Roar", Time = 6.4 },
			{ Name = "Stomp", Time = 7.5 },
		},
		Keys = {
			{
				Time = 0,
				Ease = "In",
				Lean = 0,
				Twist = 0,
				Roll = 0,
				Rise = -260,
				Nod = 26,
				Look = 0,
				Elbow = Vector3.new(-1, -0.2, 0),
				Sword = {
					Grip = Vector3.new(-77, -180, -31),
					Point = Vector3.new(0.5985, 0.798, 0.0712),
					Face = Vector3.new(-0.0427, -0.057, 0.9975),
				},
				Hand = { At = Vector3.new(70, -190, -30), Turn = Vector3.new(0, 0, 0) },
				Power = 0,
				Shake = 0,
				Dark = 1,
			},
			{
				Time = 2.45,
				Ease = "In",
				Lean = 0,
				Twist = 0,
				Roll = 0,
				Rise = -260,
				Nod = 26,
				Look = 0,
				Elbow = Vector3.new(-1, -0.2, 0),
				Sword = {
					Grip = Vector3.new(-77, -180, -31),
					Point = Vector3.new(0.5985, 0.798, 0.0712),
					Face = Vector3.new(-0.0427, -0.057, 0.9975),
				},
				Hand = { At = Vector3.new(70, -190, -30), Turn = Vector3.new(0, 0, 0) },
				Power = 0,
				Shake = 0,
				Dark = 1,
			},
			{
				Time = 2.95,
				Ease = "Out",
				Lean = 0,
				Twist = -4,
				Roll = 0,
				Rise = -84,
				Nod = 26,
				Look = 0,
				Elbow = Vector3.new(-1, -0.2, 0),
				Sword = {
					Grip = Vector3.new(-77, -4, -31),
					Point = Vector3.new(0.5985, 0.798, 0.0712),
					Face = Vector3.new(-0.0427, -0.057, 0.9975),
				},
				Hand = { At = Vector3.new(58, 19, -50), Turn = Vector3.new(-30, 0, -10) },
				Power = 0,
				Shake = 0.4,
				Dark = 1,
			},
			{
				Time = 3.12,
				Ease = "In",
				Lean = 4,
				Twist = -6,
				Roll = -3,
				Rise = -82,
				Nod = 26,
				Look = 0,
				Elbow = Vector3.new(-1, -0.2, 0),
				Sword = {
					Grip = Vector3.new(-77, -2, -31),
					Point = Vector3.new(0.5985, 0.798, 0.0712),
					Face = Vector3.new(-0.0427, -0.057, 0.9975),
				},
				Power = 0,
				Shake = 1.2,
				Dark = 1,
			},
			{
				Time = 3.45,
				Ease = "InOut",
				Lean = 5,
				Twist = -7,
				Roll = -4,
				Rise = -80,
				Nod = 28,
				Look = 0,
				Elbow = Vector3.new(-1, -0.2, 0),
				Sword = {
					Grip = Vector3.new(-77, 0, -31),
					Point = Vector3.new(0.5985, 0.798, 0.0712),
					Face = Vector3.new(-0.0427, -0.057, 0.9975),
				},
				Power = 0,
				Shake = 0.5,
				Dark = 1,
			},
			{
				Time = 4.7,
				Ease = "InOut",
				Lean = 7,
				Twist = 2,
				Roll = 1,
				Rise = 0,
				Nod = 26,
				Look = 0,
				Elbow = Vector3.new(-1, -0.2, 0),
				Sword = {
					Grip = Vector3.new(-77, 80, -31),
					Point = Vector3.new(0.5985, 0.798, 0.0712),
					Face = Vector3.new(-0.0427, -0.057, 0.9975),
				},
				Power = 0,
				Shake = 0.35,
				Dark = 1,
			},
			{
				Time = 5.5,
				Ease = "InOut",
				Lean = 5,
				Twist = 0,
				Roll = 0,
				Rise = 0,
				Nod = 24,
				Look = 0,
				Elbow = Vector3.new(-1, -0.2, 0),
				Sword = {
					Grip = Vector3.new(-77, 80, -31),
					Point = Vector3.new(0.5985, 0.798, 0.0712),
					Face = Vector3.new(-0.0427, -0.057, 0.9975),
				},
				Power = 0,
				Shake = 0.05,
				Dark = 1,
			},
			{
				Time = 5.56,
				Ease = "Out",
				Lean = 5,
				Twist = 0,
				Roll = 0,
				Rise = 0,
				Nod = 16,
				Look = 0,
				Elbow = Vector3.new(-1, -0.2, 0),
				Sword = {
					Grip = Vector3.new(-77, 80, -31),
					Point = Vector3.new(0.5985, 0.798, 0.0712),
					Face = Vector3.new(-0.0427, -0.057, 0.9975),
				},
				Power = 1,
				Shake = 0.6,
				Dark = 0.1,
			},
			{
				Time = 5.64,
				Ease = "Out",
				Lean = 5,
				Twist = 0,
				Roll = 0,
				Rise = 0,
				Nod = 12,
				Look = 0,
				Elbow = Vector3.new(-1, -0.2, 0),
				Sword = {
					Grip = Vector3.new(-77, 80, -31),
					Point = Vector3.new(0.5985, 0.798, 0.0712),
					Face = Vector3.new(-0.0427, -0.057, 0.9975),
				},
				Power = 0.2,
				Shake = 0.3,
				Dark = 0.85,
			},
			{
				Time = 5.76,
				Ease = "Out",
				Lean = 6,
				Twist = 0,
				Roll = 0,
				Rise = 0,
				Nod = 4,
				Look = 0,
				Elbow = Vector3.new(-1, -0.2, 0),
				Sword = {
					Grip = Vector3.new(-77, 80, -31),
					Point = Vector3.new(0.5985, 0.798, 0.0712),
					Face = Vector3.new(-0.0427, -0.057, 0.9975),
				},
				Power = 1,
				Shake = 0.4,
				Dark = 0,
			},
			{
				Time = 6.05,
				Ease = "InOut",
				Lean = 15,
				Twist = 0,
				Roll = 0,
				Rise = -5,
				Nod = 12,
				Look = 0,
				Elbow = Vector3.new(-1, -0.2, 0),
				Sword = {
					Grip = Vector3.new(-88, 62, -24),
					Point = Vector3.new(0.35, 0.85, 0.35),
					Face = Vector3.new(0.3, 0, 0.95),
				},
				Power = 0.5,
				Shake = 0.4,
				Dark = 0,
			},
			{
				Time = 6.2,
				Ease = "In",
				Lean = 4,
				Twist = 0,
				Roll = 0,
				Rise = 0,
				Nod = 8,
				Look = 0,
				Elbow = Vector3.new(-1, -0.2, 0),
				Sword = {
					Grip = Vector3.new(-92, 86, -32),
					Point = Vector3.new(0.2, 0.95, 0.25),
					Face = Vector3.new(0.2, 0, 0.98),
				},
				Hand = { At = Vector3.new(74, 26, -36), Turn = Vector3.new(-30, 12, -10) },
				Power = 0.7,
				Shake = 0.6,
				Dark = 0,
			},
			{
				Time = 6.4,
				Ease = "Back",
				Lean = -10,
				Twist = 0,
				Roll = 0,
				Rise = 7,
				Nod = -4,
				Look = 0,
				Elbow = Vector3.new(-1, -0.2, 0),
				Sword = SKYWARD,
				Hand = { At = Vector3.new(97, 42, -36), Turn = Vector3.new(-62, 24, -20) },
				Power = 1,
				Shake = 0.9,
				Dark = 0,
			},
			{
				Time = 7.15,
				Ease = "InOut",
				Lean = -8,
				Twist = 0,
				Roll = 0,
				Rise = 6,
				Nod = 0,
				Look = 0,
				Elbow = Vector3.new(-1, -0.2, 0),
				Sword = SKYWARD,
				Hand = { At = Vector3.new(98, 44, -37), Turn = Vector3.new(-62, 24, -20) },
				Power = 0.8,
				Shake = 1,
				Dark = 0,
			},
			{
				Time = 7.5,
				Ease = "In",
				Lean = 9,
				Twist = 2,
				Roll = 0,
				Rise = -4,
				Nod = 14,
				Look = 0,
				Elbow = Vector3.new(-1, -0.2, 0),
				Sword = {
					Grip = Vector3.new(-84, 74, -26),
					Point = Vector3.new(0.5, 0.8, 0.25),
					Face = Vector3.new(0.1, 0, 0.99),
				},
				Power = 0.5,
				Shake = 0.4,
				Dark = 0,
			},
			{ Time = 8, Ease = "InOut", Idle = true },
		},
	},
	-- Sa fin : il convulse, plaque la main sur son horloge pour retenir l'heure ; l'aiguille passe quand même à minuit.
	-- Un silence, puis il éclate. Ne revient pas au repos : à la fin du geste, il ne reste que l'épée dans l'arène
	Defeat = {
		Seconds = 8,
		Blast = 3,
		Events = {
			{ Name = "Break", Time = 0 },
			{ Name = "Midnight", Time = 2.6 },
			{ Name = "Blast", Time = 3 },
			{ Name = "Plant", Time = 5.4 },
			{ Name = "Fireworks", Time = 5.9 },
		},
		Keys = {
			{ Time = 0, Idle = true },
			{
				Time = 0.18,
				Ease = "Out",
				Lean = -10,
				Twist = 8,
				Roll = 6,
				Rise = 3,
				Nod = -20,
				Look = 14,
				Elbow = Vector3.new(-0.8, -0.3, 0),
				Sword = {
					Grip = Vector3.new(-88, 74, -28),
					Point = Vector3.new(0.3, 0.9, 0.2),
					Face = Vector3.new(0.1, 0, 0.99),
				},
				Power = 1,
				Heat = 0.3,
				Shake = 2.6,
			},
			{
				Time = 0.8,
				Ease = "InOut",
				Lean = 12,
				Twist = -12,
				Roll = -7,
				Rise = 1,
				Nod = 8,
				Look = -16,
				Elbow = Vector3.new(-0.8, -0.3, 0),
				Sword = WIDE,
				Hand = { At = Vector3.new(88, 44, -30), Turn = Vector3.new(-62, 24, -20) },
				Power = 0.6,
				Heat = 0.6,
				Shake = 2.2,
			},
			{
				Time = 1.45,
				Ease = "InOut",
				Lean = -8,
				Twist = 10,
				Roll = 6,
				Rise = 5,
				Nod = -16,
				Look = 12,
				Elbow = Vector3.new(-0.8, -0.3, 0),
				Sword = {
					Grip = Vector3.new(-90, 66, -34),
					Point = Vector3.new(-0.2, 0.95, 0.2),
					Face = Vector3.new(0.2, 0, 0.97),
				},
				Hand = { At = Vector3.new(80, 60, -34), Turn = Vector3.new(-80, 20, -30) },
				Power = 1,
				Heat = 0.8,
				Shake = 2.8,
			},
			{
				Time = 1.95,
				Ease = "InOut",
				Lean = 14,
				Twist = 3,
				Roll = 1,
				Rise = -3,
				Nod = 26,
				Look = 0,
				Elbow = Vector3.new(-0.8, -0.3, 0),
				Sword = WIDE,
				Hand = { At = Vector3.new(26, 40, -22), Turn = Vector3.new(-80, 40, 60) },
				Power = 0.6,
				Heat = 1,
				Shake = 1.4,
			},
			{
				Time = 2.4,
				Ease = "InOut",
				Lean = 16,
				Twist = 2,
				Roll = 0,
				Rise = -4,
				Nod = 28,
				Look = 0,
				Elbow = Vector3.new(-0.8, -0.3, 0),
				Sword = WIDE,
				Hand = { At = Vector3.new(26, 40, -22), Turn = Vector3.new(-80, 40, 60) },
				Power = 0.4,
				Heat = 1,
				Shake = 1.8,
			},
			{
				Time = 2.6,
				Ease = "In",
				Lean = 15,
				Twist = 2,
				Roll = 0,
				Rise = -4,
				Nod = 24,
				Look = 0,
				Elbow = Vector3.new(-0.8, -0.3, 0),
				Sword = WIDE,
				Hand = { At = Vector3.new(26, 40, -22), Turn = Vector3.new(-80, 40, 60) },
				Power = 0,
				Heat = 0.2,
				Shake = 0,
				Midnight = 1,
			},
			{
				Time = 3,
				Ease = "In",
				Lean = -12,
				Twist = 0,
				Roll = 0,
				Rise = 4,
				Nod = -26,
				Look = 0,
				Elbow = Vector3.new(-0.8, -0.3, 0),
				Sword = {
					Grip = Vector3.new(-94, 62, -34),
					Point = Vector3.new(-0.35, 0.9, 0.2),
					Face = Vector3.new(0.3, 0, 0.95),
				},
				Hand = { At = Vector3.new(98, 46, -40), Turn = Vector3.new(-70, 24, -20) },
				Power = 1,
				Heat = 0,
				Shake = 0,
				Midnight = 1,
			},
		},
	},
} :: { [string]: Clip }

-- L'explosion. Chaque morceau part de son centre (`At`), à `Push` studs par seconde, en tournant de `Spin` degrés par
-- seconde, et finit dans le vide. L'épée, elle, monte puis retombe se planter au milieu de l'arène
BossScene.Scatter = {
	-- Vitesse du temps après l'explosion : un souffle, un long ralenti, puis tout retombe
	Speed = { { 0, 1.6 }, { 0.12, 1.6 }, { 0.3, 0.2 }, { 0.95, 0.2 }, { 1.5, 1.15 } },
	Fall = 38,
	Drag = 0.35,
	Dark = 0.9, -- secondes avant que ses lumières soient éteintes
	Pieces = {
		Body = { At = Vector3.new(0, 22, -69), Push = Vector3.new(0, -4, -22), Spin = Vector3.new(-14, 3, 5) },
		Head = { At = Vector3.new(0, 85, -67), Push = Vector3.new(6, 62, -16), Spin = Vector3.new(-70, 20, 15) },
		HaloOut = { At = Vector3.new(0, 75, -94), Push = Vector3.new(0, 12, -26), Spin = Vector3.new(-9, 0, 10) },
		HaloIn = { At = Vector3.new(0, 75, -94), Push = Vector3.new(-14, 40, -34), Spin = Vector3.new(24, -16, -30) },
		DialGear = { At = Vector3.new(0, 32, -52), Push = Vector3.new(48, 66, 12), Spin = Vector3.new(60, 120, 200) },
		ClockHand0 = { At = Vector3.new(0, 37, -50), Push = Vector3.new(-44, 72, 8), Spin = Vector3.new(40, 0, 300) },
		ClockHand1 = { At = Vector3.new(-1, 40, -49), Push = Vector3.new(16, 86, -8), Spin = Vector3.new(30, 60, 420) },
		ShoulderL = { At = Vector3.new(59, 65, -69), Push = Vector3.new(64, 44, -10), Spin = Vector3.new(20, 30, -60) },
		ShoulderR = {
			At = Vector3.new(-59, 69, -69),
			Push = Vector3.new(-62, 50, -14),
			Spin = Vector3.new(25, -20, 65),
		},
		UpperL = { At = Vector3.new(68, 30, -63), Push = Vector3.new(58, 16, -22), Spin = Vector3.new(60, 0, -40) },
		UpperR = { At = Vector3.new(-72, 47, -64), Push = Vector3.new(-60, 20, -20), Spin = Vector3.new(-50, 0, 45) },
		LowerL = { At = Vector3.new(76, 17, -49), Push = Vector3.new(66, 30, 2), Spin = Vector3.new(30, 60, -90) },
		LowerR = { At = Vector3.new(-89, 54, -53), Push = Vector3.new(-70, 32, 0), Spin = Vector3.new(35, -50, 80) },
		HandL = { At = Vector3.new(37, 8, -24), Push = Vector3.new(54, 42, -10), Spin = Vector3.new(40, 20, -70) },
		HandR = { At = Vector3.new(-76, 78, -35), Push = Vector3.new(-60, 52, -6), Spin = Vector3.new(-30, 20, 90) },
	},
	Sword = {
		Rest = {
			Grip = Vector3.new(-7.1, 62.3, -6),
			Point = Vector3.new(0.1, -0.985, 0.14),
			Face = Vector3.new(0.35, 0, 0.94),
		},
		Arch = 84, -- hauteur de la courbe
		Turns = 3, -- tours complets avant de se planter
	},
}

export type ActorKey = {
	Time: number,
	Ease: string?,
	At: Vector3,
	Turn: Vector3?,
	Bust: Vector3?,
	Head: Vector3?,
	ArmL: Vector3?, -- le bras au sceptre
	ArmR: Vector3?, -- le gantelet
	LegL: Vector3?,
	LegR: Vector3?,
	Laugh: number?,
}

-- Le professeur. `Flee` : l'explosion l'éjecte de la cabine. Il passe devant la caméra, noirci et furieux, puis file au loin et
-- disparaît dans un éclat d'étoile. Personne ne le touche. Points donnés depuis le centre du torse
BossScene.Professor = {
	Chest = 5.86, -- studs du sol au centre de son torse
	-- Articulations, depuis le centre du torse. `Hips` : tout le haut du corps tourne autour
	Joints = {
		Hips = Vector3.new(-0.1, -2, 0),
		Head = Vector3.new(0, 1.1, 0),
		ArmL = Vector3.new(1, 0.45, 0),
		ArmR = Vector3.new(-1.4, 0.45, -0.1),
		LegL = Vector3.new(0.35, -2, 0),
		LegR = Vector3.new(-0.6, -2, 0),
	} :: { [string]: Vector3 },
	-- Il parle, frappe le sol de son sceptre, puis s'envole vers la cabine, attiré par la foudre. `At` : ses pieds ;
	-- `Turn` : tout le corps ; le reste : chaque membre, en degrés. `Laugh` : secousses du rire
	Arrive = {
		{ Time = 0, At = Vector3.new(0, 0, -12), Head = Vector3.new(14, 0, 0), ArmR = Vector3.new(20, 0, 0) },
		{
			Time = 0.35,
			Ease = "Out",
			At = Vector3.new(0, 0, -12),
			Bust = Vector3.new(-3, 6, 0),
			Head = Vector3.new(-6, -8, 4),
			ArmR = Vector3.new(-12, -8, 0),
		},
		{
			Time = 0.95,
			At = Vector3.new(0, 0, -12),
			Bust = Vector3.new(6, -10, 0),
			Head = Vector3.new(4, 12, -5),
			ArmR = Vector3.new(-30, 14, 8),
			Laugh = 0.25,
		},
		{
			Time = 1.55,
			At = Vector3.new(0, 0, -12),
			Bust = Vector3.new(-6, 4, 0),
			Head = Vector3.new(-10, 0, 0),
			ArmR = Vector3.new(-48, 0, -14),
			Laugh = 0.6,
		},
		{
			Time = 2.1,
			Ease = "Out",
			At = Vector3.new(0, 0, -12),
			Bust = Vector3.new(-10, 12, 0),
			Head = Vector3.new(-6, -10, 0),
			ArmL = Vector3.new(-42, 0, 10),
			ArmR = Vector3.new(-20, 0, -10),
		},
		{
			Time = 2.35,
			Ease = "In",
			At = Vector3.new(0, 0, -12),
			Bust = Vector3.new(6, -4, 0),
			Head = Vector3.new(8, 0, 0),
			ArmL = Vector3.new(-4, 0, 0),
			ArmR = Vector3.new(24, 0, -20),
		},
		{
			Time = 2.9,
			Ease = "Back",
			At = Vector3.new(0, 0, -12),
			Bust = Vector3.new(-8, 0, 0),
			Head = Vector3.new(-14, 0, 0),
			ArmR = Vector3.new(-40, 0, -46),
			Laugh = 1,
		},
		{
			Time = 4.4,
			At = Vector3.new(0, 0, -12),
			Bust = Vector3.new(-9, 0, 0),
			Head = Vector3.new(-16, 0, 0),
			ArmR = Vector3.new(-46, 0, -50),
			Laugh = 1,
		},
		{
			Time = 4.55,
			At = Vector3.new(0, 0, -12),
			Bust = Vector3.new(12, 0, 0),
			Head = Vector3.new(10, 0, 0),
			ArmR = Vector3.new(20, 0, -20),
		},
		{
			Time = 4.95,
			Ease = "In",
			At = Vector3.new(0, 30, -14),
			Turn = Vector3.new(-14, 0, 0),
			Bust = Vector3.new(-6, 0, 0),
			Head = Vector3.new(-8, 0, 0),
			ArmL = Vector3.new(-20, 0, 34),
			ArmR = Vector3.new(-50, 0, -50),
			LegL = Vector3.new(12, 0, 8),
			LegR = Vector3.new(-14, 0, -8),
		},
		{
			Time = 5.3,
			Ease = "Out",
			At = Vector3.new(0, 61, -17),
			Turn = Vector3.new(-10, 0, 0),
			Bust = Vector3.new(-8, 0, 0),
			Head = Vector3.new(-10, 0, 0),
			ArmL = Vector3.new(-26, 0, 42),
			ArmR = Vector3.new(-56, 0, -56),
			LegL = Vector3.new(10, 0, 10),
			LegR = Vector3.new(-20, 0, -8),
			Laugh = 0.6,
		},
		{
			Time = 5.5,
			Ease = "In",
			At = Vector3.new(0, 67.5, -33),
			Turn = Vector3.new(-20, 0, 0),
			Head = Vector3.new(-6, 0, 0),
			ArmL = Vector3.new(-20, 0, 20),
			ArmR = Vector3.new(-40, 0, -20),
			LegL = Vector3.new(-20, 0, 4),
			LegR = Vector3.new(-30, 0, -4),
		},
	} :: { ActorKey },
	Flee = {
		Path = {
			{ Time = 3.08, At = Vector3.new(0, 104, -46) },
			{ Time = 3.5, At = Vector3.new(4, 66, 34) },
			{ Time = 3.8, At = Vector3.new(6, 36.5, 69) },
			{ Time = 4.2, At = Vector3.new(9, 38, 68) },
			{ Time = 4.36, At = Vector3.new(26, 84, -10) },
			{ Time = 4.62, At = Vector3.new(230, 380, -330) },
		},
		Spin = Vector3.new(-540, 160, 90), -- degrés par seconde
		Slow = { From = 3.65, To = 4.2, Share = 0.93 },
		Face = { Time = 3.95, Turn = Vector3.new(8, 14, -14) }, -- à cet instant, il fait face à la caméra
		Beat = 3.2, -- battements de bras et de jambes par seconde
		Soot = Color3.fromRGB(74, 70, 88),
		Limbs = {
			ArmL = { Open = Vector3.new(-30, 0, 35), Swing = 45, Lag = 0 },
			ArmR = { Open = Vector3.new(-60, 0, -40), Swing = 50, Lag = 2 },
			LegL = { Open = Vector3.new(-15, 0, 16), Swing = 40, Lag = 3.1 },
			LegR = { Open = Vector3.new(-15, 0, -16), Swing = 40, Lag = 0 },
			Head = { Open = Vector3.zero, Swing = 12, Lag = 1 },
		} :: { [string]: { Open: Vector3, Swing: number, Lag: number } },
	},
}

-- La caméra des cinématiques : d'où, vers où, angle. `Cut` : nouveau plan, sans glisser depuis le précédent
export type Shot = { Time: number, From: Vector3, To: Vector3, Fov: number, Cut: boolean? }
BossScene.Camera = {
	Arrive = {
		-- Le professeur parle
		{ Time = 0, From = Vector3.new(4.5, 3.4, 5), To = Vector3.new(0, 7, -12), Fov = 40 },
		{ Time = 2.6, From = Vector3.new(2.6, 3.6, 1.6), To = Vector3.new(0, 7.4, -12), Fov = 40 },
		-- Derrière lui, le titan sort du vide
		{ Time = 2.6, From = Vector3.new(-9, 5, 24), To = Vector3.new(4, 24, -50), Fov = 74, Cut = true },
		{ Time = 3.4, From = Vector3.new(-10, 5, 27), To = Vector3.new(3, 30, -50), Fov = 74 },
		{ Time = 4.65, From = Vector3.new(-12, 6, 34), To = Vector3.new(0, 62, -60), Fov = 74 },
		-- Il entre dans l'œil de verre
		{ Time = 4.65, From = Vector3.new(13, 68, 8), To = Vector3.new(0, 63, -30), Fov = 56, Cut = true },
		{ Time = 6.15, From = Vector3.new(5, 56, 2), To = Vector3.new(0, 74, -46), Fov = 58 },
		-- Le titan s'éveille
		{ Time = 6.15, From = Vector3.new(18, 24, 34), To = Vector3.new(-4, 74, -50), Fov = 74, Cut = true },
		{ Time = 6.4, From = Vector3.new(16, 24, 38), To = Vector3.new(-8, 82, -50), Fov = 78 },
		{ Time = 8, From = Vector3.new(4, 12, 66), To = Vector3.new(0, 58, -50), Fov = 72 },
	},
	Defeat = {
		{ Time = 0, From = Vector3.new(-26, 9, 58), To = Vector3.new(0, 62, -60), Fov = 72 },
		{ Time = 1.9, From = Vector3.new(-14, 13, 40), To = Vector3.new(0, 58, -60), Fov = 68 },
		-- L'horloge passe à minuit
		{ Time = 1.9, From = Vector3.new(-15, 31, 4), To = Vector3.new(0, 26, -50), Fov = 46, Cut = true },
		{ Time = 2.8, From = Vector3.new(-11, 30, -6), To = Vector3.new(0, 27, -50), Fov = 40 },
		-- L'explosion, et le professeur
		{ Time = 2.8, From = Vector3.new(8, 28, 84), To = Vector3.new(0, 62, -50), Fov = 70, Cut = true },
		{ Time = 4.2, From = Vector3.new(9, 30, 92), To = Vector3.new(2, 62, -50), Fov = 72 },
		{ Time = 5, From = Vector3.new(9, 30, 93), To = Vector3.new(34, 92, -50), Fov = 70 },
		-- L'épée se plante
		{ Time = 5, From = Vector3.new(30, 7, 40), To = Vector3.new(0, 26, 0), Fov = 72, Cut = true },
		{ Time = 5.8, From = Vector3.new(24, 7, 52), To = Vector3.new(0, 28, 0), Fov = 72 },
		-- Le ciel de 2027
		{ Time = 6.8, From = Vector3.new(0, 9, 82), To = Vector3.new(0, 62, -60), Fov = 72 },
		{ Time = 8, From = Vector3.new(0, 10, 86), To = Vector3.new(0, 64, -60), Fov = 72 },
	},
} :: { [string]: { Shot } }

-- Secousses de la caméra pendant ces cinématiques : seconde, force en studs, durée
BossScene.Shakes = {
	Arrive = {
		{ 2.35, 0.35, 0.4 },
		{ 3.12, 1.6, 0.6 },
		{ 3.5, 0.5, 1.4 },
		{ 5.5, 0.5, 0.35 },
		{ 6.4, 2, 1 },
		{ 7.5, 1.2, 0.5 },
	},
	Defeat = { { 0, 0.4, 2.8 }, { 3, 2.6, 1.1 }, { 5.4, 1.6, 0.5 } },
} :: { [string]: { { number } } }

-- Ce que dit le professeur : clé de Shared/Strings, début et fin en secondes
BossScene.Lines = {
	Arrive = { { "Boss.Forever", 0.2, 2.2 }, { "Boss.Rise", 2.5, 4.4 } },
} :: { [string]: { any } }

-- Ce qu'on entend : nom (Config/NewYearCues), seconde, et dans combien de temps tombe l'impact vers lequel il monte
BossScene.Cues = {
	Arrive = {
		{ "boss_scene_storm", 0 },
		{ "boss_scene_strike", 2.35 },
		{ "boss_scene_grab", 3.12 },
		{ "boss_scene_leap", 4.55 },
		{ "boss_scene_board", 5.5, 0.88 },
		{ "boss_scene_roar", 6.4 },
		{ "boss_scene_stomp", 7.5 },
	},
	Defeat = {
		{ "boss_end_break", 0, 2.58 },
		{ "boss_end_midnight", 2.6 },
		{ "boss_end_blast", 3 },
		{ "boss_end_sword", 5.4 },
		{ "boss_end_sky", 5.9 },
	},
} :: { [string]: any }

BossScene.HideRadius = 130 -- pendant une cinématique, les joueurs à cette distance du centre sont cachés

-- La caméra du combat : celle de Roblox, plus loin, plus large et relevée, pour voir la tête du titan sans perdre le sol
BossScene.View = {
	Fov = 80,
	Distance = 34, -- studs derrière le joueur ; il peut zoomer ensuite
	PhoneDistance = 26,
	Down = 6, -- degrés vers le sol, à l'arrivée
	Tilt = 12, -- degrés : l'image se relève, le joueur descend dans le cadre
}

export type Clouds = {
	Count: number,
	Back: number,
	High: number,
	Tip: number,
	Turn: number,
	Spin: number,
	Size: Vector3,
	Color: string?,
	Lit: string?,
}

-- Le ciel d'orage, seulement chez ceux qui sont dans l'arène. `Mood` : par-dessus l'éclairage (LightingController:SetMood) ;
-- `Extra` : ce que cet éclairage ne règle pas, remis comme avant en sortant
BossScene.Storm = {
	Mood = {
		Lighting = {
			ClockTime = 0.6,
			GeographicLatitude = 25,
			Brightness = 2.4,
			Ambient = "#A89CAA",
			OutdoorAmbient = "#B0A4B4",
			ColorShift_Top = "#3C3018",
		},
		Atmosphere = { Density = 0.16, Haze = 1.6, Offset = 0, Color = "#3A2C78" },
		BloomEffect = { Intensity = 0.35, Size = 24, Threshold = 1.6 },
		ColorCorrectionEffect = { Saturation = 0, Contrast = 0.08, TintColor = "#FFFFFF" },
	},
	Extra = {
		Lighting = { ExposureCompensation = 0.25, EnvironmentDiffuseScale = 0, EnvironmentSpecularScale = 0.2 },
		Atmosphere = { Decay = "#20164E", Glare = 0 },
		SunRaysEffect = { Enabled = false },
	} :: { [string]: { [string]: any } },
	Stars = 3000,
	-- Des anneaux de nuages autour de l'arène, copies de ceux du décor : la mer, deux étages de murs et le plafond. Chacun a
	-- `Count` nuages à `Back` studs du centre et `High` au-dessus du sol, basculés de `Tip` degrés vers les joueurs ; `Turn` :
	-- degrés de départ ; `Spin` : degrés par seconde. Sans couleur, il garde celles du décor. `Lit` : le temps d'un éclair
	Clouds = {
		{ Count = 4, Back = 215, High = -30, Tip = 10, Turn = 45, Spin = 0, Size = Vector3.new(1.15, 1.2, 1.2) },
		{
			Count = 5,
			Back = 300,
			High = 50,
			Tip = 45,
			Turn = 10,
			Spin = 0.8,
			Size = Vector3.new(1.15, 2.6, 1),
			Color = "#6E66A8",
			Lit = "#C9C2F2",
		},
		{
			Count = 5,
			Back = 270,
			High = 165,
			Tip = 60,
			Turn = 46,
			Spin = 1.2,
			Size = Vector3.new(1.1, 2.6, 0.9),
			Color = "#4C4584",
			Lit = "#9A90D8",
		},
		{
			Count = 4,
			Back = 130,
			High = 262,
			Tip = 160,
			Turn = 20,
			Spin = 1.8,
			Size = Vector3.new(1, 2.4, 1),
			Color = "#2B2656",
			Lit = "#6A60A8",
		},
	} :: { Clouds },
	-- Le titan explose : l'orage se déchire sur le ciel de 2027. Les nuages qui tournent s'écartent et s'effacent, la mer reste
	Open = { Seconds = 2.4, Away = 1.1, Rise = 120 },
	-- La foudre au loin, hors de l'arène : secondes entre deux éclairs, distance, angle de chaque côté du titan
	Far = {
		Every = { 2.5, 6 },
		Reach = { 200, 250 },
		Spread = 130,
		Top = 230,
		Foot = -60,
		Lean = 60,
		Seconds = 0.45,
		Power = 0.9,
	},
}

-- Coups portés sur un joueur : la main gauche s'abat, l'épée tranche. La cible change à chaque fois, et l'un peut partir
-- pendant que l'autre est encore coincé : ils s'ajoutent au geste en cours au lieu de le remplacer (BossPose.strikes).
-- `At` : "Rest", à sa place ; "Over", levé ; "Down", sur la cible. `Aim` : part du regard tournée vers elle.
-- Pour la main levée : `Along`, part du chemin ; `High`, studs ; `Tilt`, degrés, les doigts se dressent.
-- Mêmes temps que Config/Boss.Claw et Config/Boss.Sword : annonce, coincé, retour
export type StrikeKey = {
	Time: number,
	Ease: string,
	At: string,
	Lean: number,
	Rise: number,
	Nod: number,
	Aim: number,
	Power: number,
	Shake: number,
	Along: number?,
	High: number?,
	Tilt: number?,
}
BossScene.Strikes = {
	Claw = {
		Seconds = 4.2,
		Impact = 1.2,
		Free = 3.4,
		Palm = Vector3.new(20, 10.8, -14), -- du sol, sous le milieu de la main, jusqu'au poignet
		Fingers = Vector3.new(-0.82, 0, 0.57), -- vers où pointent les doigts, main posée
		Keys = {
			{ Time = 0, Ease = "In", At = "Rest", Lean = 0, Rise = 0, Nod = 0, Aim = 0, Power = 0, Shake = 0 },
			{
				Time = 0.35,
				Ease = "Out",
				At = "Over",
				Lean = -8,
				Rise = 3,
				Nod = -3,
				Aim = 0.6,
				Power = 0.5,
				Shake = 0,
				Along = 0.35,
				High = 38,
				Tilt = 48,
			},
			{
				Time = 0.75,
				Ease = "InOut",
				At = "Over",
				Lean = -11,
				Rise = 5,
				Nod = 0,
				Aim = 1,
				Power = 0.8,
				Shake = 0,
				Along = 0.6,
				High = 44,
				Tilt = 60,
			},
			{
				Time = 1.02,
				Ease = "InOut",
				At = "Over",
				Lean = -12,
				Rise = 6,
				Nod = 0,
				Aim = 1,
				Power = 1,
				Shake = 0.3,
				Along = 0.65,
				High = 46,
				Tilt = 66,
			},
			{ Time = 1.2, Ease = "In", At = "Down", Lean = 9, Rise = -4, Nod = 6, Aim = 1, Power = 1, Shake = 1 },
			{
				Time = 1.35,
				Ease = "Out",
				At = "Down",
				Lean = 12,
				Rise = -6,
				Nod = 8,
				Aim = 0.9,
				Power = 0.5,
				Shake = 0.8,
			},
			{
				Time = 1.7,
				Ease = "InOut",
				At = "Down",
				Lean = 8,
				Rise = -2,
				Nod = 6,
				Aim = 0.8,
				Power = 0.1,
				Shake = 0.15,
			},
			{
				Time = 2.1,
				Ease = "InOut",
				At = "Down",
				Lean = 2,
				Rise = 2,
				Nod = 8,
				Aim = 0.8,
				Power = 0.3,
				Shake = 0.5,
			},
			{ Time = 2.3, Ease = "In", At = "Down", Lean = 8, Rise = -2, Nod = 6, Aim = 0.8, Power = 0.1, Shake = 0.1 },
			{
				Time = 2.75,
				Ease = "InOut",
				At = "Down",
				Lean = 0,
				Rise = 3,
				Nod = 8,
				Aim = 0.7,
				Power = 0.4,
				Shake = 0.7,
			},
			{
				Time = 2.93,
				Ease = "In",
				At = "Down",
				Lean = 7,
				Rise = -1,
				Nod = 6,
				Aim = 0.6,
				Power = 0.1,
				Shake = 0.1,
			},
			{
				Time = 3.4,
				Ease = "InOut",
				At = "Down",
				Lean = -3,
				Rise = 5,
				Nod = 4,
				Aim = 0.5,
				Power = 0.6,
				Shake = 0.9,
			},
			{
				Time = 3.75,
				Ease = "InOut",
				At = "Over",
				Lean = -6,
				Rise = 4,
				Nod = 0,
				Aim = 0.3,
				Power = 0.2,
				Shake = 0.2,
				Along = 0.5,
				High = 21,
				Tilt = 26,
			},
			{ Time = 4.2, Ease = "InOut", At = "Rest", Lean = 0, Rise = 0, Nod = 0, Aim = 0, Power = 0, Shake = 0 },
		} :: { StrikeKey },
	},
	Sword = {
		Seconds = 3.95,
		Impact = 0.95,
		Free = 3.15,
		Raised = Vector3.new(-66, 106, -46), -- poignée, au-dessus de la tête
		Back = 0.36, -- la pointe part en arrière avant de tomber
		Length = 71.4, -- de la poignée à la pointe
		Reach = 27, -- du milieu de la zone jusqu'à la pointe
		Grip = 11, -- hauteurs, une fois abattue
		Tip = -1.5,
		Elbow = Vector3.new(-1, 0.3, 0),
		Keys = {
			{ Time = 0, Ease = "In", At = "Rest", Lean = 0, Rise = 0, Nod = 0, Aim = 0, Power = 0, Shake = 0 },
			{
				Time = 0.42,
				Ease = "Out",
				At = "Over",
				Lean = -8,
				Rise = 4,
				Nod = -2,
				Aim = 0.8,
				Power = 0.6,
				Shake = 0,
			},
			{
				Time = 0.72,
				Ease = "InOut",
				At = "Over",
				Lean = -12,
				Rise = 6,
				Nod = 0,
				Aim = 1,
				Power = 1,
				Shake = 0.3,
			},
			{ Time = 0.95, Ease = "In", At = "Down", Lean = 8, Rise = -4, Nod = 8, Aim = 1, Power = 1, Shake = 1 },
			{
				Time = 1.1,
				Ease = "Out",
				At = "Down",
				Lean = 11,
				Rise = -6,
				Nod = 9,
				Aim = 0.9,
				Power = 0.5,
				Shake = 0.8,
			},
			{
				Time = 1.45,
				Ease = "InOut",
				At = "Down",
				Lean = 7,
				Rise = -2,
				Nod = 7,
				Aim = 0.8,
				Power = 0.1,
				Shake = 0.15,
			},
			{
				Time = 1.9,
				Ease = "InOut",
				At = "Down",
				Lean = 1,
				Rise = 2,
				Nod = 8,
				Aim = 0.8,
				Power = 0.3,
				Shake = 0.5,
			},
			{
				Time = 2.08,
				Ease = "In",
				At = "Down",
				Lean = 7,
				Rise = -2,
				Nod = 7,
				Aim = 0.8,
				Power = 0.1,
				Shake = 0.1,
			},
			{
				Time = 2.55,
				Ease = "InOut",
				At = "Down",
				Lean = 0,
				Rise = 3,
				Nod = 8,
				Aim = 0.7,
				Power = 0.4,
				Shake = 0.7,
			},
			{
				Time = 2.73,
				Ease = "In",
				At = "Down",
				Lean = 6,
				Rise = -1,
				Nod = 6,
				Aim = 0.6,
				Power = 0.1,
				Shake = 0.1,
			},
			{
				Time = 3.15,
				Ease = "InOut",
				At = "Down",
				Lean = -3,
				Rise = 4,
				Nod = 4,
				Aim = 0.5,
				Power = 0.6,
				Shake = 0.9,
			},
			{ Time = 3.95, Ease = "InOut", At = "Rest", Lean = 0, Rise = 0, Nod = 0, Aim = 0, Power = 0, Shake = 0 },
		} :: { StrikeKey },
	},
}
-- Le buste se penche, tourne et s'incline juste assez pour que les deux bras atteignent ce qu'ils tiennent
BossScene.Settle = {
	Share = 0.95, -- un bras n'est jamais tendu davantage
	Steps = 12,
	Loose = 40, -- studs : il ne se penche pas pour un bras levé, sauf s'il manque plus que ça
	Lean = { -16, 34 }, -- degrés, au moins et au plus
	Twist = 26,
	Roll = 16,
	Rise = -18, -- studs, au plus bas
	Radian = 60, -- studs qui coûtent autant qu'un radian
	Shy = 0.5, -- il s'incline sur le côté et s'accroupit moins volontiers qu'il ne se penche
	Damp = 0.05,
	Look = 34,
}

-- Coup reçu : un petit recul ajouté au geste en cours. Degrés pour une force de 1
BossScene.Flinch =
	{ Lean = -1.6, Nod = -5, Roll = 1.2, Shake = 0.9, Power = 0.7, Fade = 0.11, Beat = 21, Seconds = 0.6, Most = 1.8 }

return BossScene
