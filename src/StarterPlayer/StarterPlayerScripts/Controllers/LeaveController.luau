--!strict
-- « YOU EARN MONEY WHILE OFFLINE » (doc 04 §4.9) : deux lignes arc-en-ciel, en haut et en bas de l'écran, tant que le
-- menu de Roblox est ouvert. C'est le seul signe qu'un joueur s'apprête à partir : un jeu ne peut rien afficher quand
-- la fenêtre se ferme. Un œuf l'attend demain (BaseEggController) : la ligne du haut le dit à la place. Le menu est toujours dessiné par-dessus ; les lignes passent au-dessus et au-dessous de lui.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Theme = require(ReplicatedStorage.Config.Theme)
local Strings = require(ReplicatedStorage.Shared.Strings)

local BaseEggController = require(script.Parent.BaseEggController)
local DataController = require(script.Parent.DataController)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

type Line = { Group: CanvasGroup, Scale: UIScale, Label: TextLabel, Gradient: UIGradient, Text: string, Width: number }

local LeaveController = {}

local gui: ScreenGui? = nil
local lines: { Line } = {}
local running: RBXScriptConnection? = nil
local serial = 0

-- Arc-en-ciel du rouge au violet, décalé de `shift` (en part du cercle des teintes)
local function rainbow(shift: number): ColorSequence
	local cfg = Theme.Leave
	local points = {}
	for index = 0, cfg.Keys do
		local t = index / cfg.Keys
		local color = Color3.fromHSV((t * cfg.Hues + shift) % 1, cfg.Saturation, 1)
		table.insert(points, ColorSequenceKeypoint.new(t, color))
	end
	return ColorSequence.new(points)
end

local function build(): ScreenGui
	if gui then
		return gui
	end
	local cfg = Theme.Leave
	local screen = UIKit.screen("LeaveMessage", cfg.Order)
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.Enabled = false

	for index, y in cfg.Lines do
		local group = Instance.new("CanvasGroup")
		group.Name = `Line{index}`
		group.BackgroundTransparency = 1
		group.AnchorPoint = Vector2.new(0.5, 0.5)
		group.Position = UDim2.fromScale(0.5, y)
		group.Parent = screen
		local scale = Instance.new("UIScale")
		scale.Parent = group
		local label = UIKit.label({
			Text = "",
			TextSize = cfg.TextSize,
			Font = Theme.Fonts.Button,
			Color = "#FFFFFF", -- le dégradé multiplie cette couleur
			Stroke = cfg.Stroke,
			Parent = group,
		})
		local gradient = Instance.new("UIGradient")
		gradient.Color = rainbow(0)
		gradient.Parent = label
		table.insert(lines, { Group = group, Scale = scale, Label = label, Gradient = gradient, Text = "", Width = 1 })
	end
	gui = screen
	return screen
end

local function write(item: Line, key: string)
	local text = Strings.upper(Strings.get(key))
	if text == item.Text then
		return
	end
	local cfg = Theme.Leave
	local _, width = UIKit.fitText(text, cfg.TextSize, cfg.TextSize, math.huge)
	item.Text = text
	item.Label.Text = text
	item.Width = width + cfg.Margin * 2
	item.Group.Size = UDim2.fromOffset(item.Width, cfg.TextSize + cfg.Margin * 2)
end

-- Les lignes suivent la largeur de l'écran, et respirent un peu
local function draw(elapsed: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local cfg = Theme.Leave
	local screen = camera.ViewportSize
	local breath = 1 + math.sin(elapsed * cfg.BeatSpeed) * cfg.Beat
	local colors = rainbow(-elapsed * cfg.Drift)
	for _, line in lines do
		local fit = math.min(screen.X * cfg.Width / line.Width, screen.Y * cfg.Height / cfg.TextSize)
		line.Scale.Scale = fit * breath
		line.Gradient.Color = colors
	end
end

local function show()
	if DataController:InTutorial() then
		return -- il apprend encore : une chose à la fois
	end
	serial += 1
	local screen = build()
	local egg = BaseEggController:TimeLeft()
	for index, item in lines do
		local first = if egg == 0 then "BaseEgg.LeaveReady" elseif egg then "BaseEgg.Leave" else "Offline.Leave"
		write(item, if index == 1 then first else "Offline.Leave")
	end
	screen.Enabled = true
	if running then
		running:Disconnect()
	end
	local start = os.clock()
	draw(0)
	running = RunService.RenderStepped:Connect(function()
		draw(os.clock() - start)
	end)
	for _, line in lines do
		line.Group.GroupTransparency = 1
		UIKit.tween(line.Group, Theme.Motion.Open, { GroupTransparency = 0 })
	end
end

local function hide()
	serial += 1
	local mine = serial
	for _, line in lines do
		UIKit.tween(line.Group, Theme.Motion.Close, { GroupTransparency = 1 })
	end
	task.delay(Theme.Motion.Close, function()
		if serial ~= mine then
			return
		end
		if running then
			running:Disconnect()
			running = nil
		end
		if gui then
			gui.Enabled = false
		end
	end)
end

function LeaveController:Init() end

function LeaveController:Start()
	GuiService.MenuOpened:Connect(show)
	GuiService.MenuClosed:Connect(hide)
	if GuiService.MenuIsOpen then
		show()
	end
end

return LeaveController
