--!strict
-- Icônes de l'UI (doc 04 §3). Si Config/Icons donne une image, on l'affiche ; sinon l'icône est
-- dessinée par code : quelques formes aux couleurs de la palette, nettes à toutes les tailles.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Berries = require(ReplicatedStorage.Config.Berries)
local IconConfig = require(ReplicatedStorage.Config.Icons)
local Theme = require(ReplicatedStorage.Config.Theme)
local Zones = require(ReplicatedStorage.Config.Zones)

-- Une forme : centre (x, y) et taille (w, h) en parts du cadre ; `round` en part du petit côté
type Shape = {
	x: number,
	y: number,
	w: number,
	h: number,
	color: string,
	rot: number?,
	round: number?,
	outline: boolean?,
	text: string?,
	bands: { string }?, -- bandes de couleur nettes, de haut en bas (`color` : blanc)
}

local INK = Theme.Colors.Ink
local WHITE = Theme.Colors.WarmWhite
local BAND_EDGE = 0.002 -- passage d'une bande à l'autre, en part de la hauteur
local OUTLINE = 0.045 -- épaisseur du contour, en part de la taille de l'icône

local SHAPES: { [string]: { Shape } } = {
	-- Livre
	Index = {
		{ x = 0.5, y = 0.5, w = 0.68, h = 0.8, color = WHITE, round = 0.14, outline = true },
		{ x = 0.26, y = 0.5, w = 0.09, h = 0.72, color = "#C9CED6", round = 0.3 },
		{ x = 0.58, y = 0.34, w = 0.34, h = 0.08, color = "#2E9BFF", round = 0.5 },
		{ x = 0.58, y = 0.5, w = 0.34, h = 0.08, color = "#2E9BFF", round = 0.5 },
		{ x = 0.7, y = 0.82, w = 0.13, h = 0.26, color = Theme.Colors.Range, round = 0.2, outline = true },
	},
	-- Patte
	Animals = {
		{ x = 0.5, y = 0.66, w = 0.46, h = 0.36, color = WHITE, round = 0.5, outline = true },
		{ x = 0.19, y = 0.44, w = 0.18, h = 0.22, color = WHITE, round = 0.5, outline = true },
		{ x = 0.39, y = 0.27, w = 0.19, h = 0.24, color = WHITE, round = 0.5, outline = true },
		{ x = 0.61, y = 0.27, w = 0.19, h = 0.24, color = WHITE, round = 0.5, outline = true },
		{ x = 0.81, y = 0.44, w = 0.18, h = 0.22, color = WHITE, round = 0.5, outline = true },
	},
	-- Engrenage
	Settings = {
		{ x = 0.5, y = 0.5, w = 0.2, h = 0.94, color = WHITE, round = 0.2, outline = true },
		{ x = 0.5, y = 0.5, w = 0.2, h = 0.94, color = WHITE, rot = 45, round = 0.2, outline = true },
		{ x = 0.5, y = 0.5, w = 0.2, h = 0.94, color = WHITE, rot = 90, round = 0.2, outline = true },
		{ x = 0.5, y = 0.5, w = 0.2, h = 0.94, color = WHITE, rot = 135, round = 0.2, outline = true },
		{ x = 0.5, y = 0.5, w = 0.66, h = 0.66, color = WHITE, round = 0.5, outline = true },
		{ x = 0.5, y = 0.5, w = 0.26, h = 0.26, color = INK, round = 0.5 },
	},
	-- Cible traversée par une flèche
	Range = {
		{ x = 0.46, y = 0.54, w = 0.84, h = 0.84, color = Theme.Colors.Range, round = 0.5, outline = true },
		{ x = 0.46, y = 0.54, w = 0.54, h = 0.54, color = WHITE, round = 0.5 },
		{ x = 0.46, y = 0.54, w = 0.24, h = 0.24, color = Theme.Colors.Range, round = 0.5 },
		{ x = 0.66, y = 0.34, w = 0.09, h = 0.56, color = Theme.Colors.Energy, rot = 45, round = 0.4, outline = true },
		{ x = 0.84, y = 0.16, w = 0.2, h = 0.2, color = Theme.Colors.Energy, rot = 45, round = 0.15, outline = true },
	},
	-- Pastilles des messages (UIKit.Toast) : refus, réussite, bientôt
	Cross = {
		{ x = 0.5, y = 0.5, w = 0.88, h = 0.88, color = "#E0142C", round = 0.5, outline = true },
		{ x = 0.5, y = 0.5, w = 0.17, h = 0.58, color = WHITE, rot = 45, round = 0.4 },
		{ x = 0.5, y = 0.5, w = 0.17, h = 0.58, color = WHITE, rot = -45, round = 0.4 },
	},
	Check = {
		{ x = 0.5, y = 0.5, w = 0.88, h = 0.88, color = "#1FC83C", round = 0.5, outline = true },
		{ x = 0.355, y = 0.565, w = 0.16, h = 0.32, color = WHITE, rot = -45, round = 0.4 },
		{ x = 0.575, y = 0.5, w = 0.16, h = 0.54, color = WHITE, rot = 40, round = 0.4 },
	},
	Clock = {
		{ x = 0.5, y = 0.5, w = 0.88, h = 0.88, color = Theme.Colors.Energy, round = 0.5, outline = true },
		{ x = 0.5, y = 0.5, w = 0.64, h = 0.64, color = WHITE, round = 0.5 },
		{ x = 0.5, y = 0.385, w = 0.09, h = 0.3, color = INK, round = 0.5 },
		{ x = 0.585, y = 0.5, w = 0.25, h = 0.09, color = INK, round = 0.5 },
	},
	-- Couronne du premier (classements du lobby)
	Crown = {
		{ x = 0.2, y = 0.46, w = 0.28, h = 0.28, color = "#FFA000", rot = 45, round = 0.12, outline = true },
		{ x = 0.8, y = 0.46, w = 0.28, h = 0.28, color = "#FFA000", rot = 45, round = 0.12, outline = true },
		{ x = 0.5, y = 0.38, w = 0.38, h = 0.38, color = Theme.Colors.Energy, rot = 45, round = 0.12, outline = true },
		{ x = 0.5, y = 0.68, w = 0.8, h = 0.32, color = Theme.Colors.Energy, round = 0.2, outline = true },
		{ x = 0.5, y = 0.5, w = 0.5, h = 0.16, color = Theme.Colors.Energy },
		{ x = 0.5, y = 0.7, w = 0.15, h = 0.15, color = Theme.Colors.Range, rot = 45, round = 0.2 },
		{ x = 0.26, y = 0.7, w = 0.1, h = 0.1, color = "#FFF082", round = 0.5 },
		{ x = 0.74, y = 0.7, w = 0.1, h = 0.1, color = "#FFF082", round = 0.5 },
	},
	-- Billets
	Cash = {
		{ x = 0.56, y = 0.4, w = 0.76, h = 0.44, color = "#25A83A", rot = -8, round = 0.16, outline = true },
		{ x = 0.46, y = 0.6, w = 0.78, h = 0.46, color = Theme.Colors.Cash, round = 0.16, outline = true, text = "$" },
	},
}

-- Baies de chance (Config/Berries) : une baie ronde à bandes de couleur, comme le modèle en tranches, feuilles et tige
for _, berry in Berries.List do
	local shapes: { Shape } = {
		{ x = 0.5, y = 0.6, w = 0.74, h = 0.7, color = "#FFFFFF", bands = berry.Slices, round = 0.5, outline = true },
	}
	local leaf, dark = Berries.Model.Leaf, Berries.Model.LeafDark
	table.insert(
		shapes,
		{ x = 0.38, y = 0.26, w = 0.3, h = 0.13, color = dark, rot = -24, round = 0.5, outline = true }
	)
	table.insert(shapes, { x = 0.62, y = 0.26, w = 0.3, h = 0.13, color = leaf, rot = 24, round = 0.5, outline = true })
	table.insert(shapes, { x = 0.52, y = 0.13, w = 0.07, h = 0.16, color = Berries.Model.Stem, rot = 14, round = 0.3 })
	SHAPES[`Berry{berry.Id}`] = shapes
end

local Icons = {}

-- Bandes de couleur nettes : chaque couleur s'arrête là où la suivante commence
local function bandColors(colors: { string }): ColorSequence
	local points = {}
	for index, hex in colors do
		local color = Color3.fromHex(hex)
		local from = (index - 1) / #colors
		table.insert(points, ColorSequenceKeypoint.new(if index == 1 then 0 else from + BAND_EDGE, color))
		table.insert(points, ColorSequenceKeypoint.new(index / #colors, color))
	end
	return ColorSequence.new(points)
end

-- Crée l'icône `name` dans un cadre carré de `size` pixels (à poser et à placer par l'appelant)
function Icons.build(name: string, size: number): GuiObject
	local image = IconConfig.Images[name]
	if image and image ~= "" then
		local label = Instance.new("ImageLabel")
		label.Name = name
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromOffset(size, size)
		label.Image = image
		label.ScaleType = Enum.ScaleType.Fit
		return label
	end

	local holder = Instance.new("Frame")
	holder.Name = name
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(size, size)
	for index, shape in SHAPES[name] or {} do
		local part = Instance.new("Frame")
		part.Name = `Shape{index}`
		part.BorderSizePixel = 0
		part.AnchorPoint = Vector2.new(0.5, 0.5)
		part.Position = UDim2.fromScale(shape.x, shape.y)
		part.Size = UDim2.fromScale(shape.w, shape.h)
		part.Rotation = shape.rot or 0
		part.BackgroundColor3 = Color3.fromHex(shape.color)
		part.ZIndex = index
		if shape.round then
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(shape.round, 0)
			corner.Parent = part
		end
		if shape.bands then
			local gradient = Instance.new("UIGradient")
			gradient.Rotation = 90
			gradient.Color = bandColors(shape.bands)
			gradient.Parent = part
		end
		if shape.outline then
			local stroke = Instance.new("UIStroke")
			stroke.Color = Color3.fromHex(INK)
			stroke.Thickness = math.max(2, math.floor(size * OUTLINE + 0.5))
			stroke.LineJoinMode = Enum.LineJoinMode.Round
			stroke.Parent = part
		end
		if shape.text then
			local label = Instance.new("TextLabel")
			label.BackgroundTransparency = 1
			label.Size = UDim2.fromScale(1, 1)
			label.FontFace = Theme.Fonts.Body
			label.Text = shape.text
			label.TextScaled = true
			label.TextColor3 = Color3.fromHex(WHITE)
			label.Parent = part
			local stroke = Instance.new("UIStroke")
			stroke.Color = Color3.fromHex(INK)
			stroke.Thickness = 2
			stroke.LineJoinMode = Enum.LineJoinMode.Round
			stroke.Parent = label
		end
		part.Parent = holder
	end
	return holder
end

-- Icône d'une traînée (Config/Trails) : sa case de la planche, ou son image à elle pour celle d'un event
function Icons.trail(id: string, size: UDim2): GuiObject
	local zone = Zones.ById[id]
	if zone then
		return Icons.fromSheet("Trails", zone.Index, size)
	end
	local icon = Icons.build(`Trail{id}`, 0)
	icon.Size = size
	return icon
end

-- Case `index` d'une planche de Config/Icons.Sheets, sans la déformer
function Icons.fromSheet(name: string, index: number, size: UDim2): ImageLabel
	local sheet = IconConfig.Sheets[name]
	local perImage = sheet.Columns * sheet.Rows
	local cell = (index - 1) % perImage
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Size = size
	label.Image = sheet.Images[(index - 1) // perImage + 1] or ""
	label.ImageRectOffset = Vector2.new(cell % sheet.Columns, cell // sheet.Columns) * sheet.Cell
	label.ImageRectSize = sheet.Cell
	label.ScaleType = Enum.ScaleType.Fit
	return label
end

return Icons
