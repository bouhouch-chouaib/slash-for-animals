--!strict
-- Étiquettes des animaux pendant la visée Sniper (Config/SniperFocus.Tag, doc 04 §5) : la rareté au-dessus de
-- chaque tête ; au survol, une carte sans fond avec le nom, la chance et le revenu. Elles se poussent
-- pour ne jamais se recouvrir et restent dans l'écran ; celles que la carte couvrirait s'effacent.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Focus = require(ReplicatedStorage.Config.SniperFocus)
local Theme = require(ReplicatedStorage.Config.Theme)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Prey = require(script.Parent.Prey)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

export type Tags = {
	Step: (self: Tags, dt: number, targets: { Prey.Target }, hovered: number?) -> (),
	Destroy: (self: Tags) -> (),
}

type Tag = {
	Holder: Frame,
	Pill: TextLabel,
	Card: Frame,
	CardScale: UIScale,
	Width: number, -- largeur du texte de rareté, en px de maquette
	At: Vector2?,
	Open: number, -- 0 = rareté seule, 1 = carte
}

local FocusTags = {}

-- « 1 sur 40 »
function FocusTags.odds(oneIn: number): string
	return Strings.get("Format.OneIn", { n = NumberFormat.odds(oneIn, Strings.get("Format.DecimalSep")) })
end

-- `known` : espèces déjà dans l'Index du joueur
function FocusTags.new(parent: Instance, items: { Prey.Item }, known: { [string]: boolean }): Tags
	local cfg = Focus.Tag
	local card = cfg.Card
	local scale = UIKit.screenScale()
	local root = UIKit.frame(parent, "Tags", UDim2.fromScale(1, 1))
	root.ZIndex = 4 -- par-dessus les croissants, sous le viseur

	local tags: { Tag } = {}
	for _, item in items do
		local holder = UIKit.frame(root, `Tag_{item.Uid}`, UDim2.fromOffset(0, 0))
		holder.Visible = false
		local pill = UIKit.RarityTag(item.Animal.Rarity, cfg.TextSize)
		pill.FontFace = Theme.Fonts.Capture
		pill.Size = UDim2.fromOffset(card.Width, cfg.TextSize + 6)
		pill.AnchorPoint = Vector2.new(0.5, 1)
		local pillScale = Instance.new("UIScale")
		pillScale.Scale = scale
		pillScale.Parent = pill
		pill.Parent = holder

		local back = UIKit.frame(holder, "Card", UDim2.fromOffset(card.Width, card.Height))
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
			Text = Strings.get(`Animal.{item.Animal.Id}`),
			TextSize = card.Name,
			Title = true,
			Size = UDim2.new(1, 0, 0, card.Name + 4),
			Parent = back,
		})
		name.Position = UDim2.fromOffset(0, 14)
		local income = Strings.get("Format.PerSecond", {
			n = NumberFormat.abbreviate(item.Animal.Income, Strings.get("Format.DecimalSep")),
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
		if not known[item.Animal.Id] then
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

		table.insert(tags, {
			Holder = holder,
			Pill = pill,
			Card = back,
			CardScale = backScale,
			Width = string.len(pill.Text) * cfg.TextSize * 0.62,
			At = nil,
			Open = 0,
		})
	end

	local board = {} :: Tags

	function board:Step(dt: number, targets: { Prey.Target }, hovered: number?)
		local camera = workspace.CurrentCamera
		local viewport = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
		local ease = 1 - math.exp(-cfg.Follow * dt)
		-- L'animal survolé se place d'abord, puis les autres de bas en haut : chacun monte s'il en touche un
		local order: { number } = {}
		for index in tags do
			table.insert(order, index)
		end
		table.sort(order, function(a, b)
			if (a == hovered) ~= (b == hovered) then
				return a == hovered
			end
			return targets[a].y > targets[b].y
		end)
		local boxes: { { x: number, y: number, w: number, h: number } } = {} -- x au milieu, y en bas
		for _, index in order do
			local tag, target = tags[index], targets[index]
			local onScreen = target.radius > 0
			tag.Holder.Visible = onScreen
			if not onScreen then
				continue
			end
			tag.Open += ((if index == hovered then 1 else 0) - tag.Open) * ease
			local open = index == hovered
			local w = (if open then card.Width else tag.Width) * scale
			local h = (if open then card.Height + cfg.TextSize + 6 else cfg.TextSize + 6) * scale
			local margin = cfg.Margin * scale
			local x = math.clamp(target.x, w / 2 + margin, math.max(w / 2 + margin, viewport.X - w / 2 - margin))
			local y = math.max(target.top - cfg.Gap * scale, h + margin)
			local covered = false -- sous la carte de l'animal survolé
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
			if covered then
				tag.Holder.Visible = false
				tag.At = nil
				continue
			end
			table.insert(boxes, { x = x, y = y, w = w, h = h })
			local goal = Vector2.new(x, y)
			local at = if tag.At then tag.At:Lerp(goal, ease) else goal
			tag.At = at
			tag.Holder.Position = UDim2.fromOffset(at.X, at.Y)
			tag.Holder.ZIndex = if open then 2 else 1
			tag.Card.Position = UDim2.fromOffset(0, -(cfg.TextSize + 4) * scale)
			tag.Card.Visible = tag.Open > 0.05
			tag.CardScale.Scale = scale * tag.Open
		end
	end

	function board:Destroy()
		root:Destroy()
	end

	return board
end

return FocusTags
