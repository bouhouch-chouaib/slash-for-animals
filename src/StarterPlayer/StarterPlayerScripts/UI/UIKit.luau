--!strict
-- Composants d'UI du jeu (doc 04 §1, §2). Tout écran passe par ici : jamais d'UI Roblox par défaut.
-- Étape 3 : fondations, Button, ProgressBar, Toast, FloatingText (écran et monde).
-- Panel, Card, DiceRow, UnlockPopup et RarityTag arrivent à l'étape 8.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Theme = require(ReplicatedStorage.Config.Theme)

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
-- Mise à l'échelle : maquette en 1920×1080, bornée (doc 04 §1)

local scales: { UIScale } = {}
local scaleWatched = false

local function viewportScale(): number
	local camera = workspace.CurrentCamera
	local design = Theme.Design
	if not camera then
		return 1
	end
	local size = camera.ViewportSize
	return math.clamp(math.min(size.X / design.Width, size.Y / design.Height), design.MinScale, design.MaxScale)
end

-- Échelle actuelle de l'écran par rapport à la maquette
function UIKit.screenScale(): number
	return viewportScale()
end

local function refreshScales()
	local value = viewportScale()
	for index = #scales, 1, -1 do
		local scale = scales[index]
		if scale.Parent then
			scale.Scale = value
		else
			table.remove(scales, index)
		end
	end
end

-- Ajoute à `parent` un UIScale qui suit la taille de l'écran. À mettre sur chaque groupe d'UI
-- ancré à un bord : il grossit ou rétrécit autour de son point d'ancrage.
function UIKit.autoScale(parent: GuiObject): UIScale
	local scale = Instance.new("UIScale")
	scale.Name = "ScreenScale"
	scale.Scale = viewportScale()
	scale.Parent = parent
	table.insert(scales, scale)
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

export type LabelProps = {
	Name: string?,
	Text: string?,
	TextSize: number?, -- taille fixe ; sinon le texte remplit le cadre (TextScaled)
	Color: string?,
	Title: boolean?, -- police des très gros titres
	Size: UDim2?,
	Stroke: number?, -- épaisseur du contour (défaut : selon la taille) ; 0 = aucun
	XAlign: Enum.TextXAlignment?,
	Parent: Instance?,
}

-- Texte du jeu : police FredokaOne (ou LuckiestGuy), contour encre
function UIKit.label(props: LabelProps): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = props.Name or "Label"
	label.BackgroundTransparency = 1
	label.Size = props.Size or UDim2.fromScale(1, 1)
	label.Font = if props.Title then Theme.Fonts.Title else Theme.Fonts.Body
	label.TextColor3 = UIKit.hex(props.Color or Theme.Colors.WarmWhite)
	label.Text = props.Text or ""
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

-- Petit « pop » : grossit puis revient (gain de stat, palier de série…)
function UIKit.pulse(scale: UIScale, peak: number?)
	scale.Scale = peak or Theme.Motion.PulseScale
	UIKit.tween(scale, Theme.Motion.Pulse, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
end

----------------------------------------------------------------------------------------------------
-- Button(variant, text) : style chunky avec lèvre 3D, survol et enfoncement

export type Button = {
	Root: Frame,
	Face: TextButton,
	Label: TextLabel,
	Scale: UIScale,
	SetText: (self: Button, text: string) -> (),
	SetVariant: (self: Button, variant: string) -> (),
}

function UIKit.Button(variant: string, text: string, width: number?, height: number?): Button
	local cfg = Theme.Button
	local motion = Theme.Motion
	local faceHeight = height or cfg.Height

	local root = UIKit.frame(nil, "Button", UDim2.fromOffset(width or 240, faceHeight + cfg.Lip))
	local scale = Instance.new("UIScale")
	scale.Parent = root

	local lip = UIKit.frame(root, "Lip", UDim2.new(1, 0, 0, faceHeight))
	lip.Position = UDim2.fromOffset(0, cfg.Lip)
	lip.BackgroundTransparency = 0
	UIKit.corner(lip, Theme.Corner.Button)
	UIKit.stroke(lip, 3, nil, true)

	local face = Instance.new("TextButton")
	face.Name = "Face"
	face.Size = UDim2.new(1, 0, 0, faceHeight)
	face.AutoButtonColor = false
	face.Text = ""
	face.BorderSizePixel = 0
	face.BackgroundColor3 = Color3.new(1, 1, 1)
	face.Parent = root
	UIKit.corner(face, Theme.Corner.Button)
	UIKit.stroke(face, 3, nil, true)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Parent = face

	local label = UIKit.label({
		Text = text,
		TextSize = math.floor(faceHeight * cfg.TextSize / cfg.Height),
		Parent = face,
	})

	local button = { Root = root, Face = face, Label = label, Scale = scale } :: Button

	function button:SetText(newText: string)
		label.Text = newText
	end

	function button:SetVariant(newVariant: string)
		local look = Theme.Buttons[newVariant] or Theme.Buttons.primary
		local fill = UIKit.hex(look.Fill)
		lip.BackgroundColor3 = fill:Lerp(Color3.new(0, 0, 0), cfg.LipDarken)
		gradient.Color = ColorSequence.new(
			fill:Lerp(Color3.new(1, 1, 1), cfg.GradientTop),
			fill:Lerp(Color3.new(0, 0, 0), cfg.GradientBottom)
		)
		label.TextColor3 = UIKit.hex(look.Text)
		local stroke = label:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Enabled = look.Text ~= Theme.Colors.Ink -- pas de contour sur un texte encre
		end
	end
	button:SetVariant(variant)

	local function release()
		UIKit.tween(face, motion.Click, { Position = UDim2.fromOffset(0, 0) })
	end
	face.MouseEnter:Connect(function()
		UIKit.tween(scale, motion.Hover, { Scale = motion.HoverScale }, Enum.EasingStyle.Back)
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

	return button
end

----------------------------------------------------------------------------------------------------
-- ProgressBar(width, height, color) : fond encre 60 %, remplissage, texte centré

export type ProgressBar = {
	Root: Frame,
	Set: (self: ProgressBar, value: number, max: number, text: string?) -> (),
}

function UIKit.ProgressBar(width: number, height: number, colorHex: string): ProgressBar
	local root = UIKit.frame(nil, "ProgressBar", UDim2.fromOffset(width, height), Theme.Colors.Ink)
	root.BackgroundTransparency = 0.4
	root.ClipsDescendants = true
	UIKit.corner(root, Theme.Corner.Bar)
	UIKit.stroke(root, 3, nil, true)

	local fill = UIKit.frame(root, "Fill", UDim2.fromScale(0, 1), colorHex)
	UIKit.corner(fill, Theme.Corner.Bar)
	local label = UIKit.label({ Name = "Value", TextSize = math.floor(height * 0.7), Parent = root })
	label.ZIndex = 2

	local bar = { Root = root } :: ProgressBar
	function bar:Set(value: number, max: number, text: string?)
		local ratio = if max > 0 then math.clamp(value / max, 0, 1) else 1
		UIKit.tween(fill, 0.2, { Size = UDim2.fromScale(ratio, 1) })
		if text then
			label.Text = text
		end
	end
	return bar
end

----------------------------------------------------------------------------------------------------
-- Toast(text, color) : bandeau en haut au centre, pile de 3 max

local toastList: Frame? = nil

local function toastContainer(): Frame
	if toastList then
		return toastList
	end
	local gui = UIKit.screen("Toasts", 50)
	local list = UIKit.frame(gui, "List", UDim2.fromOffset(700, 300))
	list.AnchorPoint = Vector2.new(0.5, 0)
	list.Position = UDim2.fromScale(0.5, 0.2)
	UIKit.autoScale(list)
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	toastList = list
	return list
end

local toastSerial = 0

function UIKit.Toast(text: string, colorHex: string?)
	local motion = Theme.Motion
	local list = toastContainer()
	local live = {}
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			table.insert(live, child)
		end
	end
	table.sort(live, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	while #live >= motion.ToastMax do
		(table.remove(live, 1) :: Frame):Destroy()
	end

	toastSerial += 1
	local toast = UIKit.frame(list, "Toast", UDim2.fromOffset(0, 54), Theme.Colors.PanelBody)
	toast.AutomaticSize = Enum.AutomaticSize.X
	toast.LayoutOrder = toastSerial
	UIKit.corner(toast, Theme.Corner.Panel)
	UIKit.stroke(toast, 3, colorHex or Theme.Colors.Ink, true)
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 24)
	padding.PaddingRight = UDim.new(0, 24)
	padding.Parent = toast
	local label = UIKit.label({ Text = text, TextSize = 28, Color = colorHex, Size = UDim2.fromScale(0, 1) })
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Parent = toast

	local scale = Instance.new("UIScale")
	scale.Scale = 0.6
	scale.Parent = toast
	UIKit.tween(scale, motion.ToastIn, { Scale = 1 }, Enum.EasingStyle.Back)
	UIKit.playSound("toast")

	task.delay(motion.ToastStay, function()
		if toast.Parent then
			UIKit.tween(scale, motion.Close, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(motion.Close)
			toast:Destroy()
		end
	end)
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

return UIKit
