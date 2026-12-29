--!strict
-- La pose du titan pendant le combat (doc 14 §5), pour le vrai modèle comme pour le provisoire : les gestes de Config/BossScene
-- à l'heure annoncée par le serveur, fondus l'un dans l'autre quand ils se suivent de près. Rien n'est gardé en mémoire : deux
-- joueurs voient la même pose au même instant.
-- La main et l'épée abattues sur un joueur dépendent de sa place : elles sont posées ici d'après BossMath, qui dit au même
-- moment ce qu'on peut frapper. Leurs gestes définitifs (`Claw`, `Sword`) sont à venir (Chouaib).
-- Repère : le centre du sol de l'arène.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boss = require(ReplicatedStorage.Config.Boss)
local BossScene = require(ReplicatedStorage.Config.BossScene)
local BossMath = require(ReplicatedStorage.Shared.BossMath)
local BossPose = require(ReplicatedStorage.Shared.BossPose)

export type Clip = { Name: string, Start: number, Until: number }

local BLEND_IN, BLEND_OUT = 0.2, 0.4 -- d'un geste à l'autre

local SWORD_LENGTH = 72
local SLAM_GRIP, SLAM_TIP = 11, -1.5 -- hauteurs de la poignée et de la pointe, abattue sur un joueur
local RAISED = { Grip = Vector3.new(-68, 111, -56), Point = Vector3.new(-0.12, 0.95, 0.25) }

local FINGERS = Vector3.new(-0.82, 0, 0.57) -- vers où pointent les doigts de la main gauche
local RAISE_TILT = math.rad(28) -- main levée : ils se dressent
local TREMBLE = 0.008 -- coincée, elle tire pour se libérer

-- Le corps suit le coup : il s'arme en arrière, puis bascule sur cette part de l'annonce
local ARM_LEAN, SLAM_LEAN, FALLS = -6, 12, 0.7
-- Un bras trop court : le corps se penche et tourne vers sa cible, juste ce qu'il faut
local SPARE = 0.5 -- studs de bras gardés en réserve
local TRIES, TILT, FIRM = 4, 0.5, 0.02 -- corrections par image, angle d'essai en degrés, amorti
local MOST_LEAN, MOST_TWIST = 45, 35

local joints = BossScene.Joints

local Gesture = {}

local function smooth(x: number): number
	local share = math.clamp(x, 0, 1)
	return share * share * (3 - 2 * share)
end

-- L'épée vue comme BossPose : X vers le dos de la lame, Y vers la pointe
local function blade(grip: Vector3, point: Vector3, back: Vector3): CFrame
	local y = point.Unit
	local x = (back - y * back:Dot(y)).Unit
	return CFrame.fromMatrix(grip, x, y, x:Cross(y))
end

local ARMED = blade(RAISED.Grip, RAISED.Point, Vector3.new(0, 0, -1))

local function fromCenter(attack: BossMath.Attack): Vector3
	return Vector3.new(attack.X - Boss.Arena.X, 0, attack.Z - Boss.Arena.Z)
end

-- L'épée tombée sur la ligne de cette attaque
local function swordDown(attack: BossMath.Attack): CFrame
	local axis = Vector3.new(attack.Axis.X, 0, attack.Axis.Z)
	local drop = SLAM_GRIP - SLAM_TIP
	local tip = fromCenter(attack) + axis * (Boss.Sword.Length / 2) + Vector3.new(0, SLAM_TIP, 0)
	local grip = tip - axis * math.sqrt(SWORD_LENGTH ^ 2 - drop ^ 2) + Vector3.new(0, drop, 0)
	return blade(grip, tip - grip, Vector3.new(0, 1, 0))
end

-- Les gestes de tout le corps que cette attaque déclenche, à leurs heures
function Gesture.clipsOf(attack: BossMath.Attack): { Clip }
	local function clip(name: string, start: number): Clip
		return { Name = name, Start = start, Until = start + (BossScene.Clips :: any)[name].Seconds }
	end
	if attack.Kind == "Bolts" then
		return { clip("Bolts", attack.StartAt - Boss.Bolts.Warn) }
	elseif attack.Kind == "Shock" then
		return {
			clip("Shock", attack.StartAt - Boss.Shock.Warn),
			clip("Overheat", attack.StartAt + Boss.Overheat.After),
		}
	end
	return {}
end

-- Studs qui manquent au bras gauche et au bras droit pour tenir ce qu'ils tiennent
local function missing(pose: BossPose.Pose, now: number): (number, number)
	local moves = BossPose.solve(pose, now)
	local left = (moves.HandL * joints.WristL - moves.Body * joints.ShoulderL).Magnitude - BossPose.LeftReach
	local right = (moves.Sword * joints.WristR - moves.Body * joints.ShoulderR).Magnitude - BossPose.RightReach
	return math.max(left + SPARE, 0), math.max(right + SPARE, 0)
end

-- Approche le corps tant qu'un bras est trop court : à chaque essai, le plus petit mouvement qui comble les deux manques
local function settle(pose: BossPose.Pose, now: number)
	for _ = 1, TRIES do
		local left, right = missing(pose, now)
		if left + right < 0.05 then
			return
		end
		-- Ce que change un peu d'inclinaison, puis un peu de rotation, sur chaque bras
		pose.Lean += TILT
		local leanL, leanR = missing(pose, now)
		pose.Lean -= TILT
		pose.Twist += TILT
		local twistL, twistR = missing(pose, now)
		pose.Twist -= TILT
		local a, b = (leanL - left) / TILT, (twistL - left) / TILT
		local c, d = (leanR - right) / TILT, (twistR - right) / TILT
		local ll, lr, rr = a * a + b * b + FIRM, a * c + b * d, c * c + d * d + FIRM
		local det = ll * rr - lr * lr
		local forL, forR = (rr * left - lr * right) / det, (ll * right - lr * left) / det
		pose.Lean = math.clamp(pose.Lean - a * forL - c * forR, -MOST_LEAN, MOST_LEAN)
		pose.Twist = math.clamp(pose.Twist - b * forL - d * forR, -MOST_TWIST, MOST_TWIST)
	end
end

-- Incline le corps avec le coup : il s'arme en arrière, bascule, y reste, puis se redresse
local function lean(pose: BossPose.Pose, attack: BossMath.Attack, now: number)
	local move = (Boss :: any)[attack.Kind]
	local since = now - attack.StartAt
	if since < -move.Warn or since > move.Stuck + move.Back then
		return
	end
	local fallen = if since < 0
		then smooth((1 + since / move.Warn - FALLS) / (1 - FALLS))
		else 1 - smooth((since - move.Stuck) / move.Back)
	local held = if since < 0 then smooth((1 + since / move.Warn) / 0.4) else fallen
	pose.Lean += (ARM_LEAN + (SLAM_LEAN - ARM_LEAN) * fallen - pose.Lean) * held
	pose.Power = math.max(pose.Power, held)
end

-- La pose à cette heure. `clips` : les gestes en cours, du plus ancien au plus récent ; `limbs` : les dernières attaques de la
-- main et de l'épée
function Gesture.pose(clips: { Clip }, limbs: BossMath.Limbs, now: number): BossPose.Pose
	local pose = BossPose.idle(now)
	for _, clip in clips do
		local since, left = now - clip.Start, clip.Until - now
		if since > 0 and left > 0 then
			local share = smooth(math.min(since / BLEND_IN, left / BLEND_OUT))
			pose = BossPose.mix(pose, BossPose.clip(clip.Name, since, now), share)
		end
	end

	for _, name in { "Hand", "Sword" } do
		local attack = limbs[name]
		if attack and attack.Kind ~= "Shock" then
			lean(pose, attack, now)
		end
	end

	local tremble = math.sin(now % 100 * 34) * TREMBLE
	local claw = limbs.Hand
	if claw and now < claw.StartAt + Boss.Claw.Stuck + Boss.Claw.Back and now > claw.StartAt - Boss.Claw.Warn then
		local at, height, stuck = BossMath.handAt(limbs, now, Boss)
		local shift =
			Vector3.new(at.X - Boss.Arena.X - Boss.Hand.X, height * Boss.Hand.Lift, at.Z - Boss.Arena.Z - Boss.Hand.Z)
		local shake = if stuck then tremble else 0
		pose.Hand = CFrame.new(joints.WristL + shift)
			* CFrame.fromAxisAngle(FINGERS:Cross(Vector3.new(0, 1, 0)).Unit, math.min(height, 1) * RAISE_TILT)
			* CFrame.Angles(shake, shake, 0)
	end
	local slam = limbs.Sword
	if slam and slam.Kind == "Sword" then
		local raised, down = BossMath.swordAt(limbs, now, Boss)
		local shake = if down >= 1 then tremble else 0
		pose.Sword = pose.Sword:Lerp(ARMED, raised):Lerp(swordDown(slam), down) * CFrame.Angles(shake, 0, shake)
	end
	settle(pose, now)
	return pose
end

return Gesture
