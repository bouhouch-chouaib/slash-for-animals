--!strict
-- Geste de lancer PROVISOIRE (set Light), fait par code sur le bras droit et le buste : le bras
-- s'arme en arrière pendant l'élan, puis part vers l'avant et lâche la lame.
-- Remplacé par les vraies animations à l'étape 9 bis. Rien n'est répliqué.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Rig = require(ReplicatedStorage.Shared.Rig)

-- Angles en degrés : sp = épaule vers l'avant, e = coude plié, w = buste tourné vers la gauche (+)
type Pose = { sp: number, e: number, w: number }

local REST: Pose = { sp = 0, e = 0, w = 0 }
local ARMED: Pose = { sp = 165, e = 85, w = -35 } -- bras levé, lame derrière la tête
local THROWN: Pose = { sp = 45, e = 5, w = 30 } -- bras tendu vers le couloir

export type Handle = { Destroy: (self: Handle) -> () }

local ThrowPose = {}

local function mix(a: Pose, b: Pose, alpha: number): Pose
	return {
		sp = a.sp + (b.sp - a.sp) * alpha,
		e = a.e + (b.e - a.e) * alpha,
		w = a.w + (b.w - a.w) * alpha,
	}
end

-- `armSeconds` : durée de l'élan ; `throwSeconds` : durée du geste vers l'avant.
-- Retourne nil si le personnage n'a pas les articulations attendues (R6).
function ThrowPose.play(character: Model, armSeconds: number, throwSeconds: number): Handle?
	local shoulder, elbow, waist = Rig.swordArm(character)
	if not (shoulder and elbow and waist) then
		return nil
	end
	local startedAt = os.clock()

	local connection = RunService.Stepped:Connect(function()
		local elapsed = os.clock() - startedAt
		local pose: Pose
		if elapsed < armSeconds then
			local a = elapsed / math.max(armSeconds, 0.01)
			pose = mix(REST, ARMED, 1 - (1 - a) * (1 - a))
		else
			local a = math.min((elapsed - armSeconds) / math.max(throwSeconds, 0.01), 1)
			pose = mix(ARMED, THROWN, a * a)
		end
		shoulder.Transform = CFrame.Angles(math.rad(pose.sp), 0, 0)
		elbow.Transform = CFrame.Angles(math.rad(pose.e), 0, 0)
		waist.Transform = CFrame.Angles(0, math.rad(pose.w), 0)
	end)

	local handle = {} :: Handle
	function handle:Destroy()
		connection:Disconnect()
		shoulder.Transform = CFrame.identity
		elbow.Transform = CFrame.identity
		waist.Transform = CFrame.identity
	end
	return handle
end

return ThrowPose
