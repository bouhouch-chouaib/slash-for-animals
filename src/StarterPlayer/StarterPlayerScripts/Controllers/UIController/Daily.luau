--!strict
-- Récompenses du jour (doc 04 §4.12) : le calendrier des sept jours, six cases et le grand œuf du septième, puis le
-- bouton qui prend celle d'aujourd'hui. Une fois prise, le bouton compte le temps jusqu'à la prochaine.
-- Mesures : Theme.Daily.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local DailyConfig = require(ReplicatedStorage.Config.Daily)
local Products = require(ReplicatedStorage.Config.Products)
local Theme = require(ReplicatedStorage.Config.Theme)
local DailyMath = require(ReplicatedStorage.Shared.DailyMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local CatchController = require(script.Parent.Parent.CatchController)
local ChestController = require(script.Parent.Parent.ChestController)
local DailyController = require(script.Parent.Parent.DailyController)
local DataController = require(script.Parent.Parent.DataController)
local Actions = require(script.Parent.Actions)
local RewardValue = require(script.Parent.RewardValue)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local EggAura = require(UI:WaitForChild("EggAura"))
local FlyIcons = require(UI:WaitForChild("FlyIcons"))
local Format = require(UI:WaitForChild("Format"))
local Icons = require(UI:WaitForChild("Icons"))
local Preview = require(UI:WaitForChild("Preview"))
local UIKit = require(UI:WaitForChild("UIKit"))

local MENU = "Daily"
local DOUBLE_CLICK = 0.6 -- un deuxième clic aussitôt après la prise ne dit pas « déjà prise »

type Lot = { Icon: string, Text: string, Color: string, Counter: string? }
type Card = { Root: Frame, Tap: TextButton, Set: (state: string, lot: Lot) -> (), Rest: () -> () }
-- Image d'une case : l'icône du gain, ou la silhouette d'un œuf
type Picture = { Dim: (on: boolean) -> (), Run: (on: boolean) -> () }

local Screen = {}

-- Icône, texte et couleur d'un gain ; `Counter` : son compteur dans le HUD
local function lotOf(cash: number, range: number, lucky: number, boost: number, egg: string?): Lot
	local colors = Theme.Colors
	if lucky > 0 then
		return { Icon = "Clover", Text = Strings.get("Chest.LuckySlash", { n = lucky }), Color = colors.Energy }
	elseif boost > 0 then
		local text = Strings.get("Daily.Boost", { mult = Products.BoostMult, time = Format.duration(boost) })
		return { Icon = "GoldRange", Text = text, Color = colors.Energy }
	elseif range > 0 then
		local text = Strings.get("Chest.Range", { n = Format.number(range) })
		return { Icon = "Range", Text = text, Color = colors.Range, Counter = "Range" }
	elseif cash > 0 then
		return { Icon = "Cash", Text = Format.money(cash), Color = colors.Cash, Counter = "Cash" }
	end
	return { Icon = "Egg", Text = Strings.get(`Daily.Egg.{egg}`), Color = colors.Energy }
end

-- Ce que vaut la case aujourd'hui
local function preview(reward: any): Lot
	local cash, range = RewardValue.cash(reward), RewardValue.range(reward)
	return lotOf(cash, range, reward.LuckySlash or 0, reward.Boost or 0, reward.Egg)
end

-- Œuf surprise (Theme.Daily.Eggs) : silhouette en relief, « ? » et son aura. nil : modèle pas encore arrivé
local function eggPicture(holder: Frame, egg: string, size: number): Picture?
	local look = (Theme.Daily.Eggs :: any)[egg]
	local view = look and Preview.eggShadow(holder, look, size)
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
	return {
		Dim = function(on: boolean)
			view.Frame.ImageColor3 = if on then UIKit.hex(Theme.Daily.Dim) else Color3.new(1, 1, 1)
			mark.Visible = not on
		end,
		Run = function(on: boolean)
			aura:SetRunning(on)
		end,
	}
end

local function iconPicture(holder: Frame, name: string, size: number): Picture
	local icon = Icons.build(name, size) :: ImageLabel
	icon.Parent = holder
	return {
		Dim = function(on: boolean)
			icon.ImageColor3 = if on then UIKit.hex(Theme.Daily.Dim) else Color3.new(1, 1, 1)
		end,
		Run = function() end,
	}
end

local function clock(seconds: number): string
	local whole = math.max(math.floor(seconds), 0)
	return string.format("%02d:%02d:%02d", whole // 3600, whole // 60 % 60, whole % 60)
end

function Screen.build(ui: any): { Panel: UIKit.Panel }
	local look = if UIKit.isPhone() then Theme.Daily.Phone else Theme.Daily.Full
	local panel = UIKit.Panel({
		Name = MENU,
		Title = Strings.get("Daily.Title"),
		Icon = "Daily",
		Header = Theme.Headers.Daily,
		Size = look.Size,
		PhoneSize = look.Size,
	})
	local body = panel.Body
	local width = panel.Size.X - 32
	local height = panel.Size.Y - Theme.Panel.Header - Theme.Outline - 32
	local days = #DailyConfig.Days

	------------------------------------------------------------------------------------------------
	-- En haut : la série, et ce qui arrive si on rate un jour

	local streak = UIKit.chunkyLabel({
		Name = "Streak",
		TextSize = look.Streak,
		Color = Theme.Colors.Energy,
		XAlign = Enum.TextXAlignment.Left,
		Size = UDim2.fromOffset(width / 2, look.Top),
		Parent = body,
	})
	local rule = UIKit.label({
		Name = "Rule",
		TextSize = look.Rule,
		Font = Theme.Fonts.Button,
		XAlign = Enum.TextXAlignment.Right,
		Size = UDim2.fromOffset(width / 2, look.Top),
		Parent = body,
	})
	rule.Position = UDim2.fromOffset(width / 2, 0)

	------------------------------------------------------------------------------------------------
	-- Les cases

	local function dayCard(index: number, size: Vector2, at: Vector2, cfg: any): Card
		local root = UIKit.frame(body, `Day{index}`, UDim2.fromOffset(size.X, size.Y))
		root.Position = UDim2.fromOffset(at.X, at.Y)
		local dark = UIKit.Well(root, "Done", size.X, size.Y, true)
		local next = UIKit.Plate(root, "Next", size.X, size.Y, Theme.Daily.Next)
		local gold = UIKit.Plate(root, "Today", size.X, size.Y, Theme.Daily.Today)
		local rays = UIKit.burst(root, cfg.Icon * 1.6, cfg.IconY, 0.3)
		rays.ZIndex = 2

		local holder = UIKit.frame(root, "Icon", UDim2.fromOffset(cfg.Icon, cfg.Icon))
		UIKit.center(holder, 0.5, cfg.IconY)
		holder.ZIndex = 3
		local pop = Instance.new("UIScale")
		pop.Parent = holder
		local reward = DailyConfig.Days[index] :: any
		local picture: Picture? = nil
		if not reward.Egg then
			picture = iconPicture(holder, preview(reward).Icon, cfg.Icon)
		end
		local check = UIKit.checkMark(root, look.Check)
		UIKit.center(check, 0.5, cfg.IconY)
		check.ZIndex = 4
		local checkScale = Instance.new("UIScale")
		checkScale.Parent = check

		local title = UIKit.chunkyLabel({
			Name = "Title",
			TextSize = cfg.Title,
			Size = UDim2.new(1, 0, 0, cfg.Title + 8),
			Parent = root,
		})
		title.Position = UDim2.fromOffset(0, 8)
		title.ZIndex = 3
		local amount = UIKit.chunkyLabel({
			Name = "Amount",
			TextSize = cfg.Amount,
			Size = UDim2.new(1, 0, 0, cfg.Amount + 8),
			Parent = root,
		})
		amount.AnchorPoint = Vector2.new(0, 1)
		amount.Position = UDim2.new(0, 0, 1, -cfg.Bottom)
		amount.ZIndex = 3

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

		local shown = ""
		local card = { Root = root, Tap = tap } :: Card
		function card.Set(state: string, lot: Lot)
			amount.Text = lot.Text
			amount.TextSize = UIKit.fitText(lot.Text, cfg.Amount, 16, size.X - 24)
			local done, today = state == "done", state == "today"
			if not picture then
				picture = eggPicture(holder, reward.Egg, cfg.Icon)
				if picture then
					picture.Dim(done)
				end
			end
			if picture then
				picture.Run(not done)
			end
			if state == shown then
				return
			end
			dark.Visible = done
			gold.Visible = today
			next.Visible = not done and not today
			rays.Visible = today or index == days and not done
			check.Visible = done
			tap.Visible = today
			if picture then
				picture.Dim(done)
			end
			amount.TextColor3 = UIKit.hex(if done then Theme.Daily.Dim else Theme.Colors.WarmWhite)
			title.Text = if today
				then Strings.get("Daily.Today")
				elseif state == "tomorrow" then Strings.get("Daily.Tomorrow")
				else Strings.get("Daily.Day", { n = index })
			title.TextSize = UIKit.fitText(title.Text, cfg.Title, 16, size.X - 24)
			if rays.Visible then
				spin:Play()
			else
				spin:Pause()
			end
			if today then
				beat:Play()
			else
				beat:Cancel()
				pop.Scale = 1
			end
			-- Prise à l'instant : la coche se pose
			if done and shown == "today" then
				checkScale.Scale = 0
				UIKit.tween(checkScale, Theme.Motion.ToastIn, { Scale = 1 }, Enum.EasingStyle.Back)
			end
			shown = state
		end
		-- Panneau fermé : plus rien ne tourne
		function card.Rest()
			if picture then
				picture.Run(false)
			end
		end
		return card
	end

	local top = look.Top + look.Gap
	local cardsHeight = height - top - look.Button - Theme.Button.Lip - look.Gap
	local columns = look.Columns
	local lines = math.ceil((days - 1) / columns)
	local small = Vector2.new(
		(width - look.Big.Width - look.Gap * columns) / columns,
		(cardsHeight - look.Gap * (lines - 1)) / lines
	)
	local cards: { Card } = {}
	for index = 1, days - 1 do
		local column, line = (index - 1) % columns, (index - 1) // columns
		local at = Vector2.new(column * (small.X + look.Gap), top + line * (small.Y + look.Gap))
		cards[index] = dayCard(index, small, at, look.Card)
	end
	cards[days] =
		dayCard(days, Vector2.new(look.Big.Width, cardsHeight), Vector2.new(width - look.Big.Width, top), look.Big)
	local promise = UIKit.label({
		Name = "Promise",
		Text = Strings.get("Daily.EggText"),
		TextSize = look.Big.Text,
		Font = Theme.Fonts.Button,
		Size = UDim2.new(1, 0, 0, look.Big.Text + 8),
		Parent = cards[days].Root,
	})
	promise.AnchorPoint = Vector2.new(0, 1)
	promise.Position = UDim2.new(0, 0, 1, -14)
	promise.ZIndex = 3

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
		for index, card in cards do
			card.Set(DailyMath.card(view, index), preview(DailyConfig.Days[index]))
		end
		streak.Text = Strings.get("Daily.Streak", { n = view.Streak })
		rule.Text = Strings.get(if view.Slot == days and not view.Ready then "Daily.WeekDone" else "Daily.Rule")
		rule.TextSize = UIKit.fitText(rule.Text, look.Rule, 16, width / 2 - 8)
		if not view.Ready then
			button:SetText(Strings.get("Daily.Wait", { time = clock(DailyController:TimeLeft()) }))
		end
		if view.Ready ~= ready then
			ready = view.Ready
			button:SetVariant(if view.Ready then "buy" else "idle")
			if view.Ready then
				button:SetText(Strings.get("Daily.Claim"))
			end
		end
	end

	local claiming = false
	local function claim()
		if claiming then
			return
		end
		claiming = true
		local view = DailyController:View()
		local result = Actions.invoke("ClaimDaily")
		if not result.ok then
			Actions.refuse(result.reason, button.Root)
		elseif type(result.reward) == "table" and view then
			local gift = result.reward
			if gift.egg then
				ui:Close(MENU)
				ChestController:Hatch(gift.egg)
				CatchController:Present(gift.egg, "Daily.Hatched")
			else
				local lot = lotOf(gift.cash, gift.range, gift.luckySlash, gift.boost)
				local root = cards[view.Slot].Root
				UIKit.playSound("purchase_success")
				UIKit.Toast(lot.Text, "success", { Icon = lot.Icon, Detail = Strings.get("Daily.ComeBack") })
				FlyIcons.play(lot.Icon, root.AbsolutePosition + root.AbsoluteSize / 2, lot.Counter)
				task.wait(DOUBLE_CLICK)
			end
		end
		claiming = false
	end
	button.Face.Activated:Connect(claim)
	for _, card in cards do
		card.Tap.Activated:Connect(claim)
	end

	panel.OnOpen = function()
		refresh()
		task.spawn(function()
			while panel.IsOpen do
				task.wait(1)
				refresh()
			end
			for _, card in cards do
				card.Rest()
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
