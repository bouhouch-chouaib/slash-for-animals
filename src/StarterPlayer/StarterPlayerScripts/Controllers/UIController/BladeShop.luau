--!strict
-- Blade Shop (doc 04 §4.1, doc 02 §12) : carrousel de cartes, une par lame en vente (un testeur
-- peut ESSAYER celles qu'il n'a pas les moyens d'acheter : Shared/Testers). Nom et rareté en
-- haut, lame de profil cernée de noir qui flotte dans la lumière, dés dans une petite machine à sous
-- (elle tourne à l'ouverture et au survol, puis s'arrête sur les meilleures faces), bouton
-- d'état (billets + prix, vert ou rouge ; ÉQUIPER ; ÉQUIPÉE). La lame équipée est encadrée
-- de blanc. Une lame d'event (Blades.Event) a sa carte juste après la meilleure lame du joueur, seulement chez celui qui
-- en a une : ses dés suivent cette lame, la carte est refaite quand elle change. La fenêtre s'ouvre sur la meilleure lame :
-- celle d'event et la prochaine à acheter sont à côté, sans rien faire défiler.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Blades = require(ReplicatedStorage.Config.Blades)
local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Theme = require(ReplicatedStorage.Config.Theme)
local CurrentBlade = require(ReplicatedStorage.Shared.CurrentBlade)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local RollMath = require(ReplicatedStorage.Shared.RollMath)
local ShopMath = require(ReplicatedStorage.Shared.ShopMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Testers = require(ReplicatedStorage.Shared.Testers)
local DataController = require(script.Parent.Parent.DataController)
local Actions = require(script.Parent.Actions)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))
local Format = require(UI:WaitForChild("Format"))
local Preview = require(UI:WaitForChild("Preview"))

local PANEL = Vector2.new(1180, 668)
local CARD = Vector2.new(300, 524)
local GAP = 18
local ROOM = PANEL.X - 32 -- largeur du carrousel
local ORDER_STEP = 10 -- entre deux lames, la place des cartes d'event
local STAGE = Vector2.new(CARD.X - 20, 246) -- cadre de la lame…
local STAGE_TOP = 76 -- …sous le nom et la rareté
local BUTTON_BOTTOM = 16
-- Haut de l'image de la machine : son boîtier se pose juste au-dessus du bouton
local REELS_TOP = CARD.Y
	- Theme.Card.Lip
	- BUTTON_BOTTOM
	- Theme.Button.Height
	- Theme.Button.Lip
	- 8
	- Theme.ShopReels.Bottom
local CLIP = REELS_TOP + Theme.ShopReels.Bay.Y -- les auras s'arrêtent derrière la machine

type Entry = {
	Blade: Blades.Blade,
	Card: UIKit.Card,
	Button: UIKit.Button,
	View: Preview.View,
	Reels: UIKit.SlotReels,
	Float: Tween, -- la lame qui monte et descend
}

local BladeShop = {}

function BladeShop.build(_ui: any): { Panel: UIKit.Panel }
	local panel = UIKit.Panel({
		Name = "BladeShop",
		Title = Strings.get("BladeShop.Title"),
		Header = Theme.Headers.BladeShop,
		Icon = "BladeShop",
		Size = PANEL,
	})

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Carousel"
	scroll.Size = UDim2.fromScale(1, 1)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollingDirection = Enum.ScrollingDirection.X
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.X
	scroll.CanvasSize = UDim2.new()
	scroll.ScrollBarThickness = 10
	scroll.ScrollBarImageColor3 = UIKit.hex(Theme.Colors.WarmWhite)
	scroll.ScrollBarImageTransparency = 0.3
	scroll.Parent = panel.Body
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 14) -- la place de la carte survolée, qui grossit
	padding.PaddingRight = UDim.new(0, 14)
	padding.PaddingTop = UDim.new(0, 18)
	padding.Parent = scroll
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, GAP)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll

	local localPlayer = Players.LocalPlayer
	local tester = Testers.allowed(localPlayer)
	local blades = ShopMath.shopBlades(Blades.List, tester) :: { Blades.Blade }
	local largest = Preview.bladeRadius({ Theme.ShopBlade.Largest })
	local shown = {}
	for _, blade in blades do
		table.insert(shown, blade.Id)
	end
	Preview.warmBlades(panel.Body, shown)
	local entries: { Entry } = {}
	local busy = false

	local function stateOf(blade: Blades.Blade): string
		return ShopMath.bladeState(
			blade,
			DataController:Get("BladeOwned") or {},
			CurrentBlade.get(localPlayer).Id,
			tonumber(DataController:Get("Cash")) or 0,
			tester
		)
	end

	local function refresh()
		for _, entry in entries do
			local state = stateOf(entry.Blade)
			if state == "equipped" then
				entry.Button:SetVariant("equipped")
				entry.Button:SetText(Strings.get("BladeShop.Equipped"))
			elseif state == "owned" then
				entry.Button:SetVariant("equip")
				entry.Button:SetText(Strings.get("BladeShop.Equip"))
			elseif state == "trial" then
				entry.Button:SetVariant("primary")
				entry.Button:SetText(Strings.get("BladeShop.Try"))
			else
				entry.Button:SetVariant(if state == "affordable" then "buy" else "locked")
				entry.Button:SetText(Format.number(entry.Blade.Price))
			end
			entry.Button:SetIcon(if state == "affordable" or state == "locked" then "Cash" else nil)
			entry.Card:SetSelected(state == "equipped")
		end
	end

	local function act(entry: Entry)
		if busy then
			return
		end
		local blade = entry.Blade
		local state = stateOf(blade)
		if state == "equipped" then
			UIKit.pulse(entry.Card.Scale, Theme.Card.HoverScale)
			return
		end
		if state == "locked" then
			Actions.refuse("NotEnoughCash", entry.Button.Root, blade.Price)
			return
		end
		busy = true
		if state == "owned" or state == "trial" then
			local result = Actions.invoke("EquipBlade", blade.Id)
			if not result.ok then
				Actions.refuse(result.reason, entry.Button.Root)
			end
		else
			local name = Strings.get(`Blade.{blade.Id}`)
			Actions.buy("Blade", blade.Id, Strings.get("BladeShop.Bought", { name = name }), entry.Button.Root)
		end
		busy = false
		refresh()
		if stateOf(blade) == "equipped" then
			UIKit.pulse(entry.Card.Scale)
		end
	end

	local look = Theme.ShopBlade
	local spark = Cinematic.Reels.Spark.Halo
	local reelArt = {
		Colors = Cinematic.Reels.Colors,
		Digits = Cinematic.Reels.Digits,
		DigitCell = Cinematic.Reels.DigitCell,
		Atlas = Cinematic.Reels.Atlas,
		Glass = Cinematic.Reels.Pieces.Glass,
	}
	local function addCard(blade: Blades.Blade, order: number): Entry
		local card = UIKit.Card(blade.Rarity, CARD.X, CARD.Y)
		card.Root.Name = blade.Id
		card.Root.LayoutOrder = order
		card:SetName(Strings.get(`Blade.{blade.Id}`))
		-- Une carte penchée ne rogne plus ses rouleaux : les chiffres débordaient au survol
		card.CanTilt = function()
			return false
		end

		-- Les auras débordent du cadre de la lame : rognées aux bords de la carte, sous le nom et la rareté
		local clip = UIKit.frame(card.Face, "Clip", UDim2.new(1, 0, 0, CLIP))
		clip.ClipsDescendants = true
		local stage = UIKit.frame(clip, "Stage", UDim2.fromOffset(STAGE.X, STAGE.Y))
		stage.AnchorPoint = Vector2.new(0.5, 0)
		stage.Position = UDim2.new(0.5, 0, 0, STAGE_TOP)
		card.Name.ZIndex = 3
		card.Rarity.ZIndex = 3
		card:FocusBurst(STAGE_TOP + STAGE.Y / 2)
		local halo = Instance.new("ImageLabel")
		halo.Name = "Halo"
		halo.BackgroundTransparency = 1
		halo.Image = Cinematic.Reels.Digits
		halo.ImageRectOffset = Vector2.new(spark[1], spark[2])
		halo.ImageRectSize = Vector2.new(spark[3], spark[4])
		halo.ImageTransparency = look.Halo.Transparency
		halo.AnchorPoint = Vector2.new(0.5, 0.5)
		halo.Position = UDim2.fromScale(0.5, 0.5)
		halo.Size = UDim2.fromOffset(look.Halo.Size, look.Halo.Size)
		halo.ZIndex = 0
		halo.Parent = stage
		local float = UIKit.frame(stage, "Float", UDim2.fromScale(1, 1))
		float.AnchorPoint = Vector2.new(0.5, 0.5)
		float.Position = UDim2.new(0.5, 0, 0.5, look.Float.Pixels)
		local grow = Instance.new("UIScale")
		grow.Parent = float
		local view = Preview.bladeProfile(float, blade.Id, STAGE, largest)
		local floating = TweenService:Create(
			float,
			TweenInfo.new(look.Float.Seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Position = UDim2.new(0.5, 0, 0.5, -look.Float.Pixels) }
		)

		-- Dés : une petite machine à sous, un rouleau par dé
		local dice = RollMath.diceList(blade.Dice, nil, Rolls.DiceOrder)
		local low, high = RollMath.luckRange(dice, Rolls.DiceFaces)
		local sep = Strings.get("Format.DecimalSep")
		local range = Strings.get(
			"BladeShop.LuckRange",
			{ min = NumberFormat.abbreviate(low, sep), max = NumberFormat.abbreviate(high, sep) }
		)
		-- La chance à mesure que les meilleures faces tombent : x6, x36, x216…
		local steps, total = {}, 1
		for _, kind in dice do
			total *= Rolls.DiceFaces[kind].Max
			table.insert(steps, Strings.get("BladeShop.LuckStep", { luck = NumberFormat.abbreviate(total, sep) }))
		end
		local reels = UIKit.SlotReels(dice, Rolls.DiceFaces, reelArt, range, steps)
		reels.Root.AnchorPoint = Vector2.new(0.5, 0)
		reels.Root.Position = UDim2.new(0.5, 0, 0, REELS_TOP)
		reels.Root.ZIndex = 2
		reels.Root.Parent = card.Face
		card.Root.MouseEnter:Connect(function()
			reels:Spin()
			UIKit.tween(grow, Theme.Motion.Hover, { Scale = look.Hover }, Enum.EasingStyle.Back)
		end)
		card.Root.MouseLeave:Connect(function()
			UIKit.tween(grow, Theme.Motion.Hover, { Scale = 1 })
		end)

		local button = UIKit.Button("locked", "", CARD.X - 32, Theme.Button.Height)
		button.Root.Name = "Action"
		button.Root.AnchorPoint = Vector2.new(0.5, 1)
		button.Root.Position = UDim2.new(0.5, 0, 1, -BUTTON_BOTTOM)
		button.Root.Parent = card.Face

		local entry: Entry =
			{ Blade = blade, Card = card, Button = button, View = view, Reels = reels, Float = floating }
		table.insert(entries, entry)
		button.Face.Activated:Connect(function()
			act(entry)
		end)
		card.Root.Parent = scroll
		return entry
	end
	for _, blade in blades do
		addCard(blade, blade.Order * ORDER_STEP)
	end

	-- Cartes des lames d'event
	local special: { [string]: { Entry: Entry, Base: string } } = {}
	local function refreshSpecial()
		local owned = DataController:Get("BladeOwned") or {}
		local base = Blades.best(owned)
		for order, blade in Blades.Event do
			local shownCard = special[blade.Id]
			local has = ShopMath.owns(owned, blade.Id)
			if shownCard and (not has or shownCard.Base ~= base) then
				table.remove(entries, table.find(entries, shownCard.Entry))
				shownCard.Entry.Float:Cancel()
				shownCard.Entry.View:SetSpinning(false)
				shownCard.Entry.Card.Root:Destroy()
				special[blade.Id] = nil
				shownCard = nil
			end
			if has and not shownCard then
				local entry = addCard(CurrentBlade.follow(blade, base), Blades.ById[base].Order * ORDER_STEP + order)
				special[blade.Id] = { Entry = entry, Base = base }
			end
		end
		table.sort(entries, function(a, b)
			return a.Card.Root.LayoutOrder < b.Card.Root.LayoutOrder
		end)
	end

	-- Défilement, en pixels de la maquette. CanvasPosition se compte en pixels de l'écran : la fenêtre qui grossit en
	-- s'ouvrant ne doit pas le faire glisser
	local at = 0
	local function scaleNow(): number
		return math.max(scroll.AbsoluteSize.X / ROOM, 0.01)
	end
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		at = scroll.CanvasPosition.X / scaleNow()
	end)
	scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		scroll.CanvasPosition = Vector2.new(at * scaleNow(), 0)
	end)
	-- Montre la meilleure lame du joueur en premier ; rend sa place dans le carrousel
	local function showBest(): number
		local best = Blades.best(DataController:Get("BladeOwned") or {})
		for index, entry in entries do
			if entry.Blade.Id == best then
				at = (index - 1) * (CARD.X + GAP)
				scroll.CanvasPosition = Vector2.new(at * scaleNow(), 0)
				return index
			end
		end
		return 1
	end

	-- Flèches : font défiler d'une carte. Cachées au doigt : on fait glisser les cartes
	local function arrow(text: string, side: number): UIKit.Tile
		local tile = UIKit.Tile(58, 84, Theme.Headers.BladeShop, Theme.Corner.Button)
		tile.Root.Name = if side < 0 then "Previous" else "Next"
		tile.Root.AnchorPoint = Vector2.new(if side < 0 then 0 else 1, 0.5)
		tile.Root.Position = UDim2.new(if side < 0 then 0 else 1, side * -6, 0.46, 0)
		tile.Root.ZIndex = 5
		UIKit.chunkyLabel({ Text = text, TextSize = 46, Parent = tile.Face })
		tile.Root.Parent = panel.Body
		tile.Face.Activated:Connect(function()
			local reach = math.max(scroll.AbsoluteCanvasSize.X - scroll.AbsoluteWindowSize.X, 0)
			local step = (CARD.X + GAP) * scaleNow() * side
			local target = math.clamp(scroll.CanvasPosition.X + step, 0, reach)
			UIKit.tween(scroll, Theme.Motion.Open, { CanvasPosition = Vector2.new(target, 0) })
		end)
		return tile
	end
	local previous = arrow("<", -1)
	local following = arrow(">", 1)
	local function refreshArrows()
		local reach = scroll.AbsoluteCanvasSize.X - scroll.AbsoluteWindowSize.X
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		previous.Root.Visible = not touch and scroll.CanvasPosition.X > 2
		following.Root.Visible = not touch and scroll.CanvasPosition.X < reach - 2
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refreshArrows)
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(refreshArrows)
	scroll:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(refreshArrows)
	scroll:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(refreshArrows)

	panel.OnOpen = function()
		refreshSpecial()
		refresh()
		local first = showBest()
		refreshArrows()
		for place, entry in entries do
			local index = place - first + 1 -- 1 : la première carte visible
			entry.View:SetSpinning(true)
			entry.Float:Play()
			if index >= 1 and index <= look.Enter.Cards then
				local scale = entry.Card.Scale
				scale.Scale = look.Enter.From
				task.delay(index * look.Enter.Cascade, function()
					UIKit.tween(scale, Theme.Motion.Open, { Scale = 1 }, Enum.EasingStyle.Back)
				end)
			end
			entry.Reels:Spin(math.max(index, 1) * Theme.ShopReels.OpenCascade)
		end
	end
	panel.OnClose = function()
		for _, entry in entries do
			entry.View:SetSpinning(false)
			entry.Float:Cancel()
		end
	end
	DataController.Changed:Connect(function(key: string)
		if panel.IsOpen and (key == "Cash" or key == "BladeOwned") then
			refresh()
		end
	end)
	localPlayer:GetAttributeChangedSignal("Blade"):Connect(function()
		if panel.IsOpen then
			refresh()
		end
	end)

	return { Panel = panel }
end

return BladeShop
