--!strict
-- Mannequin d'entraînement : le modèle fini (kit stud, doc 03 §1) trouvé par Shared/DummyAssets,
-- mis à la hauteur Config/Dummies.Height, sur une racine « Root » ancrée au pied et un Motor6D
-- « Bend » qui porte tout le corps (le client l'incline : réaction aux coups, glissade).
-- Il est posé sur un socle qui change avec le mannequin (Config/Dummies.Plinths) ; socle et
-- mannequin bougent ensemble.
-- Attributs lus par le client : DummyId, Debris, Strikes (compteur de coups de la session en cours).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dummies = require(ReplicatedStorage.Config.Dummies)
local DummyAssets = require(ReplicatedStorage.Shared.DummyAssets)

local DummyModel = {}

local function block(model: Model, root: BasePart, name: string, size: Vector3, cf: CFrame, color: string)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cf
	part.Color = Color3.fromHex(color)
	part.Material = Enum.Material.Plastic
	part.TopSurface = Enum.SurfaceType.Studs
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Massless = true
	part.CanCollide = true
	part.Parent = model
	-- Soudé à la racine ancrée : quand le mannequin recule, son socle suit
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = part
	weld.Parent = part
end

-- Socle carré : caisson, plateau en retrait, un plot à chaque coin
local function plinth(model: Model, root: BasePart, dummy: Dummies.Dummy, ground: CFrame)
	local cfg = Dummies.Plinth
	local colors = Dummies.Plinths[dummy.Id]
	assert(colors, `Pas de socle pour le mannequin {dummy.Id}`)
	local body = cfg.Height - cfg.TopHeight
	block(
		model,
		root,
		"PlinthBase",
		Vector3.new(cfg.Size, body, cfg.Size),
		ground * CFrame.new(0, body / 2, 0),
		colors.Side
	)
	local top = cfg.Size - cfg.Inset * 2
	block(
		model,
		root,
		"PlinthTop",
		Vector3.new(top, cfg.TopHeight, top),
		ground * CFrame.new(0, body + cfg.TopHeight / 2, 0),
		colors.Top
	)
	local corner = cfg.Size / 2 - cfg.Stud / 2
	for _, offset in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
		block(
			model,
			root,
			"PlinthStud",
			Vector3.new(cfg.Stud, cfg.TopHeight, cfg.Stud),
			ground * CFrame.new(offset[1] * corner, body + cfg.TopHeight / 2, offset[2] * corner),
			colors.Trim
		)
	end
end

-- Copie du modèle fini sur une racine au pied (`pivot`) : la 1re pièce est portée par « Bend »,
-- les autres lui sont soudées
local function fromAsset(name: string, asset: Model, pivot: CFrame): Model
	local model = Instance.new("Model")
	model.Name = name
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.one * 0.2
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CastShadow = false
	root.Massless = true
	root.CFrame = pivot
	root.Parent = model
	model.PrimaryPart = root

	local mesh = asset:Clone()
	mesh.Name = "Mesh"
	mesh:ScaleTo(mesh:GetScale() * Dummies.Height / mesh:GetExtentsSize().Y)
	mesh:PivotTo(pivot)
	local body: BasePart? = nil
	for _, part in mesh:GetDescendants() do
		if not part:IsA("BasePart") then
			continue
		end
		part.Anchored = false
		part.CanCollide = true
		part.Massless = false
		if body == nil then
			body = part
			local bend = Instance.new("Motor6D")
			bend.Name = "Bend"
			bend.Part0 = root
			bend.Part1 = part
			bend.C1 = part.CFrame:Inverse() * root.CFrame
			bend.Parent = root
		else
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = body
			weld.Part1 = part
			weld.Parent = part
		end
	end
	mesh.Parent = model
	model:SetAttribute("Height", Dummies.Height)
	return model
end

-- `ground` = pied du socle, au niveau du sol ; le mannequin est posé sur le socle
function DummyModel.build(name: string, dummy: Dummies.Dummy, ground: CFrame): Model
	local asset = DummyAssets.find(dummy.Id)
	assert(asset, "Aucun modèle de mannequin dans ReplicatedStorage/Assets/Dummies")
	local model = fromAsset(name, asset, ground * CFrame.new(0, Dummies.Plinth.Height, 0))
	plinth(model, model.PrimaryPart :: BasePart, dummy, ground)
	-- Contour sombre (mannequin et socle) ; le client y fait passer le flash d'impact
	local outline = Instance.new("Highlight")
	outline.Name = "Outline"
	outline.Adornee = model
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.FillTransparency = 1
	outline.OutlineColor = Color3.fromHex(Dummies.Outline.Color)
	outline.OutlineTransparency = Dummies.Outline.Transparency
	outline.Parent = model
	model:SetAttribute("DummyId", dummy.Id)
	model:SetAttribute("Debris", dummy.Debris)
	model:SetAttribute("Strikes", 0)
	return model
end

-- Pied du socle d'un mannequin déjà posé (la racine est sur le socle)
function DummyModel.ground(model: Model): CFrame
	return (model.PrimaryPart :: BasePart).CFrame * CFrame.new(0, -Dummies.Plinth.Height, 0)
end

return DummyModel
