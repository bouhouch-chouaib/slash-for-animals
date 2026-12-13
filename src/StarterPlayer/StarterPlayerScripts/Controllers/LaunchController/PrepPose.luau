--!strict
-- Gestes PROVISOIRES de la scène de préparation (PrepScene), faits par code par-dessus l'animation en
-- cours : le bras arme, lance la lame en l'air, la suit des yeux, la rattrape et la pointe vers le
-- couloir. Remplacés par de vraies animations à l'étape 9 bis. Rien n'est répliqué.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Rig = require(ReplicatedStorage.Shared.Rig)

-- Rotation de chaque articulation, en degrés : x vers l'avant (+ lève le bras), y vers la gauche, z
type Pose = { [string]: { number } }

-- Articulation → membre qui la porte
local JOINTS = {
	RightShoulder = "RightUpperArm",
	RightElbow = "RightLowerArm",
	RightWrist = "RightHand",
	LeftShoulder = "LeftUpperArm",
	LeftElbow = "LeftLowerArm",
	Waist = "UpperTorso",
	Neck = "Head",
	RightHip = "RightUpperLeg",
	RightKnee = "RightLowerLeg",
	LeftHip = "LeftUpperLeg",
	LeftKnee = "LeftLowerLeg",
}

local POSES: { [string]: Pose } = {
	-- Le bras descend et recule, le buste se ramasse
	Wind = {
		RightShoulder = { -28, 0, 6 },
		RightElbow = { 35, 0, 0 },
		LeftShoulder = { 12, 0, -8 },
		LeftElbow = { 20, 0, 0 },
		Waist = { -10, -14, 0 },
		Neck = { -6, 10, 0 },
	},
	-- Bras tendu vers le ciel, la lame vient de partir
	Toss = {
		RightShoulder = { 168, 0, 8 },
		RightElbow = { 6, 0, 0 },
		LeftShoulder = { -18, 0, -14 },
		LeftElbow = { 25, 0, 0 },
		Waist = { 8, 10, 0 },
		Neck = { 34, 0, 0 },
	},
	-- La main attend la lame, la tête la suit
	Wait = {
		RightShoulder = { 118, 0, 10 },
		RightElbow = { 48, 0, 0 },
		LeftShoulder = { -8, 0, -12 },
		LeftElbow = { 30, 0, 0 },
		Waist = { 4, 14, 0 },
		Neck = { 26, -8, 0 },
	},
	-- Fendu, épaule droite en avant, la lame pointe vers le couloir
	Aim = {
		RightShoulder = { 88, 24, 0 },
		RightElbow = { 3, 0, 0 },
		RightWrist = { -74, 0, 0 },
		LeftShoulder = { -24, 0, -16 },
		LeftElbow = { 38, 0, 0 },
		Waist = { -4, 26, 0 },
		Neck = { 4, -24, 0 },
		RightHip = { -20, 0, 0 },
		RightKnee = { -6, 0, 0 },
		LeftHip = { 26, 0, 0 },
		LeftKnee = { -20, 0, 0 },
	},
}

export type Handle = {
	To: (self: Handle, pose: string, seconds: number) -> (),
	Destroy: (self: Handle) -> (),
}

local PrepPose = {}

function PrepPose.start(character: Model): Handle
	local joints: { [string]: Rig.Joint } = {}
	for name, limb in JOINTS do
		local joint = Rig.joint(character, limb, name)
		if joint then
			joints[name] = joint
		end
	end
	-- Pose au début du mouvement et pose visée ; une articulation absente garde son animation
	local from: { [string]: CFrame } = {}
	local current: { [string]: CFrame } = {}
	local goal: Pose = {}
	local startedAt, duration = 0, 0.01

	local connection = RunService.Stepped:Connect(function()
		local u = math.clamp((os.clock() - startedAt) / duration, 0, 1)
		u = 1 - (1 - u) * (1 - u)
		for name, joint in joints do
			local animated = joint.Transform
			local angles = goal[name]
			local target = if angles
				then CFrame.Angles(math.rad(angles[1]), math.rad(angles[2]), math.rad(angles[3]))
				else animated
			local value = (from[name] or animated):Lerp(target, u)
			current[name] = value
			joint.Transform = value
		end
	end)

	local handle = {} :: Handle
	function handle:To(pose: string, seconds: number)
		from = table.clone(current)
		goal = POSES[pose]
		startedAt = os.clock()
		duration = math.max(seconds, 0.01)
	end
	function handle:Destroy()
		connection:Disconnect()
		for _, joint in joints do
			joint.Transform = CFrame.identity
		end
	end
	return handle
end

return PrepPose
