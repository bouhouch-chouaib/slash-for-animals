--!strict
-- Ligne d'un animal dans une liste (Mes animaux, Vente ; doc 04 §4.4) : carte sombre à bord blanc, vignette brillante
-- à la couleur de sa rareté, puis nom (couleur de la mutation, sinon de la rareté), taille et revenu. La place à droite est laissée à l'écran (boutons,
-- prix). Mesures : Theme.AnimalRow.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Animals = require(ReplicatedStorage.Config.Animals)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Theme = require(ReplicatedStorage.Config.Theme)
local PlotMath = require(ReplicatedStorage.Shared.PlotMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Types = require(ReplicatedStorage.Shared.Types)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))
local Format = require(UI:WaitForChild("Format"))
local Icons = require(UI:WaitForChild("Icons"))
local Preview = require(UI:WaitForChild("Preview"))

export type Look = {
	Height: number,
	Thumb: number,
	Name: number,
	Size: number,
	Income: number,
	Button: number, -- hauteur de la face d'un bouton
	ButtonText: number,
}
export type Row = {
	Root: Frame,
	Side: Frame, -- zone libre à droite
	Income: number,
	View: Preview.View?,
}

local SCROLL_BAR = 8
local LIST_LEFT, LIST_RIGHT = 3, 16 -- place du contour à gauche, de la barre de défilement à droite

local cfg = Theme.AnimalRow

local AnimalRow = {}

function AnimalRow.income(record: Types.AnimalRecord): number
	return PlotMath.animalIncome(record, Animals, Rolls)
end

-- Texte en Fredoka One (deux lignes pour un nom long), calé à gauche, dont le cadre a juste la largeur du mot : un
-- dégradé le couvre d'un bout à l'autre
local function line(parent: Instance, name: string, text: string, size: number, room: number, order: number): TextLabel
	local shown, fitted, width, lines = UIKit.fitName(text, size, math.min(size, cfg.MinName), room)
	local label = UIKit.chunkyLabel({
		Name = name,
		Text = shown,
		TextSize = fitted,
		XAlign = Enum.TextXAlignment.Left,
		Size = UDim2.fromOffset(width, math.ceil(math.max(size, fitted * lines) * 1.12)),
		Parent = parent,
	})
	label.LayoutOrder = order
	return label
end

-- Colore un texte : une teinte, ou un dégradé sur la couche du dessus
local function tint(label: TextLabel, hues: { string }, rotation: number)
	if #hues == 1 then
		label.TextColor3 = UIKit.hex(hues[1])
		return
	end
	label.TextColor3 = Color3.new(1, 1, 1)
	UIKit.gradient(label:FindFirstChild("Front") :: Instance, hues, rotation)
end

-- Carte sombre à bord blanc cerné d'encre : une ligne d'animal, la valeur du sac
function AnimalRow.card(name: string, height: number): (Frame, Frame)
	local root = UIKit.frame(nil, name, UDim2.new(1, 0, 0, height))
	UIKit.corner(root, cfg.Radius)
	UIKit.stroke(root, 3, nil, true)
	local card = UIKit.frame(root, "Card", UDim2.new(1, -cfg.Edge * 2, 1, -cfg.Edge * 2), "#FFFFFF")
	card.Position = UDim2.fromOffset(cfg.Edge, cfg.Edge)
	UIKit.corner(card, cfg.Radius - cfg.Edge)
	UIKit.gradient(card, cfg.Back)
	card.BackgroundTransparency = Theme.Glass.Card
	UIKit.stroke(card, cfg.Edge, Theme.Colors.WarmWhite, true) -- le bord blanc, sans fond : la carte est translucide
	return root, card
end

-- Vignette : plaque brillante à la couleur de la rareté, étincelles, animal
local function thumbnail(parent: Instance, record: Types.AnimalRecord, rarity: string, size: number): Preview.View?
	local base = Theme.Rarity[rarity] or Theme.Rarity.Common
	local thumb = UIKit.Plate(parent, "Thumb", size, size, base, cfg.Radius - 4)
	thumb.AnchorPoint = Vector2.new(0, 0.5)
	thumb.ClipsDescendants = true
	local paint = thumb:FindFirstChildOfClass("UIGradient")
	local hues = Theme.RarityCard[rarity] or Theme.RarityCard.Common
	if paint then
		paint.Color = ColorSequence.new(UIKit.hex(hues[1]), UIKit.hex(hues[2]))
	end
	for _, spark in cfg.Sparkles do
		local image = Instance.new("ImageLabel")
		image.Name = "Sparkle"
		image.BackgroundTransparency = 1
		image.Image = Theme.Images.Sparkle
		image.AnchorPoint = Vector2.new(0.5, 0.5)
		image.Position = UDim2.fromScale(spark[1], spark[2])
		image.Size = UDim2.fromScale(spark[3], spark[3])
		image.ImageTransparency = spark[4]
		image.Parent = thumb
	end
	if not Animals.ById[record.Id] then
		return nil
	end
	local view = Preview.animalThumb(thumb, record.Id, record.Mutation, size, nil, record.Candy)
	if record.Candy then
		-- Passé dans la machine du pôle Nord
		local cane = Icons.build("Candy", math.floor(size * cfg.Cane))
		cane.Name = "Candy"
		cane.AnchorPoint = Vector2.new(1, 1)
		cane.Position = UDim2.new(1, -3, 1, -3)
		cane.ZIndex = 5
		cane.Parent = thumb
	end
	return view
end

-- `width` : largeur de la liste ; `sideWidth` : largeur réservée à droite pour les boutons ou le prix
function AnimalRow.build(record: Types.AnimalRecord, width: number, sideWidth: number, look: Look): Row
	local animal = Animals.ById[record.Id]
	local rarity = if animal then animal.Rarity else "Common"
	local income = AnimalRow.income(record)

	local root, card = AnimalRow.card("Animal", look.Height)

	local inner = look.Height - cfg.Edge * 2
	local margin = (inner - look.Thumb) / 2
	local view = thumbnail(card, record, rarity, look.Thumb)
	local thumb = card:FindFirstChild("Thumb") :: Frame
	thumb.Position = UDim2.new(0, margin, 0.5, 0)

	local textX = margin + look.Thumb + cfg.Gap
	local room = width - LIST_LEFT - LIST_RIGHT - cfg.Edge * 2 - textX - sideWidth - margin - cfg.Gap
	local texts = UIKit.frame(card, "Texts", UDim2.new(0, room, 1, 0))
	texts.Position = UDim2.fromOffset(textX, 0)
	local column = Instance.new("UIListLayout")
	column.VerticalAlignment = Enum.VerticalAlignment.Center
	column.SortOrder = Enum.SortOrder.LayoutOrder
	column.Parent = texts

	-- Le nom prend la couleur de la mutation ; sans mutation, celle de la rareté
	local name = line(texts, "Name", Strings.get(`Animal.{record.Id}`), look.Name, room, 1)
	local hues = if record.Mutation ~= "None" then Theme.Mutation[record.Mutation] else nil
	if hues then
		tint(name, hues, if #hues > 2 then 0 else 90)
	else
		tint(name, Theme.RarityName[rarity] or Theme.RarityName.Common, 90)
	end
	if record.Size ~= "Normal" then
		local size = line(texts, "Size", Strings.get(`Size.{record.Size}`), look.Size, room, 2)
		size.TextColor3 = UIKit.hex(Theme.Size[record.Size] or Theme.Colors.WarmWhite)
	end
	local gain = line(texts, "Income", Format.perSecond(income), look.Income, room, 3)
	gain.TextColor3 = UIKit.hex(Theme.Colors.Cash)

	local side = UIKit.frame(card, "Side", UDim2.fromOffset(sideWidth, inner - 14))
	side.AnchorPoint = Vector2.new(1, 0.5)
	side.Position = UDim2.new(1, -margin, 0.5, 0)

	return { Root = root, Side = side, Income = income, View = view }
end

-- Titre d'une partie de la liste, calé à gauche : « DANS TA BASE 10/10 », le compte en vert
function AnimalRow.section(text: string, count: string): Frame
	local size = cfg.Section
	local root = UIKit.frame(nil, "Section", UDim2.new(1, 0, 0, size + 12))
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, math.floor(size * 0.45))
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = root
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 8)
	padding.Parent = root
	line(root, "Text", text, size, 600, 1)
	local number = line(root, "Count", count, size, 300, 2)
	number.TextColor3 = UIKit.hex(Theme.Colors.Cash)
	return root
end

-- Bouton d'une ligne : son texte remplit la face, et rétrécit s'il est trop long
function AnimalRow.button(look: Look, variant: string, text: string, width: number, height: number?): UIKit.Button
	local button = UIKit.Button(variant, text, width, height or look.Button, nil, cfg.ButtonRadius)
	button.Label.TextSize = UIKit.fitText(text, look.ButtonText, 16, width - 18)
	return button
end

-- Grand bouton vert du bas d'une fenêtre
function AnimalRow.bigButton(parent: Instance, name: string, text: string, width: number, phone: boolean): UIKit.Button
	local big = cfg.Big
	local button = UIKit.Button("buy", text, width, if phone then big.PhoneHeight else big.Height, nil, big.Radius)
	button.Root.Name = name
	button.Root.AnchorPoint = Vector2.new(0.5, 1)
	button.Root.Position = UDim2.fromScale(0.5, 1)
	button.Root.Parent = parent
	AnimalRow.fitBig(button, text, width, phone)
	return button
end

function AnimalRow.fitBig(button: UIKit.Button, text: string, width: number, phone: boolean)
	local size = if phone then cfg.Big.PhoneText else cfg.Big.TextSize
	button:SetText(text)
	button.Label.TextSize = UIKit.fitText(text, size, 24, width - 40)
end

-- Place prise en bas par ce bouton, avec l'écart au-dessus
function AnimalRow.bigSpace(phone: boolean): number
	return (if phone then cfg.Big.PhoneHeight else cfg.Big.Height) + Theme.Button.Lip + cfg.Big.Gap
end

-- `ask` (« Vendre pour X ? ») et OUI / NON, à la place des boutons de la ligne
function AnimalRow.confirm(
	row: Row,
	look: Look,
	phone: boolean,
	sideWidth: number,
	ask: string,
	onYes: () -> (),
	onNo: () -> ()
)
	local height = if phone then cfg.PhoneConfirm else look.Button
	-- PC : le prix sous la question ; téléphone : sur une seule ligne
	local question = UIKit.label({
		Name = "Question",
		Text = if phone then (string.gsub(ask, "\n", " ")) else ask,
		Font = Theme.Fonts.Button,
		TextSize = if phone then 22 else 23,
		Size = UDim2.new(1, 0, 1, -(height + Theme.Button.Lip + 4)),
		Parent = row.Side,
	})
	question.TextWrapped = true
	local yes = AnimalRow.button(look, "buy", Strings.get("Animals.Yes"), sideWidth / 2 - 4, height)
	yes.Root.Name = "Yes"
	yes.Root.AnchorPoint = Vector2.new(0, 1)
	yes.Root.Position = UDim2.fromScale(0, 1)
	yes.Root.Parent = row.Side
	yes.Face.Activated:Connect(onYes)
	local no = AnimalRow.button(look, "idle", Strings.get("Animals.No"), sideWidth / 2 - 4, height)
	no.Root.Name = "No"
	no.Root.AnchorPoint = Vector2.new(1, 1)
	no.Root.Position = UDim2.fromScale(1, 1)
	no.Root.Parent = row.Side
	no.Face.Activated:Connect(onNo)
end

-- Lignes d'une liste, gardées d'un rafraîchissement à l'autre (les aperçus 3D sont longs à refaire). À chaque fois :
-- Keep(uids à garder), puis Section et Show dans l'ordre ; seul le côté droit d'une ligne est à remplir à nouveau.
export type Rows = {
	Keep: (self: Rows, kept: { [string]: boolean }) -> (),
	Section: (self: Rows, text: string, count: string, order: number) -> (),
	Show: (self: Rows, uid: string, record: Types.AnimalRecord, order: number) -> Row,
}

function AnimalRow.rows(list: ScrollingFrame, width: number, sideWidth: number, look: Look): Rows
	local shown: { [string]: { Row: Row, Key: string } } = {}
	local rows = {} :: Rows

	function rows:Keep(kept: { [string]: boolean })
		for uid, item in shown do
			if not kept[uid] then
				item.Row.Root:Destroy()
				shown[uid] = nil
			end
		end
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") and not shown[child.Name] then
				child:Destroy() -- titres des parties
			end
		end
	end

	function rows:Section(text: string, count: string, order: number)
		local title = AnimalRow.section(text, count)
		title.LayoutOrder = order
		title.Parent = list
	end

	function rows:Show(uid: string, record: Types.AnimalRecord, order: number): Row
		local key = `{record.Id}:{record.Mutation}:{record.Size}:{record.Candy == true}`
		local item = shown[uid]
		if not item or item.Key ~= key then
			if item then
				item.Row.Root:Destroy()
			end
			item = { Row = AnimalRow.build(record, width, sideWidth, look), Key = key }
			item.Row.Root.Name = uid
			shown[uid] = item
		end
		item.Row.Root.LayoutOrder = order
		item.Row.Side:ClearAllChildren()
		item.Row.Root.Parent = list
		return item.Row
	end

	return rows
end

-- Liste vide : une grande icône et une phrase, au milieu de `parent`
function AnimalRow.empty(parent: Instance, icon: string, text: string): Frame
	local empty = UIKit.frame(parent, "Empty", UDim2.new(1, 0, 0, 200))
	empty.AnchorPoint = Vector2.new(0, 0.5)
	empty.Position = UDim2.fromScale(0, 0.5)
	local image = Icons.build(icon, 110)
	image.AnchorPoint = Vector2.new(0.5, 0)
	image.Position = UDim2.fromScale(0.5, 0)
	image.Parent = empty
	local label = UIKit.label({
		Name = "Text",
		Text = text,
		Font = Theme.Fonts.Button,
		TextSize = 26,
		Size = UDim2.new(1, -40, 0, 70),
		Parent = empty,
	})
	label.Position = UDim2.fromOffset(20, 124)
	label.TextWrapped = true
	return empty
end

-- Liste verticale défilante, aux couleurs du jeu
function AnimalRow.list(parent: Instance, size: UDim2): ScrollingFrame
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "List"
	scroll.Size = size
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.ScrollBarThickness = SCROLL_BAR
	scroll.ScrollBarImageColor3 = UIKit.hex(Theme.Colors.WarmWhite)
	scroll.ScrollBarImageTransparency = 0.3
	scroll.Parent = parent
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 3)
	padding.PaddingLeft = UDim.new(0, LIST_LEFT)
	padding.PaddingRight = UDim.new(0, LIST_RIGHT)
	padding.PaddingBottom = UDim.new(0, 3)
	padding.Parent = scroll
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 12)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center -- pastilles de section centrées
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll
	return scroll
end

return AnimalRow
