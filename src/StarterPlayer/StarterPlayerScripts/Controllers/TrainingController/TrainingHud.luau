--!strict
-- UI de l'entraînement (doc 02 §11, doc 04 §3) : en haut au centre la Range en grand, le prochain
-- biome et la barre brillante, « SÉRIE x1,6 » ; en bas le gros bouton rouge QUITTER ; et la
-- bulle à cliquer, x2 violette ou x3 orange : gros bouton rond à tenons, main dorée qui tape dessus,
-- « x2 » qui déborde, anneau doré du temps restant.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Biomes = require(ReplicatedStorage.Config.Biomes)
local Dummies = require(ReplicatedStorage.Config.Dummies)
local Products = require(ReplicatedStorage.Config.Products)
local Theme = require(ReplicatedStorage.Config.Theme)
local Zones = require(ReplicatedStorage.Config.Zones)
local LaneMath = require(ReplicatedStorage.Shared.LaneMath)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Strings = require(ReplicatedStorage.Shared.Strings)
local TrainingMath = require(ReplicatedStorage.Shared.TrainingMath)
local PurchaseController = require(script.Parent.Parent.PurchaseController)
local RangeBar = require(script.Parent.RangeBar)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Icons = require(UI:WaitForChild("Icons"))
local RoundButton = require(UI:WaitForChild("RoundButton"))
local UIKit = require(UI:WaitForChild("UIKit"))

local BAR = Vector2.new(620, 50)
local BOOST = { X = 430, Y = 66, Left = 180 } -- bouton x2 Range ; Left : place de QUITTER, depuis le centre
local TOP = 40 -- marge avec le haut de l'écran, dans la maquette
local RANGE_ICON = 74
local RANGE_SIZE = 58 -- nombre ; l'intitulé « RANGE : » est plus petit
local RANGE_TITLE = 42
local NEXT_SIZE = 30
local STREAK_SIZE = 34
local ZONE_LIGHT = 0.25 -- nom du biome : couleur de son sol, tirée vers le blanc (lisible sur le ciel)
local ROCK_DEGREES = 12 -- balancement du cercle, de chaque côté
local ROCK_SECONDS = 0.45 -- un aller
local HAND_TIP = Vector2.new(0.27, 0.04) -- bout de l'index dans l'image « Tap »
local TAP_PERIOD = 0.7
local TAP_PRESS = 0.1
local TAP_RELEASE = 0.25
local POP_GROW = 0.08
local POP_SHRINK = 0.2
local POP_WAVE = 0.45
local BIOME_FULL = 1.1 -- biome atteint : la barre reste pleine et dit son nom ce temps, puis passe au suivant
local STREAK_GROWTH = 0.35 -- la série grossit jusqu'à +35 % au multiplicateur max

export type Hud = {
	Show: (self: Hud) -> (),
	Hide: (self: Hud) -> (),
	SetRange: (self: Hud, range: number) -> (),
	SetStreak: (self: Hud, streak: number) -> (),
	SetBoost: (self: Hud, mult: number) -> (),
	ShowBubble: (
		self: Hud,
		id: number,
		x: number,
		y: number,
		expiresIn: number,
		mult: number,
		onClick: (id: number) -> ()
	) -> (),
	PopBubble: (self: Hud, id: number, clicked: boolean?) -> (),
	OnQuit: (self: Hud, callback: () -> ()) -> (),
	SetQuit: (self: Hud, shown: boolean) -> (), -- QUITTER se montre, ou attend (tutoriel)
}

-- Une bulle affichée : ce qu'on anime à l'éclatement, et le chrono à arrêter
type BubbleParts = {
	Root: TextButton,
	Color: string,
	Scale: UIScale,
	Face: Frame,
	Flash: Frame, -- éclair blanc du clic
	HandScale: UIScale,
	Ticker: RBXScriptConnection,
}

local TrainingHud = {}

-- Couleur d'un bonus : x2 violet, x3 orange
local function boostColor(mult: number): string
	return if mult >= Dummies.Bubble.Triple.Mult then Theme.Colors.BubbleTriple else Theme.Colors.Bubble
end

local function formatRange(value: number): string
	return NumberFormat.range(value, Strings.get("Format.DecimalSep"), Strings.get("Format.ThousandsSep"))
end

-- 1.6 → "1,6" en français
local function decimal(value: number): string
	return (string.gsub(string.format("%.2f", value), "%.", Strings.get("Format.DecimalSep")))
end

function TrainingHud.create(): Hud
	local gui = UIKit.screen("Training", 20)
	gui.Enabled = false

	-- Haut centre : Range, prochain biome, barre, série
	local top = UIKit.frame(gui, "Top", UDim2.fromOffset(BAR.X + 200, 250))
	top.AnchorPoint = Vector2.new(0.5, 0)
	top.Position = UDim2.fromScale(0.5, TOP / Theme.Design.Height)
	UIKit.autoScale(top)
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = top

	-- Ligne de textes centrés ensemble, chacun à sa taille et à sa couleur
	local function line(name: string, order: number, height: number, gap: number): Frame
		local row = UIKit.frame(top, name, UDim2.new(1, 0, 0, height))
		row.LayoutOrder = order
		local flow = Instance.new("UIListLayout")
		flow.FillDirection = Enum.FillDirection.Horizontal
		flow.HorizontalAlignment = Enum.HorizontalAlignment.Center
		flow.VerticalAlignment = Enum.VerticalAlignment.Center
		flow.Padding = UDim.new(0, gap)
		flow.SortOrder = Enum.SortOrder.LayoutOrder
		flow.Parent = row
		return row
	end
	local function text(row: Frame, name: string, order: number, size: number, color: string?): TextLabel
		local label = UIKit.chunkyLabel({
			Name = name,
			TextSize = size,
			Color = color,
			Size = UDim2.fromScale(0, 1),
			Parent = row,
		})
		label.AutomaticSize = Enum.AutomaticSize.X
		label.LayoutOrder = order
		return label
	end

	local rangeRow = line("RangeRow", 1, RANGE_ICON, 12)
	local rangeIcon = Icons.build("Range", RANGE_ICON)
	rangeIcon.LayoutOrder = 1
	rangeIcon.Parent = rangeRow
	text(rangeRow, "Title", 2, RANGE_TITLE).Text = Strings.get("Train.Range")
	local rangeValue = text(rangeRow, "Value", 3, RANGE_SIZE, Theme.Colors.Range)
	local rangeScale = Instance.new("UIScale")
	rangeScale.Parent = rangeValue

	local nextRow = line("NextRow", 2, NEXT_SIZE + 6, 8)
	local nextTitle = text(nextRow, "Title", 1, NEXT_SIZE)
	local nextZoneName = text(nextRow, "Zone", 2, NEXT_SIZE)
	local nextScale = Instance.new("UIScale")
	nextScale.Parent = nextZoneName

	local bar = RangeBar.new(BAR.X, BAR.Y)
	bar.Root.LayoutOrder = 3
	bar.Root.Parent = top

	local streakRow = line("StreakRow", 4, 56, 0)
	local streakLabel = text(streakRow, "Streak", 1, STREAK_SIZE)
	local streakScale = Instance.new("UIScale")
	streakScale.Parent = streakLabel

	-- Bas centre : QUITTER
	-- (le bouton anime sa propre échelle au survol : l'échelle de l'écran est sur son support)
	local quitHolder = UIKit.frame(gui, "QuitHolder", UDim2.fromOffset(320, 80))
	quitHolder.AnchorPoint = Vector2.new(0.5, 1)
	quitHolder.Position = UDim2.new(0.5, 0, 1, -70)
	UIKit.autoScale(quitHolder, Theme.Design.PhoneAction)
	local quit = UIKit.Button("danger", Strings.get("Train.Leave"), 320, 76)
	quit.Root.Name = "Quit"
	quit.Root.Parent = quitHolder

	-- x2 Range : proposé après deux minutes d'entraînement, à côté de QUITTER, une fois par séance
	local boostHolder = UIKit.frame(gui, "BoostHolder", UDim2.fromOffset(BOOST.Left + BOOST.X, 80))
	boostHolder.AnchorPoint = Vector2.new(0, 1)
	boostHolder.Position = UDim2.new(0.5, 0, 1, -70)
	UIKit.autoScale(boostHolder, Theme.Design.PhoneAction)
	local give = Products.ById.RangeBoost.Give
	local boostTitle = Strings.get("Offer.Boost", { n = math.floor((give and give.Boost or 0) / 60) })
	local boost = PurchaseController:Button("RangeBoost", BOOST.X, BOOST.Y, boostTitle)
	boost.Root.Name = "Boost"
	boost.Root.Position = UDim2.fromOffset(BOOST.Left, 4)
	boost.Root.Parent = boostHolder
	boostHolder.Visible = false
	local session = 0
	local function offerBoost(mine: number)
		while session == mine and (tonumber(Players.LocalPlayer:GetAttribute("BoostUntil")) or 0) > 0 do
			task.wait(1) -- un x2 tourne déjà : le suivant se propose quand il s'arrête
		end
		if session == mine and PurchaseController:CanOffer("RangeBoost") then
			boostHolder.Visible = true
			boost.Scale.Scale = 0.6
			UIKit.tween(boost.Scale, Theme.Motion.Open, { Scale = 1 }, Enum.EasingStyle.Back)
			UIKit.playSound("unlock_popup")
		end
	end
	PurchaseController.Delivered:Connect(function(id: string)
		if id == "RangeBoost" then
			boostHolder.Visible = false
		end
	end)

	local bubbles: { [number]: BubbleParts } = {}
	local lastStreak = Dummies.Streak.Start
	local lastRange = 0
	local shownRange = 0 -- nombre affiché : il roule vers lastRange
	local frameTicker: RBXScriptConnection? = nil
	local lastGoal: number? = nil -- seuil visé par la barre ; nil tant qu'elle n'a rien montré
	local wrapping = false -- biome atteint : la barre est pleine, puis passe au suivant
	local quitCallback: (() -> ())? = nil

	quit.Face.Activated:Connect(function()
		if quitCallback then
			quitCallback()
		end
	end)

	local hud = {} :: Hud

	function hud:SetQuit(shown: boolean)
		if quitHolder.Visible == shown then
			return
		end
		quitHolder.Visible = shown
		if shown then
			quit.Scale.Scale = 0.6
			UIKit.tween(quit.Scale, Theme.Motion.Open, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end

	-- Nombre de la barre et grand nombre du haut, qui roulent ensemble
	local function showNumbers()
		local whole = formatRange(math.floor(shownRange + 0.5))
		if rangeValue.Text ~= whole then
			rangeValue.Text = whole
		end
		local done, needed = TrainingMath.barProgress(math.min(shownRange, lastRange), Zones.List)
		if needed == lastGoal then
			bar:SetText(
				Strings.get("Format.Fraction", { a = formatRange(math.floor(done + 0.5)), b = formatRange(needed) })
			)
		end
	end

	function hud:Show()
		lastGoal = nil
		wrapping = false
		bar:Reset()
		if not frameTicker then
			frameTicker = RunService.RenderStepped:Connect(function(dt: number)
				if shownRange ~= lastRange then
					shownRange += (lastRange - shownRange) * (1 - math.exp(-Theme.TrainRoll * dt))
					if math.abs(lastRange - shownRange) < 0.5 then
						shownRange = lastRange
					end
					showNumbers()
				end
				bar:Step(dt)
			end)
		end
		lastStreak = Dummies.Streak.Start
		hud:SetBoost(1)
		for id in bubbles do
			hud:PopBubble(id)
		end
		gui.Enabled = true
		session += 1
		boostHolder.Visible = false
		task.delay(Products.Moments.RangeBoost.TrainSeconds, offerBoost, session)
		quit.Scale.Scale = 0.6
		UIKit.tween(quit.Scale, Theme.Motion.Open, { Scale = 1 }, Enum.EasingStyle.Back)
	end

	function hud:Hide()
		gui.Enabled = false
		if frameTicker then
			frameTicker:Disconnect()
			frameTicker = nil
		end
		session += 1
		for id in bubbles do
			hud:PopBubble(id)
		end
	end

	-- Barre et nom du biome visé, d'après la dernière Range reçue
	local function showProgress()
		local done, needed, nextZone = TrainingMath.barProgress(lastRange, Zones.List)
		nextTitle.Text = Strings.get(if nextZone then "Train.Next" else "Train.NextStep")
		nextZoneName.Visible = nextZone ~= nil
		if nextZone then
			nextZoneName.Text = Strings.upper(Strings.get(`Zone.{nextZone.Id}`))
			nextZoneName.TextColor3 = UIKit.hex(Biomes.ById[nextZone.Id].Ground[1])
				:Lerp(Color3.new(1, 1, 1), ZONE_LIGHT)
		end
		lastGoal = needed
		bar:Set(done, needed, Strings.get("Format.Fraction", { a = formatRange(done), b = formatRange(needed) }))
		showNumbers()
	end

	function hud:SetRange(range: number)
		local gained = range > lastRange
		if lastGoal == nil then
			shownRange = range -- ouverture : la vraie valeur, sans rouler depuis la séance d'avant
		end
		lastRange = range
		if wrapping then
			return -- elle repartira avec la dernière Range reçue
		end
		local _, needed = TrainingMath.barProgress(range, Zones.List)
		if lastGoal == nil or lastGoal == needed then
			local opening = lastGoal == nil
			showProgress()
			if gained and not opening then
				UIKit.pulse(rangeScale, 1.08)
				bar:Gain()
			end
			return
		end
		-- Biome atteint : la barre se remplit et dit son nom, puis redescend à ce qu'il a déjà fait vers le suivant
		wrapping = true
		UIKit.pulse(rangeScale, 1.2)
		local reached = Zones.List[LaneMath.unlockedIndex(range, Zones.List, #Zones.List)]
		bar:Complete(Strings.get("Train.NewBiome", { zone = Strings.upper(Strings.get(`Zone.{reached.Id}`)) }))
		local mine = session
		task.delay(BIOME_FULL, function()
			if session ~= mine then
				return -- il a quitté entre-temps
			end
			wrapping = false
			bar:Continue()
			showProgress()
			UIKit.pulse(nextScale, 1.3)
		end)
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

	-- La barre prend la couleur du bonus tant qu'il dure (`mult` = 1 : pas de bonus)
	function hud:SetBoost(mult: number)
		bar:Paint(if mult > 1 then boostColor(mult) else Theme.Colors.Range, mult > 1)
	end

	-- Onde de choc du clic : un anneau blanc puis un de la couleur de la bulle s'ouvrent et s'effacent
	local function shockwave(at: UDim2, hex: string)
		local size = Theme.TrainBubble.Disc * UIKit.screenScale()
		for index, color in { Theme.Colors.WarmWhite, hex } do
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
			parts.Flash.BackgroundTransparency = 0.1
			UIKit.tween(parts.Flash, POP_GROW + POP_SHRINK, { BackgroundTransparency = 1 })
			UIKit.tween(parts.HandScale, POP_GROW, { Scale = 0.6 })
			shockwave(parts.Root.Position, parts.Color)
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

	-- La bulle : un gros bouton rond (violet en x2, orange en x3) qui se balance, une main dorée qui tape
	-- dessus, « x2 » qui déborde en bas à droite, et l'anneau doré du temps restant, collé autour
	function hud:ShowBubble(
		id: number,
		x: number,
		y: number,
		expiresIn: number,
		mult: number,
		onClick: (id: number) -> ()
	)
		local color = boostColor(mult)
		local look = Theme.TrainBubble
		local button = RoundButton.new("Bubble", look, color)
		local root, scale, face, faceScale = button.Root, button.Scale, button.Face, button.FaceScale
		root.Position = UDim2.fromScale(x, y)
		root.ZIndex = 5
		scale.Scale = 0

		-- La main, centrée sur le disque, tenue par le bout de l'index : c'est là qu'elle appuie
		local hand = Icons.build("Tap", look.Hand)
		hand.Name = "Hand"
		hand.AnchorPoint = HAND_TIP
		local fromCenter = (HAND_TIP - Vector2.new(0.5, 0.5)) * look.Hand
		local rest = UDim2.new(0.5, fromCenter.X - 8, 0.5, fromCenter.Y - 6)
		hand.Position = rest
		hand.ZIndex = 2
		local handScale = Instance.new("UIScale")
		handScale.Parent = hand
		hand.Parent = face

		local label = UIKit.chunkyLabel({
			Name = "Mult",
			Text = Strings.get("Train.BubbleLabel", { mult = mult }),
			TextSize = look.Text,
			Size = UDim2.fromOffset(look.Text * 2, look.Text),
			Parent = face,
		})
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.86, 0.84)
		label.ZIndex = 4

		local expiresAt = os.clock() + expiresIn
		local ticker = RunService.RenderStepped:Connect(function()
			button:SetTime((expiresAt - os.clock()) / expiresIn)
		end)

		local parts: BubbleParts = {
			Root = root,
			Color = color,
			Scale = scale,
			Face = face,
			Flash = button.Flash,
			HandScale = handScale,
			Ticker = ticker,
		}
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
