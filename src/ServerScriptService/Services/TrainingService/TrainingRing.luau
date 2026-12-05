--!strict
-- Cercle d'entraînement : des traits blancs posés au sol en pointillés (Config/Dummies.Ring).
-- Entrer dedans lance l'entraînement (TrainingController le surveille côté client).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dummies = require(ReplicatedStorage.Config.Dummies)

local TrainingRing = {}

-- `center` = centre du cercle, au niveau du sol
function TrainingRing.build(name: string, center: CFrame): Model
	local cfg = Dummies.Ring
	local model = Instance.new("Model")
	model.Name = name
	local step = 2 * math.pi / cfg.Dashes
	-- Longueur d'un trait : sa part du tour, mesurée sur la corde
	local length = 2 * cfg.Radius * math.sin(step * cfg.DashShare / 2)
	for k = 0, cfg.Dashes - 1 do
		local angle = k * step
		local dash = Instance.new("Part")
		dash.Name = "Dash"
		dash.Anchored = true
		dash.CanCollide = false
		dash.CanQuery = false
		dash.CanTouch = false
		dash.CastShadow = false
		dash.Material = Enum.Material.Neon
		dash.Color = Color3.fromHex(cfg.Color)
		dash.Size = Vector3.new(length, cfg.Thickness, cfg.Width)
		-- Trait tangent au cercle, à fleur du sol
		dash.CFrame = center
			* CFrame.Angles(0, -angle, 0)
			* CFrame.new(0, cfg.Thickness / 2, -cfg.Radius * math.cos(step * cfg.DashShare / 2))
		dash.Parent = model
	end
	model:SetAttribute("Radius", cfg.Radius)
	return model
end

return TrainingRing
