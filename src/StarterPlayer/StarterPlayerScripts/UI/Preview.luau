--!strict
-- Aperçus 3D dans l'UI (ViewportFrame) : une lame ou un animal, vu de trois quarts, qui peut
-- tourner lentement ; ou une lame fixe, de profil et cernée de noir (cartes du Blade Shop) ; ou une baie de chance
-- cernée de noir (boutique, bande de lancement).
-- Lames : leur modèle fini (Shared/BladeAssets) s'il existe, sinon leurs blocs PROVISOIRES
-- (Config/Provisional) ; animaux : blocs provisoires jusqu'à l'étape 9 ; mannequins : leurs
-- modèles finis (Shared/DummyAssets).
-- C'est la caméra qui tourne autour du modèle : un seul CFrame à changer par image.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Blades = require(ReplicatedStorage.Config.Blades)
local Provisional = require(ReplicatedStorage.Config.Provisional)
local Theme = require(ReplicatedStorage.Config.Theme)
local BerryModel = require(ReplicatedStorage.Shared.BerryModel)
local BladeAssets = require(ReplicatedStorage.Shared.BladeAssets)
local Blocks = require(ReplicatedStorage.Shared.Blocks)
local DummyAssets = require(ReplicatedStorage.Shared.DummyAssets)
local ProvisionalAnimal = require(ReplicatedStorage.Shared.ProvisionalAnimal)
local AuraSprites = require(script.Parent.AuraSprites)

local FOV = 30
local PITCH = math.rad(14) -- la caméra regarde un peu d'en haut
local SPIN_SPEED = math.rad(40) -- tour lent (rad/s)
local FILL = 0.92 -- part du cadre occupée par le modèle
local BLADE_TILT = math.rad(-35) -- la lame penche, pointe en haut à droite
-- Un modèle fini a son tranchant vers −Z (repère de la main) : un quart de tour montre son plat à
-- la caméra, tranchant vers la droite (les blocs provisoires sont déjà posés à plat)
local FINISHED_TURN = CFrame.Angles(0, -math.pi / 2, 0)
local PAIR_SPREAD = 0.6 -- doubles lames : demi-écart entre les deux prises (studs)
local WARM_GAP = 1.5 -- écart entre les lames préparées d'avance (studs)
local OUTLINE_SOLID = 0.5 -- pièces plus transparentes que ça : pas de contour noir
local ANIMAL_YAW = math.rad(145) -- animal vu de trois quarts face

export type View = {
	Frame: ViewportFrame,
	SetSpinning: (self: View, on: boolean) -> (),
	Destroy: (self: View) -> (),
}

type Live = { Camera: Camera, Center: Vector3, Distance: number, Yaw: number, Frame: ViewportFrame }

local Preview = {}

local spinning: { [Live]: boolean } = {}
local loop: RBXScriptConnection? = nil

local function aim(live: Live)
	live.Camera.CFrame = CFrame.new(live.Center)
		* CFrame.Angles(0, live.Yaw, 0)
		* CFrame.Angles(-PITCH, 0, 0)
		* CFrame.new(0, 0, live.Distance)
end

local function runLoop()
	if loop then
		return
	end
	loop = RunService.RenderStepped:Connect(function(dt)
		local any = false
		for live in spinning do
			if live.Frame:IsDescendantOf(game) then
				any = true
				live.Yaw += SPIN_SPEED * dt
				aim(live)
			else
				spinning[live] = nil
			end
		end
		if not any and loop then
			loop:Disconnect()
			loop = nil
		end
	end)
end

-- Monte le cadre, pose le modèle dedans et cadre la caméra dessus. `minRadius` : rayon minimal
-- du cadrage, pour qu'un petit objet reste petit à côté d'un grand.
local function mount(parent: Instance, model: Model, yaw: number, minRadius: number?): (View, Live)
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "Preview"
	viewport.BackgroundTransparency = 1
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.Ambient = Color3.fromRGB(190, 190, 190)
	viewport.LightColor = Color3.new(1, 1, 1)
	viewport.LightDirection = Vector3.new(-1, -1.6, -1)
	model.Parent = viewport

	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	camera.Parent = viewport
	viewport.CurrentCamera = camera

	local boxCFrame, boxSize = model:GetBoundingBox()
	local radius = math.max(boxSize.Magnitude / 2, minRadius or 0)
	local live: Live = {
		Camera = camera,
		Center = boxCFrame.Position,
		Distance = radius / math.sin(math.rad(FOV / 2)) / FILL,
		Yaw = yaw,
		Frame = viewport,
	}
	aim(live)
	viewport.Parent = parent

	local view = { Frame = viewport } :: View
	function view:SetSpinning(on: boolean)
		spinning[live] = if on then true else nil
		if on then
			runLoop()
		end
	end
	function view:Destroy()
		spinning[live] = nil
		viewport:Destroy()
	end
	return view, live
end

-- Rayon du plus grand modèle de lame parmi `bladeIds` (pour cadrer toute une boutique pareil)
function Preview.bladeRadius(bladeIds: { string }): number
	local radius = 0
	for _, id in bladeIds do
		local look = Provisional.Blades[id]
		local spanLow, spanHigh = BladeAssets.span(id)
		if spanLow and spanHigh then
			radius = math.max(radius, (spanHigh - spanLow) / 2)
		elseif look then
			local low, high = math.huge, -math.huge
			for _, block in look.Blocks do
				low = math.min(low, block.Offset[2] - block.Size[2] / 2)
				high = math.max(high, block.Offset[2] + block.Size[2] / 2)
			end
			radius = math.max(radius, (high - low) / 2)
		end
	end
	return radius
end

-- Prépare d'avance les modèles des lames : le moteur ne charge un modèle pour un ViewportFrame que
-- lorsqu'il le dessine (PreloadAsync n'y change rien), et une carte jamais vue restait vide une
-- demi-seconde. On les dessine donc toutes ensemble, dans un cadre minuscule et presque invisible de
-- `parent`, jusqu'à ce qu'on le détruise.
function Preview.warmBlades(parent: Instance, bladeIds: { string }): ViewportFrame
	local all = Instance.new("Model")
	local column = 0
	for _, id in bladeIds do
		for _, name in { id, id .. "_Left" } do
			local model = BladeAssets.clone(name, true)
			if model then
				model:PivotTo(CFrame.new(column * WARM_GAP, 0, 0))
				model.Parent = all
				column += 1
			end
		end
	end
	local view = mount(parent, all, 0)
	view.Frame.Name = "Warm"
	view.Frame.Size = UDim2.fromOffset(4, 4)
	view.Frame.ImageTransparency = 0.95
	return view.Frame
end

type BladeModel = {
	Model: Model,
	Auras: { { Model: Model, Id: string } }, -- modèles finis et l'Id de leur aura (Config/BladeAuras)
}

-- La lame penchée de `tilt` radians, prête à poser dans un cadre ; les doubles lames sont croisées
local function buildBlade(bladeId: string, tilt: number): BladeModel
	local finished = BladeAssets.clone(bladeId, true)
	if not finished then
		local look = Provisional.Blades[bladeId]
		local blocks = if look then look.Blocks else Provisional.Blade.Blocks
		local model = Blocks.build(bladeId, blocks, CFrame.Angles(0, 0, tilt), { CanCollide = false })
		return { Model = model, Auras = {} }
	end

	local base = CFrame.Angles(0, 0, tilt) * FINISHED_TURN
	local entry = Blades.ById[bladeId]
	local leftId = BladeAssets.leftId(bladeId)
	local partner = if entry and entry.Category == "Dual" then BladeAssets.clone(leftId, true) else nil
	if not partner then
		finished:PivotTo(base)
		return { Model = finished, Auras = { { Model = finished, Id = bladeId } } }
	end
	local pair = Instance.new("Model")
	pair.Name = bladeId
	finished:PivotTo(CFrame.new(-PAIR_SPREAD, 0, 0) * base)
	partner:PivotTo(CFrame.new(PAIR_SPREAD, 0, 0) * CFrame.Angles(0, 0, -tilt) * FINISHED_TURN)
	finished.Parent = pair
	partner.Parent = pair
	return { Model = pair, Auras = { { Model = finished, Id = bladeId }, { Model = partner, Id = leftId } } }
end

-- Auras de la lame (en images, autour du cadre), animées seulement quand on le demande
local function attachAuras(view: View, built: BladeModel): { AuraSprites.Sprites }
	local auras = {}
	for _, item in built.Auras do
		local sprites = AuraSprites.attach(view.Frame, item.Id, function()
			return item.Model:GetPivot()
		end)
		if sprites then
			table.insert(auras, sprites)
		end
	end
	return auras
end

function Preview.blade(parent: Instance, bladeId: string, minRadius: number?): View
	local built = buildBlade(bladeId, BLADE_TILT)
	local view = mount(parent, built.Model, 0, minRadius)
	local auras = attachAuras(view, built)
	local spin = view.SetSpinning
	function view:SetSpinning(on: boolean)
		spin(view, on)
		for _, sprites in auras do
			sprites:SetRunning(on)
		end
	end
	return view
end

-- Place occupée par le modèle dans le monde : coin le plus petit, coin le plus grand
local function extents(model: Model): (Vector3, Vector3)
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			local cf, half = part.CFrame, part.Size / 2
			local reach = Vector3.new(
				math.abs(cf.RightVector.X) * half.X
					+ math.abs(cf.UpVector.X) * half.Y
					+ math.abs(cf.LookVector.X) * half.Z,
				math.abs(cf.RightVector.Y) * half.X
					+ math.abs(cf.UpVector.Y) * half.Y
					+ math.abs(cf.LookVector.Y) * half.Z,
				math.abs(cf.RightVector.Z) * half.X
					+ math.abs(cf.UpVector.Z) * half.Y
					+ math.abs(cf.LookVector.Z) * half.Z
			)
			low = low:Min(cf.Position - reach)
			high = high:Max(cf.Position + reach)
		end
	end
	return low, high
end

-- Silhouette : le même modèle, d'une seule couleur (noir par défaut)
local function plainCopy(model: Model, color: Color3?): Model
	local copy = model:Clone()
	copy.Name = "Outline"
	for _, item in copy:GetDescendants() do
		if item:IsA("SurfaceAppearance") or item:IsA("Decal") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			if item.Transparency > OUTLINE_SOLID then
				item:Destroy()
				continue
			end
			item.Color = color or Color3.new(0, 0, 0)
			item.Material = Enum.Material.SmoothPlastic
			item.Reflectance = 0
			item.Transparency = 0
			if item:IsA("MeshPart") then
				item.TextureID = ""
			end
		end
	end
	return copy
end

-- Lame fixe d'une carte du Blade Shop (Theme.ShopBlade) : vue de profil, en biais, cernée de noir.
-- `size` : taille du cadre dans la maquette ; `largest` : Preview.bladeRadius de la boutique. Chaque
-- lame remplit presque son cadre, les petites un peu moins : on voit encore laquelle est grande.
-- SetSpinning ne fait tourner que l'aura.
function Preview.bladeProfile(parent: Instance, bladeId: string, size: Vector2, largest: number, tilt: number?): View
	local cfg = Theme.ShopBlade
	local built = buildBlade(bladeId, math.rad(tilt or cfg.Tilt))
	local model = built.Model
	local view, live = mount(parent, model, 0)

	-- Caméra bien en face, reculée juste assez pour que la lame tienne dans le cadre
	local low, high = extents(model)
	local center = (low + high) / 2
	local half = (high - low) / 2
	local slope = math.tan(math.rad(FOV / 2))
	local share = math.clamp(Preview.bladeRadius({ bladeId }) / math.max(largest, 0.01), 0, 1)
	local fill = cfg.SmallFill + (cfg.Fill - cfg.SmallFill) * share
	local distance = math.max(half.Y, half.X * size.Y / size.X) / slope / fill + half.Z
	local eye = center + Vector3.new(0, 0, distance)
	live.Camera.CFrame = CFrame.new(eye)

	-- Contour (Highlight ne marche pas dans un ViewportFrame) : des silhouettes noires derrière la lame,
	-- décalées en cercle. Plus loin de la caméra, donc grossies d'autant pour garder la même taille vue.
	local back = half.Z * 2 + 0.1
	local grow = (distance + back) / distance
	local width = cfg.Outline / size.Y * 2 * slope * (distance + back)
	local pivot = model:GetPivot()
	local shadow = plainCopy(model)
	shadow:ScaleTo(shadow:GetScale() * grow)
	for index = 1, cfg.OutlineCopies do
		local angle = index / cfg.OutlineCopies * math.pi * 2
		local copy = if index < cfg.OutlineCopies then shadow:Clone() else shadow
		local shift = Vector3.new(math.cos(angle), math.sin(angle), 0) * width
		copy:PivotTo(CFrame.new(eye + (pivot.Position - eye) * grow + shift) * pivot.Rotation)
		copy.Parent = view.Frame
	end

	local auras = attachAuras(view, built)
	function view:SetSpinning(on: boolean)
		for _, sprites in auras do
			sprites:SetRunning(on)
		end
	end
	return view
end

-- Modèle fixe, de trois quarts, qui remplit son cadre (`size`, en px de la maquette), cerné de noir comme les lames
-- du Blade Shop ; `silhouette` : tout noir ; `rim` : cerné de cette couleur
local function thumb(parent: Instance, model: Model, size: number, silhouette: boolean?, rim: Color3?): (View, Live)
	local cfg = Theme.AnimalRow
	local view, live = mount(parent, model, ANIMAL_YAW)

	-- Tourné vers une caméra en bout d'axe Z : on lit sa largeur et sa hauteur vues telles quelles
	local turn = CFrame.Angles(PITCH, 0, 0) * CFrame.Angles(0, -ANIMAL_YAW, 0)
	model:PivotTo(turn * model:GetPivot())
	local low, high = extents(model)
	local half = (high - low) / 2
	local slope = math.tan(math.rad(FOV / 2))
	local distance = math.max(half.X, half.Y) / slope / cfg.Fill + half.Z * 0.5
	local eye = (low + high) / 2 + Vector3.new(0, 0, distance)
	live.Camera.CFrame = CFrame.new(eye)
	view.Frame.LightDirection = turn:VectorToWorldSpace(view.Frame.LightDirection)
	if silhouette then
		view.Frame.ImageColor3 = Color3.new(0, 0, 0)
		return view, live
	end

	local back = half.Z * 2 + 0.1
	local grow = (distance + back) / distance
	local width = cfg.Outline / size * 2 * slope * (distance + back)
	local pivot = model:GetPivot()
	local shadow = plainCopy(model, rim)
	shadow:ScaleTo(shadow:GetScale() * grow)
	for index = 1, cfg.OutlineCopies do
		local angle = index / cfg.OutlineCopies * math.pi * 2
		local copy = if index < cfg.OutlineCopies then shadow:Clone() else shadow
		local shift = Vector3.new(math.cos(angle), math.sin(angle), 0) * width
		copy:PivotTo(CFrame.new(eye + (pivot.Position - eye) * grow + shift) * pivot.Rotation)
		copy.Parent = view.Frame
	end
	return view, live
end

-- Animal fixe d'une vignette de liste (Theme.AnimalRow). `silhouette` : espèce pas encore capturée
function Preview.animalThumb(
	parent: Instance,
	animalId: string,
	mutation: string?,
	size: number,
	silhouette: boolean?,
	candy: boolean?
): View
	local model = ProvisionalAnimal.build(animalId, animalId, mutation, "Normal", CFrame.new(), nil, candy)
	return (thumb(parent, model, size, silhouette))
end

-- Un monstre du Titan (Boss du Nouvel An) : l'animal bleuté, cerné d'électricité
function Preview.stormAnimal(
	parent: Instance,
	animalId: string,
	size: number,
	look: { Tint: string, Rim: string }
): View
	local model = ProvisionalAnimal.build(animalId, animalId, nil, "Normal", CFrame.new())
	local view = thumb(parent, model, size, false, Color3.fromHex(look.Rim))
	view.Frame.ImageColor3 = Color3.fromHex(look.Tint)
	return view
end

-- N'importe quel modèle fini, fixe et cerné de noir (cadeau, Père Noël)
function Preview.model(parent: Instance, model: Model, size: number): View
	return (thumb(parent, model, size))
end

-- Baie de chance (Shared/BerryModel), fixe et cernée de noir, comme les animaux des listes
function Preview.berry(parent: Instance, berryId: string, size: number): View
	return (thumb(parent, BerryModel.build(berryId, CFrame.new()), size))
end

-- Œuf fini (Assets/Eggs). `SetSpinning` : il remue par à-coups, comme s'il allait éclore. C'est la caméra qui
-- penche : l'image ne tourne pas, donc la liste qui la contient la rogne toujours.
function Preview.egg(parent: Instance, eggId: string, size: number): View?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local eggs = assets and assets:FindFirstChild("Eggs")
	local asset = eggs and eggs:FindFirstChild(eggId)
	if not asset or not asset:IsA("Model") then
		return nil
	end
	local model = asset:Clone()
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
		end
	end
	local view, live = thumb(parent, model, size)
	local rest = live.Camera.CFrame
	local rock = Theme.Shop.EggRock
	local connection: RBXScriptConnection? = nil
	function view:SetSpinning(on: boolean)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		live.Camera.CFrame = rest
		if not on then
			return
		end
		local start = os.clock()
		local moving = false
		connection = RunService.RenderStepped:Connect(function()
			local at = (os.clock() - start) % rock.Every
			if at < rock.Seconds then
				moving = true
				local angle = math.sin(at * rock.Speed) * math.rad(rock.Degrees) * (1 - at / rock.Seconds)
				live.Camera.CFrame = rest * CFrame.Angles(0, 0, angle)
			elseif moving then
				moving = false
				live.Camera.CFrame = rest
			end
		end)
	end
	local destroy = view.Destroy
	function view:Destroy()
		view:SetSpinning(false)
		destroy(view)
	end
	return view
end

-- Œuf dont on ne sait rien encore : la forme en relief, d'une seule couleur sombre, cernée d'une couleur vive.
-- nil tant que son modèle n'est pas arrivé
function Preview.eggShadow(parent: Instance, look: { Model: string, Body: string, Rim: string }, size: number): View?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local eggs = assets and assets:FindFirstChild("Eggs")
	local asset = eggs and eggs:FindFirstChild(look.Model)
	if not asset or not asset:IsA("Model") then
		return nil
	end
	local model = plainCopy(asset, Color3.fromHex(look.Body))
	local view = thumb(parent, model, size, false, Color3.fromHex(look.Rim))
	local light = Theme.Daily.Egg.Ambient
	view.Frame.Ambient = Color3.fromRGB(light, light, light)
	return view
end

-- Animal provisoire ; `silhouette` : tout en noir (espèce pas encore capturée)
function Preview.animal(parent: Instance, animalId: string, mutation: string?, silhouette: boolean?): View
	local model = ProvisionalAnimal.build(animalId, animalId, mutation, "Normal", CFrame.new())
	local view = mount(parent, model, ANIMAL_YAW)
	if silhouette then
		view.Frame.ImageColor3 = Color3.new(0, 0, 0)
	end
	return view
end

-- Mannequin (popup de déblocage) : son modèle fini (Shared/DummyAssets)
function Preview.dummy(parent: Instance, dummyId: string): View?
	local asset = DummyAssets.find(dummyId)
	if not asset then
		return nil
	end
	local model = asset:Clone()
	model:PivotTo(CFrame.new()) -- regard vers -Z, comme les animaux
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
		end
	end
	return (mount(parent, model, ANIMAL_YAW))
end

return Preview
