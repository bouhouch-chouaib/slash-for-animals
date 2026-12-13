--!strict
-- Le tirage de la chance à l'écran, façon rouleaux de machine à sous : coup de pinceau,
-- « CHANCE x1 », une rangée de rouleaux qui tournent puis s'arrêtent un par un (de gauche à
-- droite) avec leur multiplicateur au-dessus, le jeton « x2 » doré d'un lancer EXCEPTIONNEL,
-- puis le total en très grand, qui remonte en haut de l'écran et y reste.
-- Un rouleau par dé de la lame (`dice.types`) ; les chiffres d'un rouleau sont les faces de ce
-- type de dé (Config/Rolls.DiceFaces) : une meilleure lame a plus de rouleaux, et de plus gros
-- chiffres dessus. Les valeurs sorties et la chance viennent du serveur (`dice.faces`, `dice.L`) :
-- ici on ne fait que les montrer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Theme = require(ReplicatedStorage.Config.Theme)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Sequencer = require(script.Parent.Sequencer)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

export type Handle = {
	Steps: { Sequencer.Step },
	Dead: boolean,
	Destroy: (self: Handle) -> (),
}

local TITLE_WIDTH, TOTAL_WIDTH = 1500, 1100
local FADE = 0.15
local POP = 0.2
local CELLS = 3 -- chiffres dessinés par rouleau : celui du milieu et ses deux voisins

local ReelShow = {}

local function gradient(label: GuiObject, hexes: { string })
	local colors = {}
	for i, hex in hexes do
		table.insert(colors, ColorSequenceKeypoint.new((i - 1) / math.max(#hexes - 1, 1), UIKit.hex(hex)))
	end
	local uiGradient = Instance.new("UIGradient")
	uiGradient.Color = ColorSequence.new(colors)
	uiGradient.Rotation = if #hexes > 2 then 0 else 90
	uiGradient.Parent = label
end

local function multiplier(n: number): string
	return Strings.get("Capture.Mult", { n = NumberFormat.abbreviate(n, Strings.get("Format.DecimalSep")) })
end

type Reel = {
	Window: Frame,
	Mult: TextLabel,
	Scale: UIScale,
	Values: { number },
	Scroll: (position: number) -> (), -- position en chiffres ; un entier = ce chiffre au milieu
}

-- Un rouleau : fenêtre qui laisse voir un chiffre et la moitié de ses voisins, bande qui défile
-- vers le bas. `diceType` nil : le jeton « x2 » de l'EXCEPTIONNEL (il ne tourne pas).
local function newReel(parent: Instance, diceType: string?, x: number): Reel
	local cfg = Cinematic.Reels
	local slot = UIKit.frame(parent, "Slot", UDim2.fromOffset(cfg.Width, cfg.Height))
	slot.Position = UDim2.fromOffset(x, cfg.MultSize + 16)

	local look = if diceType then cfg.Colors[diceType] or cfg.Colors.Normal else cfg.ExceptionalMult
	local window = UIKit.frame(slot, "Reel", UDim2.fromScale(1, 1), look.Fill)
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = UDim2.fromScale(0.5, 0.5)
	window.ClipsDescendants = true
	UIKit.corner(window, Theme.Corner.Tile)
	UIKit.stroke(window, 5, nil, true)
	local scale = Instance.new("UIScale")
	scale.Parent = window

	local values: { number } = {}
	local range = if diceType then Rolls.DiceFaces[diceType] else nil
	if range then
		for value = range.Min, range.Max do
			table.insert(values, value)
		end
	else
		values = { 2 }
	end

	local cells: { TextLabel } = {}
	for index = 1, CELLS do
		local cell = UIKit.label({
			Font = Theme.Fonts.Capture,
			Name = "Digit",
			Title = true,
			TextSize = cfg.DigitSize,
			Color = look.Text,
			Stroke = 0,
			Size = UDim2.new(1, 0, 0, cfg.CellHeight),
			Parent = window,
		})
		cell.AnchorPoint = Vector2.new(0.5, 0.5)
		cells[index] = cell
	end

	-- Ombres en haut et en bas : le rouleau paraît bombé, les voisins s'estompent
	local shade = UIKit.frame(window, "Shade", UDim2.fromScale(1, 1), Theme.Colors.Ink)
	shade.ZIndex = 2
	local shadeGradient = Instance.new("UIGradient")
	shadeGradient.Rotation = 90
	shadeGradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(0.3, 1),
		NumberSequenceKeypoint.new(0.7, 1),
		NumberSequenceKeypoint.new(1, 0.35),
	})
	shadeGradient.Parent = shade

	local mult = UIKit.label({
		Font = Theme.Fonts.Capture,
		Name = "Mult",
		Title = true,
		TextSize = cfg.MultSize,
		Color = if diceType then Theme.Colors.WarmWhite else Theme.Colors.Energy,
		Size = UDim2.fromOffset(cfg.Width * 2, cfg.MultSize + 8),
		Parent = slot,
	})
	mult.AnchorPoint = Vector2.new(0.5, 1)
	mult.Position = UDim2.new(0.5, 0, 0, -8)
	mult.Visible = false

	local function scroll(position: number)
		local base = math.floor(position + 0.5)
		local frac = position - base
		for index, cell in cells do
			local offset = index - 2 -- -1 : au-dessus ; 0 : au milieu ; +1 : en dessous
			-- La bande descend : le chiffre suivant arrive par le haut
			local value = values[(base - offset) % #values + 1]
			cell.Text = if diceType then tostring(value) else multiplier(value)
			cell.Position = UDim2.new(0.5, 0, 0.5, (offset + frac) * cfg.CellHeight + 4)
		end
	end
	scroll(0)

	return { Window = window, Mult = mult, Scale = scale, Values = values, Scroll = scroll }
end

-- Prépare les rouleaux et leurs étapes ; nil si `dice` n'a pas la forme attendue.
-- L'appelant joue `Steps` (seul, ou au début d'une séquence plus longue) puis appelle Destroy.
function ReelShow.new(gui: ScreenGui, dice: any): Handle?
	if type(dice) ~= "table" or type(dice.types) ~= "table" or type(dice.faces) ~= "table" then
		return nil
	end
	local types, faces = dice.types :: { any }, dice.faces :: { any }
	if #types == 0 or #types ~= #faces then
		return nil
	end
	local exceptional = dice.exceptional == true
	local cfg = Cinematic.Reels
	local colors = Theme.Colors
	local screen = UIKit.screenScale()
	local camera = Workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(Theme.Design.Width, Theme.Design.Height)

	local root = UIKit.frame(gui, "Luck", UDim2.fromScale(1, 1))

	-- Coup de pinceau : un trait d'encre bordé d'orange, tracé de gauche à droite derrière le titre
	local brushCfg = Cinematic.Brush
	local brush = UIKit.frame(root, "Brush", UDim2.fromOffset(brushCfg.Width, brushCfg.Height))
	brush.AnchorPoint = Vector2.new(0.5, 0.5)
	brush.Position = UDim2.fromScale(0.5, cfg.TitleY)
	brush.Rotation = brushCfg.Rotation
	UIKit.autoScale(brush)
	local strokes: { Frame } = {}
	-- Bandes du trait : position et taille en parts du cadre, couleur
	for _, band in
		{
			{ 0, 0.12, 1, 0.76, colors.Ink },
			{ 0.03, 0.84, 0.9, 0.12, colors.Slash },
			{ 0.22, -0.04, 0.7, 0.1, colors.Ink },
			{ 0.06, 1.02, 0.5, 0.07, colors.Ink },
		} :: { { any } }
	do
		local stroke = UIKit.frame(brush, "Stroke", UDim2.fromScale(0, band[4]), band[5])
		stroke.Position = UDim2.fromScale(band[1], band[2])
		stroke:SetAttribute("Width", band[3])
		table.insert(strokes, stroke)
	end

	local title = UIKit.label({
		Font = Theme.Fonts.Capture,
		Name = "Title",
		Text = Strings.get("Capture.Luck", { n = 1 }),
		Title = true,
		TextSize = cfg.TitleSize,
		Color = colors.Cash,
		Size = UDim2.fromOffset(TITLE_WIDTH, cfg.TitleSize + 30),
		Parent = root,
	})
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.fromScale(0.5, cfg.TitleY)
	title.Visible = false
	local titleScale = UIKit.autoScale(title)

	-- Machine : un boîtier sombre, les rouleaux côte à côte, deux repères orange sur la ligne
	-- du milieu. Rétrécie s'il y a trop de rouleaux pour la largeur de l'écran.
	local count = #types + (if exceptional then 1 else 0)
	local pitch = cfg.Width + cfg.Gap
	local rowWidth = count * pitch - cfg.Gap
	local machine = UIKit.frame(root, "Machine", UDim2.fromOffset(rowWidth, cfg.Height + cfg.MultSize + 16))
	machine.AnchorPoint = Vector2.new(0.5, 0.5)
	machine.Position = UDim2.fromScale(0.5, cfg.RowY)
	machine.Visible = false
	local machineScale = Instance.new("UIScale")
	local fit = math.min(screen, viewport.X * cfg.MaxRowWidth / (rowWidth + cfg.Padding * 2))
	machineScale.Scale = fit
	machineScale.Parent = machine

	local reelCount = #types
	local caseWidth = reelCount * pitch - cfg.Gap + cfg.Padding * 2
	local case =
		UIKit.frame(machine, "Case", UDim2.fromOffset(caseWidth, cfg.Height + cfg.Padding * 2), colors.PanelBody)
	case.Position = UDim2.fromOffset(-cfg.Padding, cfg.MultSize + 16 - cfg.Padding)
	UIKit.corner(case, Theme.Corner.Tile + 6)
	UIKit.stroke(case, 5, nil, true)
	for _, edge in { 0, 1 } do
		local marker = UIKit.frame(case, "Marker", UDim2.fromOffset(cfg.Padding - 4, 12), colors.Slash)
		marker.AnchorPoint = Vector2.new(edge, 0.5)
		marker.Position = UDim2.new(edge, if edge == 0 then 2 else -2, 0.5, 0)
		marker.ZIndex = 3
		UIKit.corner(marker, 4)
	end

	local list: { Reel } = {}
	for index = 1, count do
		list[index] = newReel(machine, if index <= reelCount then tostring(types[index]) else nil, (index - 1) * pitch)
	end
	local token = if exceptional then list[count] else nil
	if token then
		token.Window.Visible = false
	end

	-- Total : doré à partir de 10, arc-en-ciel à partir de 100
	local luck = tonumber(dice.L) or 1
	local total = UIKit.label({
		Font = Theme.Fonts.Capture,
		Name = "Total",
		Text = multiplier(luck),
		Title = true,
		TextSize = cfg.TotalSize,
		Size = UDim2.fromOffset(TOTAL_WIDTH, cfg.TotalSize + 30),
		Stroke = 6,
		Parent = root,
	})
	total.AnchorPoint = Vector2.new(0.5, 0.5)
	total.Position = UDim2.fromScale(0.5, cfg.TotalY)
	total.Visible = false
	if luck >= cfg.RainbowAt then
		gradient(total, Theme.Mutation.Rainbow)
	elseif luck >= cfg.GoldAt then
		gradient(total, Theme.Mutation.Gold)
	end
	local totalScale = Instance.new("UIScale")
	totalScale.Scale = screen
	totalScale.Parent = total

	local handle = { Steps = {}, Dead = false } :: Handle
	local steps = handle.Steps
	local running = 1 -- produit des rouleaux déjà arrêtés, montré dans le titre

	local function landed(reel: Reel, value: number)
		UIKit.pulse(reel.Scale, 1.15)
		UIKit.playSound("dice_land")
		reel.Mult.Text = multiplier(value)
		reel.Mult.Visible = true
		reel.Mult.TextTransparency = 1
		UIKit.tween(reel.Mult, POP, { TextTransparency = 0 })
		running *= value
		title.Text = Strings.get("Capture.Luck", {
			n = NumberFormat.abbreviate(running, Strings.get("Format.DecimalSep")),
		})
	end

	table.insert(steps, {
		t = 0,
		run = function()
			UIKit.playSound("brush_swipe")
			for _, stroke in strokes do
				local width = stroke:GetAttribute("Width") :: number
				UIKit.tween(stroke, brushCfg.Seconds, { Size = UDim2.fromScale(width, stroke.Size.Y.Scale) })
			end
			title.Visible = true
			titleScale.Scale = screen * 0.4
			UIKit.tween(titleScale, POP, { Scale = screen }, Enum.EasingStyle.Back)
		end,
	})
	table.insert(steps, {
		t = cfg.StartAt - POP / 2,
		run = function()
			machine.Visible = true
			machineScale.Scale = fit * 0.5
			UIKit.tween(machineScale, POP, { Scale = fit }, Enum.EasingStyle.Back)
		end,
	})

	-- Tous les rouleaux tournent dès le départ ; ils s'arrêtent un par un, de gauche à droite
	local stagger = Cinematic.reelStagger(count)
	for index = 1, reelCount do
		local reel = list[index]
		local stopAfter = cfg.RollSeconds + (index - 1) * stagger
		local face = math.floor(tonumber(faces[index]) or reel.Values[1])
		local target = (table.find(reel.Values, face) or 1) - 1
		local slow = math.min(cfg.SlowSeconds, stopAfter)
		table.insert(steps, {
			t = cfg.StartAt,
			duration = stopAfter + cfg.BounceSeconds,
			update = function(alpha: number, elapsed: number)
				local left = stopAfter - elapsed
				if left > 0 then
					-- Vitesse constante, puis freinage régulier jusqu'au chiffre tiré
					local cellsLeft = if left > slow
						then cfg.Speed * (left - slow / 2)
						else cfg.Speed * left * left / (2 * slow)
					reel.Scroll(target - cellsLeft)
				else
					-- Arrêt : la bande dépasse un peu puis revient
					local x = math.min(-left / cfg.BounceSeconds, 1)
					reel.Scroll(target + cfg.Bounce * math.sin(x * math.pi) * (1 - x))
					if alpha >= 1 then
						reel.Scroll(target)
					end
				end
			end,
		})
		table.insert(steps, {
			t = cfg.StartAt + stopAfter,
			run = function()
				landed(reel, face)
			end,
		})
	end
	if token then
		-- Lancer EXCEPTIONNEL : un dernier jeton « x2 » doré claque à droite des rouleaux
		table.insert(steps, {
			t = cfg.StartAt + cfg.RollSeconds + reelCount * stagger,
			run = function()
				token.Window.Visible = true
				token.Scale.Scale = 2.2
				UIKit.tween(token.Scale, POP, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				landed(token, 2)
			end,
		})
	end

	table.insert(steps, {
		t = cfg.TotalAt,
		run = function()
			-- La machine s'efface, le total arrive seul au centre
			machine.Visible = false
			for _, item in { brush, title } :: { Instance } do
				for _, part in item:GetDescendants() do
					if part:IsA("Frame") then
						UIKit.tween(part, FADE, { BackgroundTransparency = 1 })
					elseif part:IsA("UIStroke") then
						UIKit.tween(part, FADE, { Transparency = 1 })
					end
				end
			end
			UIKit.tween(title, FADE, { TextTransparency = 1 })
			total.Visible = true
			totalScale.Scale = screen * 0.3
			UIKit.tween(totalScale, POP, { Scale = screen }, Enum.EasingStyle.Back)
			UIKit.playSound(if luck >= cfg.RainbowAt then "luck_big" else "dice_land")
		end,
	})
	table.insert(steps, {
		t = cfg.DockAt,
		run = function()
			local seconds = cfg.EndAt - cfg.DockAt
			UIKit.tween(total, seconds, { Position = UDim2.fromScale(0.5, cfg.DockY) }, Enum.EasingStyle.Quad)
			UIKit.tween(totalScale, seconds, { Scale = screen * cfg.DockScale }, Enum.EasingStyle.Quad)
		end,
	})
	table.insert(steps, { t = cfg.EndAt })

	function handle:Destroy()
		handle.Dead = true
		root:Destroy()
	end

	return handle
end

return ReelShow
