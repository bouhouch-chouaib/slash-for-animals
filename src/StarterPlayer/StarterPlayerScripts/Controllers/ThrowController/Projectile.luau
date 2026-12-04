--!strict
-- Lame lancée (PROVISOIRE, Config/Provisional.Blade) : grossie pour rester lisible, elle tournoie
-- sur elle-même et laisse une traînée. Locale au joueur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Launch = require(ReplicatedStorage.Config.Launch)
local Provisional = require(ReplicatedStorage.Config.Provisional)
local Blocks = require(ReplicatedStorage.Shared.Blocks)

export type Projectile = {
	Place: (self: Projectile, position: Vector3, spin: number) -> (),
	Position: (self: Projectile) -> Vector3,
	SetVisible: (self: Projectile, visible: boolean) -> (),
	Destroy: (self: Projectile) -> (),
}

local Projectile = {}

function Projectile.new(position: Vector3): Projectile
	local look = Provisional.Blade
	local scale = Launch.Show.BladeScale
	local model = Blocks.build("ThrownBlade", look.Blocks, CFrame.new(position), {
		Scale = scale,
		Anchored = true,
		CanCollide = false,
	})
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
		end
	end
	local root = model.PrimaryPart :: BasePart
	-- La lame tourne autour de son milieu, pas de son manche
	local middle = (look.TrailBase + look.TrailTip) / 2 * scale
	local current = position

	-- Traînée fine, au milieu de la lame : sur toute sa longueur, elle ferait un tapis vu de derrière
	local base = Instance.new("Attachment")
	base.Position = Vector3.new(0, middle - Launch.Show.TrailWidth / 2, 0)
	base.Parent = root
	local tip = Instance.new("Attachment")
	tip.Position = Vector3.new(0, middle + Launch.Show.TrailWidth / 2, 0)
	tip.Parent = root
	local trail = Instance.new("Trail")
	trail.Attachment0 = base
	trail.Attachment1 = tip
	trail.Lifetime = Launch.Show.TrailSeconds
	trail.FaceCamera = true
	trail.LightEmission = 0.4
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Transparency = NumberSequence.new(0.45, 1)
	trail.Color = ColorSequence.new(Color3.fromHex(look.TrailColor))
	trail.Parent = root

	model.Parent = Workspace

	local projectile = {} :: Projectile

	function projectile:Place(newPosition: Vector3, spin: number)
		current = newPosition
		root.CFrame = CFrame.new(newPosition) * CFrame.Angles(-spin, 0, 0) * CFrame.new(0, -middle, 0)
	end

	function projectile:Position(): Vector3
		return current
	end

	function projectile:SetVisible(visible: boolean)
		trail.Enabled = visible
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") and part ~= root then
				part.Transparency = if visible then 0 else 1
			end
		end
	end

	function projectile:Destroy()
		model:Destroy()
	end

	projectile:Place(position, 0)
	return projectile
end

return Projectile
