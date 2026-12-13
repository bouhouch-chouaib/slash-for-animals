--!strict
-- Boutique Robux (doc 04 §4.2) : sections de Config/Shop dans une liste qui défile. Bannière Lucky
-- Slash, game passes, lots d'argent et de Range (montants calculés pour ce joueur), dés en plus.
-- Tant que la vente est fermée (Shop.Open), un achat répond seulement « bientôt ».

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Animals = require(ReplicatedStorage.Config.Animals)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local ShopConfig = require(ReplicatedStorage.Config.Shop)
local Theme = require(ReplicatedStorage.Config.Theme)
local Zones = require(ReplicatedStorage.Config.Zones)
local PlotMath = require(ReplicatedStorage.Shared.PlotMath)
local ShopMath = require(ReplicatedStorage.Shared.ShopMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local TrainingMath = require(ReplicatedStorage.Shared.TrainingMath)
local DataController = require(script.Parent.Parent.DataController)
local AnimalRow = require(script.Parent.AnimalRow)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))
local Format = require(UI:WaitForChild("Format"))
local Icons = require(UI:WaitForChild("Icons"))

local PANEL = Vector2.new(960, 700)
local PHONE_PANEL = Vector2.new(960, 480)
local INNER = PANEL.X - 32 - 18 -- largeur utile : marges de la fenêtre, puis barre de défilement
local GAP = 14
local PAD = 16 -- marge intérieure des cartes
local BUY_HEIGHT = 60
local BANNER_HEIGHT = 214
local PASS_HEIGHT = 166
local PACK_HEIGHT = 250

local Shop = {}

-- Texte d'un lot d'argent ou de Range, calculé à l'ouverture ; `nil` pour les autres offres
local function amount(offer: ShopConfig.Offer): string?
	if offer.Minutes then
		local income = PlotMath.totalIncome(DataController:Get("Animals") or {}, Animals, Rolls)
		return "+" .. Format.money(ShopMath.cashPack(income, offer.Minutes, ShopConfig.CashMinimum))
	elseif offer.Share then
		local last = Zones.lastPlayableIndex()
		local range = tonumber(DataController:Get("Range")) or 0
		local zone = TrainingMath.nextZone(range, Zones.List, last) or Zones.List[last]
		return "+" .. Format.number(ShopMath.rangePack(zone.RangeRequired, offer.Share))
	end
	return nil
end

local function buyButton(parent: Instance, offer: ShopConfig.Offer, width: number): UIKit.Button
	local button = UIKit.Button("buy", tostring(offer.Robux), width, BUY_HEIGHT, "Robux")
	button.Root.Name = "Buy"
	button.Root.AnchorPoint = Vector2.new(0, 1)
	button.Root.Parent = parent
	button.Face.Activated:Connect(function()
		-- Vente fermée : voir Config/Shop avant d'ouvrir
		UIKit.Toast(Strings.get("Shop.Soon"), Theme.Colors.Energy)
	end)
	return button
end

-- Icône d'une offre : centre (x, y) en pixels, teinte éventuelle en dégradé
local function offerIcon(parent: Instance, name: string, size: number, x: number, y: number, tint: { string }?)
	local icon = Icons.build(name, size)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromOffset(x, y)
	icon.Parent = parent
	if tint then
		UIKit.gradient(icon, tint, 35)
	end
end

local function text(parent: Instance, name: string, value: string, size: number, color: string?): TextLabel
	local label = UIKit.chunkyLabel({
		Name = name,
		Text = value,
		TextSize = size,
		Color = color,
		XAlign = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -PAD * 2, 0, size + 8),
		Parent = parent,
	})
	label.ZIndex = 2
	return label
end

-- Autocollant penché (« BEST VALUE! »), à cheval sur le bas de l'icône
local function sticker(parent: Instance, key: string, width: number, y: number)
	local label = text(parent, "Sticker", Strings.get(key), 24, Theme.Colors.Energy)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromOffset(width / 2, y)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.Rotation = -7
	label.ZIndex = 3
end

local function banner(parent: Instance, section: ShopConfig.Section)
	local card = UIKit.Plate(parent, section.Id, INNER, BANNER_HEIGHT, section.Color)
	offerIcon(card, section.Icon, 168, 104, BANNER_HEIGHT / 2)
	local left = 204
	text(card, "Title", Strings.get(`Shop.{section.Id}`), 44).Position = UDim2.fromOffset(left, 10)
	text(card, "Info", Strings.get(`Shop.{section.Id}Info`), 23).Position = UDim2.fromOffset(left, 62)
	local count = #section.Offers
	local width = math.floor((INNER - left - PAD - GAP * (count - 1)) / count)
	for index, offer in section.Offers do
		local x = left + (index - 1) * (width + GAP)
		local lot = text(card, offer.Id, Strings.get("Shop.Count", { n = offer.Count or 1 }), 28)
		lot.Size = UDim2.fromOffset(width, 34)
		lot.TextXAlignment = Enum.TextXAlignment.Center
		lot.Position = UDim2.fromOffset(x, 96)
		buyButton(card, offer, width).Root.Position = UDim2.new(0, x, 1, -12)
	end
end

local function pass(parent: Instance, section: ShopConfig.Section, offer: ShopConfig.Offer, width: number)
	local card = UIKit.Plate(parent, offer.Id, width, PASS_HEIGHT, offer.Color or section.Color)
	offerIcon(card, offer.Icon or section.Icon, 124, 84, PASS_HEIGHT / 2)
	local left = 164
	text(card, "Title", Strings.get(`Shop.{offer.Id}`), 38).Position = UDim2.fromOffset(left, 8)
	text(card, "Info", Strings.get("Shop.Forever"), 21).Position = UDim2.fromOffset(left, 52)
	buyButton(card, offer, width - left - PAD).Root.Position = UDim2.new(0, left, 1, -12)
end

-- Rend le texte du montant, remis à jour à chaque ouverture
local function pack(parent: Instance, section: ShopConfig.Section, offer: ShopConfig.Offer, width: number): TextLabel
	local card = UIKit.Plate(parent, offer.Id, width, PACK_HEIGHT, offer.Color or section.Color)
	local title = text(card, "Title", amount(offer) or Strings.get(`Shop.{offer.Id}`), 32)
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.Position = UDim2.fromOffset(PAD, 8)
	offerIcon(card, offer.Icon or section.Icon, 120 * (offer.IconScale or 1), width / 2, 108, offer.Tint)
	if offer.Tag then
		sticker(card, offer.Tag, width, 150)
	end
	buyButton(card, offer, width - PAD * 2).Root.Position = UDim2.new(0, PAD, 1, -12)
	return title
end

function Shop.build(_ui: any): { Panel: UIKit.Panel }
	local panel = UIKit.Panel({
		Name = "Shop",
		Title = Strings.get("Shop.Title"),
		Icon = "Shop",
		Header = Theme.Headers.Shop,
		Size = PANEL,
		PhoneSize = PHONE_PANEL,
	})
	local list = AnimalRow.list(panel.Body, UDim2.fromScale(1, 1))
	local amounts: { { Label: TextLabel, Offer: ShopConfig.Offer } } = {}
	local order = 0
	local function place(object: GuiObject)
		order += 1
		object.LayoutOrder = order
		object.Parent = list
	end

	for _, section in ShopConfig.Sections do
		if section.Kind == "Banner" then
			local row = UIKit.frame(nil, section.Id, UDim2.fromOffset(INNER, BANNER_HEIGHT + 8))
			banner(row, section)
			place(row)
		else
			place(UIKit.SectionPill(Strings.get(`Shop.{section.Id}`)))
			local height = if section.Kind == "Pass" then PASS_HEIGHT else PACK_HEIGHT
			local row = UIKit.frame(nil, section.Id, UDim2.fromOffset(INNER, height + 8))
			local width = math.floor((INNER - GAP * (section.Columns - 1)) / section.Columns)
			for index, offer in section.Offers do
				local cell = UIKit.frame(row, offer.Id, UDim2.fromOffset(width, height))
				cell.Position = UDim2.fromOffset((index - 1) * (width + GAP), 0)
				if section.Kind == "Pass" then
					pass(cell, section, offer, width)
				else
					table.insert(amounts, { Label = pack(cell, section, offer, width), Offer = offer })
				end
			end
			place(row)
		end
	end

	panel.OnOpen = function()
		list.CanvasPosition = Vector2.zero
		for _, entry in amounts do
			local value = amount(entry.Offer)
			if value then
				entry.Label.Text = value
			end
		end
	end

	return { Panel = panel }
end

return Shop
