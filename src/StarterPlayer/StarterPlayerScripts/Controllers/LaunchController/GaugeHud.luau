--!strict
-- UI de la plateforme (doc 04 §5) : sélecteur de mode LANCER / SNIPER, bouton de lancement,
-- jauge 0–25 avec sa zone EXCEPTIONNELLE dorée, valeur obtenue.
-- Le curseur suit Shared/GaugeMath sur l'heure du serveur : c'est le même calcul que celui du
-- serveur, qui seul décide de la valeur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Launch = require(ReplicatedStorage.Config.Launch)
local Theme = require(ReplicatedStorage.Config.Theme)
local GaugeMath = require(ReplicatedStorage.Shared.GaugeMath)
local Strings = require(ReplicatedStorage.Shared.Strings)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

export type Callbacks = {
	OnMode: (mode: string) -> (),
	OnLaunch: () -> (),
	OnStop: () -> (),
}

export type Hud = {
	ShowReady: (self: Hud, mode: string) -> (),
	SetMode: (self: Hud, mode: string) -> (),
	ShowGauge: (self: Hud, startAt: number) -> (),
	Freeze: (self: Hud) -> (),
	ShowResult: (self: Hud, value: number, exceptional: boolean) -> (),
	Hide: (self: Hud) -> (),
}

local MODES = { "Throw", "Sniper" }
local BAR_WIDTH, BAR_HEIGHT = 600, 40 -- doc 04 §5
local HOLDER_WIDTH, HOLDER_HEIGHT = 660, 300
local BOTTOM_MARGIN = 0.11 -- part de la hauteur d'écran laissée sous la jauge (hotbar)
local TILE_WIDTH, TILE_HEIGHT, TILE_GAP = 250, 76, 20
local LAUNCH_WIDTH, LAUNCH_HEIGHT = 340, 72
local RESULT_SIZE, HINT_SIZE, TICK_SIZE = 84, 30, 22
local SLIDE_SECONDS = 0.2
local SHIMMER_SECONDS = 0.9

local GaugeHud = {}

function GaugeHud.new(callbacks: Callbacks): Hud
	local gauge = Launch.Gauge
	local colors = Theme.Colors

	local gui = UIKit.screen("Launch", 5)
	gui.Enabled = false

	-- Pendant la jauge, un clic ou un toucher n'importe où arrête le curseur
	local catcher = Instance.new("TextButton")
	catcher.Name = "StopCatcher"
	catcher.Size = UDim2.fromScale(1, 1)
	catcher.BackgroundTransparency = 1
	catcher.Text = ""
	catcher.Visible = false
	catcher.Parent = gui
	catcher.MouseButton1Down:Connect(function()
		callbacks.OnStop()
	end)

	local holder = UIKit.frame(gui, "Holder", UDim2.fromOffset(HOLDER_WIDTH, HOLDER_HEIGHT))
	holder.AnchorPoint = Vector2.new(0.5, 1)
	local shown = UDim2.fromScale(0.5, 1 - BOTTOM_MARGIN)
	local hidden = UDim2.new(0.5, 0, 1, HOLDER_HEIGHT)
	holder.Position = hidden
	UIKit.autoScale(holder, Theme.Design.PhoneAction)

	-- Valeur obtenue (« 17 » ou « EXCEPTIONNEL ! »)
	local result = UIKit.label({
		Name = "Result",
		TextSize = RESULT_SIZE,
		Title = true,
		Size = UDim2.new(1, 0, 0, RESULT_SIZE + 10),
		Parent = holder,
	})
	result.Position = UDim2.fromOffset(0, 40)
	result.Visible = false
	local resultScale = Instance.new("UIScale")
	resultScale.Parent = result

	local hint = UIKit.label({
		Name = "Hint",
		Text = Strings.get("Launch.Stop"),
		TextSize = HINT_SIZE,
		Size = UDim2.new(1, 0, 0, HINT_SIZE + 8),
		Parent = holder,
	})
	hint.Position = UDim2.fromOffset(0, 140)
	hint.Visible = false

	-- Sélecteur de mode : deux tuiles côte à côte, l'active en orange
	local tiles =
		UIKit.frame(holder, "Modes", UDim2.fromOffset(TILE_WIDTH * 2 + TILE_GAP, TILE_HEIGHT + Theme.Button.Lip))
	tiles.AnchorPoint = Vector2.new(0.5, 0)
	tiles.Position = UDim2.new(0.5, 0, 0, 96)
	local tileByMode: { [string]: UIKit.Button } = {}
	for index, mode in MODES do
		local tile = UIKit.Button("idle", Strings.get(`Mode.{mode}`), TILE_WIDTH, TILE_HEIGHT)
		tile.Root.Name = mode
		tile.Root.Position = UDim2.fromOffset((index - 1) * (TILE_WIDTH + TILE_GAP), 0)
		tile.Root.Parent = tiles
		tile.Face.Activated:Connect(function()
			callbacks.OnMode(mode)
		end)
		tileByMode[mode] = tile

		if not Launch.Modes[mode] then
			-- Mode pas encore ouvert : pastille « BIENTÔT »
			local soon = UIKit.frame(tile.Face, "Soon", UDim2.fromOffset(110, 28), colors.Bubble)
			soon.AnchorPoint = Vector2.new(1, 0)
			soon.Position = UDim2.new(1, 8, 0, -12)
			soon.Rotation = 6
			UIKit.corner(soon, 14)
			UIKit.stroke(soon, 3, nil, true)
			UIKit.label({ Text = Strings.get("Launch.Soon"), TextSize = 18, Stroke = 0, Parent = soon })
		end
	end

	-- Bouton de lancement, avec la touche du clavier
	local launch = UIKit.Button("buy", Strings.get("Launch.Prompt"), LAUNCH_WIDTH, LAUNCH_HEIGHT)
	launch.Root.Name = "LaunchButton"
	launch.Root.AnchorPoint = Vector2.new(0.5, 0)
	launch.Root.Position = UDim2.new(0.5, 0, 0, 196)
	launch.Root.Parent = holder
	launch.Face.Activated:Connect(function()
		callbacks.OnLaunch()
	end)
	local key = UIKit.frame(launch.Face, "Key", UDim2.fromOffset(44, 44), colors.Ink)
	key.AnchorPoint = Vector2.new(0, 0.5)
	key.Position = UDim2.new(0, 14, 0.5, 0)
	UIKit.corner(key, 8)
	UIKit.label({ Text = "E", TextSize = 28, Stroke = 0, Parent = key })

	-- Jauge : partie 0 → 20 en dégradé, zone 20 → 25 dorée, graduations
	local bar = UIKit.frame(holder, "Gauge", UDim2.fromOffset(BAR_WIDTH, BAR_HEIGHT), colors.Ink)
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.5, 0, 0, 200)
	bar.Visible = false
	UIKit.corner(bar, Theme.Corner.Bar)
	UIKit.stroke(bar, 4, nil, true)

	local wide = 1 - gauge.ExceptionalWidth
	local power = UIKit.frame(bar, "Power", UDim2.fromScale(wide, 1), colors.WarmWhite)
	UIKit.corner(power, Theme.Corner.Bar)
	local powerGradient = Instance.new("UIGradient")
	powerGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, UIKit.hex(Theme.Gauge.Low)),
		ColorSequenceKeypoint.new(0.5, UIKit.hex(Theme.Gauge.Mid)),
		ColorSequenceKeypoint.new(1, UIKit.hex(Theme.Gauge.High)),
	})
	powerGradient.Parent = power

	local gold = UIKit.frame(bar, "Exceptional", UDim2.fromScale(gauge.ExceptionalWidth, 1), Theme.Gauge.Exceptional)
	gold.Position = UDim2.fromScale(wide, 0)
	UIKit.corner(gold, Theme.Corner.Bar)
	UIKit.stroke(gold, 2, nil, true)
	-- Scintillement : une bande claire traverse la zone dorée en boucle
	local shimmer = Instance.new("UIGradient")
	shimmer.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.5, UIKit.hex(colors.WarmWhite):Lerp(Color3.new(1, 1, 1), 0.5)),
		ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1)),
	})
	shimmer.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.5, 0.45),
		NumberSequenceKeypoint.new(1, 0),
	})
	shimmer.Rotation = 20
	shimmer.Offset = Vector2.new(-1, 0)
	shimmer.Parent = gold
	local shimmerTween: Tween? = nil

	for _, tick in gauge.Ticks do
		local label = UIKit.label({
			Name = `Tick{tick}`,
			Text = tostring(tick),
			TextSize = TICK_SIZE,
			Size = UDim2.fromOffset(50, TICK_SIZE + 4),
			Parent = bar,
		})
		label.AnchorPoint = Vector2.new(0.5, 0)
		label.Position = UDim2.new(GaugeMath.positionOf(tick, gauge), 0, 1, 8)
	end

	-- Curseur blanc : pointe au-dessus de la barre, trait à travers
	local cursor = UIKit.frame(bar, "Cursor", UDim2.fromOffset(0, 0))
	cursor.ZIndex = 3
	local needle = UIKit.frame(cursor, "Needle", UDim2.fromOffset(6, BAR_HEIGHT + 12), colors.WarmWhite)
	needle.AnchorPoint = Vector2.new(0.5, 0)
	needle.Position = UDim2.fromOffset(0, -6)
	needle.ZIndex = 3
	UIKit.corner(needle, 3)
	UIKit.stroke(needle, 2, nil, true)
	local head = UIKit.frame(cursor, "Head", UDim2.fromOffset(22, 22), colors.WarmWhite)
	head.AnchorPoint = Vector2.new(0.5, 0.5)
	head.Position = UDim2.fromOffset(0, -14)
	head.Rotation = 45
	head.ZIndex = 4
	UIKit.corner(head, 4)
	UIKit.stroke(head, 3, nil, true)

	local connection: RBXScriptConnection? = nil
	local visible = false

	local function stopCursor()
		if connection then
			connection:Disconnect()
			connection = nil
		end
	end

	local function setCursor(position: number)
		cursor.Position = UDim2.fromScale(position, 0)
	end

	local function open()
		gui.Enabled = true
		if not visible then
			visible = true
			UIKit.tween(holder, SLIDE_SECONDS, { Position = shown }, Enum.EasingStyle.Back)
		end
	end

	local hud = {} :: Hud

	function hud:SetMode(mode: string)
		for name, tile in tileByMode do
			tile:SetVariant(if name == mode then "primary" else "idle")
		end
	end

	function hud:ShowReady(mode: string)
		stopCursor()
		catcher.Visible = false
		result.Visible = false
		hint.Visible = false
		bar.Visible = false
		tiles.Visible = true
		launch.Root.Visible = true
		hud:SetMode(mode)
		open()
	end

	function hud:ShowGauge(startAt: number)
		stopCursor()
		tiles.Visible = false
		launch.Root.Visible = false
		result.Visible = false
		hint.Visible = true
		bar.Visible = true
		catcher.Visible = true
		open()

		if not shimmerTween then
			local info = TweenInfo.new(SHIMMER_SECONDS, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1)
			shimmerTween = game:GetService("TweenService"):Create(shimmer, info, { Offset = Vector2.new(1, 0) })
		end
		if shimmerTween then
			shimmerTween:Play()
		end

		local wasGold = false
		setCursor(0)
		connection = RunService.RenderStepped:Connect(function()
			local position = GaugeMath.positionAt(Workspace:GetServerTimeNow() - startAt, gauge)
			setCursor(position)
			local isGold = position > wide
			if isGold and not wasGold then
				UIKit.playSound("gauge_tick") -- le curseur entre dans la zone dorée
			end
			wasGold = isGold
		end)
	end

	-- Le curseur s'arrête tout de suite au clic ; le serveur donne ensuite la valeur exacte
	function hud:Freeze()
		stopCursor()
		catcher.Visible = false
		hint.Visible = false
	end

	function hud:ShowResult(value: number, exceptional: boolean)
		stopCursor()
		catcher.Visible = false
		hint.Visible = false
		setCursor(GaugeMath.positionOf(value, gauge))
		if exceptional then
			result.Text = Strings.get("Launch.Exceptional")
			result.TextColor3 = UIKit.hex(colors.Energy)
		else
			result.Text = tostring(math.floor(value + 0.5))
			result.TextColor3 = UIKit.hex(colors.WarmWhite)
		end
		result.Visible = true
		UIKit.pulse(resultScale, if exceptional then 1.5 else 1.25)
	end

	function hud:Hide()
		stopCursor()
		if shimmerTween then
			shimmerTween:Cancel()
			shimmer.Offset = Vector2.new(-1, 0)
		end
		catcher.Visible = false
		if visible then
			visible = false
			UIKit.tween(holder, SLIDE_SECONDS, { Position = hidden }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(SLIDE_SECONDS, function()
				if not visible then
					gui.Enabled = false
				end
			end)
		end
	end

	return hud
end

return GaugeHud
