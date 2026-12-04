--!strict
-- Coups PROVISOIRES du set Light, variante entraînement : 3 coups joués en boucle (taille en
-- diagonale, revers horizontal, estoc). Animation procédurale sur 3 articulations du bras droit
-- et du buste (R15), en attendant les vraies animations de l'étape 9 bis. Rien n'est répliqué.
-- Les avatars récents ont des AnimationConstraint à la place des Motor6D : les deux ont la même
-- propriété Transform, écrite par l'Animator.

local RunService = game:GetService("RunService")

-- Angles en degrés : sp = épaule vers l'avant, sy = épaule vers la gauche (+) ou la droite (-),
-- e = coude plié, w = buste tourné vers la gauche (+), l = buste penché en avant
type Pose = { sp: number, sy: number, e: number, w: number, l: number }

local GUARD: Pose = { sp = 55, sy = 10, e = 70, w = -10, l = 0 }

-- Pour chaque coup : armé, impact, fin de geste (puis retour en garde)
local STRIKES: { { Pose } } = {
	{
		{ sp = 150, sy = -35, e = 60, w = -30, l = -4 },
		{ sp = 70, sy = 20, e = 15, w = 15, l = 8 },
		{ sp = 20, sy = 50, e = 10, w = 30, l = 10 },
	},
	{
		{ sp = 85, sy = 70, e = 80, w = 35, l = 0 },
		{ sp = 85, sy = 0, e = 10, w = -10, l = 4 },
		{ sp = 80, sy = -55, e = 5, w = -35, l = 4 },
	},
	{
		{ sp = 60, sy = -10, e = 120, w = -25, l = -5 },
		{ sp = 88, sy = 5, e = 0, w = 20, l = 14 },
		{ sp = 85, sy = 5, e = 5, w = 18, l = 12 },
	},
}

export type Handle = {
	Strike: (self: Handle, index: number) -> (),
	Destroy: (self: Handle) -> (),
}

local Swing = {}

Swing.Count = #STRIKES

local function mix(a: Pose, b: Pose, alpha: number): Pose
	return {
		sp = a.sp + (b.sp - a.sp) * alpha,
		sy = a.sy + (b.sy - a.sy) * alpha,
		e = a.e + (b.e - a.e) * alpha,
		w = a.w + (b.w - a.w) * alpha,
		l = a.l + (b.l - a.l) * alpha,
	}
end

type Joint = { Transform: CFrame }

local function joint(character: Model, partName: string, jointName: string): Joint?
	local part = character:FindFirstChild(partName)
	local motor = part and part:FindFirstChild(jointName)
	if motor and (motor:IsA("Motor6D") or motor:IsA("AnimationConstraint")) then
		return (motor :: any) :: Joint
	end
	return nil
end

-- `impactDelay` : du début du geste à l'impact ; `interval` : durée d'un coup complet.
-- Retourne nil si le personnage n'a pas les articulations attendues (R6).
-- À la fin, Destroy remet les articulations à zéro : l'Animator reprend la main à l'image suivante.
function Swing.attach(character: Model, impactDelay: number, interval: number): Handle?
	local shoulder = joint(character, "RightUpperArm", "RightShoulder")
	local elbow = joint(character, "RightLowerArm", "RightElbow")
	local waist = joint(character, "UpperTorso", "Waist")
	if not (shoulder and elbow and waist) then
		return nil
	end

	local windup = impactDelay * 0.65
	local follow = impactDelay + (interval - impactDelay) * 0.25
	local recover = interval * 0.95

	local strikeIndex = 0
	local startedAt = 0
	local from = GUARD
	local current = GUARD

	local function poseAt(elapsed: number): Pose
		local keys = STRIKES[strikeIndex]
		if not keys or elapsed >= recover then
			return GUARD
		end
		if elapsed < windup then
			local a = elapsed / windup
			return mix(from, keys[1], 1 - (1 - a) * (1 - a))
		elseif elapsed < impactDelay then
			local a = (elapsed - windup) / (impactDelay - windup)
			return mix(keys[1], keys[2], a * a) -- le coup accélère jusqu'à l'impact
		elseif elapsed < follow then
			local a = (elapsed - impactDelay) / (follow - impactDelay)
			return mix(keys[2], keys[3], 1 - (1 - a) * (1 - a))
		end
		local a = (elapsed - follow) / (recover - follow)
		return mix(keys[3], GUARD, a * a * (3 - 2 * a))
	end

	-- Stepped passe après l'Animator : on écrase la pose des 3 articulations pour cette image
	local connection = RunService.Stepped:Connect(function()
		current = poseAt(os.clock() - startedAt)
		shoulder.Transform = CFrame.Angles(0, math.rad(current.sy), 0) * CFrame.Angles(math.rad(current.sp), 0, 0)
		elbow.Transform = CFrame.Angles(math.rad(current.e), 0, 0)
		waist.Transform = CFrame.Angles(0, math.rad(current.w), 0) * CFrame.Angles(-math.rad(current.l), 0, 0)
	end)

	local handle = {} :: Handle
	function handle:Strike(index: number)
		from = current
		strikeIndex = math.clamp(index, 1, #STRIKES)
		startedAt = os.clock()
	end
	function handle:Destroy()
		connection:Disconnect()
		shoulder.Transform = CFrame.identity
		elbow.Transform = CFrame.identity
		waist.Transform = CFrame.identity
	end
	return handle
end

return Swing
