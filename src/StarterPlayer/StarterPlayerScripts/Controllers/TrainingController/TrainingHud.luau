--!strict
-- UI de l'entraînement (doc 02 §11, doc 04 §3) : en haut au centre « RANGE : X · PROCHAIN : BIOME »
-- avec sa barre, « SÉRIE x1,6 » et le chrono du x2 ; en bas le gros bouton rouge QUITTER ;
-- et la bulle violette « x2 » à cliquer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Dummies = require(ReplicatedStorage.Config.Dummies)
local Theme = require(ReplicatedStorage.Config.Theme)
local Zones = require(ReplicatedStorage.Config.Zones)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Strings = require(ReplicatedStorage.Shared.Strings)
local TrainingMath = require(ReplicatedStorage.Shared.TrainingMath)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

local BAR_WIDTH = 560
local BUBBLE_SIZE = 150
local STREAK_GROWTH = 0.35 -- la série grossit jusqu'à +35 % au multiplicateur max

export type Hud = {
	Show: (self: Hud) -> (),
	Hide: (self: Hud) -> (),
	SetRange: (self: Hud, range: number) -> (),
	SetStreak: (self: Hud, streak: number) -> (),
	SetBoost: (self: Hud, seconds: number) -> (),
	ShowBubble: (self: Hud, id: number, x: number, y: number, expiresIn: number, onClick: (id: number) -> ()) -> (),
	PopBubble: (self: Hud, id: number) -> (),
	OnQuit: (self: Hud, callback: () -> ()) -> (),
}

local TrainingHud = {}

local function abbreviate(value: number): string
	return NumberFormat.abbreviate(value, Strings.get("Format.DecimalSep"))
end

-- 1.6 → "1,6" en français
local function decimal(value: number): string
	return (string.gsub(string.format("%.1f", value), "%.", Strings.get("Format.DecimalSep")))
end

function TrainingHud.create(): Hud
	local gui = UIKit.screen("Training", 20)
	gui.Enabled = false

	-- Haut centre : Range, prochain biome, barre, série
	local top = UIKit.frame(gui, "Top", UDim2.fromOffset(BAR_WIDTH + 200, 190))
	top.AnchorPoint = Vector2.new(0.5, 0)
	top.Position = UDim2.new(0.5, 0, 0, 56)
	UIKit.autoScale(top)
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = top

	local title = UIKit.label({ Name = "Title", TextSize = 36, Size = UDim2.new(1, 0, 0, 44), Parent = top })
	title.LayoutOrder = 1
	local bar = UIKit.ProgressBar(BAR_WIDTH, 34, Theme.Colors.Range)
	bar.Root.LayoutOrder = 2
	bar.Root.Parent = top

	local streakRow = UIKit.frame(top, "StreakRow", UDim2.new(1, 0, 0, 56))
	streakRow.LayoutOrder = 3
	local rowLayout = Instance.new("UIListLayout")
	rowLayout.FillDirection = Enum.FillDirection.Horizontal
	rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	rowLayout.Padding = UDim.new(0, 16)
	rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rowLayout.Parent = streakRow

	local streakLabel =
		UIKit.label({ Name = "Streak", TextSize = 38, Size = UDim2.fromOffset(280, 50), Parent = streakRow })
	streakLabel.LayoutOrder = 1
	local streakScale = Instance.new("UIScale")
	streakScale.Parent = streakLabel

	local boost = UIKit.frame(streakRow, "Boost", UDim2.fromOffset(150, 44), Theme.Colors.Bubble)
	boost.LayoutOrder = 2
	boost.Visible = false
	UIKit.corner(boost, Theme.Corner.Tile)
	UIKit.stroke(boost, 3, nil, true)
	local boostLabel = UIKit.label({ Name = "Value", TextSize = 28, Parent = boost })
	local boostScale = Instance.new("UIScale")
	boostScale.Parent = boost

	-- Bas centre : QUITTER
	-- (le bouton anime sa propre échelle au survol : l'échelle de l'écran est sur son support)
	local quitHolder = UIKit.frame(gui, "QuitHolder", UDim2.fromOffset(320, 80))
	quitHolder.AnchorPoint = Vector2.new(0.5, 1)
	quitHolder.Position = UDim2.new(0.5, 0, 1, -70)
	UIKit.autoScale(quitHolder)
	local quit = UIKit.Button("danger", Strings.get("Train.Leave"), 320, 76)
	quit.Root.Name = "Quit"
	quit.Root.Parent = quitHolder

	local bubbles: { [number]: TextButton } = {}
	local lastStreak = Dummies.Streak.Start
	local boostUntil = 0
	local quitCallback: (() -> ())? = nil

	quit.Face.Activated:Connect(function()
		if quitCallback then
			quitCallback()
		end
	end)

	-- Chrono du x2
	RunService.Heartbeat:Connect(function()
		if not gui.Enabled or not boost.Visible then
			return
		end
		local left = boostUntil - os.clock()
		if left <= 0 then
			boost.Visible = false
		else
			boostLabel.Text = Strings.get("Train.Boost", { mult = Dummies.Bubble.Mult, s = math.ceil(left) })
		end
	end)

	local hud = {} :: Hud

	function hud:Show()
		lastStreak = Dummies.Streak.Start
		boostUntil = 0
		boost.Visible = false
		for id in bubbles do
			hud:PopBubble(id)
		end
		gui.Enabled = true
		quit.Scale.Scale = 0.6
		UIKit.tween(quit.Scale, Theme.Motion.Open, { Scale = 1 }, Enum.EasingStyle.Back)
	end

	function hud:Hide()
		gui.Enabled = false
		for id in bubbles do
			hud:PopBubble(id)
		end
	end

	function hud:SetRange(range: number)
		local nextZone = TrainingMath.nextZone(range, Zones.List, Zones.lastPlayableIndex())
		if nextZone then
			title.Text = Strings.get("Train.RangeNext", {
				range = abbreviate(range),
				zone = Strings.upper(Strings.get(`Zone.{nextZone.Id}`)),
			})
			local text =
				Strings.get("Format.Fraction", { a = abbreviate(range), b = abbreviate(nextZone.RangeRequired) })
			bar:Set(range, nextZone.RangeRequired, text)
		else
			title.Text = Strings.get("Train.RangeMax", { range = abbreviate(range) })
			bar:Set(1, 1, abbreviate(range))
		end
	end

	function hud:SetStreak(streak: number)
		local cfg = Dummies.Streak
		streakLabel.Text = Strings.get("Train.Streak", { n = decimal(streak) })
		streakLabel.TextColor3 =
			UIKit.hex(if streak >= cfg.GoldFrom then Theme.Colors.Energy else Theme.Colors.WarmWhite)
		local base = 1 + STREAK_GROWTH * (streak - cfg.Start) / math.max(cfg.Max - cfg.Start, 0.1)
		if streak > lastStreak then
			-- Nouveau palier : le texte saute puis se pose à sa nouvelle taille
			streakScale.Scale = base * Theme.Motion.PulseScale
			UIKit.tween(streakScale, Theme.Motion.Pulse, { Scale = base })
		else
			streakScale.Scale = base
		end
		lastStreak = streak
	end

	function hud:SetBoost(seconds: number)
		boostUntil = os.clock() + seconds
		boost.Visible = true
		UIKit.pulse(boostScale, 1.3)
	end

	function hud:PopBubble(id: number)
		local bubble = bubbles[id]
		if not bubble then
			return
		end
		bubbles[id] = nil
		bubble.Active = false
		local scale = bubble:FindFirstChildOfClass("UIScale")
		if scale then
			UIKit.tween(scale, Theme.Motion.Close, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
		task.delay(Theme.Motion.Close, function()
			bubble:Destroy()
		end)
	end

	function hud:ShowBubble(id: number, x: number, y: number, expiresIn: number, onClick: (id: number) -> ())
		local bubble = Instance.new("TextButton")
		bubble.Name = "Bubble"
		bubble.Text = ""
		bubble.AutoButtonColor = false
		bubble.AnchorPoint = Vector2.new(0.5, 0.5)
		bubble.Position = UDim2.fromScale(x, y)
		bubble.Size = UDim2.fromOffset(BUBBLE_SIZE, BUBBLE_SIZE)
		bubble.BackgroundColor3 = UIKit.hex(Theme.Colors.Bubble)
		bubble.BorderSizePixel = 0
		bubble.ZIndex = 5
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = bubble
		UIKit.stroke(bubble, 5, Theme.Colors.WarmWhite, true)
		local shine = Instance.new("UIGradient")
		shine.Rotation = 60
		shine.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.72, 0.72, 0.72))
		shine.Parent = bubble
		local text = UIKit.label({
			Text = Strings.get("Train.BubbleLabel", { mult = Dummies.Bubble.Mult }),
			TextSize = 72,
			Title = true,
			Parent = bubble,
		})
		text.ZIndex = 6

		local scale = Instance.new("UIScale")
		scale.Scale = 0
		scale.Parent = bubble
		bubble.Parent = gui
		bubbles[id] = bubble

		-- Apparition en pop, puis elle « respire » jusqu'à expirer
		local target = UIKit.screenScale()
		UIKit.tween(scale, Theme.Motion.Open, { Scale = target }, Enum.EasingStyle.Back)
		task.delay(Theme.Motion.Open, function()
			if bubbles[id] == bubble then
				local info = TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
				TweenService:Create(scale, info, { Scale = target * 1.08 }):Play()
			end
		end)

		bubble.Activated:Connect(function()
			if bubbles[id] == bubble then
				onClick(id)
			end
		end)
		task.delay(expiresIn, function()
			hud:PopBubble(id)
		end)
	end

	function hud:OnQuit(callback: () -> ())
		quitCallback = callback
	end

	return hud
end

return TrainingHud
