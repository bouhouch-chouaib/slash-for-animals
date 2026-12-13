--!strict
-- Mannequin d'entraînement : le modèle fini (kit stud, doc 03 §1) trouvé par Shared/DummyAssets,
-- mis à sa hauteur (Config/Dummies.heightOf), sur une racine « Root » ancrée au pied et un Motor6D
-- « Bend » qui porte tout le corps (le client l'incline : réaction aux coups, glissade).
-- À partir du niveau 17, une aura de particules (Config/Dummies.Auras) l'entoure ; à partir du 21,
-- des pièces tournent autour de lui (Config/Dummies.Spinners, Motor6D « Spin » tagués DummySpin).
-- Il est posé sur un socle qui change avec le mannequin (Config/Dummies.Plinths) ; socle et
-- mannequin bougent ensemble.
-- Attributs lus par le client : DummyId, Debris, Strikes (compteur de coups de la session en cours).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Choreo = require(ReplicatedStorage.Config.Choreo)
local Dummies = require(ReplicatedStorage.Config.Dummies)
local World = require(ReplicatedStorage.Config.World)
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

-- Copie du modèle fini sur une racine au pied (`pivot`) : sa pièce principale (PrimaryPart, sinon
-- la 1re) est portée par « Bend », les autres lui sont soudées
local function fromAsset(name: string, asset: Model, pivot: CFrame, dummy: Dummies.Dummy): Model
	local height = Dummies.heightOf(dummy)
	local wide = dummy.Height ~= nil -- plus large que son socle : on ne bute que sur son pilier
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
	mesh:ScaleTo(mesh:GetScale() * height / mesh:GetExtentsSize().Y)
	mesh:PivotTo(pivot)
	local body: BasePart? = mesh.PrimaryPart
	if body == nil then
		for _, part in mesh:GetDescendants() do
			if part:IsA("BasePart") then
				body = part
				break
			end
		end
	end
	for _, part in mesh:GetDescendants() do
		if not part:IsA("BasePart") then
			continue
		end
		part.Anchored = false
		part.CanCollide = not wide
		part.Massless = false
		if part == body then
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
	if wide then
		local core = Instance.new("Part")
		core.Name = "Core"
		core.Size = Vector3.new(Dummies.CoreSize, height, Dummies.CoreSize)
		core.CFrame = pivot * CFrame.new(0, height / 2, 0)
		core.Transparency = 1
		core.CastShadow = false
		core.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = core
		weld.Parent = core
		core.Parent = model
	end
	model:SetAttribute("Height", height)
	return model
end

-- Aura de particules (Config/Dummies.Auras) sur une boîte invisible soudée à la pièce principale du
-- modèle : elle suit le corps quand il bascule. Rien si le mannequin n'a pas d'aura ou n'a pas encore
-- son propre modèle
local function aura(model: Model, dummy: Dummies.Dummy)
	local emitters = Dummies.Auras[dummy.Id]
	local mesh = model:FindFirstChild("Mesh")
	local body = mesh and mesh:FindFirstChild(dummy.Id)
	if not emitters or not body or not body:IsA("BasePart") then
		return
	end
	local scale = Dummies.AuraShell
	local shell = Instance.new("Part")
	shell.Name = "AuraShell"
	shell.Size = body.Size * Vector3.new(scale[1], scale[2], scale[3])
	shell.CFrame = body.CFrame
	shell.Transparency = 1
	shell.CanCollide = false
	shell.CanQuery = false
	shell.CanTouch = false
	shell.CastShadow = false
	shell.Massless = true
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = body
	weld.Part1 = shell
	weld.Parent = shell
	shell.Parent = mesh
	local textures = Dummies.AuraTextures :: { [string]: string }
	local fx = Choreo.FxTextures :: { [string]: string }
	for index, cfg in emitters do
		local texture = textures[cfg.Texture] or fx[cfg.Texture]
		assert(texture, `Texture d'aura inconnue : {cfg.Texture}`)
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = `Aura{index}`
		emitter.Texture = texture
		local first = Color3.fromHex(cfg.Color[1])
		emitter.Color = ColorSequence.new(first, Color3.fromHex(cfg.Color[2] or cfg.Color[1]))
		emitter.LightEmission = cfg.LightEmission
		emitter.Rate = cfg.Rate
		emitter.Lifetime = NumberRange.new(cfg.Lifetime[1], cfg.Lifetime[2])
		emitter.Size = NumberSequence.new(cfg.Size[1], cfg.Size[2])
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(cfg.FadeIn, cfg.Transparency),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Speed = NumberRange.new(cfg.Speed[1], cfg.Speed[2])
		emitter.SpreadAngle = Vector2.new(cfg.Spread, cfg.Spread)
		emitter.EmissionDirection = Enum.NormalId.Top
		emitter.Acceleration = Vector3.new(0, cfg.Rise, 0)
		emitter.Drag = cfg.Drag
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.RotSpeed = NumberRange.new(-cfg.Spin, cfg.Spin)
		emitter.Shape = Enum.ParticleEmitterShape.Box
		emitter.ShapeStyle = if cfg.Surface
			then Enum.ParticleEmitterShapeStyle.Surface
			else Enum.ParticleEmitterShapeStyle.Volume
		emitter.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		emitter.Parent = shell
	end
end

-- Pièces animées (Config/Dummies.Spinners) : les soudures deviennent un Motor6D « Spin » dont l'axe
-- (Y de son repère) est la verticale du pied, à la hauteur de la pièce, ou l'axe avant passant par le
-- centre de la pièce (Axis = "Front") ; le client le fait tourner (Transform)
local function spinners(model: Model, dummy: Dummies.Dummy)
	local list = Dummies.Spinners[dummy.Id]
	local mesh = model:FindFirstChild("Mesh")
	local body = mesh and mesh:FindFirstChild(dummy.Id)
	if not list or not mesh or not body or not body:IsA("BasePart") then
		return
	end
	local root = (model.PrimaryPart :: BasePart).CFrame
	for _, cfg in list do
		local part = mesh:FindFirstChild(cfg.Part)
		if not part or not part:IsA("BasePart") then
			continue
		end
		-- Le groupe : la pièce et ses lueurs (« <Part>_… »)
		local group: { [Instance]: boolean } = { [part] = true }
		for _, other in mesh:GetChildren() do
			if other:IsA("BasePart") and string.sub(other.Name, 1, #cfg.Part + 1) == `{cfg.Part}_` then
				group[other] = true
			end
		end
		-- Toutes leurs soudures, y compris celles posées à l'import (RopilotWeld, rangées dans les autres pièces)
		for _, weld in mesh:GetDescendants() do
			if weld:IsA("WeldConstraint") and (group[weld.Part0 :: any] or group[weld.Part1 :: any]) then
				weld:Destroy()
			end
		end
		for other in group do
			if other ~= part then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = part
				weld.Part1 = other :: BasePart
				weld.Parent = other
			end
		end
		local axis: CFrame
		if cfg.Axis == "Front" then
			-- Axe Y du repère = l'avant du mannequin, par le centre de la pièce
			axis = CFrame.fromMatrix(part.Position, root.RightVector, root.LookVector)
		else
			axis = root * CFrame.new(0, root:PointToObjectSpace(part.Position).Y, 0)
		end
		local motor = Instance.new("Motor6D")
		motor.Name = "Spin"
		motor.Part0 = body
		motor.Part1 = part
		motor.C0 = body.CFrame:ToObjectSpace(axis)
		motor.C1 = part.CFrame:ToObjectSpace(axis)
		motor:SetAttribute("SpinSpeed", cfg.Speed)
		motor.Parent = part
		CollectionService:AddTag(motor, World.Tags.DummySpin)
	end
end

-- `ground` = pied du socle, au niveau du sol ; le mannequin est posé sur le socle
function DummyModel.build(name: string, dummy: Dummies.Dummy, ground: CFrame): Model
	local asset = DummyAssets.find(dummy.Id)
	assert(asset, "Aucun modèle de mannequin dans ReplicatedStorage/Assets/Dummies")
	local model = fromAsset(name, asset, ground * CFrame.new(0, Dummies.Plinth.Height, 0), dummy)
	aura(model, dummy)
	spinners(model, dummy)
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
