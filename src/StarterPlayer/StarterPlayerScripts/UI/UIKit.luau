--!strict
-- Composants d'UI du jeu (doc 04 §1, §2). Tout écran passe par ici : jamais d'UI Roblox par défaut.
-- Fondations (échelle, textes, contours), Button, Tile, Panel, Card, SlotReels, RarityTag,
-- ProgressBar, Toast, UnlockPopup, FloatingText (écran et monde).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(ReplicatedStorage.Config.Theme)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Icons = require(script.Parent.Icons)

local UIKit = {}

-- Branché par SoundController : UIKit.playSound("ui_click")
UIKit.playSound = function(_name: string) end

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui

function UIKit.hex(hex: string): Color3
	return Color3.fromHex(hex)
end

function UIKit.tween(
	instance: Instance,
	seconds: number,
	goals: { [string]: any },
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?
): Tween
	local info = TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
	local tween = TweenService:Create(instance, info, goals)
	tween:Play()
	return tween
end

----------------------------------------------------------------------------------------------------
-- Mise à l'échelle : maquette en 1920×1080 (doc 04 §1). Toute l'UI suit la taille de l'écran, un peu
-- moins vite que lui (`Design.Power`) pour que les textes restent lisibles sur téléphone.

type Scaled = { Scale: UIScale, Phone: number }
local scales: { Scaled } = {}
local scaleWatched = false

local function viewportScale(): number
	local camera = workspace.CurrentCamera
	local design = Theme.Design
	if not camera then
		return 1
	end
	local size = camera.ViewportSize
	local ratio = math.min(size.X / design.Width, size.Y / design.Height)
	return math.clamp(ratio ^ design.Power, design.MinScale, design.MaxScale)
end

-- Échelle actuelle de l'écran par rapport à la maquette
function UIKit.screenScale(): number
	return viewportScale()
end

-- Téléphone : écran tactile peu haut (doc 04 §3)
function UIKit.isPhone(): boolean
	local camera = workspace.CurrentCamera
	return UserInputService.TouchEnabled and camera ~= nil and camera.ViewportSize.Y < Theme.Hud.MobileHeight
end

local function refreshScales()
	local value = viewportScale()
	local phone = UIKit.isPhone()
	for index = #scales, 1, -1 do
		local item = scales[index]
		if item.Scale.Parent then
			item.Scale.Scale = if phone then value * item.Phone else value
		else
			table.remove(scales, index)
		end
	end
end

-- Ajoute à `parent` un UIScale qui suit la taille de l'écran. À mettre sur chaque groupe d'UI
-- ancré à un bord : il grossit ou rétrécit autour de son point d'ancrage.
-- `phoneFactor` : multiplie l'échelle sur téléphone (boutons d'action, petits textes).
function UIKit.autoScale(parent: GuiObject, phoneFactor: number?): UIScale
	local scale = Instance.new("UIScale")
	scale.Name = "ScreenScale"
	local factor = phoneFactor or 1
	scale.Scale = viewportScale() * (if UIKit.isPhone() then factor else 1)
	scale.Parent = parent
	table.insert(scales, { Scale = scale, Phone = factor })
	if not scaleWatched then
		scaleWatched = true
		local camera = workspace.CurrentCamera
		if camera then
			camera:GetPropertyChangedSignal("ViewportSize"):Connect(refreshScales)
		end
	end
	return scale
end

function UIKit.screen(name: string, displayOrder: number?): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = displayOrder or 0
	gui.Parent = playerGui
	return gui
end

-- Un ScreenGui s'arrête à la zone sûre du téléphone : Roblox coupe tout ce qui dépasse, à côté de l'encoche. Pour un
-- effet plein écran, on lève cette coupe…
function UIKit.bleed(gui: ScreenGui)
	gui.ClipToDeviceSafeArea = false
end

-- …et la couleur déborde : un cadre à (1, 1) laisserait une bande nue de chaque côté
function UIKit.cover(parent: Instance, name: string, colorHex: string?): Frame
	local frame = UIKit.frame(parent, name, UDim2.fromScale(Theme.Design.Cover, Theme.Design.Cover), colorHex)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	return frame
end

-- Largeur que peut prendre un texte centré, en pixels de la maquette : `wanted`, ou moins si l'écran est étroit.
-- L'UI rétrécit moins vite que l'écran : 1500 px de maquette ne tiennent pas sur un petit téléphone.
function UIKit.room(wanted: number, phoneFactor: number?): number
	local camera = workspace.CurrentCamera
	if not camera then
		return wanted
	end
	local scale = viewportScale() * (if UIKit.isPhone() then phoneFactor or 1 else 1)
	return math.min(wanted, camera.ViewportSize.X / scale - Theme.Design.Margin * 2)
end

----------------------------------------------------------------------------------------------------
-- Briques

function UIKit.strokeFor(textSize: number): number
	for _, step in Theme.Stroke do
		if textSize <= step.UpTo then
			return step.Thickness
		end
	end
	return 2
end

function UIKit.corner(parent: Instance, radius: number): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
	return corner
end

function UIKit.stroke(parent: Instance, thickness: number, colorHex: string?, border: boolean?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = UIKit.hex(colorHex or Theme.Colors.Ink)
	stroke.Thickness = thickness
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	if border then
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	end
	stroke.Parent = parent
	return stroke
end

function UIKit.frame(parent: Instance?, name: string, size: UDim2, colorHex: string?): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = size
	frame.BorderSizePixel = 0
	if colorHex then
		frame.BackgroundColor3 = UIKit.hex(colorHex)
	else
		frame.BackgroundTransparency = 1
	end
	frame.Parent = parent
	return frame
end

-- Centre `object` sur un point de son cadre (parts)
function UIKit.center(object: GuiObject, x: number, y: number)
	object.AnchorPoint = Vector2.new(0.5, 0.5)
	object.Position = UDim2.fromScale(x, y)
end

-- Pastille verte cochée
function UIKit.checkMark(parent: Instance, size: number): Frame
	local dot = UIKit.frame(parent, "Check", UDim2.fromOffset(size, size), Theme.Buttons.buy.Fill)
	UIKit.corner(dot, size)
	UIKit.stroke(dot, 4, nil, true)
	local mark = Icons.build("Check", math.floor(size * 0.7))
	UIKit.center(mark, 0.5, 0.5)
	mark.Parent = dot
	return dot
end

-- Rayons de lumière derrière un objet, à la hauteur `y` de son cadre
function UIKit.burst(parent: Instance, size: number, y: number, transparency: number): ImageLabel
	local burst = Instance.new("ImageLabel")
	burst.Name = "Burst"
	burst.BackgroundTransparency = 1
	burst.Image = Theme.Images.CardBurst
	burst.ImageTransparency = transparency
	burst.Size = UDim2.fromOffset(size, size)
	UIKit.center(burst, 0.5, y)
	burst.Parent = parent
	return burst
end

export type LabelProps = {
	Name: string?,
	Text: string?,
	TextSize: number?, -- taille fixe ; sinon le texte remplit le cadre (TextScaled)
	Color: string?,
	Title: boolean?, -- police des très gros titres
	Font: Font?, -- police particulière (défaut : Body, ou Title)
	Size: UDim2?,
	Stroke: number?, -- épaisseur du contour (défaut : selon la taille) ; 0 = aucun
	XAlign: Enum.TextXAlignment?,
	Parent: Instance?,
}

-- Texte du jeu : Builder Sans (ou Luckiest Guy pour un titre, mis en capitales), contour encre
function UIKit.label(props: LabelProps): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = props.Name or "Label"
	label.BackgroundTransparency = 1
	label.Size = props.Size or UDim2.fromScale(1, 1)
	label.FontFace = props.Font or if props.Title then Theme.Fonts.Title else Theme.Fonts.Body
	label.TextColor3 = UIKit.hex(props.Color or Theme.Colors.WarmWhite)
	label.Text = if props.Title then Strings.upper(props.Text or "") else props.Text or ""
	label.TextXAlignment = props.XAlign or Enum.TextXAlignment.Center
	if props.TextSize then
		label.TextSize = props.TextSize
	else
		label.TextScaled = true
	end
	local thickness = props.Stroke or UIKit.strokeFor(props.TextSize or 32)
	if thickness > 0 then
		UIKit.stroke(label, thickness)
	end
	label.Parent = props.Parent
	return label
end

-- Texte de bouton : Fredoka One, contour encre épais et relief vers le bas. Le texte rendu par la
-- fonction est invisible : il donne la place et le contenu à ses deux couches, l'ombre encre
-- (« Drop ») puis le texte (« Front »), qui suivent ses changements.
function UIKit.chunkyLabel(props: LabelProps): TextLabel
	local cfg = Theme.Button
	local size = props.TextSize or cfg.TextSize
	props.Font = Theme.Fonts.Button
	props.TextSize = size
	props.Stroke = 0
	local label = UIKit.label(props)
	label.TextTransparency = 1

	local function layer(name: string, offset: number, order: number): TextLabel
		local text = Instance.new("TextLabel")
		text.Name = name
		text.BackgroundTransparency = 1
		text.Size = UDim2.fromScale(1, 1)
		text.Position = UDim2.fromOffset(0, offset)
		text.FontFace = label.FontFace
		text.ZIndex = order
		UIKit.stroke(text, math.max(2.5, size * cfg.TextStroke))
		text.Parent = label
		return text
	end
	local drop = layer("Drop", math.max(2, math.floor(size * cfg.TextDrop + 0.5)), 1)
	drop.TextColor3 = UIKit.hex(Theme.Colors.Ink)
	local front = layer("Front", 0, 2)

	local function follow()
		front.TextColor3 = label.TextColor3
		for _, text in { drop, front } do
			text.Text = label.Text
			text.TextSize = label.TextSize
			-- Cadre ajusté au texte (AutomaticSize) : couches sans largeur, centrées. Aussi larges que lui,
			-- elles l'empêcheraient de rétrécir quand le texte raccourcit.
			local fitted = label.AutomaticSize == Enum.AutomaticSize.X
			text.Size = UDim2.fromScale(if fitted then 0 else 1, 1)
			text.Position = UDim2.new(if fitted then 0.5 else 0, 0, 0, text.Position.Y.Offset)
			text.TextXAlignment = if fitted then Enum.TextXAlignment.Center else label.TextXAlignment
		end
	end
	follow()
	for _, property in { "Text", "TextSize", "TextXAlignment", "TextColor3", "AutomaticSize" } do
		label:GetPropertyChangedSignal(property):Connect(follow)
	end
	return label
end

-- Taille (Fredoka One, entre `min` et `size`) à laquelle un texte d'une ligne tient dans `width`, et sa largeur
function UIKit.fitText(text: string, size: number, min: number, width: number): (number, number)
	local function measure(at: number): number
		return TextService:GetTextSize(text, at, Enum.Font.FredokaOne, Vector2.new(10_000, 1_000)).X
	end
	local full = measure(size)
	if full <= width then
		return size, full
	end
	local fitted = math.max(min, math.floor(size * width / full))
	return fitted, math.min(measure(fitted), width)
end

-- Nom dans une petite case : une ligne, ou deux quand il s'y lit nettement mieux (« Homme-papillon / des enseignes »).
-- Rend le texte (coupé), sa taille, sa largeur et le nombre de lignes. `even` : à taille égale, les lignes les plus égales
function UIKit.fitName(
	text: string,
	size: number,
	min: number,
	width: number,
	even: boolean?
): (string, number, number, number)
	local one, oneWidth = UIKit.fitText(text, size, min, width)
	if one >= size * Theme.TwoLines.Keep then
		return text, one, oneWidth, 1
	end
	local best: string? = nil
	local bestSize, bestWidth = one, oneWidth
	for at in string.gmatch(text, "() ") do
		local cut = `{string.sub(text, 1, at :: any - 1)}\n{string.sub(text, at :: any + 1)}`
		local two, twoWidth = UIKit.fitText(cut, size * Theme.TwoLines.Size, min, width)
		if two > bestSize or (even and best and two == bestSize and twoWidth < bestWidth) then
			best, bestSize, bestWidth = cut, two, twoWidth
		end
	end
	if best then
		return best, bestSize, bestWidth, 2
	end
	return text, one, oneWidth, 1
end

-- Petit « pop » : grossit puis revient (gain de stat, palier de série…)
function UIKit.pulse(scale: UIScale, peak: number?)
	scale.Scale = peak or Theme.Motion.PulseScale
	UIKit.tween(scale, Theme.Motion.Pulse, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
end

----------------------------------------------------------------------------------------------------
-- Surfaces à lèvre 3D : Button(variant, text) et Tile (bouton carré, tuile du HUD)

-- Dégradé de couleurs ; vertical par défaut. Le fond du cadre doit être blanc.
function UIKit.gradient(parent: Instance, hexes: { string }, rotation: number?): UIGradient
	local points = {}
	local last = math.max(#hexes - 1, 1)
	for index, hex in hexes do
		table.insert(points, ColorSequenceKeypoint.new((index - 1) / last, UIKit.hex(hex)))
	end
	if #points == 1 then
		table.insert(points, ColorSequenceKeypoint.new(1, UIKit.hex(hexes[1])))
	end
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(points)
	gradient.Rotation = rotation or 90
	gradient.Parent = parent
	return gradient
end

-- Halo clair derrière un aperçu 3D : le modèle se détache même s'il a la couleur de sa carte
function UIKit.spot(parent: Instance): Frame
	local cfg = Theme.Card
	local spot = UIKit.frame(parent, "Spot", UDim2.fromScale(cfg.Spot, cfg.Spot), Theme.Colors.WarmWhite)
	spot.AnchorPoint = Vector2.new(0.5, 0.5)
	spot.Position = UDim2.fromScale(0.5, 0.5)
	spot.BackgroundTransparency = cfg.SpotTransparency
	spot.ZIndex = 0
	UIKit.corner(spot, 999)
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.Parent = spot
	return spot
end

-- Refus : l'objet tremble (argent insuffisant, action impossible)
function UIKit.shake(object: GuiObject)
	local motion = Theme.Motion
	local step = motion.ShakeSeconds / 4
	task.spawn(function()
		for _, angle in { -5, 5, -3, 0 } do
			UIKit.tween(object, step, { Rotation = angle })
			task.wait(step)
		end
	end)
end

type Surface = {
	Root: Frame,
	Lip: Frame,
	Face: TextButton,
	Gradient: UIGradient,
	Scale: UIScale,
	Paint: (fillHex: string) -> (),
}

-- Transparence par paliers {temps, valeur} d'un dégradé
local function fade(points: { { number } }): NumberSequence
	local keys = {}
	for _, point in points do
		table.insert(keys, NumberSequenceKeypoint.new(point[1], point[2]))
	end
	return NumberSequence.new(keys)
end

-- Reflets de verre en biais ; `strength` : 1 = ceux des boutons, moins = plus discrets
local function streaks(parent: Instance, radius: number, strength: number)
	local cfg = Theme.Button.Streaks
	local frame = UIKit.frame(parent, "Streaks", UDim2.fromScale(1, 1), "#FFFFFF")
	UIKit.corner(frame, radius)
	local bands = { { 0, 1 } }
	for _, band in cfg.Bands do
		local clear = 1 - (1 - band[3]) * strength
		-- Bords francs : la transparence saute d'un coup au début et à la fin de la bande
		table.insert(bands, { band[1], 1 })
		table.insert(bands, { band[1] + 0.004, clear })
		table.insert(bands, { band[2], clear })
		table.insert(bands, { band[2] + 0.004, 1 })
	end
	table.insert(bands, { 1, 1 })
	local shine = Instance.new("UIGradient")
	shine.Rotation = cfg.Rotation
	shine.Transparency = fade(bands)
	shine.Parent = frame
end

-- Décor d'une face de bouton (doc 04 §1) : reflets de verre en biais, tenons, liseré clair.
-- Sous le contenu de la face (ZIndex 0). `plain` : sans le liseré.
local function gloss(face: GuiObject, width: number, height: number, radius: number, plain: boolean?)
	local cfg = Theme.Button
	local decor = UIKit.frame(face, "Gloss", UDim2.fromScale(1, 1))
	decor.ZIndex = 0

	streaks(decor, radius, 1)

	local studs = Instance.new("ImageLabel")
	studs.Name = "Studs"
	studs.BackgroundTransparency = 1
	studs.Size = UDim2.fromScale(1, 1)
	studs.Image = Theme.Images.Studs
	studs.ScaleType = Enum.ScaleType.Tile
	-- Nombre entier de tenons dans les deux sens : aucun n'est coupé au bord
	local tile = height / math.max(cfg.Studs.MinRows, math.round(height / cfg.Studs.Tile))
	studs.TileSize = UDim2.fromScale(1 / math.max(1, math.round(width / tile)), tile / height)
	studs.Parent = decor
	UIKit.corner(studs, radius)
	local reveal = Instance.new("UIGradient")
	reveal.Rotation = cfg.Studs.Rotation
	reveal.Transparency = fade(cfg.Studs.Transparency)
	reveal.Parent = studs

	if plain then
		return
	end
	local inset = cfg.Line.Inset + cfg.Line.Thickness
	local line = UIKit.frame(decor, "Line", UDim2.new(1, -inset * 2, 1, -inset * 2))
	line.Position = UDim2.fromOffset(inset, inset)
	UIKit.corner(line, math.max(2, radius - inset))
	local stroke = UIKit.stroke(line, cfg.Line.Thickness, "#FFFFFF", true)
	local light = Instance.new("UIGradient")
	light.Rotation = 90
	light.Transparency = NumberSequence.new(cfg.Line.Transparency[1], cfg.Line.Transparency[2])
	light.Parent = stroke
end

-- Dégradé d'une surface brillante, et couleur de sa lèvre (Theme.Gloss, sinon calculés)
local function glossColors(fillHex: string): (ColorSequence, Color3)
	local cfg = Theme.Button
	local look = Theme.Gloss[string.upper(fillHex)]
	if look then
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, UIKit.hex(look.Face[1])),
			ColorSequenceKeypoint.new(0.45, UIKit.hex(look.Face[2])),
			ColorSequenceKeypoint.new(1, UIKit.hex(look.Face[3])),
		}),
			UIKit.hex(look.Lip)
	end
	local fill = UIKit.hex(fillHex)
	return ColorSequence.new(
		fill:Lerp(Color3.new(1, 1, 1), cfg.GradientTop),
		fill:Lerp(Color3.new(0, 0, 0), cfg.GradientBottom)
	),
		fill:Lerp(Color3.new(0, 0, 0), cfg.LipShade)
end

-- Plaque brillante à tenons, non cliquable : fond d'une offre de la boutique (doc 04 §4.2), disque de
-- la bulle x2 (`round` : rayon des coins)
function UIKit.Plate(
	parent: Instance,
	name: string,
	width: number,
	height: number,
	colorHex: string,
	round: number?
): Frame
	local plate = UIKit.frame(parent, name, UDim2.fromOffset(width, height), "#FFFFFF")
	local radius = round or Theme.Corner.Panel
	UIKit.corner(plate, radius)
	UIKit.stroke(plate, Theme.Outline, nil, true)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = glossColors(colorHex)
	gradient.Parent = plate
	gloss(plate, width, height, radius)
	return plate
end

-- Cadre sombre posé dans une fenêtre (Index) : dégradé presque noir, contour encre, liseré gris dedans ;
-- `shiny` : reflets discrets
function UIKit.Well(parent: Instance, name: string, width: number, height: number, shiny: boolean?): Frame
	local cfg = Theme.Well
	local well = UIKit.frame(parent, name, UDim2.fromOffset(width, height), "#FFFFFF")
	UIKit.corner(well, cfg.Radius)
	UIKit.stroke(well, Theme.Outline, nil, true)
	UIKit.gradient(well, cfg.Back)
	well.BackgroundTransparency = Theme.Glass.Card
	if shiny then
		streaks(well, cfg.Radius, cfg.Streaks)
	end
	local inset = cfg.Line / 2
	local line = UIKit.frame(well, "Line", UDim2.new(1, -inset * 2, 1, -inset * 2))
	line.Position = UDim2.fromOffset(inset, inset)
	UIKit.corner(line, cfg.Radius - inset)
	UIKit.stroke(line, cfg.Line, cfg.LineColor, true)
	return well
end

-- Face cliquable posée sur sa lèvre : survol (grossit), clic (s'enfonce dans la lèvre), sons
local function surface(name: string, width: number, faceHeight: number, radius: number): Surface
	local cfg = Theme.Button
	local motion = Theme.Motion

	local root = UIKit.frame(nil, name, UDim2.fromOffset(width, faceHeight + cfg.Lip))
	local scale = Instance.new("UIScale")
	scale.Parent = root

	local lip = UIKit.frame(root, "Lip", UDim2.new(1, 0, 0, faceHeight))
	lip.Position = UDim2.fromOffset(0, cfg.Lip)
	lip.BackgroundTransparency = 0
	UIKit.corner(lip, radius)
	UIKit.stroke(lip, Theme.Outline, nil, true)

	local face = Instance.new("TextButton")
	face.Name = "Face"
	face.Size = UDim2.new(1, 0, 0, faceHeight)
	face.AutoButtonColor = false
	face.Text = ""
	face.BorderSizePixel = 0
	face.BackgroundColor3 = Color3.new(1, 1, 1)
	face.Parent = root
	UIKit.corner(face, radius)
	UIKit.stroke(face, Theme.Outline, nil, true)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Parent = face

	gloss(face, width, faceHeight, radius)

	local function paint(fillHex: string)
		gradient.Color, lip.BackgroundColor3 = glossColors(fillHex)
	end

	local function release()
		UIKit.tween(face, motion.Click, { Position = UDim2.fromOffset(0, 0) })
	end
	local hoverScale = math.min(motion.HoverScale, 1 + motion.HoverGrow / width)
	face.MouseEnter:Connect(function()
		UIKit.tween(scale, motion.Hover, { Scale = hoverScale }, Enum.EasingStyle.Back)
		UIKit.playSound("ui_hover")
	end)
	face.MouseLeave:Connect(function()
		UIKit.tween(scale, motion.Hover, { Scale = 1 })
		release()
	end)
	face.MouseButton1Down:Connect(function()
		face.Position = UDim2.fromOffset(0, cfg.Lip) -- le bouton s'enfonce dans sa lèvre
		scale.Scale = motion.ClickScale
	end)
	face.MouseButton1Up:Connect(release)
	face.Activated:Connect(function()
		UIKit.playSound("ui_click")
		UIKit.tween(scale, motion.Click, { Scale = 1 }, Enum.EasingStyle.Back)
		release()
	end)

	return { Root = root, Lip = lip, Face = face, Gradient = gradient, Scale = scale, Paint = paint }
end

export type Button = {
	Root: Frame,
	Face: TextButton,
	Label: TextLabel,
	Scale: UIScale,
	SetText: (self: Button, text: string) -> (),
	SetVariant: (self: Button, variant: string) -> (),
	SetIcon: (self: Button, icon: string?) -> (), -- icône de UI/Icons devant le texte (nil : aucune)
}

-- `radius` : rayon des coins (défaut : Theme.Corner.Button)
function UIKit.Button(
	variant: string,
	text: string,
	width: number?,
	height: number?,
	icon: string?,
	radius: number?
): Button
	local cfg = Theme.Button
	local faceHeight = height or cfg.Height
	local textSize = math.floor(faceHeight * cfg.TextSize / cfg.Height)
	local base = surface("Button", width or 240, faceHeight, radius or Theme.Corner.Button)

	-- Icône et texte côte à côte, centrés ensemble
	local content = UIKit.frame(base.Face, "Content", UDim2.fromScale(1, 1))
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, math.floor(textSize * 0.25))
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = content

	local label = UIKit.chunkyLabel({
		Text = text,
		TextSize = textSize,
		Size = UDim2.fromScale(0, 1),
		Parent = content,
	})
	label.AutomaticSize = Enum.AutomaticSize.X
	label.LayoutOrder = 2

	local button = { Root = base.Root, Face = base.Face, Label = label, Scale = base.Scale } :: Button
	local shown: GuiObject? = nil
	local shownName: string? = nil

	function button:SetText(newText: string)
		label.Text = newText
	end

	function button:SetIcon(name: string?)
		if name == shownName then
			return
		end
		if shown then
			shown:Destroy()
			shown = nil
		end
		shownName = name
		if name then
			local made = Icons.build(name, math.floor(textSize * 1.25))
			made.LayoutOrder = 1
			made.Parent = content
			shown = made
		end
	end
	button:SetIcon(icon)

	function button:SetVariant(newVariant: string)
		local look = Theme.Buttons[newVariant] or Theme.Buttons.primary
		base.Paint(look.Fill)
		label.TextColor3 = UIKit.hex(look.Text)
	end
	button:SetVariant(variant)

	return button
end

-- Tile : même surface sans texte (tuile du HUD, bouton fermer, flèche) ; le contenu se pose sur Face
export type Tile = {
	Root: Frame,
	Face: TextButton,
	Scale: UIScale,
	Paint: (fillHex: string) -> (),
}

function UIKit.Tile(width: number, height: number, colorHex: string, radius: number?): Tile
	local base = surface("Tile", width, height - Theme.Button.Lip, radius or Theme.Corner.Tile)
	base.Paint(colorHex)
	return { Root = base.Root, Face = base.Face, Scale = base.Scale, Paint = base.Paint }
end

----------------------------------------------------------------------------------------------------
-- ProgressBar(width, height, color) : piste sombre arrondie, remplissage en dégradé, texte centré

export type ProgressBar = {
	Root: Frame,
	Set: (self: ProgressBar, value: number, max: number, text: string?) -> (),
}

function UIKit.ProgressBar(width: number, height: number, colorHex: string): ProgressBar
	local root = UIKit.frame(nil, "ProgressBar", UDim2.fromOffset(width, height), Theme.Colors.Track)
	UIKit.corner(root, 999)
	UIKit.stroke(root, Theme.Outline, nil, true)

	-- Remplissage : jamais plus étroit que sa hauteur, sinon ses bouts ronds se déforment ; caché à 0
	local fill = UIKit.frame(root, "Fill", UDim2.fromScale(0, 1), "#FFFFFF")
	UIKit.corner(fill, 999)
	local color = UIKit.hex(colorHex)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(
		color:Lerp(Color3.new(1, 1, 1), Theme.Button.GradientTop),
		color:Lerp(Color3.new(0, 0, 0), Theme.Button.GradientBottom)
	)
	gradient.Parent = fill
	local label = UIKit.label({ Name = "Value", TextSize = math.floor(height * 0.62), Parent = root })
	label.ZIndex = 2

	local bar = { Root = root } :: ProgressBar
	function bar:Set(value: number, max: number, text: string?)
		local ratio = if max > 0 then math.clamp(value / max, 0, 1) else 1
		fill.Visible = ratio > 0
		UIKit.tween(fill, 0.2, { Size = UDim2.new(ratio, if ratio > 0 then height * (1 - ratio) else 0, 1, 0) })
		if text then
			label.Text = text
		end
	end
	return bar
end

----------------------------------------------------------------------------------------------------
-- GlossBar(width, height, color) : grande barre du HUD, finition des boutons (doc 04 §2). Piste encre
-- posée sur sa lèvre, remplissage brillant à tenons, texte en relief

export type GlossBar = {
	Root: Frame,
	Track: Frame,
	Fill: Frame,
	Label: TextLabel,
	Set: (self: GlossBar, value: number, max: number, text: string, now: boolean?) -> (), -- now : sans l'animer
	Paint: (self: GlossBar, colorHex: string) -> (),
}

function UIKit.GlossBar(width: number, height: number, colorHex: string): GlossBar
	local cfg = Theme.GlossBar
	local radius = Theme.Corner.Panel
	local root = UIKit.frame(nil, "GlossBar", UDim2.fromOffset(width, height + cfg.Lip))
	local lip = UIKit.frame(root, "Lip", UDim2.fromOffset(width, height), Theme.Colors.Ink)
	lip.Position = UDim2.fromOffset(0, cfg.Lip)
	UIKit.corner(lip, radius)
	UIKit.stroke(lip, Theme.Outline, nil, true)
	local track = UIKit.frame(root, "Track", UDim2.fromOffset(width, height), "#FFFFFF")
	UIKit.corner(track, radius)
	UIKit.stroke(track, Theme.Outline, nil, true)
	UIKit.gradient(track, { Theme.Colors.PanelBottom, Theme.Colors.Track })

	local room = Vector2.new(width - cfg.Inset * 2, height - cfg.Inset * 2)
	local round = radius - cfg.Inset
	local fill = UIKit.frame(track, "Fill", UDim2.fromOffset(0, room.Y), "#FFFFFF")
	fill.Position = UDim2.fromOffset(cfg.Inset, cfg.Inset)
	fill.ClipsDescendants = true
	UIKit.corner(fill, round)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Parent = fill
	-- Tenons à taille fixe : le remplissage les découvre en avançant, sans les étirer
	local studs = Instance.new("ImageLabel")
	studs.Name = "Studs"
	studs.BackgroundTransparency = 1
	studs.Size = UDim2.fromOffset(room.X, room.Y)
	studs.Image = Theme.Images.Studs
	studs.ScaleType = Enum.ScaleType.Tile
	local tile = room.Y / 2
	studs.TileSize = UDim2.fromScale(1 / math.round(room.X / tile), 0.5)
	studs.Parent = fill
	UIKit.corner(studs, round)
	local reveal = Instance.new("UIGradient")
	reveal.Rotation = 90
	reveal.Transparency = NumberSequence.new(cfg.Studs[1], cfg.Studs[2])
	reveal.Parent = studs
	local shine = UIKit.frame(fill, "Shine", UDim2.new(1, -8, cfg.Shine.Height, 0), "#FFFFFF")
	shine.Position = UDim2.fromOffset(4, 3)
	shine.BackgroundTransparency = cfg.Shine.Transparency
	UIKit.corner(shine, round)
	local edge = UIKit.frame(fill, "Edge", UDim2.new(0, cfg.Edge, 1, 0), "#FFFFFF")
	edge.Position = UDim2.new(1, -cfg.Edge, 0, 0)
	edge.BackgroundTransparency = 0.3

	local label = UIKit.chunkyLabel({ Name = "Value", TextSize = math.floor(height * cfg.Text), Parent = track })
	label.ZIndex = 3

	local bar = { Root = root, Track = track, Fill = fill, Label = label } :: GlossBar
	function bar:Set(value: number, max: number, text: string, now: boolean?)
		local ratio = if max > 0 then math.clamp(value / max, 0, 1) else 1
		fill.Visible = ratio > 0
		edge.Visible = ratio < 1
		-- Jamais plus étroit que ses deux coins arrondis
		local length = math.max(room.X * ratio, round * 2)
		UIKit.tween(fill, if now then 0 else 0.2, { Size = UDim2.fromOffset(length, room.Y) })
		label.Text = text
	end
	function bar:Paint(newHex: string)
		gradient.Color = glossColors(newHex)
	end
	bar:Paint(colorHex)
	return bar
end

----------------------------------------------------------------------------------------------------
-- SectionPill(text) : intitulé de section centré dans une fenêtre (« Lames de départ »)

function UIKit.SectionPill(text: string, width: number?): Frame
	local cfg = Theme.Panel
	local pill = UIKit.frame(nil, "Section", UDim2.fromOffset(width or 0, cfg.Section), Theme.Colors.Ink)
	pill.BackgroundTransparency = 0.25
	UIKit.corner(pill, 999)
	if not width then
		pill.AutomaticSize = Enum.AutomaticSize.X
		local padding = Instance.new("UIPadding")
		padding.PaddingLeft = UDim.new(0, cfg.Section * 0.8)
		padding.PaddingRight = UDim.new(0, cfg.Section * 0.8)
		padding.Parent = pill
	end
	local label = UIKit.label({
		Name = "Text",
		Text = text,
		TextSize = cfg.SectionSize,
		Size = if width then UDim2.fromScale(1, 1) else UDim2.fromScale(0, 1),
		Parent = pill,
	})
	if not width then
		label.AutomaticSize = Enum.AutomaticSize.X
	end
	return pill
end

----------------------------------------------------------------------------------------------------
-- Toast(text, kind, props) : message court en haut au centre (refus, achat, vente, annonce), pile de 3

export type ToastProps = {
	Icon: string?, -- icône de UI/Icons (défaut : celle de la sorte de message)
	Detail: string?, -- précision sous le message (« Il te manque 1,4K $ »)
	Draw: ((parent: Instance, size: number) -> ())?, -- dessine autre chose à la place de l'icône (un animal)
	IconSize: number?, -- sa taille (défaut : Theme.Toast.Icon.Size)
	Stay: number?, -- durée à l'écran (défaut : Theme.Motion.ToastStay)
}

type LiveToast = { Text: string, Detail: string?, Root: Frame, Close: () -> (), Again: () -> () }

local toastList: Frame? = nil
local liveToasts: { LiveToast } = {} -- du plus ancien au plus récent
local toastSerial = 0

-- Pile des messages ; elle monte quand un menu est ouvert, pour ne pas couvrir son bandeau, et passe sous la popup
-- de déblocage
local unlockHolder: Frame? = nil
local function placeToasts()
	if not toastList then
		return
	end
	local cfg = Theme.Toast
	if UIKit.panelOpen() then
		toastList.Position = UDim2.fromScale(0.5, cfg.MenuY)
	elseif unlockHolder then
		local look = Theme.Unlock
		local below = unlockHolder.AbsoluteSize.Y + look.ToastGap * viewportScale()
		toastList.Position = UDim2.new(0.5, 0, look.Y, below)
	else
		toastList.Position = UDim2.fromScale(0.5, cfg.Y)
	end
end

local function toastContainer(): Frame
	if toastList then
		placeToasts()
		return toastList
	end
	local gui = UIKit.screen("Toasts", 50)
	local list = UIKit.frame(gui, "List", UDim2.fromOffset(Theme.Toast.MaxTextWidth, 400))
	list.AnchorPoint = Vector2.new(0.5, 0)
	UIKit.autoScale(list, Theme.Design.PhoneText)
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, Theme.Toast.Gap)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	toastList = list
	placeToasts()
	return list
end

-- Largeur d'un texte en Fredoka One (attend que la police soit chargée)
local function textWidth(text: string, size: number): number
	local params = Instance.new("GetTextBoundsParams")
	params.Text = text
	params.Font = Theme.Fonts.Button
	params.Size = size
	params.Width = 10_000
	local ok, bounds = pcall(function()
		return TextService:GetTextBoundsAsync(params)
	end)
	return math.ceil(if ok then bounds.X else utf8.len(text) :: number * size * 0.6)
end

-- Le message secoue la tête : non !
local function shakeToast(body: Frame)
	local cfg = Theme.Toast.Shake
	local step = cfg.Seconds / 5
	task.spawn(function()
		for _, side in { -1, 1, -0.6, 0.6, 0 } do
			UIKit.tween(body, step, { Position = UDim2.fromOffset(side * cfg.Pixels, 0) })
			task.wait(step)
		end
	end)
end

local function showToast(text: string, kind: string?, props: ToastProps)
	local cfg = Theme.Toast
	local motion = Theme.Motion
	local look = cfg.Kinds[kind or ""] or cfg.Kinds.info

	-- Mesures d'abord : elles peuvent attendre le chargement de la police
	local size = cfg.TextSize
	local width = textWidth(text, size)
	if width > cfg.MaxTextWidth then
		size = math.max(cfg.MinTextSize, math.floor(size * cfg.MaxTextWidth / width))
		width = textWidth(text, size)
	end
	local detailWidth = if props.Detail then textWidth(props.Detail, cfg.Detail.TextSize) + cfg.Detail.Pad * 2 else 0

	-- Le même message est déjà là : il rebondit et reste plus longtemps, au lieu de s'empiler
	for _, live in liveToasts do
		if live.Text == text then
			if live.Detail == props.Detail then
				live.Again()
				return
			end
			live.Close()
			break
		end
	end

	local list = toastContainer()
	while #liveToasts >= cfg.Max do
		liveToasts[1].Close()
	end

	local plateWidth = cfg.Icon.TextX + width + cfg.Pad
	local height = cfg.Height + cfg.Lip
	if props.Detail then
		height += cfg.Detail.Height - cfg.Detail.Overlap
	end
	toastSerial += 1
	local root = UIKit.frame(list, "Toast", UDim2.fromOffset(plateWidth, height))
	root.LayoutOrder = toastSerial
	local pop = Instance.new("UIScale")
	pop.Scale = 0.6
	pop.Parent = root
	local body = UIKit.frame(root, "Body", UDim2.fromScale(1, 1))
	body.Position = UDim2.fromOffset(0, -cfg.Drop)

	local lip = UIKit.frame(body, "Lip", UDim2.fromOffset(plateWidth, cfg.Height), "#FFFFFF")
	lip.Position = UDim2.fromOffset(0, cfg.Lip)
	local _, lipColor = glossColors(look.Fill)
	lip.BackgroundColor3 = lipColor
	UIKit.corner(lip, Theme.Corner.Panel)
	UIKit.stroke(lip, Theme.Outline, nil, true)
	local plate = UIKit.Plate(body, "Plate", plateWidth, cfg.Height, look.Fill)
	plate.ZIndex = 2

	local label = UIKit.chunkyLabel({
		Name = "Text",
		Text = text,
		TextSize = size,
		Size = UDim2.new(0, width, 1, 0),
		Parent = plate,
	})
	label.Position = UDim2.fromOffset(cfg.Icon.TextX, 0)

	-- L'icône déborde de la plaque ; sa pastille dit « non » ou « c'est fait »
	local iconName = props.Icon or look.Icon
	local iconSize = props.IconSize or cfg.Icon.Size
	local icon = UIKit.frame(body, "Icon", UDim2.fromOffset(iconSize, iconSize))
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromOffset(cfg.Icon.X, cfg.Height * cfg.Icon.Y)
	icon.Rotation = cfg.Icon.Rotation
	icon.ZIndex = 3
	local iconPop = Instance.new("UIScale")
	iconPop.Scale = 0
	iconPop.Parent = icon
	if props.Draw then
		props.Draw(icon, iconSize)
	else
		Icons.build(iconName, iconSize).Parent = icon
	end
	if look.Mark and look.Mark ~= iconName then
		local mark = Icons.build(look.Mark, cfg.Mark.Size)
		mark.AnchorPoint = Vector2.new(0.5, 0.5)
		mark.Position = UDim2.fromScale(cfg.Mark.X, cfg.Mark.Y)
		mark.Rotation = -cfg.Icon.Rotation
		mark.ZIndex = 2
		mark.Parent = icon
	end

	if props.Detail then
		local chip = UIKit.frame(body, "Detail", UDim2.fromOffset(detailWidth, cfg.Detail.Height), Theme.Colors.Ink)
		chip.AnchorPoint = Vector2.new(0.5, 0)
		chip.Position = UDim2.fromOffset(cfg.Icon.TextX + width / 2, cfg.Height + cfg.Lip - cfg.Detail.Overlap)
		chip.ZIndex = 4
		UIKit.corner(chip, 999)
		UIKit.label({
			Name = "Text",
			Text = props.Detail,
			TextSize = cfg.Detail.TextSize,
			Font = Theme.Fonts.Button,
			Color = Theme.Colors.Energy,
			Stroke = 0,
			Parent = chip,
		})
	end

	local closed = false
	local stay = props.Stay or motion.ToastStay
	local expires = os.clock() + stay
	local live: LiveToast
	live = {
		Text = text,
		Detail = props.Detail,
		Root = root,
		Close = function()
			if closed then
				return
			end
			closed = true
			local index = table.find(liveToasts, live)
			if index then
				table.remove(liveToasts, index)
			end
			UIKit.tween(pop, motion.Close, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(motion.Close, function()
				root:Destroy()
			end)
		end,
		Again = function()
			expires = os.clock() + stay
			UIKit.pulse(pop, 1.08)
			if look.Shake then
				shakeToast(body)
			end
		end,
	}
	table.insert(liveToasts, live)

	UIKit.playSound("toast")
	UIKit.tween(pop, motion.ToastIn, { Scale = 1 }, Enum.EasingStyle.Back)
	UIKit.tween(body, motion.ToastIn, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back)
	task.delay(cfg.Icon.PopDelay, function()
		UIKit.tween(iconPop, motion.ToastIn, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	if look.Shake then
		task.delay(motion.ToastIn, shakeToast, body)
	end

	while not closed do
		local left = expires - os.clock()
		if left <= 0 then
			live.Close()
		else
			task.wait(left)
		end
	end
end

-- Tutoriel : seuls les refus s'affichent encore
local quiet = false
function UIKit.setQuiet(on: boolean)
	quiet = on
end

-- `kind` : "error", "success", "info" ou "announce" (Theme.Toast.Kinds)
function UIKit.Toast(text: string, kind: string?, props: ToastProps?)
	if quiet and kind ~= "error" then
		return
	end
	task.spawn(showToast, text, kind, props or {})
end

----------------------------------------------------------------------------------------------------
-- FloatingText : texte qui monte et disparaît (gains « +3 », « +$120 »)

-- Version écran : part de `position` dans `parent`
function UIKit.FloatingText(parent: Instance, text: string, colorHex: string, position: UDim2, textSize: number?)
	local motion = Theme.Motion
	local label =
		UIKit.label({ Text = text, TextSize = textSize or 32, Color = colorHex, Size = UDim2.fromOffset(300, 50) })
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = position
	label.Parent = parent
	local stroke = label:FindFirstChildOfClass("UIStroke")
	local goal = position + UDim2.fromOffset(0, -motion.FloatPixels)
	UIKit.tween(label, motion.FloatSeconds, { Position = goal, TextTransparency = 1 })
	if stroke then
		UIKit.tween(stroke, motion.FloatSeconds, { Transparency = 1 })
	end
	task.delay(motion.FloatSeconds, function()
		label:Destroy()
	end)
end

-- Version monde : au-dessus d'un point de la scène, taille en studs. Les panneaux sont réutilisés.
type WorldText = { Anchor: Attachment, Gui: BillboardGui, Label: TextLabel, Stroke: UIStroke }
local worldPool: { WorldText } = {}

local function newWorldText(): WorldText
	local anchor = Instance.new("Attachment")
	anchor.Name = "FloatingTextAnchor"
	anchor.Parent = workspace.Terrain
	local gui = Instance.new("BillboardGui")
	gui.Name = "FloatingText"
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Adornee = anchor
	gui.Parent = anchor
	local label = UIKit.label({ TextSize = nil, Stroke = 3, Parent = gui })
	return { Anchor = anchor, Gui = gui, Label = label, Stroke = label:FindFirstChildOfClass("UIStroke") :: UIStroke }
end

function UIKit.WorldFloatingText(position: Vector3, text: string, colorHex: string, height: number, rise: number?)
	local motion = Theme.Motion
	local item = table.remove(worldPool) or newWorldText()
	item.Anchor.WorldPosition = position
	item.Gui.Size = UDim2.fromScale(height * 5, height)
	item.Gui.StudsOffsetWorldSpace = Vector3.zero
	item.Gui.Enabled = true
	item.Label.Text = text
	item.Label.TextColor3 = UIKit.hex(colorHex)
	item.Label.TextTransparency = 0
	item.Stroke.Transparency = 0

	local up = Vector3.new(0, rise or height * 1.5, 0)
	UIKit.tween(item.Gui, motion.FloatSeconds, { StudsOffsetWorldSpace = up })
	UIKit.tween(
		item.Label,
		motion.FloatSeconds,
		{ TextTransparency = 1 },
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In
	)
	UIKit.tween(item.Stroke, motion.FloatSeconds, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(motion.FloatSeconds, function()
		item.Gui.Enabled = false
		table.insert(worldPool, item)
	end)
end

----------------------------------------------------------------------------------------------------
-- Panel(title, headerColor) : fenêtre de menu (doc 04 §2). Bandeau rayé, bouton fermer, ouverture
-- en pop + fondu, jeu flouté derrière. Un seul Panel « exclusif » ouvert à la fois.

-- Centre de l'icône (X, Y) depuis le coin de la fenêtre, début du titre. Sur téléphone, le titre est centré :
-- l'icône se pose juste devant lui, à `Gap` ; X et TitleX ne servent pas
export type PanelBadge = { Size: number, X: number, Y: number, Rotation: number, TitleX: number, Gap: number? }

export type PanelProps = {
	Over: boolean?, -- s'ouvre par-dessus le menu ouvert, sans le fermer (chances, cadeaux)
	Name: string,
	Title: string,
	Header: string, -- couleur du bandeau
	-- Icône (UI/Icons) qui déborde à gauche du bandeau ; sans `Badge`, pas sur téléphone ni avec Look.TitleX
	Icon: string,
	Badge: PanelBadge?, -- mesures de cette icône, qui est alors toujours là
	Size: Vector2, -- taille de la fenêtre dans la maquette 1920×1080
	PhoneSize: Vector2?, -- taille sur téléphone (moins haute : l'échelle monte, les boutons grossissent)
	AnchorPoint: Vector2?,
	Position: UDim2?,
	Blur: boolean?, -- flou du jeu derrière (défaut : oui)
	Order: number?,
	Look: { [string]: any }?, -- mesures qui remplacent celles de Theme.Panel (Theme.TallPanel)
	Scale: number?, -- ordinateur : taille de toute la fenêtre par rapport à la maquette (défaut : 1)
}

export type Panel = {
	Gui: ScreenGui,
	Window: Frame,
	Header: Frame,
	Body: Frame,
	Title: TextLabel,
	Size: Vector2, -- taille retenue (Size ou PhoneSize)
	IsOpen: boolean,
	OnOpen: (() -> ())?,
	OnClose: (() -> ())?,
	Open: (self: Panel) -> (),
	Close: (self: Panel) -> (),
	Toggle: (self: Panel) -> (),
}

local openPanel: Panel? = nil
local overPanels: { [Panel]: boolean } = {} -- fenêtres ouvertes par-dessus
local blurEffect: BlurEffect? = nil
local blurSerial = 0

local function setBlur(on: boolean, seconds: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local effect = blurEffect
	if not effect or effect.Parent ~= camera then
		local created = Instance.new("BlurEffect")
		created.Name = "MenuBlur"
		created.Size = 0
		created.Parent = camera
		blurEffect = created
		effect = created
	end
	blurSerial += 1
	local mine = blurSerial
	effect.Enabled = true
	UIKit.tween(effect, seconds, { Size = if on then Theme.Panel.Blur else 0 })
	if not on then
		task.delay(seconds, function()
			if blurSerial == mine then
				effect.Enabled = false
			end
		end)
	end
end

-- Bandeau de titre : dégradé, reflets et tenons des boutons, arrondi en haut seulement, trait encre
-- dessous (aussi utilisé par UnlockPopup)
local function headerBar(parent: Instance, width: number, height: number, colorHex: string, radius: number): Frame
	local colors = glossColors(colorHex)
	local bottom = colors.Keypoints[#colors.Keypoints].Value
	local header = UIKit.frame(parent, "Header", UDim2.new(1, 0, 0, height), "#FFFFFF")
	UIKit.corner(header, radius)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = colors
	gradient.Parent = header
	-- Bas sans arrondi : un carré de la couleur du bas du dégradé
	local square = UIKit.frame(header, "Square", UDim2.new(1, 0, 0, radius), "#FFFFFF")
	square.BackgroundColor3 = bottom
	square.Position = UDim2.new(0, 0, 1, -radius)
	square.ZIndex = 0
	gloss(header, width, height, radius, true)
	local rule = UIKit.frame(header, "Rule", UDim2.new(1, 0, 0, Theme.Outline), Theme.Colors.Ink)
	rule.Position = UDim2.fromScale(0, 1)
	return header
end

-- Bouton fermer : carré rouge à relief, croix blanche dessinée (deux barres arrondies)
local function closeButton(parent: Instance, size: number): Tile
	local tile = UIKit.Tile(size, size, Theme.Colors.Close, Theme.Corner.Button)
	tile.Root.Name = "Close"
	tile.Root.AnchorPoint = Vector2.new(1, 0.5)
	tile.Root.Position = UDim2.new(1, -10, 0.5, 0)
	for index, angle in { 45, -45 } do
		local bar =
			UIKit.frame(tile.Face, `X{index}`, UDim2.fromOffset(size * 0.5, size * 0.13), Theme.Colors.WarmWhite)
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(0.5, 0.5)
		bar.Rotation = angle
		UIKit.corner(bar, 999)
	end
	tile.Root.Parent = parent
	return tile
end

function UIKit.Panel(props: PanelProps): Panel
	local cfg = table.clone(Theme.Panel)
	for key, value in props.Look or {} do
		(cfg :: any)[key] = value
	end
	local motion = Theme.Motion
	local blurred = props.Blur ~= false
	local phone = UIKit.isPhone()
	local size = if phone and props.PhoneSize then props.PhoneSize else props.Size

	local gui = UIKit.screen(props.Name, props.Order or 30)
	gui.Enabled = false

	-- Trois étages : `holder` suit la taille de l'écran, `group` porte le pop, `window` est la fenêtre.
	-- Jamais de CanvasGroup autour d'un texte : il en fait une image, et tout le menu devient flou (doc 04 §2)
	local holder = UIKit.frame(gui, "Holder", UDim2.fromOffset(size.X, size.Y))
	holder.AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5)
	holder.Position = props.Position or UDim2.fromScale(0.5, 0.5)

	-- L'échelle du reste de l'UI, sans jamais sortir de l'écran. Téléphone : jusqu'à `PhoneBoost` fois plus, pour
	-- des boutons assez gros sous le doigt, avec le jeu visible autour
	local fitScale = Instance.new("UIScale")
	fitScale.Name = "ScreenScale"
	fitScale.Parent = holder
	local function fit()
		local camera = workspace.CurrentCamera
		if camera then
			local room = camera.ViewportSize * (if phone then cfg.PhoneFill else cfg.Fill)
			local wanted = viewportScale() * (if phone then cfg.PhoneBoost else 1)
			fitScale.Scale = math.min(room.X / size.X, room.Y / size.Y, wanted)
				* (if phone then 1 else props.Scale or 1)
		end
	end
	fit()
	local watched = workspace.CurrentCamera
	if watched then
		watched:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end

	local group = UIKit.frame(holder, "Group", UDim2.new(1, cfg.Margin * 2, 1, cfg.Margin * 2))
	group.AnchorPoint = Vector2.new(0.5, 0.5)
	group.Position = UDim2.fromScale(0.5, 0.5)
	local pop = Instance.new("UIScale")
	pop.Name = "Pop"
	pop.Parent = group

	-- Ombre portée : un contour presque noir, décalé vers le bas. Pas de fond : la fenêtre est translucide
	local windowSize = UDim2.new(1, -cfg.Margin * 2, 1, -cfg.Margin * 2)
	local shadow = UIKit.frame(group, "Shadow", windowSize)
	shadow.AnchorPoint = Vector2.new(0.5, 0.5)
	shadow.Position = UDim2.new(0.5, 0, 0.5, cfg.Shadow / 2)
	UIKit.corner(shadow, cfg.Radius)
	UIKit.stroke(shadow, cfg.Shadow, Theme.Colors.Shadow, true)

	local window = UIKit.frame(group, "Window", windowSize, "#FFFFFF")
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = UDim2.fromScale(0.5, 0.5)
	window.Active = true -- un clic sur la fenêtre ne traverse pas vers le jeu
	UIKit.corner(window, cfg.Radius)
	UIKit.stroke(window, Theme.Outline, nil, true)
	UIKit.gradient(window, { Theme.Colors.PanelTop, Theme.Colors.PanelBottom })
	window.BackgroundTransparency = Theme.Glass.Panel

	local header = headerBar(window, size.X, cfg.Header, props.Header, cfg.Radius)
	local raised: number? = (cfg :: any).TitleX -- titre en relief, sans l'icône habituelle
	local iconScale: UIScale? = nil
	local iconArt: GuiObject? = nil
	local badge: PanelBadge? = props.Badge or (if phone or raised then nil else cfg.Icon)
	local titleX = if badge then badge.TitleX else raised or 0
	local title = (if raised then UIKit.chunkyLabel else UIKit.label)({
		Name = "Title",
		Text = props.Title,
		Title = raised == nil,
		Font = Theme.Fonts.Shop,
		TextSize = if raised
			then UIKit.fitText(props.Title, cfg.TitleSize, 30, size.X - (titleX + cfg.Close + 30))
			else cfg.TitleSize,
		-- Téléphone : titre centré, le coin haut gauche est sous les boutons de Roblox
		XAlign = if phone then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
		Parent = header,
	})
	if phone then
		title.Size = UDim2.new(1, -(cfg.Close + 16) * 2, 1, 0)
		title.Position = UDim2.fromOffset(cfg.Close + 16, 0)
	else
		title.Size = UDim2.new(1, -(titleX + cfg.Close + 20), 1, 0)
		title.Position = UDim2.fromOffset(titleX, 0)
	end
	if badge then
		local icon = Icons.build(props.Icon, badge.Size)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromOffset(badge.X, badge.Y)
		icon.Rotation = badge.Rotation
		icon.ZIndex = 5
		icon.Parent = window
		local jump = Instance.new("UIScale")
		jump.Name = "Jump"
		jump.Parent = icon
		iconScale, iconArt = jump, icon
		if phone then
			-- L'icône et le titre, centrés ensemble
			local _, titleWidth = UIKit.fitText(props.Title, cfg.TitleSize, cfg.TitleSize, size.X)
			local lead = badge.Size + (badge.Gap or 0)
			title.Position += UDim2.fromOffset(lead / 2, 0)
			icon.Position = UDim2.new(0.5, -(lead + titleWidth) / 2 + badge.Size / 2, 0, badge.Y)
		end
	end
	local close = closeButton(header, cfg.Close)

	local body = UIKit.frame(window, "Body", UDim2.new(1, -32, 1, -(cfg.Header + Theme.Outline + 32)))
	local bodyRest = UDim2.fromOffset(16, cfg.Header + Theme.Outline + 16)
	body.Position = bodyRest

	-- D'où vient la fenêtre : du bord où elle est collée, sinon d'en dessous
	local show = cfg.Show
	local groupRest = group.Position
	local side = (holder.AnchorPoint.X - 0.5) * 2
	local from = groupRest
		+ (if side ~= 0 then UDim2.fromOffset(side * show.Side, 0) else UDim2.fromOffset(0, show.Rise))

	local panel = {
		Gui = gui,
		Window = window,
		Header = header,
		Body = body,
		Title = title,
		Size = size,
		IsOpen = false,
	} :: Panel
	local serial = 0

	function panel:Open()
		if panel.IsOpen then
			return
		end
		if props.Over then
			overPanels[panel] = true
		else
			local other = openPanel
			if other and other ~= panel then
				other:Close()
			end
			openPanel = panel
		end
		panel.IsOpen = true
		serial += 1
		fit()
		gui.Enabled = true
		pop.Scale = cfg.OpenScale
		group.Position = from
		body.Position = bodyRest + UDim2.fromOffset(0, show.Body)
		UIKit.tween(pop, show.Seconds, { Scale = 1 }, Enum.EasingStyle.Back)
		UIKit.tween(group, show.Seconds, { Position = groupRest }, Enum.EasingStyle.Back)
		UIKit.tween(body, show.Seconds * 1.4, { Position = bodyRest })
		if iconScale and iconArt and badge then
			local jump = show.Icon
			iconScale.Scale = jump.Scale
			iconArt.Rotation = badge.Rotation - jump.Turn
			local mine = serial
			task.delay(jump.Wait, function()
				if serial == mine then
					UIKit.tween(iconScale, jump.Seconds, { Scale = 1 }, Enum.EasingStyle.Back)
					UIKit.tween(iconArt, jump.Seconds, { Rotation = badge.Rotation }, Enum.EasingStyle.Back)
				end
			end)
		end
		if blurred then
			setBlur(true, motion.Open)
		end
		UIKit.playSound("ui_open")
		if panel.OnOpen then
			panel.OnOpen()
		end
	end

	function panel:Close()
		if not panel.IsOpen then
			return
		end
		panel.IsOpen = false
		overPanels[panel] = nil
		if openPanel == panel then
			openPanel = nil
			for over in table.clone(overPanels) do
				over:Close() -- elles parlaient de lui
			end
		end
		serial += 1
		local mine = serial
		UIKit.tween(pop, motion.Close, { Scale = cfg.OpenScale }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		UIKit.tween(group, motion.Close, { Position = from }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		if blurred then
			setBlur(false, motion.Close)
		end
		UIKit.playSound("ui_close")
		task.delay(motion.Close, function()
			if serial == mine then
				gui.Enabled = false
			end
		end)
		if panel.OnClose then
			panel.OnClose()
		end
	end

	function panel:Toggle()
		if panel.IsOpen then
			panel:Close()
		else
			panel:Open()
		end
	end

	close.Face.Activated:Connect(function()
		panel:Close()
	end)
	if phone then
		-- Téléphone : toucher à côté de la fenêtre la ferme (la croix est petite sous le doigt)
		local backdrop = Instance.new("TextButton")
		backdrop.Name = "Backdrop"
		backdrop.Text = ""
		backdrop.AutoButtonColor = false
		backdrop.BackgroundTransparency = 1
		backdrop.Size = UDim2.fromScale(1, 1)
		backdrop.ZIndex = 0
		backdrop.Parent = gui
		backdrop.Activated:Connect(function()
			panel:Close()
		end)
	end

	return panel
end

-- Ordinateur et tablette : un clic à côté ferme la fenêtre du dessus. Rien n'est posé sur le jeu : la caméra tourne
-- toujours derrière, et un clic sur un bouton du HUD (`taken`) reste au bouton
local function clickAside(at: Vector2)
	local top: Panel? = next(overPanels) or openPanel
	if not top or top.Gui:FindFirstChild("Backdrop") then
		return
	end
	local corner, size = top.Window.AbsolutePosition, top.Window.AbsoluteSize
	local pad = Theme.Panel.Margin
	if
		at.X < corner.X - pad
		or at.Y < corner.Y - pad
		or at.X > corner.X + size.X + pad
		or at.Y > corner.Y + size.Y + pad
	then
		top:Close()
	end
end

UserInputService.InputBegan:Connect(function(input: InputObject, taken: boolean)
	if not taken and input.UserInputType == Enum.UserInputType.MouseButton1 then
		clickAside(Vector2.new(input.Position.X, input.Position.Y))
	end
end)
UserInputService.TouchTap:Connect(function(touches: { any }, taken: boolean)
	local at = touches[1]
	if not taken and at then
		clickAside(at)
	end
end)

-- Ferme le Panel ouvert, s'il y en a un (cinématique, entraînement…)
function UIKit.closePanels()
	for over in table.clone(overPanels) do
		over:Close()
	end
	local panel = openPanel
	if panel then
		panel:Close()
	end
end

-- Une fenêtre de menu est-elle ouverte ?
function UIKit.panelOpen(): boolean
	return openPanel ~= nil
end

----------------------------------------------------------------------------------------------------
-- RarityTag(rarity) : nom de la rareté en capitales, à sa couleur, contour encre

function UIKit.RarityTag(rarity: string, textSize: number?): TextLabel
	local dark = rarity == "Secret" -- couleur trop sombre pour un texte : blanc (doc 03 §2)
	local label = UIKit.label({
		Name = "Rarity",
		Text = Strings.upper(Strings.get(`Rarity.{rarity}`)),
		TextSize = textSize or 22,
		Color = if dark then Theme.Colors.WarmWhite else Theme.Rarity[rarity] or Theme.Colors.WarmWhite,
		Size = UDim2.new(1, 0, 0, (textSize or 22) + 6),
	})
	UIKit.shine(label, rarity)
	return label
end

----------------------------------------------------------------------------------------------------
-- shine(label, rarity, baseHex?) : pour les raretés de Theme.RarityShine (Exotique…), un reflet blanc traverse
-- le texte en boucle. Le texte passe en blanc et prend sa couleur (celle de la rareté, ses deux couleurs si elle est
-- dans Theme.RarityDuo, ou baseHex) d'un UIGradient, repeint quand la bande claire avance. Rien pour les autres raretés

local SHINE_KEYS = 14 -- teintes le long du mot (un ColorSequence en accepte 20)

function UIKit.shine(label: TextLabel, rarity: string, baseHex: string?)
	local cfg = Theme.RarityShine[rarity]
	local hex = baseHex or Theme.Rarity[rarity]
	if not cfg or not hex then
		return
	end
	local duo = if baseHex then nil else Theme.RarityDuo[rarity]
	local left, right = UIKit.hex(if duo then duo[1] else hex), UIKit.hex(if duo then duo[2] else hex)
	local white = Color3.new(1, 1, 1)
	local gradient = Instance.new("UIGradient")
	gradient.Name = "Shine"
	gradient.Rotation = cfg.Rotation
	gradient.Parent = label
	label.TextColor3 = white

	-- `band` : place du milieu de la bande, en part du mot (0 = bord gauche, 1 = bord droit). Elle part juste avant le
	-- mot et finit juste après ; les couleurs du mot, elles, ne bougent pas
	local half = cfg.Width
	local band = Instance.new("NumberValue")
	band.Name = "Band"
	band.Value = -half
	band.Parent = gradient
	local function colorAt(at: number): Color3
		local away = math.abs(at - band.Value) / half
		return left:Lerp(right, at):Lerp(white, math.clamp((1 - away) / (1 - cfg.Core), 0, 1))
	end

	-- Le dégradé couvre tout le cadre du texte, souvent bien plus large que le mot : les teintes se posent sur la part
	-- du cadre qu'occupe le mot (au milieu)
	local share = 1
	local function paint()
		local edge = (1 - share) / 2
		local keys = {}
		if edge > 0 then
			table.insert(keys, ColorSequenceKeypoint.new(0, colorAt(0)))
		end
		for index = 0, SHINE_KEYS do
			local at = index / SHINE_KEYS
			table.insert(keys, ColorSequenceKeypoint.new(edge + at * share, colorAt(at)))
		end
		if edge > 0 then
			table.insert(keys, ColorSequenceKeypoint.new(1, colorAt(1)))
		end
		gradient.Color = ColorSequence.new(keys)
	end
	local function fit()
		local box = label.AbsoluteSize.X
		share = if box > 0 and label.TextBounds.X > 0 then math.clamp(label.TextBounds.X / box, 0.05, 1) else 1
		if share > 0.99 then
			share = 1
		end
		paint()
	end
	band.Changed:Connect(paint)
	local tween = TweenService:Create(
		band,
		TweenInfo.new(cfg.Seconds, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1, false, cfg.Pause),
		{ Value = 1 + half }
	)
	tween:Play()
	gradient.Destroying:Connect(function()
		tween:Cancel()
	end)
	fit()
	label:GetPropertyChangedSignal("TextBounds"):Connect(fit)
	label:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
end

----------------------------------------------------------------------------------------------------
-- SlotReels(dice) : les dés d'une lame dans une petite machine à sous, celle de la capture en miniature
-- (doc 04 §2). Un rouleau bombé par dé, de la couleur du dé, dans son cadre d'or ; Spin() les fait tourner puis
-- les arrête un par un, de gauche à droite, sur leur meilleure face. L'écran du haut donne la chance, du
-- pire au meilleur tirage ; pendant un tour, il multiplie les faces à mesure qu'elles tombent. Les dés
-- arrivent rangés (Config/Rolls.DiceOrder : les plus forts à droite).

export type SlotReels = {
	Root: Frame,
	Spin: (self: SlotReels, delay: number?) -> (),
}

-- Couleurs et chiffres : Config/Cinematic.Reels, fournis par l'appelant
export type ReelArt = {
	Colors: { [string]: { Fill: string, Low: string, Digit: string } },
	Digits: string, -- image des chiffres : une colonne par chiffre ; nets, filés, très filés
	DigitCell: { number }, -- largeur, hauteur, espace
	Atlas: string,
	Glass: { number }, -- reflet bombé, rectangle dans Atlas
}

type LiveReel = {
	Values: { number },
	Cells: { ImageLabel },
	Position: number,
	Speed: number, -- faces par seconde
	Flash: Frame,
	LandedAt: number?,
	Gradient: UIGradient?, -- arc-en-ciel : les couleurs glissent
	DigitSize: Vector2, -- en part du rouleau
}

type LiveMachine = {
	Root: Frame,
	Reels: { LiveReel },
	Lamps: { Frame },
	Art: ReelArt,
	Started: number?, -- os.clock() du départ ; nil = à l'arrêt
	Landed: number, -- rouleaux arrêtés depuis le départ
	Show: (text: string, pop: boolean) -> (),
	Range: string,
	Steps: { string }, -- la chance après chaque rouleau
	Colorful: boolean, -- a un rouleau arc-en-ciel : jamais tout à fait au repos
}

local machines: { LiveMachine } = {}
local machineLoop: RBXScriptConnection? = nil

-- Position de la bande (en faces) à `elapsed` secondes du départ : vitesse constante, freinage
-- régulier jusqu'à `target`, puis petit dépassement et retour. La bande fait des tours entiers
-- (`faces` par tour) : elle part de la face affichée au repos, sans saut.
local function reelPosition(elapsed: number, stopAfter: number, target: number, faces: number): (number, boolean)
	local cfg = Theme.ShopReels
	local left = stopAfter - elapsed
	if left > 0 then
		local slow = math.min(cfg.SlowSeconds, stopAfter)
		local cruise = stopAfter - slow / 2 -- durée du trajet à vitesse constante
		local turns = math.max(math.floor(cfg.Speed * cruise / faces + 0.5), 1)
		local speed = turns * faces / cruise
		local cellsLeft = if left > slow then speed * (left - slow / 2) else speed * left * left / (2 * slow)
		return target - cellsLeft, false
	end
	local x = math.min(-left / cfg.BounceSeconds, 1)
	return target + cfg.Bounce * math.sin(x * math.pi) * (1 - x), x >= 1
end

-- Les chiffres sont posés sur un cylindre : tassés et rapprochés vers le haut et le bas. La bande descend
local function drawReel(reel: LiveReel, art: ReelArt)
	local cfg = Theme.ShopReels
	local base = math.floor(reel.Position + 0.5)
	local frac = reel.Position - base
	local blur = if reel.Speed > cfg.Blur[2] then 2 elseif reel.Speed > cfg.Blur[1] then 1 else 0
	for index, cell in reel.Cells do
		local offset = index - 2 -- -1 : au-dessus ; 0 : au milieu ; +1 : en dessous
		local angle = (offset + frac) * cfg.Step
		local squash = math.max(math.cos(angle), 0)
		local value = reel.Values[(base - offset) % #reel.Values + 1]
		cell.ImageRectOffset = Vector2.new(
			(value - 1) * (art.DigitCell[1] + art.DigitCell[3]),
			blur * (art.DigitCell[2] + art.DigitCell[3])
		)
		cell.Position = UDim2.fromScale(0.5, 0.5 + math.sin(angle) * cfg.Radius)
		cell.Size = UDim2.fromScale(reel.DigitSize.X, reel.DigitSize.Y * squash)
		cell.Visible = squash > 0.05
	end
end

local function drawLamps(machine: LiveMachine, now: number)
	local cfg = Theme.ShopReels.Lamps
	local off, on = UIKit.hex(cfg.Off), UIKit.hex(cfg.On)
	for index, lamp in machine.Lamps do
		-- Pendant un tour, la lumière court vers les rouleaux ; au repos, les lampes restent à demi allumées
		local light = if machine.Started and now >= machine.Started
			then (if math.floor(now * cfg.Rate) % 3 == index % 3 then 1 else 0.1)
			else 0.45
		lamp.BackgroundColor3 = off:Lerp(on, light)
	end
end

local function stepMachine(machine: LiveMachine, now: number)
	local cfg = Theme.ShopReels
	local started = machine.Started
	if started and now >= started then
		local elapsed = now - started
		local last = 0
		for order, reel in machine.Reels do
			local stopAfter = cfg.RollSeconds + (order - 1) * cfg.Stagger
			last = stopAfter
			local position = reelPosition(elapsed, stopAfter, #reel.Values - 1, #reel.Values)
			local before = reelPosition(elapsed - 1 / 60, stopAfter, #reel.Values - 1, #reel.Values)
			reel.Speed = if elapsed < stopAfter then math.abs(position - before) * 60 else 0
			reel.Position = position
			drawReel(reel, machine.Art)
			if elapsed >= stopAfter and machine.Landed < order then
				machine.Landed = order
				reel.LandedAt = now
				machine.Show(machine.Steps[order] or machine.Range, true)
			end
		end
		if elapsed > last + cfg.Hold then
			machine.Started = nil
			machine.Show(machine.Range, false)
		end
		drawLamps(machine, now)
	end
	for _, reel in machine.Reels do
		if reel.LandedAt then
			local faded = (now - reel.LandedAt) / cfg.Flash
			reel.Flash.BackgroundTransparency = math.min(0.15 + faded * 0.85, 1)
			if faded >= 1 then
				reel.LandedAt = nil
			end
		end
		if reel.Gradient then
			reel.Gradient.Offset = Vector2.new(0, math.sin(now * 1.6) * 0.3)
		end
	end
end

local function runMachines()
	if machineLoop then
		return
	end
	machineLoop = RunService.Heartbeat:Connect(function()
		local now = os.clock()
		for index = #machines, 1, -1 do
			local machine = machines[index]
			if not machine.Root:IsDescendantOf(game) or (machine.Started == nil and not machine.Colorful) then
				table.remove(machines, index)
				continue
			end
			stepMachine(machine, now)
		end
		if #machines == 0 and machineLoop then
			machineLoop:Disconnect()
			machineLoop = nil
		end
	end)
end

-- Une pièce d'une image
local function piece(parent: Instance, name: string, image: string, rect: { number }, order: number): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Image = image
	label.ImageRectOffset = Vector2.new(rect[1], rect[2])
	label.ImageRectSize = Vector2.new(rect[3], rect[4])
	label.ZIndex = order
	label.Parent = parent
	return label
end

-- Un rouleau dans son cadre d'or, arrêté sur sa meilleure face. `reelWidth` en px de la maquette, `grow` : agrandi
-- d'autant. `turns` : il peut pencher (un CanvasGroup rogne encore quand il est tourné, ClipsDescendants non)
local function reelSlot(
	kind: string,
	span: { Min: number, Max: number },
	art: ReelArt,
	reelWidth: number,
	grow: number,
	turns: boolean?
): (Frame, LiveReel)
	local cfg = Theme.ShopReels
	local look = art.Colors[kind] or art.Colors.Normal
	local slot = UIKit.frame(nil, kind, UDim2.fromOffset(reelWidth * grow, cfg.Height * grow))
	local width, height = reelWidth - cfg.Edge * 2, cfg.Height - cfg.Edge * 2
	local drum: GuiObject
	local back: GuiObject -- la bande dorée : le dégradé d'un CanvasGroup teinterait aussi les chiffres
	if turns then
		drum = Instance.new("CanvasGroup")
		drum.Name = "Drum"
		drum.BackgroundTransparency = 1
		drum.Size = UDim2.fromOffset(width * grow, height * grow)
		drum.Parent = slot
		back = UIKit.frame(drum, "Back", UDim2.fromScale(1, 1), "#FFFFFF")
		back.ZIndex = 0
	else
		drum = UIKit.frame(slot, "Drum", UDim2.fromOffset(width * grow, height * grow), "#FFFFFF")
		drum.ClipsDescendants = true
		back = drum
	end
	drum.Position = UDim2.fromOffset(cfg.Edge * grow, cfg.Edge * grow)
	UIKit.corner(drum, 6 * grow)
	local rainbow = kind == "Rainbow"
	local gradient = UIKit.gradient(back, if rainbow then Theme.Mutation.Rainbow else { look.Fill, look.Low })

	local values = {}
	for value = span.Min, span.Max do
		table.insert(values, value)
	end
	local cells = {}
	for index = 1, 3 do
		local cell = piece(drum, "Digit", art.Digits, { 0, 0, art.DigitCell[1], art.DigitCell[2] }, 1)
		cell.AnchorPoint = Vector2.new(0.5, 0.5)
		cell.ImageColor3 = UIKit.hex(look.Digit)
		cells[index] = cell
	end
	piece(drum, "Glass", art.Atlas, art.Glass, 2).Size = UDim2.fromScale(1, 1)
	local flash = UIKit.frame(drum, "Flash", UDim2.fromScale(1, 1), "#FFFFFF")
	flash.BackgroundTransparency = 1
	flash.ZIndex = 3
	piece(slot, "Bezel", cfg.Image, cfg.Bezel, 2).Size = UDim2.fromScale(1, 1)

	local ratio = art.DigitCell[1] / art.DigitCell[2]
	local tall = math.min(cfg.Digit, width * cfg.DigitFill / ratio)
	local reel: LiveReel = {
		Values = values,
		Cells = cells,
		Position = #values - 1,
		Speed = 0,
		Flash = flash,
		Gradient = if rainbow then gradient else nil,
		DigitSize = Vector2.new(tall * ratio / width, tall / height),
	}
	drawReel(reel, art)
	return slot, reel
end

-- Un seul rouleau de la machine, fixe et cerné de noir, en image (pack de départ) ; `height` en pixels. Il peut pencher.
function UIKit.Reel(kind: string, span: { Min: number, Max: number }, art: ReelArt, height: number): Frame
	local cfg = Theme.ShopReels
	local grow = height / cfg.Height
	local slot = reelSlot(kind, span, art, cfg.Width, grow, true)
	UIKit.corner(slot, cfg.SoloRadius * grow)
	UIKit.stroke(slot, Theme.Outline, nil, true)
	return slot
end

-- `faces` : faces possibles par type de dé (Config/Rolls.DiceFaces) ; `range` : texte de l'écran au repos, et
-- `steps` : la chance après chaque rouleau (mis en forme par l'appelant ; `range` peut être en RichText)
function UIKit.SlotReels(
	dice: { string },
	faces: { [string]: { Min: number, Max: number } },
	art: ReelArt,
	range: string,
	steps: { string }
): SlotReels
	local cfg = Theme.ShopReels
	local count = #dice
	local reelWidth = math.min(cfg.Width, math.floor((cfg.RowWidth - (count - 1) * cfg.Gap) / count))
	local row = count * reelWidth + (count - 1) * cfg.Gap
	local root = UIKit.frame(nil, "SlotReels", UDim2.fromOffset(cfg.Size[1], cfg.Size[2]))
	local case = piece(root, "Case", cfg.Image, cfg.Case, 1)
	case.Size = UDim2.fromScale(1, 1)

	local machine = {
		Root = root,
		Reels = {},
		Lamps = {},
		Art = art,
		Landed = 0,
		Range = range,
		Steps = steps,
		Colorful = false,
	} :: LiveMachine

	for order, kind in dice do
		local rainbow = kind == "Rainbow"
		local slot, reel = reelSlot(kind, faces[kind] or faces.Normal, art, reelWidth, 1)
		slot.AnchorPoint = Vector2.new(0, 0.5)
		slot.Position = UDim2.new(0.5, (order - 1) * (reelWidth + cfg.Gap) - row / 2, 0, cfg.Bay.Y)
		slot.ZIndex = 2
		slot.Parent = root
		machine.Colorful = machine.Colorful or rainbow
		machine.Reels[order] = reel
	end

	-- Lampes dans la place qui reste de chaque côté, comptées depuis les rouleaux
	local lamps = cfg.Lamps
	local free = (cfg.Bay.Width - row) / 2
	for index = 1, math.min(lamps.Most, math.floor((free - lamps.Size) / lamps.Gap)) do
		for _, side in { -1, 1 } do
			local lamp = UIKit.frame(root, "Lamp", UDim2.fromOffset(lamps.Size, lamps.Size), lamps.Off)
			lamp.AnchorPoint = Vector2.new(0.5, 0.5)
			lamp.Position = UDim2.new(0.5, side * (row / 2 + index * lamps.Gap - 3), 0, cfg.Bay.Y)
			lamp.ZIndex = 2
			UIKit.corner(lamp, 999)
			table.insert(machine.Lamps, lamp)
		end
	end
	drawLamps(machine, 0)

	-- L'écran : un trèfle, puis la chance
	local screen = cfg.Screen
	local clover = Icons.build("Clover", screen.Icon)
	clover.AnchorPoint = Vector2.new(0.5, 0.5)
	clover.Position = UDim2.new(0.5, -screen.IconX, 0, screen.Y)
	clover.ZIndex = 4
	clover.Parent = root
	local label = UIKit.label({
		Name = "Luck",
		Font = Theme.Fonts.Button,
		TextSize = screen.TextSize,
		Size = UDim2.fromOffset(screen.Width, 32),
		Color = Theme.Colors.Energy,
		Stroke = 2.5,
		Parent = root,
	})
	label.RichText = true
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.new(0.5, screen.X, 0, screen.Y)
	label.ZIndex = 3
	local pop = Instance.new("UIScale")
	pop.Parent = label
	function machine.Show(text: string, pulse: boolean)
		local plain = string.gsub(text, "<[^>]+>", "")
		label.TextSize = UIKit.fitText(plain, screen.TextSize, screen.MinText, screen.Width)
		label.Text = text
		if pulse then
			UIKit.pulse(pop)
		end
	end
	machine.Show(range, false)

	if machine.Colorful then
		table.insert(machines, machine)
		runMachines()
	end

	local slot = { Root = root } :: SlotReels
	-- Fait tourner les rouleaux (après `delay` secondes) ; sans effet s'ils tournent déjà
	function slot:Spin(delay: number?)
		if machine.Started then
			return
		end
		machine.Started = os.clock() + (delay or 0)
		machine.Landed = 0
		if not table.find(machines, machine) then
			table.insert(machines, machine)
		end
		runMachines()
	end
	return slot
end

----------------------------------------------------------------------------------------------------
-- Card(rarity) : carte du Blade Shop. Fond vif à la couleur de la rareté, brillant comme les boutons (reflets
-- obliques, liseré clair, tenons), rayons derrière l'objet, lèvre plus sombre dessous ; nom et rareté en haut. Le contenu se
-- pose sur Face (posé sur la lèvre, `height` moins la lèvre). Survol : grossit et penche un peu.

export type Card = {
	Root: Frame,
	Face: Frame,
	Burst: ImageLabel, -- rayons : centrés sur la carte, à recentrer sur l'objet si besoin
	Scale: UIScale,
	Name: TextLabel,
	Rarity: TextLabel,
	-- Survol : la carte ne penche que si ceci rend vrai (ou est absent). Une carte qui penche ne rogne
	-- plus rien (ClipsDescendants) : jamais avec des rouleaux (SlotReels) dessus
	CanTilt: (() -> boolean)?,
	SetName: (self: Card, text: string) -> (),
	SetSelected: (self: Card, on: boolean) -> (),
	FocusBurst: (self: Card, y: number) -> (),
}

function UIKit.Card(rarity: string, width: number, height: number): Card
	local cfg = Theme.Card
	local motion = Theme.Motion
	local colors = Theme.BladeCard[rarity] or Theme.BladeCard.Common
	local faceHeight = height - cfg.Lip
	local radius = Theme.Corner.Panel

	-- `root` garde sa place dans la liste ; `body` (face et lèvre) grossit et penche au survol
	local root = UIKit.frame(nil, "Card", UDim2.fromOffset(width, height))
	local body = UIKit.frame(root, "Body", UDim2.fromScale(1, 1))
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Parent = body

	local lip = UIKit.frame(body, "Lip", UDim2.new(1, 0, 0, faceHeight), "#FFFFFF")
	lip.Position = UDim2.fromOffset(0, cfg.Lip)
	lip.BackgroundColor3 = UIKit.hex(colors[#colors]):Lerp(UIKit.hex(Theme.Colors.Ink), cfg.LipInk)
	UIKit.corner(lip, radius)
	UIKit.stroke(lip, Theme.Outline, nil, true)

	local face = UIKit.frame(body, "Face", UDim2.new(1, 0, 0, faceHeight), "#FFFFFF")
	-- Pas de `Active` : un cadre actif avale le doigt, et la liste ne défile plus que depuis les boutons
	UIKit.corner(face, radius)
	local stroke = UIKit.stroke(face, Theme.Outline, nil, true)
	UIKit.gradient(face, colors)

	-- Rayons : image carrée rognée à la carte, coins arrondis comme elle (pas de ClipsDescendants,
	-- qui ne rogne plus rien dès que la carte penche)
	local burst = Instance.new("ImageLabel")
	burst.Name = "Burst"
	burst.BackgroundTransparency = 1
	burst.Image = Theme.Images.CardBurst
	burst.ImageTransparency = cfg.BurstTransparency
	burst.ScaleType = Enum.ScaleType.Crop
	burst.Size = UDim2.fromScale(1, 1)
	burst.ZIndex = -1
	burst.Parent = face
	UIKit.corner(burst, radius)
	gloss(face, width, faceHeight, radius)
	local studs = face:FindFirstChild("Studs", true) :: ImageLabel
	studs.ImageTransparency = cfg.Studs

	local name = UIKit.chunkyLabel({
		Name = "Name",
		TextSize = cfg.NameSize,
		Size = UDim2.new(1, -24, 0, cfg.NameSize + 6),
		Parent = face,
	})
	name.Position = UDim2.fromOffset(12, 12)

	local rarityLabel = UIKit.label({
		Name = "Rarity",
		Text = Strings.get(`Rarity.{rarity}`),
		Font = Theme.Fonts.Button,
		TextSize = cfg.RaritySize,
		Size = UDim2.new(1, 0, 0, cfg.RaritySize + 4),
		Stroke = 2.5,
		Parent = face,
	})
	rarityLabel.Position = UDim2.fromOffset(0, 12 + cfg.NameSize + 6)

	local card = {
		Root = root,
		Face = face,
		Burst = burst,
		Scale = scale,
		Name = name,
		Rarity = rarityLabel,
	} :: Card

	function card:SetName(text: string)
		name.TextSize = UIKit.fitText(text, cfg.NameSize, cfg.NameMin, width - 32)
		name.Text = text
	end

	function card:SetSelected(on: boolean)
		stroke.Color = UIKit.hex(if on then Theme.Colors.WarmWhite else Theme.Colors.Ink)
		stroke.Thickness = if on then Theme.Outline + 2 else Theme.Outline
	end

	-- Centre les rayons sur le point (milieu, y) de la face : on montre la partie de l'image qui met
	-- son centre là, aussi grande que possible sans sortir de l'image
	function card:FocusBurst(y: number)
		local texture = Theme.ImageSize.CardBurst
		local half = texture / 2
		local below = faceHeight - y
		local pixel = math.min(half / math.max(y, below), half / (width / 2))
		burst.ScaleType = Enum.ScaleType.Stretch
		burst.ImageRectOffset = Vector2.new(half - width / 2 * pixel, half - y * pixel)
		burst.ImageRectSize = Vector2.new(width * pixel, faceHeight * pixel)
	end

	face.MouseEnter:Connect(function()
		local tilt = if card.CanTilt == nil or card.CanTilt() then cfg.HoverRotation else 0
		UIKit.tween(scale, motion.Hover, { Scale = cfg.HoverScale }, Enum.EasingStyle.Back)
		UIKit.tween(body, motion.Hover, { Rotation = tilt })
	end)
	face.MouseLeave:Connect(function()
		UIKit.tween(scale, motion.Hover, { Scale = 1 })
		UIKit.tween(body, motion.Hover, { Rotation = 0 })
	end)

	return card
end

----------------------------------------------------------------------------------------------------
-- UnlockPopup : « NOUVELLE LAME DISPONIBLE ! » quand un achat devient abordable (doc 04 §2).
-- En haut au milieu de l'écran ; une seule à la fois ; disparaît toute seule.

export type UnlockProps = {
	Title: string,
	Hint: string, -- « TU PEUX ACHETER »
	Name: string,
	Price: string,
	PriceColor: string?, -- vert argent par défaut
	BuyText: string,
	BuyIcon: string?, -- icône du bouton (« Robux »)
	OddsText: string?, -- achat au hasard : bouton des chances, à la place du prix
	OnOdds: (() -> ())?,
	Icon: ((holder: Frame) -> ())?, -- dessine l'objet dans la vignette
	OnBuy: () -> (),
	OnClosed: (() -> ())?,
	Seconds: number?,
}

local unlockGui: ScreenGui? = nil
local closeUnlock: (() -> ())? = nil

-- Une popup de déblocage ou d'offre est-elle à l'écran ?
function UIKit.popupOpen(): boolean
	return closeUnlock ~= nil
end

function UIKit.UnlockPopup(props: UnlockProps): () -> ()
	local cfg = Theme.Unlock
	local motion = Theme.Motion
	local seconds = props.Seconds or cfg.Seconds
	if closeUnlock then
		closeUnlock()
	end
	local gui = unlockGui or UIKit.screen("Unlock", 40)
	unlockGui = gui

	-- En haut au milieu. `holder` suit l'écran, `zoom` agrandit toute la popup, `window` porte le pop
	local holder = UIKit.frame(gui, "Popup", UDim2.fromOffset(cfg.Width * cfg.Zoom, cfg.Height * cfg.Zoom))
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.new(0.5, 0, cfg.Y, -cfg.Drop)
	UIKit.autoScale(holder, cfg.PhoneFactor)
	local zoom = UIKit.frame(holder, "Zoom", UDim2.fromOffset(cfg.Width, cfg.Height))
	local zoomScale = Instance.new("UIScale")
	zoomScale.Scale = cfg.Zoom
	zoomScale.Parent = zoom
	local window = UIKit.frame(zoom, "Window", UDim2.fromScale(1, 1), Theme.Colors.PanelBody)
	window.BackgroundTransparency = Theme.Glass.Float
	window.AnchorPoint = Vector2.new(0.5, 0)
	window.Position = UDim2.fromScale(0.5, 0)
	window.Active = true
	UIKit.corner(window, Theme.Corner.Panel)
	UIKit.stroke(window, 3, nil, true)
	local pop = Instance.new("UIScale")
	pop.Name = "Pop"
	pop.Scale = 0.6
	pop.Parent = window

	local header = headerBar(window, cfg.Width, 44, Theme.Headers.Unlock, Theme.Corner.Panel)
	-- Même police que les titres des menus
	local title = UIKit.chunkyLabel({
		Name = "Title",
		Text = props.Title,
		TextSize = UIKit.fitText(props.Title, cfg.Title, cfg.TitleMin, cfg.Width - 70),
		XAlign = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -60, 1, 0),
		Parent = header,
	})
	title.Position = UDim2.fromOffset(14, 0)
	local close = closeButton(header, 34)

	local icon = UIKit.frame(window, "Icon", UDim2.fromOffset(92, 92), Theme.Colors.Ink)
	icon.Position = UDim2.fromOffset(14, 58)
	icon.BackgroundTransparency = 0.4
	UIKit.corner(icon, Theme.Corner.Button)
	UIKit.stroke(icon, 2, nil, true)
	if props.Icon then
		props.Icon(icon)
	end

	local hint = UIKit.label({
		Name = "Hint",
		Text = props.Hint,
		TextSize = 16,
		XAlign = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -130, 0, 20),
		Parent = window,
	})
	hint.Position = UDim2.fromOffset(120, 56)
	local name = UIKit.label({
		Name = "Name",
		Text = props.Name,
		TextSize = UIKit.fitText(props.Name, 26, 14, cfg.Width - 136),
		Color = Theme.Colors.Energy,
		XAlign = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -130, 0, 32),
		Parent = window,
	})
	name.Position = UDim2.fromOffset(120, 76)
	name.TextTruncate = Enum.TextTruncate.AtEnd
	local price = UIKit.label({
		Name = "Price",
		Text = props.Price,
		TextSize = 26,
		Color = props.PriceColor or Theme.Colors.Cash,
		XAlign = Enum.TextXAlignment.Left,
		Size = UDim2.fromOffset(150, 32),
		Parent = window,
	})
	price.Position = UDim2.fromOffset(120, 112)
	local oddsText, onOdds = props.OddsText, props.OnOdds
	if oddsText and onOdds then
		local odds = UIKit.Button("equipped", oddsText, 96, 34)
		odds.Root.Name = "Odds"
		odds.Root.Position = UDim2.fromOffset(120, 112)
		odds.Root.Parent = window
		odds.Face.Activated:Connect(onOdds)
	end
	local buy = UIKit.Button("buy", props.BuyText, 130, 40, props.BuyIcon)
	buy.Root.Name = "Buy"
	buy.Root.AnchorPoint = Vector2.new(1, 1)
	buy.Root.Position = UDim2.new(1, -14, 1, -16)
	buy.Root.Parent = window

	-- Temps restant : un trait qui se vide en bas de la fenêtre
	local timer = UIKit.frame(window, "Timer", UDim2.new(1, -28, 0, 4), Theme.Colors.Slash)
	timer.Position = UDim2.new(0, 14, 1, -8)
	UIKit.corner(timer, 2)
	UIKit.tween(timer, seconds, { Size = UDim2.fromOffset(0, 4) }, Enum.EasingStyle.Linear)

	UIKit.tween(pop, motion.Open, { Scale = 1 }, Enum.EasingStyle.Back)
	UIKit.tween(holder, motion.Open, { Position = UDim2.fromScale(0.5, cfg.Y) }, Enum.EasingStyle.Back)
	UIKit.playSound("unlock_popup")
	unlockHolder = holder
	placeToasts()

	local closed = false
	local function closePopup()
		if closed then
			return
		end
		closed = true
		if closeUnlock == closePopup then
			closeUnlock = nil
			unlockHolder = nil
			placeToasts()
		end
		UIKit.tween(pop, motion.Close, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(motion.Close, function()
			holder:Destroy()
		end)
		if props.OnClosed then
			props.OnClosed()
		end
	end
	closeUnlock = closePopup

	close.Face.Activated:Connect(closePopup)
	buy.Face.Activated:Connect(function()
		closePopup()
		props.OnBuy()
	end)
	task.delay(seconds, closePopup)
	return closePopup
end

return UIKit
