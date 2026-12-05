--!strict
-- Rail du mannequin (Config/Dummies.Rail), façon rail de placard : une bande de métal encastrée à
-- fleur du sol, avec une fente sombre pile au milieu, du bord du cercle à la place de combat. Le
-- socle du mannequin est posé dessus, centré sur la fente, et glisse le long (TrainingController/Slide).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dummies = require(ReplicatedStorage.Config.Dummies)

local TrainingRail = {}

local function strip(model: Model, name: string, size: Vector3, cf: CFrame, color: string)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Size = size
	part.CFrame = cf
	part.Color = Color3.fromHex(color)
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = model
end

-- `center` = centre du cercle au sol ; le rail part vers son -Z (la pelouse)
function TrainingRail.build(name: string, center: CFrame): Model
	local cfg = Dummies.Rail
	local half = Dummies.Plinth.Size / 2
	local near = Dummies.RestDistance - half - cfg.Margin
	local far = Dummies.StandDistance + half + cfg.Margin
	local length = far - near
	local mid = center * CFrame.new(0, 0, -(near + far) / 2)

	local model = Instance.new("Model")
	model.Name = name
	-- Bande de métal : enfoncée dans le sol, son dessus dépasse à peine (Rail.Height)
	local depth = cfg.Height + cfg.Sink
	strip(
		model,
		"Track",
		Vector3.new(cfg.Width, depth, length),
		mid * CFrame.new(0, cfg.Height - depth / 2, 0),
		cfg.Colors.Metal
	)
	-- Fente sombre au milieu, un rien plus haute que la bande pour ne pas scintiller
	strip(
		model,
		"Slot",
		Vector3.new(cfg.SlotWidth, depth, length - cfg.SlotWidth * 2),
		mid * CFrame.new(0, cfg.Height - depth / 2 + cfg.SlotLift, 0),
		cfg.Colors.Slot
	)
	return model
end

return TrainingRail
