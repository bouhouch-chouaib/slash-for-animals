--!strict
-- Quêtes du jour (doc 04 §4.10) : ouvert en parlant à Kitsu. À gauche, Kitsu et sa bulle, avec le temps qui reste ;
-- en haut, le chemin des quatre coffres et ce qu'ils contiennent ; dessous, les trois quêtes du coffre en cours.
-- Pendant l'event de Noël, le Père Noël prend sa place et deux onglets s'ajoutent dans le bandeau : la quête de Noël
-- (SeasonQuest) et les quêtes du jour. Pendant le Nouvel An, c'est le Professeur Minuit, et le premier onglet est
-- celui des quêtes 2027 (NewYearQuest).
-- Mesures : Theme.Quests, Theme.SeasonQuest, Theme.NewYear.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local QuestGiver = require(ReplicatedStorage.Config.QuestGiver)
local QuestConfig = require(ReplicatedStorage.Config.Quests)
local Gifts = require(ReplicatedStorage.Config.Gifts)
local NewYear = require(ReplicatedStorage.Config.NewYear)
local Season = require(ReplicatedStorage.Config.Season)
local Sleigh = require(ReplicatedStorage.Config.Sleigh)
local Theme = require(ReplicatedStorage.Config.Theme)
local Zones = require(ReplicatedStorage.Config.Zones)
local QuestMath = require(ReplicatedStorage.Shared.QuestMath)
local SeasonModels = require(ReplicatedStorage.Shared.SeasonModels)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.Parent.DataController)
local PurchaseController = require(script.Parent.Parent.PurchaseController)
local QuestController = require(script.Parent.Parent.QuestController)
local AnimalRow = require(script.Parent.AnimalRow)
local NewYearQuest = require(script.Parent.NewYearQuest)
local OddsPanel = require(script.Parent.OddsPanel)
local SeasonQuest = require(script.Parent.SeasonQuest)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Format = require(UI:WaitForChild("Format"))
local Icons = require(UI:WaitForChild("Icons"))
local Preview = require(UI:WaitForChild("Preview"))
local UIKit = require(UI:WaitForChild("UIKit"))

-- Icône d'une sorte de quête (CatchZone montre son biome)
local KIND_ICONS: { [string]: string } = {
	Catch = "Animals",
	CatchRarity = "Index",
	Exceptional = "GaugeStar",
	Sniper = "ModeSniper",
	Mutation = "GoldDice",
	Size = "Egg",
	Range = "Range",
	Bubbles = "Tap",
	Earn = "Cash",
	Sell = "GoldCash",
}
local HELLOS = 3
local CLOCK_SECONDS = 1
local CHECK = 46

local Screen = {}

type Chest = { Set: (state: string) -> (), Button: UIKit.Button }

local function familyOf(kind: string): number
	for index, family in QuestConfig.Families do
		if table.find(family, kind) then
			return index
		end
	end
	return 1
end

local function describe(quest: QuestMath.Quest): string
	local one = quest.Goal == 1 and quest.Kind ~= "Range" and quest.Kind ~= "Earn"
	local param = quest.Param
	return Strings.get(`Quest.{quest.Kind}{if one then ".One" else ""}`, {
		n = if quest.Kind == "Earn" then Format.money(quest.Goal) else Format.number(quest.Goal),
		zone = if quest.Kind == "CatchZone" then Strings.get(`Zone.{param}`) else "",
		rarity = if quest.Kind == "CatchRarity" then Strings.get(`Rarity.{param}`) else "",
		size = if quest.Kind == "Size" then Strings.get(`Size.{param}`) else "",
	})
end

local function keyOf(quest: QuestMath.Quest): string
	return `{quest.Kind}:{quest.Goal}:{quest.Param}`
end

local function clock(seconds: number): string
	local whole = math.max(math.floor(seconds), 0)
	return string.format("%02d:%02d:%02d", whole // 3600, whole // 60 % 60, whole % 60)
end

local function short(seconds: number): string
	local whole = math.max(math.floor(seconds), 0)
	return string.format("%d:%02d", whole // 60, whole % 60)
end

-- Ce que contient un coffre, en petites icônes
local function contents(reward: QuestConfig.Reward): { string }
	local list = {}
	if reward.Egg then
		table.insert(list, "Egg")
	end
	if reward.LuckySlash then
		table.insert(list, "Clover")
	end
	if reward.Share then
		table.insert(list, "Range")
	end
	if reward.Minutes then
		table.insert(list, "Cash")
	end
	return list
end

function Screen.build(_ui: any): { Panel: UIKit.Panel }
	local phone = UIKit.isPhone()
	local look = if phone then Theme.Quests.Phone else Theme.Quests.Full
	local panel = UIKit.Panel({
		Name = "Quests",
		Title = Strings.get("Quests.Title"),
		Icon = "ChestDragon",
		Header = Theme.Headers.Quests,
		Size = look.Size,
		PhoneSize = look.Size,
	})
	local body = panel.Body
	local width = panel.Size.X - 32
	local height = panel.Size.Y - Theme.Panel.Header - Theme.Outline - 32
	local tiers = QuestConfig.Tiers

	------------------------------------------------------------------------------------------------
	-- Kitsu : sa plaque, sa bulle, le temps qui reste

	local side = UIKit.Plate(body, "Side", look.Side, height, Theme.Headers.Quests)
	side.ClipsDescendants = true
	UIKit.burst(side, look.Side * 1.5, 0.62, 0.45)
	local kitsu = Icons.build("Kitsu", look.Kitsu)
	kitsu.AnchorPoint = Vector2.new(0.5, 1)
	kitsu.Position = UDim2.new(0.5, 0, 1, -34)
	kitsu.ZIndex = 2
	kitsu.Parent = side
	local kitsuScale = Instance.new("UIScale")
	kitsuScale.Parent = kitsu
	-- Le Père Noël, sur sa plaque rouge (construit la première fois que l'event est là)
	local red = UIKit.Plate(side, "Christmas", look.Side, height, Theme.SeasonQuest.Side)
	red.Visible = false
	UIKit.burst(red, look.Side * 1.5, 0.62, 0.45)
	-- La nuit du Nouvel An derrière le professeur
	local night = UIKit.Plate(side, "NewYear", look.Side, height, Theme.NewYear.Side)
	night.Visible = false
	UIKit.burst(night, look.Side * 1.5, 0.62, 0.45)
	-- Celui qui remplace Kitsu pendant l'event : le Père Noël ou le professeur
	local guest = UIKit.frame(side, "Guest", UDim2.fromOffset(look.Side, look.Kitsu))
	guest.AnchorPoint = Vector2.new(0.5, 1)
	guest.Position = UDim2.new(0.5, 0, 1, -40)
	guest.ZIndex = 2
	guest.Visible = false
	local guestOf, guestView = "", nil :: Preview.View?
	local guestScale = Instance.new("UIScale")
	guestScale.Parent = guest

	local bubbleCfg = look.Bubble
	-- Pointe de la bulle : un carré tourné, dont le haut se perd dans la bulle
	local tail = UIKit.frame(side, "BubbleTail", UDim2.fromOffset(26, 26), Theme.Colors.WarmWhite)
	tail.AnchorPoint = Vector2.new(0.5, 0.5)
	tail.Position = UDim2.new(0.5, 0, 0, 12 + bubbleCfg.Height)
	tail.Rotation = 45
	tail.ZIndex = 3
	UIKit.stroke(tail, 4, nil, true)
	local bubble = UIKit.frame(side, "Bubble", UDim2.new(1, -24, 0, bubbleCfg.Height), Theme.Colors.WarmWhite)
	bubble.Position = UDim2.fromOffset(12, 14)
	bubble.ZIndex = 4
	UIKit.corner(bubble, 20)
	UIKit.stroke(bubble, 4, nil, true)
	local cover = UIKit.frame(side, "BubbleCover", UDim2.fromOffset(28, 12), Theme.Colors.WarmWhite)
	cover.AnchorPoint = Vector2.new(0.5, 1)
	cover.Position = UDim2.new(0.5, 0, 0, 18 + bubbleCfg.Height)
	cover.ZIndex = 5
	local speech = UIKit.label({
		Name = "Speech",
		TextSize = bubbleCfg.TextSize,
		Font = Theme.Fonts.Button,
		Color = Theme.Colors.Ink,
		Stroke = 0,
		Size = UDim2.new(1, -24, 1, -16),
		Parent = bubble,
	})
	speech.Position = UDim2.fromOffset(12, 8)
	speech.TextWrapped = true
	speech.ZIndex = 2

	local timer = UIKit.frame(side, "Timer", UDim2.new(1, 0, 0, 52), Theme.Colors.Ink)
	timer.AnchorPoint = Vector2.new(0, 1)
	timer.Position = UDim2.fromScale(0, 1)
	timer.ZIndex = 4
	UIKit.corner(timer, Theme.Corner.Panel)
	local timerText = UIKit.label({
		Name = "Text",
		TextSize = if phone then 18 else 24,
		Font = Theme.Fonts.Button,
		Color = Theme.Colors.Energy,
		Stroke = 0,
		Parent = timer,
	})

	local speaking = 0
	local function say(key: string)
		speaking += 1
		local mine = speaking
		speech.Text = Strings.get(key)
		speech.MaxVisibleGraphemes = 0
		QuestController:Talk()
		UIKit.pulse(kitsuScale, 1.05)
		UIKit.pulse(guestScale, 1.05)
		task.spawn(function()
			for count = 1, utf8.len(speech.Text) or #speech.Text do
				if speaking ~= mine or not panel.IsOpen then
					break
				end
				speech.MaxVisibleGraphemes = count
				task.wait(QuestGiver.LetterSeconds)
			end
			if speaking == mine then
				speech.MaxVisibleGraphemes = -1
			end
		end)
	end

	------------------------------------------------------------------------------------------------
	-- Les quatre coffres

	local rightWidth = width - look.Side - look.Gap
	local right = UIKit.frame(body, "Right", UDim2.fromOffset(rightWidth, height))
	right.Position = UDim2.fromOffset(look.Side + look.Gap, 0)
	local chestCfg = look.Chest
	local chestWidth = (rightWidth - look.Gap * (#tiers - 1)) / #tiers

	local function chestTile(tier: number): Chest
		local id = tiers[tier].Id
		-- Chemin : un trait entre deux coffres
		if tier > 1 then
			local link = UIKit.frame(right, "Link", UDim2.fromOffset(look.Gap + 8, 12), Theme.Colors.Ink)
			link.AnchorPoint = Vector2.new(1, 0.5)
			link.Position = UDim2.fromOffset((tier - 1) * (chestWidth + look.Gap) + 4, chestCfg.Height * 0.36)
			link.ZIndex = 0
		end
		local root = UIKit.frame(right, `Chest{tier}`, UDim2.fromOffset(chestWidth, chestCfg.Height))
		root.Position = UDim2.fromOffset((tier - 1) * (chestWidth + look.Gap), 0)
		local dark = UIKit.Well(root, "Dark", chestWidth, chestCfg.Height, true)
		local lit = UIKit.Plate(root, "Current", chestWidth, chestCfg.Height, Theme.Quests.Current)
		local gold = UIKit.Plate(root, "Ready", chestWidth, chestCfg.Height, Theme.Quests.Ready)
		local rays = UIKit.burst(root, chestCfg.Icon * 1.55, 0.36, 0.3)
		rays.ZIndex = 2

		local holder = UIKit.frame(root, "Icon", UDim2.fromOffset(chestCfg.Icon, chestCfg.Icon))
		UIKit.center(holder, 0.5, 0.36)
		holder.ZIndex = 3
		local pop = Instance.new("UIScale")
		pop.Parent = holder
		local closedIcon = Icons.build(`Chest{id}`, chestCfg.Icon) :: ImageLabel
		closedIcon.Parent = holder
		local openIcon = Icons.build(`Open{id}`, chestCfg.Icon) :: ImageLabel
		openIcon.Parent = holder
		local check = UIKit.checkMark(holder, math.floor(CHECK * chestCfg.Icon / 142))
		UIKit.center(check, 0.86, 0.16)
		check.ZIndex = 4

		local name = UIKit.chunkyLabel({
			Name = "Name",
			TextSize = chestCfg.Name,
			Size = UDim2.new(1, 0, 0, chestCfg.Name + 8),
			Parent = root,
		})
		name.AnchorPoint = Vector2.new(0, 1)
		name.Position = UDim2.new(0, 0, 1, -(chestCfg.Button + 14))
		name.ZIndex = 3

		-- En bas : ce qu'il contient, ou le bouton
		local inside = UIKit.frame(root, "Inside", UDim2.new(1, 0, 0, chestCfg.Button))
		inside.AnchorPoint = Vector2.new(0, 1)
		inside.Position = UDim2.new(0, 0, 1, -8)
		inside.ZIndex = 3
		local row = Instance.new("UIListLayout")
		row.FillDirection = Enum.FillDirection.Horizontal
		row.HorizontalAlignment = Enum.HorizontalAlignment.Center
		row.VerticalAlignment = Enum.VerticalAlignment.Center
		row.Padding = UDim.new(0, 8)
		row.Parent = inside
		for _, icon in contents(tiers[tier].Reward) do
			Icons.build(icon, chestCfg.Reward).Parent = inside
		end
		local button = UIKit.Button("buy", Strings.get("Quests.Open"), chestWidth - 28, chestCfg.Button - 6)
		button.Root.Name = "Open"
		button.Root.AnchorPoint = Vector2.new(0.5, 1)
		button.Root.Position = UDim2.new(0.5, 0, 1, -8)
		button.Root.ZIndex = 4
		button.Root.Parent = root

		local spin = TweenService:Create(
			rays,
			TweenInfo.new(14, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
			{ Rotation = 360 }
		)
		-- Prêt, il bat doucement : c'est lui qu'il faut toucher
		local beat = TweenService:Create(
			pop,
			TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Scale = 1.1 }
		)

		local shown = ""
		local chest = { Button = button } :: Chest
		function chest.Set(state: string)
			if state == shown then
				return
			end
			shown = state
			local isReady, isLocked, isOpened = state == "ready", state == "locked", state == "opened"
			dark.Visible = isOpened or isLocked
			lit.Visible = state == "current"
			gold.Visible = isReady
			rays.Visible = isReady or state == "current"
			closedIcon.Visible = not isOpened
			openIcon.Visible = isOpened
			check.Visible = isOpened
			closedIcon.ImageColor3 = if isLocked then UIKit.hex(Theme.Quests.Dim) else Color3.new(1, 1, 1)
			closedIcon.ImageTransparency = if isLocked then 0.25 else 0
			inside.Visible = not isReady
			button.Root.Visible = isReady
			name.Text = if isOpened then Strings.get("Quests.Opened") else Strings.get("Quests.Chest", { n = tier })
			if isReady then
				spin:Play()
				beat:Play()
			else
				spin:Pause()
				beat:Cancel()
				pop.Scale = 1
			end
		end
		return chest
	end

	local chests: { Chest } = {}
	for tier in tiers do
		chests[tier] = chestTile(tier)
	end

	------------------------------------------------------------------------------------------------
	-- Les trois quêtes

	local rowCfg = look.Row
	local rowsTop = chestCfg.Height + look.Gap
	local rowsFrame = UIKit.frame(right, "Quests", UDim2.fromOffset(rightWidth, height - rowsTop))
	rowsFrame.Position = UDim2.fromOffset(0, rowsTop)

	type Row = { Key: string, Root: Frame, Set: (quest: QuestMath.Quest) -> () }
	local rows: { Row } = {}

	local function questRow(index: number, quest: QuestMath.Quest): Row
		local color = Theme.Quests.Families[familyOf(quest.Kind)]
		local root, card = AnimalRow.card(`Quest{index}`, rowCfg.Height)
		root.Size = UDim2.new(1, -6, 0, rowCfg.Height)
		root.Position = UDim2.fromOffset(3, (index - 1) * (rowCfg.Height + rowCfg.Gap) + 3)
		root.Parent = rowsFrame
		local inner = rowCfg.Height - Theme.AnimalRow.Edge * 2
		local margin = (inner - rowCfg.Icon) / 2
		local plate = UIKit.Plate(card, "Plate", rowCfg.Icon, rowCfg.Icon, color, 16)
		plate.Position = UDim2.fromOffset(margin, margin)
		local icon: GuiObject
		if quest.Kind == "CatchZone" then
			local zone = 1
			for at, item in Zones.List do
				if item.Id == quest.Param then
					zone = at
				end
			end
			icon = Icons.fromSheet("Biomes", zone, UDim2.fromOffset(rowCfg.Icon * 0.84, rowCfg.Icon * 1.1))
		else
			icon = Icons.build(KIND_ICONS[quest.Kind] or "Animals", math.floor(rowCfg.Icon * 0.88))
		end
		UIKit.center(icon, 0.5, 0.5)
		icon.ZIndex = 3
		icon.Parent = plate

		local left = margin * 2 + rowCfg.Icon + 6
		local full = rightWidth - 6 - Theme.AnimalRow.Edge * 2
		local room = full - left - 18 - rowCfg.Swap.X - 14
		local text = describe(quest)
		local block = rowCfg.Text + 14 + rowCfg.Bar
		local title = UIKit.chunkyLabel({
			Name = "Title",
			Text = text,
			TextSize = UIKit.fitText(text, rowCfg.Text, 17, room),
			XAlign = Enum.TextXAlignment.Left,
			Size = UDim2.fromOffset(room, rowCfg.Text + 6),
			Parent = card,
		})
		title.Position = UDim2.fromOffset(left, (inner - block) / 2 - 2)
		local bar = UIKit.ProgressBar(room, rowCfg.Bar, color)
		bar.Root.Position = UDim2.fromOffset(left, (inner - block) / 2 + rowCfg.Text + 14)
		bar.Root.Parent = card
		local check = UIKit.checkMark(card, math.floor(CHECK * 0.9))
		check.AnchorPoint = Vector2.new(0.5, 0.5)
		check.Position = UDim2.fromOffset(margin + rowCfg.Icon - 4, margin + 4)
		check.ZIndex = 5

		-- Changer de quête : une fois gratuitement par jour, puis un achat
		local swap = PurchaseController:Button("QuestSwap", rowCfg.Swap.X, rowCfg.Swap.Y, nil, function()
			return index
		end)
		swap.Root.Name = "Swap"
		swap.Root.AnchorPoint = Vector2.new(1, 1)
		swap.Root.Position = UDim2.fromOffset(full - 18, (inner + block) / 2)
		swap.Root.Parent = card
		local swapTitle = UIKit.chunkyLabel({
			Name = "SwapTitle",
			Text = Strings.get("Quests.Swap"),
			TextSize = rowCfg.SwapText,
			Size = UDim2.fromOffset(rowCfg.Swap.X, rowCfg.SwapText + 4),
			Parent = card,
		})
		swapTitle.AnchorPoint = Vector2.new(1, 0)
		swapTitle.Position = UDim2.fromOffset(full - 18, (inner - block) / 2)

		local row = { Key = keyOf(quest), Root = root } :: Row
		function row.Set(current: QuestMath.Quest)
			local done = QuestMath.isDone(current)
			local money = current.Kind == "Earn"
			check.Visible = done
			local state = DataController:Get("Quests")
			local free = type(state) == "table" and (tonumber(state.Swaps) or 0) < QuestConfig.FreeSwaps
			swap.Root.Visible = not done and (free or PurchaseController:CanOffer("QuestSwap"))
			swapTitle.Visible = swap.Root.Visible
			if free then
				swap:SetText(Strings.get("Buy.Free"))
				swap:SetIcon(nil)
			else
				local tag, tagIcon = PurchaseController:Tag("QuestSwap")
				swap:SetText(tag)
				swap:SetIcon(tagIcon)
			end
			local shown = Strings.get("Format.Fraction", {
				a = if money then Format.money(current.Progress) else Format.number(math.floor(current.Progress)),
				b = if money then Format.money(current.Goal) else Format.number(current.Goal),
			})
			bar:Set(current.Progress, current.Goal, if done then Strings.get("Quests.Done") else shown)
		end
		return row
	end

	-- Plus rien à faire aujourd'hui
	local over = UIKit.Well(rowsFrame, "Over", rightWidth - 6, height - rowsTop - 6, true)
	over.Position = UDim2.fromOffset(3, 3)
	local overTitle = UIKit.chunkyLabel({
		Name = "Title",
		Text = Strings.get("Quests.AllDone"),
		TextSize = if phone then 38 else 54,
		Color = Theme.Colors.Energy,
		Size = UDim2.new(1, 0, 0, 64),
		Parent = over,
	})
	overTitle.AnchorPoint = Vector2.new(0, 1)
	overTitle.Position = UDim2.fromScale(0, 0.52)
	local overText = UIKit.label({
		Name = "Text",
		Text = Strings.get("Quests.AllDoneText"),
		TextSize = if phone then 22 else 28,
		Font = Theme.Fonts.Button,
		Size = UDim2.new(1, 0, 0, 40),
		Parent = over,
	})
	overText.Position = UDim2.fromScale(0, 0.56)
	local again = UIKit.frame(over, "Again", UDim2.fromOffset(580, 66))
	again.AnchorPoint = Vector2.new(0.5, 0)
	again.Position = UDim2.fromScale(0.5, 0.72)
	local chances = OddsPanel.button("QuestChests", 120, 58)
	chances.Root.Parent = again
	local more = PurchaseController:Button("QuestChests", 446, 58, Strings.get("Quests.More"))
	more.Root.Position = UDim2.fromOffset(134, 0)
	more.Root.Parent = again

	------------------------------------------------------------------------------------------------

	-- Quête de Noël : sa page et les deux onglets
	local tabCfg = (if phone then Theme.SeasonQuest.Phone else Theme.SeasonQuest.Full).Tab
	local page: { Root: Frame, Refresh: () -> () }? = nil
	local pageOf = "" -- event dont c'est la page
	local time: TextLabel? = nil -- son horloge à elle, au téléphone
	local alone = false -- elle prend aussi la place de Kitsu
	local focus: (() -> ())? = nil -- la frise du Nouvel An, au bon endroit
	local onSeason = false -- l'onglet choisi
	local tabs: { { Button: UIKit.Button, Dot: Frame } } = {}
	for index, key in { "Season.Tab", "Season.Daily" } do
		local button = UIKit.Button("idle", Strings.get(key), tabCfg.Width, tabCfg.Height)
		button.Root.Name = `Tab{index}`
		button.Root.Position =
			UDim2.new(0, tabCfg.X + (index - 1) * (tabCfg.Width + tabCfg.Gap), 0.5, -tabCfg.Height / 2 - 3)
		button.Root.ZIndex = 3
		button.Root.Visible = false
		button.Root.Parent = panel.Header
		button.Label.TextSize = UIKit.fitText(button.Label.Text, button.Label.TextSize, 16, tabCfg.Width - 40)
		local dot = UIKit.frame(button.Root, "Dot", UDim2.fromOffset(26, 26), Theme.Colors.Close)
		UIKit.center(dot, 0.985, 0.1)
		dot.ZIndex = 6
		UIKit.corner(dot, 999)
		UIKit.stroke(dot, 4, nil, true)
		tabs[index] = { Button = button, Dot = dot }
	end

	local function seasonId(): string
		return tostring(workspace:GetAttribute("Season"))
	end
	local function newYear(): boolean
		return seasonId() == NewYear.Season
	end
	local function inSeason(): boolean
		return seasonId() == Gifts.Season or newYear()
	end
	-- Une récompense de l'event attend
	local function seasonReady(): boolean
		if newYear() then
			return select(3, NewYearQuest.state()) ~= nil
		end
		return select(4, SeasonQuest.state()) ~= nil
	end

	-- Qui tient le menu, et quelle page est ouverte
	local function dress()
		local season, party = inSeason(), newYear()
		if season and guestOf ~= seasonId() then
			if guestView then
				guestView:Destroy()
				guestView = nil
			end
			local who = QuestGiver.Professor
			local model = if party
				then SeasonModels.build(Season.ById[NewYear.Season].Folder, who.Model, who.Picture)
				else SeasonModels.build(Sleigh.Folder, "Santa", 8)
			if model then
				guestOf = seasonId()
				guestView = Preview.model(guest, model, look.Side)
			end
		end
		local guestHere = season and guestView ~= nil
		red.Visible = guestHere and not party
		guest.Visible = guestHere
		kitsu.Visible = not guestHere
		night.Visible = party
		panel.Title.Visible = not season
		if page and pageOf ~= seasonId() then
			page.Root:Destroy() -- Noël revient, ou le Nouvel An commence
			page = nil
		end
		if season and not page then
			pageOf = seasonId()
			alone = party and phone
			if party then
				local made = NewYearQuest.build(
					body,
					if alone then width else rightWidth,
					height,
					function(button: GuiObject)
						QuestController:ClaimNewYear(button)
					end
				)
				page, focus, time = made, made.Focus, made.Time
			else
				page = SeasonQuest.build(body, rightWidth, height, function(button: GuiObject)
					QuestController:ClaimSeason(button)
				end)
				focus, time = nil, nil
			end
			local built = page :: any
			built.Root.Position = if alone then UDim2.new() else right.Position
			tabs[1].Button:SetText(Strings.get(if party then "NewYear.Tab" else "Season.Tab"))
			tabs[1].Button.Label.TextSize =
				UIKit.fitText(tabs[1].Button.Label.Text, Theme.Button.TextSize, 16, tabCfg.Width - 40)
		end
		local showSeason = season and onSeason
		right.Visible = not showSeason
		side.Visible = not (showSeason and alone)
		if page then
			page.Root.Visible = showSeason
		end
		local state = DataController:Get("Quests")
		local waiting = {
			seasonReady(),
			type(state) == "table" and QuestMath.ready(state) ~= nil,
		}
		for index, tab in tabs do
			local chosen = (index == 1) == showSeason
			tab.Button.Root.Visible = season
			tab.Button:SetVariant(
				if not chosen then "idle" elseif index == 1 then (if party then "primary" else "danger") else "equipped"
			)
			tab.Dot.Visible = waiting[index]
		end
	end

	local function refresh()
		dress()
		if page then
			page.Refresh()
		end
		local state: QuestMath.State? = DataController:Get("Quests")
		if type(state) ~= "table" then
			return
		end
		for tier, chest in chests do
			chest.Set(
				if state.Claimed[tier]
					then "opened"
					elseif tier <= state.Finished then "ready"
					elseif tier == state.Finished + 1 then "current"
					else "locked"
			)
		end
		over.Visible = #state.List == 0
		again.Visible = QuestMath.ready(state) == nil and PurchaseController:CanOffer("QuestChests")
		for index, quest in state.List do
			local row = rows[index]
			if not row or row.Key ~= keyOf(quest) then
				if row then
					row.Root:Destroy()
				end
				row = questRow(index, quest)
				rows[index] = row
			end
			row.Set(quest)
		end
		for index = #rows, #state.List + 1, -1 do
			rows[index].Root:Destroy()
			rows[index] = nil
		end
	end

	local busy = false
	for tier, chest in chests do
		chest.Button.Face.Activated:Connect(function()
			if busy then
				return
			end
			busy = true
			QuestController:OpenChest(tier, chest.Button.Root)
			busy = false
		end)
	end

	local function greetNewYear()
		local save, count, ready = NewYearQuest.state()
		say(
			if ready
				then (if NewYear.Steps[ready].Blade then "NewYear.Say.Blade" else "NewYear.Say.Ready")
				elseif count == 0 then "NewYear.Say.Start"
				elseif save and save.Claimed >= #NewYear.Steps then "NewYear.Say.Done"
				else "NewYear.Say.More"
		)
	end

	local function greetSeason()
		local _, count, _, ready = SeasonQuest.state()
		local stage = tonumber(workspace:GetAttribute("SeasonStage")) or 1
		local open = 0 -- animaux qui existent déjà à cette étape
		for _, entry in Gifts.Animals do
			open += if entry.Stage <= stage then 1 else 0
		end
		say(
			if ready
				then "Season.Say.Ready"
				elseif count == 0 then "Season.Say.Start"
				elseif count >= #Gifts.Animals then "Season.Say.Done"
				elseif count >= open then "Season.Say.Wait"
				else "Season.Say.More"
		)
	end

	local function greet()
		if inSeason() and onSeason then
			if newYear() then
				greetNewYear()
			else
				greetSeason()
			end
			return
		end
		local state: QuestMath.State? = DataController:Get("Quests")
		if type(state) ~= "table" then
			return
		end
		local ready = QuestMath.ready(state)
		if ready then
			say(if ready == #tiers then "Quests.Say.Last" else "Quests.Say.Ready")
		elseif #state.List == 0 then
			say("Quests.Say.Over")
		else
			say(`Quests.Say.Hello{math.random(1, HELLOS)}`)
		end
	end

	for index, tab in tabs do
		tab.Button.Face.Activated:Connect(function()
			if onSeason ~= (index == 1) then
				onSeason = index == 1
				refresh()
				greet()
			end
		end)
	end
	workspace:GetAttributeChangedSignal("Season"):Connect(refresh)

	panel.OnOpen = function()
		-- La quête de Noël d'abord, sauf si seul un coffre du jour attend
		local daily = DataController:Get("Quests")
		local chestOnly = type(daily) == "table" and QuestMath.ready(daily) ~= nil and not seasonReady()
		onSeason = inSeason() and not chestOnly
		refresh()
		if focus then
			focus()
		end
		greet()
		task.spawn(function()
			while panel.IsOpen do
				local now = workspace:GetServerTimeNow()
				if newYear() and onSeason then
					-- Résolutions : le temps qui reste
					local left = (tonumber(workspace:GetAttribute("SeasonEnds")) or 0) - now
					timerText.Text = if left > 0 then Strings.get("NewYear.Left", { time = clock(left) }) else ""
					if time then
						time.Text = timerText.Text
					end
				elseif inSeason() and onSeason then
					-- Page de Noël : le prochain traîneau, ou « il passe » pendant qu'il est là
					local left = (tonumber(workspace:GetAttribute("WeatherNextAt")) or 0) - now
					local coming = workspace:GetAttribute("WeatherNext") == "Sleigh" and left > 0
					timerText.Text = if workspace:GetAttribute("Weather") == "Sleigh"
						then Strings.get("Season.SleighNow")
						elseif coming then Strings.get("Season.SleighIn", { time = short(left) })
						else ""
				else
					local left = QuestMath.timeLeft(now, QuestConfig.DaySeconds)
					timerText.Text = Strings.get("Quests.Reset", { time = clock(left) })
				end
				task.wait(CLOCK_SECONDS)
			end
		end)
	end
	DataController.Changed:Connect(function(key: string)
		if (key == "Quests" or key == "Season" or key == "NewYear") and panel.IsOpen then
			refresh()
		end
	end)

	return { Panel = panel }
end

return Screen
