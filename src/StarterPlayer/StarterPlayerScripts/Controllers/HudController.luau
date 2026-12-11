--!strict
-- HUD permanent (doc 04 §3). Bas gauche : Range et argent. À gauche : tuiles Index et Lames ;
-- à droite : Mes animaux ; en haut à gauche, à côté des boutons Roblox : l'engrenage des
-- Paramètres ; en bas au centre : la lame équipée. Les tuiles flottent, portent une pastille « ! »
-- quand il y a du nouveau, et s'effacent pendant les séquences qui prennent la caméra.
-- Affiche aussi les toasts du serveur (remote Notify) et coupe l'UI Roblox par défaut.
-- Hors V0, donc absents : tuile Shop Robux, badge Lucky Slash, météo (doc 02 §16).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local Blades = require(ReplicatedStorage.Config.Blades)
local Theme = require(ReplicatedStorage.Config.Theme)
local CurrentBlade = require(ReplicatedStorage.Shared.CurrentBlade)
local Net = require(ReplicatedStorage.Shared.Net)
local ShopMath = require(ReplicatedStorage.Shared.ShopMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.DataController)
local UIController = require(script.Parent.UIController)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))
local Format = require(UI:WaitForChild("Format"))
local Icons = require(UI:WaitForChild("Icons"))
local Preview = require(UI:WaitForChild("Preview"))

local ROW_HEIGHT = 52
local ICON_SIZE = 42
local NUMBER_SIZE = 40
local TILE_ICON = 62 -- icône d'une tuile de 110
local LABEL_SIZE = 22
-- UI Roblox par défaut remplacée par celle du jeu (le chat reste : commandes et discussion)
local CORE_HIDDEN = {
	Enum.CoreGuiType.PlayerList,
	Enum.CoreGuiType.Backpack,
	Enum.CoreGuiType.Health,
	Enum.CoreGuiType.EmotesMenu,
}
local CORE_RETRIES = 5
-- Écrans qui occupent le bas de l'écran : la hotbar leur laisse la place
local BOTTOM_SCREENS = { "Launch", "Training" }

local HudController = {}

type Stat = { Label: TextLabel, Scale: UIScale, Value: number }
type MenuTile = { Slot: Frame, Badge: Frame, BadgeScale: UIScale, Shown: boolean }

local stats: { [string]: Stat } = {}
local tiles: { [string]: MenuTile } = {}
local menus: { GuiObject } = {} -- tout ce qui s'efface pendant une séquence
local hotbar: Frame
local rightColumn: Frame
local hotbarView: Preview.View? = nil
local seenSpecies: { [string]: boolean } = {}
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui

----------------------------------------------------------------------------------------------------
-- Range et argent

-- Texte d'une stat : la Range est un nombre nu, l'argent suit le format de la langue
local function format(key: string, value: number): string
	if key == "Cash" then
		return Format.money(value)
	end
	return Format.number(value)
end

local function row(parent: Instance, key: string, colorHex: string, order: number)
	local frame = UIKit.frame(parent, key, UDim2.fromOffset(360, ROW_HEIGHT))
	frame.LayoutOrder = order
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 12)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = frame

	local icon = Icons.build(key, ICON_SIZE)
	icon.Name = "Icon"
	icon.LayoutOrder = 1
	icon.Parent = frame
	local label = UIKit.label({
		Name = "Value",
		Text = format(key, 0),
		TextSize = NUMBER_SIZE,
		Color = colorHex,
		Size = UDim2.fromOffset(300, ROW_HEIGHT),
		XAlign = Enum.TextXAlignment.Left,
		Parent = frame,
	})
	label.LayoutOrder = 2
	local scale = Instance.new("UIScale")
	scale.Parent = label
	stats[key] = { Label = label, Scale = scale, Value = 0 }
end

local function setStat(key: string, value: any)
	local stat = stats[key]
	if not stat or type(value) ~= "number" then
		return
	end
	stat.Label.Text = format(key, value)
	if value > stat.Value then
		UIKit.pulse(stat.Scale)
	end
	stat.Value = value
end

----------------------------------------------------------------------------------------------------
-- Tuiles de menu

-- Tuile carrée à lèvre 3D : icône, nom, pastille « ! ». Elle flotte de quelques pixels.
local function menuTile(parent: Instance, name: string, screenName: string, order: number)
	local cfg = Theme.Hud
	local slot = UIKit.frame(parent, name, UDim2.fromOffset(cfg.Tile, cfg.Tile))
	slot.LayoutOrder = order
	local float = UIKit.frame(slot, "Float", UDim2.fromScale(1, 1))
	float.Position = UDim2.fromOffset(0, -cfg.FloatPixels)
	TweenService:Create(
		float,
		TweenInfo.new(
			cfg.FloatSeconds / 2,
			Enum.EasingStyle.Sine,
			Enum.EasingDirection.InOut,
			-1,
			true,
			(order - 1) * cfg.FloatSeconds / 3 -- décalage d'une tuile à l'autre
		),
		{ Position = UDim2.fromOffset(0, cfg.FloatPixels) }
	):Play()

	local tile = UIKit.Tile(cfg.Tile, cfg.Tile, Theme.Headers[screenName], Theme.Corner.Tile)
	tile.Root.Parent = float
	local icon = Icons.build(name, TILE_ICON)
	icon.AnchorPoint = Vector2.new(0.5, 0)
	icon.Position = UDim2.new(0.5, 0, 0, 8)
	icon.Parent = tile.Face
	local label = UIKit.label({
		Name = "Label",
		Text = Strings.get(`Hud.{name}`),
		TextSize = LABEL_SIZE,
		Size = UDim2.new(1, 0, 0, LABEL_SIZE + 6),
		Parent = tile.Face,
	})
	label.Position = UDim2.new(0, 0, 1, -(LABEL_SIZE + 10))

	local badge = UIKit.frame(float, "Badge", UDim2.fromOffset(cfg.Badge, cfg.Badge), Theme.Colors.Close)
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.new(1, -6, 0, 6)
	badge.ZIndex = 3
	badge.Visible = false
	UIKit.corner(badge, cfg.Badge)
	UIKit.stroke(badge, 3, nil, true)
	local mark = UIKit.label({ Name = "Mark", Text = "!", TextSize = 24, Parent = badge })
	mark.ZIndex = 3
	local badgeScale = Instance.new("UIScale")
	badgeScale.Parent = badge

	tile.Face.Activated:Connect(function()
		UIController:Toggle(screenName)
	end)
	tiles[name] = { Slot = slot, Badge = badge, BadgeScale = badgeScale, Shown = false }
end

local function setBadge(name: string, on: boolean)
	local tile = tiles[name]
	if not tile or tile.Shown == on then
		return
	end
	tile.Shown = on
	tile.Badge.Visible = on
	if on then
		UIKit.pulse(tile.BadgeScale, 1.5)
	end
end

-- Colonne de tuiles ancrée au milieu d'un bord (side : 0 = gauche, 1 = droite)
local function column(gui: ScreenGui, name: string, side: number, count: number): Frame
	local cfg = Theme.Hud
	local height = count * cfg.Tile + (count - 1) * cfg.Gap
	local group = UIKit.frame(gui, name, UDim2.fromOffset(cfg.Tile, height))
	group.AnchorPoint = Vector2.new(side, 0.5)
	group.Position = UDim2.new(side, if side == 0 then cfg.Edge else -cfg.Edge, 0.5, 0)
	UIKit.autoScale(group, cfg.TileMobile / cfg.Tile)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, cfg.Gap)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = group
	table.insert(menus, group)
	return group
end

-- Engrenage des Paramètres : dans la barre du haut, juste après les boutons Roblox
local function gear(gui: ScreenGui)
	local size = Theme.Hud.Gear
	local holder = UIKit.frame(gui, "Gear", UDim2.fromOffset(size, size))
	holder.AnchorPoint = Vector2.new(0, 0.5)
	local tile = UIKit.Tile(size, size, Theme.Colors.PanelBody, size)
	tile.Root.Parent = holder
	local icon = Icons.build("Settings", math.floor(size * 0.62))
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Parent = tile.Face
	tile.Face.Activated:Connect(function()
		UIController:Toggle("Settings")
	end)

	local function place()
		local ok, inset = pcall(function()
			return GuiService.TopbarInset
		end)
		if ok and inset.Height > 0 then
			holder.Position = UDim2.fromOffset(inset.Min.X + 10, inset.Min.Y + inset.Height / 2)
		else
			local top = GuiService:GetGuiInset()
			holder.Position = UDim2.fromOffset(120, math.max(top.Y, size) / 2)
		end
	end
	pcall(function()
		GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(place)
	end)
	place()
	table.insert(menus, holder)
end

----------------------------------------------------------------------------------------------------
-- Hotbar : la lame équipée ; un clic ouvre le Blade Shop

local function buildHotbar(gui: ScreenGui)
	local cfg = Theme.Hud
	local holder = UIKit.frame(gui, "Hotbar", UDim2.fromOffset(cfg.Slot, cfg.Slot))
	holder.AnchorPoint = Vector2.new(0.5, 1)
	holder.Position = UDim2.new(0.5, 0, 1, -cfg.Edge)
	UIKit.autoScale(holder)
	local slot = Instance.new("TextButton")
	slot.Name = "Slot"
	slot.Text = ""
	slot.AutoButtonColor = false
	slot.BorderSizePixel = 0
	slot.Size = UDim2.fromScale(1, 1)
	slot.BackgroundColor3 = UIKit.hex(Theme.Colors.Ink)
	slot.BackgroundTransparency = 0.4
	slot.Parent = holder
	UIKit.corner(slot, Theme.Corner.Tile)
	UIKit.stroke(slot, 3, nil, true)
	local scale = Instance.new("UIScale")
	scale.Parent = slot
	slot.MouseEnter:Connect(function()
		UIKit.tween(scale, Theme.Motion.Hover, { Scale = Theme.Motion.HoverScale }, Enum.EasingStyle.Back)
		UIKit.playSound("ui_hover")
	end)
	slot.MouseLeave:Connect(function()
		UIKit.tween(scale, Theme.Motion.Hover, { Scale = 1 })
	end)
	slot.Activated:Connect(function()
		UIKit.playSound("ui_click")
		UIKit.pulse(scale)
		UIController:Toggle("BladeShop")
	end)
	hotbar = holder
	table.insert(menus, holder)
end

local function showBlade(bladeId: any)
	if type(bladeId) ~= "string" or not Blades.ById[bladeId] then
		return
	end
	if hotbarView then
		hotbarView:Destroy()
	end
	local slot = hotbar:FindFirstChild("Slot")
	if slot then
		hotbarView = Preview.blade(slot, bladeId)
		local scale = slot:FindFirstChildOfClass("UIScale")
		if scale then
			UIKit.pulse(scale)
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Pastilles « ! » et visibilité

local function refreshBadges()
	if not DataController:IsLoaded() then
		return
	end
	local cash = tonumber(DataController:Get("Cash")) or 0
	local owned = DataController:Get("BladeOwned") or {}
	setBadge("Blades", #ShopMath.affordableBlades(Blades.List, owned, cash) > 0)

	local bag = 0
	for _, record in DataController:Get("Animals") or {} do
		if not record.Placed then
			bag += 1
		end
	end
	setBadge("Animals", bag > 0)

	local fresh = false
	for species in DataController:Get("Index") or {} do
		if not seenSpecies[species] then
			fresh = true
		end
	end
	setBadge("Index", fresh)
end

local function markIndexSeen()
	table.clear(seenSpecies)
	for species in DataController:Get("Index") or {} do
		seenSpecies[species] = true
	end
end

-- Le bas de l'écran est-il pris par la plateforme ou l'entraînement ?
local function bottomTaken(): boolean
	for _, name in BOTTOM_SCREENS do
		local gui = playerGui:FindFirstChild(name)
		if gui and gui:IsA("ScreenGui") and gui.Enabled then
			return true
		end
	end
	return false
end

local function refreshVisibility()
	local busy = UIController:IsBusy()
	local open = UIController:Current()
	for _, object in menus do
		-- Un menu ouvert recouvre le bas de l'écran ; « Mes animaux » recouvre la colonne de droite
		local covered = (object == hotbar and (open ~= nil or bottomTaken()))
			or (object == rightColumn and open == "Animals")
		object.Visible = not busy and not covered
	end
end

local function watchVisibility()
	local connection: RBXScriptConnection? = nil
	local function bind()
		if connection then
			connection:Disconnect()
			connection = nil
		end
		local camera = workspace.CurrentCamera
		if camera then
			connection = camera:GetPropertyChangedSignal("CameraType"):Connect(refreshVisibility)
		end
		refreshVisibility()
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bind)
	bind()

	local function watchScreen(gui: Instance)
		if gui:IsA("ScreenGui") and table.find(BOTTOM_SCREENS, gui.Name) then
			gui:GetPropertyChangedSignal("Enabled"):Connect(refreshVisibility)
			refreshVisibility()
		end
	end
	playerGui.ChildAdded:Connect(watchScreen)
	for _, gui in playerGui:GetChildren() do
		watchScreen(gui)
	end
end

local function hideCoreGui()
	task.spawn(function()
		for _ = 1, CORE_RETRIES do
			local ok = pcall(function()
				for _, kind in CORE_HIDDEN do
					StarterGui:SetCoreGuiEnabled(kind, false)
				end
			end)
			if ok then
				return
			end
			task.wait(1)
		end
	end)
end

----------------------------------------------------------------------------------------------------

function HudController:Init()
	hideCoreGui()
	local cfg = Theme.Hud
	local gui = UIKit.screen("Hud", 10)

	local group = UIKit.frame(gui, "Stats", UDim2.fromOffset(360, ROW_HEIGHT * 2 + 8))
	group.AnchorPoint = Vector2.new(0, 1)
	group.Position = UDim2.new(0, cfg.Edge, 1, -cfg.Edge)
	UIKit.autoScale(group)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = group
	row(group, "Range", Theme.Colors.Range, 1)
	row(group, "Cash", Theme.Colors.Cash, 2)

	local left = column(gui, "MenusLeft", 0, 2)
	menuTile(left, "Index", "Index", 1)
	menuTile(left, "Blades", "BladeShop", 2)
	rightColumn = column(gui, "MenusRight", 1, 1)
	menuTile(rightColumn, "Animals", "Animals", 1)
	gear(gui)
	buildHotbar(gui)
end

function HudController:Start()
	local function loaded()
		setStat("Range", DataController:Get("Range"))
		setStat("Cash", DataController:Get("Cash"))
		showBlade(CurrentBlade.get(Players.LocalPlayer).Id)
		markIndexSeen()
		refreshBadges()
	end
	DataController.Changed:Connect(function(key: string, value: any)
		setStat(key, value)
		if key == "Cash" or key == "BladeOwned" or key == "Animals" or key == "Index" then
			refreshBadges()
		end
	end)
	Players.LocalPlayer:GetAttributeChangedSignal("Blade"):Connect(function()
		showBlade(CurrentBlade.get(Players.LocalPlayer).Id)
	end)
	DataController.Loaded:Connect(loaded)
	if DataController:IsLoaded() then
		loaded()
	end

	UIController.Opened:Connect(function(name: string)
		if name == "Index" then
			markIndexSeen()
			refreshBadges()
		end
		refreshVisibility()
	end)
	UIController.Closed:Connect(refreshVisibility)
	watchVisibility()

	Net.event("Notify").OnClientEvent:Connect(function(message: any)
		if type(message) == "table" and type(message.key) == "string" then
			UIKit.Toast(Strings.get(message.key, message.vars), message.color)
		end
	end)
end

return HudController
