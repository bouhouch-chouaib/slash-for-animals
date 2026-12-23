--!strict
-- Étiquettes des animaux pendant la visée Sniper (Config/SniperFocus.Tag, doc 04 §5) : la rareté au-dessus de
-- chaque tête à portée, « TROP LOIN ! » au-dessus d'un animal visé au-delà du mur de la Range ; au survol, une carte sans fond avec le nom, la chance et le revenu. Elles se poussent
-- pour ne jamais se recouvrir et restent dans l'écran ; celles que la carte couvrirait s'effacent.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Focus = require(ReplicatedStorage.Config.SniperFocus)
local Theme = require(ReplicatedStorage.Config.Theme)
local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Prey = require(script.Parent.Prey)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

export type Tags = {
	Step: (self: Tags, dt: number, targets: { Prey.Target }, hovered: number?) -> (),
	Nudge: (self: Tags) -> (), -- clic sur un animal trop loin : le message se secoue
	Destroy: (self: Tags) -> (),
}

type Tag = {
	Holder: Frame,
	Pill: TextLabel,
	Card: Frame,
	CardScale: UIScale,
	CardWidth: number, -- plus large pour un nom long
	Width: number, -- largeur du texte de rareté, en px de maquette
	At: Vector2?,
	Open: number, -- 0 = rareté seule, 1 = carte
	Far: TextLabel, -- « TROP LOIN ! »
	Arrow: ImageLabel?, -- tutoriel : grosse flèche au-dessus de ceux qu'il peut prendre
}

local FocusTags = {}

-- « 1 sur 40 »
function FocusTags.odds(oneIn: number): string
	return Strings.get("Format.OneIn", { n = NumberFormat.odds(oneIn, Strings.get("Format.DecimalSep")) })
end

-- `items` s'allonge pendant la visée ; `known` : espèces déjà dans l'Index du joueur ; `guided` : tutoriel
function FocusTags.new(parent: Instance, items: { Prey.Item }, known: { [string]: boolean }, guided: boolean?): Tags
	local cfg = Focus.Tag
	local card = cfg.Card
	local scale = UIKit.screenScale()
	local root = UIKit.frame(parent, "Tags", UDim2.fromScale(1, 1))
	root.ZIndex = 4 -- par-dessus les croissants, sous le viseur

	local farCfg = Focus.TooFar
	local nudgedAt = -math.huge
	local tags: { Tag } = {}
	local function add(item: Prey.Item)
		local holder = UIKit.frame(root, `Tag_{item.Animal.Id}`, UDim2.fromOffset(0, 0))
		holder.Visible = false
		local gift = item.Gift
		local pill = if gift
			then UIKit.label({ -- cadeau de Noël
				Name = "Gift",
				Text = Strings.upper(Strings.get("Gift.Tag")),
				TextSize = cfg.TextSize,
				Title = true,
				Color = gift.Kind.Color,
			})
			else UIKit.RarityTag(item.Animal.Rarity, cfg.TextSize)
		pill.FontFace = Theme.Fonts.Capture
		pill.Size = UDim2.fromOffset(card.Width, cfg.TextSize + 6)
		pill.AnchorPoint = Vector2.new(0.5, 1)
		local pillScale = Instance.new("UIScale")
		pillScale.Scale = scale
		pillScale.Parent = pill
		pill.Parent = holder

		-- La carte s'élargit pour un nom long ; sa vraie largeur la garde dans l'écran (Step)
		local nameText = Strings.get(if gift then `Gift.{item.Animal.Id}` else `Animal.{item.Animal.Id}`)
		local nameSize, nameWidth = UIKit.fitText(nameText, card.Name, card.MinName, card.MaxWidth)
		local cardWidth = math.max(card.Width, nameWidth + 12)
		local back = UIKit.frame(holder, "Card", UDim2.fromOffset(cardWidth, card.Height))
		back.AnchorPoint = Vector2.new(0.5, 1)
		local backScale = Instance.new("UIScale")
		backScale.Scale = 0
		backScale.Parent = back
		local line = UIKit.frame(back, "Line", UDim2.new(0.5, 0, 0, 4))
		line.BackgroundTransparency = 0
		line.BackgroundColor3 = item.Color
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Position = UDim2.new(0.5, 0, 0, card.Name + 22)
		UIKit.corner(line, 2)
		local name = UIKit.label({
			Font = Theme.Fonts.Capture,
			Name = "Name",
			Text = nameText,
			TextSize = nameSize,
			Title = true,
			Size = UDim2.new(1, 0, 0, card.Name + 4),
			Parent = back,
		})
		name.Position = UDim2.fromOffset(0, 14)
		local income = Strings.get("Format.PerSecond", {
			n = NumberFormat.abbreviate(item.Income, Strings.get("Format.DecimalSep")),
		})
		local odds = UIKit.label({
			Font = Theme.Fonts.Capture,
			Name = "Odds",
			Text = FocusTags.odds(item.OneIn),
			TextSize = card.Line,
			Size = UDim2.new(0.5, -8, 0, card.Line + 4),
			XAlign = Enum.TextXAlignment.Right,
			Parent = back,
		})
		odds.Position = UDim2.fromOffset(0, card.Name + 34)
		local money = UIKit.label({
			Font = Theme.Fonts.Capture,
			Name = "Income",
			Text = income,
			TextSize = card.Line,
			Color = Theme.Colors.Cash,
			Size = UDim2.new(0.5, -8, 0, card.Line + 4),
			XAlign = Enum.TextXAlignment.Left,
			Parent = back,
		})
		money.Position = UDim2.new(0.5, 8, 0, card.Name + 34)
		if gift then
			-- Ni chance ni revenu : ce qu'on peut y trouver
			money.Visible = false
			odds.Text = Strings.get(if gift.Kind.Animal >= 1 then "Gift.InsideAnimal" else "Gift.Inside")
			odds.Size = UDim2.new(1, 0, 0, card.Line + 4)
			odds.TextXAlignment = Enum.TextXAlignment.Center
			odds.TextSize = UIKit.fitText(odds.Text, card.Line, 14, cardWidth)
		elseif not known[item.Animal.Id] then
			local new = UIKit.label({
				Font = Theme.Fonts.Capture,
				Name = "New",
				Text = Strings.get("Launch.NewPrey"),
				TextSize = 24,
				Title = true,
				Color = Theme.Colors.Energy,
				Size = UDim2.fromOffset(140, 28),
				Parent = back,
			})
			new.AnchorPoint = Vector2.new(0.5, 0.5)
			new.Position = UDim2.new(1, -18, 0, 4)
			new.Rotation = 8
		end

		local far = UIKit.label({
			Font = Theme.Fonts.Capture,
			Name = "TooFar",
			Text = Strings.get("Launch.TooFar"),
			TextSize = farCfg.TextSize,
			Title = true,
			Color = Theme.Colors.Close,
			Size = UDim2.fromOffset(farCfg.Width, farCfg.TextSize + 6),
			Parent = holder,
		})
		far.AnchorPoint = Vector2.new(0.5, 1)
		far.Position = UDim2.fromOffset(0, -farCfg.Lift * scale)
		far.Visible = false
		local farScale = Instance.new("UIScale")
		farScale.Scale = scale
		farScale.Parent = far

		local arrow: ImageLabel? = nil
		if guided then
			local pointer = Tutorial.Pointer
			local image = Instance.new("ImageLabel")
			image.Name = "Arrow"
			image.BackgroundTransparency = 1
			image.Image = pointer.Image
			image.Size = UDim2.fromOffset(pointer.Prey * scale, pointer.Prey * scale)
			image.AnchorPoint = Vector2.new(0.5, 1)
			image.Parent = holder
			arrow = image
		end

		table.insert(tags, {
			Arrow = arrow,
			Far = far,
			Holder = holder,
			Pill = pill,
			Card = back,
			CardScale = backScale,
			CardWidth = cardWidth,
			Width = string.len(pill.Text) * cfg.TextSize * 0.62,
			At = nil,
			Open = 0,
		})
	end
	for _, item in items do
		add(item)
	end

	local board = {} :: Tags

	function board:Step(dt: number, targets: { Prey.Target }, hovered: number?)
		for index = #tags + 1, #items do
			add(items[index])
		end
		local camera = workspace.CurrentCamera
		local viewport = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
		local ease = 1 - math.exp(-cfg.Follow * dt)
		-- L'animal survolé se place d'abord, puis les plus rares, puis de bas en haut : chacun monte s'il en touche un,
		-- et disparaît s'il finit trop loin de son animal (Tag.Climb)
		local order: { number } = {}
		for index in tags do
			table.insert(order, index)
		end
		table.sort(order, function(a, b)
			if (a == hovered) ~= (b == hovered) then
				return a == hovered
			end
			if items[a].OneIn ~= items[b].OneIn then
				return items[a].OneIn > items[b].OneIn
			end
			return targets[a].y > targets[b].y
		end)
		local boxes: { { x: number, y: number, w: number, h: number } } = {} -- x au milieu, y en bas
		for _, index in order do
			local tag, target = tags[index], targets[index]
			local far = items[index].Far
			local onScreen = target.radius > 0 and (not far or index == hovered)
			tag.Holder.Visible = onScreen
			if not onScreen then
				tag.At = nil
				tag.Open = 0
				continue
			end
			local open = index == hovered and not far
			tag.Open += ((if open then 1 else 0) - tag.Open) * ease
			tag.Far.Visible = far
			tag.Pill.Visible = not far
			if tag.Arrow then
				-- Elle rebondit au-dessus de la rareté, et laisse la place à la carte
				local pointer = Tutorial.Pointer
				local beat = math.abs(math.sin(os.clock() / pointer.BobSeconds * math.pi))
				tag.Arrow.Visible = not far and index ~= hovered
				tag.Arrow.Position = UDim2.fromOffset(0, -(pointer.PreyGap + beat * 14) * scale)
			end
			local w = (if far then farCfg.Width * 0.7 elseif open then tag.CardWidth else tag.Width) * scale
			local h = (if open then card.Height + cfg.TextSize + 6 else cfg.TextSize + 6) * scale
			local margin = cfg.Margin * scale
			local x = math.clamp(target.x, w / 2 + margin, math.max(w / 2 + margin, viewport.X - w / 2 - margin))
			local y = math.max(target.top - cfg.Gap * scale, h + margin)
			local home = y
			local covered = false -- sous la carte de l'animal survolé, ou repoussé trop haut
			for _ = 1, #boxes do
				local moved = false
				for at, box in boxes do
					local space = cfg.Space * scale
					if
						math.abs(box.x - x) < (box.w + w) / 2 + space
						and y > box.y - box.h - space
						and y - h < box.y + space
					then
						if at == 1 and hovered and order[1] == hovered then
							covered = true
							break
						end
						y = box.y - box.h - space - 1
						moved = true
					end
				end
				if not moved or covered then
					break
				end
			end
			if covered or (index ~= hovered and home - y > cfg.Climb * scale) then
				tag.Holder.Visible = false
				tag.At = nil
				continue
			end
			table.insert(boxes, { x = x, y = y, w = w, h = h })
			local goal = Vector2.new(x, y)
			local at = if tag.At then tag.At:Lerp(goal, ease) else goal
			tag.At = at
			local shake = 0
			if far then
				local since = (os.clock() - nudgedAt) / farCfg.Seconds
				shake = if since < 1 then math.sin(since * math.pi * 6) * (1 - since) * farCfg.Nudge * scale else 0
			end
			tag.Holder.Position = UDim2.fromOffset(at.X + shake, at.Y)
			tag.Holder.ZIndex = if index == hovered then 2 else 1
			tag.Card.Position = UDim2.fromOffset(0, -(cfg.TextSize + 4) * scale)
			tag.Card.Visible = tag.Open > 0.05
			tag.CardScale.Scale = scale * tag.Open
		end
	end

	function board:Nudge()
		nudgedAt = os.clock()
	end

	function board:Destroy()
		root:Destroy()
	end

	return board
end

return FocusTags
