--!strict
-- La frise de la flamme (doc 04 §4.12) : une case par jour avec son œuf, et dessous une barre de feu qui se remplit jusqu'au
-- jour où il en est. Sa flamme est posée au bout ; elle avance quand il ouvre l'œuf du jour, elle recule après un jour raté.
-- Sous la barre, les jours où son bonus monte. Elle défile au doigt. Mesures : Theme.Daily (Track).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Daily = require(ReplicatedStorage.Config.Daily)
local Theme = require(ReplicatedStorage.Config.Theme)
local DailyMath = require(ReplicatedStorage.Shared.DailyMath)
local Strings = require(ReplicatedStorage.Shared.Strings)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local EggAura = require(UI:WaitForChild("EggAura"))
local Icons = require(UI:WaitForChild("Icons"))
local Preview = require(UI:WaitForChild("Preview"))
local UIKit = require(UI:WaitForChild("UIKit"))

local INSET = 6 -- la frise dans son cadre
local AHEAD = 1.7 -- cases gardées visibles derrière la flamme

export type State = { Lit: number, Ready: boolean, Best: number }

export type Track = {
	Show: (self: Track, state: State) -> (),
	Focus: (self: Track, lit: number, seconds: number) -> (),
	Walk: (self: Track, from: number, to: State, arrived: () -> ()) -> (), -- attend la fin du trajet
	SetRunning: (self: Track, on: boolean) -> (),
}

type Cell = {
	Day: number,
	X: number, -- milieu
	Width: number,
	Big: boolean,
	Root: Frame,
	Key: string,
	Pop: UIScale?,
	Aura: EggAura.Aura?,
	Loops: { Tween },
}

local DailyTrack = {}

-- Couleur ou dégradé d'un texte en relief
local function paintText(label: TextLabel, hexes: { string })
	if #hexes == 1 then
		label.TextColor3 = UIKit.hex(hexes[1])
		return
	end
	label.TextColor3 = Color3.new(1, 1, 1)
	local front = label:FindFirstChild("Front")
	if front then
		UIKit.gradient(front, hexes, if #hexes > 3 then 0 else 90)
	end
end

local function loop(object: Instance, seconds: number, goals: { [string]: any }, back: boolean): Tween
	local style = if back then Enum.EasingStyle.Sine else Enum.EasingStyle.Linear
	return TweenService:Create(object, TweenInfo.new(seconds, style, Enum.EasingDirection.InOut, -1, back), goals)
end

-- Œuf surprise (Theme.Daily.Eggs) : silhouette en relief, « ? » et son aura. `opened` : terni, sans « ? »
local function eggPicture(holder: Frame, egg: string, size: number, opened: boolean): EggAura.Aura?
	local look = (Theme.Daily.Eggs :: any)[egg]
	local view = Preview.eggShadow(holder, look, size)
	if not view then
		return nil -- modèle pas encore arrivé
	end
	view.Frame.ZIndex = 2
	if opened then
		view.Frame.ImageTransparency = 0.45
		return nil
	end
	local aura = EggAura.attach(holder, look, 1, 3)
	local mark = UIKit.label({
		Name = "Mark",
		Text = "?",
		Title = true,
		TextSize = math.floor(size * Theme.Daily.Egg.Mark),
		Size = UDim2.fromScale(1, 1),
		Parent = holder,
	})
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Position = UDim2.fromScale(0.5, Theme.Daily.Egg.MarkY)
	mark.ZIndex = 4
	return aura
end

local function disc(parent: Instance, size: number, color: string): Frame
	local plate = UIKit.Plate(parent, "Node", size, size, color, size)
	plate.AnchorPoint = Vector2.new(0.5, 0.5)
	return plate
end

-- `look` : Theme.Daily.Full ou Phone, partie Track ; `onTap` : la case de l'œuf prêt a été touchée
function DailyTrack.build(parent: Instance, width: number, look: any, onTap: () -> ()): Track
	local colors = Theme.Daily
	local well = UIKit.Well(parent, "Track", width, look.Height, false)
	well.BackgroundTransparency = 0
	local back = well:FindFirstChildOfClass("UIGradient")
	if back then
		back:Destroy()
	end
	UIKit.gradient(well, colors.Back)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Days"
	scroll.Size = UDim2.new(1, -INSET * 2, 1, -INSET * 2)
	scroll.Position = UDim2.fromOffset(INSET, INSET)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollingDirection = Enum.ScrollingDirection.X
	scroll.ScrollBarThickness = 0
	scroll.ScrollBarImageTransparency = 1
	scroll.CanvasSize = UDim2.new()
	scroll.Parent = well
	UIKit.corner(scroll, Theme.Well.Radius - INSET)

	local cardsY = look.Pad - INSET + look.BigCard
	local barY = cardsY + 14 + look.BigNode / 2
	local labelY = barY + look.BigNode / 2 + 2
	local chipY = labelY + look.Label + 8

	------------------------------------------------------------------------------------------------
	-- La barre : une piste creuse, et le feu qui coule dedans

	local track = UIKit.frame(scroll, "Bar", UDim2.fromOffset(0, look.Bar), "#FFFFFF")
	UIKit.gradient(track, { Theme.Colors.PanelBottom, Theme.Colors.Track })
	track.AnchorPoint = Vector2.new(0, 0.5)
	track.Position = UDim2.fromOffset(-look.Bar, barY)
	UIKit.corner(track, look.Bar)
	UIKit.stroke(track, Theme.Outline, nil, true)
	-- Le morceau que l'œuf du jour va remplir : il bat
	local ahead = UIKit.frame(track, "Ahead", UDim2.new(0, 0, 1, -6), Theme.Colors.Slash)
	ahead.Position = UDim2.fromOffset(3, 3)
	ahead.BackgroundTransparency = 0.85
	UIKit.corner(ahead, look.Bar)
	local call = loop(ahead, 0.45, { BackgroundTransparency = 0.45 }, true)
	local fill = UIKit.frame(track, "Fill", UDim2.new(0, 0, 1, -6), Theme.Colors.Slash)
	fill.Position = UDim2.fromOffset(3, 3)
	fill.ClipsDescendants = true
	UIKit.corner(fill, look.Bar)
	local tile = look.Bar * colors.Fire.Aspect
	local fire = Instance.new("ImageLabel")
	fire.Name = "Fire"
	fire.BackgroundTransparency = 1
	fire.Image = colors.Fire.Image
	fire.ScaleType = Enum.ScaleType.Tile
	fire.TileSize = UDim2.new(0, tile, 1, 0)
	fire.Position = UDim2.fromOffset(-tile, 0)
	fire.Parent = fill
	local shine = UIKit.frame(fill, "Shine", UDim2.new(1, -look.Bar / 2, 0.22, 0), "#FFFFFF")
	shine.Position = UDim2.fromScale(0, 0.1)
	shine.BackgroundTransparency = 0.6
	shine.ZIndex = 2
	UIKit.corner(shine, look.Bar)
	local flow = loop(fire, colors.Fire.Seconds, { Position = UDim2.new() }, false)

	-- Sa flamme, posée au bout du feu
	local walker = UIKit.frame(scroll, "Walker", UDim2.fromOffset(look.Walker, look.Walker))
	walker.AnchorPoint = Vector2.new(0.5, 0.72)
	walker.ZIndex = 6
	local embers = EggAura.attach(walker, colors.Embers, 1, 3)
	local flame = Icons.build("Flame", look.Walker) :: ImageLabel
	UIKit.center(flame, 0.5, 0.5)
	flame.ZIndex = 2
	flame.Parent = walker
	local breathing = Instance.new("UIScale")
	breathing.Parent = flame
	local breath = loop(breathing, 0.7, { Scale = 1.08 }, true)
	local hop = Instance.new("UIScale")
	hop.Parent = walker

	------------------------------------------------------------------------------------------------
	-- Les jours

	local cells: { Cell } = {}
	local first = 0
	local state: State = { Lit = 0, Ready = false, Best = 0 }
	local running = false

	local function rest(cell: Cell)
		if cell.Aura then
			cell.Aura:SetRunning(false)
		end
		for _, tween in cell.Loops do
			tween:Pause()
		end
	end
	local function wake(cell: Cell)
		if cell.Aura then
			cell.Aura:SetRunning(true)
		end
		for _, tween in cell.Loops do
			tween:Play()
		end
	end

	local function kindOf(day: number): string
		if day <= state.Lit then
			return "Done"
		elseif day == state.Lit + 1 then
			-- Start : fin du tutoriel, sa flamme va s'allumer
			return if state.Ready then "Today" elseif state.Lit == 0 then "Start" else "Tomorrow"
		end
		return "Next"
	end

	local function card(cell: Cell, kind: string, egg: string, big: boolean)
		local promise = (colors.Eggs :: any)[egg].Promise :: string
		local size = Vector2.new(cell.Width - look.Gap, if big then look.BigCard else look.Card)
		local color = if kind == "Done"
			then colors.Done
			elseif big then (colors.Big :: any)[promise]
			elseif kind == "Today" or kind == "Start" then colors.Today
			else colors.Next
		local root = UIKit.frame(cell.Root, "Card", UDim2.fromOffset(size.X, size.Y))
		root.AnchorPoint = Vector2.new(0.5, 1)
		root.Position = UDim2.new(0.5, 0, 0, cardsY)
		local pop = Instance.new("UIScale")
		pop.Parent = root
		cell.Pop = pop

		-- Pointe vers son jalon
		local tip = UIKit.frame(root, "Tip", UDim2.fromOffset(22, 22), color)
		UIKit.center(tip, 0.5, 1)
		tip.Rotation = 45
		tip.ZIndex = 0
		UIKit.stroke(tip, Theme.Outline, nil, true)

		local plate = UIKit.Plate(root, "Plate", size.X, size.Y, color)
		if promise == "Rainbow" and big and kind ~= "Done" then
			local gradient = plate:FindFirstChildOfClass("UIGradient")
			if gradient then
				gradient:Destroy()
			end
			UIKit.gradient(plate, Theme.Mutation.Rainbow, 35)
		end
		local eggSize = if big then look.BigEgg else look.Egg
		local middle = if kind == "Done" or kind == "Today" then 0.5 else 0.44
		if kind ~= "Done" and (big or kind == "Today") then
			local rays = UIKit.burst(root, eggSize * 1.55, middle, 0.25)
			rays.ZIndex = 2
			table.insert(cell.Loops, loop(rays, 14, { Rotation = 360 }, false))
		end
		local holder = UIKit.frame(root, "Egg", UDim2.fromOffset(eggSize, eggSize))
		UIKit.center(holder, 0.5, middle)
		holder.ZIndex = 3

		if kind == "Done" then
			if cell.Day == 1 then -- le jour où il l'a allumée : pas d'œuf
				local icon = Icons.build("Flame", eggSize * 0.8)
				UIKit.center(icon, 0.5, 0.5)
				icon.Parent = holder
			else
				eggPicture(holder, egg, eggSize, true)
			end
			local check = UIKit.checkMark(root, eggSize * 0.42)
			UIKit.center(check, 0.5, 0.5)
			check.ZIndex = 5
			return
		end
		if kind == "Start" then
			local icon = Icons.build("Flame", eggSize * 0.8) :: ImageLabel
			UIKit.center(icon, 0.5, 0.5)
			icon.ImageColor3 = UIKit.hex(colors.Weak)
			icon.Parent = holder
			return
		end
		cell.Aura = eggPicture(holder, egg, eggSize, false)
		if not cell.Aura then
			cell.Key = "" -- à redessiner quand son modèle sera là
		end

		local text = Strings.get(`Daily.Egg.{egg}`)
		local wanted = if big then look.BigPromise else look.Promise
		local label = UIKit.chunkyLabel({
			Name = "Promise",
			Text = text,
			TextSize = UIKit.fitText(text, wanted, 12, size.X - 18),
			Size = UDim2.new(1, 0, 0, wanted + 8),
			Parent = root,
		})
		-- À ouvrir : en haut, le bouton prend le bas. Téléphone : case trop basse, le grand bouton vert suffit
		local today = kind == "Today"
		local button = today and look.Open
		label.AnchorPoint = Vector2.new(0, if button then 0 else 1)
		label.Position = if button then UDim2.fromOffset(0, 5) else UDim2.new(0, 0, 1, -7)
		label.ZIndex = 4
		paintText(label, if big then { Theme.Colors.WarmWhite } else (Theme.Mutation :: any)[promise])

		if today then
			local egging = Instance.new("UIScale")
			egging.Parent = holder
			table.insert(cell.Loops, loop(egging, 0.45, { Scale = 1.12 }, true))
			if button then
				local height = look.Promise + 18
				local open = UIKit.Plate(root, "Open", size.X - 20, height, Theme.Buttons.buy.Fill, 10)
				open.AnchorPoint = Vector2.new(0.5, 1)
				open.Position = UDim2.new(0.5, 0, 1, -9)
				open.ZIndex = 4
				local order = Strings.get("Daily.Open")
				local word = UIKit.chunkyLabel({
					Name = "Text",
					Text = order,
					TextSize = UIKit.fitText(order, look.Promise + 4, 12, size.X - 40),
					Parent = open,
				})
				word.ZIndex = 2
			end
			local ring = UIKit.frame(root, "Ring", UDim2.fromScale(1, 1))
			UIKit.corner(ring, Theme.Corner.Panel)
			ring.ZIndex = 4
			local glow = UIKit.stroke(ring, Theme.Outline + 3, Theme.Colors.WarmWhite, true)
			table.insert(cell.Loops, loop(glow, 0.45, { Transparency = 0.75 }, true))
			local tap = Instance.new("TextButton")
			tap.Name = "Tap"
			tap.Text = ""
			tap.BackgroundTransparency = 1
			tap.Size = UDim2.fromScale(1, 1)
			tap.ZIndex = 6
			tap.Parent = root
			tap.Activated:Connect(onTap)
		end
	end

	-- Bonus gagné ce jour-là, sous la barre
	local function chip(cell: Cell, lit: boolean)
		local share = DailyMath.bonus(cell.Day, Daily.Bonus)
		if share <= DailyMath.bonus(cell.Day - 1, Daily.Bonus) then
			return
		end
		local text = Strings.get("Daily.Percent", { n = math.floor(share * 100 + 0.5) })
		local icon = look.Chip * 0.84
		local size, textWidth = UIKit.fitText(text, look.ChipText, 12, cell.Width)
		local wide = icon * 1.7 + textWidth + 26
		local root = UIKit.Plate(
			cell.Root,
			"Bonus",
			wide,
			look.Chip,
			if lit then colors.Lit else Theme.Buttons.idle.Fill,
			look.Chip
		)
		root.AnchorPoint = Vector2.new(0.5, 0)
		root.Position = UDim2.new(0.5, 0, 0, chipY)
		for index, name in { "Cash", "Range" } do
			local image = Icons.build(name, icon)
			image.AnchorPoint = Vector2.new(0, 0.5)
			image.Position = UDim2.new(0, 8 + (index - 1) * icon * 0.8, 0.5, 0)
			image.ZIndex = 3 - index
			image.Parent = root
		end
		local label = UIKit.chunkyLabel({
			Name = "Text",
			Text = text,
			TextSize = size,
			Color = if lit then nil else Theme.Colors.Energy,
			Size = UDim2.new(0, textWidth + 4, 1, 0),
			Parent = root,
		})
		label.Position = UDim2.fromOffset(icon * 1.8 + 11, 0)
	end

	local function draw(cell: Cell)
		local kind = kindOf(cell.Day)
		-- Une case déjà gagnée garde l'œuf qu'elle a donné ; une case à venir dit ce qu'il aura vraiment
		local egg = DailyMath.egg(cell.Day, if kind == "Done" then 0 else state.Best, Daily.Eggs)
		local key = `{kind}{egg.Id}`
		if cell.Key == key then
			return
		end
		rest(cell)
		cell.Root:ClearAllChildren()
		cell.Key, cell.Aura, cell.Loops = key, nil, {}
		local done, big = kind == "Done", egg.Every ~= nil
		card(cell, kind, egg.Id, big)

		local nodeSize = if big then look.BigNode else look.Node
		local node = disc(cell.Root, nodeSize, if done then colors.Lit elseif big then colors.Today else colors.Done)
		node.Position = UDim2.new(0.5, 0, 0, barY)
		local icon = Icons.build("Flame", nodeSize * 0.72) :: ImageLabel
		UIKit.center(icon, 0.5, 0.48)
		icon.Parent = node
		if not done then
			icon.ImageColor3 = UIKit.hex(colors.Dim)
		end

		local text = if kind == "Today" or kind == "Start"
			then Strings.get("Daily.Today")
			elseif kind == "Tomorrow" then Strings.get("Daily.Tomorrow")
			else Strings.get("Daily.Day", { n = cell.Day })
		local label = UIKit.chunkyLabel({
			Name = "Day",
			Text = text,
			TextSize = UIKit.fitText(text, look.Label, 12, cell.Width - 4),
			Color = if kind ~= "Done" and kind ~= "Next" then Theme.Colors.Energy else nil,
			Size = UDim2.new(1, 0, 0, look.Label + 6),
			Parent = cell.Root,
		})
		label.Position = UDim2.fromOffset(0, labelY)
		chip(cell, done)
	end

	local room = width - INSET * 2
	local length = 0 -- de toute la frise
	local at = 0 -- où elle en est, en pixels de la maquette

	-- Flèches, pour la souris ; sur téléphone, le doigt suffit
	local arrows: { [number]: UIKit.Tile } = {}
	if look.Arrow then
		for _, side in { -1, 1 } do
			local arrow = UIKit.Tile(look.Arrow, look.Arrow * 1.3, colors.Lit)
			arrow.Root.Name = if side < 0 then "Left" else "Right"
			arrow.Root.AnchorPoint = Vector2.new(0.5, 0.5)
			arrow.Root.Position = UDim2.new(if side < 0 then 0 else 1, side * -8, 0, INSET + cardsY - look.Card / 2)
			arrow.Root.ZIndex = 8
			arrow.Root.Parent = well
			UIKit.chunkyLabel({
				Name = "Arrow",
				Text = if side < 0 then "<" else ">",
				TextSize = look.Arrow * 0.8,
				Parent = arrow.Face,
			})
			arrows[side] = arrow
		end
	end

	-- Ne dessine que ce qui se voit : trente œufs en 3D d'un coup seraient lourds sur téléphone
	local function reveal()
		if look.Arrow then
			arrows[-1].Root.Visible = at > 4
			arrows[1].Root.Visible = at < length - room - 4
		end
		local from = at
		for _, cell in cells do
			local seen = cell.X + cell.Width > from and cell.X - cell.Width < from + width
			if seen then
				draw(cell)
			end
			if seen and running then
				wake(cell)
			else
				rest(cell)
			end
		end
	end
	local function scaleNow(): number
		return math.max(scroll.AbsoluteSize.X / room, 0.01)
	end
	-- Place demandée, tant qu'elle n'est pas prise : à la première ouverture, Roblox n'a pas encore mesuré la frise et la
	-- ramène au premier jour
	local wanted: number? = nil
	local function read()
		at = scroll.CanvasPosition.X / scaleNow()
		if wanted and math.abs(at - wanted) < 2 then
			wanted = nil
		end
	end
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		read()
		reveal()
	end)
	-- CanvasPosition se compte en pixels de l'écran : la fenêtre qui grossit en s'ouvrant ne doit pas le faire glisser
	local function settle()
		scroll.CanvasPosition = Vector2.new((wanted or at) * scaleNow(), 0)
	end
	scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(settle)
	scroll:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(settle)
	local sliding: Tween? = nil
	local function slide(x: number, seconds: number)
		if sliding then
			sliding:Cancel()
			sliding = nil
		end
		local place = math.clamp(x, 0, math.max(length - room, 0))
		local goal = Vector2.new(place * scaleNow(), 0)
		wanted = nil
		if seconds <= 0 then
			wanted = place
			scroll.CanvasPosition = goal
			read()
		else
			sliding = UIKit.tween(scroll, seconds, { CanvasPosition = goal }, Enum.EasingStyle.Quart)
		end
	end
	for side, arrow in arrows do
		arrow.Face.Activated:Connect(function()
			slide(at + side * look.Day * colors.Jump, 0.35)
		end)
	end

	local function lay(start: number)
		first = start
		for _, cell in cells do
			rest(cell)
			cell.Root:Destroy()
		end
		table.clear(cells)
		local x = look.Pad
		for index = 0, Daily.Page do -- un jour de plus : le lendemain du dernier se voit aussi
			local day = start + index
			local big = DailyMath.egg(day, 0, Daily.Eggs).Every ~= nil
			local wide = if big then look.BigDay else look.Day
			local root = UIKit.frame(scroll, `Day{day}`, UDim2.new(0, wide, 1, 0))
			root.Position = UDim2.fromOffset(x, 0)
			root.ZIndex = 2
			table.insert(cells, {
				Day = day,
				X = x + wide / 2,
				Width = wide,
				Big = big,
				Root = root,
				Key = "",
				Loops = {},
			})
			x += wide
		end
		x += look.Pad
		length = x
		scroll.CanvasSize = UDim2.fromOffset(x, 0)
		track.Size = UDim2.fromOffset(x + look.Bar * 2, look.Bar)
		fire.Size = UDim2.new(0, x + look.Bar * 2 + tile, 1, 0)
	end

	local function xOf(lit: number): number
		local cell = cells[lit - first + 1]
		return if cell then cell.X else 0
	end
	local function place(lit: number, seconds: number)
		local x = xOf(lit)
		walker.Visible = lit > 0
		fill.Visible = lit > 0
		UIKit.tween(walker, seconds, { Position = UDim2.fromOffset(x, barY) }, Enum.EasingStyle.Quart)
		UIKit.tween(fill, seconds, { Size = UDim2.new(0, x + look.Bar - 3, 1, -6) }, Enum.EasingStyle.Quart)
	end

	-- Étincelles qui jaillissent de la flamme quand elle arrive
	local function sparks()
		for index = 1, colors.Walk.Sparks do
			local angle = index / colors.Walk.Sparks * math.pi * 2
			local size = look.Walker * (0.18 + 0.16 * (index * 0.618 % 1))
			local far = look.Walker * (0.7 + 0.6 * (index * 0.382 % 1))
			local spark = Instance.new("ImageLabel")
			spark.Name = "Spark"
			spark.BackgroundTransparency = 1
			spark.Image = Theme.Images.Sparkle
			spark.ImageColor3 = UIKit.hex(if index % 2 == 0 then Theme.Colors.Energy else Theme.Colors.WarmWhite)
			spark.Size = UDim2.fromOffset(size, size)
			spark.AnchorPoint = Vector2.new(0.5, 0.5)
			spark.Position = UDim2.fromScale(0.5, 0.5)
			spark.ZIndex = 5
			spark.Parent = walker
			UIKit.tween(spark, 0.6, {
				Position = UDim2.new(0.5, math.cos(angle) * far, 0.5, math.sin(angle) * far),
				ImageTransparency = 1,
				Rotation = 120,
			}).Completed
				:Connect(function()
					spark:Destroy()
				end)
		end
	end

	local strip = {} :: Track
	-- `start` : premier jour de la page, quand la flamme passe d'une page à l'autre
	local function show(new: State, start: number)
		state = new
		local turned = start ~= first
		if turned then
			lay(start)
		end
		flame.ImageColor3 = if new.Ready then UIKit.hex(colors.Weak) else Color3.new(1, 1, 1)
		if running then
			embers:SetRunning(not new.Ready)
		end
		ahead.Visible = new.Ready
		ahead.Size = UDim2.new(0, xOf(new.Lit + 1) + look.Bar - 3, 1, -6)
		place(new.Lit, 0)
		if turned then
			strip:Focus(new.Lit, 0)
		end
		reveal()
	end
	function strip:Show(new: State)
		show(new, DailyMath.page(new.Lit, Daily.Page))
	end
	function strip:Focus(lit: number, seconds: number)
		slide(xOf(lit) - look.Day * AHEAD, seconds)
	end
	function strip:Walk(from: number, to: State, arrived: () -> ())
		local seconds = colors.Walk.Seconds
		-- Chaque page montre aussi le premier jour de la suivante : le trajet tient toujours sur la plus ancienne
		local start = DailyMath.page(math.min(from, to.Lit), Daily.Page)
		local origin = math.min(from, start + Daily.Page)
		show({ Lit = origin, Ready = to.Ready, Best = to.Best }, start)
		strip:Focus(origin, 0)
		task.wait(colors.Walk.Wait)
		if not running then
			return
		end
		place(to.Lit, seconds)
		strip:Focus(to.Lit, seconds)
		task.wait(seconds * 0.6) -- Quart : elle est presque arrivée
		show(to, start)
		if to.Lit > from then
			local cell = cells[to.Lit - first + 1]
			if cell and cell.Pop then
				UIKit.pulse(cell.Pop, 1.15)
			end
			UIKit.pulse(hop, 1.5)
			sparks()
		end
		arrived()
	end
	function strip:SetRunning(on: boolean)
		running = on
		embers:SetRunning(on and not state.Ready)
		for _, tween in { flow, breath, call } do
			if on then
				tween:Play()
			else
				tween:Pause()
			end
		end
		if on then
			reveal()
		else
			for _, cell in cells do
				rest(cell)
			end
		end
	end
	return strip
end

return DailyTrack
