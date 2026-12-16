--!strict
-- Cercle d'entraînement : des traits blancs posés au sol en pointillés (Config/Dummies.Ring).
-- Entrer dedans lance l'entraînement (TrainingController le surveille côté client).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dummies = require(ReplicatedStorage.Config.Dummies)
local GroundMarks = require(ReplicatedStorage.Shared.GroundMarks)
local World = require(ReplicatedStorage.Config.World)

local TrainingRing = {}

-- `center` = centre du cercle, au niveau du sol
function TrainingRing.build(name: string, center: CFrame): Model
	local cfg = Dummies.Ring
	local model = Instance.new("Model")
	model.Name = name
	for k = 0, cfg.Dashes - 1 do
		local dash = Instance.new("Part")
		dash.Name = "Dash"
		dash.Anchored = true
		dash.CanCollide = false
		dash.CanQuery = false
		dash.CanTouch = false
		dash.CastShadow = false
		dash.Material = Enum.Material.Neon
		dash.Color = Color3.fromHex(cfg.Color)
		dash.Size = Vector3.new(GroundMarks.dashLength(cfg), cfg.Thickness, cfg.Width)
		dash.CFrame = center * GroundMarks.dashFrame(k, 0, 0, cfg)
		dash:SetAttribute("Index", k)
		dash.Parent = model
	end
	model:SetAttribute("Radius", cfg.Radius)
	-- GroundMarksController le fait tourner et respirer autour de ce centre
	model:SetAttribute("Center", center)
	CollectionService:AddTag(model, World.Tags.MarkRing)
	return model
end

return TrainingRing
