--!strict
-- UI de la plateforme (doc 04 §5) : à droite du personnage, la jauge 0–25 en tube vertical, son curseur
-- toujours en mouvement et « CLIQUE POUR LANCER ! » ; au bord droit, le choix du mode.
-- Un seul appui, n'importe où, arrête le curseur et lance.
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
local ModeSwitch = require(script.Parent.ModeSwitch)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Icons = require(UI:WaitForChild("Icons"))
local UIKit = require(UI:WaitForChild("UIKit"))

export type Callbacks = {
	OnMode: (mode: string) -> (),
	OnLaunch: () -> (),
	OnLeave: () -> (),
}

export type Hud = {
	Show: (self: Hud, mode: string) -> (), -- jauge à l'arrêt, en attendant le départ du serveur
	SetMode: (self: Hud, mode: string) -> (),
	Run: (self: Hud, startAt: number) -> (),
	Freeze: (self: Hud) -> (),
	ShowResult: (self: Hud, value: number, exceptional: boolean) -> (),
	Hide: (self: Hud) -> (),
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

	-- Groupe centré sur le tube ; le texte est dessous
	local promptHeight = look.Prompt.TextSize + 12
	local holder =
		UIKit.frame(gui, "Gauge", UDim2.fromOffset(look.Prompt.Width, look.Height + look.Prompt.Gap + promptHeight))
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

	-- Tube : dégradé de 0 à 20, zone 20 → 25 dorée au sommet, traits, graduations à gauche, reflet
	local wide = 1 - gauge.ExceptionalWidth
	local tube = UIKit.frame(holder, "Tube", UDim2.fromOffset(look.Width, look.Height), "#FFFFFF")
	tube.AnchorPoint = Vector2.new(0.5, 0)
	tube.Position = UDim2.fromScale(0.5, 0)
	UIKit.corner(tube, look.Width / 2)
	UIKit.stroke(tube, look.Stroke, nil, true)
	local top, high = gauge.ExceptionalWidth, UIKit.hex(look.High)
	local fill = Instance.new("UIGradient")
	fill.Rotation = 90
	fill.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, UIKit.hex(look.Exceptional)),
		ColorSequenceKeypoint.new(top, UIKit.hex(look.Exceptional)),
		ColorSequenceKeypoint.new(top + 0.001, high),
		ColorSequenceKeypoint.new(top + wide / 2, UIKit.hex(look.Mid)),
		ColorSequenceKeypoint.new(1, UIKit.hex(look.Low)),
	})
	fill.Parent = tube

	-- Éclat de la zone dorée : un voile clair, limité au sommet du tube, qui bat
	local glow = UIKit.frame(tube, "Exceptional", UDim2.fromScale(1, 1), colors.WarmWhite)
	glow.BackgroundTransparency = 1
	UIKit.corner(glow, look.Width / 2)
	local veil = Instance.new("UIGradient")
	veil.Rotation = 90
	veil.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(top, 0),
		NumberSequenceKeypoint.new(top + 0.001, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	veil.Parent = glow
	local glowTween = TweenService:Create(
		glow,
		TweenInfo.new(look.Glow.Seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ BackgroundTransparency = look.Glow.Transparency }
	)

	for _, tick in gauge.Ticks do
		local y = 1 - GaugeMath.positionOf(tick, gauge)
		if tick > 0 then
			local line = UIKit.frame(tube, `Line{tick}`, UDim2.new(1, 0, 0, look.Line.Height), colors.Ink)
			line.AnchorPoint = Vector2.new(0, 0.5)
			line.Position = UDim2.fromScale(0, y)
			line.BackgroundTransparency = look.Line.Transparency
		end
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
		label.Position = UDim2.new(0, -look.Tick.Gap, y, 0)
	end

	local shine =
		UIKit.frame(tube, "Shine", UDim2.new(0, look.Shine.Width, 1, -look.Shine.Margin * 2), colors.WarmWhite)
	shine.Position = UDim2.fromOffset(look.Shine.X, look.Shine.Margin)
	shine.BackgroundTransparency = look.Shine.Transparency
	UIKit.corner(shine, look.Shine.Width / 2)

	local star = Icons.build("GaugeStar", look.Star.Size)
	star.AnchorPoint = Vector2.new(0.5, 0.5)
	star.Position = UDim2.new(0.5, 0, 0, look.Star.Y)
	star.ZIndex = 2
	star.Parent = tube
	local starScale = Instance.new("UIScale")
	starScale.Parent = star

	-- Curseur : pastille blanche en travers du tube, valeur à sa droite
	local cursor =
		UIKit.frame(tube, "Cursor", UDim2.fromOffset(look.Cursor.Width, look.Cursor.Height), colors.WarmWhite)
	cursor.AnchorPoint = Vector2.new(0.5, 0.5)
	cursor.ZIndex = 3
	UIKit.corner(cursor, look.Cursor.Height / 2)
	UIKit.stroke(cursor, look.Stroke, nil, true)
	local value = UIKit.label({
		Name = "Value",
		Font = Theme.Fonts.Button,
		TextSize = look.Value.TextSize,
		XAlign = Enum.TextXAlignment.Left,
		Size = UDim2.fromOffset(110, look.Value.TextSize + 8),
		Parent = cursor,
	})
	value.AnchorPoint = Vector2.new(0, 0.5)
	value.Position = UDim2.new(1, look.Value.Gap, 0.5, 0)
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
	prompt.Position = UDim2.new(0.5, 0, 0, look.Height + look.Prompt.Gap)
	local promptScale = Instance.new("UIScale")
	promptScale.Parent = prompt
	local promptBeat =
		TweenInfo.new(look.Prompt.BeatSeconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	local promptTween = TweenService:Create(promptScale, promptBeat, { Scale = look.Prompt.Beat })

	local connection: RBXScriptConnection? = nil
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

	local function stopCursor()
		if connection then
			connection:Disconnect()
			connection = nil
		end
	end

	local function setCursor(position: number)
		cursor.Position = UDim2.fromScale(0.5, 1 - position)
		value.Text = tostring(math.floor(GaugeMath.valueAt(position, gauge) + 0.5))
	end

	local hud = {} :: Hud

	function hud:SetMode(mode: string)
		modes:Set(mode)
	end

	function hud:Show(mode: string)
		stopCursor()
		ended = false
		refreshInput()
		setCursor(0)
		value.TextColor3 = UIKit.hex(colors.WarmWhite)
		prompt.Visible = true
		catcher.Visible = true
		modes:Set(mode)
		glowTween:Play()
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
	end

	function hud:Run(startAt: number)
		stopCursor()
		local wasGold = false
		connection = RunService.RenderStepped:Connect(function()
			local position = GaugeMath.positionAt(Workspace:GetServerTimeNow() - startAt, gauge)
			setCursor(position)
			local isGold = position > wide
			if isGold and not wasGold then
				UIKit.playSound("gauge_tick") -- le curseur entre dans la zone dorée
				UIKit.pulse(starScale, 1.3)
			end
			wasGold = isGold
		end)
	end

	-- Le curseur s'arrête tout de suite à l'appui ; le serveur donne ensuite la valeur exacte
	function hud:Freeze()
		stopCursor()
		ended = true
		catcher.Visible = false
		promptTween:Cancel()
		promptScale.Scale = 1
		prompt.Visible = false
	end

	function hud:ShowResult(result: number, exceptional: boolean)
		hud:Freeze()
		setCursor(GaugeMath.positionOf(result, gauge))
		UIKit.pulse(valueScale, look.Value.Boost)
		for object, goal in { [modes.Root] = modesHidden, [leaveHolder] = leaveHidden } :: { [Frame]: UDim2 } do
			UIKit.tween(object, SLIDE_SECONDS, { Position = goal }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
		if exceptional then
			value.TextColor3 = UIKit.hex(colors.Energy)
			prompt.Text = Strings.get("Launch.Exceptional")
			prompt.TextColor3 = UIKit.hex(colors.Energy)
			prompt.Visible = true
			UIKit.pulse(promptScale, 1.5)
			UIKit.pulse(starScale, 2)
		end
	end

	function hud:Hide()
		stopCursor()
		catcher.Visible = false
		glowTween:Cancel()
		promptTween:Cancel()
		if not visible then
			return
		end
		visible = false
		local goals =
			{ [holder] = hidden, [modes.Root] = modesHidden, [leaveHolder] = leaveHidden } :: { [Frame]: UDim2 }
		for object, goal in goals do
			UIKit.tween(object, SLIDE_SECONDS, { Position = goal }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
		task.delay(SLIDE_SECONDS, function()
			if not visible then
				gui.Enabled = false
			end
		end)
	end

	return hud
end

return GaugeHud
