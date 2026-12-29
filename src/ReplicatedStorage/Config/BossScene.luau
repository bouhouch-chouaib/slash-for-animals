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
}
export type Clip = { Seconds: number, Mirror: boolean?, Events: { { Name: string, Time: number } }, Keys: { Key } }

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
} :: { [string]: Clip }

return BossScene
