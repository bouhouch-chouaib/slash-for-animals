--!strict
-- Événements météo à l'écran (doc 04 §3) : compte à rebours en bas à droite, titre plein écran au début d'un
-- événement, éclair du changement de ciel. L'affiche du lobby est dans EventBoard. Mesures : Theme.Weather.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Config.Theme)
local Weather = require(ReplicatedStorage.Config.Weather)
local WeatherDecor = require(ReplicatedStorage.Config.WeatherDecor)
local Strings = require(ReplicatedStorage.Shared.Strings)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))
local Icons = require(UI:WaitForChild("Icons"))

local EventBoard = require(script.Parent.EventBoard)

local EDGE_X = Theme.Hud.Edge / Theme.Design.Width
local EDGE_Y = Theme.Hud.Edge / Theme.Design.Height
local BANNER_ORDER = 40
local FLASH_ORDER = 5 -- sous le HUD : l'éclair vient du ciel

export type State = EventBoard.State

local Hud = {}

local cfg = Theme.Weather
local timer: Frame
local timerIcon: GuiObject? = nil
local timerTime: TextLabel
local timerName: TextLabel
local timerScale: UIScale
local banner: ScreenGui? = nil
local shownKey = ""

local function clockText(seconds: number): string
	local left = math.max(math.ceil(seconds), 0)
	return string.format("%d:%02d", left // 60, left % 60)
end

-- Éclair plein écran ; `atWhite` est appelé quand il couvre tout : le ciel change dessous
function Hud.flash(hex: string, atWhite: () -> ())
	local seconds = WeatherDecor.FlashSeconds
	local gui = UIKit.screen("WeatherFlash", FLASH_ORDER)
	UIKit.bleed(gui)
	local sheet = UIKit.cover(gui, "Sheet", hex)
	sheet.BackgroundTransparency = 1
	UIKit.tween(sheet, seconds.In, { BackgroundTransparency = 0 })
	task.delay(seconds.In, function()
		atWhite()
		UIKit.tween(sheet, seconds.Out, { BackgroundTransparency = 1 })
		task.wait(seconds.Out)
		gui:Destroy()
	end)
end

-- Titre de l'événement : bande à ses couleurs en travers de l'écran, icône au-dessus
function Hud.announce(id: string)
	if banner then
		banner:Destroy()
	end
	local look, event = cfg.Banner, Weather.ById[id]
	local motion = Theme.Motion
	local gui = UIKit.screen("WeatherBanner", BANNER_ORDER)
	UIKit.bleed(gui)
	banner = gui
	local root = UIKit.frame(gui, "Root", UDim2.fromOffset(Theme.Design.Width, look.Band))
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, look.Y)
	UIKit.autoScale(root)

	-- Bande plus large que l'écran, fondue aux deux bouts
	local band = UIKit.frame(root, "Band", UDim2.fromScale(1.3, 0), "#FFFFFF")
	band.AnchorPoint = Vector2.new(0.5, 0.5)
	band.Position = UDim2.fromScale(0.5, 0.5)
	local paint = UIKit.gradient(band, { event.Colors.Dark, event.Colors.Main, event.Colors.Dark }, 0)
	paint.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.28, 0.15),
		NumberSequenceKeypoint.new(0.72, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})

	local content = UIKit.frame(root, "Content", UDim2.fromScale(1, 1))
	content.AnchorPoint = Vector2.new(0.5, 0.5)
	content.Position = UDim2.fromScale(0.5, 0.5)
	local pop = Instance.new("UIScale")
	pop.Scale = 0
	pop.Parent = content
	local icon = Icons.build(`Weather{id}`, look.Icon)
	icon.AnchorPoint = Vector2.new(0.5, 1)
	icon.Position = UDim2.new(0.5, 0, 0, 62)
	icon.ZIndex = 3
	icon.Parent = content
	local over = UIKit.chunkyLabel({
		Name = "Over",
		Text = Strings.get("Weather.Event"),
		TextSize = look.Over,
		Color = event.Colors.Light,
		Size = UDim2.new(1, 0, 0, look.Over * 1.2),
		Parent = content,
	})
	over.Position = UDim2.fromOffset(0, 44)
	local title = UIKit.label({
		Name = "Title",
		Text = Strings.get(`Weather.{id}`),
		Title = true,
		TextSize = look.Title,
		Stroke = 8,
		Size = UDim2.new(1, 0, 0, look.Title),
		Parent = content,
	})
	title.Position = UDim2.fromOffset(0, 88)
	local detail = UIKit.chunkyLabel({
		Name = "Detail",
		Text = Strings.get(`Weather.{id}.Detail`),
		TextSize = look.Detail,
		Size = UDim2.new(1, 0, 0, look.Detail * 1.2),
		Parent = content,
	})
	detail.Position = UDim2.fromOffset(0, 192)

	UIKit.tween(band, motion.Open, { Size = UDim2.fromScale(1.3, 1) }, Enum.EasingStyle.Back)
	task.delay(0.08, function()
		UIKit.tween(pop, motion.Open * 1.5, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	task.delay(look.Seconds, function()
		UIKit.tween(pop, motion.Close, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		UIKit.tween(band, motion.Close, { Size = UDim2.fromScale(1.3, 0) })
		task.wait(motion.Close + 0.05)
		gui:Destroy()
		if banner == gui then
			banner = nil
		end
	end)
end

function Hud.hideAnnounce()
	if banner then
		banner:Destroy()
		banner = nil
	end
end

----------------------------------------------------------------------------------------------------

function Hud.start()
	local look = cfg.Timer
	local phone = UIKit.isPhone()
	local gui = UIKit.screen("WeatherHud", 10)
	timer = UIKit.frame(gui, "Timer", UDim2.fromOffset(look.Width, look.Height))
	timer.AnchorPoint = Vector2.new(1, if phone then 0 else 1)
	timer.Position = UDim2.fromScale(1 - EDGE_X, if phone then cfg.TimerPhoneY else 1 - EDGE_Y)
	UIKit.autoScale(timer)
	local pop = UIKit.frame(timer, "Pop", UDim2.fromScale(1, 1))
	pop.AnchorPoint = Vector2.new(1, 0.5)
	pop.Position = UDim2.fromScale(1, 0.5)
	timerScale = Instance.new("UIScale")
	timerScale.Parent = pop
	timerTime = UIKit.chunkyLabel({
		Name = "Time",
		Text = "",
		TextSize = look.Time,
		XAlign = Enum.TextXAlignment.Right,
		Size = UDim2.new(1, 0, 0, look.Time),
		Parent = pop,
	})
	timerName = UIKit.chunkyLabel({
		Name = "Name",
		Text = "",
		TextSize = look.Name,
		XAlign = Enum.TextXAlignment.Right,
		Size = UDim2.new(1, 0, 0, look.Name * 1.2),
		Parent = pop,
	})
	timerName.Position = UDim2.new(0, 0, 1, -look.Name * 1.2)
	task.spawn(EventBoard.start)
end

function Hud.setVisible(visible: boolean)
	timer.Visible = visible
end

-- À chaque seconde : compte à rebours de l'événement, ou du prochain
function Hud.update(state: State, now: number)
	local look = cfg.Timer
	local event = state.Event
	local left = (if event then state.EndsAt else state.NextAt) - now
	local key = event or `-{state.Next}`
	if key ~= shownKey then
		shownKey = key
		if timerIcon then
			timerIcon:Destroy()
		end
		local size = if event then look.Icon else look.CalmIcon
		local icon = Icons.build(`Weather{event or state.Next}`, size)
		icon.AnchorPoint = Vector2.new(1, 0.5)
		icon.Parent = timerTime.Parent
		timerIcon = icon
		timerTime.TextSize = if event then look.Time else look.Calm * 1.25
		timerTime.TextColor3 = UIKit.hex(if event then Weather.ById[event].Colors.Light else Theme.Colors.WarmWhite)
		timerTime.Position = UDim2.fromOffset(0, if event then 4 else look.Height - look.Time - look.Name * 1.2 + 6)
		timerName.Text = Strings.get(if event then `Weather.{event}` else "Weather.Next")
		timerScale.Scale = 1
	end
	timerTime.Text = clockText(left)
	local hurry = event ~= nil and left <= look.Hurry
	if hurry then
		UIKit.pulse(timerScale)
	end
	if timerIcon then
		-- L'icône reste collée au temps, dont la largeur change
		local _, width = UIKit.fitText(timerTime.Text, timerTime.TextSize, timerTime.TextSize, math.huge)
		timerIcon.Position = UDim2.new(1, -width - 12, 0, timerTime.Position.Y.Offset + look.Time / 2)
	end
	EventBoard.update(state, left)
end

return Hud
