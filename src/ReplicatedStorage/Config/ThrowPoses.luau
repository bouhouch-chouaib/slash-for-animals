--!strict
-- Poses des lancers d'arme (Config/Throws), dans le même langage que celles du décollage : voir Pose dans
-- Config/DashConfig. Jouées par DashController/DashPose.

local DashConfig = require("./DashConfig")

local poses: { [string]: DashConfig.Pose } = {}

local function from(base: string, changes: { [string]: any }): DashConfig.Pose
	return DashConfig.from(base, changes, poses)
end

-- En l'air, la lame à l'horizontale devant le menton, main gauche posée sur son dos
poses.Hold = from("Vow", {
	Planted = 0,
	Lean = 10,
	Turn = 0,
	Waist = { -6, 0, 0 },
	Neck = { 2, 0, 0 },
	GripAt = { -0.04, 0.12, -0.62 },
	Blade = { -1, 0.12, -0.05 },
	LeftShoulder = { 72, 0, 8 },
	LeftElbow = { 62, 0, 0 },
	RightHip = { 46, 0, 8 },
	RightKnee = { -78, 0, 0 },
	RightAnkle = { -30, 0, 0 },
	LeftHip = { -8, 0, -6 },
	LeftKnee = { -42, 0, 0 },
	LeftAnkle = { -42, 0, 0 },
})
-- Les ailes s'ouvrent : buste offert, la lame levée droit vers le ciel, l'autre bras ouvert, jambes presque jointes
poses.Ascend = from("Hold", {
	Lean = -12,
	Waist = { 10, 0, 0 },
	Neck = { 8, 0, 0 },
	GripAt = { 0.16, 0.98, -0.16 },
	Blade = { 0.04, 1, -0.06 },
	LeftShoulder = { 6, 0, -72 },
	LeftElbow = { 16, 0, 0 },
	LeftWrist = { 0, 0, 0 },
	RightHip = { -6, 0, 4 },
	RightKnee = { -16, 0, 0 },
	LeftHip = { 14, 0, -3 },
	LeftKnee = { -40, 0, 0 },
})
-- L'élan : tordu en arrière, la lame armée loin derrière l'épaule, pointe en l'air ; la main gauche vise la proie
poses.Coil = from("Hold", {
	Lean = -16,
	Turn = -42,
	Waist = { 14, -22, -8 },
	Neck = { -14, 56, 0 },
	GripAt = { 0.62, 0.55, 0.35 },
	Blade = { 0.85, 0.75, 0.35 },
	LeftShoulder = { 34, 58, -24 },
	LeftElbow = { 14, 0, 0 },
	LeftWrist = { 12, 0, 0 },
	RightHip = { -30, 0, 16 },
	RightKnee = { -70, 0, 0 },
	LeftHip = { 58, 0, -14 },
	LeftKnee = { -92, 0, 0 },
})
-- Couteau : armé à côté de l'oreille, pointe déjà vers la proie
poses.KnifeCoil = from("Coil", {
	Lean = -8,
	Turn = -36,
	GripAt = { 0.4, 0.62, 0.22 },
	Blade = { 0.05, 0.2, -1 },
})
-- Machette : ramenée en travers du corps, à gauche…
poses.SideCoil = from("Coil", {
	Lean = 4,
	Turn = 44,
	Waist = { -4, 24, 0 },
	Neck = { 2, -60, 0 },
	GripAt = { -0.62, 0.1, -0.5 },
	Blade = { -0.7, 0.2, 0.7 },
	LeftShoulder = { -40, 0, -34 },
	LeftElbow = { 40, 0, 0 },
	LeftWrist = { 0, 0, 0 },
})
-- …puis balayée à plat vers la droite
poses.SideRelease = from("Coil", {
	Lean = 18,
	Turn = -34,
	Waist = { -12, -24, 0 },
	Neck = { 14, 50, 0 },
	GripAt = { 0.78, 0.1, -0.56 },
	Blade = { 0.6, 0.05, -1 },
	LeftShoulder = { -30, 0, -52 },
	LeftElbow = { 24, 0, 0 },
	LeftWrist = { 0, 0, 0 },
})
-- Bokken : à deux mains derrière la tête
poses.OverheadCoil = from("Coil", {
	Lean = -18,
	Turn = -8,
	Waist = { 16, -4, 0 },
	Neck = { -4, 12, 0 },
	GripAt = { -0.2, 0.86, 0.06 },
	Second = 1,
	Blade = { 0.12, 0.35, 1 },
})
-- Wakizashi : ramassé, la lame tirée contre la hanche gauche, prête à jaillir
poses.HipCoil = from("Coil", {
	Lean = 24,
	Turn = 40,
	Waist = { -14, 18, 0 },
	Neck = { 16, -54, 0 },
	GripAt = { -0.5, -0.52, -0.3 },
	Blade = { -0.45, -0.15, 1 },
	LeftShoulder = { 6, 0, -8 },
	LeftElbow = { 58, 0, 0 },
	LeftWrist = { 0, 0, 0 },
	RightHip = { 58, 0, 10 },
	RightKnee = { -96, 0, 0 },
	LeftHip = { -20, 0, -10 },
	LeftKnee = { -74, 0, 0 },
})
-- Le départ : tout le corps fouette vers l'avant, bras droit tendu
poses.Release = from("Hold", {
	Lean = 40,
	Turn = 46,
	Waist = { -22, 26, 0 },
	Neck = { 34, -52, 0 },
	GripAt = { -0.3, 0.06, -0.94 },
	Blade = { 0, -0.36, -1 },
	LeftShoulder = { -62, 0, -40 },
	LeftElbow = { 26, 0, 0 },
	RightHip = { 34, 0, 6 },
	RightKnee = { -26, 0, 0 },
	LeftHip = { -46, 0, -8 },
	LeftKnee = { -56, 0, 0 },
})
-- Doubles lames : les deux bras écartés en arrière, comme des ailes…
poses.DualCoil = from("Coil", {
	Lean = 22,
	Turn = 0,
	Waist = { -10, 0, 0 },
	Neck = { 14, 0, 0 },
	GripAt = { 0.72, 0.28, 0.52 },
	Blade = { 0.7, 0.45, 0.6 },
	RightHip = { 52, 0, 12 },
	RightKnee = { -92, 0, 0 },
	LeftHip = { -14, 0, -12 },
	LeftKnee = { -72, 0, 0 },
})
-- …puis croisés devant lui
poses.DualRelease = from("Release", {
	Lean = 34,
	Turn = 0,
	Waist = { -20, 0, 0 },
	Neck = { 30, 0, 0 },
	GripAt = { -0.34, 0.02, -0.88 },
	Blade = { -0.35, -0.2, -1 },
})
-- La réception : un genou presque au sol, une main dans l'herbe, dos au feu
poses.Land = from("Crouch", {
	Down = 0.6,
	Lean = 30,
	Turn = -8,
	Neck = { 18, 4, 0 },
	Fist = 0,
	RightShoulder = { -20, 0, 34 },
	RightElbow = { 20, 0, 0 },
	LeftShoulder = { 58, 0, -10 },
	LeftElbow = { 12, 0, 0 },
	Wield = 0,
})
-- Le rappel : à demi relevé, bras droit tendu sur le côté, paume ouverte, sans se retourner
poses.Call = from("Ready", {
	Down = 0.22,
	Lean = 8,
	Turn = 10,
	Waist = { 0, -6, 0 },
	Neck = { -10, 16, 0 },
	RightFoot = { X = 0.46, Z = 0.2, Heel = 10 },
	LeftFoot = { X = -0.42, Z = -0.3, Heel = 0 },
	Grip = 1,
	GripAt = { 0.82, 0.3, 0.26 },
	Blade = { 0.5, 0.86, 0.1 },
	LeftShoulder = { -14, 0, -20 },
	LeftElbow = { 30, 0, 0 },
})
-- La lame rentrée : il l'abaisse d'un geste sec, droit, tête baissée
poses.Caught = from("Call", {
	Down = 0.16,
	Lean = 4,
	Neck = { -18, 6, 0 },
	GripAt = { 0.5, -0.72, 0.1 },
	Blade = { 0.72, -0.62, -0.3 },
})

return poses
