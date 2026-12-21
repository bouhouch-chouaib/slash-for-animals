--!strict
-- Affiches des trois classements du lobby (doc 04 §3) : un podium pour les 3 premiers, une liste jusqu'au 10e, et en bas
-- la place du joueur. Les données arrivent en JSON dans les attributs de ReplicatedStorage.Leaderboards
-- (LeaderboardService). Cadres et emblèmes : WorldBuilder/HubBoards. Mesures : Theme.Leaderboard.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Config.Leaderboards)
local Theme = require(ReplicatedStorage.Config.Theme)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Strings = require(ReplicatedStorage.Shared.Strings)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))
local Icons = require(UI:WaitForChild("Icons"))

type Entry = { UserId: number, Name: string, Value: number }
type State = { Top: { Entry }, Here: { [string]: { Rank: number?, Value: number } } }
type Slot = { Set: (entry: Entry?) -> () }

local LeaderboardController = {}

local look = Theme.Leaderboard
local FONT = Theme.Fonts.Shop
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local function valueText(board: Config.Board, value: number): string
	local sep = Strings.get("Format.DecimalSep")
	if board.Format == "Money" then
		return Strings.get("Format.Money", { n = NumberFormat.abbreviate(math.floor(value), sep) })
	elseif board.Format == "OneIn" then
		return Strings.get("Format.OneIn", { n = NumberFormat.odds(value, sep) })
	end
	return NumberFormat.abbreviate(math.floor(value), sep)
end

local function text(parent: Instance, name: string, size: number, colorHex: string?): TextLabel
	return UIKit.label({ Name = name, Text = "", TextSize = size, Font = FONT, Color = colorHex, Parent = parent })
end

-- Écrit `words` dans `label`, plus petit s'il le faut ; un nom encore trop long finit par « … »
local function write(label: TextLabel, words: string, size: number, width: number)
	if label.Text == words and words ~= "" then
		return -- inchangé : on ne remesure pas, la taille ne saute pas
	end
	label.Text = words
	label.TextSize = UIKit.fitText(words, size, look.Row.Min, width)
	label.TextTruncate = Enum.TextTruncate.AtEnd
end

-- Portrait rond ; vide, il montre un « ? »
local function portrait(parent: Instance, size: number, ringHex: string, ring: number): (Frame, (number?) -> ())
	local disc = UIKit.frame(parent, "Avatar", UDim2.fromOffset(size, size), "#FFFFFF")
	UIKit.corner(disc, 999)
	UIKit.gradient(disc, { "#5C6276", "#23273A" })
	if ring > 3 then
		-- Contour encre autour de l'anneau de couleur
		local rim = UIKit.frame(disc, "Rim", UDim2.new(1, ring * 2, 1, ring * 2))
		rim.AnchorPoint = Vector2.new(0.5, 0.5)
		rim.Position = UDim2.fromScale(0.5, 0.5)
		UIKit.corner(rim, 999)
		UIKit.stroke(rim, 3.5, nil, true)
	end
	UIKit.stroke(disc, ring, ringHex, true)
	local unknown = text(disc, "Unknown", math.floor(size * 0.6), "#8B92A6")
	unknown.Text = "?"
	local image = Instance.new("ImageLabel")
	image.Name = "Image"
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.ZIndex = 2
	image.Parent = disc
	UIKit.corner(image, 999)
	return disc,
		function(userId: number?)
			unknown.Visible = userId == nil
			-- Les joueurs fictifs d'un essai dans Studio ont un identifiant négatif : pas de portrait
			image.Image = if userId and userId > 0 then `rbxthumb://type=AvatarHeadShot&id={userId}&w=150&h=150` else ""
		end
end

-- « Pop » quand une place change de joueur, pas au premier affichage
local function popper(object: GuiObject): (userId: number?) -> ()
	local scale = Instance.new("UIScale")
	scale.Parent = object
	local shown: number? = nil
	local first = true
	return function(userId: number?)
		if not first and userId ~= shown then
			scale.Scale = 0.8
			UIKit.tween(scale, look.New, { Scale = 1 }, Enum.EasingStyle.Back)
		end
		first, shown = false, userId
	end
end

local function podiumSlot(parent: Frame, board: Config.Board, place: any, x: number): Slot
	local cfg = look.Podium
	local first = place.Rank == 1
	local box = UIKit.frame(parent, `Place{place.Rank}`, UDim2.fromOffset(place.Width, cfg.Height))
	box.Position = UDim2.fromOffset(x, 0)
	box.ZIndex = if first then 3 else 2

	local step = UIKit.Plate(box, "Step", place.Width, place.Height, place.Fill)
	step.AnchorPoint = Vector2.new(0, 1)
	step.Position = UDim2.fromScale(0, 1)
	local room = place.Width - 18
	-- Nom sur un socle sombre : il se lit sur l'or comme sur l'argent
	local base = UIKit.frame(step, "Base", UDim2.new(1, 0, 0, place.Height - cfg.Overlap - 6), Theme.Colors.Ink)
	base.AnchorPoint = Vector2.new(0, 1)
	base.Position = UDim2.fromScale(0, 1)
	base.BackgroundTransparency = 0.35
	UIKit.corner(base, Theme.Corner.Panel)
	local name = text(base, "Name", cfg.Name)
	name.Size = UDim2.new(1, -18, 0.46, 0)
	name.Position = UDim2.new(0, 9, 0.04, 0)
	local value = text(base, "Value", cfg.Value, board.Value)
	value.Size = UDim2.new(1, -18, 0.5, 0)
	value.Position = UDim2.new(0, 9, 0.47, 0)

	local disc, setUser = portrait(box, place.Avatar, Theme.Gloss[place.Fill].Face[2], 7)
	disc.AnchorPoint = Vector2.new(0.5, 1)
	disc.Position = UDim2.new(0.5, 0, 1, -place.Height + cfg.Overlap)
	disc.ZIndex = 3

	-- Rang, à cheval sur le bas du portrait
	local badge = UIKit.Plate(box, "Rank", cfg.Badge, cfg.Badge, place.Fill, cfg.Badge / 2)
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.new(0.5, -place.Avatar * 0.42, 1, -place.Height - cfg.Badge * 0.1)
	badge.ZIndex = 5
	local number = text(badge, "Number", math.floor(cfg.Badge * 0.72))
	number.Text = tostring(place.Rank)
	number.ZIndex = 2

	if first then
		local crown = Icons.build("Crown", cfg.Crown)
		crown.AnchorPoint = Vector2.new(0.5, 1)
		crown.Position = UDim2.new(0.5, 0, 1, -place.Height - place.Avatar + cfg.Overlap + 14)
		crown.ZIndex = 6
		crown.Rotation = -5
		crown.Parent = box
		TweenService:Create(
			crown,
			TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Rotation = 5, Position = crown.Position - UDim2.fromOffset(0, 5) }
		):Play()
	end

	local pop = popper(box)
	return {
		Set = function(entry: Entry?)
			pop(if entry then entry.UserId else nil)
			setUser(if entry then entry.UserId else nil)
			write(name, if entry then entry.Name else "—", cfg.Name, room)
			write(value, if entry then valueText(board, entry.Value) else "", cfg.Value, room)
		end,
	}
end

local function listSlot(parent: Frame, board: Config.Board, rank: number, width: number, y: number): Slot
	local cfg = look.Row
	local row = UIKit.frame(parent, `Place{rank}`, UDim2.fromOffset(width, cfg.Height), "#FFFFFF")
	row.Position = UDim2.fromOffset(look.Pad, y)
	UIKit.corner(row, Theme.Corner.Panel)
	UIKit.stroke(row, 3, nil, true)
	local plain = UIKit.gradient(row, cfg.Colors)
	local mine = UIKit.gradient(row, cfg.Mine)

	local number = text(row, "Rank", cfg.Text, "#B4BBC8")
	number.Text = tostring(rank)
	number.Size = UDim2.new(0, cfg.Rank, 1, 0)
	local disc, setUser = portrait(row, cfg.Avatar, Theme.Colors.Ink, 2.5)
	disc.AnchorPoint = Vector2.new(0, 0.5)
	disc.Position = UDim2.new(0, cfg.Rank, 0.5, 0)

	local nameX = cfg.Rank + cfg.Avatar + 12
	local nameWidth = width - nameX - cfg.Value - 18
	local name = text(row, "Name", cfg.Text)
	name.TextXAlignment = LEFT
	name.Position = UDim2.fromOffset(nameX, 0)
	name.Size = UDim2.new(0, nameWidth, 1, 0)
	local value = text(row, "Value", cfg.Text, board.Value)
	value.TextXAlignment = RIGHT
	value.AnchorPoint = Vector2.new(1, 0)
	value.Position = UDim2.new(1, -12, 0, 0)
	value.Size = UDim2.new(0, cfg.Value, 1, 0)

	local pop = popper(row)
	return {
		Set = function(entry: Entry?)
			pop(if entry then entry.UserId else nil)
			local isMe = entry ~= nil and entry.UserId == Players.LocalPlayer.UserId
			plain.Enabled, mine.Enabled = not isMe, isMe
			row.BackgroundTransparency = if entry then 0 else look.Empty
			number.TextTransparency = if entry then 0 else look.Empty
			disc.Visible = entry ~= nil
			setUser(if entry then entry.UserId else nil)
			write(name, if entry then entry.Name else "", cfg.Text, nameWidth)
			write(value, if entry then valueText(board, entry.Value) else "", cfg.Text, cfg.Value)
		end,
	}
end

local function surface(part: BasePart): (SurfaceGui, number, number)
	-- Une seule affiche par pièce : quand le panneau revient après être sorti du streaming, l'ancienne restait
	-- figée sous la nouvelle, et leurs chiffres se mélangeaient en clignotant
	for _, child in part:GetChildren() do
		if child.Name == "Leaderboard" and child:IsA("SurfaceGui") then
			child:Destroy()
		end
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Leaderboard"
	gui.Face = Enum.NormalId.Front
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = look.PixelsPerStud
	gui.LightInfluence = 0
	gui.MaxDistance = look.MaxDistance
	gui.Parent = part
	return gui, part.Size.X * look.PixelsPerStud, part.Size.Y * look.PixelsPerStud
end

-- Bandeau : plaque à la couleur du panneau, titre et ce qu'il compte
local function buildHeader(part: BasePart, board: Config.Board)
	local old = part:FindFirstChild("Label")
	if old and old:IsA("SurfaceGui") then
		old.Enabled = false
	end
	local gui, width, height = surface(part)
	local cfg = look.Head
	local plate = UIKit.Plate(gui, "Header", width, height, board.Fill, 0)
	local titleText = Strings.upper(Strings.get(board.Title))
	local title = UIKit.chunkyLabel({
		Name = "Title",
		Text = titleText,
		TextSize = UIKit.fitText(titleText, cfg.Title, 40, width - cfg.Pad * 2),
		Size = UDim2.fromScale(1, 0.62),
		Parent = plate,
	})
	title.Position = UDim2.fromScale(0, 0.04)
	title.ZIndex = 3
	local detail = text(plate, "Detail", cfg.Detail)
	write(detail, Strings.get(board.Detail), cfg.Detail, width - cfg.Pad * 2)
	detail.Size = UDim2.fromScale(1, 0.32)
	detail.Position = UDim2.fromScale(0, 0.62)
	detail.ZIndex = 3
end

-- Affiche d'un panneau ; rend de quoi la remplir
local function buildScreen(part: BasePart, board: Config.Board): (state: State) -> ()
	local gui, width, height = surface(part)
	local pad = look.Pad
	local back = UIKit.frame(gui, "Back", UDim2.fromOffset(width, height), "#FFFFFF")
	back.ClipsDescendants = true
	UIKit.gradient(back, look.Back)

	-- Rayons à la couleur du panneau derrière le premier, qui tournent lentement
	local cfg = look.Podium
	local rays = Instance.new("ImageLabel")
	rays.Name = "Rays"
	rays.BackgroundTransparency = 1
	rays.Image = Theme.Images.CardBurst
	rays.ImageColor3 = UIKit.hex(board.Glow)
	rays.ImageTransparency = 0.45
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.new(0.5, 0, 0, pad + cfg.Height * 0.36)
	rays.Size = UDim2.fromOffset(cfg.Rays, cfg.Rays)
	rays.Parent = back
	TweenService:Create(rays, TweenInfo.new(cfg.RaysSeconds, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), {
		Rotation = 360,
	}):Play()

	local slots: { Slot } = {}
	local podium = UIKit.frame(back, "Podium", UDim2.fromOffset(width - pad * 2, cfg.Height))
	podium.Position = UDim2.fromOffset(pad, pad)
	local total = -cfg.Gap
	for _, place in cfg.Places do
		total += place.Width + cfg.Gap
	end
	local x = (width - pad * 2 - total) / 2
	for _, place in cfg.Places do
		slots[place.Rank] = podiumSlot(podium, board, place, x)
		x += place.Width + cfg.Gap
	end
	local y = pad + cfg.Height + look.Row.Y
	for rank = Config.Podium + 1, Config.Shown do
		slots[rank] = listSlot(back, board, rank, width - pad * 2, y)
		y += look.Row.Height + look.Row.Gap
	end

	-- Sa propre place, toujours visible
	local player = Players.LocalPlayer
	local mine = look.Me
	local me = UIKit.Plate(back, "Me", width - pad * 2, mine.Height, mine.Fill)
	me.AnchorPoint = Vector2.new(0, 1)
	me.Position = UDim2.new(0, pad, 1, -pad)
	local disc, setUser = portrait(me, mine.Height - 18, Theme.Colors.WarmWhite, 3)
	disc.AnchorPoint = Vector2.new(0, 0.5)
	disc.Position = UDim2.new(0, 14, 0.5, 0)
	disc.ZIndex = 3
	setUser(player.UserId)
	local meX = mine.Height + 10
	local who = text(me, "Who", mine.Text)
	who.TextXAlignment = LEFT
	who.Position = UDim2.fromOffset(meX, 0)
	who.Size = UDim2.new(0.5, -meX, 1, 0)
	who.ZIndex = 3
	local value = text(me, "Value", mine.Text)
	value.TextXAlignment = RIGHT
	value.AnchorPoint = Vector2.new(1, 0)
	value.Position = UDim2.new(1, -16, 0, 0)
	value.Size = UDim2.fromScale(0.5, 1)
	value.ZIndex = 3
	local pulse = Instance.new("UIScale")
	pulse.Parent = value

	local myValue = -1
	return function(state: State)
		for rank, slot in slots do
			slot.Set(state.Top[rank])
		end
		local place = state.Here[tostring(player.UserId)]
		local rank = place and place.Rank
		local amount = if place then place.Value else 0
		local rankText = if rank then `#{rank}` elseif amount > 0 then `{Config.Ranked}+` else "—"
		write(who, `{Strings.get("Board.You")}  {rankText}`, mine.Text, width / 2 - meX)
		write(value, if amount > 0 then valueText(board, amount) else "—", mine.Text, width / 2 - pad * 2)
		if myValue >= 0 and amount > myValue then
			UIKit.pulse(pulse, 1.12)
		end
		myValue = amount
	end
end

local function watch(index: number, board: Config.Board, folder: Instance, boards: Instance)
	local name = `Leaderboard_{index}`
	local show: ((State) -> ())? = nil
	local lastJson: string? = nil
	local function refresh(force: boolean?)
		local json = folder:GetAttribute(board.Id)
		if not show or type(json) ~= "string" or (json == lastJson and not force) then
			return
		end
		local ok, state = pcall(HttpService.JSONDecode, HttpService, json)
		if ok then
			lastJson = json
			show(state)
		end
	end
	-- Avec le streaming, les pièces arrivent après le modèle, et peuvent repartir puis revenir (le modèle aussi)
	local function try(child: Instance)
		local model = child.Parent
		if not child:IsA("BasePart") or not model or model.Name ~= name then
			return
		elseif child.Name == "Header" then
			buildHeader(child, board)
		elseif child.Name == "Panel" then
			show = buildScreen(child, board)
			refresh(true)
		end
	end
	boards.DescendantAdded:Connect(try)
	local model = boards:WaitForChild(name)
	for _, child in model:GetChildren() do
		try(child) -- déjà posée par DescendantAdded : surface() remplace l'ancienne
	end
	folder:GetAttributeChangedSignal(board.Id):Connect(function()
		refresh(false)
	end)
end

function LeaderboardController:Start()
	-- Les textes sont mesurés pour tenir dans leur case : attendre que la police soit là
	local params = Instance.new("GetTextBoundsParams")
	params.Text = "A"
	params.Font = FONT
	params.Size = look.Row.Text
	pcall(TextService.GetTextBoundsAsync, TextService, params)

	local folder = ReplicatedStorage:WaitForChild(Config.Folder)
	local boards = Workspace:WaitForChild("Hub"):WaitForChild("Boards")
	for index, board in Config.List do
		task.spawn(watch, index, board, folder, boards)
	end
end

return LeaderboardController
