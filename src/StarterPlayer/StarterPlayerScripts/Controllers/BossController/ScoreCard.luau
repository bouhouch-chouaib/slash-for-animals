--!strict
-- Le score d'un combat du boss (doc 14 §4) : les coups, les esquives, le total qui monte, puis l'œuf gagné. Tout vient du
-- serveur (BossService, `reward`) ; ici, seulement le spectacle. Mesures et couleurs : Theme.Boss.Card.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boss = require(ReplicatedStorage.Config.Boss)
local Theme = require(ReplicatedStorage.Config.Theme)
local BossMath = require(ReplicatedStorage.Shared.BossMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local SoundController = require(script.Parent.Parent.SoundController)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Icons = require(UI:WaitForChild("Icons"))
local UIKit = require(UI:WaitForChild("UIKit"))

export type Reward = {
	won: boolean,
	score: number,
	forHits: number,
	forDodges: number,
	hits: number,
	dodged: number,
	attacks: number,
	tier: string?, -- Config/Boss.Eggs ; nil : score trop bas
	big: number, -- gros œufs reçus aujourd'hui
	wins: number,
	egg: any?, -- l'animal, déjà dans le sac : montré à l'éclosion seulement
}

local ScoreCard = {}

local cfg = Theme.Boss.Card
local TEXT_MIN = 20 -- un texte trop long rétrécit jusque-là

local function text(
	parent: Instance,
	name: string,
	value: string,
	size: number,
	box: { number }, -- x, y, largeur
	align: Enum.TextXAlignment,
	color: string?
): TextLabel
	local label = UIKit.chunkyLabel({
		Name = name,
		Text = value,
		TextSize = (UIKit.fitText(value, size, TEXT_MIN, box[3])),
		Size = UDim2.fromOffset(box[3], size * 1.2),
		XAlign = align,
		Color = color,
		Parent = parent,
	})
	label.Position = UDim2.fromOffset(box[1], box[2])
	return label
end

-- Ce que l'œuf d'aujourd'hui dit de la suite : pourquoi il est petit, ou combien de gros il reste
local function note(reward: Reward): string
	if not reward.tier then
		return Strings.get("Boss.NoEggText")
	elseif not reward.won then
		return Strings.get("Boss.LostText")
	end
	local vars = { n = math.min(reward.big, Boss.BigPerDay), max = Boss.BigPerDay }
	return Strings.get("Boss.BigToday", vars)
end

-- Sous le nombre de gros œufs : le score qu'il faut, ou qu'il n'y en a plus aujourd'hui. Plus court sur téléphone, pour
-- rester lisible
local function hint(reward: Reward): string?
	if not reward.tier or not reward.won then
		return nil
	end
	local phone = UIKit.isPhone()
	if reward.big >= Boss.BigPerDay then
		return Strings.get(if phone then "Boss.PortalDone" else "Boss.BigDone", { n = Boss.BigPerDay })
	end
	return Strings.get(if phone then "Boss.PortalBig" else "Boss.BigHint", { n = BossMath.bigScore(Boss) })
end

-- Le pose dans `parent` et le joue. Il part avec l'appel rendu
function ScoreCard.show(parent: Instance, reward: Reward): () -> ()
	local holder = UIKit.frame(parent, "ScoreCard", UDim2.fromOffset(cfg.Width, cfg.Height))
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, if UIKit.isPhone() then cfg.PhoneY else cfg.Y)
	UIKit.autoScale(holder, cfg.Phone)
	local card = UIKit.frame(holder, "Card", UDim2.fromScale(1, 1), "#FFFFFF")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.BackgroundTransparency = Theme.Glass.Float
	UIKit.corner(card, Theme.Corner.Panel)
	UIKit.stroke(card, Theme.Outline, nil, true)
	UIKit.gradient(card, { Theme.Colors.PanelTop, Theme.Colors.PanelBottom })
	local pop = Instance.new("UIScale")
	pop.Scale = 0
	pop.Parent = card
	UIKit.tween(pop, Theme.Motion.Open, { Scale = 1 }, Enum.EasingStyle.Back)

	local wide = cfg.Width - cfg.Pad * 2
	local alive = true

	-- Une ligne : ce qu'on compte, combien, et les points
	local function row(index: number, name: string, amount: string, points: number): Frame
		local line = UIKit.frame(card, name, UDim2.fromOffset(wide, cfg.Row))
		line.Position = UDim2.fromOffset(cfg.Pad, cfg.Pad + (index - 1) * cfg.Row)
		line.Visible = false
		text(line, "Label", Strings.get(`Boss.{name}`), cfg.Text, { 0, 0, wide * 0.42 }, Enum.TextXAlignment.Left)
		text(line, "Amount", amount, cfg.Text, { wide * 0.42, 0, wide * 0.32 }, Enum.TextXAlignment.Center)
		text(
			line,
			"Points",
			`+{points}`,
			cfg.Text,
			{ wide * 0.74, 0, wide * 0.26 },
			Enum.TextXAlignment.Right,
			Theme.Colors.Energy
		)
		return line
	end
	local lines = {
		row(1, "Hits", tostring(reward.hits), reward.forHits),
		row(2, "Dodges", `{reward.dodged} / {reward.attacks}`, reward.forDodges),
	}
	local top = cfg.Pad + #lines * cfg.Row + cfg.Gap
	local total =
		text(card, "Total", "", cfg.Total, { cfg.Pad, top, wide }, Enum.TextXAlignment.Center, Theme.Colors.WarmWhite)
	total.Text = Strings.get("Boss.Score", { n = 0 })
	local totalScale = Instance.new("UIScale")
	totalScale.Parent = total

	-- L'œuf gagné, ou pourquoi il n'y en a pas
	local prize = UIKit.frame(card, "Prize", UDim2.fromOffset(wide, cfg.Egg))
	prize.AnchorPoint = Vector2.new(0.5, 0.5)
	prize.Position = UDim2.fromOffset(cfg.Width / 2, cfg.Height - cfg.Pad - cfg.Egg / 2)
	prize.Visible = false
	local prizeScale = Instance.new("UIScale")
	prizeScale.Parent = prize
	local left = 0
	if reward.tier then
		local icon = Icons.build("Egg", cfg.Icon)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.fromScale(0, 0.5)
		icon.Parent = prize
		left = cfg.Icon + cfg.Gap
	end
	local align = if reward.tier then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	text(
		prize,
		"Name",
		Strings.get(if reward.tier then `Boss.Egg.{reward.tier}` else "Boss.NoEgg"),
		cfg.EggName,
		{ left, cfg.Egg * 0.06, wide - left },
		align,
		if reward.tier then cfg.Tiers[reward.tier] else nil
	)
	text(prize, "Note", note(reward), cfg.Note, { left, cfg.Egg * 0.43, wide - left }, align)
	local more = hint(reward)
	if more then
		text(prize, "Hint", more, cfg.Hint, { left, cfg.Egg * 0.72, wide - left }, align, Theme.Colors.Energy)
	end

	task.spawn(function()
		task.wait(Theme.Motion.Open)
		for index, line in lines do
			if not alive then
				return
			end
			line.Visible = true
			SoundController:Play(Boss.Sounds.Score, nil, 1 + index * 0.1)
			task.wait(cfg.RowSeconds)
		end
		-- Le total monte jusqu'au score
		local start = os.clock()
		while alive do
			local share = math.min((os.clock() - start) / cfg.CountSeconds, 1)
			total.Text = Strings.get("Boss.Score", { n = math.floor(reward.score * share + 0.5) })
			if share >= 1 then
				break
			end
			task.wait()
		end
		if not alive then
			return
		end
		UIKit.pulse(totalScale)
		task.wait(cfg.RowSeconds)
		if not alive then
			return
		end
		prize.Visible = true
		UIKit.pulse(prizeScale, 1.2)
		SoundController:Play(if reward.tier then Boss.Sounds.Egg else Boss.Sounds.NoEgg)
	end)

	return function()
		alive = false
		holder:Destroy()
	end
end

return ScoreCard
