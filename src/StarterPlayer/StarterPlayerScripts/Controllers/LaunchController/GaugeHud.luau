--!strict
-- UI de la plateforme (doc 04 §5) : à droite du personnage, la jauge 0–25, un bambou (Bamboo) que sa lame
-- monte et descend sans arrêt, et « CLIQUE POUR LANCER ! » ; au bord droit, le choix du mode ; au bord gauche, les
-- baies de chance (BerryPanel).
-- Un seul appui, n'importe où, tranche le bambou et lance.
-- Le curseur suit Shared/GaugeMath sur l'heure du serveur : c'est le même calcul que celui du
-- serveur, qui seul décide de la valeur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Launch = require(ReplicatedStorage.Config.Launch)
local Theme = require(ReplicatedStorage.Config.Theme)
local GaugeMath = require(ReplicatedStorage.Shared.GaugeMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Bamboo = require(script.Parent.Bamboo)
local BerryPanel = require(script.Parent.BerryPanel)
local ModeSwitch = require(script.Parent.ModeSwitch)
local PurchaseController = require(script.Parent.Parent.PurchaseController)
local OddsPanel = require(script.Parent.Parent.UIController.OddsPanel)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))

export type Callbacks = {
	OnMode: (mode: string) -> (),
	OnLaunch: () -> (),
	OnLeave: () -> (),
	OnShop: () -> (), -- EN ACHETER des baies
}

export type Hud = {
	Show: (self: Hud, mode: string) -> (), -- jauge à l'arrêt, en attendant le départ du serveur
	SetMode: (self: Hud, mode: string) -> (),
	-- Près de RETOUR : ce qui sert au prochain lancer (`active`), ou le biome `offered` à essayer avec un ticket
	SetTicket: (self: Hud, active: string?, offered: string?) -> (),
	Run: (self: Hud, startAt: number) -> (),
	Freeze: (self: Hud) -> (),
	ShownAt: (self: Hud) -> number?, -- heure serveur du curseur affiché en ce moment
	ShowResult: (self: Hud, value: number, exceptional: boolean) -> (),
	Hide: (self: Hud) -> (),
	-- `guided` : tutoriel, la jauge seule, ni choix du mode ni RETOUR. `plain` : ni baies ni ticket (débutant)
	SetGuided: (self: Hud, guided: boolean, plain: boolean) -> (),
}

local SLIDE_SECONDS = 0.25
local OFF_SCREEN = 0.5 -- glissade depuis la droite, en part de l'écran
-- Écran tactile : le pouce gauche garde le joystick, l'appui compte sur le reste
local TOUCH_LEFT = 0.4

local GaugeHud = {}

function GaugeHud.new(callbacks: Callbacks): Hud
	local gauge = Launch.Gauge
	local look = Theme.Gauge
	local colors = Theme.Colors

	local gui = UIKit.screen("Launch", 5)
	gui.Enabled = false

	local catcher = Instance.new("TextButton")
	catcher.Name = "LaunchCatcher"
	catcher.BackgroundTransparency = 1
	catcher.AutoButtonColor = false
	catcher.Text = ""
	catcher.Visible = false
	catcher.ZIndex = 0
	catcher.Parent = gui
	catcher.MouseButton1Down:Connect(function()
		callbacks.OnLaunch()
	end)

	-- Groupe centré sur le bambou ; le texte est dessous
	local promptHeight = look.Prompt.TextSize + 12
	local promptTop = look.Height + look.Bamboo.Foot + look.Prompt.Gap
	local holder = UIKit.frame(gui, "Gauge", UDim2.fromOffset(look.Prompt.Width, promptTop + promptHeight))
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	local hidden = UDim2.fromScale(look.X + OFF_SCREEN, look.Y)
	holder.Position = hidden
	UIKit.autoScale(holder)

	local modes = ModeSwitch.new(gui, callbacks.OnMode)
	local modeCfg = Theme.ModeSwitch
	local modesShown = UDim2.fromScale(modeCfg.X, modeCfg.Y)
	local modesHidden = UDim2.fromScale(modeCfg.X + OFF_SCREEN, modeCfg.Y)
	modes.Root.Position = modesHidden

	-- RETOUR, sous le choix du mode : le joueur ne peut pas descendre de la bande en marchant
	local leave = UIKit.Button("idle", Strings.get("Launch.Leave"), modeCfg.Leave.Width, modeCfg.Leave.Height)
	-- Le bouton a déjà son échelle (effet d'appui) : celle de l'écran est sur le cadre qui le porte
	local leaveHolder = UIKit.frame(gui, "Leave", UDim2.fromOffset(modeCfg.Leave.Width, modeCfg.Leave.Height))
	leaveHolder.AnchorPoint = Vector2.new(1, 0.5)
	UIKit.autoScale(leaveHolder, modeCfg.PhoneFactor)
	leave.Root.Parent = leaveHolder
	leave.Face.Activated:Connect(callbacks.OnLeave)
	local leaveShown = UDim2.fromScale(modeCfg.X, modeCfg.Leave.Y)
	local leaveHidden = UDim2.fromScale(modeCfg.X + OFF_SCREEN, modeCfg.Leave.Y)
	leaveHolder.Position = leaveHidden

	-- Ticket ou appât : ce qui attend, sinon le prochain biome à essayer
	local ticketCfg = modeCfg.Ticket
	local ticket = UIKit.frame(gui, "Ticket", UDim2.fromOffset(modeCfg.Width, ticketCfg.Height), colors.Ink)
	ticket.BackgroundTransparency = Theme.Glass.Float
	ticket.AnchorPoint = Vector2.new(1, 0.5)
	ticket.Active = true -- un clic à côté du bouton ne lance pas
	UIKit.corner(ticket, 18)
	UIKit.stroke(ticket, Theme.Outline, nil, true)
	UIKit.autoScale(ticket, modeCfg.PhoneFactor)
	local ticketY = if UIKit.isPhone() then ticketCfg.PhoneY else ticketCfg.Y
	local ticketShown = UDim2.fromScale(modeCfg.X, ticketY)
	local ticketHidden = UDim2.fromScale(modeCfg.X + OFF_SCREEN, ticketY)
	ticket.Position = ticketHidden
	local function ticketLine(name: string, y: number, size: number, color: string?): TextLabel
		local label = UIKit.chunkyLabel({
			Name = name,
			Text = "",
			TextSize = size,
			Color = color,
			Size = UDim2.new(1, -20, 0, size + 6),
			Parent = ticket,
		})
		label.Position = UDim2.fromOffset(10, y)
		return label
	end
	local ticketTitle = ticketLine("Title", 8, 20)
	local ticketName = ticketLine("Name", 34, 28, colors.Energy)
	local ticketRow = UIKit.frame(ticket, "Buttons", UDim2.new(1, -24, 0, 50))
	ticketRow.Position = UDim2.fromOffset(12, 74)
	OddsPanel.button("Ticket", 92, 40).Root.Parent = ticketRow
	local ticketBuy = PurchaseController:Button("Ticket", modeCfg.Width - 24 - 102, 40)
	ticketBuy.Root.Position = UDim2.fromOffset(102, 0)
	ticketBuy.Root.Parent = ticketRow

	local berries = BerryPanel.new(gui, callbacks.OnShop)

	local bamboo = Bamboo.new(holder)
	local tube = bamboo.Root
	local goldFrom = 1 - gauge.ExceptionalWidth

	-- Graduations à gauche, à hauteur des nœuds : elles sautent quand la lame passe
	local ticks: { { At: number, Scale: UIScale } } = {}
	for _, tick in gauge.Ticks do
		local at = GaugeMath.positionOf(tick, gauge)
		local label = UIKit.label({
			Name = `Tick{tick}`,
			Text = tostring(tick),
			Font = Theme.Fonts.Button,
			TextSize = look.Tick.TextSize,
			XAlign = Enum.TextXAlignment.Right,
			Size = UDim2.fromOffset(60, look.Tick.TextSize + 6),
			Parent = tube,
		})
		label.AnchorPoint = Vector2.new(1, 0.5)
		label.Position = UDim2.new(0, -look.Tick.Gap, 1 - at, 0)
		local scale = Instance.new("UIScale")
		scale.Parent = label
		table.insert(ticks, { At = at, Scale = scale })
	end

	-- Valeur à droite du manche, de la couleur du segment
	local value = UIKit.label({
		Name = "Value",
		Font = Theme.Fonts.Button,
		TextSize = look.Value.TextSize,
		Stroke = look.Stroke,
		XAlign = Enum.TextXAlignment.Left,
		Size = UDim2.fromOffset(110, look.Value.TextSize + 8),
		Parent = tube,
	})
	value.AnchorPoint = Vector2.new(0, 0.5)
	value.ZIndex = 9
	local valueScale = Instance.new("UIScale")
	valueScale.Parent = value

	local prompt = UIKit.label({
		Name = "Prompt",
		Font = Theme.Fonts.Button,
		TextSize = look.Prompt.TextSize,
		Stroke = 6,
		Size = UDim2.new(1, 0, 0, promptHeight),
		Parent = holder,
	})
	prompt.AnchorPoint = Vector2.new(0.5, 0)
	prompt.Position = UDim2.new(0.5, 0, 0, promptTop)
	local promptScale = Instance.new("UIScale")
	promptScale.Parent = prompt
	local promptBeat =
		TweenInfo.new(look.Prompt.BeatSeconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	local promptTween = TweenService:Create(promptScale, promptBeat, { Scale = look.Prompt.Beat })

	local connection: RBXScriptConnection? = nil -- la lame suit la jauge
	local life: RBXScriptConnection? = nil -- feuilles, éclats : tant que la jauge est à l'écran
	local last = 0
	local visible = false
	local ended = false -- la valeur est tombée : le texte ne demande plus d'appuyer

	-- Texte et zone d'appui selon ce que le joueur a en main
	local function refreshInput()
		local input = UserInputService.PreferredInput
		local touch = input == Enum.PreferredInput.Touch
		local left = if touch then TOUCH_LEFT else 0
		catcher.Position = UDim2.fromScale(left, 0)
		catcher.Size = UDim2.fromScale(1 - left, 1)
		local back = Strings.get("Launch.Leave")
		leave:SetText(if touch then back else `{if input == Enum.PreferredInput.Gamepad then "B" else "X"}  {back}`)
		if ended then
			return
		end
		prompt.TextColor3 = UIKit.hex(colors.WarmWhite)
		prompt.Text = if touch
			then Strings.get("Launch.Tap")
			elseif input == Enum.PreferredInput.Gamepad then Strings.get("Launch.Press", { key = "A" })
			else Strings.get("Launch.Click")
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refreshInput)
	refreshInput()

	local shownAt: number? = nil

	local function stopCursor()
		if connection then
			connection:Disconnect()
			connection = nil
		end
	end

	local function setCursor(position: number, ghosts: { number }?)
		for _, tick in ticks do
			if (last < tick.At) ~= (position < tick.At) then
				UIKit.pulse(tick.Scale, look.Tick.Boost)
			end
		end
		last = position
		bamboo:Set(position, ghosts)
		local current = GaugeMath.valueAt(position, gauge)
		value.Position = UDim2.new(0, look.Value.X, 1 - position, 0)
		value.Text = tostring(math.floor(current + 0.5))
		value.TextColor3 = UIKit.hex(Bamboo.toneAt(current))
	end

	local hud = {} :: Hud

	local bare = false
	function hud:SetGuided(on: boolean, plain: boolean)
		bare = on or plain
		modes.Root.Visible = not on
		leaveHolder.Visible = not on
		ticket.Visible = ticket.Visible and not bare
		berries.Root.Visible = not bare
	end

	function hud:SetMode(mode: string)
		modes:Set(mode)
	end

	function hud:SetTicket(active: string?, offered: string?)
		local name = active or offered
		ticket.Visible = name ~= nil and (active ~= nil or not bare)
		ticketRow.Visible = active == nil
		ticket.Size = UDim2.fromOffset(modeCfg.Width, if active then 76 else ticketCfg.Height)
		ticketTitle.Text = Strings.get(if active then "Ticket.Active" else "Ticket.Title")
		if name then
			ticketName.Text = name
			ticketName.TextSize = UIKit.fitText(name, 28, 16, modeCfg.Width - 24)
		end
	end
	hud:SetTicket(nil, nil)

	function hud:Show(mode: string)
		stopCursor()
		ended = false
		refreshInput()
		bamboo:Reset()
		setCursor(0)
		life = life or RunService.RenderStepped:Connect(function(dt: number)
			bamboo:Step(dt)
		end)
		prompt.Visible = true
		catcher.Visible = true
		modes:Set(mode)
		promptTween:Play()
		gui.Enabled = true
		visible = true
		-- Le choix du mode a pu s'effacer seul après un lancer : on remet toujours les deux en place
		UIKit.tween(
			holder,
			SLIDE_SECONDS,
			{ Position = UDim2.fromScale(if UIKit.isPhone() then look.PhoneX else look.X, look.Y) },
			Enum.EasingStyle.Back
		)
		UIKit.tween(modes.Root, SLIDE_SECONDS, { Position = modesShown }, Enum.EasingStyle.Back)
		UIKit.tween(leaveHolder, SLIDE_SECONDS, { Position = leaveShown }, Enum.EasingStyle.Back)
		UIKit.tween(ticket, SLIDE_SECONDS, { Position = ticketShown }, Enum.EasingStyle.Back)
		berries:Refresh()
		UIKit.tween(berries.Root, SLIDE_SECONDS, { Position = berries.Shown }, Enum.EasingStyle.Back)
	end

	function hud:ShownAt(): number?
		return shownAt
	end

	function hud:Run(startAt: number)
		stopCursor()
		shownAt = nil
		local wasGold = false
		connection = RunService.RenderStepped:Connect(function()
			local now = Workspace:GetServerTimeNow()
			shownAt = now
			local elapsed = now - startAt
			local position = GaugeMath.positionAt(elapsed, gauge)
			local ghosts = {}
			for index in look.Blade.Ghosts do
				ghosts[index] = GaugeMath.positionAt(elapsed - index * look.Blade.GhostSeconds, gauge)
			end
			setCursor(position, ghosts)
			local isGold = position > goldFrom
			if isGold and not wasGold then
				UIKit.playSound("gauge_tick") -- la lame entre dans la pointe dorée
			end
			wasGold = isGold
		end)
	end

	-- La lame s'arrête et prend son élan dès l'appui
	function hud:Freeze()
		stopCursor()
		if not ended then
			bamboo:Ready()
		end
		ended = true
		catcher.Visible = false
		promptTween:Cancel()
		promptScale.Scale = 1
		prompt.Visible = false
	end

	function hud:ShowResult(result: number, exceptional: boolean)
		hud:Freeze()
		local position = GaugeMath.positionOf(result, gauge)
		setCursor(position)
		bamboo:Cut(position, exceptional)
		UIKit.playSound("gauge_cut")
		UIKit.pulse(valueScale, look.Value.Boost)
		local away = {
			[modes.Root] = modesHidden,
			[leaveHolder] = leaveHidden,
			[ticket] = ticketHidden,
			[berries.Root] = berries.Hidden,
		}
		for object, goal in away :: { [Frame]: UDim2 } do
			UIKit.tween(object, SLIDE_SECONDS, { Position = goal }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
		if exceptional then
			prompt.Text = Strings.get("Launch.Exceptional")
			prompt.TextColor3 = UIKit.hex(colors.Energy)
			prompt.Visible = true
			UIKit.pulse(promptScale, 1.5)
		end
	end

	function hud:Hide()
		stopCursor()
		catcher.Visible = false
		promptTween:Cancel()
		if not visible then
			return
		end
		visible = false
		local goals = {
			[holder] = hidden,
			[modes.Root] = modesHidden,
			[leaveHolder] = leaveHidden,
			[ticket] = ticketHidden,
			[berries.Root] = berries.Hidden,
		} :: { [Frame]: UDim2 }
		for object, goal in goals do
			UIKit.tween(object, SLIDE_SECONDS, { Position = goal }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
		task.delay(SLIDE_SECONDS, function()
			if not visible then
				gui.Enabled = false
				if life then
					life:Disconnect()
					life = nil
				end
				bamboo:Reset()
			end
		end)
	end

	return hud
end

return GaugeHud
