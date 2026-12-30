--!strict
-- Page « Quêtes 2027 » du menu de Kitsu (doc 14 §11, Config/NewYear) : une frise qu'on descend. Une carte par quête (image,
-- titre, phrase, compteur), les réussies d'abord ; après la 2e, la 4e, la 6e et la 8e, la récompense. À droite, toujours en
-- vue, les deux grosses récompenses : l'épée et les animaux de 2027. Posée par UIController/Quests à la place des quêtes du
-- jour. Mesures : Theme.NewYear.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Boss = require(ReplicatedStorage.Config.Boss)
local NewYear = require(ReplicatedStorage.Config.NewYear)
local Theme = require(ReplicatedStorage.Config.Theme)
local NewYearMath = require(ReplicatedStorage.Shared.NewYearMath)
local SeasonModels = require(ReplicatedStorage.Shared.SeasonModels)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.Parent.DataController)

local AnimalRow = require(script.Parent.AnimalRow)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Icons = require(UI:WaitForChild("Icons"))
local Preview = require(UI:WaitForChild("Preview"))
local UIKit = require(UI:WaitForChild("UIKit"))

export type Page = {
	Root: Frame,
	Refresh: () -> (),
	Time: TextLabel?, -- téléphone : le temps qui reste, quand Kitsu n'est pas là pour le dire
	Focus: () -> (), -- la frise s'arrête sur la récompense à prendre, ou sur la première quête à faire
}

local Page = {}

-- Où en est ce joueur : sa sauvegarde, résolutions tenues, récompense à prendre
function Page.state(): (NewYearMath.Save?, number, number?)
	local save = DataController:Get("NewYear")
	if type(save) ~= "table" then
		return nil, 0, nil
	end
	return save, NewYearMath.done(save, NewYear.Quests), NewYearMath.claimable(save, NewYear.Quests, NewYear.Steps)
end

-- Une récompense : la clé de son nom et de sa phrase (Strings « NewYear.Gift.<clé> »)
local function giftKey(step: NewYear.Step): string
	if step.Blade then
		return "Sword"
	elseif step.Pet then
		return if step.Pet == "Rarest" then "PetRare" else "Pet"
	end
	return "Slash"
end

local function egg(parent: Instance, size: number)
	if not Preview.egg(parent, Boss.EggLook, size) then
		Icons.build("Egg", size).Parent = parent
	end
end

-- L'image d'une quête : un animal, un morceau du Titan, ou une icône (aussi quand le modèle manque)
local function picture(parent: Instance, quest: NewYear.Quest, size: number)
	if quest.Animal then
		if quest.Storm then
			Preview.stormAnimal(parent, quest.Animal, size, Theme.NewYear.Storm)
		else
			Preview.animalThumb(parent, quest.Animal, quest.Mutation, size)
		end
		return
	end
	local model = if quest.Model then SeasonModels.build("NewYear", quest.Model, 8) else nil
	if model then
		Preview.model(parent, model, size)
	else
		Icons.build(quest.Icon, size).Parent = parent
	end
end

-- Quelques animaux de 2027, serrés l'un contre l'autre
local function pets(parent: Instance, size: number)
	for at, id in NewYear.Shown do
		local spread = (at - (#NewYear.Shown + 1) / 2) * size * 0.34
		local front = math.abs(spread) < 1
		local side = math.floor(size * 0.8)
		local pet = UIKit.frame(parent, id, UDim2.fromOffset(side, side))
		pet.AnchorPoint = Vector2.new(0.5, 0.5)
		pet.Position = UDim2.new(0.5, spread, if front then 0.6 else 0.38, 0)
		pet.ZIndex = if front then 2 else 1
		Preview.animalThumb(pet, id, nil, side)
	end
end

local function sentence(parent: Instance, text: string, size: number, room: Vector2): TextLabel
	local label = UIKit.label({
		Name = "Text",
		Text = text,
		TextSize = size,
		Font = Theme.Fonts.Button,
		XAlign = Enum.TextXAlignment.Left,
		Size = UDim2.fromOffset(room.X, room.Y),
		Parent = parent,
	})
	label.TextWrapped = true
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.ZIndex = 4
	return label
end

local function heading(parent: Instance, text: string, size: number, room: number): TextLabel
	local label = UIKit.chunkyLabel({
		Name = "Title",
		Text = text,
		TextSize = UIKit.fitText(text, size, 13, room),
		XAlign = Enum.TextXAlignment.Left,
		Color = Theme.Colors.Energy,
		Size = UDim2.fromOffset(room, size + 4),
		Parent = parent,
	})
	label.ZIndex = 4
	return label
end

-- `claim` : le joueur prend sa récompense ; rend la main quand le serveur a répondu
function Page.build(parent: Instance, width: number, height: number, claim: (button: GuiObject) -> ()): Page
	local cfg = if UIKit.isPhone() then Theme.NewYear.Phone else Theme.NewYear.Full
	local colors = Theme.NewYear
	local quests, steps = NewYear.Quests, NewYear.Steps
	local root = UIKit.frame(parent, "NewYearQuest", UDim2.fromOffset(width, height))

	------------------------------------------------------------------------------------------------
	-- La frise

	local listWidth = width - cfg.Side - cfg.Gap
	local list = AnimalRow.list(root, UDim2.fromOffset(listWidth, height))
	list.Name = "Timeline"
	for _, item in list:GetChildren() do
		item:Destroy() -- les cartes changent de place : rangées à la main
	end
	list.AutomaticCanvasSize = Enum.AutomaticSize.None
	local cardX = cfg.Node + cfg.Gap
	local cardWidth = listWidth - cardX - cfg.Bar

	-- Place de chaque quête, de haut en bas, et de la récompense qui suit la dernière de chaque palier
	local questY: { number }, giftY: { number } = {}, {}
	local y = 3
	for slot = 1, #quests do
		questY[slot] = y
		y += cfg.Card + cfg.Gap
		for index, step in steps do
			if step.Done == slot then
				giftY[index] = y
				y += cfg.Gift + cfg.Gap
			end
		end
	end
	list.CanvasSize = UDim2.fromOffset(0, y)

	local roadTop = questY[1] + cfg.Card / 2
	local road = UIKit.frame(
		list,
		"Road",
		UDim2.fromOffset(cfg.Road, giftY[#steps] + cfg.Gift / 2 - roadTop),
		Theme.Colors.Track
	)
	road.AnchorPoint = Vector2.new(0.5, 0)
	road.Position = UDim2.fromOffset(cfg.Node / 2 + 4, roadTop)
	UIKit.corner(road, 999)
	UIKit.stroke(road, 4, nil, true)
	local walked = UIKit.frame(road, "Walked", UDim2.fromScale(1, 0), colors.Bar)
	UIKit.corner(walked, 999)

	-- `text` : un numéro, ou l'icône d'un coffre (Config/Icons), plus gros que la pastille
	local function node(name: string, middle: number, text: string): (boolean) -> ()
		local disc = UIKit.frame(list, name, UDim2.fromOffset(cfg.Node, cfg.Node), Theme.Colors.Track)
		disc.AnchorPoint = Vector2.new(0.5, 0.5)
		disc.Position = UDim2.fromOffset(cfg.Node / 2 + 4, middle)
		disc.ZIndex = 3
		UIKit.corner(disc, 999)
		UIKit.stroke(disc, 4, nil, true)
		local number: GuiObject
		if tonumber(text) then
			number = UIKit.chunkyLabel({
				Name = "Number",
				Text = text,
				TextSize = math.floor(cfg.Node * 0.6),
				Size = UDim2.fromScale(1, 1),
				Parent = disc,
			})
		else
			number = Icons.build(text, math.floor(cfg.Node * 1.35))
			UIKit.center(number, 0.5, 0.5)
			number.Parent = disc
		end
		local check = UIKit.checkMark(disc, cfg.Node)
		check.ZIndex = 3
		return function(done: boolean)
			number.Visible = not done
			check.Visible = done
		end
	end

	-- Une quête
	local marks: { (done: boolean) -> () } = {}
	for slot in quests do
		marks[slot] = node(`Node{slot}`, questY[slot] + cfg.Card / 2, tostring(slot))
	end
	local cards: { (save: NewYearMath.Save?, slot: number) -> () } = {}
	for index, quest in quests do
		local card = UIKit.frame(list, quest.Id, UDim2.fromOffset(cardWidth, cfg.Card))
		local plate = UIKit.Plate(card, "Plate", cardWidth, cfg.Card, colors.Cards[quest.Family])
		local lit = UIKit.Plate(card, "Lit", cardWidth, cfg.Card, colors.Kept)
		local side = cfg.Card - 8
		local window = UIKit.frame(card, "Window", UDim2.fromOffset(side, side))
		window.Position = UDim2.fromOffset(4, 4)
		window.ZIndex = 3
		window.ClipsDescendants = true
		UIKit.burst(window, side * 1.5, 0.5, 0.35)
		-- Un modèle laisse du vide autour de lui : son cadre déborde
		local size = math.floor(side * (if quest.Animal or quest.Model then colors.Zoom else colors.IconZoom))
		local holder = UIKit.frame(window, "Picture", UDim2.fromOffset(size, size))
		UIKit.center(holder, 0.5, 0.5)
		holder.ZIndex = 2
		picture(holder, quest, size)

		local left = side + 14
		local room = cardWidth - left - 14
		local title = heading(card, Strings.get(`NewYear.Quest.{quest.Id}`), cfg.Title, room)
		title.Position = UDim2.fromOffset(left, cfg.Top)
		local lineTop = cfg.Card - cfg.Line - cfg.Top - 4
		local textTop = cfg.Top + cfg.Title + 6
		local text = sentence(
			card,
			Strings.get(`NewYear.Quest.{quest.Id}.Text`, {
				n = quest.Goal,
				min = math.floor(Boss.Portal.Period / 60),
			}),
			cfg.Text,
			Vector2.new(room, lineTop - textTop - 2)
		)
		text.Position = UDim2.fromOffset(left, textTop)
		local bar = UIKit.ProgressBar(room, cfg.Line, colors.Bar)
		bar.Root.Position = UDim2.fromOffset(left, lineTop)
		bar.Root.ZIndex = 4
		bar.Root.Parent = card
		local value = bar.Root:FindFirstChild("Value") :: TextLabel
		value.TextSize = math.floor(cfg.Line * 0.78)
		cards[index] = function(save: NewYearMath.Save?, slot: number)
			local count, done = NewYearMath.countOf(save, quest), NewYearMath.isDone(save, quest)
			card.Position = UDim2.fromOffset(cardX, questY[slot])
			plate.Visible = not done
			lit.Visible = done
			bar:Set(
				count,
				quest.Goal,
				if done
					then Strings.get("NewYear.Kept")
					else Strings.get("Format.Fraction", { a = count, b = quest.Goal })
			)
		end
	end

	-- Une récompense
	local busy = false
	local tiles: { (state: string) -> () } = {}
	for index, step in steps do
		local tile = UIKit.frame(list, `Step{index}`, UDim2.fromOffset(cardWidth, cfg.Gift))
		tile.Position = UDim2.fromOffset(cardX, giftY[index])
		local mark = node(`Gift{index}`, giftY[index] + cfg.Gift / 2, `Chest{step.Chest}`)
		local dark = UIKit.Well(tile, "Dark", cardWidth, cfg.Gift, true)
		dark.BackgroundTransparency = 0
		local rim = dark:FindFirstChild("Line")
		local stroke = rim and rim:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = UIKit.hex(colors.Ready)
		end
		local gold = UIKit.Plate(tile, "Ready", cardWidth, cfg.Gift, colors.Ready)
		local side = cfg.Gift - 8
		local holder = UIKit.frame(tile, "Icon", UDim2.fromOffset(side, side))
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.fromOffset(4 + side / 2, cfg.Gift / 2)
		holder.ZIndex = 3
		local pop = Instance.new("UIScale")
		pop.Parent = holder
		if step.Blade then
			local room = Vector2.new(side, side) * colors.SwordZoom
			local frame = UIKit.frame(holder, "Blade", UDim2.fromOffset(room.X, room.Y))
			UIKit.center(frame, 0.5, 0.5)
			Preview.bladeProfile(frame, step.Blade, room, Preview.bladeRadius({ step.Blade }), -45)
		elseif step.Pet == "Any" then
			pets(holder, side * 0.78)
		elseif step.Pet then
			egg(holder, side)
		else
			Icons.build("Clover", side).Parent = holder
		end

		local left = side + 14
		local room = cardWidth - left - cfg.Take.X - 24
		local key = giftKey(step)
		local name = if step.Blade
			then Strings.get(`Blade.{step.Blade}`)
			else Strings.get(`NewYear.Gift.{key}`, { n = step.LuckySlash or 1 })
		local detail = Strings.get(`NewYear.Gift.{key}.Text`)
		local block = cfg.Title + 6 + cfg.Text * 2 + 6
		local title = heading(tile, name, cfg.Title, room)
		title.Position = UDim2.fromOffset(left, (cfg.Gift - block) / 2)
		local text = sentence(tile, detail, cfg.Text, Vector2.new(room, cfg.Text * 2 + 8))
		text.Position = UDim2.fromOffset(left, (cfg.Gift - block) / 2 + cfg.Title + 6)

		-- À droite : ce qui manque, puis le bouton
		local missing = UIKit.chunkyLabel({
			Name = "Missing",
			TextSize = cfg.Title,
			Size = UDim2.fromOffset(cfg.Take.X, cfg.Take.Y),
			Parent = tile,
		})
		missing.AnchorPoint = Vector2.new(1, 0.5)
		missing.Position = UDim2.new(1, -12, 0.5, 0)
		missing.ZIndex = 4
		local check = UIKit.checkMark(tile, cfg.Check)
		check.AnchorPoint = Vector2.new(0.5, 0.5)
		check.Position = UDim2.new(1, -12 - cfg.Take.X / 2, 0.5, 0)
		check.ZIndex = 6
		local button = UIKit.Button("buy", Strings.get("Season.Take"), cfg.Take.X, cfg.Take.Y)
		button.Root.Name = "Take"
		button.Root.AnchorPoint = Vector2.new(1, 0.5)
		button.Root.Position = UDim2.new(1, -12, 0.5, 0)
		button.Root.ZIndex = 6
		button.Root.Parent = tile
		button.Face.Activated:Connect(function()
			if not busy then
				busy = true
				claim(button.Root)
				busy = false
			end
		end)
		local beat = TweenService:Create(
			pop,
			TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Scale = 1.1 }
		)
		local shown = ""
		tiles[index] = function(state: string)
			missing.Text =
				Strings.get("Format.Fraction", { a = math.min(select(2, Page.state()), step.Done), b = step.Done })
			if state == shown then
				return
			end
			shown = state
			local ready = state == "ready"
			dark.Visible = not ready
			gold.Visible = ready
			title.TextColor3 = UIKit.hex(if ready then Theme.Colors.WarmWhite else Theme.Colors.Energy) -- sur l'or
			button.Root.Visible = ready
			missing.Visible = state == "next"
			check.Visible = state == "taken"
			mark(state == "taken")
			if ready then
				beat:Play()
			else
				beat:Cancel()
				pop.Scale = 1
			end
		end
	end

	------------------------------------------------------------------------------------------------
	-- Les deux grosses récompenses, toujours en vue

	local views: { Preview.View } = {}
	local shows: { (count: number, claimed: number) -> () } = {}
	local function show(
		name: string,
		top: number,
		tall: number,
		title: string,
		plateColor: string,
		wanted: { number }
	): Frame
		local plate = UIKit.Plate(root, name, cfg.Side, tall, plateColor)
		plate.Position = UDim2.fromOffset(width - cfg.Side, top)
		plate.ClipsDescendants = true
		UIKit.burst(plate, cfg.Side * 1.5, 0.45, 0.35)
		local label = UIKit.chunkyLabel({
			Name = "Title",
			Text = title,
			TextSize = UIKit.fitText(title, cfg.Title + 2, 13, cfg.Side - 20),
			Color = Theme.Colors.Energy,
			Size = UDim2.new(1, 0, 0, cfg.Title + 8),
			Parent = plate,
		})
		label.Position = UDim2.fromOffset(0, 8)
		label.ZIndex = 4
		local bar = UIKit.ProgressBar(cfg.Side - 24, cfg.Line, colors.Bar)
		bar.Root.AnchorPoint = Vector2.new(0.5, 1)
		bar.Root.Position = UDim2.new(0.5, 0, 1, -12)
		bar.Root.ZIndex = 4
		bar.Root.Parent = plate
		table.insert(shows, function(count: number, claimed: number)
			-- La prochaine récompense de cette sorte
			local step = steps[wanted[#wanted]]
			local done = true
			for _, index in wanted do
				if index > claimed then
					step, done = steps[index], false
					break
				end
			end
			bar:Set(
				math.min(count, step.Done),
				step.Done,
				if done
					then Strings.get("NewYear.Owned")
					else Strings.get("NewYear.Toward", { n = math.min(count, step.Done), max = step.Done })
			)
		end)
		local stage = UIKit.frame(plate, "Stage", UDim2.new(1, 0, 1, -(cfg.Title + 16) - (cfg.Line + 20)))
		stage.Position = UDim2.fromOffset(0, cfg.Title + 16)
		stage.ZIndex = 3
		return stage
	end

	local clock: number? = (cfg :: any).Clock
	local tall = height - (if clock then clock + cfg.Gap else 0)
	local swordTall = math.floor((tall - cfg.Gap) * colors.SwordShare)
	local petTall = tall - cfg.Gap - swordTall
	local rest = cfg.Title + 16 + cfg.Line + 20
	local bladeSteps: { number }, petSteps: { number } = {}, {}
	for index, step in steps do
		if step.Blade then
			table.insert(bladeSteps, index)
		elseif step.Pet then
			table.insert(petSteps, index)
		end
	end
	local bladeId = steps[bladeSteps[1]].Blade :: string
	local stage = show("Sword", 0, swordTall, Strings.get("NewYear.Sword"), colors.Side, bladeSteps)
	local room = Vector2.new(cfg.Side, swordTall - rest) * colors.SwordZoom
	local frame = UIKit.frame(stage, "Blade", UDim2.fromOffset(room.X, room.Y))
	UIKit.center(frame, 0.5, 0.5)
	table.insert(views, Preview.bladeProfile(frame, bladeId, room, Preview.bladeRadius({ bladeId }), colors.Tilt))
	stage = show("Pets", swordTall + cfg.Gap, petTall, Strings.get("NewYear.Pets"), colors.PetSide, petSteps)
	local side = math.min(petTall - rest, cfg.Side * 0.72) * 1.1
	local herd = UIKit.frame(stage, "Animals", UDim2.fromOffset(side, side))
	UIKit.center(herd, 0.5, 0.5)
	pets(herd, side)
	local time: TextLabel? = nil
	if clock then
		local well = UIKit.Well(root, "Clock", cfg.Side, clock, true)
		well.Position = UDim2.fromOffset(width - cfg.Side, height - clock)
		local label = UIKit.chunkyLabel({
			Name = "Time",
			Text = "",
			TextSize = cfg.Text,
			Color = Theme.Colors.Energy,
			Size = UDim2.fromScale(1, 1),
			Parent = well,
		})
		label.ZIndex = 4
		time = label
	end

	------------------------------------------------------------------------------------------------

	local function refresh()
		local save, count, ready = Page.state()
		-- Les réussies en haut, dans l'ordre de Config ; les autres à la suite
		local kept, open = 0, count
		for index, quest in quests do
			local slot
			if NewYearMath.isDone(save, quest) then
				kept += 1
				slot = kept
			else
				open += 1
				slot = open
			end
			cards[index](save, slot)
		end
		for slot, mark in marks do
			mark(slot <= count)
		end
		UIKit.tween(walked, 0.3, {
			Size = UDim2.new(1, 0, 0, if count > 0 then questY[count] + cfg.Card / 2 - roadTop + cfg.Node / 2 else 0),
		})
		local claimed = if save then save.Claimed else 0
		for index in steps do
			tiles[index](if index <= claimed then "taken" elseif index == ready then "ready" else "next")
		end
		for _, set in shows do
			set(count, claimed)
		end
	end
	local function focus()
		local _, count, ready = Page.state()
		local at = if ready then giftY[ready] - cfg.Card / 2 else questY[math.min(count + 1, #quests)]
		-- La liste défile en pixels de l'écran, la maquette est réduite ou agrandie (UIKit.autoScale)
		local scale = list.AbsoluteSize.Y / height
		list.CanvasPosition = Vector2.new(0, math.max(at - 6, 0) * scale)
	end
	root:GetPropertyChangedSignal("Visible"):Connect(function()
		for _, view in views do
			view:SetSpinning(root.Visible)
		end
	end)

	return { Root = root, Refresh = refresh, Focus = focus, Time = time }
end

return Page
