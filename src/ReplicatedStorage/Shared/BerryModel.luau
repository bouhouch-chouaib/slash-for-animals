--!strict
-- Baie de chance en 3D (Config/Berries) : une grappe de grains ronds comme une framboise, aux teintes de la baie
-- (l'arc-en-ciel a un grain de chaque couleur), une couronne de feuilles et une tige. Sert dans la main du joueur
-- qui la mange (BerryController) et dans les cartes de la boutique (UI/Preview). Le pivot est au centre de la baie.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Berries = require(ReplicatedStorage.Config.Berries)

local GOLDEN = math.pi * (3 - math.sqrt(5)) -- répartit les grains régulièrement sur la sphère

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

	local heart = part(model, "Heart", Vector3.one * size * 0.72, pivot, berry.Skin[#berry.Skin], Enum.PartType.Ball)
	model.PrimaryPart = heart

	-- Grains : la baie est un peu plus haute que large, plus fine en bas
	local count = 22
	local grain = size * 0.36
	for index = 0, count - 1 do
		local y = 1 - (index + 0.5) / count * 2
		local ring = math.sqrt(1 - y * y)
		local angle = index * GOLDEN
		local taper = 1 - math.max(0, -y) * 0.25
		local offset = Vector3.new(math.cos(angle) * ring * taper, y / cfg.Squash, math.sin(angle) * ring * taper)
			* size
			* 0.36
		local color = berry.Skin[if #berry.Skin > 3 then index % #berry.Skin + 1 else (index % 5 == 0 and 2 or 1)]
		local bead = part(model, "Grain", Vector3.one * grain, pivot * CFrame.new(offset), color, Enum.PartType.Ball)
		if id == "Diamond" then
			bead.Material = Enum.Material.Glass
			bead.Transparency = 0.1
			bead.Reflectance = 0.25
		elseif id == "Gold" then
			bead.Material = Enum.Material.Foil
		end
	end

	-- Couronne de feuilles et tige
	local top = pivot * CFrame.new(0, size * 0.42 / cfg.Squash, 0)
	for index = 1, 5 do
		local turn = CFrame.Angles(0, index / 5 * math.pi * 2, 0)
		local leaf = top * turn * CFrame.new(0, 0, -size * 0.16) * CFrame.Angles(math.rad(-22), 0, 0)
		part(
			model,
			"Leaf",
			Vector3.new(size * 0.18, size * 0.05, size * 0.34),
			leaf,
			if index % 2 == 0 then cfg.LeafDark else cfg.Leaf
		)
	end
	part(
		model,
		"Stem",
		Vector3.new(size * 0.07, size * 0.26, size * 0.07),
		top * CFrame.new(0, size * 0.12, 0) * CFrame.Angles(0, 0, math.rad(14)),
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
