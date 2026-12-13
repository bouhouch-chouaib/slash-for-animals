--!strict
-- Blade Shop (doc 04 §4.1, doc 02 §12) : carrousel de cartes, une par lame de la V0 (les 25 pour un
-- testeur, qui peut ESSAYER celles qui ne sont pas encore en vente : Shared/Testers). Nom et rareté en
-- haut, lame fixe de profil cernée de noir sur des rayons de lumière, dés en petits rouleaux de machine
-- à sous (ils tournent à l'ouverture et au survol, puis s'arrêtent sur leur meilleure face), bouton
-- d'état (billets + prix, vert ou rouge ; ÉQUIPER ; ÉQUIPÉE). La lame équipée est encadrée
-- de blanc.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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

local PANEL = Vector2.new(1180, 624)
local CARD = Vector2.new(300, 480)
local GAP = 18
local STAGE = Vector2.new(CARD.X - 24, 240) -- cadre de la lame…
local STAGE_TOP = 78 -- …sous le nom et la rareté
local REELS_TOP = 333 -- haut du boîtier des rouleaux (l'étiquette MIN · MAX est à cheval dessus)

type Entry = {
	Blade: Blades.Blade,
	Card: UIKit.Card,
	Button: UIKit.Button,
	View: Preview.View,
	Reels: UIKit.SlotReels,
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
	padding.PaddingLeft = UDim.new(0, 8)
	padding.PaddingRight = UDim.new(0, 8)
	padding.PaddingTop = UDim.new(0, 10)
	padding.Parent = scroll
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, GAP)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll

	local localPlayer = Players.LocalPlayer
	local tester = Testers.allowed(localPlayer)
	local blades = ShopMath.shopBlades(Blades.List, tester) :: { Blades.Blade }
	-- Cadrage réglé sur les lames en vente, le même pour tous les joueurs
	local ids = {}
	for _, blade in ShopMath.shopBlades(Blades.List) do
		table.insert(ids, blade.Id)
	end
	local largest = Preview.bladeRadius(ids)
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

	for order, blade in blades do
		local card = UIKit.Card(blade.Rarity, CARD.X, CARD.Y)
		card.Root.Name = blade.Id
		card.Root.LayoutOrder = order
		card.Name.Text = Strings.get(`Blade.{blade.Id}`)
		-- Une carte penchée ne rogne plus ses rouleaux : les chiffres débordaient au survol
		card.CanTilt = function()
			return false
		end

		-- Les auras débordent du cadre de la lame : rognées aux bords de la carte, sous le nom et la rareté
		local clip = UIKit.frame(card.Face, "Clip", UDim2.new(1, 0, 0, REELS_TOP))
		clip.ClipsDescendants = true
		local stage = UIKit.frame(clip, "Stage", UDim2.fromOffset(STAGE.X, STAGE.Y))
		stage.AnchorPoint = Vector2.new(0.5, 0)
		stage.Position = UDim2.new(0.5, 0, 0, STAGE_TOP)
		card.Name.ZIndex = 3
		card.Pill.ZIndex = 3
		card:FocusBurst(STAGE_TOP + STAGE.Y / 2)
		local view = Preview.bladeProfile(stage, blade.Id, STAGE, largest)

		-- Dés : une petite machine à sous, un rouleau par dé
		local dice = RollMath.diceList(blade.Dice, nil, Rolls.DiceOrder)
		local low, high = RollMath.luckRange(dice, Rolls.DiceFaces)
		local sep = Strings.get("Format.DecimalSep")
		local range = Strings.get(
			"BladeShop.LuckRange",
			{ min = NumberFormat.abbreviate(low, sep), max = NumberFormat.abbreviate(high, sep) }
		)
		local reels = UIKit.SlotReels(dice, Rolls.DiceFaces, Cinematic.Reels.Colors, range)
		reels.Root.AnchorPoint = Vector2.new(0.5, 0)
		reels.Root.Position = UDim2.new(0.5, 0, 0, REELS_TOP)
		reels.Root.ZIndex = 2
		reels.Root.Parent = card.Face
		card.Root.MouseEnter:Connect(function()
			reels:Spin()
		end)

		local button = UIKit.Button("locked", "", CARD.X - 32, Theme.Button.Height)
		button.Root.Name = "Action"
		button.Root.AnchorPoint = Vector2.new(0.5, 1)
		button.Root.Position = UDim2.new(0.5, 0, 1, -14)
		button.Root.Parent = card.Face

		local entry: Entry = { Blade = blade, Card = card, Button = button, View = view, Reels = reels }
		table.insert(entries, entry)
		button.Face.Activated:Connect(function()
			act(entry)
		end)
		card.Root.Parent = scroll
	end

	-- Flèches : font défiler d'une carte
	local function arrow(text: string, side: number): UIKit.Tile
		local tile = UIKit.Tile(48, 64, Theme.Colors.PanelBody, Theme.Corner.Button)
		tile.Root.Name = if side < 0 then "Previous" else "Next"
		tile.Root.AnchorPoint = Vector2.new(if side < 0 then 0 else 1, 0.5)
		tile.Root.Position = UDim2.new(if side < 0 then 0 else 1, side * -6, 0.46, 0)
		tile.Root.ZIndex = 5
		UIKit.label({ Text = text, TextSize = 36, Parent = tile.Face })
		tile.Root.Parent = panel.Body
		tile.Face.Activated:Connect(function()
			local reach = math.max(scroll.AbsoluteCanvasSize.X - scroll.AbsoluteWindowSize.X, 0)
			-- CanvasPosition est en pixels réels : une carte de la maquette × l'échelle de la fenêtre
			local scale = scroll.AbsoluteSize.X / (panel.Size.X - 32)
			local step = (CARD.X + GAP) * scale * side
			local target = math.clamp(scroll.CanvasPosition.X + step, 0, reach)
			UIKit.tween(scroll, Theme.Motion.Open, { CanvasPosition = Vector2.new(target, 0) })
		end)
		return tile
	end
	local previous = arrow("<", -1)
	local following = arrow(">", 1)
	local function refreshArrows()
		local reach = scroll.AbsoluteCanvasSize.X - scroll.AbsoluteWindowSize.X
		previous.Root.Visible = scroll.CanvasPosition.X > 2
		following.Root.Visible = scroll.CanvasPosition.X < reach - 2
	end
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(refreshArrows)
	scroll:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(refreshArrows)
	scroll:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(refreshArrows)

	panel.OnOpen = function()
		refresh()
		refreshArrows()
		for index, entry in entries do
			entry.View:SetSpinning(true)
			entry.Reels:Spin(index * Theme.ShopReels.OpenCascade)
		end
	end
	panel.OnClose = function()
		for _, entry in entries do
			entry.View:SetSpinning(false)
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
