--!strict
-- Barre d'icônes de la boutique (doc 04 §4.2, mesures dans Theme.Shop.Tabs), collée dehors au bord droit de la fenêtre :
-- une icône par section, sans case. Un clic la fait rebondir dans une gerbe d'étincelles et glisse la liste jusqu'à la
-- section ; celle qu'on regarde a la sienne plus grande, qui flotte devant des rayons dorés qui tournent.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local ShopConfig = require(ReplicatedStorage.Config.Shop)
local Theme = require(ReplicatedStorage.Config.Theme)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Icons = require(UI:WaitForChild("Icons"))
local Preview = require(UI:WaitForChild("Preview"))
local UIKit = require(UI:WaitForChild("UIKit"))

-- `Head` : premier objet de la section dans la liste ; caché, son bouton l'est aussi (pack de départ terminé)
export type Entry = { Id: string, Tab: ShopConfig.Tab, Head: GuiObject }
export type Tabs = {
	Show: (id: string) -> (), -- va à cette section sans glisser
	Refresh: () -> (), -- les sections visibles ont changé
	Rest: () -> (), -- boutique fermée : plus rien ne bouge
}

type Button = {
	Root: TextButton, -- toute la place de l'icône se touche, même autour du dessin
	Light: (on: boolean) -> (),
	Pop: () -> (),
}
type Item = { Entry: Entry, Button: Button }

local SAME = 4 -- px : la liste n'a pas bougé depuis l'arrivée

local ShopTabs = {}

-- Une icône seule, sans case : l'œuf en 3D ou l'image, un petit texte dans le coin, et ses effets
local function button(tab: ShopConfig.Tab, size: number): Button
	local cfg = Theme.Shop.Tabs
	local still = GuiService.ReducedMotionEnabled
	local root = Instance.new("TextButton")
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(size, size)

	local function picture(name: string, image: string, share: number, color: string): ImageLabel
		local label = Instance.new("ImageLabel")
		label.Name = name
		label.BackgroundTransparency = 1
		label.Image = image
		label.ImageColor3 = UIKit.hex(color)
		label.ImageTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.5)
		label.Size = UDim2.fromScale(share, share)
		label.Parent = root
		return label
	end
	local rays = picture("Rays", Theme.Images.CardBurst, cfg.Rays.Size, cfg.Rays.Color)

	local art = UIKit.frame(root, "Art", UDim2.fromOffset(size, size))
	UIKit.center(art, 0.5, 0.5)
	art.ZIndex = 2
	local scale = Instance.new("UIScale")
	scale.Scale = cfg.Scale.Idle
	scale.Parent = art
	local egg = if tab.Egg then Preview.egg(art, tab.Egg, size * cfg.Egg.Size) else nil
	if egg then
		-- Plus haut que large : agrandi pour que sa coquille ait la largeur des autres icônes, et éclairé à plein
		egg.Frame.AnchorPoint = Vector2.new(0.5, 0.5)
		egg.Frame.Position = UDim2.fromScale(0.5, cfg.Egg.Y)
		egg.Frame.Size = UDim2.fromScale(cfg.Egg.Size, cfg.Egg.Size)
		egg.Frame.Ambient = UIKit.hex(cfg.Egg.Light)
	else
		Icons.build(tab.Icon or "Egg", size).Parent = art -- œuf absent de la place : l'icône d'œuf
	end
	if tab.Text then
		local label = UIKit.chunkyLabel({
			Name = "Text",
			Text = tab.Text,
			TextSize = math.floor(size * cfg.Text),
			XAlign = Enum.TextXAlignment.Right,
			Size = UDim2.new(1, 0, 0, size * cfg.Text),
			Parent = art,
		})
		label.AnchorPoint = Vector2.new(0, 1)
		label.Position = UDim2.fromScale(0, 1)
		label.ZIndex = 3
	end

	local on, over = false, false
	local moves: { Tween } = {} -- tant qu'elle est allumée : elle flotte, ses rayons tournent
	local function rest()
		local goal = if on then cfg.Scale.Lit elseif over then cfg.Scale.Over else cfg.Scale.Idle
		UIKit.tween(scale, cfg.Seconds, { Scale = goal }, Enum.EasingStyle.Back)
		UIKit.tween(art, cfg.Seconds, { Rotation = if over then cfg.Lean else 0 }, Enum.EasingStyle.Back)
	end

	local made = { Root = root } :: Button

	function made.Light(now: boolean)
		if now == on then
			return
		end
		on = now
		root.ZIndex = if on then 0 else 1 -- ses rayons passent derrière les voisines
		rest()
		UIKit.tween(rays, cfg.Seconds, { ImageTransparency = if on then 0 else 1 })
		for _, move in moves do
			move:Cancel()
		end
		table.clear(moves)
		if egg then
			egg:SetSpinning(on and not still) -- il remue par à-coups, comme s'il allait éclore
		end
		local middle = UDim2.fromScale(0.5, 0.5)
		art.Position = middle
		if not on or still then
			return
		end
		local bob = TweenInfo.new(cfg.Bob.Seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		local turn = TweenInfo.new(cfg.Rays.Seconds, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1)
		rays.Rotation = 0
		table.insert(moves, TweenService:Create(art, bob, { Position = middle - UDim2.fromScale(0, cfg.Bob.Share) }))
		table.insert(moves, TweenService:Create(rays, turn, { Rotation = 360 }))
		for _, move in moves do
			move:Play()
		end
	end

	-- Au clic : elle s'écrase, rebondit en grand, et jette des étincelles
	function made.Pop()
		scale.Scale = cfg.Scale.Press
		art.Rotation = -cfg.Lean
		UIKit.tween(scale, cfg.Pop, { Scale = if on then cfg.Scale.Lit else cfg.Scale.Over }, Enum.EasingStyle.Elastic)
		UIKit.tween(art, cfg.Pop, { Rotation = 0 }, Enum.EasingStyle.Elastic)
		if still then
			return
		end
		local burst = cfg.Burst
		for index = 1, burst.Count do
			local angle = (index + math.random() * 0.6) / burst.Count * math.pi * 2
			local grain = picture(
				"Spark",
				Theme.Images.Sparkle,
				burst.Size * (0.7 + math.random() * 0.6),
				burst.Colors[index % #burst.Colors + 1]
			)
			grain.ImageTransparency = 0
			grain.ZIndex = 3
			-- Du bord de l'icône vers le dehors ; elle ne rétrécit qu'à la fin, sinon on ne la voit pas
			local way = Vector2.new(math.cos(angle), math.sin(angle))
			local from, to = way * burst.From, way * burst.Reach
			grain.Position = UDim2.fromScale(0.5 + from.X, 0.5 + from.Y)
			UIKit.tween(grain, burst.Seconds, { Position = UDim2.fromScale(0.5 + to.X, 0.5 + to.Y), Rotation = 120 })
			local tween = UIKit.tween(
				grain,
				burst.Seconds,
				{ Size = UDim2.fromScale(0, 0) },
				Enum.EasingStyle.Cubic,
				Enum.EasingDirection.In
			)
			tween.Completed:Connect(function()
				grain:Destroy()
			end)
		end
	end

	root.MouseEnter:Connect(function()
		over = true
		rest()
		UIKit.playSound("ui_hover")
	end)
	root.MouseLeave:Connect(function()
		over = false
		rest()
	end)
	root.MouseButton1Down:Connect(function()
		UIKit.tween(scale, 0.06, { Scale = cfg.Scale.Press })
	end)
	return made
end

-- `entries` : dans l'ordre de la liste, du haut vers le bas
function ShopTabs.attach(window: GuiObject, list: ScrollingFrame, entries: { Entry }): Tabs
	local cfg = Theme.Shop.Tabs
	local look = if UIKit.isPhone() then cfg.Phone else cfg.Full

	local rail = UIKit.frame(window, "Tabs", UDim2.fromOffset(look.Size, 0))
	rail.AnchorPoint = Vector2.new(0, 0.5)
	rail.Position = UDim2.new(1, cfg.Away, 0.5, 0)
	rail.Active = true -- un clic entre deux boutons ne ferme pas la boutique
	local fit = Instance.new("UIScale")
	fit.Parent = rail
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, look.Gap)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = rail

	local items: { Item } = {}
	local lit: string? = nil
	local slide: Tween? = nil
	local pinned: { Id: string, Y: number }? = nil -- section demandée : elle reste allumée tant qu'il ne défile pas

	local function bottom(): number
		return math.max(0, list.AbsoluteCanvasSize.Y - list.AbsoluteWindowSize.Y)
	end

	-- Place de la section dans la liste ; 0 pour la première
	local function top(item: Item): number
		for _, other in items do
			if other.Entry.Head.Visible then
				if other == item then
					return 0
				end
				break
			end
		end
		return item.Entry.Head.AbsolutePosition.Y - list.AbsolutePosition.Y + list.CanvasPosition.Y
	end

	local function light(id: string?)
		if id == lit then
			return
		end
		lit = id
		for _, item in items do
			item.Button.Light(item.Entry.Id == id)
		end
	end

	-- La section qu'on regarde : la dernière commencée au-dessus d'une ligne un peu sous le haut de la liste
	local function watch()
		if slide then
			return
		end
		local y = list.CanvasPosition.Y
		local pin = pinned
		if pin then
			if math.abs(y - pin.Y) <= SAME then
				return
			end
			pinned = nil
		end
		local line = y + list.AbsoluteWindowSize.Y * cfg.Line
		local atBottom = bottom() > 0 and y >= bottom() - SAME
		local seen: string? = nil
		for _, item in items do
			if item.Entry.Head.Visible and (atBottom or not seen or top(item) <= line) then
				seen = item.Entry.Id
			end
		end
		light(seen)
	end

	local function stop()
		local running = slide
		if running then
			slide = nil
			running:Cancel()
		end
	end

	local function go(item: Item, now: boolean?)
		stop()
		local y = math.clamp(top(item), 0, bottom())
		pinned = { Id = item.Entry.Id, Y = y }
		light(item.Entry.Id)
		if now or GuiService.ReducedMotionEnabled then
			list.CanvasPosition = Vector2.new(0, y)
			return
		end
		local tween = UIKit.tween(
			list,
			cfg.Slide,
			{ CanvasPosition = Vector2.new(0, y) },
			Enum.EasingStyle.Quint,
			Enum.EasingDirection.Out
		)
		slide = tween
		tween.Completed:Connect(function()
			if slide == tween then
				slide = nil
			end
		end)
	end

	for index, entry in entries do
		local made = button(entry.Tab, look.Size)
		made.Root.Name = entry.Id
		made.Root.LayoutOrder = index
		made.Root.Parent = rail
		local item = { Entry = entry, Button = made }
		table.insert(items, item)
		made.Root.Activated:Connect(function()
			UIKit.playSound("ui_click")
			go(item)
			made.Pop()
		end)
	end

	list:GetPropertyChangedSignal("CanvasPosition"):Connect(watch)
	-- Il reprend la main pendant que la liste glisse : elle s'arrête
	local function takeOver(input: InputObject)
		if
			slide
			and (
				input.UserInputType == Enum.UserInputType.MouseWheel
				or input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			)
		then
			stop()
			watch()
		end
	end
	UserInputService.InputBegan:Connect(takeOver)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			takeOver(input)
		end
	end)

	return {
		Rest = function()
			pinned = nil
			light(nil)
		end,
		Show = function(id: string)
			for _, item in items do
				if item.Entry.Id == id and item.Entry.Head.Visible then
					go(item, true)
				end
			end
		end,
		Refresh = function()
			local count = 0
			for _, item in items do
				item.Button.Root.Visible = item.Entry.Head.Visible
				if item.Button.Root.Visible then
					count += 1
				end
			end
			local height = count * (look.Size + look.Gap) - look.Gap
			rail.Size = UDim2.fromOffset(look.Size, height)
			fit.Scale = math.min(1, look.Length / height)
			watch()
		end,
	}
end

return ShopTabs
