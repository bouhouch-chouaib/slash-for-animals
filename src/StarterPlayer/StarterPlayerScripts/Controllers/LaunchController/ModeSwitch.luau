--!strict
-- Choix du mode sur la plateforme (doc 04 §5), à droite de la jauge : LANCER et SNIPER l'un sous
-- l'autre dans un cadre encre, une pastille bleue glisse sous le mode choisi.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Launch = require(ReplicatedStorage.Config.Launch)
local Theme = require(ReplicatedStorage.Config.Theme)
local Strings = require(ReplicatedStorage.Shared.Strings)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Icons = require(UI:WaitForChild("Icons"))
local UIKit = require(UI:WaitForChild("UIKit"))

export type ModeSwitch = {
	Root: Frame,
	Set: (self: ModeSwitch, mode: string) -> (),
}

type Row = { Icon: ImageLabel?, Label: TextLabel, Y: number }

local MODES = { "Throw", "Sniper" }

local ModeSwitch = {}

function ModeSwitch.new(parent: Instance, onMode: (mode: string) -> ()): ModeSwitch
	local cfg = Theme.ModeSwitch
	local root = UIKit.frame(
		parent,
		"Modes",
		UDim2.fromOffset(cfg.Width, cfg.Row * #MODES + cfg.Pad * (#MODES + 1)),
		Theme.Colors.Ink
	)
	root.BackgroundTransparency = Theme.Glass.Float
	root.AnchorPoint = Vector2.new(1, 0.5)
	root.Active = true -- un clic entre deux lignes ne lance pas
	UIKit.corner(root, cfg.Radius)
	UIKit.stroke(root, Theme.Outline, nil, true)
	UIKit.autoScale(root, cfg.PhoneFactor)

	local pill = UIKit.frame(root, "Pill", UDim2.new(1, -cfg.Pad * 2, 0, cfg.Row), "#FFFFFF")
	pill.Position = UDim2.fromOffset(cfg.Pad, cfg.Pad)
	UIKit.corner(pill, cfg.Radius - cfg.Pad / 2)
	UIKit.stroke(pill, Theme.Outline, nil, true)
	UIKit.gradient(pill, cfg.Pill)
	local pop = Instance.new("UIScale")
	pop.Parent = pill

	local rows: { [string]: Row } = {}
	for index, mode in MODES do
		local y = cfg.Pad + (index - 1) * (cfg.Row + cfg.Pad)
		local button = Instance.new("TextButton")
		button.Name = mode
		button.BackgroundTransparency = 1
		button.AutoButtonColor = false
		button.Text = ""
		button.Size = UDim2.new(1, -cfg.Pad * 2, 0, cfg.Row)
		button.Position = UDim2.fromOffset(cfg.Pad, y)
		button.ZIndex = 2
		button.Parent = root
		button.MouseEnter:Connect(function()
			UIKit.playSound("ui_hover")
		end)
		button.Activated:Connect(function()
			onMode(mode)
		end)

		local icon = Icons.build(`Mode{mode}`, cfg.Icon)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.new(0, 18, 0.5, 0)
		icon.Parent = button
		local text = Strings.get(`Mode.{mode}`)
		if not Launch.Modes[mode] then
			text = `{text} ({Strings.get("Launch.Soon")})` -- mode pas encore ouvert
		end
		local label = UIKit.label({
			Name = "Text",
			Text = text,
			Font = Theme.Fonts.Button,
			TextSize = cfg.TextSize,
			XAlign = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, -cfg.Icon - 34, 1, 0),
			Parent = button,
		})
		label.Position = UDim2.fromOffset(cfg.Icon + 32, 0)
		rows[mode] = { Icon = if icon:IsA("ImageLabel") then icon else nil, Label = label, Y = y }
	end

	local switch = { Root = root } :: ModeSwitch
	local current: string? = nil

	function switch:Set(mode: string)
		if mode == current or not rows[mode] then
			return
		end
		local first = current == nil
		current = mode
		for name, row in rows do
			local chosen = name == mode
			row.Label.TextColor3 = UIKit.hex(if chosen then Theme.Colors.WarmWhite else cfg.Idle)
			if row.Icon then
				row.Icon.ImageColor3 = UIKit.hex(if chosen then Theme.Colors.Ink else cfg.Idle)
			end
		end
		local goal = UDim2.fromOffset(cfg.Pad, rows[mode].Y)
		if first then
			pill.Position = goal
		else
			UIKit.tween(pill, cfg.SlideSeconds, { Position = goal }, Enum.EasingStyle.Back)
			UIKit.pulse(pop, 1.05)
		end
	end

	return switch
end

return ModeSwitch
