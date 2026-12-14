--!strict
-- Poses du mode Lancer (Config/LancerTiers) : du jet sec au bond dans le ciel. Même langage que celles du
-- décollage (Pose dans Config/DashConfig), jouées par DashController/DashPose. Ici Carry = 1 partout : GripAt et
-- Blade sont donnés dans le repère du bassin, donc la lame suit les toupies.
-- Droitier de profil : Turn -75, la poitrine vers la droite du couloir, le bras droit loin derrière.

local DashConfig = require("./DashConfig")

local poses: { [string]: DashConfig.Pose } = {}

local function from(base: string, changes: { [string]: any }): DashConfig.Pose
	return DashConfig.from(base, changes, poses)
end

-- Pendant la machine à chance : de trois quarts, la lame basse derrière lui
poses.Stance = from("Ready", {
	Carry = 1,
	Down = 0.2,
	Lean = 8,
	Turn = -42,
	Waist = { -4, 8, 0 },
	Neck = { 4, 34, 0 },
	LeftShoulder = { 30, 0, -26 },
	LeftElbow = { 58, 0, 0 },
	RightFoot = { X = 0.22, Z = 0.42, Heel = 6 },
	LeftFoot = { X = -0.2, Z = -0.4, Heel = 0 },
	Grip = 1,
	GripAt = { 0.42, -0.72, 0.18 },
	Blade = { 0.75, -0.12, 0.6 },
})
-- …plus bas, les deux mains sur la garde : quelque chose de gros se prépare
poses.DeepStance = from("Stance", {
	Down = 0.36,
	Lean = 16,
	Turn = -56,
	Neck = { 10, 46, 0 },
	RightFoot = { X = 0.3, Z = 0.62, Heel = 16 },
	LeftFoot = { X = -0.26, Z = -0.52, Heel = 0 },
	GripAt = { 0.08, -0.66, -0.16 },
	Second = 1,
	Blade = { 0.95, -0.05, 0.4 },
})

-- 1. Jet sec : armé derrière l'oreille, main gauche vers la cible…
poses.Cock = from("Stance", {
	Down = 0.3,
	Lean = -8,
	Turn = -76,
	Waist = { 8, -14, -6 },
	Neck = { -2, 76, 0 },
	LeftShoulder = { 6, 0, -86 },
	LeftElbow = { 8, 0, 0 },
	RightFoot = { X = 0.16, Z = 0.62, Heel = 0 },
	LeftFoot = { X = -0.14, Z = -0.66, Heel = 24 },
	GripAt = { 0.62, 0.52, 0.28 },
	Blade = { 0.75, 0.7, 0.2 },
})
-- …puis tout le corps passe devant
poses.Hurl = from("Cock", {
	Down = 0.4,
	Ahead = 0.16,
	Lean = 28,
	Turn = 34,
	Waist = { -16, 22, 0 },
	Neck = { 22, -48, 0 },
	LeftShoulder = { -46, 0, -34 },
	LeftElbow = { 40, 0, 0 },
	RightFoot = { X = 0.2, Z = 0.86, Heel = 62 },
	LeftFoot = { X = -0.16, Z = -0.76, Heel = 0 },
	GripAt = { 0.5, 0.26, -0.8 },
	Blade = { 0.55, 0.12, -0.83 },
})
-- Le bras finit sa course, la main vide
poses.Follow = from("Hurl", {
	Down = 0.5,
	Ahead = 0.26,
	Lean = 44,
	Turn = 58,
	Neck = { 42, -66, 0 },
	Wield = 0,
	GripAt = { -0.4, -0.62, -0.62 },
})

-- 2. À pleine jambe : ramassé, la lame traîne au sol derrière lui…
poses.Drag = from("DeepStance", {
	Down = 0.56,
	Lean = 30,
	Turn = -96,
	Waist = { -8, -12, 0 },
	Neck = { 22, 78, 0 },
	RightFoot = { X = 0.22, Z = 0.82, Heel = 20 },
	LeftFoot = { X = -0.16, Z = -0.6, Heel = 0 },
	LeftShoulder = { 40, 0, -60 },
	GripAt = { 0.5, -0.78, 0.1 },
	Second = 0,
	Blade = { 0.94, -0.16, 0.3 },
})
-- …puis il se dresse sur une jambe, l'autre lancée vers le ciel, la lame levée à deux mains
poses.Kick = from("Drag", {
	Planted = 0,
	Down = 0.02,
	Lean = -18,
	Turn = -92,
	Waist = { 12, -10, 0 },
	Neck = { -8, 80, 0 },
	RightHip = { -16, 0, 4 },
	RightKnee = { -10, 0, 0 },
	RightAnkle = { 8, 0, 0 },
	LeftHip = { 112, 0, -12 },
	LeftKnee = { -84, 0, 0 },
	LeftAnkle = { -30, 0, 0 },
	GripAt = { -0.06, 0.5, -0.42 },
	Second = 1,
	Blade = { 0.6, 0.8, 0.5 },
})
-- …le grand pas : tout le corps en arc, la lame loin derrière
poses.Stride = from("Cock", {
	Down = 0.42,
	Ahead = 0.1,
	Lean = -16,
	Turn = -82,
	Waist = { 18, -22, -8 },
	RightFoot = { X = 0.18, Z = 0.9, Heel = 30 },
	LeftFoot = { X = -0.16, Z = -0.92, Heel = 14 },
	GripAt = { 0.82, 0.4, 0.34 },
	Blade = { 0.9, 0.3, 0.35 },
})
poses.HurlLow = from("Hurl", {
	Down = 0.6,
	Ahead = 0.26,
	Lean = 40,
	Turn = 46,
	Neck = { 34, -58, 0 },
	RightFoot = { X = 0.26, Z = 1.02, Heel = 70 },
	LeftFoot = { X = -0.2, Z = -0.86, Heel = 0 },
	GripAt = { 0.62, 0.2, -0.74 },
	Blade = { 0.7, 0.1, -0.7 },
})

-- 3. Toupie : enroulé au plus bas, la lame derrière le dos…
poses.Wound = from("Drag", {
	Down = 0.66,
	Lean = 36,
	Turn = -128,
	Waist = { -10, -26, 0 },
	Neck = { 26, 78, 0 },
	RightFoot = { X = 0.34, Z = 0.78, Heel = 34 },
	LeftFoot = { X = -0.36, Z = -0.5, Heel = 0 },
	GripAt = { 0.62, -0.36, 0.5 },
	Blade = { 0.86, 0.05, 0.5 },
})
-- …deux tours et demi, bras écartés, sur la pointe d'un pied
poses.Whirl = from("Wound", {
	Planted = 0,
	Down = -0.1,
	Lean = 5,
	Turn = 600,
	Waist = { 0, 0, 0 },
	Neck = { 4, 18, 0 },
	RightHip = { 46, 0, 10 },
	RightKnee = { -88, 0, 0 },
	RightAnkle = { -40, 0, 0 },
	LeftHip = { -4, 0, -2 },
	LeftKnee = { -4, 0, 0 },
	LeftAnkle = { -34, 0, 0 },
	LeftShoulder = { 8, 0, -84 },
	LeftElbow = { 6, 0, 0 },
	GripAt = { 0.96, 0.08, -0.1 },
	Blade = { 1, 0.06, -0.12 },
})
-- …il replante ses appuis, la lame encore derrière lui, et la lâche
poses.WhirlHurl = from("HurlLow", {
	Down = 0.66,
	Lean = 34,
	Turn = 720 + 62,
	Waist = { -10, 30, 0 },
	Neck = { 28, -76, 0 },
	LeftShoulder = { -30, 0, -70 },
	LeftElbow = { 12, 0, 0 },
	GripAt = { 0.9, 0.12, -0.4 },
	Blade = { 0.92, 0.06, -0.4 },
})
poses.WhirlFollow = from("WhirlHurl", {
	Down = 0.72,
	Lean = 42,
	Turn = 720 + 96,
	Neck = { 34, -78, 0 },
	Wield = 0,
	GripAt = { 0.2, 0.1, -0.95 },
})

-- 4. Le ciel : droit, la lame dressée à deux mains au-dessus de lui…
poses.Raise = from("DeepStance", {
	Down = 0.08,
	Lean = -6,
	Turn = -14,
	Waist = { 10, 4, 0 },
	Neck = { 26, 8, 0 },
	RightFoot = { X = 0.36, Z = 0.16, Heel = 0 },
	LeftFoot = { X = -0.34, Z = -0.16, Heel = 0 },
	GripAt = { -0.28, 0.9, -0.22 },
	Second = 1,
	Blade = { 0, 1, 0.04 },
})
-- …arrachée en arrière, il s'enfonce dans le sol
poses.Sunk = from("Wound", {
	Down = 0.78,
	Lean = 40,
	Turn = -100,
	RightFoot = { X = 0.44, Z = 0.96, Heel = 50 },
	LeftFoot = { X = -0.42, Z = -0.62, Heel = 0 },
	GripAt = { 0.56, -0.5, 0.42 },
	Blade = { 0.9, 0.2, 0.45 },
})
-- …il s'arrache du sol en vrille
poses.Leap = from("Whirl", {
	Down = -2.5,
	Lean = 12,
	Turn = 270,
	RightHip = { 70, 0, 8 },
	RightKnee = { -104, 0, 0 },
	LeftHip = { 20, 0, -6 },
	LeftKnee = { -70, 0, 0 },
})
-- …au sommet, cambré, la lame derrière la tête à deux mains
poses.SkyCock = from("Leap", {
	Down = -2.9,
	Lean = -24,
	Turn = 360 - 30,
	Waist = { 24, -10, 0 },
	Neck = { -6, 30, 0 },
	RightHip = { -34, 0, 10 },
	RightKnee = { -84, 0, 0 },
	LeftHip = { -8, 0, -10 },
	LeftKnee = { -74, 0, 0 },
	GripAt = { -0.2, 0.82, 0.24 },
	Second = 1,
	Blade = { 0.1, 0.3, 1 },
})
-- …et il la jette vers le bas du monde, plié en deux
poses.SkyHurl = from("SkyCock", {
	Down = -2.8,
	Lean = 46,
	Turn = 360 + 30,
	Waist = { -30, 14, 0 },
	Neck = { 46, -34, 0 },
	RightHip = { 4, 0, 6 },
	RightKnee = { -60, 0, 0 },
	LeftHip = { 44, 0, -8 },
	LeftKnee = { -30, 0, 0 },
	LeftShoulder = { -66, 0, -40 },
	LeftElbow = { 10, 0, 0 },
	GripAt = { 0.44, -0.04, -0.88 },
	Second = 0,
	Blade = { 0.45, -0.1, -0.88 },
})
poses.SkyLand = from("Follow", {
	Down = 0.66,
	Turn = 360 + 20,
	Neck = { 42, -24, 0 },
	Fist = 0,
	Grip = 0,
	RightShoulder = { 40, 0, 12 },
})

return poses
