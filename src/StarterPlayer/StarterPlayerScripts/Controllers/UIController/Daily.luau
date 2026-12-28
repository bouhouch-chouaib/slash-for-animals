--!strict
-- La flamme du jour (doc 04 §4.12) : en haut, sa flamme, ce qu'il doit faire et son bonus ; au milieu, la frise des jours,
-- dont la barre de feu se remplit (DailyTrack) ; en bas, le bouton qui ouvre l'œuf du jour, ou le temps jusqu'au prochain.
-- À l'ouverture, la flamme avance (il vient d'ouvrir son œuf) ou recule (jour raté) sous ses yeux. Mesures : Theme.Daily.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Daily = require(ReplicatedStorage.Config.Daily)
local Theme = require(ReplicatedStorage.Config.Theme)
local DailyMath = require(ReplicatedStorage.Shared.DailyMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DailyController = require(script.Parent.Parent.DailyController)
local DataController = require(script.Parent.Parent.DataController)
local DailyTrack = require(script.Parent.DailyTrack)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local EggAura = require(UI:WaitForChild("EggAura"))
local Icons = require(UI:WaitForChild("Icons"))
local UIKit = require(UI:WaitForChild("UIKit"))

local MENU = "Daily"

local Screen = {}

local function clock(seconds: number): string
	local whole = math.max(math.ceil(seconds), 0)
	return string.format("%02d:%02d:%02d", whole // 3600, whole // 60 % 60, whole % 60)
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

	------------------------------------------------------------------------------------------------
	-- En haut : la flamme et ses jours, ce qu'il doit faire, son bonus

	local top = look.Top
	local head = UIKit.frame(body, "Top", UDim2.new(1, 0, 0, top.Height))
	local holder = UIKit.frame(head, "Flame", UDim2.fromOffset(top.Flame, top.Flame))
	holder.AnchorPoint = Vector2.new(0, 0.5)
	holder.Position = UDim2.fromScale(0, 0.5)
	local embers = EggAura.attach(holder, Theme.Daily.Embers, 1, 3)
	local flame = Icons.build("Flame", top.Flame) :: ImageLabel
	UIKit.center(flame, 0.5, 0.5)
	flame.ZIndex = 2
	flame.Parent = holder
	local breathing = Instance.new("UIScale")
	breathing.Parent = flame
	-- Elle vit : un souffle lent, et elle penche un peu
	local breath = TweenService:Create(
		breathing,
		TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Scale = 1.06 }
	)
	local sway = TweenService:Create(
		flame,
		TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Rotation = 3 }
	)
	local function text(
		parent: Instance,
		name: string,
		size: number,
		y: number,
		left: number,
		color: string?
	): TextLabel
		local label = UIKit.chunkyLabel({
			Name = name,
			TextSize = size,
			Color = color,
			Size = UDim2.new(1, -left, 0, size + 8),
			XAlign = Enum.TextXAlignment.Left,
			Parent = parent,
		})
		label.AnchorPoint = Vector2.new(0, 0.5)
		label.Position = UDim2.new(0, left, y, 0)
		label.ZIndex = 4
		return label
	end
	local number = text(holder, "Number", top.Number, top.NumberY, 0)
	number.TextXAlignment = Enum.TextXAlignment.Center
	local bump = Instance.new("UIScale")
	bump.Parent = number

	local left = top.Flame + look.Gap
	local middle = width - left - top.Bonus.Width - look.Gap
	local title = text(head, "Title", top.Title, 0.32, left)
	local line = text(head, "Line", top.Line, 0.72, left, Theme.Colors.Energy)

	local cfg = top.Bonus
	local well = UIKit.Well(head, "Bonus", cfg.Width, top.Height, true)
	well.AnchorPoint = Vector2.new(1, 0)
	well.Position = UDim2.fromScale(1, 0)
	local inside = cfg.Icon * 1.75 + 26
	for index, name in { "Cash", "Range" } do
		local icon = Icons.build(name, cfg.Icon)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.new(0, 14 + (index - 1) * cfg.Icon * 0.78, 0.5, 0)
		icon.ZIndex = 5 - index
		icon.Parent = well
	end
	local whose = text(well, "Name", cfg.Title, 0.19, inside, Theme.Daily.Soft)
	local amount = text(well, "Amount", cfg.Amount, 0.51, inside, Theme.Colors.Energy)
	local pop = Instance.new("UIScale")
	pop.Parent = amount
	local what = text(well, "What", cfg.Text, 0.83, inside)
	what.Text = Strings.get("Daily.BonusText")
	what.TextSize = UIKit.fitText(what.Text, cfg.Text, 12, cfg.Width - inside - 12)

	------------------------------------------------------------------------------------------------
	-- La frise, la règle, le bouton

	local button = UIKit.Button("buy", Strings.get("Daily.Claim"), width, look.Button)
	local close: (() -> ())? = nil -- première ouverture : le bouton referme (« COMPRIS ! »)
	local function claim()
		if close then
			close()
		elseif DailyController:IsReady() then
			DailyController:Hatch(button.Root)
		else
			UIKit.shake(button.Root)
		end
	end
	local strip = UIKit.frame(body, "Strip", UDim2.fromOffset(width, look.Track.Height))
	strip.Position = UDim2.fromOffset(0, top.Height + look.Gap)
	local track = DailyTrack.build(strip, width, look.Track, claim)

	button.Root.Name = "Claim"
	button.Root.AnchorPoint = Vector2.new(0.5, 1) -- au survol, il grossit autant des deux côtés
	button.Root.Position = UDim2.fromScale(0.5, 1)
	button.Root.Parent = body
	button.Face.Activated:Connect(claim)
	local ruleText = Strings.get("Daily.Rule", { n = Daily.Weaken })
	local rule = UIKit.label({
		Name = "Rule",
		Text = ruleText,
		TextSize = UIKit.fitText(ruleText, look.Rule, 14, width - 20),
		Font = Theme.Fonts.Button,
		Size = UDim2.new(1, 0, 0, look.Rule + 4),
		Parent = body,
	})
	rule.AnchorPoint = Vector2.new(0, 1)
	rule.Position = UDim2.new(0, 0, 1, -(look.Button + Theme.Button.Lip + look.Gap / 2))

	------------------------------------------------------------------------------------------------

	local shown: number? = nil -- jours de flamme montrés la dernière fois
	local walking = false

	-- `lit` : jours à montrer, qui peuvent être ceux d'avant le trajet
	local function write(lit: number, ready: boolean, lost: boolean)
		number.Text = tostring(lit)
		title.Text = Strings.upper(Strings.get(if lit > 1 then "Daily.Days" else "Daily.OneDay"))
		title.TextSize = UIKit.fitText(title.Text, top.Title, 20, middle)
		local wait = DailyMath.untilBig(lit + 1, DataController:Get("Daily").Best, Daily.Eggs)
		line.Text = if not ready and lit <= 1
			then Strings.get(if lit == 0 then "Daily.DoLight" else "Daily.DoWaitFirst")
			elseif not ready then Strings.get(
				if wait == 0 then "Daily.DoWaitBig" else "Daily.DoWait",
				{ n = wait + 1 }
			)
			elseif lost then Strings.get("Daily.DoLost")
			else Strings.get("Daily.DoOpen", { n = lit + 1 })
		line.TextSize = UIKit.fitText(line.Text, top.Line, 14, middle)
		-- Jour 1 : pas encore de bonus, on montre celui de demain
		local later = not ready and lit <= 1
		whose.Text = Strings.get(if later then "Daily.Tomorrow" else "Daily.YourBonus")
		amount.Text = DailyController:BonusText(if later then 2 else lit)
		-- Pas encore ravivée aujourd'hui : elle est ternie
		flame.ImageColor3 = if ready or lit == 0 then UIKit.hex(Theme.Daily.Weak) else Color3.new(1, 1, 1)
		embers:SetRunning(panel.IsOpen and not ready and lit > 0)
	end

	local ready: boolean? = nil
	local function refresh()
		local view = DailyController:View()
		if not view or walking then
			return
		end
		if DailyController:IsLighting() then
			shown = 0
			close = function()
				panel:Close()
			end
			button:SetVariant("buy")
			button:SetText(Strings.get("Daily.GotIt"))
			ready = nil
		elseif not close and view.Ready ~= ready then
			ready = view.Ready
			button:SetVariant(if view.Ready then "buy" else "idle")
			button:SetText(Strings.get("Daily.Claim"))
		end
		if not view.Ready and not close then
			button:SetText(Strings.get("Daily.Wait", { time = clock(DailyController:TimeLeft() or 0) }))
		end
		local state = { Lit = view.Lit, Ready = view.Ready, Best = DataController:Get("Daily").Best }
		local before = shown or DailyController:LitBefore() or view.Lit + view.Lost
		shown = view.Lit
		if before == view.Lit then
			write(view.Lit, view.Ready, view.Lost > 0)
			track:Show(state)
			return
		end
		walking = true
		DailyController:SetWalking(true)
		write(before, view.Ready, view.Lost > 0)
		task.spawn(function()
			track:Walk(before, state, function()
				write(view.Lit, view.Ready, view.Lost > 0)
				UIKit.pulse(bump, 1.4)
				if view.Lit > before then
					UIKit.playSound("unlock_popup")
					if amount.Text ~= DailyController:BonusText(before) then
						UIKit.pulse(pop, 1.4)
					end
				end
			end)
			walking = false
			DailyController:SetWalking(false)
		end)
	end

	panel.OnOpen = function()
		flame.Rotation = -3
		breath:Play()
		sway:Play()
		track:SetRunning(true)
		refresh()
		if not walking and shown then
			track:Focus(shown, 0)
		end
		task.spawn(function()
			while panel.IsOpen do
				task.wait(1)
				refresh()
			end
		end)
	end
	panel.OnClose = function()
		close = nil
		breath:Cancel()
		sway:Cancel()
		embers:SetRunning(false)
		track:SetRunning(false)
	end
	DataController.Changed:Connect(function(key: string)
		if key == "Daily" and panel.IsOpen then
			refresh()
		end
	end)

	return { Panel = panel }
end

return Screen
