--!strict
-- Paramètres (doc 04 §4.7) : curseur « Distance visée » (MIN → MAX) avec le biome atteint et un
-- bouton MAX, effets sonores, musique, petits animaux. Chaque réglage est envoyé au serveur, qui le vérifie.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Launch = require(ReplicatedStorage.Config.Launch)
local Theme = require(ReplicatedStorage.Config.Theme)
local Zones = require(ReplicatedStorage.Config.Zones)
local LaneMath = require(ReplicatedStorage.Shared.LaneMath)
local ShopMath = require(ReplicatedStorage.Shared.ShopMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.Parent.DataController)
local Actions = require(script.Parent.Actions)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))
local Icons = require(UI:WaitForChild("Icons"))

local PANEL = Vector2.new(580, 486)
local TRACK_HEIGHT = 26
local KNOB = 42
local LAST_ZONE = Zones.lastPlayableIndex()

local SettingsScreen = {}

function SettingsScreen.build(_ui: any): { Panel: UIKit.Panel }
	local panel = UIKit.Panel({
		Name = "Settings",
		Title = Strings.get("Settings.Title"),
		Icon = "Settings",
		Header = Theme.Headers.Settings,
		Size = PANEL,
	})
	local body = panel.Body
	local width = PANEL.X - 32
	local steps = Launch.TargetDistance.Steps
	local minimum = Launch.TargetDistance.Min

	local function setting(key: string): any
		local settings = DataController:Get("Settings")
		return if type(settings) == "table" then settings[key] else nil
	end

	----------------------------------------------------------------------------------------------
	-- Distance visée

	local icon = Icons.build("Range", 34)
	icon.Position = UDim2.fromOffset(0, 2)
	icon.Parent = body
	local aimLabel = UIKit.label({
		Name = "Aim",
		Text = Strings.get("Settings.Aim"),
		TextSize = 24,
		XAlign = Enum.TextXAlignment.Left,
		Size = UDim2.fromOffset(340, 34),
		Parent = body,
	})
	aimLabel.Position = UDim2.fromOffset(44, 2)
	local percent = UIKit.label({
		Name = "Percent",
		TextSize = 26,
		Color = Theme.Colors.Range,
		XAlign = Enum.TextXAlignment.Right,
		Size = UDim2.fromOffset(140, 34),
		Parent = body,
	})
	percent.Position = UDim2.fromOffset(width - 140, 2)

	local track = Instance.new("TextButton")
	track.Name = "Track"
	track.Text = ""
	track.AutoButtonColor = false
	track.BorderSizePixel = 0
	track.BackgroundColor3 = UIKit.hex(Theme.Colors.Track)
	track.Size = UDim2.fromOffset(width - KNOB, TRACK_HEIGHT)
	track.Position = UDim2.fromOffset(KNOB / 2, 58)
	track.Parent = body
	UIKit.corner(track, 999)
	UIKit.stroke(track, Theme.Outline, nil, true)
	local fill = UIKit.frame(track, "Fill", UDim2.fromScale(1, 1), "#FFFFFF")
	UIKit.corner(fill, 999)
	local rangeColor = UIKit.hex(Theme.Colors.Range)
	UIKit.gradient(fill, {
		rangeColor:Lerp(Color3.new(1, 1, 1), Theme.Button.GradientTop):ToHex(),
		rangeColor:Lerp(Color3.new(0, 0, 0), Theme.Button.GradientBottom):ToHex(),
	})
	local knob = UIKit.frame(track, "Knob", UDim2.fromOffset(KNOB, KNOB), "#FFFFFF")
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Position = UDim2.fromScale(1, 0.5)
	knob.ZIndex = 2
	UIKit.corner(knob, KNOB)
	UIKit.stroke(knob, Theme.Outline, nil, true)
	local white = UIKit.hex(Theme.Colors.WarmWhite)
	UIKit.gradient(knob, { Theme.Colors.WarmWhite, white:Lerp(Color3.new(0, 0, 0), 0.2):ToHex() })
	local knobScale = Instance.new("UIScale")
	knobScale.Parent = knob

	local minLabel = UIKit.label({
		Name = "Min",
		Text = Strings.get("Settings.Min"),
		TextSize = 16,
		XAlign = Enum.TextXAlignment.Left,
		Size = UDim2.fromOffset(100, 20),
		Parent = body,
	})
	minLabel.Position = UDim2.fromOffset(KNOB / 2, 92)
	local maxLabel = UIKit.label({
		Name = "Max",
		Text = Strings.get("Settings.Max"),
		TextSize = 16,
		XAlign = Enum.TextXAlignment.Right,
		Size = UDim2.fromOffset(100, 20),
		Parent = body,
	})
	maxLabel.Position = UDim2.fromOffset(width - KNOB / 2 - 100, 92)

	local reaches = UIKit.label({
		Name = "Reaches",
		TextSize = 24,
		Color = Theme.Colors.Energy,
		XAlign = Enum.TextXAlignment.Left,
		Size = UDim2.fromOffset(width - 150, 44),
		Parent = body,
	})
	reaches.Position = UDim2.fromOffset(0, 124)
	local maxButton = UIKit.Button("buy", Strings.get("Settings.Max"), 130, 40)
	maxButton.Root.Name = "MaxButton"
	maxButton.Root.Position = UDim2.fromOffset(width - 130, 124)
	maxButton.Root.Parent = body

	local dragging = false
	local shown = 1

	local function show(target: number)
		shown = target
		fill.Size = UDim2.fromScale(target, 1)
		knob.Position = UDim2.fromScale(target, 0.5)
		percent.Text = `{math.floor(target * 100 + 0.5)}%`
		local range = tonumber(DataController:Get("Range")) or 0
		local unlocked = LaneMath.unlockedIndex(range, Zones.List, LAST_ZONE)
		local zone = Zones.List[ShopMath.reachedIndex(range, target, Zones.List, unlocked)]
		reaches.Text = Strings.get("Settings.Reaches", { zone = Strings.upper(Strings.get(`Zone.{zone.Id}`)) })
	end

	local function send(target: number)
		show(target)
		task.spawn(function()
			local result = Actions.invoke("SetSetting", "TargetDistance", target)
			if not result.ok then
				Actions.refuse(result.reason, track)
				show(tonumber(setting("TargetDistance")) or 1)
			end
		end)
	end

	-- Position du pointeur → valeur du curseur, par crans
	local function targetAt(x: number): number
		local alpha = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		return math.max(math.floor(alpha * steps + 0.5) / steps, minimum)
	end

	local function isPointer(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	end

	track.InputBegan:Connect(function(input: InputObject)
		if isPointer(input) then
			dragging = true
			UIKit.tween(knobScale, Theme.Motion.Hover, { Scale = 1.15 }, Enum.EasingStyle.Back)
			show(targetAt(input.Position.X))
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		local moved = input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch
		if dragging and moved then
			local target = targetAt(input.Position.X)
			if target ~= shown then
				UIKit.playSound("ui_hover")
				show(target)
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if dragging and isPointer(input) then
			dragging = false
			UIKit.tween(knobScale, Theme.Motion.Hover, { Scale = 1 })
			UIKit.playSound("ui_click")
			send(shown)
		end
	end)
	maxButton.Face.Activated:Connect(function()
		send(1)
	end)

	----------------------------------------------------------------------------------------------
	-- Sons, musique, petits animaux

	local rule = UIKit.frame(body, "Rule", UDim2.new(1, 0, 0, 4), Theme.Colors.Track)
	rule.Position = UDim2.fromOffset(0, 188)
	UIKit.corner(rule, 999)

	-- `default` : valeur tant que le joueur n'a rien choisi
	local function isOn(key: string, default: boolean): boolean
		local value = setting(key)
		return if type(value) == "boolean" then value else default
	end

	local function toggle(key: string, textKey: string, y: number, default: boolean): () -> ()
		local label = UIKit.label({
			Name = key,
			Text = Strings.get(textKey),
			TextSize = 24,
			XAlign = Enum.TextXAlignment.Left,
			Size = UDim2.fromOffset(width - 150, 48),
			Parent = body,
		})
		label.Position = UDim2.fromOffset(0, y)
		local button = UIKit.Button("buy", "", 130, 44)
		button.Root.Name = `{key}Toggle`
		button.Root.Position = UDim2.fromOffset(width - 130, y)
		button.Root.Parent = body

		local function paint(on: boolean)
			button:SetVariant(if on then "buy" else "idle")
			button:SetText(Strings.get(if on then "Settings.On" else "Settings.Off"))
		end
		button.Face.Activated:Connect(function()
			local wanted = not isOn(key, default)
			paint(wanted)
			task.spawn(function()
				local result = Actions.invoke("SetSetting", key, wanted)
				if not result.ok then
					Actions.refuse(result.reason, button.Root)
					paint(isOn(key, default))
				end
			end)
		end)
		return function()
			paint(isOn(key, default))
		end
	end
	local paintSfx = toggle("Sfx", "Settings.Sfx", 208, true)
	local paintMusic = toggle("Music", "Settings.Music", 270, true)
	local paintSmall = toggle("SmallAnimals", "Settings.SmallAnimals", 332, false)

	local function refresh()
		if not dragging then
			show(math.clamp(tonumber(setting("TargetDistance")) or 1, minimum, 1))
		end
		paintSfx()
		paintMusic()
		paintSmall()
	end

	panel.OnOpen = refresh
	DataController.Changed:Connect(function(key: string)
		if panel.IsOpen and (key == "Settings" or key == "Range") then
			refresh()
		end
	end)

	return { Panel = panel }
end

return SettingsScreen
