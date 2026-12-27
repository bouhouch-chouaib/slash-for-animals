--!strict
-- « Glisse pour avancer » (Config/Tutorial.Stick) : au doigt, une copie claire du joystick de Roblox, posée sur lui
-- par-dessus l'ombre du tutoriel, avec la main qui le pousse vers le haut. Rien ne prend les appuis : le vrai joystick,
-- dessous, répond toujours. Le contrôleur la montre tant que le joueur n'a pas marché.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(ReplicatedStorage.Config.Theme)
local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local Strings = require(ReplicatedStorage.Shared.Strings)

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local UI = localPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Icons = require(UI:WaitForChild("Icons"))
local UIKit = require(UI:WaitForChild("UIKit"))

export type StickHint = {
	Set: (self: StickHint, shown: boolean) -> (),
}

local ORDER = 60 -- comme les textes du tutoriel : au-dessus de l'ombre (58)

local StickHint = {}

-- Le joystick de Roblox en ce moment ; nil s'il n'y en a pas (clavier, manette, autre réglage du joueur)
local function stickNow(): GuiObject?
	if UserInputService.PreferredInput ~= Enum.PreferredInput.Touch then
		return nil
	end
	local touch = playerGui:FindFirstChild("TouchGui")
	local controls = touch and touch:FindFirstChild("TouchControlFrame")
	if not controls then
		return nil
	end
	local dynamic = controls:FindFirstChild("DynamicThumbstickFrame")
	local stick = if dynamic then dynamic:FindFirstChild("ThumbstickStart") else nil
	local holder = dynamic
	if not stick then
		stick = controls:FindFirstChild("ThumbstickFrame")
		holder = stick
	end
	if stick and stick:IsA("GuiObject") and holder and holder:IsA("GuiObject") and holder.Visible then
		return stick
	end
	return nil
end

local function disc(parent: Instance, name: string, color: string, clear: number): Frame
	local frame = UIKit.frame(parent, name, UDim2.fromScale(1, 1), color)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.BackgroundTransparency = clear
	local corner = UIKit.corner(frame, 0)
	corner.CornerRadius = UDim.new(0.5, 0)
	return frame
end

function StickHint.new(): StickHint
	local cfg = Tutorial.Stick
	local hands = Tutorial.Hud.Hand
	local gui = UIKit.screen("TutorialStick", ORDER)
	gui.Enabled = false

	local root = UIKit.frame(gui, "Stick", UDim2.new())
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	local ring = disc(root, "Ring", Theme.Colors.WarmWhite, cfg.RingClear)
	UIKit.stroke(ring, cfg.Border, Theme.Colors.WarmWhite, true)
	local knob = disc(root, "Knob", Theme.Colors.Energy, 0)
	knob.Size = UDim2.fromScale(cfg.Knob, cfg.Knob)
	UIKit.stroke(knob, cfg.Border, nil, true)

	local hand = UIKit.frame(gui, "Hand", UDim2.fromOffset(hands.Size, hands.Size))
	hand.AnchorPoint = Vector2.new(hands.X, hands.Y) -- le bout de l'index est sur le joystick
	UIKit.autoScale(hand)
	Icons.build("Tap", hands.Size).Parent = hand

	local text = UIKit.frame(gui, "Text", UDim2.fromOffset(cfg.Text.Width, cfg.Text.Height))
	text.AnchorPoint = Vector2.new(0, 0.5)
	UIKit.autoScale(text, Theme.Design.PhoneText)
	local words, size = UIKit.fitName(Strings.get("Tutorial.Stick"), cfg.Text.Size, 24, cfg.Text.Width)
	UIKit.chunkyLabel({ Name = "Label", Text = words, TextSize = size, Parent = text })

	local wanted = false
	local width = 0 -- après le premier appui, Roblox réduit son joystick à rien au même endroit : on garde la plus grande
	RunService.RenderStepped:Connect(function()
		local stick = if wanted then stickNow() else nil
		if stick then
			width = math.max(width, stick.AbsoluteSize.X)
		end
		gui.Enabled = stick ~= nil and width > 0
		if not stick or width <= 0 then
			return
		end
		local center = stick.AbsolutePosition + stick.AbsoluteSize / 2 - gui.AbsolutePosition
		root.Position = UDim2.fromOffset(center.X, center.Y)
		root.Size = UDim2.fromOffset(width, width)
		-- Poussé vers le haut, tenu un instant, puis relâché : retour rapide au centre
		local u = (os.clock() / cfg.Seconds) % 1
		local push = if u < cfg.PushPart
			then math.sin(u / cfg.PushPart * math.pi / 2)
			else 1 - math.clamp((u - cfg.HoldPart) / (1 - cfg.HoldPart), 0, 1)
		local up = push * cfg.Travel * width
		knob.Position = UDim2.new(0.5, 0, 0.5, -up)
		hand.Position = UDim2.fromOffset(center.X, center.Y - up)
		text.Position = UDim2.fromOffset(center.X + width * cfg.Text.Beside, center.Y)
	end)

	local hint = {} :: StickHint
	function hint:Set(shown: boolean)
		wanted = shown
	end
	return hint
end

return StickHint
