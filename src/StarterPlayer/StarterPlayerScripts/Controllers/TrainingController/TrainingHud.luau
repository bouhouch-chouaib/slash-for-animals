--!strict
-- UI de l'entraînement (doc 02 §11, doc 04 §3) : en haut au centre « RANGE : X · PROCHAIN : BIOME »
-- avec sa barre, « SÉRIE x1,6 » et le chrono du x2 ; en bas le gros bouton rouge QUITTER ;
-- et la bulle violette « x2 » à cliquer (balancement, anneau du temps restant, main qui tape).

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

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Icons = require(UI:WaitForChild("Icons"))
local UIKit = require(UI:WaitForChild("UIKit"))

local BAR_WIDTH = 560
local BUBBLE_SIZE = 150
local RING_GAP = 20 -- écart entre le cercle x2 et le bord de l'anneau du compte à rebours
local RING_THICK = 9
local RING_URGENT = 1 -- secondes restantes où l'anneau vire au rouge
local ROCK_DEGREES = 12 -- balancement du cercle, de chaque côté
local ROCK_SECONDS = 0.45 -- un aller
local HAND_SIZE = 78
local HAND_TIP = Vector2.new(0.31, 0.06) -- bout de l'index dans l'icône « Tap »
local TAP_PERIOD = 0.7
local TAP_PRESS = 0.1
local TAP_RELEASE = 0.25
local POP_GROW = 0.08
local POP_SHRINK = 0.2
local POP_WAVE = 0.45
local STREAK_GROWTH = 0.35 -- la série grossit jusqu'à +35 % au multiplicateur max

export type Hud = {
	Show: (self: Hud) -> (),
	Hide: (self: Hud) -> (),
	SetRange: (self: Hud, range: number) -> (),
	SetStreak: (self: Hud, streak: number) -> (),
	SetBoost: (self: Hud, hits: number) -> (),
	ShowBubble: (self: Hud, id: number, x: number, y: number, expiresIn: number, onClick: (id: number) -> ()) -> (),
	PopBubble: (self: Hud, id: number, clicked: boolean?) -> (),
	OnQuit: (self: Hud, callback: () -> ()) -> (),
}

-- Une bulle affichée : ce qu'on anime à l'éclatement, et le chrono à arrêter
type BubbleParts = {
	Root: TextButton,
	Scale: UIScale,
	Face: Frame,
	HandScale: UIScale,
	Ticker: RBXScriptConnection,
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

	local bubbles: { [number]: BubbleParts } = {}
	local lastStreak = Dummies.Streak.Start
	local boostHits = 0 -- coups x2 restants affichés
	local quitCallback: (() -> ())? = nil

	quit.Face.Activated:Connect(function()
		if quitCallback then
			quitCallback()
		end
	end)

	local hud = {} :: Hud

	function hud:Show()
		lastStreak = Dummies.Streak.Start
		boostHits = 0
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

	-- Coups x2 restants (0 : le x2 est fini, le cadre disparaît)
	function hud:SetBoost(hits: number)
		local grew = hits > boostHits
		boostHits = hits
		boost.Visible = hits > 0
		if hits > 0 then
			boostLabel.Text = Strings.get(
				if hits == 1 then "Train.BoostOne" else "Train.Boost",
				{ mult = Dummies.Bubble.Mult, n = hits }
			)
			UIKit.pulse(boostScale, if grew then 1.3 else 1.12)
		end
	end

	-- Onde de choc du clic : un anneau blanc puis un violet s'ouvrent et s'effacent
	local function shockwave(at: UDim2)
		local size = BUBBLE_SIZE * UIKit.screenScale()
		for index, color in { Theme.Colors.WarmWhite, Theme.Colors.Bubble } do
			local ring = Instance.new("Frame")
			ring.Name = "Shockwave"
			ring.BackgroundTransparency = 1
			ring.AnchorPoint = Vector2.new(0.5, 0.5)
			ring.Position = at
			ring.Size = UDim2.fromOffset(size, size)
			ring.ZIndex = 4
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(0.5, 0)
			round.Parent = ring
			local stroke = UIKit.stroke(ring, 14, color)
			ring.Parent = gui
			local delay = (index - 1) * 0.06
			local grow = size * (2.6 - index * 0.3)
			task.delay(delay, function()
				UIKit.tween(ring, POP_WAVE, { Size = UDim2.fromOffset(grow, grow) }, Enum.EasingStyle.Quad)
				UIKit.tween(stroke, POP_WAVE, { Thickness = 3 }, Enum.EasingStyle.Quad)
				-- L'anneau reste net au début de son ouverture, puis s'efface
				UIKit.tween(stroke, POP_WAVE, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end)
			task.delay(delay + POP_WAVE, function()
				ring:Destroy()
			end)
		end
	end

	-- `clicked` : éclatement satisfaisant (gonfle, flash, onde de choc) ; sinon elle se referme
	function hud:PopBubble(id: number, clicked: boolean?)
		local parts = bubbles[id]
		if not parts then
			return
		end
		bubbles[id] = nil
		parts.Root.Active = false
		parts.Ticker:Disconnect()
		UIKit.tween(parts.Face, 0.08, { Rotation = 0 })
		local life = Theme.Motion.Close
		if clicked then
			life = POP_GROW + POP_SHRINK
			local base = parts.Scale.Scale
			UIKit.tween(parts.Scale, POP_GROW, { Scale = base * 1.25 }, Enum.EasingStyle.Quad)
			parts.Face.BackgroundColor3 = UIKit.hex(Theme.Colors.WarmWhite)
			UIKit.tween(parts.Face, POP_GROW + POP_SHRINK, { BackgroundColor3 = UIKit.hex(Theme.Colors.Bubble) })
			UIKit.tween(parts.HandScale, POP_GROW, { Scale = 0.6 })
			shockwave(parts.Root.Position)
			task.delay(POP_GROW, function()
				UIKit.tween(parts.Scale, POP_SHRINK, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			end)
		else
			UIKit.tween(parts.Scale, life, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
		task.delay(life, function()
			parts.Root:Destroy()
		end)
	end

	-- La bulle : un cercle violet « x2 » qui se balance, l'anneau du temps restant autour, et une
	-- main qui tape dessus pour montrer qu'on clique
	function hud:ShowBubble(id: number, x: number, y: number, expiresIn: number, onClick: (id: number) -> ())
		local ringSize = BUBBLE_SIZE + RING_GAP * 2
		local root = Instance.new("TextButton")
		root.Name = "Bubble"
		root.Text = ""
		root.AutoButtonColor = false
		root.BackgroundTransparency = 1
		root.AnchorPoint = Vector2.new(0.5, 0.5)
		root.Position = UDim2.fromScale(x, y)
		root.Size = UDim2.fromOffset(ringSize, ringSize)
		root.ZIndex = 5
		local scale = Instance.new("UIScale")
		scale.Scale = 0
		scale.Parent = root

		-- Compte à rebours : une piste sombre, et l'anneau en deux moitiés coupées dont le dégradé
		-- tourne (il cache ce qui est écoulé)
		local inner = ringSize - RING_THICK * 2
		local track = Instance.new("Frame")
		track.Name = "Track"
		track.BackgroundTransparency = 1
		track.AnchorPoint = Vector2.new(0.5, 0.5)
		track.Position = UDim2.fromScale(0.5, 0.5)
		track.Size = UDim2.fromOffset(inner, inner)
		local trackRound = Instance.new("UICorner")
		trackRound.CornerRadius = UDim.new(0.5, 0)
		trackRound.Parent = track
		UIKit.stroke(track, RING_THICK, Theme.Colors.Ink, true).Transparency = 0.45
		track.Parent = root

		local strokes: { UIStroke } = {}
		local halves: { [string]: UIGradient } = {}
		for _, side in { "Left", "Right" } do
			local clip = Instance.new("Frame")
			clip.Name = `Timer{side}`
			clip.BackgroundTransparency = 1
			clip.ClipsDescendants = true
			clip.Position = UDim2.fromScale(if side == "Left" then 0 else 0.5, 0)
			clip.Size = UDim2.fromScale(0.5, 1)
			clip.ZIndex = 2
			local ring = Instance.new("Frame")
			ring.Name = "Ring"
			ring.BackgroundTransparency = 1
			ring.AnchorPoint = Vector2.new(0.5, 0.5)
			ring.Position = UDim2.fromScale(if side == "Left" then 1 else 0, 0.5)
			ring.Size = UDim2.fromOffset(inner, inner)
			local ringRound = Instance.new("UICorner")
			ringRound.CornerRadius = UDim.new(0.5, 0)
			ringRound.Parent = ring
			local stroke = UIKit.stroke(ring, RING_THICK, Theme.Colors.WarmWhite, true)
			local gradient = Instance.new("UIGradient")
			gradient.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.5, 0),
				NumberSequenceKeypoint.new(0.501, 1),
				NumberSequenceKeypoint.new(1, 1),
			})
			gradient.Parent = stroke
			ring.Parent = clip
			clip.Parent = root
			table.insert(strokes, stroke)
			halves[side] = gradient
		end

		-- Le cercle « x2 », qui se balance de gauche à droite
		local face = Instance.new("Frame")
		face.Name = "Face"
		face.AnchorPoint = Vector2.new(0.5, 0.5)
		face.Position = UDim2.fromScale(0.5, 0.5)
		face.Size = UDim2.fromOffset(BUBBLE_SIZE, BUBBLE_SIZE)
		face.BackgroundColor3 = UIKit.hex(Theme.Colors.Bubble)
		face.BorderSizePixel = 0
		face.ZIndex = 3
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = face
		UIKit.stroke(face, 5, Theme.Colors.WarmWhite, true)
		local shine = Instance.new("UIGradient")
		shine.Rotation = 60
		shine.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.72, 0.72, 0.72))
		shine.Parent = face
		UIKit.label({
			Text = Strings.get("Train.BubbleLabel", { mult = Dummies.Bubble.Mult }),
			TextSize = 72,
			Title = true,
			Parent = face,
		})
		local faceScale = Instance.new("UIScale")
		faceScale.Parent = face
		face.Parent = root

		-- La main : le bout de l'index (son point d'ancrage) posé en bas à droite du « x2 »
		local hand = Icons.build("Tap", HAND_SIZE)
		hand.Name = "Hand"
		hand.AnchorPoint = HAND_TIP
		local rest = UDim2.new(0.5, math.floor(BUBBLE_SIZE * 0.2), 0.5, math.floor(BUBBLE_SIZE * 0.2))
		hand.Position = rest
		hand.ZIndex = 4
		local handScale = Instance.new("UIScale")
		handScale.Parent = hand
		hand.Parent = root

		local expiresAt = os.clock() + expiresIn
		local white, red = UIKit.hex(Theme.Colors.WarmWhite), UIKit.hex(Theme.Colors.Close)
		local ticker = RunService.RenderStepped:Connect(function()
			local left = math.max(expiresAt - os.clock(), 0)
			local angle = math.clamp(left / expiresIn, 0, 1) * 360
			halves.Right.Rotation = math.min(angle, 180)
			halves.Left.Rotation = math.max(angle, 180)
			-- Dernière seconde : l'anneau vire au rouge
			local color = white:Lerp(red, math.clamp(1 - left / RING_URGENT, 0, 1))
			for _, stroke in strokes do
				stroke.Color = color
			end
		end)

		local parts: BubbleParts = { Root = root, Scale = scale, Face = face, HandScale = handScale, Ticker = ticker }
		bubbles[id] = parts
		root.Parent = gui

		-- Apparition en pop, puis le balancement et les tapes de la main
		UIKit.tween(scale, Theme.Motion.Open, { Scale = UIKit.screenScale() }, Enum.EasingStyle.Back)
		face.Rotation = -ROCK_DEGREES
		local rock = TweenInfo.new(ROCK_SECONDS, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		TweenService:Create(face, rock, { Rotation = ROCK_DEGREES }):Play()
		task.spawn(function()
			task.wait(Theme.Motion.Open)
			while bubbles[id] == parts do
				-- Appui : la main s'enfonce vers le bout du doigt, le cercle s'écrase un peu
				UIKit.tween(handScale, TAP_PRESS, { Scale = 0.86 }, Enum.EasingStyle.Quad)
				UIKit.tween(hand, TAP_PRESS, { Position = rest - UDim2.fromOffset(6, 7) }, Enum.EasingStyle.Quad)
				task.wait(TAP_PRESS)
				if bubbles[id] ~= parts then
					break
				end
				faceScale.Scale = 0.92
				UIKit.tween(faceScale, TAP_RELEASE, { Scale = 1 }, Enum.EasingStyle.Back)
				UIKit.tween(handScale, TAP_RELEASE, { Scale = 1 })
				UIKit.tween(hand, TAP_RELEASE, { Position = rest })
				task.wait(TAP_PERIOD - TAP_PRESS)
			end
		end)

		root.Activated:Connect(function()
			if bubbles[id] == parts then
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
