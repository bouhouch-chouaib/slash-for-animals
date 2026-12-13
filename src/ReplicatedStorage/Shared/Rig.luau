--!strict
-- Articulations d'un personnage R15 pour les gestes PROVISOIRES faits par code (entraînement,
-- lancer), en attendant les vraies animations de l'étape 9 bis.
-- Les avatars récents ont des AnimationConstraint à la place des Motor6D : les deux ont la même
-- propriété Transform, écrite par l'Animator. L'écrire dans RunService.Stepped la remplace pour
-- une image.

export type Joint = { Transform: CFrame }

local Rig = {}

function Rig.joint(character: Model, partName: string, jointName: string): Joint?
	local part = character:FindFirstChild(partName)
	local motor = part and part:FindFirstChild(jointName)
	if motor and (motor:IsA("Motor6D") or motor:IsA("AnimationConstraint")) then
		return (motor :: any) :: Joint
	end
	return nil
end

-- Repère de l'articulation dans la pièce parente et dans le membre :
-- membre = parent * a * Transform * b:Inverse()
function Rig.frames(joint: Joint): (CFrame, CFrame)
	local motor = joint :: any
	if motor:IsA("Motor6D") then
		return motor.C0, motor.C1
	end
	local a, b = motor.Attachment0, motor.Attachment1
	return if a then a.CFrame else CFrame.identity, if b then b.CFrame else CFrame.identity
end

-- Épaule droite, coude droit et buste ; nil si le personnage n'a pas ces articulations (R6)
function Rig.swordArm(character: Model): (Joint?, Joint?, Joint?)
	return Rig.joint(character, "RightUpperArm", "RightShoulder"),
		Rig.joint(character, "RightLowerArm", "RightElbow"),
		Rig.joint(character, "UpperTorso", "Waist")
end

return Rig
