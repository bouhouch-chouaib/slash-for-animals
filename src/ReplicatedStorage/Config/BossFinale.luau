--!strict
-- La fin du boss du Nouvel An, après l'explosion du titan (doc 14 §5) : le joueur s'essuie le front, l'Œuf 2027 lui descend du
-- ciel, l'arène se brise, il tombe jusqu'au lobby, sonné ; son œuf, géant, est planté dans le sol ; il le casse à l'épée et
-- une roue de six médaillons en choisit l'animal. Jouée par BossController/Finale.
--
-- Plans de l'arène : repère du centre de son sol. Plans du lobby : repère de `Lobby`, devant la base du joueur, au sol.
-- Dans les deux, la caméra est vers +Z et regarde vers -Z. Durées en secondes, distances en studs, angles en degrés.
-- Poses : voir BossController/Puppet.

local BossFx = require(script.Parent.BossFx)

local V = Vector3.new

export type View = { Time: number, From: Vector3, To: Vector3, Fov: number, Roll: number?, Ease: string? }

local BossFinale = {}

----------------------------------------------------------------------------------------------------
-- Les acteurs

-- Le corps type pour lequel les poses sont écrites : hauteur du milieu de la tête, épaule depuis la taille, longueur du bras.
-- Chaque avatar est mis à cette taille
BossFinale.Body = { Head = 5.64, Shoulder = V(1.36, 1.62, 0), Arm = 2.07 }

-- Debout, les bras le long du corps
BossFinale.Rest = {
	Hips = V(0, 0, 0),
	Sink = V(0, 0, 0),
	Waist = V(0, 0, 0),
	Neck = V(0, 0, 0),
	LegR = V(0, 0, 3),
	LegL = V(0, 0, -3),
	KneeR = V(-3, 0, 0),
	KneeL = V(-3, 0, 0),
	FootR = V(0, 0, 0),
	FootL = V(0, 0, 0),
	HandR = V(1.55, -0.36, -0.05),
	HandL = V(-1.55, -0.36, -0.05),
	PoleR = V(0.3, 0, 1),
	PoleL = V(-0.3, 0, 1),
} :: { [string]: Vector3 }

-- Ce qui suit le mouvement avec un peu de retard
BossFinale.Lag = { Neck = 0.07, HandR = 0.04, HandL = 0.05, KneeR = 0.03, KneeL = 0.03 } :: { [string]: number }
BossFinale.Breath = { Speed = 2.6, Chest = 1.6, Hand = 0.03 }

-- Têtes de la boutique Roblox et leur expression : seule l'expression jouée fait vraiment sourire
BossFinale.Faces = {
	Smile = { Head = 11163789916, Brows = 11163793818, Mood = 11163856931 },
	Joy = { Head = 12954264879, Brows = 12954261247, Mood = 12954268123 },
	Awe = { Head = 13820744684, Brows = 13820755804, Mood = 13820750032 },
	Dizzy = { Head = 13682077493, Mood = 13682075300 },
} :: { [string]: { Head: number, Brows: number?, Mood: number } }
BossFinale.CastSeconds = 12 -- attente des avatars au plus, depuis la mort du titan ; sans eux, le lobby tout de suite
BossFinale.Others = 3 -- autres joueurs montrés, au plus

----------------------------------------------------------------------------------------------------
-- Effets

-- Même forme que BossFx.Emitters
BossFinale.Emitters = {
	Sweat = {
		Texture = "Spark",
		Size = { { 0, 0.34 }, { 0.7, 0.24 }, { 1, 0 } },
		Life = { 0.5, 0.9 },
		Speed = { 4, 11 },
		Spread = 26,
		Drag = 0.6,
		Fall = 26,
		Along = true,
		Bright = 1.6,
		Tint = Color3.fromRGB(150, 226, 255),
	},
	-- Poussière d'or qui descend dans la lumière
	Glitter = {
		Texture = "Contact",
		Size = { { 0, 0 }, { 0.2, 1.1 }, { 0.6, 0.7 }, { 1, 0 } },
		Life = { 2, 3.6 },
		Speed = { 3, 8 },
		Spread = 20,
		Drag = 0,
		Fall = 1.5,
		Turn = 90,
		Bright = 1.5,
		Colors = { "White", "Light" },
	},
	-- Éclats autour de l'œuf
	Twinkle = {
		Texture = "Contact",
		Size = { { 0, 0 }, { 0.3, 1 }, { 1, 0 } },
		Life = { 0.4, 0.9 },
		Speed = { 0.4, 2 },
		Spread = 180,
		Turn = 140,
		Bright = 1.4,
		Colors = { "White", "Light" },
	},
	Dust = {
		Texture = "Steam",
		Sheet = "OneShot",
		Size = { { 0, 1.6 }, { 0.4, 3.6 }, { 1, 5 } },
		Life = { 0.7, 1.5 },
		Speed = { 8, 20 },
		Spread = 75,
		Drag = 2.4,
		Fall = -1,
		Lit = true,
		Tint = Color3.fromRGB(236, 218, 186),
	},
	Rush = { -- l'air qui file pendant la chute
		Texture = "Spark",
		Size = { { 0, 0.5 }, { 1, 0.3 } },
		Squash = 2.4,
		Life = { 0.25, 0.45 },
		Speed = { 110, 160 },
		Spread = 3,
		Along = true,
		Bright = 1.2,
		Colors = { "White", "White" },
	},
	Confetti = {
		Texture = "Spark",
		Size = { { 0, 1.6 }, { 0.7, 1.1 }, { 1, 0 } },
		Life = { 1.2, 2.4 },
		Speed = { 22, 52 },
		Spread = 70,
		Drag = 1.6,
		Fall = 20,
		Along = true,
		Bright = 1.8,
		Colors = { "Light", "Ember" },
	},
} :: { [string]: any }

-- Lumière qui descend du ciel : deux rubans l'un dans l'autre, qui tournent face à la caméra
BossFinale.Ray = {
	Color = Color3.fromRGB(255, 222, 150),
	Core = Color3.fromRGB(255, 244, 214),
	Wide = 9,
	Thin = 4,
	Top = 0.62, -- largeur en haut, en part de celle du bas
	Fade = 0.42,
	CoreFade = 0.24,
	Light = { Range = 30, Bright = 0.7 },
	Shine = 1,
}

BossFinale.Egg = {
	Unit = 1.25, -- échelle du modèle (8 studs de haut) pour une échelle de 1 ici
	NimbusSpin = 9, -- degrés par seconde
	HaloBob = 0.18,
	Glow = { Color = Color3.fromRGB(255, 214, 120), Range = 4.2, Bright = 0.35 },
}

----------------------------------------------------------------------------------------------------
-- 1 à 4 : dans l'arène

BossFinale.Shots = {
	{ Name = "Brow", Seconds = 4.2 },
	{ Name = "Gift", Seconds = 5 },
	{ Name = "Hold", Seconds = 3.1 },
	{ Name = "Break", Seconds = 4.4 },
}
BossFinale.ArenaSeconds = 0 -- leur somme : le serveur garde l'arène jusque-là
for _, shot in BossFinale.Shots do
	BossFinale.ArenaSeconds += shot.Seconds
end
BossFinale.LeaveAt = 2.2 -- dans le dernier plan : on demande déjà le lobby, il se charge pendant la chute

BossFinale.Views = {
	Brow = {
		{ Time = 0, From = V(-14.3, 3.9, 45), To = V(-16.9, 4.8, 34), Fov = 31 },
		{ Time = 4.2, From = V(-16, 4, 43), To = V(-17.3, 5.1, 34), Fov = 27, Ease = "Smooth" },
	},
	Gift = {
		{ Time = 0, From = V(1, 5.4, 47), To = V(0, 7, 0), Fov = 51.5 },
		{ Time = 2.6, From = V(1, 2.8, 56), To = V(1, 19, 0), Fov = 51.5 },
		{ Time = 5, From = V(1, 2.4, 60), To = V(1, 20.5, 0), Fov = 50 },
	},
	Hold = {
		{ Time = 0, From = V(-4.4, 5.9, 38.4), To = V(0, 5.3, 27), Fov = 29, Roll = -3 },
		{ Time = 1.5, From = V(-3.4, 5.6, 36.6), To = V(0, 4.5, 27), Fov = 26.5, Roll = -3 },
		{ Time = 3.1, From = V(-2.8, 5.4, 35.4), To = V(0, 4.4, 27), Fov = 26, Roll = -2 },
	},
	Break = {
		{ Time = 0, From = V(-1.5, 16, 78), To = V(0, 2, 40), Fov = 46, Roll = 2 },
		{ Time = 0.6, From = V(-1.5, 15, 79), To = V(0, 2, 42), Fov = 47, Roll = 3 },
		{ Time = 3, From = V(-3, 11, 81), To = V(-2.5, 3, 52), Fov = 42, Roll = 6 },
		{ Time = 4.4, From = V(-3, 9, 83), To = V(-3.5, -8, 62), Fov = 42, Roll = 9 },
	},
} :: { [string]: { View } }

-- Net sur le sujet, flou derrière : distance, zone nette, force au loin
BossFinale.Focus = {
	Brow = { Distance = 10, Radius = 9, Far = 0.32 },
	Hold = { Distance = 10, Radius = 8, Far = 0.45 },
	Dazed = { Distance = 11, Radius = 9, Far = 0.3 },
} :: { [string]: { Distance: number, Radius: number, Far: number } }

-- 1. Il souffle, s'essuie le front d'un revers, et sourit
local HIP = V(-1.95, 0.3, -0.45)
local HIP_POLE = V(-1, 0.1, 0.75)
BossFinale.Brow = {
	At = V(-20, 0, 34),
	Turn = 16,
	Flick = 1.95, -- la sueur part
	Keys = {
		{
			Time = 0,
			Pose = {
				Waist = V(-15, 0, 0),
				Neck = V(-16, 0, 0),
				LegR = V(0, 0, 8),
				LegL = V(0, 0, -7),
				HandL = HIP,
				PoleL = HIP_POLE,
			},
		},
		{ Time = 0.35, Pose = { Waist = V(-17, -4, 0), HandR = V(1.75, -0.2, -0.3), Neck = V(-18, -4, 0) } },
		{
			Time = 0.95,
			Pose = {
				Waist = V(1, 7, 3),
				Neck = V(2, 12, -6),
				HandR = V(-0.45, 2.95, -1.05),
				PoleR = V(1, 0.5, -0.45),
			},
		},
		{
			Time = 1.7,
			Pose = {
				Waist = V(4, -7, -3),
				Neck = V(8, -8, 8),
				HandR = V(0.95, 3, -0.95),
				PoleR = V(1, 0.6, -0.1),
			},
		},
		{
			Time = 1.98,
			Ease = "Out",
			Pose = { Waist = V(-2, -13, -2), HandR = V(2.45, 1.2, -0.9), PoleR = V(0.6, -0.2, 0.9) },
		},
		{
			Time = 2.55,
			Pose = { Waist = V(3, 0, 3), Neck = V(4, 4, 6), HandR = V(1.65, -0.3, -0.1), PoleR = V(0.4, 0, 1) },
		},
		-- Un petit rire : les épaules sautent
		{ Time = 2.8, Pose = { Sink = V(0, -0.1, 0), Waist = V(-2, 0, 2) } },
		{ Time = 3, Pose = { Sink = V(0, 0, 0), Waist = V(3, 0, 3), Neck = V(6, 4, 7) } },
		-- Une lumière, au-dessus
		{ Time = 3.55, Pose = { Neck = V(6, 4, 7) } },
		{ Time = 4.1, Ease = "Out", Pose = { Neck = V(27, -4, 2), Waist = V(7, 0, 0) } },
	},
}

-- Le ciel derrière lui : même forme que BossFx.Fireworks, plus petit et plus bas
BossFinale.Sky = {
	Scale = 0.3,
	Rise = 0.45,
	Low = -20,
	Bouquets = {
		{ 0.1, V(-70, 40, -185), "Blue" },
		{ 0.35, V(14, 30, -185), "Purple" },
		{ 0.75, V(-104, 26, -185), "Gold" },
		{ 1.15, V(-30, 50, -185), "Purple" },
		{ 1.5, V(-78, 20, -185), "Gold" },
		{ 1.9, V(18, 46, -185), "Purple" },
		{ 2.3, V(-58, 44, -185), "Gold" },
		{ 2.7, V(-112, 42, -185), "Blue" },
		{ 3.1, V(8, 24, -185), "Gold" },
		{ 3.5, V(-84, 34, -185), "Blue" },
	},
	Count = 70,
	Year = {
		Digits = BossFx.Fireworks.Year.Digits,
		Shapes = BossFx.Fireworks.Year.Shapes,
		Centre = V(-33, 28, -190),
		Step = 3.1,
		Gap = 5,
		Middle = 5,
		Size = 2.5,
		Time = 0.15,
		Open = 0.5,
		Hold = 8,
		Fade = 0.9,
	},
}

-- 2. Un rayon et un œuf pour chacun. Places : le joueur d'abord
BossFinale.Gift = {
	Spots = {
		{ At = V(-7.5, 0, 29), Turn = 4, High = 8.6 },
		{ At = V(8.5, 0, 27), Turn = -8, High = 11.5 },
		{ At = V(-23, 0, 17), Turn = 10, High = 13 },
		{ At = V(25, 0, 15), Turn = -14, High = 15.5 },
	},
	Alone = { At = V(-1, 0, 29), Turn = 2, High = 9.4 }, -- seul dans l'arène : au milieu
	Beside = 0.14, -- chacun un peu après l'autre
	Melt = { From = 0.1, To = 1.3, High = 62 }, -- l'épée du titan se dissout, et ses étincelles montent au ciel
	Ray = { From = 0.5, Open = 0.7, Top = 95, Aside = 5 },
	Egg = { Scale = 0.5, Nimbus = 0.66, From = 0.7, To = 4.7, Top = 66, Spin = 380, Sway = 0.8 },
	Clouds = { Count = 14, High = 86, Reach = 95, Size = 0.17, Color = "#B9BEF2", Lit = "#FFE3A8" },
	Keys = {
		{ Time = 0, Pose = { Neck = V(0, 0, 0) } },
		{ Time = 0.25, Pose = { Neck = V(-4, 0, 0) } },
		{ Time = 0.8, Ease = "Back", Pose = { Neck = V(32, 0, 0), Waist = V(9, 0, 0) } },
		{ Time = 1.5, Pose = { HandR = V(1.6, -0.3, -0.2), HandL = V(-1.6, -0.3, -0.2) } },
		{
			Time = 2.9,
			Pose = {
				Neck = V(34, 0, 0),
				Waist = V(10, 0, 0),
				HandR = V(1.75, 3.1, -1.05),
				HandL = V(-1.75, 3.1, -1.05),
				PoleR = V(1, 0, 0.2),
				PoleL = V(-1, 0, 0.2),
			},
		},
		{
			Time = 4.8,
			Pose = {
				Neck = V(28, 0, 0),
				LegR = V(4, 0, 4),
				HandR = V(1.25, 3.3, -1.3),
				HandL = V(-1.25, 3.3, -1.3),
			},
		},
	} :: { any },
}

-- 3. Il le serre dans ses bras. `Path` : place de l'œuf depuis ses pieds
local HUG_R = V(0.98, 0.5, -1.95)
local HUG_L = V(-0.98, 0.36, -2)
BossFinale.Hold = {
	At = V(0, 0, 26),
	Scale = 0.27,
	Land = 1, -- l'œuf touche ses mains
	Rumble = 2.25, -- l'arène gronde
	Path = {
		{ Time = 0, At = V(0.1, 5.6, -2.5), Turn = V(6, -50, 6) },
		{ Time = 1, Ease = "In", At = V(0, 2.05, -2.45), Turn = V(6, 0, 2) },
		{ Time = 1.16, Ease = "Out", At = V(0, 1.7, -2.4), Turn = V(10, 4, 0) },
		{ Time = 1.55, At = V(0, 2.1, -2.12), Turn = V(9, 0, -4) },
		{ Time = 3.1, At = V(0, 2.1, -2.12), Turn = V(9, -3, 4) },
	},
	Keys = {
		{
			Time = 0,
			Pose = {
				Neck = V(22, 0, 0),
				Waist = V(6, 0, 0),
				HandR = V(1.05, 2.3, -1.7),
				HandL = V(-1.05, 2.3, -1.7),
				PoleR = V(1, -0.5, 0.1),
				PoleL = V(-1, -0.5, 0.1),
			},
		},
		{
			Time = 1,
			Ease = "In",
			Pose = {
				Neck = V(-8, 0, 0),
				Waist = V(-3, 0, 0),
				HandR = V(1.05, 0.1, -1.65),
				HandL = V(-1.05, 0.1, -1.65),
				PoleR = V(1, -0.8, 0.4),
				PoleL = V(-1, -0.8, 0.4),
			},
		},
		-- Il plie sous le poids
		{
			Time = 1.16,
			Ease = "Out",
			Pose = {
				Sink = V(0, -0.3, 0),
				LegR = V(24, 0, 5),
				LegL = V(24, 0, -5),
				KneeR = V(-46, 0, 0),
				KneeL = V(-46, 0, 0),
				FootR = V(22, 0, 0),
				FootL = V(22, 0, 0),
				Waist = V(-13, 0, 0),
				Neck = V(-16, 0, 0),
				HandR = V(1, -0.35, -1.55),
				HandL = V(-1, -0.35, -1.55),
			},
		},
		-- Puis il l'embrasse
		{
			Time = 1.6,
			Ease = "Back",
			Pose = {
				Sink = V(0, 0, 0),
				LegR = V(0, 0, 4),
				LegL = V(0, 0, -4),
				KneeR = V(-3, 0, 0),
				KneeL = V(-3, 0, 0),
				FootR = V(0, 0, 0),
				FootL = V(0, 0, 0),
				Waist = V(5, 0, 3),
				Neck = V(-6, -10, -12),
				HandR = HUG_R,
				HandL = HUG_L,
				PoleR = V(1, -0.2, 0),
				PoleL = V(-1, -0.2, 0),
			},
		},
		{ Time = 1.95, Pose = { Waist = V(3, 5, -3), Neck = V(-4, 8, 8) } },
		{ Time = 2.25, Pose = { Waist = V(4, -3, 2), Neck = V(-5, -6, -8) } },
		-- Le sol gronde : il se fige et regarde ses pieds
		{ Time = 2.5, Ease = "Out", Pose = { Neck = V(4, 26, 0), Waist = V(0, 6, 0) } },
		{ Time = 2.95, Ease = "Out", Pose = { Neck = V(-20, -18, 0), LegR = V(0, 0, 10), LegL = V(0, 0, -10) } },
	} :: { any },
}

-- 4. L'arène se brise
BossFinale.Break = {
	Crack = 0.1, -- la lumière sort des dalles
	At = 0.55, -- elles sautent
	Slow = { From = 0.95, To = 3.2, Speed = 0.3 }, -- au ralenti quand les joueurs passent devant la caméra
	Spread = 0.4, -- du centre au bord
	Late = 0.22,
	Up = { 10, 34 },
	Out = { 5, 17 },
	Fall = 62,
	Spin = 105,
	Rocks = { Count = 46, Size = { 0.12, 0.42 }, Reach = 50 },
	Rays = 7,
	Scale = 0.28, -- l'œuf dans leurs bras
	-- Milieu du corps, et rotation. Le joueur d'abord
	Paths = {
		{
			{ Time = 0, At = V(-7, 3, 38), Turn = V(0, 6, 0) },
			{ Time = 0.55, At = V(-7, 3, 38), Turn = V(0, 6, 0) },
			{ Time = 1.05, Ease = "Out", At = V(-7.6, 10, 50), Turn = V(-10, 12, -6) },
			{ Time = 3.2, Ease = "Linear", At = V(-7.6, 6.2, 63), Turn = V(-26, 18, -16) },
			{ Time = 4.4, Ease = "In", At = V(-8.5, -26, 72), Turn = V(-64, 40, -40) },
		},
		{
			{ Time = 0, At = V(5, 3, 41), Turn = V(0, -6, 0) },
			{ Time = 0.55, At = V(5, 3, 41), Turn = V(0, -6, 0) },
			{ Time = 1.05, Ease = "Out", At = V(5.4, 7.5, 53), Turn = V(-12, -6, 6) },
			{ Time = 3.2, Ease = "Linear", At = V(5.5, 2.6, 66), Turn = V(-32, -14, 14) },
			{ Time = 4.4, Ease = "In", At = V(6.2, -28, 74), Turn = V(-70, -30, 36) },
		},
		{
			{ Time = 0, At = V(-18, 3, 30), Turn = V(0, 14, 0) },
			{ Time = 0.6, At = V(-18, 3, 30), Turn = V(0, 14, 0) },
			{ Time = 1.15, Ease = "Out", At = V(-20.5, 12.5, 37), Turn = V(-12, 18, 8) },
			{ Time = 3.2, Ease = "Linear", At = V(-22.5, 9, 46), Turn = V(-32, 26, 22) },
			{ Time = 4.4, Ease = "In", At = V(-24, -20, 54), Turn = V(-60, 40, 44) },
		},
		{
			{ Time = 0, At = V(14, 3, 34), Turn = V(0, -14, 0) },
			{ Time = 0.6, At = V(14, 3, 34), Turn = V(0, -14, 0) },
			{ Time = 1.1, Ease = "Out", At = V(15, 11, 44), Turn = V(-8, -18, -10) },
			{ Time = 3.2, Ease = "Linear", At = V(15.8, 7.6, 54), Turn = V(-20, -26, -26) },
			{ Time = 4.4, Ease = "In", At = V(17, -22, 60), Turn = V(-50, -40, -50) },
		},
	},
	Keys = {
		{
			Time = 0,
			Pose = {
				Neck = V(-18, 0, 0),
				LegR = V(4, 0, 9),
				LegL = V(-4, 0, -9),
				HandR = HUG_R,
				HandL = HUG_L,
				PoleR = V(1, -0.2, 0),
				PoleL = V(-1, -0.2, 0),
			},
		},
		{
			Time = 0.5,
			Pose = { Neck = V(-18, 14, 0), Waist = V(-6, 0, 0), KneeR = V(-14, 0, 0), KneeL = V(-14, 0, 0) },
		},
		{
			Time = 1,
			Ease = "Out",
			Pose = {
				Neck = V(-4, 0, 8),
				Waist = V(-12, 0, 0),
				LegR = V(52, 0, 8),
				LegL = V(-24, 0, -8),
				KneeR = V(-64, 0, 0),
				KneeL = V(-40, 0, 0),
			},
		},
		{
			Time = 3.1,
			Pose = {
				Neck = V(6, 8, 4),
				Waist = V(-4, 0, 4),
				LegR = V(26, 0, 8),
				LegL = V(-24, 0, -10),
				KneeR = V(-50, 0, 0),
				KneeL = V(-34, 0, 0),
			},
		},
		{ Time = 4.4, Pose = { LegR = V(-20, 0, 8), LegL = V(34, 0, -10), Neck = V(20, 0, 0) } },
	} :: { any },
	Flail = 7, -- les jambes battent (degrés)
}

----------------------------------------------------------------------------------------------------
-- 5 : la chute jusqu'au lobby

BossFinale.Lobby = {
	Z = 38, -- la scène, devant la rangée de bases
	Most = 78, -- jamais plus près des murs de côté
	Hide = 200, -- joueurs cachés autour
}
BossFinale.Dive = {
	Seconds = 4,
	Wait = 6, -- attente du lobby au plus, sous le voile blanc
	Top = 330, -- hauteur de départ
	Low = 26,
	Views = {
		{ Time = 0, From = V(3.4, 13.5, 3), To = V(0, 0, -0.9), Fov = 44, Roll = -20 },
		{ Time = 2.6, From = V(2.2, 11, 2), To = V(0, 0, -0.9), Fov = 42.5, Roll = -10 },
		{ Time = 4, From = V(1.4, 13, 2.4), To = V(0, -3, -1), Fov = 58, Roll = 0 },
	},
	Turn = V(-62, 0, 16),
	Scale = 0.28,
	Slip = 2.75, -- l'œuf lui échappe et grossit
	Away = V(1.5, -17, -5),
	Grown = 1.05,
	Clouds = { Count = 26, Every = 26, Reach = { 13, 62 }, Size = { 0.05, 0.13 } },
	Shiver = 5,
	Keys = {
		{
			Time = 0,
			Pose = {
				Neck = V(8, 6, 4),
				LegR = V(46, 0, 8),
				LegL = V(-8, 0, -14),
				KneeR = V(-70, 0, 0),
				KneeL = V(-34, 0, 0),
				HandR = HUG_R,
				HandL = HUG_L,
				PoleR = V(1, -0.2, 0),
				PoleL = V(-1, -0.2, 0),
			},
		},
		{ Time = 1.4, Pose = { LegR = V(18, 0, 10), LegL = V(30, 0, -8), KneeR = V(-46, 0, 0), KneeL = V(-62, 0, 0) } },
		{ Time = 2.7, Pose = { LegR = V(40, 0, 8), LegL = V(0, 0, -14), HandR = HUG_R, HandL = HUG_L } },
		-- Les bras tendus vers lui
		{
			Time = 3.05,
			Ease = "Back",
			Pose = {
				HandR = V(1.1, 2.2, -1.85),
				HandL = V(-1.1, 2, -1.85),
				PoleR = V(1, -0.6, 0),
				PoleL = V(-1, -0.6, 0),
				Neck = V(-14, 0, 0),
				LegR = V(-22, 0, 14),
				LegL = V(-14, 0, -14),
				KneeR = V(-20, 0, 0),
				KneeL = V(-30, 0, 0),
			},
		},
	} :: { any },
}

----------------------------------------------------------------------------------------------------
-- 6 et 7 : sonné, puis son œuf

BossFinale.Seat = V(-3, 0, 2)
BossFinale.SeatTurn = 28 -- tourné vers la caméra, dos à son œuf
BossFinale.Crater = {
	Radius = 4.6,
	Clods = 22,
	Earth = { "#8A5A34", "#74492A" }, -- les autres mottes ont la couleur du sol
}
BossFinale.Giant = {
	At = V(11, -2.6, -15),
	Turn = V(0, -12, -9),
	Scale = 2.2,
	Nimbus = 0.8,
	Crater = 10.5,
	Clods = 24,
}
local SIT = {
	Hips = V(14, 0, 0),
	Sink = V(0, -2.3, 0),
	LegR = V(76, 0, 14),
	LegL = V(72, 0, -16),
	KneeR = V(-6, 0, 0),
	KneeL = V(-14, 0, 0),
	HandR = V(1.75, -0.35, 1.1),
	HandL = V(-1.75, -0.35, 1.05),
	PoleR = V(0.6, 0.4, 1),
	PoleL = V(-0.6, 0.4, 1),
}
BossFinale.Dazed = {
	Seconds = 3.6,
	Views = {
		{ Time = 0, From = V(6.6, 5.6, 11.4), To = V(-3, 2.9, 2), Fov = 36 },
		{ Time = 0.5, From = V(6.4, 4.8, 10.8), To = V(-3, 3.1, 2), Fov = 32 },
		{ Time = 3.6, From = V(5.6, 4.4, 10.4), To = V(-3, 3.4, 2), Fov = 29 },
	},
	Stars = { Count = 5, Radius = 1.4, Size = 0.5, Lift = 1.2, Speed = 210, Tip = 14 },
	Wobble = { Speed = 3.2, Side = 13, Turn = 12, Back = 6 },
	Until = 2.9, -- il reprend ses esprits
	Keys = {
		{ Time = 0, Pose = SIT },
		{ Time = 0.001, Pose = { Waist = V(-30, 0, 0), Neck = V(-30, 0, 0) } },
		{ Time = 0.45, Ease = "Out", Pose = { Waist = V(9, 0, 0), Neck = V(12, 0, 0) } },
		{ Time = 0.9, Pose = { Waist = V(4, 0, 0), Neck = V(4, 0, 0) } },
		{ Time = 2.8, Pose = { Neck = V(4, 0, 0) } },
		-- Il secoue la tête
		{ Time = 2.95, Pose = { Neck = V(-4, 26, 0) } },
		{ Time = 3.12, Pose = { Neck = V(-4, -26, 0) } },
		{ Time = 3.28, Pose = { Neck = V(-2, 18, 0) } },
		{ Time = 3.45, Pose = { Neck = V(0, 0, 0) } },
	} :: { any },
}
BossFinale.Find = {
	Seconds = 3.9,
	Views = {
		{ Time = 0, From = V(5.4, 4.3, 10.6), To = V(-3, 3.4, 2), Fov = 30, Roll = 0 },
		{ Time = 0.85, From = V(5.2, 4, 11), To = V(-3, 3.5, 2), Fov = 30, Roll = 0 },
		{ Time = 1.9, From = V(1.8, 2.7, 12.6), To = V(3.6, 9.2, -15), Fov = 60, Roll = -3 },
		{ Time = 3.9, From = V(1, 2.3, 14.2), To = V(3.6, 10, -15), Fov = 60, Roll = -3 },
	},
	Turns = 0.8, -- sa tête part
	Keys = {
		{ Time = 0, Pose = SIT },
		{ Time = 0.001, Pose = { Neck = V(0, -14, 0) } },
		{ Time = 0.3, Pose = { Neck = V(2, -18, 0) } },
		-- Un coup d'œil, puis il se fige
		{ Time = 0.7, Pose = { Neck = V(0, -10, 0) } },
		{ Time = 1.1, Ease = "Back", Pose = { Neck = V(8, 62, 0), Waist = V(4, 24, 0) } },
		{ Time = 1.9, Pose = { Neck = V(10, 62, 0) } },
		-- Il lève les yeux jusqu'en haut
		{
			Time = 2.7,
			Pose = { Neck = V(30, 64, 0), Waist = V(9, 28, 0), HandR = V(1.4, 0.2, -0.7), PoleR = V(1, 0, 0.6) },
		},
	} :: { any },
}

----------------------------------------------------------------------------------------------------
-- 8 : il le casse

BossFinale.Strike = {
	Hits = 3, -- neuf éclats, trois par coup
	Gap = 0.45,
	Delay = 0.13, -- de l'appui au choc
	Start = V(-2, 0, 2), -- où il se relève
	Reach = 22, -- du milieu de l'œuf
	Solid = 10.5, -- rayon où il ne passe pas
	Alone = 25, -- s'il ne fait rien, l'œuf se casse tout seul
	Aim = { Distance = 13, High = 5, Fov = 72 }, -- la caméra derrière lui, vers l'œuf
	Wobble = { 5, 8, 12 },
	Shake = { 0.5, 0.8, 1.3 },
}

----------------------------------------------------------------------------------------------------
-- 9 : l'éclosion

BossFinale.Wheel = {
	Canvas = 320, -- pixels de l'image d'un médaillon ; son animal en prend cette part :
	Portrait = 0.8,
	Centre = V(0, 15.6, 3), -- depuis le pied de l'œuf
	Radius = 8.3,
	Medal = 1, -- échelle
	Nimbus = 1.1,
	Tremble = 1.3, -- l'œuf tremble…
	Burst = 1.45, -- …et éclate
	Open = 0.7,
	Spin = 4.1, -- secondes de rotation
	Turns = 5,
	Stop = 6.1, -- arrêtée
	Grow = 1.55, -- le médaillon choisi
	Reveal = 7, -- l'animal en sort
	Land = 7.55,
	Name = 8, -- sa fiche : nom, rareté, revenu
	Seconds = 11.2,
	Views = {
		{ Time = 0, From = V(-6, 3.4, 26), To = V(0, 9, 0), Fov = 50, Roll = -2 },
		{ Time = 1.4, From = V(-5, 3.2, 24), To = V(0, 9.5, 0), Fov = 47, Roll = -2 },
		{ Time = 1.55, From = V(-5, 4, 30), To = V(0, 12, 0), Fov = 56, Roll = -2 },
		{ Time = 5.6, From = V(-1.5, 5, 28.5), To = V(0, 13.6, 0), Fov = 50, Roll = 0 },
		{ Time = 6.9, From = V(0, 9, 24), To = V(0, 16.5, 0), Fov = 42, Roll = 0 },
	},
	-- La caméra sur l'animal, en parts de sa taille
	Hero = { Back = 2.3, High = 0.62, Aside = -0.5, Look = 0.5, Fov = 44, Least = 9 },
	-- Le joueur, face à l'œuf, qui se protège de la lumière ; puis à côté de son animal (en parts de sa taille)
	Actor = { At = V(-9.5, 0, 11), Beside = { X = -0.62, Gap = -1.5, Z = 0.2 } },
	Keys = {
		{
			Time = 0,
			Pose = { Neck = V(10, 0, 0), LegR = V(14, 0, 6), LegL = V(-18, 0, -6), KneeL = V(-14, 0, 0) },
		},
		{ Time = 1.4, Pose = { Neck = V(14, 0, 0), Waist = V(3, 0, 0) } },
		{
			Time = 1.62,
			Ease = "Out",
			Pose = {
				HandR = V(0.4, 2.5, -1.35),
				PoleR = V(1, 0.1, -0.2),
				HandL = V(-1.9, 0.1, 0.7),
				Waist = V(12, 14, 0),
				Neck = V(-6, 16, 0),
				LegR = V(26, 0, 6),
				LegL = V(-28, 0, -6),
				KneeR = V(-26, 0, 0),
			},
		},
		{
			Time = 2.9,
			Pose = { HandR = V(1.2, 2.3, -1.5), Waist = V(6, 6, 0), Neck = V(16, 6, 0), KneeR = V(-10, 0, 0) },
		},
		{ Time = 6.9, Pose = { HandR = V(1.5, 0.6, -1.2), Neck = V(20, 0, 0), Waist = V(4, 0, 0) } },
		-- Il saute de joie
		{
			Time = 7.6,
			Pose = {
				Sink = V(0, -0.5, 0),
				LegR = V(38, 0, 6),
				LegL = V(38, 0, -6),
				KneeR = V(-76, 0, 0),
				KneeL = V(-76, 0, 0),
				FootR = V(38, 0, 0),
				FootL = V(38, 0, 0),
				Waist = V(-16, 0, 0),
				Neck = V(6, 0, 0),
				HandR = V(1.8, -0.2, 0.7),
				HandL = V(-1.8, -0.2, 0.7),
				PoleR = V(0.4, 0, 1),
				PoleL = V(-0.4, 0, 1),
			},
		},
		{
			Time = 7.95,
			Ease = "Out",
			Pose = {
				Sink = V(0, 2.6, 0),
				LegR = V(20, 0, 14),
				LegL = V(-16, 0, -14),
				KneeR = V(-60, 0, 0),
				KneeL = V(-50, 0, 0),
				FootR = V(0, 0, 0),
				FootL = V(0, 0, 0),
				Waist = V(12, 0, 0),
				Neck = V(16, 0, 0),
				HandR = V(1.9, 3.5, -0.1),
				HandL = V(-1.9, 3.5, -0.1),
				PoleR = V(1, 0, 0.2),
				PoleL = V(-1, 0, 0.2),
			},
		},
		{
			Time = 8.3,
			Ease = "In",
			Pose = {
				Sink = V(0, 0, 0),
				KneeR = V(-6, 0, 0),
				KneeL = V(-6, 0, 0),
				LegR = V(4, 0, 8),
				LegL = V(-2, 0, -8),
			},
		},
		{ Time = 8.6, Pose = { Waist = V(4, 8, 0), HandR = V(1.9, 3.1, -0.3) } },
		{ Time = 9, Pose = { Waist = V(4, -8, 0), HandR = V(1.7, 3.5, -0.2) } },
		{ Time = 9.4, Pose = { Waist = V(4, 8, 0) } },
	} :: { any },
}
-- La coquille éclate en briques : studs, studs par seconde, secondes
BossFinale.Shell = {
	Count = 70,
	Size = { 0.7, 2 },
	Shards = 3, -- fois les neuf éclats du modèle
	Speed = { 16, 44 },
	Up = 24,
	Fall = 46,
	Seconds = 2.2,
	Colors = { "#FFC72E", "#FFF6DC", "#FF9E1B", "#FFE07A" },
	Glow = Color3.fromRGB(255, 188, 84), -- la lumière qui sort des fissures
}
BossFinale.ScoreSeconds = 8 -- le score, une fois l'animal dans les mains
BossFinale.White = { In = 0.22, Out = 0.6, Color = "#FFF8E6" } -- le voile entre deux mondes

----------------------------------------------------------------------------------------------------
-- Sons (Config/NewYearCues) : plan, puis { nom, seconde, temps jusqu'à l'impact s'il y monte }

BossFinale.Cues = {
	Brow = { { "finale_sky", 0 }, { "finale_wipe", 1.62 }, { "finale_light", 3.5 } },
	Gift = { { "finale_melt", 0.1 }, { "finale_ray", 0.5 }, { "finale_descend", 1.3 } },
	Hold = { { "finale_catch", 0.98 }, { "finale_hug", 1.55 }, { "finale_rumble", 2.25, 1.4 } },
	Break = { { "finale_crack", 0 }, { "finale_shatter", 0.55 }, { "finale_drop", 3.1 } },
	Dive = { { "finale_fall", 0 }, { "finale_reach", 2.7, 1.28 } },
	Dazed = { { "finale_crash", 0 }, { "finale_dizzy", 0.8 }, { "finale_shake", 2.88 } },
	Find = { { "finale_turn", 0.85 }, { "finale_giant", 1.7 } },
	Wheel = {
		{ "finale_tremble", 0, 1.42 },
		{ "finale_burst", 1.45 },
		{ "finale_spin", 2 },
		{ "finale_stop", 6.1, 0.87 },
		{ "finale_reveal", 7 },
		{ "finale_land", 7.55 },
		{ "finale_name", 8 },
	},
} :: { [string]: { any } }
BossFinale.Shakes = {
	Hold = { { 0.99, 0.16, 0.2 }, { 2.25, 0.35, 0.9 } },
	Break = { { 0, 0.5, 0.6 }, { 0.55, 2.4, 1 } },
	Dazed = { { 0, 1.8, 0.7 } },
	Find = { { 1.15, 0.35, 0.4 } },
	Wheel = { { 0.4, 0.4, 1 }, { 1.45, 2, 0.8 }, { 6.1, 0.5, 0.3 }, { 7, 0.9, 0.5 }, { 7.55, 0.9, 0.4 } },
} :: { [string]: { { number } } }
BossFinale.Sounds = {
	Tick = "finale_tick", -- un médaillon passe en haut
	Hits = { "finale_hit_1", "finale_hit_2", "finale_hit_3" },
	Swing = "finale_swing",
}

return BossFinale
