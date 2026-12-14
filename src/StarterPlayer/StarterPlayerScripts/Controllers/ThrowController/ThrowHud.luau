--!strict
-- UI du mode Lancer (doc 04 §5, doc 07 §B1) : bandeau du biome traversé, lignes de vitesse,
-- bouton REBOND ! avec son anneau de chrono.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Biomes = require(ReplicatedStorage.Config.Biomes)
local Launch = require(ReplicatedStorage.Config.Launch)
local Theme = require(ReplicatedStorage.Config.Theme)
local Strings = require(ReplicatedStorage.Shared.Strings)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

export type Hud = {
	Gui: ScreenGui,
	Banner: (self: Hud, zoneId: string) -> (),
	SpeedLine: (self: Hud) -> (),
	ShowRebound: (self: Hud, seconds: number, onPress: () -> ()) -> (),
	HideRebound: (self: Hud, pressed: boolean) -> (),
	Hide: (self: Hud) -> (),
}

local BANNER_WIDTH, BANNER_HEIGHT, BANNER_TOP = 620, 92, 150 -- sous le total de chance
local BANNER_TEXT = 60
local REBOUND_TEXT = 46
local LINE_THICKNESS = 5
local LINE_SECONDS = 0.22
local RING_START = 1.7 -- l'anneau de chrono se resserre jusqu'au bord du bouton
local PULSE_SCALE, PULSE_SECONDS = 1.08, 0.3

local ThrowHud = {}

function ThrowHud.new(name: string?): Hud
	local colors = Theme.Colors
	local show = Launch.Show
	local gui = UIKit.screen(name or "Throw", 6)
	gui.Enabled = false

	-- Bandeau du biome : glisse du haut de l'écran
	local banner = UIKit.frame(gui, "Banner", UDim2.fromOffset(BANNER_WIDTH, BANNER_HEIGHT), colors.Slash)
	banner.AnchorPoint = Vector2.new(0.5, 0)
	local bannerShown = UDim2.new(0.5, 0, 0, BANNER_TOP)
	local bannerHidden = UDim2.new(0.5, 0, 0, -BANNER_HEIGHT * 2)
	banner.Position = bannerHidden
	UIKit.corner(banner, Theme.Corner.Panel)
	UIKit.stroke(banner, 4, nil, true)
	UIKit.autoScale(banner)
	local bannerLabel = UIKit.label({ Name = "Zone", TextSize = BANNER_TEXT, Title = true, Parent = banner })
	bannerLabel.Position = UDim2.fromOffset(0, 4) -- LuckiestGuy est posée un peu haut
	local bannerSerial = 0

	-- Lignes de vitesse sur les bords de l'écran
	local lines = UIKit.frame(gui, "SpeedLines", UDim2.fromScale(1, 1))
	local linePool: { Frame } = {}

	-- Bouton REBOND ! (rond, orange, qui pulse) et son anneau de chrono
	local size = show.Rebound.ButtonSize
	local rebound = UIKit.frame(gui, "Rebound", UDim2.fromOffset(size, size))
	rebound.AnchorPoint = Vector2.new(0.5, 0.5)
	rebound.Position = UDim2.fromScale(0.5, 0.5)
	rebound.Visible = false
	UIKit.autoScale(rebound)

	local ring = UIKit.frame(rebound, "Ring", UDim2.fromScale(1, 1))
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	local ringCorner = Instance.new("UICorner")
	ringCorner.CornerRadius = UDim.new(0.5, 0)
	ringCorner.Parent = ring
	UIKit.stroke(ring, 8, colors.Energy, true)
	local ringScale = Instance.new("UIScale")
	ringScale.Parent = ring

	local button = Instance.new("TextButton")
	button.Name = "Button"
	button.Size = UDim2.fromScale(1, 1)
	button.AutoButtonColor = false
	button.Text = ""
	button.BorderSizePixel = 0
	button.BackgroundColor3 = UIKit.hex(colors.Slash)
	button.Parent = rebound
	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0.5, 0)
	buttonCorner.Parent = button
	UIKit.stroke(button, 5, nil, true)
	UIKit.label({ Text = Strings.get("Launch.Rebound"), TextSize = REBOUND_TEXT, Title = true, Parent = button })
	local buttonScale = Instance.new("UIScale")
	buttonScale.Parent = button

	-- Sur mobile, toute la partie basse de l'écran compte aussi comme le bouton
	local touchZone = Instance.new("TextButton")
	touchZone.Name = "TouchZone"
	touchZone.Size = UDim2.fromScale(1, 0.5)
	touchZone.Position = UDim2.fromScale(0, 0.5)
	touchZone.BackgroundTransparency = 1
	touchZone.Text = ""
	touchZone.Visible = false
	touchZone.Parent = gui

	local onRebound: (() -> ())? = nil
	local pulseTween: Tween? = nil
	local ringTween: Tween? = nil
	local function press()
		local callback = onRebound
		onRebound = nil
		if callback then
			callback()
		end
	end
	button.MouseButton1Down:Connect(press)
	touchZone.MouseButton1Down:Connect(press)

	local hud = { Gui = gui } :: Hud

	function hud:Banner(zoneId: string)
		gui.Enabled = true
		bannerSerial += 1
		local serial = bannerSerial
		local biome = Biomes.ById[zoneId]
		banner.BackgroundColor3 = UIKit.hex(if biome then biome.Ground[2] else colors.Slash)
		bannerLabel.Text = Strings.upper(Strings.get(`Zone.{zoneId}`))
		banner.Position = bannerHidden
		UIKit.tween(banner, show.Banner.InSeconds, { Position = bannerShown }, Enum.EasingStyle.Back)
		UIKit.playSound("biome_chime")
		task.delay(show.Banner.InSeconds + show.Banner.StaySeconds, function()
			if bannerSerial == serial then
				UIKit.tween(
					banner,
					show.Banner.OutSeconds,
					{ Position = bannerHidden },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
			end
		end)
	end

	-- Un trait blanc qui file vers le bord de l'écran, à gauche ou à droite
	function hud:SpeedLine()
		gui.Enabled = true
		local line = table.remove(linePool)
		if not line then
			line = UIKit.frame(lines, "Line", UDim2.fromOffset(100, LINE_THICKNESS), colors.WarmWhite)
			line.AnchorPoint = Vector2.new(0.5, 0.5)
			UIKit.corner(line, LINE_THICKNESS)
		end
		local left = math.random() < 0.5
		local x = if left then math.random() * 0.2 else 1 - math.random() * 0.2
		local y = 0.08 + math.random() * 0.84
		local angle = math.atan2(y - 0.5, x - 0.5)
		local length = 140 + math.random() * 200
		line.Size = UDim2.fromOffset(length, LINE_THICKNESS)
		line.Rotation = math.deg(angle)
		line.Position = UDim2.fromScale(x, y)
		line.BackgroundTransparency = 0.35
		line.Visible = true
		local away = Vector2.new(math.cos(angle), math.sin(angle)) * 0.06
		UIKit.tween(line, LINE_SECONDS, {
			Position = UDim2.fromScale(x + away.X, y + away.Y),
			BackgroundTransparency = 1,
		}, Enum.EasingStyle.Linear)
		local used = line
		task.delay(LINE_SECONDS, function()
			used.Visible = false
			table.insert(linePool, used)
		end)
	end

	function hud:ShowRebound(seconds: number, onPress: () -> ())
		gui.Enabled = true
		onRebound = onPress
		rebound.Visible = true
		touchZone.Visible = UserInputService.TouchEnabled
		UIKit.playSound("rebound_prompt")

		buttonScale.Scale = 0.6
		UIKit.tween(buttonScale, Theme.Motion.Click, { Scale = 1 }, Enum.EasingStyle.Back)
		local pulse = TweenInfo.new(PULSE_SECONDS, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		pulseTween = TweenService:Create(buttonScale, pulse, { Scale = PULSE_SCALE })
		task.delay(Theme.Motion.Click, function()
			if onRebound and pulseTween then
				pulseTween:Play()
			end
		end)

		ringScale.Scale = RING_START
		ringTween = UIKit.tween(ringScale, seconds, { Scale = 1 }, Enum.EasingStyle.Linear)
	end

	function hud:HideRebound(pressed: boolean)
		onRebound = nil
		touchZone.Visible = false
		if pulseTween then
			pulseTween:Cancel()
			pulseTween = nil
		end
		if ringTween then
			ringTween:Cancel()
			ringTween = nil
		end
		if not rebound.Visible then
			return
		end
		-- Pressé : le bouton éclate ; raté : il se dégonfle
		UIKit.tween(buttonScale, Theme.Motion.Close, { Scale = if pressed then 1.35 else 0 })
		task.delay(Theme.Motion.Close, function()
			rebound.Visible = false
		end)
	end

	function hud:Hide()
		hud:HideRebound(false)
		bannerSerial += 1
		banner.Position = bannerHidden
		gui.Enabled = false
	end

	return hud
end

return ThrowHud
