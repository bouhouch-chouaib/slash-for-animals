--!strict
-- Affichage du tutoriel (doc 04 §3, Config/Tutorial) : l'objectif en grand, en haut au centre ; la main qui appuie sur
-- le bouton à toucher ; la grosse flèche qui rebondit au-dessus du but ; « TUTORIEL TERMINÉ ! » et ses confettis.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Theme = require(ReplicatedStorage.Config.Theme)
local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local Strings = require(ReplicatedStorage.Shared.Strings)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Format = require(UI:WaitForChild("Format"))
local Icons = require(UI:WaitForChild("Icons"))
local UIKit = require(UI:WaitForChild("UIKit"))

export type Hud = {
	SetText: (self: Hud, key: string?, above: GuiObject?) -> (), -- `above` : juste au-dessus de ce bouton
	SetHand: (self: Hud, target: GuiObject?) -> (),
	SetPointer: (self: Hud, at: Vector3?) -> (), -- point du monde au-dessus duquel la flèche rebondit
	Celebrate: (self: Hud) -> (),
}

local ORDER = 60 -- par-dessus les menus : la main montre leurs boutons

local TutorialHud = {}

function TutorialHud.new(): Hud
	local cfg = Tutorial.Hud
	local gui = UIKit.screen("Tutorial", ORDER)

	local holder = UIKit.frame(gui, "Goal", UDim2.fromOffset(cfg.Width, cfg.Height))
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Visible = false
	UIKit.autoScale(holder, Theme.Design.PhoneText)
	local body = UIKit.frame(holder, "Body", UDim2.fromScale(1, 1))
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Position = UDim2.fromScale(0.5, 0.5)
	local beat = Instance.new("UIScale")
	beat.Parent = body
	local label: Frame? = nil

	local hand = UIKit.frame(gui, "Hand", UDim2.fromOffset(cfg.Hand.Size, cfg.Hand.Size))
	hand.AnchorPoint = Vector2.new(cfg.Hand.X, cfg.Hand.Y) -- le bout de l'index est sur le bouton
	hand.Visible = false
	local handScale = Instance.new("UIScale")
	handScale.Parent = hand
	Icons.build("Tap", cfg.Hand.Size).Parent = hand

	local pointer = Tutorial.Pointer
	local anchor = Instance.new("Attachment")
	anchor.Name = "TutorialPointer"
	anchor.Parent = Workspace.Terrain
	local board = Instance.new("BillboardGui")
	board.Name = "TutorialPointer"
	board.AlwaysOnTop = true
	board.LightInfluence = 0
	board.Size = UDim2.new(pointer.Size, pointer.MinPixels, pointer.Size, pointer.MinPixels)
	board.SizeOffset = Vector2.new(0, 0.5) -- la pointe est sur le point visé
	board.Enabled = false
	board.Adornee = anchor
	board.ResetOnSpawn = false
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.Image = pointer.Image
	image.Parent = board
	board.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local shownText: string? = nil
	local under: GuiObject? = nil -- bouton que le texte surmonte
	local target: GuiObject? = nil
	local poppedAt = 0

	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if holder.Visible then
			-- Il arrive d'un saut, puis respire
			local pop = math.max(0, 1 - (now - poppedAt) / Theme.Motion.Pulse) * 0.35
			local breath = (math.sin(now / cfg.PulseSeconds * math.pi) + 1) / 2
			beat.Scale = 1 + (cfg.Pulse - 1) * breath + pop
		end
		local button = target
		if button and button.Parent then
			local center = button.AbsolutePosition + button.AbsoluteSize / 2 - gui.AbsolutePosition
			hand.Position = UDim2.fromOffset(center.X, center.Y)
			local press = math.abs(math.sin(now / cfg.Hand.Seconds * math.pi / 2))
			handScale.Scale = UIKit.screenScale() * (1 + (cfg.Hand.Press - 1) * press)
		end
		if board.Enabled then
			local bounce = math.abs(math.sin(now / pointer.BobSeconds * math.pi))
			board.StudsOffsetWorldSpace = Vector3.new(0, bounce * pointer.Bob, 0)
		end
	end)

	local hud = {} :: Hud

	-- En haut au centre, ou juste au-dessus du bouton, sans jamais le couvrir
	local function place()
		local button = under
		if button and button.Parent then
			local scale = UIKit.screenScale()
			local bottom = button.AbsolutePosition.Y - gui.AbsolutePosition.Y - cfg.AboveButton * scale
			holder.Position = UDim2.new(0.5, 0, 0, bottom - cfg.Height * scale / 2)
		else
			holder.Position = UDim2.fromScale(0.5, cfg.Y)
		end
	end

	function hud:SetText(key: string?, above: GuiObject?)
		holder.Visible = key ~= nil
		if key == nil then
			shownText = nil
			return
		end
		under = above
		place()
		if key == shownText then
			return
		end
		shownText = key
		if label then
			label:Destroy()
		end
		local text = Strings.get(key)
		local made = UIKit.chunkyLabel({
			Name = "Text",
			Text = text,
			TextSize = UIKit.fitText(text, cfg.TextSize, 30, UIKit.room(cfg.Width, Theme.Design.PhoneText) - 20),
			Parent = body,
		})
		label = made
		poppedAt = os.clock()
		UIKit.playSound("toast")
	end

	function hud:SetHand(button: GuiObject?)
		target = button
		hand.Visible = button ~= nil and button.Parent ~= nil
	end

	function hud:SetPointer(at: Vector3?)
		board.Enabled = at ~= nil
		if at then
			anchor.WorldPosition = at
		end
	end

	-- Confettis : des carrés de papier lancés des deux bords, qui retombent en tournant
	local function confetti(screen: ScreenGui, seconds: number)
		local done = cfg.Done
		local rng = Random.new()
		local size = screen.AbsoluteSize
		local scale = UIKit.screenScale()
		type Paper = { Frame: Frame, At: Vector2, Speed: Vector2, Spin: number, Flip: number }
		local papers: { Paper } = {}
		for index = 1, done.Confetti do
			local left = index % 2 == 0
			local color = done.Colors[(index - 1) % #done.Colors + 1]
			local w = rng:NextNumber(14, 26) * scale
			local frame = UIKit.frame(screen, "Confetti", UDim2.fromOffset(w, w * 0.6), color)
			frame.AnchorPoint = Vector2.new(0.5, 0.5)
			frame.Rotation = rng:NextNumber(0, 360)
			table.insert(papers, {
				Frame = frame,
				At = Vector2.new(if left then 0 else size.X, size.Y * rng:NextNumber(0.5, 0.8)),
				Speed = Vector2.new(
					(if left then 1 else -1) * size.X * rng:NextNumber(0.15, 0.75),
					-size.Y * rng:NextNumber(0.75, 1.5)
				),
				Spin = rng:NextNumber(-400, 400),
				Flip = rng:NextNumber(4, 11),
			})
		end
		local start = os.clock()
		local connection: RBXScriptConnection
		connection = RunService.RenderStepped:Connect(function(dt: number)
			if os.clock() - start > seconds or not screen.Parent then
				connection:Disconnect()
				return
			end
			for _, paper in papers do
				-- L'air freine le papier : il retombe doucement
				local speed = paper.Speed + Vector2.new(0, size.Y * 1.7 * dt)
				paper.Speed = Vector2.new(speed.X * (1 - 1.1 * dt), math.min(speed.Y, size.Y * 0.38))
				paper.At += paper.Speed * dt
				paper.Frame.Position = UDim2.fromOffset(paper.At.X, paper.At.Y)
				paper.Frame.Rotation += paper.Spin * dt
				local w = paper.Frame.Size.X.Offset
				paper.Frame.Size = UDim2.fromOffset(w, w * 0.6 * math.abs(math.cos(os.clock() * paper.Flip)) + 1)
			end
		end)
	end

	function hud:Celebrate()
		local done = cfg.Done
		local screen = UIKit.screen("TutorialDone", ORDER) -- tant qu'il existe, les annonces attendent (Unlocks)
		local root = UIKit.frame(screen, "Bar", UDim2.fromOffset(done.Width, done.Height))
		root.AnchorPoint = Vector2.new(0.5, 0.5)
		root.Position = UDim2.new(0.5, 0, Theme.CatchBanner.Y, done.Below * UIKit.screenScale())
		root.ZIndex = 3
		UIKit.autoScale(root, Theme.Design.PhoneText)
		local window = UIKit.frame(root, "Window", UDim2.fromScale(1, 1))
		window.AnchorPoint = Vector2.new(0.5, 0.5)
		window.Position = UDim2.fromScale(0.5, 0.5)
		local pop = Instance.new("UIScale")
		pop.Scale = 0
		pop.Parent = window
		UIKit.Plate(window, "Plate", done.Width, done.Height, Theme.Colors.Cash)
		local text = Strings.get("Tutorial.Done")
		local title = UIKit.chunkyLabel({
			Name = "Title",
			Text = text,
			TextSize = UIKit.fitText(text, done.TextSize, 30, done.Width - 60),
			Parent = window,
		})
		title.ZIndex = 3
		local reward = UIKit.frame(window, "Reward", UDim2.fromOffset(done.Reward.Width, done.Reward.Height))
		reward.AnchorPoint = Vector2.new(0.5, 0)
		reward.Position = UDim2.new(0.5, 0, 1, 10)
		local flow = Instance.new("UIListLayout")
		flow.FillDirection = Enum.FillDirection.Horizontal
		flow.HorizontalAlignment = Enum.HorizontalAlignment.Center
		flow.VerticalAlignment = Enum.VerticalAlignment.Center
		flow.SortOrder = Enum.SortOrder.LayoutOrder
		flow.Padding = UDim.new(0, 12)
		flow.Parent = reward
		Icons.build("Cash", done.Reward.Height).Parent = reward
		local amount = UIKit.chunkyLabel({
			Name = "Amount",
			Text = `+{Format.money(Tutorial.Reward)}`,
			TextSize = done.Reward.TextSize,
			Color = Theme.Colors.Cash,
			Size = UDim2.fromOffset(0, done.Reward.Height),
			Parent = reward,
		})
		amount.AutomaticSize = Enum.AutomaticSize.X
		amount.LayoutOrder = 2

		UIKit.playSound("unlock_popup")
		UIKit.playSound("purchase_success")
		confetti(screen, done.Seconds)
		UIKit.tween(pop, Theme.Motion.ToastIn, { Scale = 1 }, Enum.EasingStyle.Back)
		task.delay(done.Seconds, function()
			UIKit.tween(pop, Theme.Motion.Close, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(Theme.Motion.Close)
			screen:Destroy()
		end)
	end

	return hud
end

return TutorialHud
