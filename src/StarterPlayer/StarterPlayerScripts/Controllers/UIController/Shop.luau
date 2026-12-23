--!strict
-- Boutique Robux (doc 04 §4.2) : sections de Config/Shop dans une liste qui défile. Œuf vedette, pack de départ tant
-- qu'il dure, œufs de mutation, bannière Lucky Slash, game passes, lots d'argent et de Range (montants calculés pour ce joueur), baies
-- de chance.
-- Un achat au hasard a son bouton ODDS ; le bouton GIFT du bandeau offre un pass à un joueur du serveur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Animals = require(ReplicatedStorage.Config.Animals)
local Berries = require(ReplicatedStorage.Config.Berries)
local Products = require(ReplicatedStorage.Config.Products)
local ShopConfig = require(ReplicatedStorage.Config.Shop)
local Theme = require(ReplicatedStorage.Config.Theme)
local Zones = require(ReplicatedStorage.Config.Zones)
local LaneMath = require(ReplicatedStorage.Shared.LaneMath)
local OfferMath = require(ReplicatedStorage.Shared.OfferMath)
local Odds = require(ReplicatedStorage.Shared.Odds)
local ShopMath = require(ReplicatedStorage.Shared.ShopMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local TrainingMath = require(ReplicatedStorage.Shared.TrainingMath)
local DataController = require(script.Parent.Parent.DataController)
local PlotController = require(script.Parent.Parent.PlotController)
local PurchaseController = require(script.Parent.Parent.PurchaseController)
local AnimalRow = require(script.Parent.AnimalRow)
local GiftPanel = require(script.Parent.GiftPanel)
local OddsPanel = require(script.Parent.OddsPanel)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local EggAura = require(UI:WaitForChild("EggAura"))
local FlowBack = require(UI:WaitForChild("FlowBack"))
local UIKit = require(UI:WaitForChild("UIKit"))
local Format = require(UI:WaitForChild("Format"))
local Icons = require(UI:WaitForChild("Icons"))
local Preview = require(UI:WaitForChild("Preview"))

local PANEL = Vector2.new(960, 700)
local PHONE_PANEL = Vector2.new(960, 480)
local INNER = PANEL.X - 32 - 18 -- largeur utile : marges de la fenêtre, puis barre de défilement
local GAP = 14
local PAD = 16 -- marge intérieure des cartes
local BUY_HEIGHT = 60
local BANNER_HEIGHT = 214
local PASS_HEIGHT = 166
local PACK_HEIGHT = 250
local STARTER_HEIGHT = 150
local ODDS_WIDTH = 104
local FOCUS_DELAY = 0.35 -- la fenêtre a fini de s'ouvrir (elle grossit) : les positions sont les vraies

type MutationCard = { Refresh: () -> (), SetRunning: (on: boolean) -> () }

local Shop = {}

local focus: string? = nil -- section à montrer à la prochaine ouverture

-- La prochaine ouverture de la boutique défile jusqu'à cette section (Config/Shop), titre compris
function Shop.focus(sectionId: string)
	focus = sectionId
end

-- Biome le plus loin où sa Range l'emmène : le serveur tire les œufs de mutation dans le même
local function bestZone(): Zones.Zone
	local range = tonumber(DataController:Get("Range")) or 0
	return Zones.List[LaneMath.unlockedIndex(range, Zones.List, Zones.lastPlayableIndex())]
end

-- Texte d'un lot d'argent ou de Range, calculé à l'ouverture ; `nil` pour les autres offres
local function amount(offer: ShopConfig.Offer): string?
	local give = Products.ById[offer.Id].Give
	if give and give.Minutes then
		-- Le même revenu que sur le serveur : traînées et pass compris
		local plot = PlotController:GetOwnPlot()
		local income = if plot then tonumber(plot:GetAttribute("Income")) or 0 else 0
		return "+" .. Format.money(ShopMath.cashPack(income, give.Minutes, give.Least or 0))
	elseif give and give.Share then
		local last = Zones.lastPlayableIndex()
		local range = tonumber(DataController:Get("Range")) or 0
		local zone = TrainingMath.nextZone(range, Zones.List, last) or Zones.List[last]
		return "+" .. Format.number(ShopMath.rangePack(zone.RangeRequired, give.Share))
	end
	return nil
end

-- Bouton d'achat d'une offre, collé au bas de la carte ; `odds` : celui des chances devant lui
local function buyButton(parent: Instance, id: string, x: number, width: number, odds: boolean?): UIKit.Button
	local left = x
	if odds then
		local chances = OddsPanel.button(id, ODDS_WIDTH, BUY_HEIGHT - 8)
		chances.Root.AnchorPoint = Vector2.new(0, 1)
		chances.Root.Position = UDim2.new(0, x, 1, -12)
		chances.Root.Parent = parent
		left += ODDS_WIDTH + 10
	end
	local button = PurchaseController:Button(id, width - (left - x), BUY_HEIGHT)
	button.Root.Name = "Buy"
	button.Root.AnchorPoint = Vector2.new(0, 1)
	button.Root.Position = UDim2.new(0, left, 1, -12)
	button.Root.Parent = parent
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

-- Un animal que l'œuf peut donner : sa vignette à la couleur de sa rareté, son nom, sa chance
local function creature(parent: Instance, id: string, chance: number, width: number): Frame
	local cfg = Theme.Shop.Egg
	local rarity = Animals.ById[id].Rarity
	local tile = UIKit.frame(parent, id, UDim2.fromOffset(width, cfg.Tile), "#FFFFFF")
	UIKit.corner(tile, Theme.Corner.Tile)
	UIKit.stroke(tile, Theme.Outline, nil, true)
	UIKit.gradient(tile, Theme.RarityCard[rarity])
	local spot = UIKit.frame(tile, "Thumb", UDim2.fromOffset(cfg.Thumb, cfg.Thumb))
	spot.AnchorPoint = Vector2.new(0.5, 0)
	spot.Position = UDim2.fromScale(0.5, 0)
	Preview.animalThumb(spot, id, nil, cfg.Thumb)
	local name = Strings.get(`Animal.{id}`)
	local label = text(tile, "Name", name, (UIKit.fitText(name, cfg.NameSize, 14, width - 16)))
	label.AnchorPoint = Vector2.new(0, 1)
	label.Size = UDim2.new(1, -16, 0, cfg.NameSize + 8)
	label.Position = UDim2.new(0, 8, 1, -4)
	label.TextXAlignment = Enum.TextXAlignment.Center
	local percent = text(tile, "Chance", Odds.percent(chance), cfg.ChanceSize, Theme.Colors.Energy)
	percent.Position = UDim2.fromOffset(10, 2)
	percent.Size = UDim2.new(1, -20, 0, cfg.ChanceSize + 8)
	percent.TextXAlignment = Enum.TextXAlignment.Right
	return tile
end

-- Œuf vedette : il remue sur ses rayons, à côté de tout ce qu'il peut donner. Rend l'œuf, à animer.
local function eggCard(parent: Instance, section: ShopConfig.Section): Preview.View?
	local cfg = Theme.Shop.Egg
	local card = UIKit.Plate(parent, "Card", INNER, cfg.Height, section.Color)
	local first = Products.ById[section.Offers[1].Id]
	local egg = Products.Eggs[(first.Give :: Products.Give).Egg :: string]
	local species = egg.Animals or {}

	local rays = Instance.new("ImageLabel")
	rays.Name = "Rays"
	rays.BackgroundTransparency = 1
	rays.Image = Theme.Images.CardBurst
	rays.ImageColor3 = UIKit.hex(cfg.Rays.Color)
	rays.ScaleType = Enum.ScaleType.Crop
	rays.Size = UDim2.fromOffset(cfg.Height, cfg.Height)
	rays.AnchorPoint = Vector2.new(0.5, 0)
	rays.Position = UDim2.fromOffset(cfg.Height / 2, 0)
	rays.Parent = card
	UIKit.corner(rays, Theme.Corner.Panel)
	local fade = Instance.new("UIGradient") -- les rayons s'éteignent vers les vignettes
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, cfg.Rays.Transparency),
		NumberSequenceKeypoint.new(0.5, cfg.Rays.Transparency),
		NumberSequenceKeypoint.new(0.95, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = rays

	local spot = UIKit.frame(card, "Egg", UDim2.fromOffset(cfg.Size, cfg.Size))
	spot.AnchorPoint = Vector2.new(0.5, 0.5)
	spot.Position = UDim2.fromOffset(cfg.Art / 2 + 4, cfg.Height / 2)
	spot.ZIndex = 2
	local view = Preview.egg(spot, egg.Look, cfg.Size)

	local left = cfg.Art
	text(card, "Title", Strings.get(`Shop.{section.Id}`), 46).Position = UDim2.fromOffset(left, 8)
	text(card, "Info", Strings.get(`Shop.{section.Id}Info`), 23).Position = UDim2.fromOffset(left, 62)
	local chances = OddsPanel.button(first.Id, ODDS_WIDTH, 44)
	chances.Root.AnchorPoint = Vector2.new(1, 0)
	chances.Root.Position = UDim2.new(1, -PAD, 0, 12)
	chances.Root.Parent = card

	local count = #species
	local width = math.floor((INNER - left - PAD - GAP * (count - 1)) / count)
	for index, animal in species do
		creature(card, animal.Id, animal.P, width).Position = UDim2.fromOffset(left + (index - 1) * (width + GAP), 100)
	end

	local lots = #section.Offers
	local lotWidth = math.floor((INNER - left - PAD - GAP * (lots - 1)) / lots)
	for index, offer in section.Offers do
		local give = Products.ById[offer.Id].Give
		local title = Strings.get("Shop.Count", { n = give and give.Count or 1 })
		local button = PurchaseController:Button(offer.Id, lotWidth, BUY_HEIGHT, title)
		button:SetVariant("buy")
		button.Root.Name = offer.Id
		button.Root.AnchorPoint = Vector2.new(0, 1)
		button.Root.Position = UDim2.new(0, left + (index - 1) * (lotWidth + GAP), 1, -12)
		button.Root.Parent = card
	end
	return view
end

local function banner(parent: Instance, section: ShopConfig.Section)
	local card = UIKit.Plate(parent, section.Id, INNER, BANNER_HEIGHT, section.Color)
	offerIcon(card, section.Icon, 168, 104, BANNER_HEIGHT / 2)
	local left = 204
	text(card, "Title", Strings.get(`Shop.{section.Id}`), 44).Position = UDim2.fromOffset(left, 10)
	local chances = OddsPanel.button(section.Offers[1].Id, ODDS_WIDTH, 44)
	chances.Root.AnchorPoint = Vector2.new(1, 0)
	chances.Root.Position = UDim2.new(1, -PAD, 0, 10)
	chances.Root.Parent = card
	text(card, "Info", Strings.get(`Shop.{section.Id}Info`), 23).Position = UDim2.fromOffset(left, 62)
	local count = #section.Offers
	local width = math.floor((INNER - left - PAD - GAP * (count - 1)) / count)
	for index, offer in section.Offers do
		local x = left + (index - 1) * (width + GAP)
		local give = Products.ById[offer.Id].Give
		local lot = text(card, offer.Id, Strings.get("Shop.Count", { n = give and give.LuckySlash or 1 }), 28)
		lot.Size = UDim2.fromOffset(width, 34)
		lot.TextXAlignment = Enum.TextXAlignment.Center
		lot.Position = UDim2.fromOffset(x, 96)
		buyButton(card, offer.Id, x, width)
	end
end

local function pass(parent: Instance, section: ShopConfig.Section, offer: ShopConfig.Offer, width: number)
	local card = UIKit.Plate(parent, offer.Id, width, PASS_HEIGHT, offer.Color or section.Color)
	offerIcon(card, offer.Icon or section.Icon, 124, 84, PASS_HEIGHT / 2)
	local left = 164
	text(card, "Title", Strings.get(`Shop.{offer.Id}`), 38).Position = UDim2.fromOffset(left, 8)
	text(card, "Info", Strings.get("Shop.Forever"), 21).Position = UDim2.fromOffset(left, 52)
	local buy = buyButton(card, offer.Id, left, width - left - PAD)
	-- Déjà à lui
	local owned = UIKit.Button("idle", Strings.get("Shop.Owned"), width - left - PAD, BUY_HEIGHT)
	owned.Root.Name = "Owned"
	owned.Root.AnchorPoint = Vector2.new(0, 1)
	owned.Root.Position = UDim2.new(0, left, 1, -12)
	owned.Root.Parent = card
	local function refresh()
		local has = PurchaseController:Owns(offer.Id)
		buy.Root.Visible = not has
		owned.Root.Visible = has
	end
	Players.LocalPlayer:GetAttributeChangedSignal(offer.Id):Connect(refresh)
	refresh()
end

-- Pack de départ : une carte en haut de la liste, avec le temps qui reste. Rend sa mise à jour.
local function starterCard(list: Instance): () -> ()
	local row = UIKit.frame(nil, "Starter", UDim2.fromOffset(INNER, STARTER_HEIGHT + 8))
	local card = UIKit.Plate(row, "Card", INNER, STARTER_HEIGHT, "#FF6A2B")
	offerIcon(card, PurchaseController:Icon("Starter"), 124, 84, STARTER_HEIGHT / 2)
	local left = 164
	text(card, "Title", Strings.get("Product.Starter"), 38).Position = UDim2.fromOffset(left, 8)
	text(card, "Info", Strings.get("Offer.StarterName"), 23).Position = UDim2.fromOffset(left, 52)
	local clock = text(card, "Clock", "", 26, Theme.Colors.Energy)
	clock.Position = UDim2.fromOffset(left, 94)
	local width = 330
	buyButton(card, "Starter", INNER - PAD - width, width, true)
	row.LayoutOrder = 1 -- juste après l'œuf vedette
	row.Visible = false
	row.Parent = list
	return function()
		local seconds =
			OfferMath.starterLeft(DataController:Get("Starter"), os.time(), Products.Moments.Starter.Seconds)
		row.Visible = seconds > 0 and PurchaseController:CanOffer("Starter")
		clock.Text = Strings.get("Offer.Left", { time = Format.duration(seconds) })
	end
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
	buyButton(card, offer.Id, PAD, width - PAD * 2, Products.ById[offer.Id].Odds ~= nil)
	return title
end

-- Baie de chance : son nom, ce qu'elle double, la baie qui flotte sur ses rayons, ODDS, puis x1 et x3
local function berryCard(parent: Instance, section: ShopConfig.Section, offer: ShopConfig.Offer, width: number)
	local cfg = Theme.Shop.Berry
	local card = UIKit.Plate(parent, offer.Id, width, cfg.Height, offer.Color or section.Color)
	local berry = Berries.ById[(Products.ById[offer.Id].Give :: Products.Give).Berry :: string]
	local name = Strings.get(`Berry.{berry.Id}`)
	local title = text(card, "Title", name, (UIKit.fitText(name, cfg.Title, 18, width - PAD * 2)))
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.Position = UDim2.fromOffset(PAD, 8)
	local target = Strings.upper(Strings.get(`{berry.Kind}.{berry.Target}`))
	local effect = Strings.get("Shop.BerryEffect", { name = target })
	local line = text(card, "Effect", effect, (UIKit.fitText(effect, cfg.Effect, 14, width - PAD * 2)))
	line.TextColor3 = UIKit.hex(Theme.Colors.Energy)
	line.TextXAlignment = Enum.TextXAlignment.Center
	line.Position = UDim2.fromOffset(PAD, 8 + cfg.Title + 6)

	local rays = Instance.new("ImageLabel")
	rays.Name = "Rays"
	rays.BackgroundTransparency = 1
	rays.Image = Theme.Images.CardBurst
	rays.ImageTransparency = cfg.Rays
	rays.Size = UDim2.fromOffset(cfg.Art * 1.6, cfg.Art * 1.6)
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromOffset(width / 2, cfg.ArtY)
	rays.Parent = card
	local spot = UIKit.frame(card, "Berry", UDim2.fromOffset(cfg.Art, cfg.Art))
	spot.AnchorPoint = Vector2.new(0.5, 0.5)
	spot.Position = UDim2.fromOffset(width / 2, cfg.ArtY)
	spot.ZIndex = 2
	Preview.berry(spot, berry.Id, cfg.Art)
	local bob = TweenInfo.new(cfg.Bob.Seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(spot, bob, { Position = UDim2.fromOffset(width / 2, cfg.ArtY - cfg.Bob.Pixels) }):Play()

	local chances = OddsPanel.button(offer.Id, width - PAD * 2, cfg.Odds)
	chances.Root.AnchorPoint = Vector2.new(0, 1)
	chances.Root.Position = UDim2.new(0, PAD, 1, -12 - (cfg.Buy + 8) * 2)
	chances.Root.Parent = card
	for index, id in { offer.Id, offer.Also } do
		local give = Products.ById[id].Give :: Products.Give
		local button =
			PurchaseController:Button(id, width - PAD * 2, cfg.Buy, Strings.get("Shop.Count", { n = give.Count or 1 }))
		button:SetVariant("buy")
		button.Root.Name = id
		button.Root.AnchorPoint = Vector2.new(0, 1)
		button.Root.Position = UDim2.new(0, PAD, 1, -12 - (cfg.Buy + 8) * (2 - index))
		button.Root.Parent = card
	end
end

-- Œuf de mutation : il remue dans son aura, à côté des quatre animaux du meilleur biome du joueur qu'il peut donner, déjà
-- dans sa mutation. Rend sa mise à jour (le biome change avec la Range) et de quoi l'animer.
local function mutationCard(
	parent: Instance,
	section: ShopConfig.Section,
	offer: ShopConfig.Offer,
	width: number,
	open: () -> boolean
): MutationCard
	local cfg = Theme.Shop.MutationEgg
	local card = UIKit.Plate(parent, offer.Id, width, cfg.Height, offer.Color or section.Color)
	local eggId = (Products.ById[offer.Id].Give :: Products.Give).Egg :: string
	local egg = Products.Eggs[eggId]
	local look = (cfg.Looks :: any)[eggId]
	FlowBack.attach(card, look.Flow, Theme.Corner.Panel, open)

	local name = Strings.get(`Shop.{offer.Id}`)
	local title = text(card, "Title", name, (UIKit.fitText(name, cfg.Title, 20, width - PAD * 2)))
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.Position = UDim2.fromOffset(PAD, 6)
	local info = text(card, "Info", "", cfg.Info)
	info.TextXAlignment = Enum.TextXAlignment.Center
	info.Position = UDim2.fromOffset(PAD, 6 + cfg.Title + 6)

	local grid = cfg.Tile * 2 + cfg.Gap
	local left = width - PAD - grid
	local spot = UIKit.frame(card, "Egg", UDim2.fromOffset(cfg.Egg, cfg.Egg))
	spot.AnchorPoint = Vector2.new(0.5, 0.5)
	spot.Position = UDim2.fromOffset(left / 2, cfg.Top + grid / 2)
	spot.ZIndex = 2
	local aura = EggAura.attach(spot, look.Aura, 1, 3)
	local view = Preview.egg(spot, egg.Look, cfg.Egg)
	if view then
		view.Frame.ZIndex = 2
	end

	local tiles = UIKit.frame(card, "Animals", UDim2.fromOffset(grid, grid))
	tiles.Position = UDim2.fromOffset(left, cfg.Top)
	tiles.ZIndex = 2
	local shownZone = ""
	local function refresh()
		local zone = bestZone()
		if zone.Id == shownZone then
			return
		end
		shownZone = zone.Id
		local place = Strings.get("Shop.BestBiome", { zone = Strings.get(`Zone.{zone.Id}`) })
		info.Text = place
		info.TextSize = (UIKit.fitText(place, cfg.Info, 14, width - PAD * 2))
		tiles:ClearAllChildren()
		for index, animal in OfferMath.species(egg, Animals.forZone(zone.Id)) do
			local tile = UIKit.frame(tiles, animal.Id, UDim2.fromOffset(cfg.Tile, cfg.Tile), "#FFFFFF")
			tile.Position = UDim2.fromOffset(
				(index - 1) % 2 * (cfg.Tile + cfg.Gap),
				math.floor((index - 1) / 2) * (cfg.Tile + cfg.Gap)
			)
			UIKit.corner(tile, Theme.Corner.Tile)
			UIKit.stroke(tile, Theme.Outline, nil, true)
			UIKit.gradient(tile, Theme.RarityCard[Animals.ById[animal.Id].Rarity])
			local thumb = UIKit.frame(tile, "Thumb", UDim2.fromScale(1, 1))
			Preview.animalThumb(thumb, animal.Id, egg.Mutations[1].Id, cfg.Tile)
			local percent = text(tile, "Chance", Odds.percent(animal.P), cfg.Chance, Theme.Colors.Energy)
			percent.Position = UDim2.fromOffset(6, 0)
			percent.Size = UDim2.new(1, -12, 0, cfg.Chance + 8)
			percent.TextXAlignment = Enum.TextXAlignment.Right
		end
	end

	local chances = OddsPanel.button(offer.Id, cfg.Odds, cfg.Buy - 6)
	chances.Root.AnchorPoint = Vector2.new(0, 1)
	chances.Root.Position = UDim2.new(0, PAD, 1, -12)
	chances.Root.Parent = card
	local buyWidth = math.floor((width - PAD * 2 - cfg.Odds - cfg.Gap * 2) / 2)
	for index, id in { offer.Id, offer.Also :: string } do
		local give = Products.ById[id].Give :: Products.Give
		local count = Strings.get("Shop.Count", { n = give.Count or 1 })
		local button = PurchaseController:Button(id, buyWidth, cfg.Buy, count)
		button:SetVariant("buy")
		button.Root.Name = id
		button.Root.AnchorPoint = Vector2.new(0, 1)
		button.Root.Position = UDim2.new(0, PAD + cfg.Odds + cfg.Gap + (index - 1) * (buyWidth + cfg.Gap), 1, -12)
		button.Root.Parent = card
	end
	return {
		Refresh = refresh,
		SetRunning = function(on: boolean)
			aura:SetRunning(on)
			if view then
				view:SetSpinning(on)
			end
		end,
	}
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

	-- GIFT, dans le bandeau, à gauche de la croix
	local gift = UIKit.Button("buy", Strings.get("Gift.Button"), 150, 46)
	gift.Root.Name = "Gift"
	gift.Root.AnchorPoint = Vector2.new(1, 0.5)
	gift.Root.Position = UDim2.new(1, -(Theme.Panel.Close + 28), 0.5, 0)
	gift.Root.ZIndex = 5
	gift.Root.Parent = panel.Header
	gift.Face.Activated:Connect(GiftPanel.show)

	local refreshStarter = starterCard(list)
	local amounts: { { Label: TextLabel, Offer: ShopConfig.Offer } } = {}
	local eggs: { Preview.View } = {}
	local mutationCards: { MutationCard } = {}
	local order = 0
	local heads: { [string]: GuiObject } = {} -- premier objet de chaque section (son titre)
	local function place(object: GuiObject)
		order += 2 -- des places libres entre deux sections (pack de départ)
		object.LayoutOrder = order
		object.Parent = list
	end

	for _, section in ShopConfig.Sections do
		if section.Kind == "Egg" then
			local row = UIKit.frame(nil, section.Id, UDim2.fromOffset(INNER, Theme.Shop.Egg.Height + 8))
			local egg = eggCard(row, section)
			if egg then
				table.insert(eggs, egg)
			end
			order = -2 -- toujours en premier
			place(row)
		elseif section.Kind == "Banner" then
			local row = UIKit.frame(nil, section.Id, UDim2.fromOffset(INNER, BANNER_HEIGHT + 8))
			banner(row, section)
			place(row)
		else
			local pill = UIKit.SectionPill(Strings.get(`Shop.{section.Id}`))
			heads[section.Id] = pill
			place(pill)
			local height = if section.Kind == "Pass"
				then PASS_HEIGHT
				elseif section.Kind == "Berry" then Theme.Shop.Berry.Height
				elseif section.Kind == "Mutation" then Theme.Shop.MutationEgg.Height
				else PACK_HEIGHT
			local row = UIKit.frame(nil, section.Id, UDim2.fromOffset(INNER, height + 8))
			local width = math.floor((INNER - GAP * (section.Columns - 1)) / section.Columns)
			for index, offer in section.Offers do
				local cell = UIKit.frame(row, offer.Id, UDim2.fromOffset(width, height))
				cell.Position = UDim2.fromOffset((index - 1) * (width + GAP), 0)
				if section.Kind == "Pass" then
					pass(cell, section, offer, width)
				elseif section.Kind == "Berry" then
					berryCard(cell, section, offer, width)
				elseif section.Kind == "Mutation" then
					local made = mutationCard(cell, section, offer, width, function(): boolean
						return panel.IsOpen
					end)
					table.insert(mutationCards, made)
				else
					table.insert(amounts, { Label = pack(cell, section, offer, width), Offer = offer })
				end
			end
			place(row)
		end
	end

	local function refresh()
		refreshStarter()
		for _, card in mutationCards do
			card.Refresh()
		end
		for _, entry in amounts do
			local value = amount(entry.Offer)
			if value then
				entry.Label.Text = value
			end
		end
	end
	local watching = false
	panel.OnOpen = function()
		list.CanvasPosition = Vector2.zero
		local head = if focus then heads[focus] else nil
		focus = nil
		if head then
			task.delay(FOCUS_DELAY, function()
				local top = head.AbsolutePosition.Y - list.AbsolutePosition.Y + list.CanvasPosition.Y
				list.CanvasPosition = Vector2.new(0, math.max(0, top))
			end)
		end
		refresh()
		for _, egg in eggs do
			egg:SetSpinning(true)
		end
		for _, card in mutationCards do
			card.SetRunning(true)
		end
		if watching then
			return
		end
		watching = true
		task.spawn(function()
			while panel.IsOpen do
				task.wait(1)
				refresh() -- revenu, Range et compte à rebours bougent pendant qu'on regarde
			end
			watching = false
			for _, egg in eggs do
				egg:SetSpinning(false)
			end
			for _, card in mutationCards do
				card.SetRunning(false)
			end
		end)
	end

	return { Panel = panel }
end

return Shop
