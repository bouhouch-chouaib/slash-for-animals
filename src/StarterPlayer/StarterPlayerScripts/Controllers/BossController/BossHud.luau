--!strict
-- Écran du combat du boss : vie et temps en haut, gros mots au centre, QUITTER. Sur téléphone, deux gros boutons autour du bouton de
-- saut de Roblox, FRAPPER (à maintenir) et ROULER ; ailleurs, seule la roulade, avec sa touche et son temps de recharge.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Theme = require(ReplicatedStorage.Config.Theme)
local Strings = require(ReplicatedStorage.Shared.Strings)
local ScoreCard = require(script.Parent.ScoreCard)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local RoundButton = require(UI:WaitForChild("RoundButton"))
local UIKit = require(UI:WaitForChild("UIKit"))

export type Handlers = { Hold: (on: boolean) -> (), Roll: () -> (), Leave: () -> () }
export type Hud = {
	Show: (self: Hud, on: boolean) -> (),
	Title: (self: Hud, text: string) -> (), -- ce qu'on combat, au-dessus de la barre
	Health: (self: Hud, health: number, full: number, hot: boolean, text: string?) -> (), -- `text` : à la place du pourcentage
	Time: (self: Hud, seconds: number?) -> (),
	Waiting: (self: Hud, on: boolean) -> (), -- avant son entrée : ni nom ni vie, seulement le compte à rebours
	Cooldown: (self: Hud, share: number) -> (), -- 1 : la roulade est prête
	Call: (self: Hud, text: string, colorHex: string) -> (),
	Help: (self: Hud, wave: boolean) -> (), -- comment se battre : contre les monstres, ou contre le boss
	Score: (self: Hud, reward: ScoreCard.Reward) -> (), -- à la fin : son score et son œuf
}

local BossHud = {}

local cfg = Theme.Boss

local function roundText(button: RoundButton.RoundButton, look: any, text: string): TextLabel
	local label = UIKit.chunkyLabel({
		Name = "Text",
		Text = text,
		TextSize = UIKit.fitText(text, look.Text, 20, look.TextWidth),
		Size = UDim2.fromOffset(look.TextWidth, look.Text),
		Parent = button.Face,
	})
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.ZIndex = 4
	return label
end

local function pressed(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

function BossHud.new(handlers: Handlers): Hud
	local colors = Theme.Colors
	local gui = UIKit.screen("Boss", 8)
	gui.Enabled = false

	-- Vie : nom au-dessus, temps dessous
	local top = UIKit.frame(gui, "Top", UDim2.fromOffset(cfg.Bar.Width, cfg.Bar.Height * 3))
	top.AnchorPoint = Vector2.new(0.5, 0)
	top.Position = UDim2.new(0.5, 0, 0, 8)
	UIKit.autoScale(top)
	local bar = UIKit.GlossBar(cfg.Bar.Width, cfg.Bar.Height, cfg.Bar.Color)
	bar.Root.Position = UDim2.fromOffset(0, cfg.Bar.Name + 8)
	bar.Root.Parent = top
	local title = UIKit.chunkyLabel({
		Name = "Name",
		Text = Strings.get("Boss.Name"),
		TextSize = cfg.Bar.Name,
		Size = UDim2.new(1, 0, 0, cfg.Bar.Name),
		Parent = top,
	})
	local clock = UIKit.chunkyLabel({
		Name = "Time",
		TextSize = cfg.Bar.Time,
		Size = UDim2.new(1, 0, 0, cfg.Bar.Time),
		Parent = top,
	})
	local named = Strings.get("Boss.Name")
	local function waiting(on: boolean)
		bar.Root.Visible = not on
		title.Text = if on then Strings.get("Boss.Soon") else named
		clock.Position = UDim2.fromOffset(0, cfg.Bar.Name + (if on then 12 else cfg.Bar.Height + 24))
	end
	waiting(false)

	local leave = UIKit.Button("idle", Strings.get("Boss.Leave"), cfg.Leave.Width, cfg.Leave.Height)
	-- Dans un cadre : le bouton a déjà son échelle, celle de l'appui
	local corner = UIKit.frame(gui, "Corner", UDim2.fromOffset(0, 0))
	corner.Position = UDim2.fromOffset(cfg.Leave.X, cfg.Leave.Y)
	UIKit.autoScale(corner, cfg.Leave.Phone)
	leave.Root.Parent = corner
	leave.Face.Activated:Connect(handlers.Leave)

	-- Boutons, dans un cadre posé sur le bouton de saut de Roblox (sa taille change entre téléphone et tablette)
	local pad = UIKit.frame(gui, "Pad", UDim2.fromOffset(0, 0))
	pad.Position = UDim2.new(1, cfg.JumpAt[1], 1, cfg.JumpAt[2])
	local padScale = UIKit.autoScale(pad, cfg.Phone)
	local hit = RoundButton.new("Hit", cfg.Hit, colors.Slash)
	hit.Root.Position = UDim2.fromOffset(cfg.HitAt[1], cfg.HitAt[2])
	hit.Root.Parent = pad
	roundText(hit, cfg.Hit, Strings.get("Boss.Hit"))
	hit.Root.InputBegan:Connect(function(input: InputObject)
		if pressed(input) then
			hit.FaceScale.Scale = Theme.Motion.ClickScale
			handlers.Hold(true)
			-- Le doigt peut glisser hors du bouton : c'est quand il se lève que ça s'arrête
			local ended: RBXScriptConnection
			ended = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
				if
					input.UserInputState == Enum.UserInputState.End
					or input.UserInputState == Enum.UserInputState.Cancel
				then
					ended:Disconnect()
					hit.FaceScale.Scale = 1
					handlers.Hold(false)
				end
			end)
		end
	end)

	local bottom = UIKit.frame(gui, "Bottom", UDim2.fromOffset(0, 0))
	bottom.AnchorPoint = Vector2.new(0.5, 1)
	bottom.Position = UDim2.fromScale(0.5, 1)
	UIKit.autoScale(bottom)
	local roll = RoundButton.new("Roll", cfg.Roll, Theme.Buttons.equipped.Fill)
	local rollText = roundText(roll, cfg.Roll, Strings.get("Boss.Roll"))
	local key = UIKit.frame(roll.Root, "Key", UDim2.fromOffset(50, 50), colors.PanelBody)
	key.AnchorPoint = Vector2.new(0.5, 0.5)
	key.Position = UDim2.fromScale(0.5, 0)
	key.ZIndex = 6
	UIKit.corner(key, Theme.Corner.Button)
	UIKit.stroke(key, 3, nil, true)
	local keyLabel = UIKit.label({ TextSize = 32, Parent = key })
	roll.Root.InputBegan:Connect(function(input: InputObject)
		if pressed(input) then
			handlers.Roll()
		end
	end)

	-- Le bouton de saut arrive avec les commandes tactiles, et bouge avec l'écran. Celui de la tablette est bien plus
	-- gros : FRAPPER au-dessus et ROULER à gauche s'écartent de son rayon
	local followed: Instance? = nil
	local function followJump()
		local touch = gui.Parent and gui.Parent:FindFirstChild("TouchGui")
		local button = touch and touch:FindFirstChild("JumpButton", true)
		if not button or not button:IsA("GuiObject") then
			return
		end
		local function place()
			local at = button.AbsolutePosition + button.AbsoluteSize / 2 - gui.AbsolutePosition
			if button.AbsoluteSize.X > 0 then
				pad.Position = UDim2.fromOffset(at.X, at.Y)
				local radius = button.AbsoluteSize.X / 2 / padScale.Scale
				hit.Root.Position = UDim2.fromOffset(cfg.HitAt[1], cfg.HitAt[2] - radius)
				if roll.Root.Parent == pad then
					roll.Root.Position = UDim2.fromOffset(cfg.RollAt[1] - radius, cfg.RollAt[2])
				end
			end
		end
		if followed ~= button then
			followed = button
			button:GetPropertyChangedSignal("AbsolutePosition"):Connect(place)
			button:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
			padScale:GetPropertyChangedSignal("Scale"):Connect(place)
		end
		place()
	end

	local function layout()
		local input = UserInputService.PreferredInput
		local touch = input == Enum.PreferredInput.Touch
		hit.Root.Visible = touch
		key.Visible = not touch
		roll.Root.Parent = if touch then pad else bottom
		roll.Root.Position = if touch
			then UDim2.fromOffset(cfg.RollAt[1], cfg.RollAt[2])
			else UDim2.fromOffset(0, cfg.KeyboardY)
		-- La lettre écrite sur le clavier du joueur : « A » en AZERTY
		local letter = UserInputService:GetStringForKeyCode(Enum.KeyCode.Q)
		keyLabel.Text = if input == Enum.PreferredInput.Gamepad then "B" elseif letter ~= "" then letter else "Q"
		if touch then
			followJump()
		end
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
	layout()

	-- Le cadre suit l'écran, le texte grossit autour de son centre
	local callFrame = UIKit.frame(gui, "CallFrame", UDim2.fromOffset(1400, cfg.Call.Size * 1.3))
	callFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	callFrame.Position = UDim2.fromScale(0.5, cfg.Call.Y)
	UIKit.autoScale(callFrame)
	local call = UIKit.chunkyLabel({
		Name = "Call",
		TextSize = cfg.Call.Size,
		Size = UDim2.fromScale(1, 1),
		Parent = callFrame,
	})
	call.AnchorPoint = Vector2.new(0.5, 0.5)
	call.Position = UDim2.fromScale(0.5, 0.5)
	call.Visible = false
	local pop = Instance.new("UIScale")
	pop.Parent = call
	local callSerial = 0

	local help = UIKit.label({
		Name = "Help",
		TextSize = cfg.Help.Size,
		Size = UDim2.fromOffset(1500, cfg.Help.Size * 1.4),
		Parent = gui,
	})
	help.AnchorPoint = Vector2.new(0.5, 0.5)
	help.Position = UDim2.fromScale(0.5, cfg.Help.Y)
	help.Visible = false
	UIKit.autoScale(help, cfg.Help.Phone)

	local shownShare, shownHot, shownTime, shownWait = 1, false, "", false
	local shownLife, shownText = -1, ""
	local helpSerial = 0
	local hideScore: (() -> ())? = nil
	local hud = {} :: Hud
	function hud:Show(on: boolean)
		gui.Enabled = on
		if on then
			followJump()
		end
		-- Les boutons reviennent, le score s'en va
		pad.Visible, bottom.Visible = true, true
		if hideScore then
			hideScore()
			hideScore = nil
		end
		call.Visible = false
		help.Visible = false
	end
	function hud:Title(text: string)
		named = text
		if not shownWait then
			title.Text = text
		end
	end
	function hud:Health(health: number, full: number, hot: boolean, text: string?)
		if hot ~= shownHot then
			shownHot = hot
			bar:Paint(if hot then cfg.Bar.Hot else cfg.Bar.Color)
		end
		local share = if full > 0 then health / full else 1
		local label = text or `{math.ceil(share * 100)}%`
		if share ~= shownLife or label ~= shownText then
			shownLife, shownText = share, label
			bar:Set(share, 1, label)
		end
	end
	function hud:Time(seconds: number?)
		local text = ""
		if seconds then
			local left = math.max(math.ceil(seconds), 0)
			text = string.format("%d:%02d", left // 60, left % 60)
		end
		if text ~= shownTime then
			shownTime = text
			clock.Text = text
		end
	end
	function hud:Waiting(on: boolean)
		if on ~= shownWait then
			shownWait = on
			waiting(on)
		end
	end
	function hud:Cooldown(share: number)
		if share == shownShare then
			return
		end
		if share >= 1 then
			UIKit.pulse(roll.FaceScale)
		end
		shownShare = share
		roll:SetTime(share)
		rollText.TextColor3 = UIKit.hex(if share >= 1 then colors.WarmWhite else Theme.Buttons.equip.Fill)
	end
	function hud:Call(text: string, colorHex: string)
		callSerial += 1
		local turn = callSerial
		call.Text = text
		call.TextColor3 = UIKit.hex(colorHex)
		call.Visible = true
		UIKit.pulse(pop, 1.35)
		task.delay(cfg.Call.Seconds, function()
			if callSerial == turn then
				call.Visible = false
			end
		end)
	end
	function hud:Score(reward: ScoreCard.Reward)
		if hideScore then
			hideScore()
		end
		-- Plus rien à frapper : la place est pour le score
		pad.Visible, bottom.Visible, help.Visible = false, false, false
		hideScore = ScoreCard.show(gui, reward)
	end
	function hud:Help(wave: boolean)
		helpSerial += 1
		local turn = helpSerial
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		local line = if wave then "Boss.HelpWave" else "Boss.Help"
		help.Text = Strings.get(if touch then `{line}Pad` else line)
		help.Visible = true
		task.delay(cfg.Help.Seconds, function()
			if helpSerial == turn then
				help.Visible = false
			end
		end)
	end
	return hud
end

return BossHud
