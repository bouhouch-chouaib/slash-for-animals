--!strict
-- Affiche du panneau d'événements du lobby (doc 04 §3) : l'événement en cours ou le prochain, son compte à rebours et
-- sa barre, et une carte par animal, à la couleur de sa rareté. Quand l'un d'eux est dans le couloir, sa carte le dit.
-- Trois états : en attente (bleu nuit, animaux assombris, « SOON »), tout près de commencer (pastille orange qui bat),
-- en cours (aux couleurs de l'événement).
-- Le bois, la toile et le nuage sont construits par WorldBuilder/HubBoards. Mesures : Theme.Weather.Board.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Animals = require(ReplicatedStorage.Config.Animals)
local Theme = require(ReplicatedStorage.Config.Theme)
local Weather = require(ReplicatedStorage.Config.Weather)
local Strings = require(ReplicatedStorage.Shared.Strings)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))
local Icons = require(UI:WaitForChild("Icons"))
local Preview = require(UI:WaitForChild("Preview"))

export type State = { Event: string?, EndsAt: number, Next: string, NextAt: number, Cycle: number, Active: number }
type Board = { Update: (state: State, left: number) -> () }

local EventBoard = {}

local look = Theme.Weather.Board
local LEFT, SINE = Enum.TextXAlignment.Left, Enum.EasingStyle.Sine
local board: Board? = nil
local shownGui: SurfaceGui? = nil -- l'affiche posée en ce moment

local function clockText(seconds: number): string
	local left = math.max(math.ceil(seconds), 0)
	return string.format("%d:%02d", left // 60, left % 60)
end

-- Va-et-vient sans fin ; s'arrête tout seul quand l'objet est détruit
local function sway(object: Instance, seconds: number, goals: { [string]: any })
	TweenService:Create(object, TweenInfo.new(seconds, SINE, Enum.EasingDirection.InOut, -1, true), goals):Play()
end

-- Pastille de couleur, texte au milieu ; `dot` : un voyant blanc qui bat, à gauche du texte
local function chip(parent: Instance, text: string, width: number, colorHex: string, dot: boolean): Frame
	local cfg = look.Chip
	local room = if dot then cfg.Height * 0.7 else 0
	local size, wide = UIKit.fitText(text, cfg.Text, 20, width - cfg.Pad * 2 - room)
	local plate = UIKit.Plate(parent, "Chip", wide + cfg.Pad * 2 + room, cfg.Height, colorHex, cfg.Height / 2)
	local label = UIKit.chunkyLabel({
		Name = "Text",
		Text = text,
		TextSize = size,
		Size = UDim2.new(1, -room, 1, 0),
		Parent = plate,
	})
	label.Position = UDim2.fromOffset(room, 0)
	label.ZIndex = 3
	if dot then
		local light = UIKit.frame(plate, "Dot", UDim2.fromOffset(room * 0.6, room * 0.6), "#FFFFFF")
		light.AnchorPoint = Vector2.new(0.5, 0.5)
		light.Position = UDim2.new(0, cfg.Pad + room * 0.2, 0.5, 0)
		light.ZIndex = 3
		UIKit.corner(light, 999)
		UIKit.stroke(light, 4, nil, true)
		sway(light, 0.6, { BackgroundTransparency = 0.75 })
	end
	return plate
end

-- Carte d'un animal : plaque de sa rareté, halo, animal, nom et rareté. Rend de quoi dire s'il est dans le couloir.
-- `waiting` : son événement n'a pas commencé, la carte est dans l'ombre
local function card(
	parent: Frame,
	guestId: string,
	x: number,
	height: number,
	waiting: boolean
): (Preview.View, (boolean) -> ())
	local cfg = look.Card
	local animal = Animals.ById[guestId]
	local plate = UIKit.Plate(parent, guestId, cfg.Width, height, Theme.RarityCard[animal.Rarity][1])
	plate.Position = UDim2.fromOffset(x, look.Pad)

	local stage = UIKit.frame(plate, "Animal", UDim2.fromOffset(cfg.Animal, cfg.Animal))
	stage.AnchorPoint = Vector2.new(0.5, 0)
	stage.Position = UDim2.new(0.5, 0, 0, cfg.Top)
	stage.ZIndex = 2
	UIKit.spot(stage)
	local view = Preview.animalThumb(stage, guestId, nil, cfg.Animal)
	if waiting then
		local shade = UIKit.frame(plate, "Shade", UDim2.fromScale(1, 1), look.Waiting.Dark)
		shade.BackgroundTransparency = look.Waiting.Shade
		shade.ZIndex = 2
		UIKit.corner(shade, Theme.Corner.Panel)
		stage.ZIndex = 1
		local soon = chip(plate, Strings.get("Weather.SoonShort"), cfg.Width, Theme.Buttons.idle.Fill, false)
		soon.AnchorPoint = Vector2.new(0.5, 0.5)
		soon.Position = UDim2.new(0.5, 0, 0, 2)
		soon.ZIndex = 5
	else
		sway(stage, cfg.Float.Seconds, { Position = stage.Position - UDim2.fromOffset(0, cfg.Float.Pixels) })
	end

	-- Socle sombre sous le nom : il se lit sur toutes les couleurs
	local base = UIKit.frame(plate, "Base", UDim2.new(1, 0, 0, cfg.Base), Theme.Colors.Ink)
	base.AnchorPoint = Vector2.new(0, 1)
	base.Position = UDim2.fromScale(0, 1)
	base.BackgroundTransparency = 0.25
	base.ZIndex = 3
	UIKit.corner(base, Theme.Corner.Panel)
	local name = Strings.get(`Animal.{guestId}`)
	local title = UIKit.chunkyLabel({
		Name = "Name",
		Text = name,
		TextSize = UIKit.fitText(name, cfg.Name, 24, cfg.Width - 24),
		Size = UDim2.new(1, 0, 0, cfg.Name * 1.2),
		Parent = base,
	})
	title.Position = UDim2.fromOffset(0, cfg.Base * 0.1)
	local rarity = UIKit.chunkyLabel({
		Name = "Rarity",
		Text = Strings.upper(Strings.get(`Rarity.{animal.Rarity}`)),
		TextSize = cfg.Rarity,
		Color = "#FFFFFF",
		Size = UDim2.new(1, 0, 0, cfg.Rarity * 1.2),
		Parent = base,
	})
	rarity.Position = UDim2.new(0, 0, 0.94, -cfg.Rarity * 1.2)
	-- Rareté à deux couleurs : de gauche à droite, comme dans l'Index
	local duo = Theme.RarityDuo[animal.Rarity]
	local front = rarity:FindFirstChild("Front")
	if front then
		UIKit.gradient(front, duo or Theme.RarityName[animal.Rarity], if duo then 0 else 90)
	end

	local here = chip(plate, Strings.get("Weather.InLane"), cfg.Width + 8, Theme.Buttons.buy.Fill, true)
	here.AnchorPoint = Vector2.new(0.5, 0.5)
	here.Position = UDim2.new(0.5, 0, 0, 2)
	here.ZIndex = 6
	local pop = Instance.new("UIScale")
	pop.Parent = here
	here.Visible = false
	return view,
		function(present: boolean)
			if present and not here.Visible then
				pop.Scale = 0
				UIKit.tween(pop, Theme.Motion.Open, { Scale = 1 }, Enum.EasingStyle.Back)
			end
			here.Visible = present
		end
end

local function build(panel: BasePart): Board
	local player = Players.LocalPlayer
	local old = panel:FindFirstChild("Label")
	if old and old:IsA("SurfaceGui") then
		old.Enabled = false
	end
	-- Posée depuis l'écran du joueur : un ViewportFrame (les animaux) ne se dessine pas sur un SurfaceGui du Workspace
	local gui = Instance.new("SurfaceGui")
	gui.Name = "WeatherBoard"
	gui.Face = Enum.NormalId.Front
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = look.PixelsPerStud
	gui.LightInfluence = 0
	gui.MaxDistance = look.MaxDistance
	gui.ResetOnSpawn = false
	gui.Adornee = panel
	gui.Parent = player:WaitForChild("PlayerGui")
	-- Une seule affiche à la fois : avec le streaming, le panneau repart quand on descend le couloir puis revient ;
	-- sans ça, l'ancienne affiche restait collée sur la même face que la nouvelle et les deux clignotaient
	if shownGui then
		shownGui:Destroy()
	end
	shownGui = gui
	local function gone()
		if not panel:IsDescendantOf(Workspace) then
			gui:Destroy()
		end
	end
	panel.AncestryChanged:Connect(gone)
	panel.Destroying:Once(function()
		gui:Destroy()
	end)
	local width, height = panel.Size.X * look.PixelsPerStud, panel.Size.Y * look.PixelsPerStud
	local pad = look.Pad
	local cards = look.Card.Width * 2 + look.Card.Gap
	local room = width - cards - pad * 3 -- colonne de gauche

	local shown = ""
	local content: Frame? = nil
	local time: TextLabel? = nil
	local bar: UIKit.GlossBar? = nil
	local views: { Preview.View } = {}
	local marks: { [string]: (boolean) -> () } = {}

	local function fill(state: State, near: boolean)
		for _, view in views do
			view:Destroy()
		end
		table.clear(views)
		table.clear(marks)
		if content then
			content:Destroy()
		end
		local id = state.Event or state.Next
		local event = Weather.ById[id]
		if not event then
			return
		end
		local active = state.Event ~= nil
		local box = UIKit.Plate(gui, "Content", width, height, if active then event.Colors.Main else look.Waiting.Main)
		content = box

		local status = chip(
			box,
			Strings.get(if active then "Weather.Now" elseif near then "Weather.Near" else "Weather.Waiting"),
			room,
			if active
				then Theme.Buttons.buy.Fill
				elseif near then Theme.Buttons.primary.Fill
				else Theme.Buttons.idle.Fill,
			active or near
		)
		status.Position = UDim2.fromOffset(pad, pad)
		status.ZIndex = 3

		local titleText = Strings.upper(Strings.get(`Weather.{id}`))
		local title = UIKit.chunkyLabel({
			Name = "Title",
			Text = titleText,
			TextSize = UIKit.fitText(titleText, look.Title, 40, room),
			XAlign = LEFT,
			Size = UDim2.fromOffset(room, look.Title * 1.15),
			Parent = box,
		})
		title.Position = UDim2.fromOffset(pad, look.TitleY)
		title.ZIndex = 3

		-- Cadre du compte à rebours, l'icône déborde à gauche
		local clock = UIKit.Well(box, "Clock", room, look.Clock.Height, true)
		clock.Position = UDim2.fromOffset(pad, look.Clock.Y)
		clock.ZIndex = 3
		clock.BackgroundTransparency = 0 -- affiche du lobby, pas un menu
		local icon = Icons.build(`Weather{id}`, look.Clock.Icon)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.new(0, look.Clock.Icon * 0.5, 0.5, 0)
		icon.ZIndex = 4
		icon.Parent = clock
		icon.Rotation = -6
		sway(icon, 1.6, { Rotation = 6 })
		local textX = look.Clock.Icon + 8
		local when = UIKit.chunkyLabel({
			Name = "When",
			Text = Strings.get(if active then "Weather.Left" else "Weather.In"),
			TextSize = look.Clock.When,
			Size = UDim2.new(1, -textX - pad, 0, look.Clock.When * 1.2),
			Parent = clock,
		})
		when.Position = UDim2.fromOffset(textX, 14)
		when.ZIndex = 4
		local digits = UIKit.chunkyLabel({
			Name = "Time",
			Text = "",
			TextSize = look.Clock.Time,
			Color = event.Colors.Light,
			Size = UDim2.fromOffset(0, look.Clock.Time),
			Parent = clock,
		})
		-- Roblox plafonne un texte à 100 px : l'échelle le pousse plus loin
		digits.AnchorPoint = Vector2.new(0.5, 1)
		digits.Position = UDim2.new(0.5, (textX - pad) / 2, 1, -8)
		local bigger = Instance.new("UIScale")
		bigger.Scale = look.Clock.Zoom
		bigger.Parent = digits
		digits.ZIndex = 4
		time = digits

		local progress =
			UIKit.GlossBar(room, look.Bar.Height, if active then Theme.Buttons.buy.Fill else event.Colors.Main)
		progress.Root.Position = UDim2.fromOffset(pad, look.Bar.Y)
		progress.Root.ZIndex = 3
		progress.Root.Parent = box
		bar = progress

		for index, guest in event.Guests do
			local x = width - pad - cards + (index - 1) * (look.Card.Width + look.Card.Gap)
			local view, mark = card(box, guest.Id, x, height - pad * 2, not active)
			table.insert(views, view)
			marks[guest.Id] = mark
		end
	end

	return {
		Update = function(state: State, left: number)
			local near = state.Event == nil and left <= look.Waiting.Near
			local key = `{state.Event or "-"}/{state.Next}/{near}`
			if key ~= shown then
				shown = key
				fill(state, near)
			end
			if time then
				time.Text = clockText(left)
			end
			if bar then
				-- Pendant l'événement elle se vide, avant lui elle se remplit
				if state.Event then
					bar:Set(left, state.Active, "")
				else
					local calm = state.Cycle - state.Active
					bar:Set(calm - left, calm, Strings.get("Weather.Every", { n = state.Cycle // 60 }))
				end
			end
			local guest = Workspace:GetAttribute("WeatherGuest")
			for id, mark in marks do
				mark(id == guest)
			end
		end,
	}
end

-- Le panneau peut arriver après le joueur (streaming), et repartir
function EventBoard.start()
	-- À l'arrivée du joueur la police n'est pas encore là : mesurées trop tôt, les pastilles seraient trop étroites.
	-- Cette mesure attend son chargement
	local params = Instance.new("GetTextBoundsParams")
	params.Text = "A"
	params.Font = Theme.Fonts.Shop
	params.Size = look.Chip.Text
	pcall(TextService.GetTextBoundsAsync, TextService, params)
	-- Le modèle lui-même peut repartir et revenir : on suit tout le dossier des panneaux
	local boards = Workspace:WaitForChild("Hub"):WaitForChild("Boards")
	local function try(child: Instance)
		local model = child.Parent
		if child.Name == "Panel" and child:IsA("BasePart") and model and model.Name == "EventBoard" then
			board = build(child)
		end
	end
	boards.DescendantAdded:Connect(try)
	local model = boards:WaitForChild("EventBoard")
	local panel = model:FindFirstChild("Panel")
	if panel and not shownGui then
		try(panel)
	end
end

-- À chaque seconde
function EventBoard.update(state: State, left: number)
	if board then
		board.Update(state, left)
	end
end

return EventBoard
