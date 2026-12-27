--!strict
-- Affichage du tutoriel (doc 04 §3, Config/Tutorial) : l'objectif en grand, en haut au centre ; la main qui appuie sur
-- le bouton à toucher ; la grosse flèche qui rebondit au-dessus du but ; « TUTORIEL TERMINÉ ! » et ses confettis.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Theme = require(ReplicatedStorage.Config.Theme)
local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local Strings = require(ReplicatedStorage.Shared.Strings)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Icons = require(UI:WaitForChild("Icons"))
local UIKit = require(UI:WaitForChild("UIKit"))

export type Hud = {
	-- `above` : juste au-dessus de ce bouton ; `on` : à sa place ; `beside` : sur un petit écran, à gauche de cet objet
	SetText: (self: Hud, key: string?, above: GuiObject?, on: GuiObject?, beside: GuiObject?) -> (),
	SetHand: (self: Hud, target: GuiObject?) -> (),
	SetPointer: (self: Hud, at: Vector3?) -> (), -- point du monde au-dessus duquel la flèche rebondit
	Celebrate: (self: Hud, withGoal: boolean) -> (), -- withGoal : dire aussi le but, atteindre la Savane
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
	local label: TextLabel? = nil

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
	local shownRoom = 0 -- largeur pour laquelle le texte est fait
	local under: GuiObject? = nil -- bouton que le texte surmonte
	local over: GuiObject? = nil -- bouton caché dont le texte prend la place
	local neighbor: GuiObject? = nil -- objet à droite du texte sur un petit écran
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

	-- Pixels de l'écran par pixel de la maquette, pour le texte
	local function textScale(): number
		return UIKit.screenScale() * (if UIKit.isPhone() then Theme.Design.PhoneText else 1)
	end

	-- Petit écran : à sa place habituelle, le texte passerait sous les boutons de Roblox. Rend alors la largeur libre
	-- entre eux et son milieu (pixels de l'écran) ; nil s'il y a la place dessous
	local function between(): (number?, number)
		local bar = GuiService.TopbarInset
		local size = gui.AbsoluteSize
		if under or over or size.Y * cfg.Y - cfg.Height * textScale() / 2 >= bar.Max.Y then
			return nil, 0
		end
		local from, to = bar.Min.X, bar.Max.X
		local middle = size.X / 2
		local side = neighbor
		if side and side.Parent then
			to = math.min(to, side.AbsolutePosition.X - gui.AbsolutePosition.X - cfg.BesideGap)
			middle = (from + to) / 2
		end
		return math.max(0, math.min(middle - from, to - middle) - cfg.TopGap) * 2, middle
	end

	-- En haut au centre, ou juste au-dessus du bouton, sans jamais le couvrir
	local function place()
		local button, spot = under, over
		local tight, middle = between()
		if spot and spot.Parent then
			local y = spot.AbsolutePosition.Y + spot.AbsoluteSize.Y / 2 - gui.AbsolutePosition.Y
			holder.Position = UDim2.new(0.5, 0, 0, y)
		elseif button and button.Parent then
			local scale = UIKit.screenScale()
			local bottom = button.AbsolutePosition.Y - gui.AbsolutePosition.Y - cfg.AboveButton * scale
			holder.Position = UDim2.new(0.5, 0, 0, bottom - cfg.Height * scale / 2)
		elseif label and tight then
			local half = label.TextBounds.Y / 2 -- déjà en pixels de l'écran
			holder.Position = UDim2.fromOffset(middle, math.max(GuiService.TopbarInset.Max.Y / 2, half + cfg.TopGap))
		else
			holder.Position = UDim2.fromScale(0.5, cfg.Y)
		end
	end

	function hud:SetText(key: string?, above: GuiObject?, on: GuiObject?, beside: GuiObject?)
		holder.Visible = key ~= nil
		if key == nil then
			shownText = nil
			return
		end
		under, over, neighbor = above, on, beside
		local tight = between()
		local room = if tight then tight / textScale() else UIKit.room(cfg.Width, Theme.Design.PhoneText) - 20
		-- La place change quand l'écran tourne ou que Roblox ajoute un bouton : le texte se refait
		if key == shownText and math.abs(room - shownRoom) < 4 then
			place()
			return
		end
		local new = key ~= shownText
		shownText, shownRoom = key, room
		if label then
			label:Destroy()
		end
		local text, size = Strings.get(key), 0
		if tight then
			text, size = UIKit.fitName(text, cfg.TextSize, 30, room, true)
		else
			size = UIKit.fitText(text, cfg.TextSize, 30, room)
		end
		local made = UIKit.chunkyLabel({
			Name = "Text",
			Text = text,
			TextSize = size,
			Parent = body,
		})
		label = made
		place()
		if new then
			poppedAt = os.clock()
			UIKit.playSound("toast")
		end
	end

	function hud:SetHand(button: GuiObject?)
		target = button
		hand.Visible = button ~= nil and button.Parent ~= nil
	end

	function hud:SetPointer(at: Vector3?)
		board.Enabled = at ~= nil
		if at then
			local least = if UIKit.isPhone() then pointer.PhonePixels else pointer.MinPixels
			if board.Size.X.Offset ~= least then
				board.Size = UDim2.new(pointer.Size, least, pointer.Size, least)
			end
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

	function hud:Celebrate(withGoal: boolean)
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
		-- Ce qu'il fait maintenant : le but du jeu, dit une seule fois
		local goal = Strings.get("Tutorial.Next")
		local width = UIKit.room(cfg.Width, Theme.Design.PhoneText) - 20
		local nextLine = UIKit.chunkyLabel({
			Name = "Next",
			Text = goal,
			TextSize = UIKit.fitText(goal, done.Next.TextSize, 26, width),
			Color = Theme.Colors.Energy,
			Size = UDim2.fromOffset(width, done.Next.Height),
			Parent = window,
		})
		nextLine.AnchorPoint = Vector2.new(0.5, 0)
		nextLine.Position = UDim2.new(0.5, 0, 1, 10)
		nextLine.Visible = withGoal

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
