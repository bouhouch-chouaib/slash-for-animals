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
	Dark: number?, -- 1 : ses lumières sont éteintes ; rien : allumées
	Midnight: number,
	Burst: number, -- secondes depuis l'explosion, 0 avant
}
-- Un coup porté : `Elapsed`, secondes depuis le début de son annonce ; `At`, milieu de la zone au sol, dans le repère de
-- l'arène ; `Axis`, sens de la lame, vecteur unité horizontal (Sword)
export type Strike = { Name: string, Elapsed: number, At: Vector3, Axis: Vector3? }
export type Hit = { At: number, Force: number, Side: number } -- heure ; 1 pour un coup normal ; -1 à droite, 1 à gauche
export type Rig = {
	Origin: CFrame,
	Parts: { BasePart },
	Rests: { CFrame },
	Pieces: { string },
	Glows: { { Part: BasePart, Color: Color3, Live: boolean, Kept: boolean } }, -- Live : suit Power et Heat ; Kept : survit à l'explosion
	Power: number,
	Heat: number,
	Dark: number,
}

local BossPose = {}

local TAU = 2 * math.pi
local GLOW_PIECES = { Sword = true, Head = true, Body = true }
local FLASH = Color3.fromRGB(205, 240, 255)
local EMBER = Color3.fromRGB(255, 122, 34)
local OFF = Color3.fromRGB(34, 38, 66) -- lumières éteintes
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

local function trunk(rise: number, lean: number, twist: number, roll: number): CFrame
	return CFrame.new(0, rise, 0)
		* around(joints.Waist, CFrame.Angles(0, math.rad(twist), 0) * CFrame.Angles(math.rad(lean), 0, math.rad(roll)))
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
		Dark = 0,
		Midnight = 0,
		Burst = 0,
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
		Dark = n(a.Dark or 0, b.Dark or 0),
		Midnight = n(a.Midnight, b.Midnight),
		Burst = math.max(a.Burst, b.Burst),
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

BossPose.Eases = EASES

-- Pose d'un geste `elapsed` secondes après son départ ; `t` : l'heure, pour le repos qu'il quitte et retrouve.
-- `way` : 1 ou -1, le sens du balayage (Beam)
function BossPose.clip(name: string, elapsed: number, t: number, way: number?): Pose
	local keys = Config.Clips[name].Keys
	local blast = Config.Clips[name].Blast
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
			Dark = key.Dark or 0,
			Midnight = key.Midnight or 0,
			Burst = if blast then math.max(0, elapsed - blast) else 0,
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

-- Le bras à cette clé, posé sur la cible, levé, ou à sa place dans `pose`
local function limbAt(strike: Strike, key: Config.StrikeKey, pose: Pose): CFrame
	if strike.Name == "Claw" then
		if key.At == "Rest" then
			return pose.Hand
		end
		local claw = Config.Strikes.Claw
		local down = strike.At + claw.Palm
		if key.At == "Down" then
			return CFrame.new(down)
		end
		local axis = claw.Fingers:Cross(Vector3.new(0, 1, 0)).Unit
		return CFrame.new(joints.WristL:Lerp(down, key.Along or 1) + Vector3.new(0, key.High or 0, 0))
			* CFrame.fromAxisAngle(axis, math.rad(key.Tilt or 0))
	end
	if key.At == "Rest" then
		return pose.Sword
	end
	local set = Config.Strikes.Sword
	local axis = strike.Axis or Vector3.new(0, 0, 1)
	local face = Vector3.new(-axis.Z, 0, axis.X) -- le tranchant part devant
	if key.At == "Over" then
		return blade({ Grip = set.Raised, Point = Vector3.new(0, 1, 0) - axis * set.Back, Face = face })
	end
	local drop = set.Grip - set.Tip
	local tip = strike.At + axis * set.Reach + Vector3.new(0, set.Tip, 0)
	local grip = tip - axis * math.sqrt(set.Length ^ 2 - drop ^ 2) + Vector3.new(0, drop, 0)
	return blade({ Grip = grip, Point = tip - grip, Face = face })
end

-- Penche, tourne et incline le buste juste assez pour que chaque bras atteigne sa main. `loose` : main gauche, épée, de
-- 0 (au sol) à 1 (en l'air). Le buste ne court pas après un bras levé : c'est lui qui se rapproche. Ce qui est au sol ne bouge pas
local function settle(pose: Pose, loose: { number })
	local set = Config.Settle
	local wrists = { pose.Hand.Position, pose.Sword * SWORD:Inverse() * joints.WristR }
	local shoulders = { joints.ShoulderL, joints.ShoulderR }
	local longs = { BossPose.LeftReach * set.Share, BossPose.RightReach * set.Share }
	local function missing(index: number, body: CFrame): (number, Vector3)
		local reach = wrists[index] - body * shoulders[index]
		return reach.Magnitude - longs[index], reach.Unit
	end
	for _ = 1, set.Steps do
		local body = trunk(pose.Rise, pose.Lean, pose.Twist, pose.Roll)
		local waist = body * joints.Waist
		local lean, twist, roll, rise = 0, 0, 0, 0
		for index in wrists do
			local over, way = missing(index, body)
			over -= loose[index] * set.Loose
			if over > 0 then
				-- Studs gagnés vers la main : un radian de chaque axe, ou un stud plus bas. Un axe qui n'aide pas ne bouge pas
				local radius = body * shoulders[index] - waist
				local x = body.XVector:Cross(radius):Dot(way) / set.Radian
				local y = Vector3.new(0, 1, 0):Cross(radius):Dot(way) / set.Radian
				local z = body.ZVector:Cross(radius):Dot(way) / set.Radian
				local gain = x * x + y * y + (z * z + way.Y * way.Y) * set.Shy + set.Damp
				local turn = math.deg(over / gain / set.Radian)
				lean += x * turn
				twist += y * turn
				roll += z * turn * set.Shy
				rise += way.Y * over / gain * set.Shy
			end
		end
		if lean == 0 and twist == 0 and roll == 0 and rise == 0 then
			break
		end
		pose.Lean = math.clamp(pose.Lean + lean, set.Lean[1], set.Lean[2])
		pose.Twist = math.clamp(pose.Twist + twist, -set.Twist, set.Twist)
		pose.Roll = math.clamp(pose.Roll + roll, -set.Roll, set.Roll)
		pose.Rise = math.max(pose.Rise + rise, set.Rise)
	end
	local body = trunk(pose.Rise, pose.Lean, pose.Twist, pose.Roll)
	for index in wrists do
		local over, way = missing(index, body)
		if over > 0 and loose[index] > 0 then
			if index == 1 then
				pose.Hand -= way * over
			else
				pose.Sword -= way * over
			end
		end
	end
end

-- `base` (repos ou geste en cours) avec les coups portés en ce moment. Main et épée peuvent frapper en même temps
function BossPose.strikes(base: Pose, strikes: { Strike }): Pose
	local pose, busy = base, false
	local loose = { 0, 0 }
	for _, strike in strikes do
		local clip = (Config.Strikes :: any)[strike.Name]
		local keys: { Config.StrikeKey } = clip.Keys
		if strike.Elapsed <= 0 or strike.Elapsed >= clip.Seconds then
			continue
		end
		if not busy then
			pose, busy = table.clone(base), true
		end
		for index = 2, #keys do
			local a, b = keys[index - 1], keys[index]
			if strike.Elapsed < b.Time then
				local share = EASES[b.Ease]((strike.Elapsed - a.Time) / (b.Time - a.Time))
				local limb = limbAt(strike, a, base):Lerp(limbAt(strike, b, base), share)
				local from, to = if a.At == "Down" then 0 else 1, if b.At == "Down" then 0 else 1
				local air = from + (to - from) * share
				if strike.Name == "Claw" then
					loose[1] = air
					pose.Hand = limb
				else
					loose[2] = air
					pose.Sword = limb
					local armed = if a.At == "Rest" then share elseif b.At == "Rest" then 1 - share else 1
					pose.Elbow = base.Elbow:Lerp(Config.Strikes.Sword.Elbow, math.clamp(armed, 0, 1))
				end
				pose.Lean += a.Lean + (b.Lean - a.Lean) * share
				pose.Rise += a.Rise + (b.Rise - a.Rise) * share
				pose.Nod += a.Nod + (b.Nod - a.Nod) * share
				pose.Power = math.clamp(math.max(pose.Power, a.Power + (b.Power - a.Power) * share), 0, 1)
				pose.Shake = math.max(pose.Shake, a.Shake + (b.Shake - a.Shake) * share)
				local toward = math.deg(math.atan2(strike.At.X - joints.Neck.X, strike.At.Z - joints.Neck.Z))
				local aim = math.clamp(a.Aim + (b.Aim - a.Aim) * share, 0, 1)
				pose.Look += (math.clamp(toward, -Config.Settle.Look, Config.Settle.Look) - pose.Look) * aim
				break
			end
		end
	end
	if busy then
		settle(pose, loose)
	end
	return pose
end

-- `pose` avec le recul des derniers coups reçus. Le corps encaisse, les mains ne bougent pas : les zones à frapper non plus
function BossPose.flinch(pose: Pose, hits: { Hit }, now: number): Pose
	local set = Config.Flinch
	local push, sway, weight = 0, 0, 0
	for _, hit in hits do
		local age = now - hit.At
		if age >= 0 and age < set.Seconds then
			local fade = math.exp(-age / set.Fade) * hit.Force
			push += fade * math.cos(age * set.Beat)
			sway += fade * math.sin(age * set.Beat) * hit.Side
			weight += fade
		end
	end
	if weight < 0.01 then
		return pose
	end
	push = math.clamp(push, -set.Most, set.Most)
	sway = math.clamp(sway, -set.Most, set.Most)
	local hurt = table.clone(pose)
	hurt.Lean += set.Lean * push
	hurt.Nod += set.Nod * push
	hurt.Roll += set.Roll * sway
	hurt.Shake += set.Shake * math.min(weight, 1)
	hurt.Power = math.max(hurt.Power, set.Power * math.min(weight, 1))
	return hurt
end

-- Temps écoulé pour les morceaux, ralenti compris
local function warped(since: number): number
	local keys, total = Config.Scatter.Speed, 0
	for index, key in keys do
		local after = keys[index + 1]
		if not after or since < after[1] then
			local long = since - key[1]
			local speed = if after then key[2] + (after[2] - key[2]) * long / (after[1] - key[1]) else key[2]
			return total + (key[2] + speed) / 2 * long
		end
		total += (key[2] + after[2]) / 2 * (after[1] - key[1])
	end
	return total
end

local SCATTER = Config.Scatter
local LANDED = blade(SCATTER.Sword.Rest)
local FLIGHT = 0
for _, event in Config.Clips.Defeat.Events do
	if event.Name == "Plant" then
		FLIGHT = warped(event.Time - (Config.Clips.Defeat.Blast or 0))
	end
end

local function shatter(moves: { [string]: CFrame }, since: number)
	local age = warped(since)
	local slide = (1 - math.exp(-SCATTER.Drag * age)) / SCATTER.Drag
	for name, piece in SCATTER.Pieces do
		local move = moves[name]
		local centre = move * piece.At
		local spin = piece.Spin * age
		moves[name] = CFrame.new(centre + piece.Push * slide - Vector3.new(0, SCATTER.Fall * age * age / 2, 0))
			* CFrame.Angles(math.rad(spin.X), math.rad(spin.Y), math.rad(spin.Z))
			* CFrame.new(-centre)
			* move
	end
	local sword = SCATTER.Sword
	local share = math.min(1, age / FLIGHT)
	local from = moves.Sword * SWORD
	local at = from.Position:Lerp(LANDED.Position, share) + Vector3.new(0, 4 * sword.Arch * share * (1 - share), 0)
	local turn = from.Rotation:Lerp(LANDED.Rotation, share) * CFrame.Angles(0, 0, sword.Turns * TAU * share)
	-- Plantée, elle vibre encore un peu autour de sa pointe
	local rest = age - FLIGHT
	if rest > 0 then
		local tip = LANDED * SWORD:PointToObjectSpace(Config.SwordTip)
		local quiver = math.rad(2.4) * math.exp(-rest * 4) * math.sin(rest * 34)
		moves.Sword = around(tip, CFrame.Angles(0, 0, quiver)) * LANDED * SWORD:Inverse()
	else
		moves.Sword = CFrame.new(at) * turn * SWORD:Inverse()
	end
end

-- Déplacement de chaque pièce depuis sa place d'origine, dans le repère de l'arène
function BossPose.solve(pose: Pose, t: number): { [string]: CFrame }
	local shiver = t % 100 -- math.noise perd sa précision avec une heure de serveur
	local lean = pose.Lean + math.noise(shiver * 11, 0.5) * pose.Shake
	local roll = pose.Roll + math.noise(0.5, shiver * 13) * pose.Shake
	local body = trunk(pose.Rise, lean, pose.Twist, roll)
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
	push += (1 - push) * pose.Midnight
	local moves = {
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
	if pose.Burst > 0 then
		shatter(moves, pose.Burst)
	end
	return moves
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

-- La caméra d'une cinématique, dans le repère de l'arène, et son angle de vue
function BossPose.camera(name: string, elapsed: number): (CFrame, number)
	local shots = Config.Camera[name]
	local shake = CFrame.identity
	for _, hit in Config.Shakes[name] do
		local since = (elapsed - hit[1]) / hit[3]
		if since >= 0 and since < 1 then
			local force, beat = hit[2] * (1 - since) ^ 2, elapsed * 22
			shake *= CFrame.new(math.noise(beat, 3) * force, math.noise(5, beat) * force * 1.6, 0) * CFrame.Angles(
				0,
				0,
				math.noise(beat, 9) * force * 0.02
			)
		end
	end
	for index = 2, #shots do
		local a, b = shots[index - 1], shots[index]
		if elapsed < b.Time and not b.Cut then
			local share = EASES.InOut(math.clamp((elapsed - a.Time) / (b.Time - a.Time), 0, 1))
			return CFrame.lookAt(a.From:Lerp(b.From, share), a.To:Lerp(b.To, share)) * shake,
				a.Fov + (b.Fov - a.Fov) * share
		end
	end
	local last = shots[#shots]
	return CFrame.lookAt(last.From, last.To) * shake, last.Fov
end

-- `origin` : centre du sol de l'arène, tourné comme elle. Le modèle doit être dans sa pose d'origine.
function BossPose.new(model: Instance, origin: CFrame): Rig
	local rig: Rig =
		{ Origin = origin, Parts = {}, Rests = {}, Pieces = {}, Glows = {}, Power = -1, Heat = 0, Dark = 0 }
	for _, part in model:GetDescendants() do
		local words = string.split(part.Name, "__")
		if part:IsA("BasePart") and words[1] == "Titan" then
			table.insert(rig.Parts, part)
			table.insert(rig.Rests, origin:ToObjectSpace(part.CFrame))
			table.insert(rig.Pieces, words[2])
			if words[3] then
				table.insert(rig.Glows, {
					Part = part,
					Color = part.Color,
					Live = GLOW_PIECES[words[2]] == true,
					Kept = words[2] == "Sword",
				})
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
	local dark = math.max(pose.Dark or 0, math.min(1, pose.Burst / Config.Scatter.Dark))
	if
		math.abs(pose.Power - rig.Power) > 0.02
		or math.abs(pose.Heat - rig.Heat) > 0.02
		or math.abs(dark - rig.Dark) > 0.02
	then
		rig.Power, rig.Heat, rig.Dark = pose.Power, pose.Heat, dark
		for _, glow in rig.Glows do
			local color = glow.Color
			if glow.Live then
				color = color:Lerp(FLASH, pose.Power * FLASH_SHARE):Lerp(EMBER, pose.Heat)
			end
			glow.Part.Color = color:Lerp(OFF, if glow.Kept then pose.Dark or 0 else dark)
		end
	end
end

return BossPose
