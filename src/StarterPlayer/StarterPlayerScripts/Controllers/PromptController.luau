--!strict
-- Affichage des ProximityPrompt du jeu (Style = Custom) : touche + action, aux couleurs du jeu,
-- à la place de l'UI Roblox par défaut. Le prompt lui-même est créé par le contrôleur qui s'en
-- sert (TrainingController…) ; ici on ne fait que le dessiner. Cliquable à la souris et au doigt.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Theme = require(ReplicatedStorage.Config.Theme)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

local HEIGHT = 64
local KEY_SIZE = 48

local PromptController = {}

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui

local function keyText(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType): string?
	if inputType == Enum.ProximityPromptInputType.Touch then
		return nil -- au doigt, on tape le bandeau
	end
	if inputType == Enum.ProximityPromptInputType.Gamepad then
		return string.gsub(prompt.GamepadKeyCode.Name, "Button", "")
	end
	local text = UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode)
	return if text ~= "" then text else prompt.KeyboardKeyCode.Name
end

local function show(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType)
	if prompt.Style ~= Enum.ProximityPromptStyle.Custom then
		return
	end
	local adornee = prompt.Parent
	if not adornee then
		return
	end

	local gui = Instance.new("BillboardGui")
	gui.Name = "Prompt"
	gui.Adornee = adornee
	gui.AlwaysOnTop = true
	gui.Active = true
	gui.LightInfluence = 0
	gui.Size = UDim2.fromOffset(360, HEIGHT + 30)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 1, 0)
	gui.ResetOnSpawn = false

	-- Deux étages : `holder` porte le pop d'apparition, `pill` l'échelle de l'écran
	local holder = UIKit.frame(gui, "Holder", UDim2.fromScale(1, 1))
	local pop = Instance.new("UIScale")
	pop.Name = "Pop"
	pop.Scale = 0.5
	pop.Parent = holder

	local pill = Instance.new("TextButton")
	pill.Name = "Pill"
	pill.Text = ""
	pill.AutoButtonColor = false
	pill.AnchorPoint = Vector2.new(0.5, 0.5)
	pill.Position = UDim2.fromScale(0.5, 0.5)
	pill.Size = UDim2.fromOffset(0, HEIGHT)
	pill.AutomaticSize = Enum.AutomaticSize.X
	pill.BackgroundColor3 = UIKit.hex(Theme.Colors.PanelBody)
	pill.BackgroundTransparency = Theme.Glass.Float
	pill.BorderSizePixel = 0
	pill.Parent = holder
	UIKit.corner(pill, Theme.Corner.Tile)
	UIKit.stroke(pill, 3, nil, true)
	UIKit.autoScale(pill)

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 10)
	padding.PaddingRight = UDim.new(0, 20)
	padding.Parent = pill
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 12)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = pill

	local key = keyText(prompt, inputType)
	if key then
		local keyFrame = UIKit.frame(pill, "Key", UDim2.fromOffset(KEY_SIZE, KEY_SIZE), Theme.Colors.Slash)
		keyFrame.LayoutOrder = 1
		UIKit.corner(keyFrame, Theme.Corner.Button)
		UIKit.stroke(keyFrame, 3, nil, true)
		UIKit.label({ Text = key, TextSize = 30, Parent = keyFrame })
	else
		padding.PaddingLeft = UDim.new(0, 20)
	end

	local action = UIKit.label({
		Name = "Action",
		Text = prompt.ActionText,
		TextSize = 32,
		Size = UDim2.fromOffset(0, HEIGHT),
	})
	action.AutomaticSize = Enum.AutomaticSize.X
	action.LayoutOrder = 2
	action.Parent = pill

	local connections = {}
	table.insert(
		connections,
		prompt:GetPropertyChangedSignal("ActionText"):Connect(function()
			action.Text = prompt.ActionText
		end)
	)
	table.insert(
		connections,
		pill.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				prompt:InputHoldBegin()
			end
		end)
	)
	table.insert(
		connections,
		pill.InputEnded:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				prompt:InputHoldEnd()
			end
		end)
	)

	-- Apparition : pop
	gui.Parent = playerGui
	UIKit.tween(pop, Theme.Motion.Open, { Scale = 1 }, Enum.EasingStyle.Back)

	prompt.PromptHidden:Wait()
	for _, connection in connections do
		connection:Disconnect()
	end
	UIKit.tween(pop, Theme.Motion.Close, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.wait(Theme.Motion.Close)
	gui:Destroy()
end

function PromptController:Start()
	ProximityPromptService.PromptShown:Connect(function(prompt, inputType)
		show(prompt, inputType)
	end)
end

return PromptController
