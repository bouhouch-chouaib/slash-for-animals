--!strict
-- Lame PROVISOIRE en main pendant l'entraînement (Config/Provisional.Blade), avec sa traînée.
-- Locale au joueur : les vraies lames, visibles de tous, arrivent à l'étape 9 bis.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Provisional = require(ReplicatedStorage.Config.Provisional)
local Blocks = require(ReplicatedStorage.Shared.Blocks)

export type Handle = {
	SetSwinging: (self: Handle, on: boolean) -> (),
	SetBoost: (self: Handle, on: boolean) -> (),
	SetWidth: (self: Handle, scale: number) -> (),
	Destroy: (self: Handle) -> (),
}

local Blade = {}

function Blade.equip(character: Model): Handle?
	local hand = character:FindFirstChild("RightHand")
	if not hand or not hand:IsA("BasePart") then
		return nil
	end
	local look = Provisional.Blade
	local grip = hand:FindFirstChild("RightGripAttachment")
	local offset = if grip and grip:IsA("Attachment") then grip.Position else Vector3.zero
	-- La lame (axe +Y du modèle) sort du poing vers l'avant de la main (-Z)
	local pivot = hand.CFrame * CFrame.new(offset) * CFrame.Angles(-math.pi / 2, 0, 0)
	local model = Blocks.build("TrainingBlade", look.Blocks, pivot, { Anchored = false, CanCollide = false })
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			part.CanQuery = false
			part.CanTouch = false
		end
	end
	local root = model.PrimaryPart :: BasePart
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hand
	weld.Part1 = root
	weld.Parent = root

	local base = Instance.new("Attachment")
	base.Position = Vector3.new(0, look.TrailBase, 0)
	base.Parent = root
	local tip = Instance.new("Attachment")
	tip.Position = Vector3.new(0, look.TrailTip, 0)
	tip.Parent = root
	local trail = Instance.new("Trail")
	trail.Attachment0 = base
	trail.Attachment1 = tip
	trail.Lifetime = look.TrailSeconds
	trail.FaceCamera = true
	trail.LightEmission = 0.4
	trail.Transparency = NumberSequence.new(0.15, 1)
	trail.Color = ColorSequence.new(Color3.fromHex(look.TrailColor))
	trail.Enabled = false
	trail.Parent = root

	model.Parent = character

	local handle = {} :: Handle
	function handle:SetSwinging(on: boolean)
		trail.Enabled = on
	end
	function handle:SetBoost(on: boolean)
		trail.Color = ColorSequence.new(Color3.fromHex(if on then look.TrailBoostColor else look.TrailColor))
	end
	function handle:SetWidth(scale: number)
		trail.WidthScale = NumberSequence.new(scale)
	end
	function handle:Destroy()
		model:Destroy()
	end
	return handle
end

return Blade
