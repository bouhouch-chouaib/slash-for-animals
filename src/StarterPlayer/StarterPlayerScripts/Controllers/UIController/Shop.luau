--!strict
-- Boutique Robux (doc 04 §4.2) : sections de Config/Shop dans une liste qui défile. Pack de départ tant qu'il dure, œuf
-- vedette, œufs de mutation, bannière Lucky Slash, game passes, lots d'argent et de Range (montants calculés pour ce joueur), baies
-- de chance.
-- À droite de la fenêtre, une barre d'icônes mène à chaque section (ShopTabs).
-- Un achat au hasard a son bouton ODDS ; le bouton GIFT du bandeau offre un pass à un joueur du serveur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Animals = require(ReplicatedStorage.Config.Animals)
local Berries = require(ReplicatedStorage.Config.Berries)
local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local Products = require(ReplicatedStorage.Config.Products)
local Rolls = require(ReplicatedStorage.Config.Rolls)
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
local ShopFx = require(script.Parent.ShopFx)
local ShopTabs = require(script.Parent.ShopTabs)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local EggAura = require(UI:WaitForChild("EggAura"))
local FlowBack = require(UI:WaitForChild("FlowBack"))
local UIKit = require(UI:WaitForChild("UIKit"))
local Format = require(UI:WaitForChild("Format"))
local Icons = require(UI:WaitForChild("Icons"))
local Preview = require(UI:WaitForChild("Preview"))

-- Ordinateur : la taille de l'Index (23 déc., demande d'Alexandre). Téléphone : elle prend déjà la même place que lui à
-- l'écran (la hauteur la limite) ; plus large, elle ne ferait que rétrécir les boutons
local PANEL = Theme.Index.Full.Size
local PHONE_PANEL = Vector2.new(960, 480)
local MARGINS = 32 + 18 -- marges de la fenêtre, puis barre de défilement
local GAP = 14
local PAD = 16 -- marge intérieure des cartes
local BUY_HEIGHT = 60
local BANNER_HEIGHT = 214
local ODDS_WIDTH = 104
local FOCUS_DELAY = 0.35 -- la fenêtre a fini de s'ouvrir (elle grossit) : les positions sont les vraies

-- Mesures d'une carte vedette : pack de départ et œufs de mutation
local function heroLook()
	return if UIKit.isPhone() then Theme.Shop.MutationEgg.Phone else Theme.Shop.MutationEgg.Full
end

-- Rouleau de la machine à sous (UIKit.Reel), aux couleurs et aux chiffres de la capture
local REEL_ART: UIKit.ReelArt = {
	Colors = Cinematic.Reels.Colors,
	Digits = Cinematic.Reels.Digits,
	DigitCell = Cinematic.Reels.DigitCell,
	Atlas = Cinematic.Reels.Atlas,
	Glass = Cinematic.Reels.Pieces.Glass,
}

type LiveCard = { Refresh: () -> (), SetRunning: (on: boolean) -> () }

local Shop = {}

local inner = PANEL.X - MARGINS -- largeur utile, recalculée par Shop.build pour le téléphone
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

-- Ce que donne un lot d'argent ou de Range à ce joueur, en ce moment
local function amount(offer: ShopConfig.Offer): number
	local give = Products.ById[offer.Id].Give :: Products.Give
	if give.Minutes then
		-- Le même revenu que sur le serveur : traînées et pass compris
		local plot = PlotController:GetOwnPlot()
		local income = if plot then tonumber(plot:GetAttribute("Income")) or 0 else 0
		return ShopMath.cashPack(income, give.Minutes, give.Least or 0)
	end
	local last = Zones.lastPlayableIndex()
	local range = tonumber(DataController:Get("Range")) or 0
	local zone = TrainingMath.nextZone(range, Zones.List, last) or Zones.List[last]
	return ShopMath.rangePack(zone.RangeRequired, give.Share or 0)
end

local function amountText(offer: ShopConfig.Offer): string
	local give = Products.ById[offer.Id].Give :: Products.Give
	local value = amount(offer)
	return "+" .. if give.Minutes then Format.money(value) else Format.number(value)
end

-- « +X% » d'un lot ; nil : pas mieux que le premier, rien à montrer
local function bonusText(percent: number): string?
	return if percent > 0 then Strings.get("Shop.Bonus", { n = percent }) else nil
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
local function offerIcon(
	parent: Instance,
	name: string,
	size: number,
	x: number,
	y: number,
	tint: { string }?
): GuiObject
	local icon = Icons.build(name, size)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromOffset(x, y)
	icon.Parent = parent
	if tint then
		UIKit.gradient(icon, tint, 35)
	end
	return icon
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

-- Un animal que l'œuf peut donner : sa vignette à la couleur de sa rareté, son nom, sa chance. `hidden` : pas encore
-- attrapé, en silhouette « ??? » comme dans l'Index
local function creature(
	parent: Instance,
	id: string,
	chance: number,
	width: number,
	cfg: { Tile: number, Thumb: number, NameSize: number, ChanceSize: number },
	mutation: string?,
	hidden: boolean?
): Frame
	local rarity = Animals.ById[id].Rarity
	local tile = UIKit.frame(parent, id, UDim2.fromOffset(width, cfg.Tile), "#FFFFFF")
	UIKit.corner(tile, Theme.Corner.Tile)
	UIKit.stroke(tile, Theme.Outline, nil, true)
	UIKit.gradient(tile, Theme.RarityCard[rarity])
	ShopFx.rays(tile, width, cfg.Tile, width / 2, cfg.Thumb / 2)
	local spot = UIKit.frame(tile, "Thumb", UDim2.fromOffset(cfg.Thumb, cfg.Thumb))
	spot.AnchorPoint = Vector2.new(0.5, 0)
	spot.Position = UDim2.fromScale(0.5, 0)
	spot.ZIndex = 2
	Preview.animalThumb(spot, id, if hidden then nil else mutation, cfg.Thumb, hidden)
	local name = Strings.get(if hidden then "Index.Unknown" else `Animal.{id}`)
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
	local card = UIKit.Plate(parent, "Card", inner, cfg.Height, section.Color)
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
	local width = math.floor((inner - left - PAD - GAP * (count - 1)) / count)
	for index, animal in species do
		creature(card, animal.Id, animal.P, width, cfg).Position =
			UDim2.fromOffset(left + (index - 1) * (width + GAP), 100)
	end

	local lots = #section.Offers
	local lotWidth = math.floor((inner - left - PAD - GAP * (lots - 1)) / lots)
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

-- Lucky Slash : le trèfle sur ses rayons, puis un lot par colonne avec son « +X% ». Rend la mise à jour des badges.
local function banner(parent: Instance, section: ShopConfig.Section, stage: ShopFx.Stage): LiveCard
	local card = UIKit.Plate(parent, section.Id, inner, BANNER_HEIGHT, section.Color)
	local left = 204
	ShopFx.rays(card, left, BANNER_HEIGHT, left / 2, BANNER_HEIGHT / 2, Theme.Corner.Panel, true)
	stage:Sheen(card)
	local icon = offerIcon(card, section.Icon, 168, 104, BANNER_HEIGHT / 2)
	icon.ZIndex = 2
	stage:Jolt(icon, Theme.Shop.Jolt)
	text(card, "Title", Strings.get(`Shop.{section.Id}`), 44).Position = UDim2.fromOffset(left, 10)
	local chances = OddsPanel.button(section.Offers[1].Id, ODDS_WIDTH, 44)
	chances.Root.AnchorPoint = Vector2.new(1, 0)
	chances.Root.Position = UDim2.new(1, -PAD, 0, 10)
	chances.Root.Parent = card
	text(card, "Info", Strings.get(`Shop.{section.Id}Info`), 23).Position = UDim2.fromOffset(left, 62)
	local count = #section.Offers
	local width = math.floor((inner - left - PAD - GAP * (count - 1)) / count)
	local counts: { TextLabel } = {}
	local badges: { ShopFx.Badge } = {}
	for index, offer in section.Offers do
		local x = left + (index - 1) * (width + GAP)
		local give = Products.ById[offer.Id].Give
		local lot = text(card, offer.Id, Strings.get("Shop.Count", { n = give and give.LuckySlash or 1 }), 28)
		lot.Size = UDim2.fromOffset(width, 34)
		lot.TextXAlignment = Enum.TextXAlignment.Center
		lot.Position = UDim2.fromOffset(x, 96)
		buyButton(card, offer.Id, x, width)
		counts[index] = lot
		badges[index] = stage:Badge(card, x + width * 0.66, 113, 19, width * 0.62)
	end
	return {
		Refresh = function()
			local lots = {}
			for index, offer in section.Offers do
				local give = Products.ById[offer.Id].Give :: Products.Give
				lots[index] = { Amount = give.LuckySlash or 1, Price = PurchaseController:Price(offer.Id) }
			end
			for index, percent in ShopMath.lotBonuses(lots) do
				local bonus = bonusText(percent)
				badges[index].Set(bonus)
				-- La quantité laisse la place au badge
				counts[index].Size = UDim2.fromOffset(if bonus then width * 0.34 else width, 34)
			end
		end,
		SetRunning = function() end,
	}
end

-- Pass à vie : fond qui coule, grosse icône dans ses rayons et ses étincelles, « POUR TOUJOURS » en badge
local function pass(
	parent: Instance,
	section: ShopConfig.Section,
	offer: ShopConfig.Offer,
	width: number,
	stage: ShopFx.Stage,
	open: () -> boolean
): LiveCard
	local cfg = if UIKit.isPhone() then Theme.Shop.Pass.Phone else Theme.Shop.Pass.Full
	local look = (Theme.Shop.Pass.Looks :: any)[offer.Id]
	local card = UIKit.Plate(parent, offer.Id, width, cfg.Height, offer.Color or section.Color)
	FlowBack.attach(card, look.Flow, Theme.Corner.Panel, open)
	local left = cfg.Art
	ShopFx.rays(card, left, cfg.Height, left / 2, cfg.Height / 2, Theme.Corner.Panel, true)
	stage:Sheen(card)
	local spot = UIKit.frame(card, "Art", UDim2.fromOffset(cfg.Icon, cfg.Icon))
	spot.AnchorPoint = Vector2.new(0.5, 0.5)
	spot.Position = UDim2.fromOffset(left / 2, cfg.Height / 2)
	spot.ZIndex = 2
	local aura = EggAura.attach(spot, look.Aura, 1, 3)
	local icon = offerIcon(spot, offer.Icon or section.Icon, cfg.Icon, cfg.Icon / 2, cfg.Icon / 2)
	icon.ZIndex = 2
	stage:Jolt(icon, Theme.Shop.Jolt)

	local room = width - left - PAD
	local name = Strings.get(`Shop.{offer.Id}`)
	local title = text(card, "Title", name, (UIKit.fitText(name, cfg.Title, 24, room)))
	title.Size = UDim2.fromOffset(room, cfg.Title + 8)
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.Position = UDim2.fromOffset(left, 14)
	stage:Badge(card, left + room / 2, cfg.ForeverY, cfg.Forever, room).Set(Strings.get("Shop.Forever"))
	local buy = PurchaseController:Button(offer.Id, room, cfg.Buy)
	buy.Root.Name = "Buy"
	-- Déjà à lui
	local owned = UIKit.Button("idle", Strings.get("Shop.Owned"), room, cfg.Buy)
	owned.Root.Name = "Owned"
	for _, button in { buy, owned } do
		button.Root.AnchorPoint = Vector2.new(0, 1)
		button.Root.Position = UDim2.new(0, left, 1, -14)
		button.Root.Parent = card
	end
	local function refresh()
		local has = PurchaseController:Owns(offer.Id)
		buy.Root.Visible = not has
		owned.Root.Visible = has
	end
	Players.LocalPlayer:GetAttributeChangedSignal(offer.Id):Connect(refresh)
	return {
		Refresh = refresh,
		SetRunning = function(on: boolean)
			aura:SetRunning(on)
		end,
	}
end

-- Pack de départ, tout en haut tant qu'il dure : le coffre sur ses rayons, chaque récompense en image et en texte, et le
-- temps qui reste. Le coffre et les images vibrent par à-coups, chacun son tour.
local function starterCard(list: Instance, stage: ShopFx.Stage): (LiveCard, GuiObject)
	local cfg, look = heroLook(), Theme.Shop.Starter
	local row = UIKit.frame(nil, "Starter", UDim2.fromOffset(inner, cfg.Height + 8))
	local card = UIKit.Plate(row, "Card", inner, cfg.Height, look.Color)
	local product = Products.ById.Starter
	local give = product.Give :: Products.Give
	local function picture(parent: Instance, icon: GuiObject, x: number, y: number)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromOffset(x, y)
		icon.ZIndex = 2
		icon.Parent = parent
		stage:Jolt(icon, look.Shake)
	end

	local left = cfg.Art
	local chest = UIKit.frame(card, "Chest", UDim2.fromOffset(left, cfg.Height))
	ShopFx.rays(chest, left, cfg.Height, left / 2, cfg.Height / 2, Theme.Corner.Panel, true)
	picture(chest, Icons.build(PurchaseController:Icon("Starter"), cfg.Egg * look.Chest), left / 2, cfg.Height / 2)

	local room = inner - left - PAD
	local name = Strings.get("Product.Starter")
	local title = text(card, "Title", name, (UIKit.fitText(name, cfg.Title, 24, room - ODDS_WIDTH - GAP)))
	title.Position = UDim2.fromOffset(left, 8)
	local clock = text(card, "Clock", "", cfg.Info, Theme.Colors.Energy)
	clock.Position = UDim2.fromOffset(left, cfg.InfoY)
	local chances = OddsPanel.button("Starter", ODDS_WIDTH, 44)
	chances.Root.AnchorPoint = Vector2.new(1, 0)
	chances.Root.Position = UDim2.new(1, -PAD, 0, 12)
	chances.Root.Parent = card

	-- Dans le coin de chaque récompense : combien, ou combien de temps
	local amounts = {
		LuckySlash = Strings.get("Shop.Count", { n = give.LuckySlash or 1 }),
		Dice = Strings.get("Shop.Forever"),
		Boost = Strings.get("Shop.Minutes", { n = math.floor((give.Boost or 0) / 60) }),
	}
	local width = math.floor((room - GAP * (#look.Rewards - 1)) / #look.Rewards)
	for index, reward in look.Rewards do
		local tile = UIKit.frame(card, reward.Id, UDim2.fromOffset(width, cfg.Tile), "#FFFFFF")
		tile.Position = UDim2.fromOffset(left + (index - 1) * (width + GAP), cfg.Top)
		tile.ZIndex = 2
		UIKit.corner(tile, Theme.Corner.Tile)
		UIKit.stroke(tile, Theme.Outline, nil, true)
		UIKit.gradient(tile, reward.Colors)
		local middle = (cfg.Tile - cfg.NameSize) / 2
		ShopFx.rays(tile, width, cfg.Tile, width / 2, middle)
		local size = cfg.Tile * look.Icon
		local art = if reward.Reel
			then UIKit.Reel(reward.Reel, Rolls.DiceFaces[reward.Reel], REEL_ART, size)
			else Icons.build(reward.Icon, size)
		picture(tile, art, width / 2, middle)
		local what = Strings.get(`Shop.Starter.{reward.Id}`)
		local label = text(tile, "Name", what, (UIKit.fitText(what, cfg.NameSize + 3, 14, width - 16)))
		label.AnchorPoint = Vector2.new(0, 1)
		label.Size = UDim2.new(1, -16, 0, cfg.NameSize + 11)
		label.Position = UDim2.new(0, 8, 1, -4)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.ZIndex = 3
		local count = text(tile, "Amount", amounts[reward.Id], cfg.NameSize, Theme.Colors.Energy)
		count.Position = UDim2.fromOffset(10, 2)
		count.Size = UDim2.new(1, -20, 0, cfg.NameSize + 8)
		count.TextXAlignment = Enum.TextXAlignment.Right
		count.ZIndex = 3
	end

	local buy = PurchaseController:Button("Starter", room, cfg.Buy)
	buy.Root.Name = "Buy"
	buy.Root.AnchorPoint = Vector2.new(0, 1)
	buy.Root.Position = UDim2.new(0, left, 1, -12)
	buy.Root.Parent = card
	row.LayoutOrder = -1 -- avant l'œuf vedette
	row.Visible = false
	row.Parent = list

	return {
		Refresh = function()
			local seconds =
				OfferMath.starterLeft(DataController:Get("Starter"), os.time(), Products.Moments.Starter.Seconds)
			row.Visible = seconds > 0 and PurchaseController:CanOffer("Starter")
			clock.Text = Strings.get("Offer.Left", { time = Format.duration(seconds) })
		end,
		SetRunning = function() end, -- ses images vibrent avec le reste (ShopFx)
	},
		row
end

-- Lots d'argent ou de Range, du plus petit au plus gros. Rend la mise à jour : montants pour ce joueur, « +X% » de chacun
-- par Robux comparé au premier lot, et TOP OFFRE sur celui qui donne vraiment le plus.
local function packs(row: Instance, section: ShopConfig.Section, width: number, stage: ShopFx.Stage): { LiveCard }
	local cfg = Theme.Shop.Pack
	local cards = {}
	local live: { LiveCard } = {}
	for index, offer in section.Offers do
		local card = UIKit.Plate(row, offer.Id, width, cfg.Height, offer.Color or section.Color)
		card.Position = UDim2.fromOffset((index - 1) * (width + GAP), 0)
		ShopFx.rays(card, width, cfg.Height, width / 2, cfg.IconY, Theme.Corner.Panel)
		stage:Sheen(card)
		local title = text(card, "Title", "", cfg.Title)
		title.TextXAlignment = Enum.TextXAlignment.Center
		title.Position = UDim2.fromOffset(PAD, 8)
		local size = cfg.Icon * (offer.IconScale or 1)
		local spot = UIKit.frame(card, "Art", UDim2.fromOffset(size, size))
		spot.AnchorPoint = Vector2.new(0.5, 0.5)
		spot.Position = UDim2.fromOffset(width / 2, cfg.IconY)
		spot.ZIndex = 2
		local icon = offerIcon(spot, offer.Icon or section.Icon, size, size / 2, size / 2, offer.Tint)
		icon.ZIndex = 2
		stage:Jolt(icon, Theme.Shop.Jolt)
		if index == #section.Offers then -- le plus gros lot scintille
			local aura = EggAura.attach(spot, cfg.Aura, 1, 3)
			table.insert(live, {
				Refresh = function() end,
				SetRunning = function(on: boolean)
					aura:SetRunning(on)
				end,
			})
		end
		buyButton(card, offer.Id, PAD, width - PAD * 2, Products.ById[offer.Id].Odds ~= nil)
		table.insert(cards, {
			Offer = offer,
			Title = title,
			Bonus = stage:Badge(card, width / 2, cfg.BonusY, cfg.Bonus, width - PAD * 2),
			Best = stage:Badge(card, width * cfg.BestX, cfg.BestY, cfg.Best, width * 0.6, true),
		})
	end
	table.insert(live, {
		Refresh = function()
			local lots = {}
			for index, card in cards do
				lots[index] = { Amount = amount(card.Offer), Price = PurchaseController:Price(card.Offer.Id) }
			end
			local bonuses, best = ShopMath.lotBonuses(lots)
			for index, card in cards do
				local value = amountText(card.Offer)
				card.Title.TextSize = (UIKit.fitText(value, cfg.Title, 18, width - PAD * 2))
				card.Title.Text = value
				card.Bonus.Set(bonusText(bonuses[index]))
				card.Best.Set(if index == best then Strings.get("Shop.BestValue") else nil)
			end
		end,
		SetRunning = function() end,
	})
	return live
end

-- Baie de chance : son nom, ce qu'elle double, la baie qui flotte sur ses rayons, ODDS, puis x1 et x3
local function berryCard(
	parent: Instance,
	section: ShopConfig.Section,
	offer: ShopConfig.Offer,
	width: number,
	stage: ShopFx.Stage
)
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
	stage:Sheen(card)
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

-- Œuf de mutation, sur toute la largeur : il remue dans son aura, à côté des quatre animaux du meilleur biome du joueur
-- qu'il peut donner, déjà dans sa mutation ; ceux qu'il n'a jamais attrapés restent en silhouette (ODDS, lui, les nomme :
-- Roblox demande tous les résultats possibles avant l'achat). Rend sa mise à jour (le biome change avec la Range, les
-- silhouettes avec l'Index) et de quoi l'animer.
local function mutationCard(
	parent: Instance,
	section: ShopConfig.Section,
	offer: ShopConfig.Offer,
	width: number,
	open: () -> boolean
): LiveCard
	local cfg = heroLook()
	local card = UIKit.Plate(parent, offer.Id, width, cfg.Height, offer.Color or section.Color)
	local eggId = (Products.ById[offer.Id].Give :: Products.Give).Egg :: string
	local egg = Products.Eggs[eggId]
	local look = (Theme.Shop.MutationEgg.Looks :: any)[eggId]
	FlowBack.attach(card, look.Flow, Theme.Corner.Panel, open)

	local spot = UIKit.frame(card, "Egg", UDim2.fromOffset(cfg.Egg, cfg.Egg))
	spot.AnchorPoint = Vector2.new(0.5, 0.5)
	spot.Position = UDim2.fromOffset(cfg.Art / 2, cfg.Height / 2)
	spot.ZIndex = 2
	local aura = EggAura.attach(spot, look.Aura, 1, 3)
	local view = Preview.egg(spot, egg.Look, cfg.Egg)
	if view then
		view.Frame.ZIndex = 2
	end

	local left = cfg.Art
	local room = width - left - PAD
	local name = Strings.get(`Shop.{offer.Id}`)
	local title = text(card, "Title", name, (UIKit.fitText(name, cfg.Title, 24, room - ODDS_WIDTH - GAP)))
	title.Position = UDim2.fromOffset(left, 8)
	local info = text(card, "Info", "", cfg.Info)
	info.Position = UDim2.fromOffset(left, cfg.InfoY)
	local chances = OddsPanel.button(offer.Id, ODDS_WIDTH, 44)
	chances.Root.AnchorPoint = Vector2.new(1, 0)
	chances.Root.Position = UDim2.new(1, -PAD, 0, 12)
	chances.Root.Parent = card

	local tiles = UIKit.frame(card, "Animals", UDim2.fromOffset(room, cfg.Tile))
	tiles.Position = UDim2.fromOffset(left, cfg.Top)
	tiles.ZIndex = 2
	local shown = ""
	local function refresh()
		local zone = bestZone()
		local species = OfferMath.species(egg, Animals.forZone(zone.Id))
		local index = DataController:Get("Index") or {}
		local state = zone.Id
		for _, animal in species do
			state ..= if index[animal.Id] then "+" else "-"
		end
		if state == shown then
			return
		end
		shown = state
		local place = Strings.get("Shop.BestBiome", { zone = Strings.get(`Zone.{zone.Id}`) })
		info.Text = place
		info.TextSize = (UIKit.fitText(place, cfg.Info, 14, room))
		tiles:ClearAllChildren()
		local tileWidth = math.floor((room - GAP * (#species - 1)) / #species)
		for rank, animal in species do
			local hidden = not index[animal.Id]
			creature(tiles, animal.Id, animal.P, tileWidth, cfg, egg.Mutations[1].Id, hidden).Position =
				UDim2.fromOffset((rank - 1) * (tileWidth + GAP), 0)
		end
	end

	local buyWidth = math.floor((room - GAP) / 2)
	for index, id in { offer.Id, offer.Also :: string } do
		local give = Products.ById[id].Give :: Products.Give
		local count = Strings.get("Shop.Count", { n = give.Count or 1 })
		local button = PurchaseController:Button(id, buyWidth, cfg.Buy, count)
		button:SetVariant("buy")
		button.Root.Name = id
		button.Root.AnchorPoint = Vector2.new(0, 1)
		button.Root.Position = UDim2.new(0, left + (index - 1) * (buyWidth + GAP), 1, -12)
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
	inner = (if UIKit.isPhone() then PHONE_PANEL.X else PANEL.X) - MARGINS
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

	local stage = ShopFx.stage(list)
	local starter, starterRow = starterCard(list, stage)
	local eggs: { Preview.View } = {}
	local liveCards: { LiveCard } = { starter, stage }
	local order = 0
	local entries: { ShopTabs.Entry } = { { Id = "Starter", Tab = ShopConfig.StarterTab, Head = starterRow } }
	local function place(object: GuiObject)
		order += 2 -- des places libres entre deux sections (pack de départ)
		object.LayoutOrder = order
		object.Parent = list
	end

	for _, section in ShopConfig.Sections do
		-- `object` : le premier de la section, son titre s'il y en a un
		local function head(object: GuiObject)
			local tab = section.Tab
			if tab then
				table.insert(entries, { Id = section.Id, Tab = tab, Head = object })
			end
		end
		if section.Kind == "Egg" then
			local row = UIKit.frame(nil, section.Id, UDim2.fromOffset(inner, Theme.Shop.Egg.Height + 8))
			local egg = eggCard(row, section)
			if egg then
				table.insert(eggs, egg)
			end
			order = -2 -- en premier, juste après le pack de départ
			head(row)
			place(row)
		elseif section.Kind == "Banner" then
			local row = UIKit.frame(nil, section.Id, UDim2.fromOffset(inner, BANNER_HEIGHT + 8))
			table.insert(liveCards, banner(row, section, stage))
			head(row)
			place(row)
		else
			local pill = UIKit.SectionPill(Strings.get(`Shop.{section.Id}`))
			head(pill)
			place(pill)
			local height = if section.Kind == "Pass"
				then (if UIKit.isPhone() then Theme.Shop.Pass.Phone else Theme.Shop.Pass.Full).Height
				elseif section.Kind == "Berry" then Theme.Shop.Berry.Height
				elseif section.Kind == "Mutation" then heroLook().Height
				else Theme.Shop.Pack.Height
			local lines = math.ceil(#section.Offers / section.Columns)
			local row = UIKit.frame(nil, section.Id, UDim2.fromOffset(inner, lines * (height + GAP) - GAP + 8))
			local width = math.floor((inner - GAP * (section.Columns - 1)) / section.Columns)
			if section.Kind == "Pack" then
				for _, card in packs(row, section, width, stage) do
					table.insert(liveCards, card)
				end
				place(row)
				continue
			end
			for index, offer in section.Offers do
				local cell = UIKit.frame(row, offer.Id, UDim2.fromOffset(width, height))
				local column, line = (index - 1) % section.Columns, (index - 1) // section.Columns
				cell.Position = UDim2.fromOffset(column * (width + GAP), line * (height + GAP))
				if section.Kind == "Pass" then
					local made = pass(cell, section, offer, width, stage, function(): boolean
						return panel.IsOpen
					end)
					table.insert(liveCards, made)
				elseif section.Kind == "Berry" then
					berryCard(cell, section, offer, width, stage)
				elseif section.Kind == "Mutation" then
					local made = mutationCard(cell, section, offer, width, function(): boolean
						return panel.IsOpen
					end)
					table.insert(liveCards, made)
				end
			end
			place(row)
		end
	end

	local tabs = ShopTabs.attach(panel.Window, list, entries)
	local function refresh()
		for _, card in liveCards do
			card.Refresh()
		end
		tabs.Refresh()
	end
	local watching = false
	panel.OnOpen = function()
		list.CanvasPosition = Vector2.zero
		local wanted = focus
		focus = nil
		if wanted then
			task.delay(FOCUS_DELAY, tabs.Show, wanted)
		end
		refresh()
		for _, egg in eggs do
			egg:SetSpinning(true)
		end
		for _, card in liveCards do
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
			tabs.Rest()
			for _, egg in eggs do
				egg:SetSpinning(false)
			end
			for _, card in liveCards do
				card.SetRunning(false)
			end
		end)
	end

	return { Panel = panel }
end

return Shop
