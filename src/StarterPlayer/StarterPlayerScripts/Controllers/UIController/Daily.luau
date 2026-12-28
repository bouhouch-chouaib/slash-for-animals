--!strict
-- La flamme du jour (doc 04 §4.12) : à gauche, sa flamme, ses jours et son bonus ; à droite, les œufs des prochains jours
-- puis les grands œufs à atteindre ; en bas, le bouton qui fait éclore l'œuf du jour, ou le temps jusqu'au prochain.
-- Mesures : Theme.Daily.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Daily = require(ReplicatedStorage.Config.Daily)
local Theme = require(ReplicatedStorage.Config.Theme)
local DailyMath = require(ReplicatedStorage.Shared.DailyMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DailyController = require(script.Parent.Parent.DailyController)
local DataController = require(script.Parent.Parent.DataController)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local EggAura = require(UI:WaitForChild("EggAura"))
local Icons = require(UI:WaitForChild("Icons"))
local Preview = require(UI:WaitForChild("Preview"))
local UIKit = require(UI:WaitForChild("UIKit"))

local MENU = "Daily"

type Card = {
	Tap: TextButton,
	-- `today` : l'œuf à faire éclore ; `alive` : son aura bouge
	Set: (egg: string, title: string, today: boolean, alive: boolean) -> (),
	Rest: () -> (),
}

local Screen = {}

-- Œuf surprise (Theme.Daily.Eggs) : silhouette en relief, « ? » et son aura. nil : modèle pas encore arrivé
local function eggPicture(holder: Frame, egg: string, size: number): EggAura.Aura?
	local look = (Theme.Daily.Eggs :: any)[egg]
	local view = Preview.eggShadow(holder, look, size)
	if not view then
		return nil
	end
	view.Frame.ZIndex = 2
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

local function clock(seconds: number): string
	local whole = math.max(math.ceil(seconds), 0)
	return string.format("%02d:%02d:%02d", whole // 3600, whole // 60 % 60, whole % 60)
end

-- Une case : le jour, l'œuf et ce qu'il promet
local function eggCard(parent: Instance, name: string, size: Vector2, at: Vector2, color: string, cfg: any): Card
	local root = UIKit.frame(parent, name, UDim2.fromOffset(size.X, size.Y))
	root.Position = UDim2.fromOffset(at.X, at.Y)
	local plain = UIKit.Plate(root, "Plain", size.X, size.Y, color)
	local gold = UIKit.Plate(root, "Today", size.X, size.Y, Theme.Daily.Today)
	local rays = UIKit.burst(root, cfg.Icon * 1.6, cfg.IconY, 0.3)
	rays.ZIndex = 2
	local holder = UIKit.frame(root, "Icon", UDim2.fromOffset(cfg.Icon, cfg.Icon))
	UIKit.center(holder, 0.5, cfg.IconY)
	holder.ZIndex = 3
	local pop = Instance.new("UIScale")
	pop.Parent = holder

	local title = UIKit.chunkyLabel({
		Name = "Title",
		TextSize = cfg.Title,
		Size = UDim2.new(1, 0, 0, cfg.Title + 8),
		Parent = root,
	})
	title.Position = UDim2.fromOffset(0, 6)
	title.ZIndex = 3
	local promise = UIKit.chunkyLabel({
		Name = "Promise",
		TextSize = cfg.Amount,
		Size = UDim2.new(1, 0, 0, cfg.Amount + 8),
		Parent = root,
	})
	promise.AnchorPoint = Vector2.new(0, 1)
	promise.Position = UDim2.new(0, 0, 1, -cfg.Bottom)
	promise.ZIndex = 3

	-- Toucher la case dorée marche comme le bouton
	local tap = Instance.new("TextButton")
	tap.Name = "Tap"
	tap.Text = ""
	tap.BackgroundTransparency = 1
	tap.Size = UDim2.fromScale(1, 1)
	tap.ZIndex = 5
	tap.Parent = root

	local spin = TweenService:Create(
		rays,
		TweenInfo.new(14, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
		{ Rotation = 360 }
	)
	local beat = TweenService:Create(
		pop,
		TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Scale = 1.1 }
	)

	local shown, aura = "", nil :: EggAura.Aura?
	local card = { Tap = tap } :: Card
	function card.Rest()
		if aura then
			aura:SetRunning(false)
		end
		spin:Pause()
		beat:Cancel()
		pop.Scale = 1
	end
	function card.Set(egg: string, day: string, today: boolean, alive: boolean)
		if egg ~= shown or not aura then
			card.Rest()
			for _, item in holder:GetChildren() do
				if item ~= pop then
					item:Destroy()
				end
			end
			aura = eggPicture(holder, egg, cfg.Icon)
			shown = egg
			local text = Strings.get(`Daily.Egg.{egg}`)
			promise.Text = text
			promise.TextSize = UIKit.fitText(text, cfg.Amount, 14, size.X - 20)
			promise.TextColor3 = UIKit.hex((Theme.Daily.Eggs :: any)[egg].Rim)
		end
		title.Text = day
		title.TextSize = UIKit.fitText(day, cfg.Title, 14, size.X - 20)
		gold.Visible = today
		plain.Visible = not today
		tap.Visible = today
		rays.Visible = today
		if aura then
			aura:SetRunning(alive)
		end
		if today and beat.PlaybackState ~= Enum.PlaybackState.Playing then
			spin:Play()
			beat:Play()
		elseif not today then
			spin:Pause()
			beat:Cancel()
			pop.Scale = 1
		end
	end
	return card
end

function Screen.build(_ui: any): { Panel: UIKit.Panel }
	local look = if UIKit.isPhone() then Theme.Daily.Phone else Theme.Daily.Full
	local panel = UIKit.Panel({
		Name = MENU,
		Title = Strings.get("Daily.Title"),
		Icon = "Flame",
		Header = Theme.Headers.Daily,
		Size = look.Size,
		PhoneSize = look.Size,
	})
	local body = panel.Body
	local width = panel.Size.X - 32
	local height = panel.Size.Y - Theme.Panel.Header - Theme.Outline - 32
	local tall = height - look.Button - Theme.Button.Lip - look.Gap

	------------------------------------------------------------------------------------------------
	-- À gauche : la flamme

	local side = look.Side
	local well = UIKit.Well(body, "Flame", side.Width, tall, true)
	local rays = UIKit.burst(well, side.Flame * 1.7, side.FlameY, 0.55)
	rays.ZIndex = 2
	local flame = Icons.build("Flame", side.Flame) :: ImageLabel
	UIKit.center(flame, 0.5, side.FlameY)
	flame.ZIndex = 3
	flame.Parent = well
	local pop = Instance.new("UIScale")
	pop.Parent = flame
	-- Elle vit : un souffle lent, et elle penche un peu
	local breath = TweenService:Create(
		pop,
		TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Scale = 1.06 }
	)
	local sway = TweenService:Create(
		flame,
		TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Rotation = 3 }
	)

	local function text(name: string, size: number, y: number, color: string?): TextLabel
		local label = UIKit.chunkyLabel({
			Name = name,
			TextSize = size,
			Color = color,
			Size = UDim2.new(1, 0, 0, size + 8),
			Parent = well,
		})
		label.AnchorPoint = Vector2.new(0, 0.5)
		label.Position = UDim2.fromScale(0, y)
		label.ZIndex = 4
		return label
	end
	local number = text("Days", side.Number, side.NumberY)
	local unit = text("Unit", side.Unit, side.UnitY)
	local bonus = text("Bonus", side.Bonus, side.BonusY, Theme.Colors.Energy)
	local what = text("What", side.What, side.WhatY)
	local after = text("Next", side.Next, side.NextY, Theme.Daily.Soft)

	------------------------------------------------------------------------------------------------
	-- À droite : les prochains œufs, puis les grands

	local left = side.Width + look.Gap
	local wide = width - left
	local rule = UIKit.label({
		Name = "Rule",
		TextSize = look.Rule,
		Font = Theme.Fonts.Button,
		Size = UDim2.fromOffset(wide, look.Top),
		Parent = body,
	})
	rule.Position = UDim2.fromOffset(left, 0)

	local top = look.Top + look.Gap / 2
	local tallCard = (tall - top - look.Gap) / 2
	local function line(prefix: string, count: number, y: number, color: string): { Card }
		local size = Vector2.new((wide - look.Gap * (count - 1)) / count, tallCard)
		local cards = {}
		for index = 1, count do
			local at = Vector2.new(left + (index - 1) * (size.X + look.Gap), y)
			cards[index] = eggCard(body, `{prefix}{index}`, size, at, color, look.Card)
		end
		return cards
	end
	local days = line("Day", Daily.Upcoming, top, Theme.Daily.Next)
	local goals = line("Goal", #Daily.Goals, top + tallCard + look.Gap, Theme.Daily.Goal)

	------------------------------------------------------------------------------------------------
	-- Le bouton

	local button = UIKit.Button("buy", Strings.get("Daily.Claim"), width, look.Button)
	button.Root.Name = "Claim"
	button.Root.AnchorPoint = Vector2.new(0.5, 1) -- au survol, il grossit autant des deux côtés
	button.Root.Position = UDim2.fromScale(0.5, 1)
	button.Root.Parent = body

	local ready: boolean? = nil
	local function refresh()
		local view = DailyController:View()
		if not view then
			return
		end
		for index, card in days do
			local streak = view.Streak + index - 1
			local title = if index == 1 and view.Ready
				then Strings.get("Daily.Today")
				elseif index == (if view.Ready then 2 else 1) then Strings.get("Daily.Tomorrow")
				else Strings.get("Daily.Day", { n = streak })
			card.Set(DailyController:EggAt(streak).Id, title, index == 1 and view.Ready, index == 1)
		end
		local best = DataController:Get("Daily").Best
		for index, card in goals do
			local id = Daily.Goals[index]
			local streak = DailyMath.nextEgg(id, view.Streak, best, Daily.Eggs)
			card.Set(id, Strings.get("Daily.Day", { n = streak }), false, true)
		end

		number.Text = tostring(view.Lit)
		unit.Text = Strings.get(if view.Lit > 1 then "Daily.Days" else "Daily.OneDay")
		bonus.Text = DailyController:BonusText(view.Lit)
		what.Text = Strings.get("Daily.BonusText")
		what.TextSize = UIKit.fitText(what.Text, side.What, 14, side.Width - 24)
		local rise = DailyMath.nextBonus(view.Lit, Daily.Bonus)
		after.Text = if rise
			then Strings.get("Daily.NextBonus", { n = rise, bonus = DailyController:BonusText(rise) })
			else ""
		after.TextSize = UIKit.fitText(after.Text, side.Next, 14, side.Width - 24)
		rule.Text = if view.Lost > 0
			then Strings.get("Daily.Weaker", { n = view.Lost })
			else Strings.get("Daily.Rule", { n = Daily.Weaken })
		rule.TextSize = UIKit.fitText(rule.Text, look.Rule, 14, wide - 8)

		if not view.Ready then
			button:SetText(Strings.get("Daily.Wait", { time = clock(DailyController:TimeLeft() or 0) }))
		end
		if view.Ready ~= ready then
			ready = view.Ready
			-- Pas encore ravivée aujourd'hui : elle est ternie
			flame.ImageColor3 = if view.Ready then UIKit.hex(Theme.Daily.Dim) else Color3.new(1, 1, 1)
			rays.Visible = not view.Ready
			button:SetVariant(if view.Ready then "buy" else "idle")
			if view.Ready then
				button:SetText(Strings.get("Daily.Claim"))
			end
		end
	end

	local function claim()
		if DailyController:IsReady() then
			DailyController:Hatch(button.Root)
		else
			UIKit.shake(button.Root)
		end
	end
	button.Face.Activated:Connect(claim)
	days[1].Tap.Activated:Connect(claim)

	panel.OnOpen = function()
		refresh()
		flame.Rotation = -3
		breath:Play()
		sway:Play()
		task.spawn(function()
			while panel.IsOpen do
				task.wait(1)
				refresh()
			end
			-- Panneau fermé : plus rien ne tourne
			breath:Cancel()
			sway:Cancel()
			for _, list in { days, goals } do
				for _, card in list do
					card.Rest()
				end
			end
		end)
	end
	DataController.Changed:Connect(function(key: string)
		if key == "Daily" and panel.IsOpen then
			refresh()
		end
	end)

	return { Panel = panel }
end

return Screen
