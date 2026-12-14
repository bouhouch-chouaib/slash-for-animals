--!strict
-- Poses du décollage Sniper (Config/DashConfig.Poses), jouées par code par-dessus l'animation en cours :
-- on écrit Transform à chaque image, après l'Animator, sans jamais toucher C0 ni C1 (une erreur sur les
-- avatars récents). Les pieds et le poing posés au sol sont calculés pour la taille de l'avatar
-- (cinématique inverse à deux segments), comme la main qui serre la garde et le poignet qui oriente la
-- lame, quelle que soit l'arme. Local : rien n'est répliqué.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DashConfig = require(ReplicatedStorage.Config.DashConfig)
local Rig = require(ReplicatedStorage.Shared.Rig)

type Pose = DashConfig.Pose
type Ease = (number) -> number

-- Articulation → membre qui la porte
local LIMBS = {
	Root = "LowerTorso",
	Waist = "UpperTorso",
	Neck = "Head",
	RightShoulder = "RightUpperArm",
	RightElbow = "RightLowerArm",
	RightWrist = "RightHand",
	LeftShoulder = "LeftUpperArm",
	LeftElbow = "LeftLowerArm",
	LeftWrist = "LeftHand",
	RightHip = "RightUpperLeg",
	RightKnee = "RightLowerLeg",
	RightAnkle = "RightFoot",
	LeftHip = "LeftUpperLeg",
	LeftKnee = "LeftLowerLeg",
	LeftAnkle = "LeftFoot",
}
local SECOND = 0.8 -- écart entre les deux mains sur la garde, en parts de la taille d'une main
local BALL = 0.3 -- le pied levé pivote sur sa plante, à cette part de sa longueur devant son milieu

local SHIVER_RATE = 24 -- tremblements par seconde, environ
local SHIVERS = { "Waist", "Neck", "RightShoulder", "LeftShoulder" }

type Link = { Joint: Rig.Joint, A: CFrame, B: CFrame, Part: BasePart }

export type Handle = {
	To: (self: Handle, pose: string, seconds: number, ease: Ease?) -> (),
	Tremble: (self: Handle, degrees: number, seconds: number) -> (), -- de plus en plus fort pendant `seconds`
	Destroy: (self: Handle) -> (),
}
-- La lame dans la main droite : sa prise (lame le long de +Y, tranchant vers -Z) ; Dual : une par main
export type Held = { Offset: CFrame, Dual: boolean }

local DashPose = {}

function DashPose.quintOut(t: number): number
	return 1 - (1 - t) ^ 5
end
function DashPose.expoOut(t: number): number
	return if t >= 1 then 1 else 1 - 2 ^ (-10 * t)
end
function DashPose.sineInOut(t: number): number
	return 0.5 - 0.5 * math.cos(t * math.pi)
end

local function angles(v: DashConfig.Vec3): CFrame
	return CFrame.Angles(math.rad(v[1]), math.rad(v[2]), math.rad(v[3]))
end

-- Mélange deux poses, nombre par nombre
local function mix(a: any, b: any, u: number): any
	if type(a) == "number" then
		return a + (b - a) * u
	end
	local out = {}
	for key, value in a do
		out[key] = mix(value, b[key], u)
	end
	return out
end

-- Rotation dont le bas (-Y) suit `along` et dont l'avant (-Z) est au plus près de `front`
local function basis(along: Vector3, front: Vector3): CFrame
	local up = -along.Unit
	local right = front:Cross(up)
	right = if right.Magnitude > 1e-3 then right.Unit else Vector3.xAxis
	return CFrame.fromMatrix(Vector3.zero, right, up, right:Cross(up))
end

-- Deux segments (épaule-coude-main ou hanche-genou-pied) de `from` à `target`. `front` : avant du membre ;
-- `bend` : 1 si l'articulation du milieu part vers l'avant (genou), -1 vers l'arrière (coude).
-- `u`, `l` : les deux segments au repos. Retourne leurs rotations.
local function solve(
	from: Vector3,
	target: Vector3,
	u: Vector3,
	l: Vector3,
	front: Vector3,
	bend: number
): (CFrame, CFrame)
	local a, b = u.Magnitude, l.Magnitude
	local toTarget = target - from
	local d = math.clamp(toTarget.Magnitude, math.abs(a - b) + 0.01, a + b - 0.01)
	local dir = if toTarget.Magnitude > 1e-3 then toTarget.Unit else -Vector3.yAxis
	local side = front - dir * front:Dot(dir)
	side = if side.Magnitude > 1e-3 then side.Unit else Vector3.yAxis
	local along = (a * a + d * d - b * b) / (2 * d)
	local out = math.sqrt(math.max(a * a - along * along, 0))
	local middle = dir * along + side * out * bend
	local rest = -Vector3.zAxis
	return basis(middle, side) * basis(u, rest):Inverse(), basis(dir * d - middle, side) * basis(l, rest):Inverse()
end

-- Rotation de la main pour que la lame pointe vers `dir`, le poignet le moins tordu possible (`up` : de la
-- main vers le coude)
local function wield(dir: Vector3, up: Vector3, offset: CFrame): CFrame
	local turn = offset.Rotation
	local y = dir.Unit
	local z = up - y * up:Dot(y)
	z = if z.Magnitude > 1e-3 then z.Unit else (Vector3.xAxis - y * y.X).Unit
	if turn:VectorToWorldSpace(-Vector3.zAxis).Y > 0 then
		z = -z -- prise inversée (poignards)
	end
	return CFrame.fromMatrix(Vector3.zero, y:Cross(z), y, z) * turn:Inverse()
end

-- Retourne nil si le personnage n'a pas toutes les articulations R15. `set` : d'autres poses que celles du
-- décollage ; `opening` : pose prise tout de suite, sans partir de l'animation en cours
function DashPose.start(
	character: Model,
	root: BasePart,
	humanoid: Humanoid,
	held: Held?,
	set: { [string]: Pose }?,
	opening: string?
): Handle?
	local links: { [string]: Link } = {}
	for name, limb in LIMBS do
		local joint = Rig.joint(character, limb, name)
		local part = character:FindFirstChild(limb)
		if not joint or not part or not part:IsA("BasePart") then
			return nil
		end
		local a, b = Rig.frames(joint)
		links[name] = { Joint = joint, A = a, B = b, Part = part }
	end
	local floor = -(humanoid.HipHeight + root.Size.Y / 2)

	-- Segment d'une articulation à la suivante, dans le repère de la première
	local function segment(first: string, second: string): Vector3
		return links[first].B:PointToObjectSpace(links[second].A.Position)
	end
	local thigh, shin = segment("RightHip", "RightKnee"), segment("RightKnee", "RightAnkle")
	local leg = thigh.Magnitude + shin.Magnitude
	local arm = segment("RightShoulder", "RightElbow").Magnitude + segment("RightElbow", "RightWrist").Magnitude
	local dual = held ~= nil and held.Dual

	-- Toutes les articulations pour une pose, dans le repère du HumanoidRootPart
	local function pose(p: Pose, lean: number): { [string]: CFrame }
		local out: { [string]: CFrame } = {}
		out.Root = CFrame.new(0, -p.Down * leg, -p.Ahead * leg)
			* CFrame.Angles(0, math.rad(p.Turn), 0)
			* CFrame.Angles(math.rad(-lean), 0, 0)
		local function child(parent: CFrame, name: string): CFrame
			local link = links[name]
			return parent * link.A * out[name] * link.B:Inverse()
		end
		local lower = child(CFrame.identity, "Root")
		out.Waist = angles(p.Waist)
		out.Neck = angles(p.Neck)
		local upper = child(lower, "Waist")

		-- Membre posé : on mélange ses angles libres et ceux qui l'amènent sur `target`
		local function limb(
			names: { string },
			parent: CFrame,
			free: { DashConfig.Vec3 },
			weight: number,
			target: Vector3,
			tip: CFrame,
			bend: number,
			blade: Vector3?, -- direction de la lame tenue
			hold: number?, -- 1 : le poignet la suit
			front: Vector3? -- avant du membre
		): CFrame
			local first, second, third = names[1], names[2], names[3]
			out[first], out[second], out[third] = angles(free[1]), angles(free[2]), angles(free[3])
			local base = parent * links[first].A
			local function tipAt(): CFrame
				return base
					* out[first]
					* links[first].B:Inverse()
					* links[second].A
					* out[second]
					* links[second].B:Inverse()
					* links[third].A
			end
			if weight > 0 then
				local r1, r2 = solve(
					base.Position,
					target,
					segment(first, second),
					segment(second, third),
					front or -Vector3.zAxis,
					bend
				)
				local t1 = base.Rotation:Inverse() * r1
				local middle = base * t1 * links[first].B:Inverse() * links[second].A
				local t2 = middle.Rotation:Inverse() * r2
				local last = middle * t2 * links[second].B:Inverse() * links[third].A
				local t3 = last.Rotation:Inverse() * tip
				out[first] = out[first]:Lerp(t1, weight)
				out[second] = out[second]:Lerp(t2, weight)
				out[third] = out[third]:Lerp(t3, weight)
			end
			if held and blade and hold and hold > 0 then
				local wrist = tipAt()
				local elbow = base * out[first] * links[first].B:Inverse() * links[second].A
				local hand = wield(blade, elbow.Position - wrist.Position, held.Offset)
				out[third] = out[third]:Lerp(wrist.Rotation:Inverse() * hand, hold)
			end
			return tipAt() * out[third]
		end
		local shoulder = (upper * links.RightShoulder.A).Position
		local grip = CFrame.identity -- main droite, une fois placée
		local carry = CFrame.Angles(0, math.rad(p.Turn * p.Carry), 0)
		local front = carry * -Vector3.zAxis

		for _, side in { "Right", "Left" } do
			local data = p :: any
			local foot: DashConfig.Foot = data[`{side}Foot`]
			local ankle = links[`{side}Ankle`]
			local heel = math.rad(foot.Heel)
			-- Cheville : au-dessus de la plante du pied, qui reste au sol quand le talon se lève
			local high = ankle.B.Position.Y + ankle.Part.Size.Y / 2
			local back = ankle.B.Position.Z + ankle.Part.Size.Z * BALL
			local target = Vector3.new(
				foot.X * leg,
				floor + high * math.cos(heel) + back * math.sin(heel),
				foot.Z * leg + back * math.cos(heel) - high * math.sin(heel)
			)
			limb(
				{ `{side}Hip`, `{side}Knee`, `{side}Ankle` },
				lower,
				{ data[`{side}Hip`], data[`{side}Knee`], data[`{side}Ankle`] },
				p.Planted,
				target,
				CFrame.Angles(-heel, 0, 0),
				1
			)
			local wrist = links[`{side}Wrist`]
			local names = { `{side}Shoulder`, `{side}Elbow`, `{side}Wrist` }
			local free = { data[`{side}Shoulder`], data[`{side}Elbow`], data[`{side}Wrist`] }
			local at = carry * (Vector3.new(p.GripAt[1], p.GripAt[2], p.GripAt[3]) * arm)
			local blade = carry * Vector3.new(p.Blade[1], p.Blade[2], p.Blade[3])
			if side == "Right" then
				local fist =
					Vector3.new(p.FistAt.X * leg, floor + wrist.B.Position.Y + wrist.Part.Size.Y / 2, p.FistAt.Z * leg)
				local total = p.Fist + p.Grip
				local goal = if total > 0 then (fist * p.Fist + (shoulder + at) * p.Grip) / total else fist
				grip = limb(names, upper, free, math.min(total, 1), goal, CFrame.identity, -1, blade, p.Wield, front)
			elseif dual then
				-- Une lame par main : le même geste, en miroir du bassin
				local function mirror(v: Vector3): Vector3
					return carry * (carry:Inverse() * v * Vector3.new(-1, 1, 1))
				end
				local from = (upper * links.LeftShoulder.A).Position
				limb(names, upper, free, p.Grip, from + mirror(at), CFrame.identity, -1, mirror(blade), p.Wield, front)
			else
				-- Sur la garde, juste derrière la main droite
				local behind = if blade.Magnitude > 0 then blade.Unit else Vector3.zAxis
				local near = grip.Position - behind * wrist.Part.Size.Z * SECOND
				limb(names, upper, free, p.Second, near, grip.Rotation, -1, nil, nil, front)
			end
		end
		return out
	end

	local poses = set or DashConfig.Poses
	local start = if opening then poses[opening] else DashConfig.Poses.Ready
	local from: Pose, goal: Pose = start, start
	local current: Pose = start
	local ease: Ease = DashPose.sineInOut
	local startedAt, duration = os.clock(), 0.01
	local bornAt = os.clock()
	local shiver, shiverAt, shiverFor = 0, 0, 1 -- tremblement : degrés, début, durée

	local connection = RunService.Stepped:Connect(function()
		local now = os.clock()
		current = mix(from, goal, ease(math.clamp((now - startedAt) / duration, 0, 1)))
		local lean = current.Lean
		local shaking = 0
		if shiver > 0 then
			shaking = shiver * math.clamp((now - shiverAt) / shiverFor, 0, 1)
			lean += math.noise(now * SHIVER_RATE, 3.7) * 2 * shaking
		end
		local transforms = pose(current, lean)
		if shaking > 0 then
			for index, name in SHIVERS do
				local n = math.noise(now * SHIVER_RATE, index * 9.1) * 2 * shaking
				transforms[name] = transforms[name] * CFrame.Angles(math.rad(n), 0, math.rad(n * 0.7))
			end
		end
		-- Au tout début, on part de l'animation en cours
		local weight = if opening
			then 1
			else DashPose.sineInOut(math.clamp((now - bornAt) / DashConfig.Timing.ReadyBlend, 0, 1))
		for name, link in links do
			link.Joint.Transform = if weight < 1
				then link.Joint.Transform:Lerp(transforms[name], weight)
				else transforms[name]
		end
	end)

	local handle = {} :: Handle
	function handle:To(name: string, seconds: number, curve: Ease?)
		from = current
		goal = poses[name]
		shiver = 0
		ease = curve or DashPose.sineInOut
		startedAt = os.clock()
		duration = math.max(seconds, 0.01)
	end
	function handle:Tremble(degrees: number, seconds: number)
		shiver, shiverAt, shiverFor = degrees, os.clock(), math.max(seconds, 0.01)
	end
	function handle:Destroy()
		if connection.Connected then
			connection:Disconnect()
			-- L'Animator réécrit les articulations qu'il joue dès l'image suivante ; les autres reviennent au repos
			for _, link in links do
				link.Joint.Transform = CFrame.identity
			end
		end
	end
	return handle
end

return DashPose
