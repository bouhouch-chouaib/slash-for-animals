--!strict
-- Le corps du joueur pendant le combat du boss : coup de lame, roulade, projection et étourdissement. Gestes faits par
-- code par-dessus l'animation en cours (comme LaunchController/PrepPose) ; le vrai déplacement est une vitesse imposée
-- au perso, que son propre client simule. Les autres joueurs voient le déplacement, pas les gestes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BladeAuras = require(ReplicatedStorage.Config.BladeAuras)
local Boss = require(ReplicatedStorage.Config.Boss)
local BladeTrail = require(ReplicatedStorage.Shared.BladeTrail)
local Rig = require(ReplicatedStorage.Shared.Rig)
local HeldBladeController = require(script.Parent.Parent.HeldBladeController)

-- Rotation de chaque articulation, en degrés : x vers l'avant (+ lève le bras), y vers la gauche, z
type Pose = { [string]: { number } }
type Key = { At: number, Pose: Pose }
type Gesture = { Keys: { Key }, Seconds: number, StartedAt: number }

export type Body = {
	Swing: (self: Body) -> (),
	Roll: (self: Body, way: Vector3) -> (),
	Knock: (self: Body, way: Vector3) -> (),
	Destroy: (self: Body) -> (),
}

local LIMBS = {
	Root = "LowerTorso",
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

-- Deux coups qui alternent : de haut en bas en travers, puis le revers
local SWINGS: { { Key } } = {
	{
		{ At = 0.18, Pose = { RightShoulder = { 160, 0, 40 }, RightElbow = { 40, 0, 0 }, Waist = { 6, -28, 0 } } },
		{
			At = 0.42,
			Pose = {
				RightShoulder = { 48, 58, 0 },
				RightElbow = { 6, 0, 0 },
				Waist = { -16, 38, 0 },
				LeftShoulder = { -30, 0, -20 },
			},
		},
		{ At = 0.62, Pose = { RightShoulder = { 30, 66, 0 }, RightElbow = { 14, 0, 0 }, Waist = { -14, 42, 0 } } },
	},
	{
		{ At = 0.18, Pose = { RightShoulder = { 74, 78, 0 }, RightElbow = { 50, 0, 0 }, Waist = { 0, 40, 0 } } },
		{
			At = 0.42,
			Pose = {
				RightShoulder = { 88, -48, 0 },
				RightElbow = { 4, 0, 0 },
				Waist = { -8, -36, 0 },
				LeftShoulder = { 24, 0, -24 },
			},
		},
		{ At = 0.62, Pose = { RightShoulder = { 82, -62, 0 }, RightElbow = { 12, 0, 0 }, Waist = { -6, -40, 0 } } },
	},
}
local SWING_SECONDS = 0.44
local TRAIL_FROM, TRAIL_TO = 0.12, 0.55 -- part du coup où la lame laisse sa traînée

-- En boule
local TUCK: Pose = {
	RightHip = { 115, 0, 0 },
	LeftHip = { 115, 0, 0 },
	RightKnee = { -125, 0, 0 },
	LeftKnee = { -125, 0, 0 },
	Waist = { -45, 0, 0 },
	Neck = { -40, 0, 0 },
	RightShoulder = { 60, 0, 0 },
	LeftShoulder = { 60, 0, 0 },
	RightElbow = { 80, 0, 0 },
	LeftElbow = { 80, 0, 0 },
}
local ROLL_DROP = 1.1 -- hauteur perdue, en boule

-- Projeté : les bras et les jambes traînent devant ; puis à genoux, sonné
local FLUNG: Pose = {
	Root = { 38, 0, 0 },
	RightShoulder = { 95, 0, 30 },
	LeftShoulder = { 95, 0, -30 },
	RightHip = { 55, 0, 0 },
	LeftHip = { 40, 0, 0 },
	Neck = { -20, 0, 0 },
	Waist = { -20, 0, 0 },
}
local DAZED: Pose = {
	Root = { -14, 0, 0 },
	RightShoulder = { 26, 0, 14 },
	LeftShoulder = { 26, 0, -14 },
	RightHip = { 62, 0, 0 },
	RightKnee = { -78, 0, 0 },
	LeftHip = { 4, 0, 0 },
	LeftKnee = { -88, 0, 0 },
	Waist = { -22, 0, 0 },
	Neck = { -26, 0, 0 },
}
local DAZED_DROP = 1.25
local SWAY = 9 -- degrés

local Body = {}

local function angles(values: { number }): CFrame
	return CFrame.Angles(math.rad(values[1]), math.rad(values[2]), math.rad(values[3]))
end

local function smooth(u: number): number
	local x = math.clamp(u, 0, 1)
	return x * x * (3 - 2 * x)
end

function Body.new(character: Model, root: BasePart): Body
	local joints: { [string]: Rig.Joint } = {}
	for name, limb in LIMBS do
		joints[name] = Rig.joint(character, limb, name) :: Rig.Joint
	end

	-- Vitesse imposée (roulade, projection), éteinte le reste du temps
	local point = Instance.new("Attachment")
	point.Name = "BossPush"
	point.Parent = root
	local push = Instance.new("LinearVelocity")
	push.Name = "BossPush"
	push.Attachment0 = point
	push.RelativeTo = Enum.ActuatorRelativeTo.World
	push.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	push.PrimaryTangentAxis = Vector3.xAxis
	push.SecondaryTangentAxis = Vector3.zAxis
	push.ForceLimitsEnabled = false
	push.Enabled = false
	push.Parent = root
	-- Poussé d'un coup, le perso basculerait : il ne tourne pas tant que la poussée dure
	local steady = Instance.new("AngularVelocity")
	steady.Name = "BossSteady"
	steady.Attachment0 = point
	steady.RelativeTo = Enum.ActuatorRelativeTo.World
	steady.AngularVelocity = Vector3.zero
	steady.MaxTorque = math.huge
	steady.Enabled = false
	steady.Parent = root
	local function shove(on: boolean)
		push.Enabled = on
		steady.Enabled = on
	end

	local swing: Gesture? = nil
	local side = 1
	local rollAt, knockAt = -math.huge, -math.huge
	local trail: BladeTrail.BladeTrail? = nil
	local trailRoot: BasePart? = nil

	local function makeTrail()
		local grip = HeldBladeController:Grip(character)
		if grip and trailRoot == grip.Root then
			return
		end
		if trail then
			trail:Destroy()
			trail = nil
		end
		trailRoot = grip and grip.Root
		local edge = grip and BladeAuras.Edges[grip.BladeId]
		if grip and edge then
			local from, to = edge.From, edge.To
			trail =
				BladeTrail.new(grip.Root, Vector3.new(0, from[1], from[2]), Vector3.new(0, to[1], to[2]), edge.Colors)
		end
	end

	local function mix(name: string, pose: Pose, weight: number)
		local joint, values = joints[name], pose[name]
		if joint and values then
			joint.Transform = joint.Transform:Lerp(angles(values), weight)
		end
	end

	-- Juste après l'animation de Roblox, avant la physique
	local stepped = RunService.Stepped:Connect(function()
		local clock = os.clock()
		local rolling = (clock - rollAt) / Boss.Roll.Seconds
		local knocked = clock - knockAt
		shove(rolling < 1 or knocked < Boss.Touch.KnockSeconds)
		if rolling < 1 then
			local tuck = math.min(smooth(rolling / 0.25), smooth((1 - rolling) / 0.25))
			for name in TUCK do
				mix(name, TUCK, tuck)
			end
			local hips = joints.Root
			if hips then
				hips.Transform = CFrame.new(0, -ROLL_DROP * tuck, 0) * CFrame.Angles(-math.pi * 2 * rolling, 0, 0)
			end
			return
		end
		if knocked < Boss.Touch.Stun then
			local fly = Boss.Touch.KnockSeconds
			local down = smooth((knocked - fly * 0.7) / 0.2)
			local up = smooth((Boss.Touch.Stun - knocked) / 0.25)
			for name in LIMBS do
				mix(name, FLUNG, smooth(knocked / 0.08) * (1 - down))
				mix(name, DAZED, down * up)
			end
			local hips, neck = joints.Root, joints.Neck
			if hips then
				hips.Transform = CFrame.new(0, -DAZED_DROP * down * up, 0) * hips.Transform
			end
			if neck then
				neck.Transform *= CFrame.Angles(0, 0, math.rad(SWAY * math.sin(knocked * 9) * down * up))
			end
			return
		end
		local current = swing
		if current then
			local u = (clock - current.StartedAt) / current.Seconds
			if u >= 1 then
				swing = nil
				return
			end
			local before, after = nil :: Key?, nil :: Key?
			for _, key in current.Keys do
				if key.At <= u then
					before = key
				elseif not after then
					after = key
				end
			end
			for name in LIMBS do
				if before and after then
					local a, b = before.Pose[name], after.Pose[name]
					local joint = joints[name]
					if joint and (a or b) then
						local base = joint.Transform
						local from = if a then angles(a) else base
						local to = if b then angles(b) else base
						joint.Transform = from:Lerp(to, smooth((u - before.At) / (after.At - before.At)))
					end
				elseif after then
					mix(name, after.Pose, smooth(u / after.At))
				elseif before then
					mix(name, before.Pose, 1 - smooth((u - before.At) / (1 - before.At)))
				end
			end
		end
	end)
	local rendered = RunService.RenderStepped:Connect(function(dt: number)
		if trail then
			local u = if swing then (os.clock() - swing.StartedAt) / swing.Seconds else 1
			trail:SetEnabled(u > TRAIL_FROM and u < TRAIL_TO)
			trail:Step(dt)
		end
	end)

	local body = {} :: Body
	function body:Swing()
		makeTrail()
		swing = { Keys = SWINGS[side], Seconds = SWING_SECONDS, StartedAt = os.clock() }
		side = 3 - side
	end
	function body:Roll(way: Vector3)
		swing = nil
		rollAt = os.clock()
		root.CFrame = CFrame.lookAlong(root.Position, way)
		local speed = way * Boss.Roll.Distance / Boss.Roll.Seconds
		push.PlaneVelocity = Vector2.new(speed.X, speed.Z)
		shove(true)
	end
	function body:Knock(way: Vector3)
		swing = nil
		rollAt = -math.huge
		knockAt = os.clock()
		root.CFrame = CFrame.lookAlong(root.Position, -way)
		local speed = way * Boss.Touch.Knock / Boss.Touch.KnockSeconds
		push.PlaneVelocity = Vector2.new(speed.X, speed.Z)
		shove(true)
	end
	function body:Destroy()
		stepped:Disconnect()
		rendered:Disconnect()
		if trail then
			trail:Destroy()
		end
		push:Destroy()
		steady:Destroy()
		point:Destroy()
		for _, joint in joints do
			joint.Transform = CFrame.identity
		end
	end
	return body
end

return Body
