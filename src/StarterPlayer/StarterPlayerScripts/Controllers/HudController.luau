--!strict
-- HUD permanent (doc 04 §3). Bas gauche : Range, avec l'engrenage des Paramètres à côté, et argent.
-- À gauche : tuiles Shop et Index ; à droite : Animals et Flamme ; en bas au centre : la lame équipée, à titre
-- d'information (les lames s'achètent au stand Blade Shop). Les tuiles portent une pastille « ! »
-- quand il y a du nouveau, et s'effacent pendant les séquences qui prennent la caméra.
-- Pendant l'event de Noël, la jauge des sucres d'orge s'ajoute au-dessus de la Range : elle se remplit jusqu'au prix de
-- la machine du pôle Nord, puis passe à l'or.
-- Affiche aussi les toasts du serveur (remote Notify) et coupe l'UI Roblox par défaut.
-- Hors V0, donc absents : badge Lucky Slash, météo (doc 02 §16).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local Blades = require(ReplicatedStorage.Config.Blades)
local CandyMachine = require(ReplicatedStorage.Config.CandyMachine)
local IconConfig = require(ReplicatedStorage.Config.Icons)
local Loading = require(ReplicatedStorage.Config.Loading)
local Products = require(ReplicatedStorage.Config.Products)
local Theme = require(ReplicatedStorage.Config.Theme)
local CurrentBlade = require(ReplicatedStorage.Shared.CurrentBlade)
local Net = require(ReplicatedStorage.Shared.Net)
local Preloader = require(ReplicatedStorage.Shared.Preloader)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DailyController = require(script.Parent.DailyController)
local DataController = require(script.Parent.DataController)
local UIController = require(script.Parent.UIController)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))
local Format = require(UI:WaitForChild("Format"))
local Icons = require(UI:WaitForChild("Icons"))
local Preview = require(UI:WaitForChild("Preview"))

-- UI Roblox par défaut remplacée par celle du jeu (le chat reste : commandes et discussion)
local CORE_HIDDEN = {
	Enum.CoreGuiType.PlayerList,
	Enum.CoreGuiType.Backpack,
	Enum.CoreGuiType.Health,
	Enum.CoreGuiType.EmotesMenu,
}
local CORE_RETRIES = 5
-- Écrans qui occupent le bas de l'écran : la hotbar leur laisse la place
local BOTTOM_SCREENS = { "Launch", "Training", "Placing" }
-- Bandes cinéma et visée Sniper : les compteurs s'effacent aussi
local CINEMA_SCREENS = { "PrepBars", "CinematicBars", "Sniper" }

-- Marge avec le bord de l'écran, en part de l'écran : elle rétrécit avec lui
local EDGE_X = Theme.Hud.Edge / Theme.Design.Width
local EDGE_Y = Theme.Hud.Edge / Theme.Design.Height

local HudController = {}

type Stat = { Label: TextLabel, Scale: UIScale, Value: number }
type MenuTile = { Slot: Frame, Badge: Frame, BadgeScale: UIScale, Shown: boolean }

local stats: { [string]: Stat } = {}
local tiles: { [string]: MenuTile } = {}
local counters: Frame
local menus: { GuiObject } = {} -- tout ce qui s'efface pendant une séquence
local hotbar: Frame
local gearRoot: GuiObject
local rightColumn: Frame
local edged: { { Group: Frame, Side: number, Y: number, Notch: number } } = {} -- groupes collés à un bord (0 gauche, 1 droite)
local hotbarView: Preview.View? = nil
local seenSpecies: { [string]: boolean } = {}
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui

----------------------------------------------------------------------------------------------------
-- Range et argent

-- Montre ou cache la ligne des sucres d'orge (remplie à la construction des compteurs)
local showCandy: (on: boolean) -> () = function() end

-- Sucres d'orge de la sauvegarde de l'event
local function candyOf(state: any): number
	return if type(state) == "table" then tonumber(state.Candy) or 0 else 0
end

-- Texte d'une stat : la Range est un nombre nu et entier, l'argent suit le format de la langue
local function format(key: string, value: number): string
	if key == "Cash" then
		return Format.money(value)
	end
	return Format.number(math.floor(value))
end

-- Ligne du coin : l'icône, puis ce qu'on pose à sa droite
local function line(parent: Instance, key: string, order: number): Frame
	local cfg = Theme.Hud.Stat
	local frame = UIKit.frame(parent, key, UDim2.fromOffset(0, cfg.Row))
	frame.AutomaticSize = Enum.AutomaticSize.X
	frame.LayoutOrder = order
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 18)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = frame

	local icon = Icons.build(key, cfg.Icon)
	icon.Name = "Icon"
	icon.LayoutOrder = 1
	icon.Parent = frame
	return frame
end

local function row(parent: Instance, key: string, colorHex: string, order: number): Frame
	local cfg = Theme.Hud.Stat
	local frame = line(parent, key, order)
	local label = UIKit.chunkyLabel({
		Name = "Value",
		Text = format(key, 0),
		TextSize = cfg.Text,
		Color = colorHex,
		Size = UDim2.fromOffset(0, cfg.Row),
		XAlign = Enum.TextXAlignment.Left,
		Parent = frame,
	})
	label.AutomaticSize = Enum.AutomaticSize.X
	label.LayoutOrder = 2
	local scale = Instance.new("UIScale")
	scale.Parent = label
	stats[key] = { Label = label, Scale = scale, Value = 0 }
	return frame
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

-- Jauge des sucres d'orge (remplie à la construction des compteurs) : « 23 / 60 »
local setCandy: (count: number) -> () = function() end

local function candyRow(parent: Instance, order: number): Frame
	local cfg = Theme.Hud.Candy
	local frame = line(parent, "Candy", order)
	local bar = UIKit.GlossBar(cfg.Width, cfg.Height, Theme.Colors.Candy)
	bar.Root.LayoutOrder = 2
	bar.Root.Parent = frame
	local scale = Instance.new("UIScale")
	scale.Parent = bar.Label
	-- Lueur qui bat sur la jauge pleine
	local glow = UIKit.frame(bar.Fill, "Glow", UDim2.fromScale(1, 1), "#FFFFFF")
	glow.BackgroundTransparency = 1
	glow.ZIndex = 2
	UIKit.corner(glow, Theme.Corner.Panel - Theme.GlossBar.Inset)
	local beat = TweenService:Create(
		glow,
		TweenInfo.new(cfg.Beat, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ BackgroundTransparency = cfg.Glow }
	)

	local shown, full = 0, false
	setCandy = function(count: number)
		bar:Set(count, CandyMachine.Cost, `{Format.number(count)} / {CandyMachine.Cost}`)
		if count > shown then
			UIKit.pulse(scale)
		end
		shown = count
		local enough = count >= CandyMachine.Cost
		if enough ~= full then
			full = enough
			bar:Paint(if full then Theme.Colors.CandyFull else Theme.Colors.Candy)
			if full then
				beat:Play()
			else
				beat:Cancel()
				glow.BackgroundTransparency = 1
			end
		end
	end
	setCandy(0)
	return frame
end

-- Sucres d'orge : le serveur les donne d'un coup, le compteur attend ceux qui sont encore au sol (GiftController)
local candyHeld, candyLocked = 0, false
local function refreshCandy()
	if not candyLocked then
		setCandy(math.max(candyOf(DataController:Get("Season")) - candyHeld, 0))
	end
end

-- Fige le compteur, le temps que le serveur dise combien il en donne
function HudController:LockCandy(on: boolean)
	candyLocked = on
	refreshCandy()
end

-- Tant de sucres d'orge de plus au sol ; négatif : ramassés
function HudController:HoldCandy(count: number)
	candyHeld = math.max(candyHeld + count, 0)
	refreshCandy()
end

----------------------------------------------------------------------------------------------------
-- Tuiles de menu

-- Icône d'une tuile : au survol, elle grossit et penche un peu
local function tileIcon(tile: UIKit.Tile, name: string, size: number, centerY: number)
	local motion, hover = Theme.Motion, Theme.Hud.IconHover
	local icon = Icons.build(name, size)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, centerY)
	icon.Parent = tile.Face
	local scale = Instance.new("UIScale")
	scale.Parent = icon
	tile.Face.MouseEnter:Connect(function()
		UIKit.tween(scale, motion.Hover, { Scale = hover.Scale }, Enum.EasingStyle.Back)
		UIKit.tween(icon, motion.Hover, { Rotation = hover.Rotation }, Enum.EasingStyle.Back)
	end)
	tile.Face.MouseLeave:Connect(function()
		UIKit.tween(scale, motion.Hover, { Scale = 1 })
		UIKit.tween(icon, motion.Hover, { Rotation = 0 })
	end)
end

-- Tuile carrée à lèvre 3D : icône, nom, pastille « ! ». Immobile : elle ne bouge qu'au survol et au clic.
local function menuTile(parent: Instance, name: string, screenName: string, order: number)
	local cfg = Theme.Hud
	local slot = UIKit.frame(parent, name, UDim2.fromOffset(cfg.Tile, cfg.Tile))
	slot.LayoutOrder = order
	local tile = UIKit.Tile(cfg.Tile, cfg.Tile, Theme.Headers[screenName], Theme.Corner.Tile)
	tile.Root.Parent = slot
	tileIcon(tile, name, math.floor(cfg.Tile * cfg.Icon), cfg.IconY)
	local label = UIKit.chunkyLabel({
		Name = "Label",
		Text = Strings.get(`Hud.{name}`),
		TextSize = cfg.LabelSize,
		Size = UDim2.new(1, 0, 0, cfg.LabelSize + 6),
		Parent = tile.Face,
	})
	label.Position = UDim2.new(0, 0, 1, -(cfg.LabelSize + 8))
	label.ZIndex = 2

	local badge = UIKit.frame(slot, "Badge", UDim2.fromOffset(cfg.Badge, cfg.Badge), Theme.Colors.Close)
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
	group.Position = UDim2.fromScale(side, 0.5)
	UIKit.autoScale(group)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, cfg.Gap)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = group
	table.insert(menus, group)
	table.insert(edged, { Group = group, Side = side, Y = 0.5, Notch = cfg.NotchTiles })
	return group
end

-- Colle les groupes aux bords. Sur un téléphone à encoche, Roblox réserve une bande de chaque côté :
-- on en reprend une part (`NotchTiles`, `NotchStats`), sans aller sous l'encoche.
local function watchEdges(gui: ScreenGui)
	gui.ClipToDeviceSafeArea = false
	local full = Instance.new("ScreenGui") -- vide : donne la taille du vrai écran
	full.Name = "FullScreen"
	full.ResetOnSpawn = false
	full.ScreenInsets = Enum.ScreenInsets.None
	full.Parent = playerGui
	local function place()
		local notch = math.max(0, (full.AbsoluteSize.X - gui.AbsoluteSize.X) / 2)
		for _, item in edged do
			local inward = if item.Side == 0 then 1 else -1
			item.Group.Position = UDim2.new(item.Side + inward * EDGE_X, -inward * notch * item.Notch, item.Y, 0)
		end
	end
	full:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	place()
end

-- Engrenage des Paramètres : à droite de la Range, sur sa ligne
local function gear(parent: Instance)
	local size = Theme.Hud.Gear
	local tile = UIKit.Tile(size, size, Theme.Buttons.equip.Fill, Theme.Corner.Button)
	tile.Root.Name = "Gear"
	tile.Root.LayoutOrder = 3
	tile.Root.Parent = parent
	tileIcon(tile, "Settings", math.floor(size * 0.82), 0.5)
	tile.Face.Activated:Connect(function()
		UIController:Toggle("Settings")
	end)
	gearRoot = tile.Root
	table.insert(menus, tile.Root)
end

-- Compte à rebours sans cadre au bout d'une ligne de compteur, visible tant que `source[attribute]` (heure serveur) n'est
-- pas passé
local function countdown(
	parent: Instance,
	name: string,
	look: { Width: number, TextSize: number },
	source: Instance,
	attribute: string,
	text: (time: string) -> string
)
	local label = UIKit.chunkyLabel({
		Name = name,
		Text = "",
		TextSize = look.TextSize,
		Color = Theme.Colors.Energy,
		Size = UDim2.new(0, look.Width, 1, 0),
		Parent = parent,
	})
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.LayoutOrder = 4
	label.Visible = false
	local running = false
	local function watch()
		if running then
			return
		end
		running = true
		while true do
			local left = (tonumber(source:GetAttribute(attribute)) or 0) - workspace:GetServerTimeNow()
			if left <= 0 then
				break
			end
			label.Visible = true
			label.Text = text(string.format("%d:%02d", left // 60, left % 60))
			task.wait(0.25)
		end
		label.Visible = false
		running = false
	end
	source:GetAttributeChangedSignal(attribute):Connect(watch)
	task.spawn(watch)
end

----------------------------------------------------------------------------------------------------
-- Hotbar : la lame équipée. Simple affichage : pas de menu des lames dans l'interface

local function buildHotbar(gui: ScreenGui)
	local cfg = Theme.Hud
	local holder = UIKit.frame(gui, "Hotbar", UDim2.fromOffset(cfg.Slot, cfg.Slot))
	holder.AnchorPoint = Vector2.new(0.5, 1)
	holder.Position = UDim2.fromScale(0.5, 1 - EDGE_Y)
	UIKit.autoScale(holder)
	local slot = UIKit.frame(holder, "Slot", UDim2.fromScale(1, 1), Theme.Colors.Ink)
	slot.BackgroundTransparency = 0.4
	UIKit.corner(slot, Theme.Corner.Tile)
	UIKit.stroke(slot, 3, nil, true)
	local scale = Instance.new("UIScale")
	scale.Parent = slot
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

-- L'un de ces écrans est-il affiché ?
local function anyShown(names: { string }): boolean
	for _, name in names do
		local gui = playerGui:FindFirstChild(name)
		if gui and gui:IsA("ScreenGui") and gui.Enabled then
			return true
		end
	end
	return false
end

local beginner = true -- à la dernière mise à jour

local function refreshVisibility()
	beginner = DataController:IsBeginner()
	local cinema = anyShown(CINEMA_SCREENS)
	local busy = cinema or UIController:IsBusy() -- les bandes arrivent avant que la caméra soit prise
	local open = UIController:Current()
	counters.Visible = not cinema
	-- Sucres d'orge : pendant l'event, sauf sur la bande de lancer (le panneau des baies prend sa place)
	local season = workspace:GetAttribute("Season") == CandyMachine.Season
	showCandy(season and not DataController:IsBeginner() and not anyShown(BOTTOM_SCREENS))
	for _, object in menus do
		-- Un menu ouvert recouvre le bas de l'écran ; « Mes animaux » recouvre la colonne de droite, et sur téléphone les
		-- icônes de la boutique aussi
		local covered = (object == hotbar and (open ~= nil or anyShown(BOTTOM_SCREENS)))
			or (object == rightColumn and (open == "Animals" or (open == "Shop" and UIKit.isPhone())))
		-- Tutoriel : Boutique, Index et Mes animaux sont là dès le début ; l'engrenage attend la fin
		local later = if object == gearRoot then DataController:InTutorial() else not DataController:IsLoaded()
		object.Visible = not busy and not covered and not (later and object ~= hotbar)
	end
	tiles.Flame.Slot.Visible = not DataController:InTutorial() -- sa flamme s'allume à la fin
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
		if gui:IsA("ScreenGui") and (table.find(BOTTOM_SCREENS, gui.Name) or table.find(CINEMA_SCREENS, gui.Name)) then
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

	local group = UIKit.frame(gui, "Stats", UDim2.fromOffset(440, cfg.Stat.Row * 2 + cfg.Stat.Gap))
	counters = group
	group.AnchorPoint = Vector2.new(0, 1)
	table.insert(edged, { Group = group, Side = 0, Y = 1 - EDGE_Y, Notch = cfg.NotchStats })
	UIKit.autoScale(group)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, cfg.Stat.Gap)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = group
	-- Sucres d'orge : seulement pendant l'event
	local candy = candyRow(group, 0)
	candy.Visible = false
	showCandy = function(on: boolean)
		candy.Visible = on
		group.Size = UDim2.fromOffset(440, (cfg.Stat.Row + cfg.Stat.Gap) * (if on then 3 else 2) - cfg.Stat.Gap)
	end
	local rangeRow = row(group, "Range", Theme.Colors.Range, 1)
	gear(rangeRow)
	-- x2 Range à durée limitée, puis chance offerte à tout le serveur (/luck)
	countdown(rangeRow, "Boost", cfg.Boost, Players.LocalPlayer, "BoostUntil", function(time: string)
		return `x{Products.BoostMult}  {time}`
	end)
	local cashRow = row(group, "Cash", Theme.Colors.Cash, 2)
	countdown(cashRow, "Luck", cfg.Luck, workspace, "LuckUntil", function(time: string)
		return Strings.get("Admin.Luck.Timer", { mult = workspace:GetAttribute("LuckMult"), time = time })
	end)

	local left = column(gui, "MenusLeft", 0, 2)
	menuTile(left, "Shop", "Shop", 1)
	menuTile(left, "Index", "Index", 2)
	rightColumn = column(gui, "MenusRight", 1, 2)
	menuTile(rightColumn, "Animals", "Animals", 1)
	menuTile(rightColumn, "Flame", "Daily", 2)
	buildHotbar(gui)
	watchEdges(gui)
end

-- Toutes les icônes et planches des menus, pour qu'un menu ouvert la première fois ne soit pas vide
local function preloadIcons()
	local images: { any } = {}
	for _, id in IconConfig.Images do
		if id ~= "" then
			table.insert(images, id)
		end
	end
	for _, sheet in IconConfig.Sheets do
		table.move(sheet.Images, 1, #sheet.Images, #images + 1, images)
	end
	Preloader.add(Loading.Order.Screen, images)
end

function HudController:Start()
	preloadIcons()
	local function loaded()
		setStat("Range", DataController:Get("Range"))
		setStat("Cash", DataController:Get("Cash"))
		refreshCandy()
		showBlade(CurrentBlade.get(Players.LocalPlayer).Id)
		markIndexSeen()
		refreshBadges()
		refreshVisibility()
	end
	DataController.Changed:Connect(function(key: string, value: any)
		if key == "Season" then
			refreshCandy()
		else
			setStat(key, value)
		end
		if key == "Animals" or key == "Index" then
			refreshBadges()
		elseif
			key == "TutorialStep" or ((key == "Range" or key == "Daily") and beginner ~= DataController:IsBeginner())
		then
			refreshVisibility()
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
	UIController.EngagedChanged:Connect(refreshVisibility)
	DailyController.Changed:Connect(function(ready: boolean)
		setBadge("Flame", ready)
	end)
	watchVisibility()
	workspace:GetAttributeChangedSignal("Season"):Connect(refreshVisibility)

	Net.event("Notify").OnClientEvent:Connect(function(message: any)
		if type(message) == "table" and type(message.key) == "string" then
			UIKit.Toast(Strings.get(message.key, message.vars), message.kind)
		end
	end)
end

return HudController
