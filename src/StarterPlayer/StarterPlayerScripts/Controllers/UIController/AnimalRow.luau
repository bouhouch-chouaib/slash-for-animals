--!strict
-- Ligne d'un animal dans une liste (Mes animaux, Vente) : vignette à la couleur de sa rareté,
-- mutation au-dessus du nom, taille et revenu. La place à droite est laissée à l'écran (boutons, prix).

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
local Preview = require(UI:WaitForChild("Preview"))

export type Row = {
	Root: Frame,
	Side: Frame, -- zone libre à droite
	Income: number,
	View: Preview.View?,
}

local HEIGHT = 92
local THUMB = 76
local TEXT_X = THUMB + 20

local AnimalRow = {}

AnimalRow.Height = HEIGHT

function AnimalRow.income(record: Types.AnimalRecord): number
	return PlotMath.animalIncome(record, Animals, Rolls)
end

-- `sideWidth` : largeur réservée à droite pour les boutons ou le prix
function AnimalRow.build(record: Types.AnimalRecord, sideWidth: number): Row
	local animal = Animals.ById[record.Id]
	local rarity = if animal then animal.Rarity else "Common"
	local income = AnimalRow.income(record)

	local root = UIKit.frame(nil, "Animal", UDim2.new(1, -4, 0, HEIGHT), Theme.Colors.Track)
	UIKit.corner(root, Theme.Corner.Panel)
	UIKit.stroke(root, Theme.Outline, nil, true)

	-- Vignette : fond de rareté et rayons, comme les cartes
	local thumb = UIKit.frame(root, "Thumb", UDim2.fromOffset(THUMB, THUMB), "#FFFFFF")
	thumb.Position = UDim2.fromOffset(8, (HEIGHT - THUMB) / 2)
	UIKit.corner(thumb, Theme.Corner.Button)
	UIKit.stroke(thumb, Theme.Outline, nil, true)
	UIKit.gradient(thumb, Theme.RarityCard[rarity] or Theme.RarityCard.Common)
	local burst = Instance.new("ImageLabel")
	burst.Name = "Burst"
	burst.BackgroundTransparency = 1
	burst.Image = Theme.Images.CardBurst
	burst.ImageTransparency = Theme.Card.BurstTransparency
	burst.Size = UDim2.fromScale(1, 1)
	burst.ZIndex = 0
	burst.Parent = thumb
	UIKit.corner(burst, Theme.Corner.Button)
	local view: Preview.View? = nil
	if animal then
		view = Preview.animal(thumb, record.Id, record.Mutation)
	end

	local textWidth = UDim2.new(1, -(TEXT_X + sideWidth + 12), 0, 0)
	local hasMutation = record.Mutation ~= "None"
	if hasMutation then
		local mutation = UIKit.label({
			Name = "Mutation",
			Text = Strings.upper(Strings.get(`Mutation.{record.Mutation}`)),
			TextSize = 17,
			XAlign = Enum.TextXAlignment.Left,
			Size = textWidth + UDim2.fromOffset(0, 20),
			Parent = root,
		})
		mutation.Position = UDim2.fromOffset(TEXT_X, 8)
		local hues = Theme.Mutation[record.Mutation] or Theme.Mutation.None
		if #hues > 1 then
			mutation.TextColor3 = Color3.new(1, 1, 1)
			UIKit.gradient(mutation, hues, if #hues > 2 then 0 else 90)
		else
			mutation.TextColor3 = UIKit.hex(hues[1])
		end
	end

	local name = UIKit.label({
		Name = "Name",
		Text = Strings.get(`Animal.{record.Id}`),
		TextSize = 26,
		XAlign = Enum.TextXAlignment.Left,
		Size = textWidth + UDim2.fromOffset(0, 30),
		Parent = root,
	})
	name.Position = UDim2.fromOffset(TEXT_X, if hasMutation then 27 else 16)
	name.TextTruncate = Enum.TextTruncate.AtEnd

	-- Taille (si elle n'est pas normale) puis revenu : « LARGE ($115/s) »
	local detail = Strings.get("Animals.Income", { n = Format.perSecond(income) })
	local sized = record.Size ~= "Normal"
	if sized then
		detail = `{Strings.get(`Size.{record.Size}`)} {detail}`
	end
	local info = UIKit.label({
		Name = "Info",
		Text = detail,
		TextSize = 19,
		Color = if sized then Theme.Size[record.Size] else Theme.Colors.Cash,
		XAlign = Enum.TextXAlignment.Left,
		Size = textWidth + UDim2.fromOffset(0, 22),
		Parent = root,
	})
	info.Position = UDim2.fromOffset(TEXT_X, if hasMutation then 60 else 50)
	info.TextTruncate = Enum.TextTruncate.AtEnd

	local side = UIKit.frame(root, "Side", UDim2.new(0, sideWidth, 1, -8))
	side.AnchorPoint = Vector2.new(1, 0.5)
	side.Position = UDim2.new(1, -8, 0.5, 0)

	return { Root = root, Side = side, Income = income, View = view }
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
	scroll.ScrollBarThickness = 8
	scroll.ScrollBarImageColor3 = UIKit.hex(Theme.Colors.WarmWhite)
	scroll.ScrollBarImageTransparency = 0.3
	scroll.Parent = parent
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 3)
	padding.PaddingLeft = UDim.new(0, 3)
	padding.PaddingRight = UDim.new(0, 12)
	padding.PaddingBottom = UDim.new(0, 3)
	padding.Parent = scroll
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 10)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center -- pastilles de section centrées
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll
	return scroll
end

return AnimalRow
