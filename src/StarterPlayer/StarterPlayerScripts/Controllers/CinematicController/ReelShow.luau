--!strict
-- Le tirage de la chance (doc 07 §C1) : une machine à chance tombe à l'écran, ses rouleaux tournent puis
-- s'arrêtent un par un. Chaque chiffre tiré bondit hors de sa fenêtre et percute le total, qu'il multiplie :
-- l'opération s'écrit sur l'écran de la machine, le total gonfle et change de couleur. À la fin, il se jette
-- au centre dans une image d'impact, puis il est tranché en deux (Sniper) ou remonte en haut (Lancer).
-- Un rouleau par dé de la lame (`dice.types`) ; les chiffres d'un rouleau sont les faces de ce type de dé
-- (Config/Rolls.DiceFaces). Les valeurs sorties et la chance viennent du serveur (`dice.faces`, `dice.L`) :
-- ici on ne fait que les montrer.
-- Tout est calculé à partir de l'heure (`draw`), sans tween : l'image d'un instant est toujours la même.
-- Réglages : Config/Cinematic.Reels.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local Impacts = require(ReplicatedStorage.Config.Impacts)
local Loading = require(ReplicatedStorage.Config.Loading)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Theme = require(ReplicatedStorage.Config.Theme)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Preloader = require(ReplicatedStorage.Shared.Preloader)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Sequencer = require(script.Parent.Sequencer)
local SoundController = require(script.Parent.Parent.SoundController)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

export type Handle = {
	Steps: { Sequencer.Step },
	Seconds: number,
	Dead: boolean,
	Destroy: (self: Handle) -> (),
}

local CELLS = 3 -- chiffres dessinés par rouleau : celui du milieu et ses deux voisins
local TEXT = 100 -- taille de texte la plus grande de Roblox ; au-delà, UIScale
local CENTER = Vector2.new(0.5, 0.5)
local WHITE = Color3.new(1, 1, 1)
local GRAVITY = 1500 -- px/s², éclats

local ReelShow = {}

local function multiplier(n: number): string
	return Strings.get("Capture.Mult", { n = NumberFormat.abbreviate(n, Strings.get("Format.DecimalSep")) })
end

local function smooth(a: number): number
	a = math.clamp(a, 0, 1)
	return a * a * (3 - 2 * a)
end

local function out(a: number): number
	return 1 - (1 - math.clamp(a, 0, 1)) ^ 3
end

-- Ressort amorti : 0 avant `since` = 0, part à 1 et oscille autour de 0
local function spring(since: number, decay: number, rate: number): number
	if since < 0 then
		return 0
	end
	return math.exp(-decay * since) * math.cos(rate * since)
end

-- Une pièce de l'atlas
local function piece(parent: Instance, name: string, image: string, rect: { number }, z: number): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Image = image
	label.ImageRectOffset = Vector2.new(rect[1], rect[2])
	label.ImageRectSize = Vector2.new(rect[3], rect[4])
	label.ZIndex = z
	label.Parent = parent
	return label
end

local function ramp(hexes: { string }): ColorSequence
	if #hexes == 1 then
		return ColorSequence.new(UIKit.hex(hexes[1]))
	end
	local keys = {}
	for index, hex in hexes do
		table.insert(keys, ColorSequenceKeypoint.new((index - 1) / (#hexes - 1), UIKit.hex(hex)))
	end
	return ColorSequence.new(keys)
end

-- Grand texte du total : une étiquette, son échelle et son dégradé
type Big = { Label: TextLabel, Scale: UIScale, Gradient: UIGradient }

local function newBig(parent: Instance, name: string, z: number, stroke: number): Big
	local label = UIKit.label({
		Font = Theme.Fonts.Capture,
		Name = name,
		Title = true,
		TextSize = TEXT,
		Size = UDim2.fromOffset(0, 130),
		Stroke = stroke,
		Parent = parent,
	})
	label.AutomaticSize = Enum.AutomaticSize.X -- le dégradé couvre le texte, pas du vide
	label.AnchorPoint = CENTER
	label.ZIndex = z
	label.TextColor3 = WHITE
	local scale = Instance.new("UIScale")
	scale.Parent = label
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Parent = label
	return { Label = label, Scale = scale, Gradient = gradient }
end

type Reel = {
	Back: Frame,
	Gradient: UIGradient,
	Flash: Frame,
	Gem: ImageLabel,
	Halo: ImageLabel,
	Color: Color3, -- sa lampe, et le chiffre qui bondit
	Cells: { ImageLabel },
	Values: { number },
	Target: number,
	Kind: string,
	X: number, -- centre, depuis la gauche de la machine
}

type Spark = { Item: ImageLabel, Born: number, From: Vector2, Speed: Vector2, Size: number, Spin: number }

-- Toutes les images du tirage
local function images(): { string }
	local cfg = Cinematic.Reels
	local list: { string } = { cfg.Atlas, cfg.Digits, Impacts.Textures.Focus, Impacts.Textures.Burst }
	for _, name in cfg.Arts do
		if not table.find(list, Impacts.Textures[name]) then
			table.insert(list, Impacts.Textures[name])
		end
	end
	return list
end

-- Télécharge ces images et toutes les encres des impacts dès l'arrivée en jeu : sans ça, le premier
-- tirage montre une machine vide
function ReelShow.preload()
	local list = images()
	for _, image in Impacts.Textures do
		table.insert(list, image)
	end
	Preloader.add(Loading.Order.Scenes, list)
end

-- Prépare la machine et ses étapes ; nil si `dice` n'a pas la forme attendue. `quick` : version courte du
-- mode Lancer, dont le total reste en haut de l'écran.
-- L'appelant joue `Steps` (seul, ou au début d'une séquence plus longue) puis appelle Destroy.
function ReelShow.new(gui: ScreenGui, dice: any, quick: boolean?): Handle?
	if type(dice) ~= "table" or type(dice.types) ~= "table" or type(dice.faces) ~= "table" then
		return nil
	end
	local types, faces = dice.types :: { any }, dice.faces :: { any }
	local count = #types
	if count == 0 or count ~= #faces then
		return nil
	end
	local exceptional = dice.exceptional == true
	local cfg = Cinematic.Reels
	local times = Cinematic.reels(count, exceptional, quick == true)
	local calm = GuiService.ReducedMotionEnabled
	local rng = Random.new(count * 31 + (tonumber(dice.L) or 1))

	-- Les facteurs dans l'ordre, et le total après chacun ; le dernier est celui du serveur
	local factors: { number } = {}
	for index = 1, count do
		factors[index] = math.max(math.floor(tonumber(faces[index]) or 1), 1)
	end
	if exceptional then
		table.insert(factors, 2)
	end
	local luck = tonumber(dice.L) or 1
	local products: { number } = { [0] = 1 }
	for index, factor in factors do
		products[index] = products[index - 1] * factor
	end
	products[#factors] = luck

	local function stageOf(total: number): number
		local found = 1
		for index, stage in cfg.Stages do
			if total >= stage.At then
				found = index
			end
		end
		return found
	end

	----------------------------------------------------------------------------------------------
	-- Pièces

	local root = UIKit.frame(gui, "Luck", UDim2.fromScale(1, 1))
	local dim = UIKit.frame(root, "Dim", UDim2.fromScale(1.2, 1.2), Theme.Colors.Ink)
	dim.AnchorPoint, dim.Position = CENTER, UDim2.fromScale(0.5, 0.5)
	dim.BackgroundTransparency = 1

	local camera = Workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(Theme.Design.Width, Theme.Design.Height)
	local fit = math.min(view.Y / Theme.Design.Height, view.X / 1560)
	local board = UIKit.frame(root, "Board", UDim2.fromOffset(0, 0))
	board.Position = UDim2.fromScale(0.5, 0.5)
	board.ZIndex = 4 -- devant les images plein écran
	local boardScale = Instance.new("UIScale")
	boardScale.Scale = fit
	boardScale.Parent = board

	-- La machine : un bout, un module par rouleau, l'autre bout, le fronton par-dessus. Ses enfants sont
	-- placés en parts de sa taille : elle peut s'écraser et s'étirer d'un bloc
	local cap, crown, pieces = cfg.Cap, cfg.Crown, cfg.Pieces
	local bodyWidth = cap.Width * 2 + count * cfg.ModuleWidth
	local width = math.max(bodyWidth, crown.Width)
	local bodyTop = crown.Height - crown.Overlap
	local height = bodyTop + cap.Height
	local machine = UIKit.frame(board, "Machine", UDim2.fromOffset(width, height))
	machine.AnchorPoint = Vector2.new(0.5, 1)
	machine.ZIndex = 4
	machine.Visible = false

	local function at(item: GuiObject, x: number, y: number, w: number, h: number)
		item.AnchorPoint = CENTER
		item.Position = UDim2.fromScale(x / width, y / height)
		item.Size = UDim2.fromScale(w / width, h / height)
	end
	local left = (width - bodyWidth) / 2
	local function bodyPiece(name: string, x: number, w: number)
		at(piece(machine, name, cfg.Atlas, pieces[name], 5), x + w / 2, bodyTop + cap.Height / 2, w + 1, cap.Height)
	end
	bodyPiece("Left", left, cap.Width)
	bodyPiece("Right", left + bodyWidth - cap.Width, cap.Width)

	local drum = cfg.Drum
	local reels: { Reel } = {}
	for index = 1, count do
		local kind = tostring(types[index])
		local look = cfg.Colors[kind] or cfg.Colors.Normal
		local x = left + cap.Width + (index - 0.5) * cfg.ModuleWidth
		bodyPiece("Module", x - cfg.ModuleWidth / 2, cfg.ModuleWidth)
		local windowY = bodyTop + cfg.WindowY

		local back = UIKit.frame(machine, "Drum", UDim2.new(), "#FFFFFF")
		at(back, x, windowY, drum.Width, drum.Height)
		back.ClipsDescendants = true
		back.ZIndex = 1
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = 90
		gradient.Color = if kind == "Rainbow"
			then ramp(Theme.Mutation.Rainbow)
			else ColorSequence.new(UIKit.hex(look.Fill), UIKit.hex(look.Low))
		gradient.Parent = back

		local values: { number } = {}
		local range = Rolls.DiceFaces[kind] or Rolls.DiceFaces.Normal
		for value = range.Min, range.Max do
			table.insert(values, value)
		end
		local cells = {}
		for cell = 1, CELLS do
			local digit = piece(back, "Digit", cfg.Digits, { 0, 0, cfg.DigitCell[1], cfg.DigitCell[2] }, 2)
			digit.AnchorPoint = CENTER
			digit.ImageColor3 = UIKit.hex(look.Digit)
			cells[cell] = digit
		end
		local glass = piece(back, "Glass", cfg.Atlas, pieces.Glass, 3)
		glass.Size = UDim2.fromScale(1, 1)
		local flash = UIKit.frame(back, "Flash", UDim2.fromScale(1, 1), "#FFFFFF")
		flash.ZIndex = 4
		flash.BackgroundTransparency = 1

		local halo = piece(machine, "Halo", cfg.Digits, cfg.Spark.Halo, 6)
		halo.ImageColor3 = UIKit.hex(look.Jump)
		halo.ImageTransparency = 1
		at(halo, x, bodyTop + cfg.GemY, cfg.GemSize * 3.4, cfg.GemSize * 3.4)
		local gem = piece(machine, "Gem", cfg.Atlas, pieces.Gem, 7)
		at(gem, x, bodyTop + cfg.GemY, cfg.GemSize, cfg.GemSize)

		reels[index] = {
			Back = back,
			Gradient = gradient,
			Flash = flash,
			Gem = gem,
			Halo = halo,
			Color = UIKit.hex(look.Jump),
			Cells = cells,
			Values = values,
			Target = (table.find(values, factors[index]) or 1) - 1,
			Kind = kind,
			X = x,
		}
	end
	at(piece(machine, "Crown", cfg.Atlas, pieces.Crown, 8), width / 2, crown.Height / 2, crown.Width, crown.Height)

	-- L'opération, sur l'écran du fronton
	local equation = UIKit.label({
		Font = Theme.Fonts.Capture,
		Name = "Equation",
		Text = Strings.get("Capture.Luck"),
		Title = true,
		Color = Theme.Colors.Cash,
		Stroke = 0,
		Parent = machine,
	})
	equation.ZIndex = 9
	equation.RichText = true
	at(equation, width / 2, crown.Height * crown.ScreenY, crown.ScreenWidth, crown.ScreenHeight)
	local equationLimit = Instance.new("UITextSizeConstraint")
	equationLimit.MaxTextSize = cfg.EquationSize
	equationLimit.Parent = equation

	-- Jeton doré « x2 » du lancer EXCEPTIONNEL
	local token: ImageLabel? = nil
	local tokenText: Big? = nil
	if exceptional then
		local coin = piece(board, "Token", cfg.Atlas, pieces.Token, 9)
		coin.AnchorPoint = CENTER
		coin.Visible = false
		local text = newBig(coin, "Mult", 10, 8)
		text.Label.Text = multiplier(2)
		text.Label.Position = UDim2.fromScale(0.5, 0.5)
		token, tokenText = coin, text
	end

	-- Derrière le total : deux encres superposées (le cerne et la couleur) par multiplication
	local arts: { { Dark: ImageLabel, Light: ImageLabel } } = {}
	for index = 1, 2 do
		local pair = {}
		for key, z in { Dark = 5, Light = 6 } do
			local art = piece(board, "Art", "", { 0, 0, 0, 0 }, z + index)
			art.AnchorPoint = CENTER
			art.Visible = false
			pair[key] = art
		end
		arts[index] = pair :: any
	end
	local ring = piece(board, "Ring", cfg.Digits, cfg.Spark.Ring, 9)
	ring.AnchorPoint = CENTER
	ring.ImageTransparency = 1

	-- Le total, en deux moitiés (tranchées à la fin) qui se touchent d'ici là
	local number = cfg.Number
	local halves: { { Clip: Frame, Big: Big } } = {}
	for side = 0, 1 do
		local clip = UIKit.frame(board, "Half", UDim2.fromOffset(1800, 500))
		clip.AnchorPoint = Vector2.new(0.5, 1 - side)
		clip.ClipsDescendants = true
		clip.ZIndex = 12
		local big = newBig(clip, "Total", 1, 12)
		big.Label.Position = UDim2.fromScale(0.5, 1 - side)
		halves[side + 1] = { Clip = clip, Big = big }
	end
	local title = newBig(board, "Title", 13, 9)
	title.Label.Text = Strings.get("Capture.Luck")
	title.Label.Visible = false

	-- Les chiffres qui bondissent, et leurs traînées
	local leap = cfg.Leap
	local leapers: { { Big: Big, Ghosts: { Big }, From: Vector2, Color: Color3 } } = {}
	local machineLeft = -width / 2
	local windowAt = cfg.MachineY + cap.Height / 2 - cap.Height + cfg.WindowY -- hauteur des fenêtres sur la planche
	for index, factor in factors do
		local reel = reels[index]
		local color = if reel then reel.Color else UIKit.hex(Theme.Colors.Energy)
		local function copy(z: number, stroke: number): Big
			local big = newBig(board, "Leap", z, stroke)
			big.Label.Text = multiplier(factor)
			big.Label.TextColor3 = color
			big.Label.Visible = false
			return big
		end
		local ghosts = {}
		for ghost = 1, if calm then 0 else leap.Ghosts do
			ghosts[ghost] = copy(13, 0)
		end
		leapers[index] = {
			Big = copy(14, 10),
			Ghosts = ghosts,
			From = Vector2.new(if reel then machineLeft + reel.X else math.min(bodyWidth / 2 + 30, 760), windowAt),
			Color = color,
		}
	end

	-- Éclats : naissance, départ et vitesse fixés d'avance ; leur place se calcule à chaque image
	local sparks: { Spark } = {}
	local function burst(born: number, from: Vector2, amount: number, speed: number, hexes: { string })
		for index = 1, if calm then 0 else amount do
			local angle = (index / amount + rng:NextNumber(-0.04, 0.04)) * math.pi * 2
			local item = piece(board, "Spark", cfg.Digits, cfg.Spark.Star, 11)
			item.AnchorPoint = CENTER
			item.ImageColor3 = UIKit.hex(hexes[(index - 1) % #hexes + 1])
			item.Visible = false
			table.insert(sparks, {
				Item = item,
				Born = born,
				From = from,
				Speed = Vector2.new(math.cos(angle), math.sin(angle) - 0.35) * speed * rng:NextNumber(0.55, 1.1),
				Size = rng:NextNumber(34, 74),
				Spin = rng:NextNumber(-260, 260),
			})
		end
	end
	local numberAt = Vector2.new(0, number.Y)
	burst(times.DropAt, Vector2.new(-width * 0.32, cfg.MachineY + 140), 5, 420, { "#FFF0D6" })
	burst(times.DropAt, Vector2.new(width * 0.32, cfg.MachineY + 140), 5, 420, { "#FFF0D6" })
	for index, hitAt in times.HitAt do
		local stage = cfg.Stages[stageOf(products[index])]
		burst(hitAt, numberAt, cfg.Hit.Sparks + index * 2, 520 + index * 60, { stage.A, stage.B, stage.Text[1] })
	end
	local lastStage = cfg.Stages[stageOf(luck)]
	burst(times.TotalAt, Vector2.new(0, number.FinalY), cfg.FinalSparks, 1150, {
		lastStage.A,
		lastStage.B,
		lastStage.Text[#lastStage.Text],
	})

	-- Lignes de vitesse sur les bords, à chaque multiplication
	local rush = piece(root, "Rush", Impacts.Textures.Focus, { 0, 0, 0, 0 }, 2)
	rush.AnchorPoint = CENTER
	rush.SizeConstraint = Enum.SizeConstraint.RelativeXX
	rush.ImageTransparency = 1

	-- L'image d'impact du total : trois dessins plein écran
	local plates: { Frame } = {}
	if not calm then
		for index, drawing in
			{
				{ Back = "Ink", Art = "Burst", Dark = "A", Light = "B", Size = 0.62 },
				{ Back = "B", Art = "Focus", Dark = "Ink", Light = "Ink", Size = 1.75 },
				{ Back = "A", Art = "Burst", Dark = "Ink", Light = "B", Size = 1.25 },
			}
		do
			local palette = { A = lastStage.A, B = lastStage.B, Ink = lastStage.Ink } :: { [string]: string }
			local plate = UIKit.frame(root, "Plate", UDim2.fromScale(1.2, 1.2), palette[drawing.Back])
			plate.AnchorPoint, plate.Position = CENTER, UDim2.fromScale(0.5, 0.5) -- déborde : l'écran tremble
			plate.Visible = false
			plate.ZIndex = 3
			for layer, key in { "Dark", "Light" } do
				local art = piece(plate, "Art", Impacts.Textures[drawing.Art], { 0, 0, 0, 0 }, layer)
				art.AnchorPoint, art.Position = CENTER, UDim2.fromScale(0.5, 0.5 + number.FinalY / Theme.Design.Height)
				art.SizeConstraint = Enum.SizeConstraint.RelativeXX
				local size = drawing.Size * (if layer == 1 then 1.1 else 1)
				art.Size = UDim2.fromScale(size, size)
				art.ImageColor3 = UIKit.hex(palette[(drawing :: any)[key]])
				art.Rotation = index * 23
			end
			plates[index] = plate
		end
	end
	-- Trait qui tranche le total
	local cut = piece(board, "Cut", cfg.Digits, cfg.Spark.Streak, 15)
	cut.AnchorPoint = CENTER
	cut.ImageColor3 = UIKit.hex(Theme.Colors.Slash)
	cut.ImageTransparency = 1

	-- Toutes les images sont déjà dessinées, presque invisibles : Roblox les charge avant le spectacle
	local warm = UIKit.frame(root, "Warm", UDim2.fromScale(1, 1))
	for _, image in images() do
		local label = piece(warm, "Warm", image, { 0, 0, 0, 0 }, 1)
		label.Size = UDim2.fromOffset(600, 600)
		label.ImageTransparency = 0.985
	end

	----------------------------------------------------------------------------------------------
	-- Dessin d'un instant

	local function scrollOf(reel: Reel, index: number, t: number): number
		local stopAt = times.StopAt[index]
		local recoil = cfg.Recoil
		local slow = cfg.Slow + (if index == count and count > 1 and not quick then cfg.Slow else 0)
		slow = math.min(slow, stopAt - times.SpinAt)
		-- Chemin restant jusqu'au chiffre tiré : vitesse constante, puis freinage régulier
		local function remains(now: number): number
			local rest = stopAt - now
			if rest > slow then
				return cfg.Speed * (rest - slow / 2)
			end
			return cfg.Speed * rest * rest / (2 * slow)
		end
		if t < times.SpinAt then
			local pull = smooth((t - times.SpinAt + recoil.Seconds) / recoil.Seconds) * recoil.Cells
			return reel.Target - remains(times.SpinAt) - pull
		elseif t < stopAt then
			local start = math.clamp((t - times.SpinAt) / 0.08, 0, 1)
			return reel.Target - remains(t) - recoil.Cells * (1 - start)
		end
		local since = t - stopAt
		local bounce = cfg.Bounce
		return reel.Target + bounce.Cells * math.exp(-bounce.Decay * since) * math.sin(bounce.Rate * since)
	end

	local cellW, cellH, cellGap = cfg.DigitCell[1], cfg.DigitCell[2], cfg.DigitCell[3]
	local function drawReel(reel: Reel, index: number, t: number)
		local position = scrollOf(reel, index, t)
		local speed = math.abs(position - scrollOf(reel, index, t - 1 / 60)) * 60
		local row = if speed > 11 then 2 elseif speed > 4 then 1 else 0
		local base = math.floor(position + 0.5)
		for cell, digit in reel.Cells do
			local offset = cell - 2 + position - base
			local angle = offset * drum.Step
			-- Posé sur un cylindre : tassé et rapproché vers les bords. La bande descend
			local value = reel.Values[(base - (cell - 2)) % #reel.Values + 1]
			digit.ImageRectOffset = Vector2.new((value - 1) * (cellW + cellGap), row * (cellH + cellGap))
			local squash = math.max(math.cos(angle), 0)
			digit.Visible = squash > 0.05
			digit.Position = UDim2.fromScale(0.5, 0.5 + math.sin(angle) * drum.Radius / drum.Height)
			digit.Size = UDim2.fromScale(
				cellW / 2 * 1.16 * drum.Digit / drum.Width,
				cellH / 2 * 1.16 * drum.Digit * squash / drum.Height
			)
		end
		local since = t - times.StopAt[index]
		reel.Flash.BackgroundTransparency = if since < 0 then 1 else math.min(0.1 + since / 0.2, 1)
		-- La lampe : éteinte, clignote pendant que ça tourne, allumée à l'arrêt
		local lit = if since >= 0
			then 1
			elseif t > times.SpinAt then 0.25 + 0.25 * math.sin(t * 22 - index * 1.1)
			else 0.08
		reel.Gem.ImageColor3 = UIKit.hex("#23284A"):Lerp(reel.Color, lit)
		reel.Halo.ImageTransparency = if since >= 0 then 0.35 + 0.1 * math.sin(t * 6) else 1 - lit * 0.4
		if reel.Kind == "Rainbow" then
			reel.Gradient.Offset = Vector2.new(0, math.sin(t * 2.2) * 0.35)
		end
	end

	-- Le total après `index` multiplications, pendant qu'il grimpe du précédent
	local function shownTotal(t: number): (number, number, number)
		local index = 0
		for number_, hitAt in times.HitAt do
			if t >= hitAt then
				index = number_
			end
		end
		local since = if index > 0 then t - times.HitAt[index] else math.huge
		local value = products[index]
		if index > 1 and since < cfg.Hit.Count then
			local from = products[index - 1]
			value = math.floor(from + (value - from) * out(since / cfg.Hit.Count) + 0.5)
		end
		return value, index, since
	end

	local shownText, shownStage, shownEquation = "", 0, -1
	local function dress(text: string, stage: number)
		if text ~= shownText then
			shownText = text
			for _, half in halves do
				half.Big.Label.Text = text
			end
		end
		if stage ~= shownStage then
			shownStage = stage
			local hexes = cfg.Stages[stage].Text
			for _, half in halves do
				half.Big.Gradient.Color = ramp(hexes)
				half.Big.Gradient.Rotation = if #hexes > 2 then 0 else 90
			end
		end
	end

	local function write(index: number)
		if index == shownEquation then
			return
		end
		shownEquation = index
		if index == 0 then
			equation.Text = Strings.upper(Strings.get("Capture.Luck"))
			return
		end
		-- Tous les chiffres tant qu'ils se lisent ; au-delà, le total d'avant fois le dernier
		local parts, first = {}, 1
		if index > cfg.EquationMax then
			first = index
			parts[1] = NumberFormat.abbreviate(products[index - 1], Strings.get("Format.DecimalSep"))
		end
		for place = first, index do
			table.insert(parts, `<font color="#{leapers[place].Color:ToHex()}">{factors[place]}</font>`)
		end
		equation.Text = table.concat(parts, `<font color="#8E97C9"> x </font>`)
	end

	local function sizeOf(total: number): number
		return math.min(number.Size * (1 + number.Grow * math.log(math.max(total, 1), 2)), number.Max)
	end

	local function setHalves(center: Vector2, scale: number, turn: number, apart: number, fade: number)
		for side, half in halves do
			local way = if side == 1 then -1 else 1
			half.Clip.Position = UDim2.fromOffset(center.X + way * apart * 1.5, center.Y + way * apart * 0.5)
			half.Clip.Rotation = 0
			half.Big.Scale.Scale = scale
			half.Big.Label.Rotation = turn
			half.Big.Label.TextTransparency = fade
			local stroke = half.Big.Label:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Transparency = fade
			end
		end
	end

	local function draw(t: number)
		local total, index, since = shownTotal(t)
		local finalSince = t - times.TotalAt
		-- Multiplier par 1 ne change rien : le coup est mou, sans lignes de vitesse
		local force = if factors[index] == 1 then cfg.Hit.Dud else 1
		local leaveA = math.clamp((t - times.LeaveAt) / (times.EndAt - times.LeaveAt), 0, 1)

		-- Voile, secousse de toute la planche
		local shade = if quick then cfg.Dim.Quick else cfg.Dim.Full
		dim.BackgroundTransparency = 1 - (1 - shade) * smooth(t / 0.2) * (1 - leaveA)
		local shake = 10 * math.exp(-14 * math.max(t - times.DropAt, 0)) * (if t >= times.DropAt then 1 else 0)
		if index > 0 then
			shake += force * (cfg.Hit.Shake + cfg.Hit.ShakeMore * index) * math.exp(-11 * since)
		end
		if finalSince >= 0 then
			shake += 34 * math.exp(-9 * finalSince)
		end
		if calm then
			shake = 0
		end
		root.Position =
			UDim2.fromOffset(math.noise(t * 31, 1.7) * shake * 2 * fit, math.noise(t * 33, 8.2) * shake * 2 * fit)

		-- La machine : tombe, s'écrase, encaisse chaque arrêt, se tasse avant la fin, puis dégage
		local drop = math.clamp(t / times.DropAt, 0, 1)
		local y = cfg.MachineY + cap.Height / 2 - (1 - drop * drop) * 1100
		local squash = 0.2 * spring(t - times.DropAt, 11, 26)
		for stop, stopAt in times.StopAt do
			local after = t - stopAt
			if after >= 0 and after < 0.5 then
				y += 9 * math.exp(-12 * after) * math.sin(40 * after + 0.5)
				squash += (0.035 + 0.006 * stop) * spring(after, 14, 34)
			end
		end
		local crouch = smooth((t - (times.TotalAt - 0.26)) / 0.22)
		squash += 0.16 * crouch
		y += math.max(finalSince, 0) ^ 1.4 * 5200
		machine.Visible = t > 0 and finalSince < 0.35
		machine.Size = UDim2.fromOffset(width * (1 + squash * 0.55), height * (1 - squash))
		machine.Position =
			UDim2.fromOffset(if crouch > 0 and not calm then math.noise(t * 40, 3.3) * 14 * crouch else 0, y)
		if machine.Visible then
			for place, reel in reels do
				drawReel(reel, place, t)
			end
			write(index)
		end

		-- Jeton « x2 » : il tombe en tournant sur lui-même et claque à côté de la machine
		if token and tokenText and times.TokenAt then
			local fall = math.clamp((t - times.TokenAt + 0.22) / 0.22, 0, 1)
			local landed = t - times.TokenAt
			token.Visible = fall > 0 and finalSince < 0.2
			local grow = 1 + 1.6 * (1 - fall) ^ 2 + 0.35 * spring(landed, 12, 30)
			local face = if landed < 0 then math.abs(math.cos((1 - fall) * 9)) else 1
			local side = cfg.TokenSize * grow
			token.Size = UDim2.fromOffset(side * math.max(face, 0.08), side)
			token.Position = UDim2.fromOffset(
				leapers[#leapers].From.X,
				windowAt - (1 - fall * fall) * 800 + math.max(finalSince, 0) ^ 1.4 * 5200
			)
			token.Rotation = 10 * spring(landed, 9, 24)
			tokenText.Scale.Scale = 0.62 * grow
			tokenText.Label.TextTransparency = if face > 0.5 then 0 else 1
		end

		-- Les chiffres bondissent de leur fenêtre vers le total
		local where = numberAt
		for place, leaper in leapers do
			local startAt = times.HitAt[place] - leap.Seconds
			local function pose(big: Big, moment: number, fade: number)
				local a = (moment - startAt) / leap.Seconds
				local shown = a >= 0 and a < 1
				big.Label.Visible = shown
				if not shown then
					return
				end
				local e = a ^ 1.7
				local way = if leaper.From.X >= 0 then 1 else -1
				local bend = Vector2.new(way * leap.Side * math.sin(a * math.pi), -60 * math.sin(a * math.pi))
				local spot = leaper.From:Lerp(where, e) + bend
				big.Label.Position = UDim2.fromOffset(spot.X, spot.Y)
				big.Scale.Scale = 0.9 + (leap.Peak - 0.9) * math.sin(math.min(a * 1.25, 1) * math.pi * 0.62)
				big.Label.Rotation = way * 26 * math.sin(a * math.pi)
				big.Label.TextTransparency = fade
				local stroke = big.Label:FindFirstChildOfClass("UIStroke")
				if stroke then
					stroke.Transparency = fade
				end
			end
			for ghost, big in leaper.Ghosts do
				pose(big, t - ghost * 0.022, 0.45 + ghost * 0.12)
			end
			pose(leaper.Big, t, 0)
		end

		-- Le total
		local stage = stageOf(total)
		dress(multiplier(total), stage)
		local appear = out((t - times.DropAt) / 0.18)
		local scale = sizeOf(total) * appear
		local center = where
		local turn = 0
		if index > 0 then
			local punch = force * cfg.Hit.Punch * (0.8 + 0.12 * index)
			scale *= 1 + punch * spring(since, 13, 22)
			turn = (if index % 2 == 0 then 1 else -1) * 9 * spring(since, 10, 25)
		end
		-- Il se ramasse juste avant d'être percuté
		for _, hitAt in times.HitAt do
			local before = hitAt - t
			if before > 0 and before < 0.07 then
				scale *= 1 - 0.14 * (1 - before / 0.07)
			end
		end
		scale *= 1 - 0.25 * crouch
		local final = finalSince >= 0
		if final then
			center = Vector2.new(0, number.FinalY)
			scale = number.Final
				* (1 + 1.5 * math.max(1 - finalSince / 0.09, 0) + 0.2 * spring(finalSince - 0.09, 10, 24))
			scale *= 1 + 0.05 * finalSince
			local wide = #shownText * 0.6 -- largeur du texte, en corps
			scale = math.min(scale, 1450 / (wide * TEXT))
			turn = -4
		end
		local apart, fade = 0, 0
		if leaveA > 0 and quick then
			-- Lancer : il remonte en haut de l'écran et y reste
			local a = smooth(leaveA)
			local goal = Vector2.new(0, (cfg.Dock.Y - 0.5) * view.Y / fit)
			center = center:Lerp(goal, a)
			scale += (cfg.Dock.Size - scale) * a
			turn *= 1 - a
		elseif leaveA > 0 then
			-- Sniper : tranché en deux, les moitiés glissent
			apart = 10 + 150 * out(leaveA)
			fade = math.clamp(leaveA * 1.6 - 0.6, 0, 1)
			turn = 0
		end
		setHalves(center, scale, turn, apart, fade)
		cut.ImageTransparency = if not quick and leaveA > 0 then leaveA else 1
		cut.Position = UDim2.fromOffset(center.X + (leaveA - 0.5) * 300, center.Y)
		cut.Size = UDim2.fromOffset(1900 * out(leaveA * 2), 90 * (1 - leaveA))
		cut.Rotation = -3

		title.Label.Visible = finalSince >= 0.1 and (not quick or leaveA == 0)
		if final then
			local a = out((finalSince - 0.1) / 0.16)
			title.Scale.Scale = math.max(number.Title * (1 + 0.8 * (1 - a)), 0.01)
			title.Label.Position = UDim2.fromOffset(0, number.FinalY - number.TitleUp)
			title.Label.TextTransparency = leaveA
			local stroke = title.Label:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Transparency = leaveA
			end
		end

		local plated = final and #plates > 0 and finalSince < #plates * Impacts.PlateHold
		-- Encres derrière le total : celle du coup, et celle d'avant qui s'efface
		for slot, pair in arts do
			local hit = if final then (if slot == 2 then #factors else 0) else index - (2 - slot)
			local live = hit >= 1 and not plated
			pair.Dark.Visible, pair.Light.Visible = live, live
			if not live then
				continue
			end
			local hitAt = if final then times.TotalAt else times.HitAt[hit]
			local age = t - hitAt
			local look = cfg.Stages[stageOf(products[hit])]
			local art = if final then "Burst" else cfg.Arts[(hit - 1) % #cfg.Arts + 1]
			local size = if final then 1050 else 330 + 62 * math.min(scale, 3) * 1.6
			size *= (1 - math.exp(-26 * age)) * (1 + 0.25 * spring(age, 11, 20))
			local gone = if slot == 1 and not final then math.clamp((t - times.HitAt[index]) / 0.14, 0, 1) else 0
			if final then
				gone = leaveA
			end
			for key, item in { Dark = pair.Dark, Light = pair.Light } do
				item.Image = Impacts.Textures[art]
				item.ImageColor3 = UIKit.hex(if key == "Dark" then look.Ink else look.A)
				local grown = size * (if key == "Dark" then 1.12 else 1)
				item.Size = UDim2.fromOffset(grown, grown)
				item.Position = UDim2.fromOffset(center.X, center.Y)
				item.Rotation = hit * 47 + age * 24
				item.ImageTransparency = gone
			end
		end
		local ringAge = if final then finalSince else since
		local ringA = math.clamp(ringAge / 0.32, 0, 1)
		ring.ImageTransparency = if index > 0 then ringA else 1
		ring.ImageColor3 = UIKit.hex(cfg.Stages[stage].B)
		local ringSize = (if final then 1700 else 560 + 50 * index) * out(ringA)
		ring.Size = UDim2.fromOffset(ringSize, ringSize)
		ring.Position = UDim2.fromOffset(center.X, center.Y)

		local rushA = math.clamp(since / cfg.Rush.Seconds, 0, 1)
		rush.ImageTransparency = if index > 0
				and force == 1
				and not final
				and not calm
			then cfg.Rush.From + (1 - cfg.Rush.From) * rushA
			else 1
		rush.ImageColor3 = UIKit.hex(cfg.Stages[stage].B)
		local rushSize = cfg.Rush.Size + 0.25 * rushA - 0.05 * math.min(index, 6)
		rush.Size = UDim2.fromScale(rushSize, rushSize)
		rush.Position = UDim2.fromScale(0.5, 0.5 + center.Y * fit / view.Y)
		rush.Rotation = index * 37

		for _, spark in sparks do
			local age = t - spark.Born
			local a = age / cfg.Hit.SparkSeconds
			local live = a >= 0 and a < 1
			spark.Item.Visible = live
			if live then
				local spot = spark.From + spark.Speed * age + Vector2.new(0, GRAVITY * age * age / 2)
				spark.Item.Position = UDim2.fromOffset(spot.X, spot.Y)
				local size = spark.Size * (1 - a * a)
				spark.Item.Size = UDim2.fromOffset(size, size)
				spark.Item.Rotation = spark.Spin * age
			end
		end
		for place, plate in plates do
			plate.Visible = final and math.floor(finalSince / Impacts.PlateHold) + 1 == place
		end
	end
	draw(0)

	----------------------------------------------------------------------------------------------
	-- Étapes : le dessin à chaque image, et les sons à leur moment

	local handle = { Steps = {}, Seconds = times.EndAt, Dead = false } :: Handle
	table.insert(handle.Steps, {
		t = 0,
		duration = times.EndAt,
		update = function(_, elapsed: number)
			draw(elapsed)
		end,
	})
	local function sound(when: number, name: string, speed: number?)
		table.insert(handle.Steps, {
			t = when,
			run = function()
				SoundController:Play(name, nil, speed)
			end,
		})
	end
	sound(times.DropAt, "reel_drop")
	-- Les rouleaux ronronnent jusqu'au dernier arrêt ; la tension monte et coupe net sur le total
	local quiet: ((number?) -> ())? = nil
	table.insert(handle.Steps, {
		t = times.SpinAt,
		run = function()
			quiet = SoundController:Loop("reel_spin")
			SoundController:Play("luck_rise", nil, nil, times.TotalAt - times.SpinAt)
		end,
	})
	table.insert(handle.Steps, {
		t = times.StopAt[#times.StopAt],
		run = function()
			if quiet then
				quiet()
			end
		end,
	})
	for index, stopAt in times.StopAt do
		sound(stopAt, "dice_land", 0.95 + 0.05 * index)
	end
	if times.TokenAt then
		sound(times.TokenAt, "dice_land", 1.4)
	end
	for index, hitAt in times.HitAt do
		sound(math.max(hitAt - leap.Seconds, 0), "luck_leap", 1 + 0.04 * index)
		local grade = math.min(stageOf(products[index]), #cfg.HitSounds)
		sound(hitAt, if factors[index] == 1 then "luck_dud" else cfg.HitSounds[grade], 0.96 + 0.04 * index) -- de plus en plus haut
	end
	sound(times.TotalAt, if stageOf(luck) >= 3 then "luck_big" else "luck_total")
	if not quick then
		sound(times.LeaveAt, "luck_cut")
	end

	function handle:Destroy()
		handle.Dead = true
		if quiet then
			quiet()
		end
		root:Destroy()
	end

	return handle
end

return ReelShow
