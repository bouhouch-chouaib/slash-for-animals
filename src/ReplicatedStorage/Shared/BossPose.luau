--!strict
-- Le Titan de Minuit en mouvement (doc 14 §5). `idle` et `clip` donnent une pose à partir d'un temps, sans rien
-- garder en mémoire : à la même heure, le serveur et tous les joueurs ont la même. `solve` en déduit la place de
-- chaque pièce, `apply` les déplace d'un coup. Les bras sont calculés de l'épaule à la main : la main gauche reste
-- plantée sur l'arène pendant que le corps bouge, sauf si le geste la lève. Gestes et mesures : Config/BossScene.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config.BossScene)

export type Pose = {
	Lean: number,
	Twist: number,
	Roll: number,
	Rise: number,
	Nod: number,
	Look: number,
	Elbow: Vector3,
	Sword: CFrame, -- poignée ; X = tranchant, Y = pointe, Z = cadran
	Hand: CFrame, -- poignet gauche
	Power: number,
	Heat: number,
	Shake: number,
}
export type Rig = {
	Origin: CFrame,
	Parts: { BasePart },
	Rests: { CFrame },
	Pieces: { string },
	Glows: { { Part: BasePart, Color: Color3 } },
	Power: number,
	Heat: number,
}

local BossPose = {}

local TAU = 2 * math.pi
local GLOW_PIECES = { Sword = true, Head = true, Body = true }
local FLASH = Color3.fromRGB(205, 240, 255)
local EMBER = Color3.fromRGB(255, 122, 34)
local FLASH_SHARE = 0.4 -- à pleine puissance, le néon va jusque-là vers ce blanc bleuté

local joints = Config.Joints
local clock = Config.Clock

local function blade(sword: Config.Blade): CFrame
	local point = sword.Point.Unit
	local edge = point:Cross(sword.Face).Unit
	return CFrame.fromMatrix(sword.Grip, edge, point, edge:Cross(point))
end

local SWORD = blade(Config.Sword)
local PLANTED = CFrame.new(joints.WristL)

local function palm(hand: Config.Hand): CFrame
	return CFrame.new(hand.At) * CFrame.Angles(math.rad(hand.Turn.X), math.rad(hand.Turn.Y), math.rad(hand.Turn.Z))
end

-- Repère d'un os : le long de l'os, puis perpendiculaire au plan du bras
local function bone(at: Vector3, along: Vector3, normal: Vector3): CFrame
	local x = along.Unit
	local y = (normal - x * normal:Dot(x)).Unit
	return CFrame.fromMatrix(at, x, y, x:Cross(y))
end

type Arm = { Upper: number, Lower: number, Bend: Vector3, RestUpper: CFrame, RestLower: CFrame }

local function arm(shoulder: Vector3, elbow: Vector3, wrist: Vector3): Arm
	local a, b = elbow - shoulder, wrist - elbow
	local normal = a:Cross(b)
	local reach = (wrist - shoulder).Unit
	return {
		Upper = a.Magnitude,
		Lower = b.Magnitude,
		Bend = (a - reach * a:Dot(reach)).Unit,
		RestUpper = bone(shoulder, a, normal):Inverse(),
		RestLower = bone(elbow, b, normal):Inverse(),
	}
end

local LEFT = arm(joints.ShoulderL, joints.ElbowL, joints.WristL)
local RIGHT = arm(joints.ShoulderR, joints.ElbowR, joints.WristR)
BossPose.RightReach = RIGHT.Upper + RIGHT.Lower
BossPose.LeftReach = LEFT.Upper + LEFT.Lower

-- Place le coude ; rend le déplacement du bras et de l'avant-bras
local function bend(limb: Arm, shoulder: Vector3, wrist: Vector3, toward: Vector3): (CFrame, CFrame)
	local reach = wrist - shoulder
	local far = math.clamp(reach.Magnitude, math.abs(limb.Upper - limb.Lower) + 0.01, limb.Upper + limb.Lower - 0.01)
	local along = reach.Unit
	local foot = (limb.Upper ^ 2 - limb.Lower ^ 2 + far ^ 2) / (2 * far)
	local side = (toward - along * toward:Dot(along)).Unit
	local elbow = shoulder + along * foot + side * math.sqrt(math.max(0, limb.Upper ^ 2 - foot ^ 2))
	local normal = (elbow - shoulder):Cross(shoulder + along * far - elbow)
	return bone(shoulder, elbow - shoulder, normal) * limb.RestUpper,
		bone(elbow, wrist - elbow, normal) * limb.RestLower
end

local function around(pivot: Vector3, turn: CFrame): CFrame
	return CFrame.new(pivot) * turn * CFrame.new(-pivot)
end

function BossPose.idle(t: number): Pose
	local idle = Config.Idle
	local breath = t * TAU / idle.Breath
	local late = breath - idle.Sword.Lag
	local sway =
		Vector3.new(math.sin(late * 0.5) * idle.Sword.Sway, math.sin(late) * idle.Sword.Lift, math.cos(late * 0.5) * 2)
	return {
		Lean = idle.Lean.Base + math.sin(breath) * idle.Lean.Swing,
		Twist = math.sin(breath * 0.5) * idle.Twist,
		Roll = math.sin(breath * 0.5 + 0.8) * idle.Roll,
		Rise = math.sin(breath + 0.4) * idle.Rise,
		Nod = idle.Nod.Base + math.sin(breath - 0.5) * idle.Nod.Swing,
		-- Il balaie l'arène du regard et s'attarde de chaque côté
		Look = math.clamp(math.sin(t * TAU / idle.Look.Seconds) * 1.6, -1, 1) * idle.Look.Swing,
		Elbow = RIGHT.Bend,
		Sword = CFrame.new(sway) * SWORD * CFrame.Angles(math.sin(late) * 0.03, 0, math.sin(late * 0.5) * 0.05),
		Hand = PLANTED,
		Power = idle.Power.Base + math.sin(breath) * idle.Power.Swing,
		Heat = 0,
		Shake = 0,
	}
end

function BossPose.mix(a: Pose, b: Pose, share: number): Pose
	local function n(from: number, to: number): number
		return from + (to - from) * share
	end
	return {
		Lean = n(a.Lean, b.Lean),
		Twist = n(a.Twist, b.Twist),
		Roll = n(a.Roll, b.Roll),
		Rise = n(a.Rise, b.Rise),
		Nod = n(a.Nod, b.Nod),
		Look = n(a.Look, b.Look),
		Elbow = a.Elbow:Lerp(b.Elbow, share),
		Sword = a.Sword:Lerp(b.Sword, share),
		Hand = a.Hand:Lerp(b.Hand, share),
		Power = math.clamp(n(a.Power, b.Power), 0, 1),
		Heat = math.clamp(n(a.Heat, b.Heat), 0, 1),
		Shake = math.max(0, n(a.Shake, b.Shake)),
	}
end

local EASES: { [string]: (number) -> number } = {
	In = function(x)
		return x * x
	end,
	Out = function(x)
		return 1 - (1 - x) ^ 3
	end,
	InOut = function(x)
		return x * x * (3 - 2 * x)
	end,
	Back = function(x)
		local y = x - 1
		return 1 + 2.7 * y ^ 3 + 1.7 * y ^ 2
	end,
}

-- Pose d'un geste `elapsed` secondes après son départ ; `t` : l'heure, pour le repos qu'il quitte et retrouve.
-- `way` : 1 ou -1, le sens du balayage (Beam)
function BossPose.clip(name: string, elapsed: number, t: number, way: number?): Pose
	local keys = Config.Clips[name].Keys
	local side = if Config.Clips[name].Mirror then way or 1 else 1
	local idle = BossPose.idle(t)
	local function read(key: Config.Key): Pose
		if key.Idle then
			return idle
		end
		return {
			Lean = key.Lean or idle.Lean,
			Twist = if key.Twist then key.Twist * side else idle.Twist,
			Roll = if key.Roll then key.Roll * side else idle.Roll,
			Rise = key.Rise or idle.Rise,
			Nod = key.Nod or idle.Nod,
			Look = if key.Look then key.Look * side else idle.Look,
			Elbow = key.Elbow or idle.Elbow,
			Sword = if key.Sword then blade(key.Sword) else idle.Sword,
			Hand = if key.Hand then palm(key.Hand) else idle.Hand,
			Power = key.Power or idle.Power,
			Heat = key.Heat or 0,
			Shake = key.Shake or 0,
		}
	end
	for index = 2, #keys do
		local from, to = keys[index - 1], keys[index]
		if elapsed < to.Time then
			local share = math.clamp((elapsed - from.Time) / (to.Time - from.Time), 0, 1)
			return BossPose.mix(read(from), read(to), EASES[to.Ease or "InOut"](share))
		end
	end
	return read(keys[#keys])
end

-- Déplacement de chaque pièce depuis sa place d'origine, dans le repère de l'arène
function BossPose.solve(pose: Pose, t: number): { [string]: CFrame }
	local shiver = t % 100 -- math.noise perd sa précision avec une heure de serveur
	local lean = pose.Lean + math.noise(shiver * 11, 0.5) * pose.Shake
	local roll = pose.Roll + math.noise(0.5, shiver * 13) * pose.Shake
	local body = CFrame.new(0, pose.Rise, 0)
		* around(
			joints.Waist,
			CFrame.Angles(0, math.rad(pose.Twist), 0) * CFrame.Angles(math.rad(lean), 0, math.rad(roll))
		)
	local head = body
		* around(joints.Neck, CFrame.Angles(0, math.rad(pose.Look), 0) * CFrame.Angles(math.rad(pose.Nod), 0, 0))
	local sword = pose.Sword * SWORD:Inverse()
	local hand = pose.Hand * PLANTED:Inverse()
	local upperL, lowerL = bend(LEFT, body * joints.ShoulderL, pose.Hand.Position, LEFT.Bend)
	local upperR, lowerR = bend(RIGHT, body * joints.ShoulderR, sword * joints.WristR, pose.Elbow)
	local function pad(pivot: Vector3, upper: CFrame): CFrame
		return body * around(pivot, CFrame.new():Lerp((body:Inverse() * upper).Rotation, Config.PadFollow))
	end
	local function wheel(pivot: Vector3, turns: number): CFrame
		-- `turns` part de l'heure du serveur : sans le reste de la division, l'angle serait trop grand pour être précis
		return body * around(pivot, CFrame.Angles(0, 0, -(turns % 1) * TAU))
	end
	-- Trois petits efforts vers minuit, puis l'aiguille retombe
	local strain = (t % clock.Strain.Seconds) / clock.Strain.Seconds
	local push = if strain < 0.75 then math.floor(strain * 4 + 1) / 3 else 0
	return {
		Body = body,
		Head = head,
		ShoulderL = pad(joints.PadL, upperL),
		ShoulderR = pad(joints.PadR, upperR),
		UpperL = upperL,
		LowerL = lowerL,
		HandL = hand,
		UpperR = upperR,
		LowerR = lowerR,
		HandR = sword,
		Sword = sword,
		HaloIn = wheel(joints.Halo, t * clock.HaloIn / 60),
		HaloOut = wheel(joints.Halo, t * clock.HaloOut / 60),
		DialGear = wheel(joints.Dial, t * clock.DialGear / 60),
		ClockHand0 = body,
		ClockHand1 = wheel(joints.Dial, push * clock.Strain.Degrees / 360),
	}
end

-- Le rayon `elapsed` secondes après le départ de `Beam`, dans le repère de l'arène : sa ligne au ras du sol, d'où
-- à où, ou rien quand il ne tire pas. On est touché à moins de `Ray.Radius` de cette ligne.
function BossPose.ray(elapsed: number, way: number?): (Vector3?, Vector3?)
	local ray = Config.Ray
	if elapsed < ray.From or elapsed > ray.To then
		return nil, nil
	end
	local angle = math.rad(-ray.Half + 2 * ray.Half * (elapsed - ray.From) / (ray.To - ray.From)) * (way or 1)
	local far = Vector3.new(math.sin(angle), 0, math.cos(angle)) * ray.Reach
	return ray.Pivot, ray.Pivot + far
end

-- `origin` : centre du sol de l'arène, tourné comme elle. Le modèle doit être dans sa pose d'origine.
function BossPose.new(model: Instance, origin: CFrame): Rig
	local rig: Rig = { Origin = origin, Parts = {}, Rests = {}, Pieces = {}, Glows = {}, Power = -1, Heat = 0 }
	for _, part in model:GetDescendants() do
		local words = string.split(part.Name, "__")
		if part:IsA("BasePart") and words[1] == "Titan" then
			table.insert(rig.Parts, part)
			table.insert(rig.Rests, origin:ToObjectSpace(part.CFrame))
			table.insert(rig.Pieces, words[2])
			if words[3] and GLOW_PIECES[words[2]] then
				table.insert(rig.Glows, { Part = part, Color = part.Color })
			end
		end
	end
	return rig
end

function BossPose.apply(rig: Rig, pose: Pose, t: number)
	local moves = BossPose.solve(pose, t)
	local places = table.create(#rig.Parts)
	for index, piece in rig.Pieces do
		places[index] = rig.Origin * (moves[piece] or moves.Body) * rig.Rests[index]
	end
	workspace:BulkMoveTo(rig.Parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	if math.abs(pose.Power - rig.Power) > 0.02 or math.abs(pose.Heat - rig.Heat) > 0.02 then
		rig.Power, rig.Heat = pose.Power, pose.Heat
		for _, glow in rig.Glows do
			glow.Part.Color = glow.Color:Lerp(FLASH, pose.Power * FLASH_SHARE):Lerp(EMBER, pose.Heat)
		end
	end
end

return BossPose
