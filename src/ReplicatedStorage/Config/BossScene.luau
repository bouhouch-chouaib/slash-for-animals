--!strict
-- Mise en scène du boss du Nouvel An (doc 14 §5) : articulations et gestes du Titan de Minuit.
-- Repère : le centre du sol de l'arène, en studs ; le titan est du côté −Z et regarde vers +Z ; sa gauche est +X.
-- Une pose est lue par Shared/BossPose à partir d'un temps : le serveur et les joueurs obtiennent la même.

-- Une épée : où est la poignée, vers où pointe la lame, et de quel côté regarde son cadran
export type Blade = { Grip: Vector3, Point: Vector3, Face: Vector3 }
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
	Power: number?, -- 0 à 1 : lumière de l'épée, des yeux et du cœur
}
export type Clip = { Seconds: number, Events: { { Name: string, Time: number } }, Keys: { Key } }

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

BossScene.Clips = {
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
