--!strict
-- Baie de chance en 3D (Config/Berries), volontairement simple : une boule lisse à la couleur de la baie (l'arc-en-ciel
-- en tranches de couleurs), un reflet blanc, deux feuilles et une tige. Sert dans la main du joueur
-- qui la mange (BerryController) et dans les cartes de la boutique (UI/Preview). Le pivot est au centre de la baie.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Berries = require(ReplicatedStorage.Config.Berries)

local BerryModel = {}

local function part(model: Model, name: string, size: Vector3, cframe: CFrame, color: string, shape: Enum.PartType?)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = cframe
	p.Color = Color3.fromHex(color)
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.Parent = model
	return p
end

-- `scale` : 1 = Config/Berries.Model.Size studs de large
function BerryModel.build(id: string, pivot: CFrame, scale: number?): Model
	local berry = Berries.ById[id]
	local cfg = Berries.Model
	local size = cfg.Size * (scale or 1)
	local model = Instance.new("Model")
	model.Name = `Berry{id}`

	local heart: BasePart
	if #berry.Skin > 3 then
		-- Arc-en-ciel : tranches empilées, chacune un disque à la largeur de la boule à cette hauteur
		heart = part(model, "Heart", Vector3.one * size * 0.5, pivot, berry.Skin[1], Enum.PartType.Ball)
		heart.Transparency = 1
		local count = cfg.Slices
		local thick = size / count
		for index = 1, count do
			local y = -size / 2 + (index - 0.5) * thick
			local width = 2 * math.sqrt(math.max((size / 2) ^ 2 - y * y, 0)) + thick * 0.35
			part(
				model,
				"Slice",
				Vector3.new(thick, width, width),
				pivot * CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.rad(90)),
				berry.Skin[(count - index) % #berry.Skin + 1],
				Enum.PartType.Cylinder
			)
		end
	else
		heart = part(model, "Heart", Vector3.one * size, pivot, berry.Skin[1], Enum.PartType.Ball)
		if id == "Diamond" then
			heart.Material = Enum.Material.Glass
			heart.Transparency = 0.15
			heart.Reflectance = 0.3
		elseif id == "Gold" then
			heart.Material = Enum.Material.Foil
		end
	end
	model.PrimaryPart = heart

	-- Reflet blanc en haut, côté face
	local shine = part(
		model,
		"Shine",
		Vector3.one * size * cfg.Shine,
		pivot * CFrame.new(-size * 0.2, size * 0.24, -size * 0.3),
		"#FFFFFF",
		Enum.PartType.Ball
	)
	shine.Material = Enum.Material.SmoothPlastic

	-- Deux feuilles et une tige
	local top = pivot * CFrame.new(0, size * 0.48, 0)
	for index, side in { -1, 1 } do
		part(
			model,
			"Leaf",
			Vector3.new(size * 0.34, size * 0.06, size * 0.18),
			top * CFrame.new(side * size * 0.16, 0, 0) * CFrame.Angles(0, 0, math.rad(side * 24)),
			if index == 1 then cfg.LeafDark else cfg.Leaf
		)
	end
	part(
		model,
		"Stem",
		Vector3.new(size * 0.08, size * 0.24, size * 0.08),
		top * CFrame.new(0, size * 0.1, 0) * CFrame.Angles(0, 0, math.rad(10)),
		cfg.Stem
	)
	model.WorldPivot = pivot
	return model
end

-- Soude toutes les pièces à la première, pour la porter dans la main (non ancrée)
function BerryModel.weld(model: Model)
	local heart = model.PrimaryPart :: BasePart
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") then
			if child ~= heart then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = heart
				weld.Part1 = child
				weld.Parent = child
			end
			child.Anchored = false
		end
	end
end

return BerryModel
