--!strict
-- Briques du greybox : blocs ancrés, volumes invisibles, panneaux de texte traduits.

local CollectionService = game:GetService("CollectionService")

local Geometry = {}

-- Noms de tags (Config/World.Tags), posés par le constructeur avant la construction
Geometry.Tags = { BiomeBounds = "BiomeBounds", LocalizedText = "LocalizedText" }
-- Tenons sur les blocs en plastique (Config/World.Studs), posé par le constructeur
Geometry.Studs = false
-- Pause toutes les N pièces pendant une reconstruction, pour que Studio ne se fige pas (0 : jamais)
Geometry.YieldEvery = 0
local built = 0

-- Surfaces à tenons de Roblox : elles gardent la couleur de la pièce, en édition comme en jeu
local function studs(part: BasePart)
	part.TopSurface = Enum.SurfaceType.Studs
	part.FrontSurface = Enum.SurfaceType.Studs
	part.BackSurface = Enum.SurfaceType.Studs
	part.LeftSurface = Enum.SurfaceType.Studs
	part.RightSurface = Enum.SurfaceType.Studs
	part.BottomSurface = Enum.SurfaceType.Inlet
end

-- Volume de zone lu par LightingController
function Geometry.bounds(parent: Instance, a: Vector3, b: Vector3, biomeId: string): Part
	local part = Geometry.invisible(parent, "Bounds", a, b, false)
	part:SetAttribute("BiomeId", biomeId)
	CollectionService:AddTag(part, Geometry.Tags.BiomeBounds)
	return part
end

function Geometry.folder(parent: Instance, name: string): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

function Geometry.model(parent: Instance, name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return model
end

function Geometry.box(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: string | Color3,
	props: { [string]: any }?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = if typeof(color) == "string" then Color3.fromHex(color) else color
	part.Material = if Geometry.Studs then Enum.Material.Plastic else Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if props then
		for key, value in props do
			(part :: any)[key] = value
		end
	end
	if Geometry.Studs and part.Material == Enum.Material.Plastic and part.Transparency < 1 then
		studs(part)
	end
	part.Parent = parent
	if Geometry.YieldEvery > 0 then
		built += 1
		if built % Geometry.YieldEvery == 0 then
			task.wait()
		end
	end
	return part
end

-- Bloc aligné sur les axes, donné par deux coins opposés (dans n'importe quel ordre)
function Geometry.span(
	parent: Instance,
	name: string,
	a: Vector3,
	b: Vector3,
	color: string | Color3,
	props: { [string]: any }?
): Part
	local min = a:Min(b)
	local max = a:Max(b)
	-- Texte qui flotte au-dessus d'un objet, toujours tourné vers la caméra (BillboardGui à la taille de
	-- `part`, en studs) : lettres pleines de la couleur `fill`, gros contour encre
	function Geometry.floatingLabel(part: BasePart, textKey: string, fallback: string, colors: any, fill: string)
		local gui = Instance.new("BillboardGui")
		gui.Name = "Label"
		gui.Adornee = part
		gui.Size = UDim2.fromScale(part.Size.X, part.Size.Y)
		gui.LightInfluence = 0
		gui.MaxDistance = 2_000

		local text = Instance.new("TextLabel")
		text.Name = "Text"
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundTransparency = 1
		text.FontFace = Font.fromEnum(Enum.Font.LuckiestGuy)
		text.TextScaled = true
		text.TextColor3 = Color3.fromHex(fill)
		text.Text = fallback
		text:SetAttribute("TextKey", textKey)

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromHex(colors.Ink)
		stroke.Thickness = 4
		stroke.Parent = text

		text.Parent = gui
		gui.Parent = part
		CollectionService:AddTag(text, Geometry.Tags.LocalizedText)
	end

	return Geometry.box(parent, name, max - min, CFrame.new((min + max) / 2), color, props)
end

-- Volume invisible : mur de sécurité (collision) ou zone (sans collision)
function Geometry.invisible(parent: Instance, name: string, a: Vector3, b: Vector3, collide: boolean): Part
	-- Texte qui flotte au-dessus d'un objet, toujours tourné vers la caméra (BillboardGui à la taille de
	-- `part`, en studs) : lettres pleines de la couleur `fill`, gros contour encre
	function Geometry.floatingLabel(part: BasePart, textKey: string, fallback: string, colors: any, fill: string)
		local gui = Instance.new("BillboardGui")
		gui.Name = "Label"
		gui.Adornee = part
		gui.Size = UDim2.fromScale(part.Size.X, part.Size.Y)
		gui.LightInfluence = 0
		gui.MaxDistance = 2_000

		local text = Instance.new("TextLabel")
		text.Name = "Text"
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundTransparency = 1
		text.FontFace = Font.fromEnum(Enum.Font.LuckiestGuy)
		text.TextScaled = true
		text.TextColor3 = Color3.fromHex(fill)
		text.Text = fallback
		text:SetAttribute("TextKey", textKey)

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromHex(colors.Ink)
		stroke.Thickness = 4
		stroke.Parent = text

		text.Parent = gui
		gui.Parent = part
		CollectionService:AddTag(text, Geometry.Tags.LocalizedText)
	end

	return Geometry.span(parent, name, a, b, "#FFFFFF", {
		Transparency = 1,
		CanCollide = collide,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
	})
end

-- Texte sur une face de bloc, en police du jeu, contour encre (doc 03 §6 : jamais d'UI par défaut)
function Geometry.label(part: BasePart, face: Enum.NormalId, textKey: string, fallback: string, colors: any)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Label"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.LightInfluence = 0
	gui.MaxDistance = 2_000

	local text = Instance.new("TextLabel")
	text.Name = "Text"
	text.Size = UDim2.fromScale(0.94, 0.86)
	text.Position = UDim2.fromScale(0.03, 0.07)
	text.BackgroundTransparency = 1
	text.FontFace = Font.fromEnum(Enum.Font.LuckiestGuy)
	text.TextScaled = true
	text.TextColor3 = Color3.fromHex(colors.WarmWhite)
	text.Text = fallback
	text:SetAttribute("TextKey", textKey)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromHex(colors.Ink)
	stroke.Thickness = 3
	stroke.Parent = text

	text.Parent = gui
	gui.Parent = part
	CollectionService:AddTag(text, Geometry.Tags.LocalizedText)
end

-- Texte qui flotte au-dessus d'un objet, toujours tourné vers la caméra (BillboardGui à la taille de
-- `part`, en studs) : lettres pleines de la couleur `fill`, gros contour encre
function Geometry.floatingLabel(part: BasePart, textKey: string, fallback: string, colors: any, fill: string)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Adornee = part
	gui.Size = UDim2.fromScale(part.Size.X, part.Size.Y)
	gui.LightInfluence = 0
	gui.MaxDistance = 2_000

	local text = Instance.new("TextLabel")
	text.Name = "Text"
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.FontFace = Font.fromEnum(Enum.Font.LuckiestGuy)
	text.TextScaled = true
	text.TextColor3 = Color3.fromHex(fill)
	text.Text = fallback
	text:SetAttribute("TextKey", textKey)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromHex(colors.Ink)
	stroke.Thickness = 4
	stroke.Parent = text

	text.Parent = gui
	gui.Parent = part
	CollectionService:AddTag(text, Geometry.Tags.LocalizedText)
end

return Geometry
