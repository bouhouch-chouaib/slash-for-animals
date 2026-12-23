--!strict
-- UI du mode Lancer (doc 04 §5, doc 07 §B1) : bandeau du biome traversé, lignes de vitesse,
-- gros bouton rond REBOND ! avec son anneau de chrono (UI/RoundButton, comme la bulle x2).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Biomes = require(ReplicatedStorage.Config.Biomes)
local Launch = require(ReplicatedStorage.Config.Launch)
local Theme = require(ReplicatedStorage.Config.Theme)
local Strings = require(ReplicatedStorage.Shared.Strings)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local RoundButton = require(UI:WaitForChild("RoundButton"))
local UIKit = require(UI:WaitForChild("UIKit"))

export type Hud = {
	Gui: ScreenGui,
	Banner: (self: Hud, zoneId: string) -> (),
	SpeedLine: (self: Hud) -> (),
	ShowRebound: (self: Hud, seconds: number, onPress: () -> ()) -> (),
	HideRebound: (self: Hud, pressed: boolean) -> (),
	Hide: (self: Hud) -> (),
}

local BANNER_WIDTH, BANNER_HEIGHT, BANNER_TOP = 620, 92, 150 -- sous le total de chance
local BANNER_TEXT, BANNER_TEXT_MIN, BANNER_PAD = 60, 40, 28 -- un nom long rétrécit pour garder ses marges
local LINE_THICKNESS = 5
local LINE_SECONDS = 0.22
local PULSE_SCALE, PULSE_SECONDS = 1.08, 0.3
local POP_GROW = 0.08 -- bouton pressé : il gonfle d'abord

local ThrowHud = {}

function ThrowHud.new(name: string?): Hud
	local colors = Theme.Colors
	local show = Launch.Show
	local gui = UIKit.screen(name or "Throw", 6)
	gui.Enabled = false
	UIKit.bleed(gui) -- traits de vitesse et éclairs du vol (BladeFlight)

	-- Bandeau du biome : glisse du haut de l'écran
	local banner = UIKit.frame(gui, "Banner", UDim2.fromOffset(BANNER_WIDTH, BANNER_HEIGHT), colors.Slash)
	banner.AnchorPoint = Vector2.new(0.5, 0)
	local bannerShown = UDim2.new(0.5, 0, 0, BANNER_TOP)
	local bannerHidden = UDim2.new(0.5, 0, 0, -BANNER_HEIGHT * 2)
	banner.Position = bannerHidden
	UIKit.corner(banner, Theme.Corner.Panel)
	UIKit.stroke(banner, 4, nil, true)
	UIKit.autoScale(banner)
	local bannerLabel =
		UIKit.label({ Name = "Zone", TextSize = BANNER_TEXT, Font = Theme.Fonts.Biome, Parent = banner })
	local bannerSerial = 0
	local bannerZone: string? = nil -- biome affiché
	local bannerSince = 0 -- et depuis quand

	-- Lignes de vitesse sur les bords de l'écran
	local lines = UIKit.frame(gui, "SpeedLines", UDim2.fromScale(1, 1))
	local linePool: { Frame } = {}

	-- Bouton REBOND ! : le texte, un peu plus large que le disque, déborde des deux côtés
	local look = Theme.ReboundButton
	local round = RoundButton.new("Rebound", look, colors.Slash)
	local rebound = round.Root
	rebound.Position = UDim2.fromScale(0.5, 0.5)
	rebound.Visible = false
	local text = Strings.get("Launch.Rebound")
	local label = UIKit.chunkyLabel({
		Name = "Text",
		Text = text,
		TextSize = UIKit.fitText(text, look.Text, 30, look.TextWidth),
		Size = UDim2.fromOffset(look.TextWidth, look.Text),
		Parent = round.Face,
	})
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.ZIndex = 4
	rebound.Parent = gui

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
	local ticker: RBXScriptConnection? = nil
	local function press()
		local callback = onRebound
		onRebound = nil
		if callback then
			callback()
		end
	end
	rebound.MouseButton1Down:Connect(press)
	touchZone.MouseButton1Down:Connect(press)

	local hud = { Gui = gui } :: Hud

	function hud:Banner(zoneId: string)
		gui.Enabled = true
		bannerSerial += 1
		local serial = bannerSerial
		-- Chaque nom reste au moins HoldSeconds : le dernier biome traversé se lit avant celui d'arrivée
		local early = show.Banner.HoldSeconds - (os.clock() - bannerSince)
		if bannerZone and bannerZone ~= zoneId and early > 0 then
			task.delay(early, function()
				if bannerSerial == serial then
					hud:Banner(zoneId)
				end
			end)
			return
		end
		task.delay(show.Banner.InSeconds + show.Banner.StaySeconds, function()
			if bannerSerial == serial then
				bannerZone = nil
				UIKit.tween(
					banner,
					show.Banner.OutSeconds,
					{ Position = bannerHidden },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
			end
		end)
		if bannerZone == zoneId then
			return -- déjà là : il reste seulement plus longtemps
		end
		-- À grande vitesse, un nom remplace l'autre sur place : redescendre à chaque fois ne laisserait rien lire
		local from = if bannerZone then bannerShown - UDim2.fromOffset(0, show.Banner.Bump) else bannerHidden
		bannerZone = zoneId
		bannerSince = os.clock()
		local biome = Biomes.ById[zoneId]
		banner.BackgroundColor3 = UIKit.hex(if biome then biome.Ground[2] else colors.Slash)
		local zoneName = Strings.upper(Strings.get(`Zone.{zoneId}`))
		bannerLabel.TextSize = UIKit.fitText(zoneName, BANNER_TEXT, BANNER_TEXT_MIN, BANNER_WIDTH - BANNER_PAD * 2)
		bannerLabel.Text = zoneName
		banner.Position = from
		UIKit.tween(banner, show.Banner.InSeconds, { Position = bannerShown }, Enum.EasingStyle.Back)
		UIKit.playSound("biome_chime")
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

		round.Flash.BackgroundTransparency = 1
		round.FaceScale.Scale = 1
		round.Scale.Scale = 0
		UIKit.tween(round.Scale, Theme.Motion.Click, { Scale = UIKit.screenScale() }, Enum.EasingStyle.Back)
		local pulse = TweenInfo.new(PULSE_SECONDS, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		pulseTween = TweenService:Create(round.FaceScale, pulse, { Scale = PULSE_SCALE })
		task.delay(Theme.Motion.Click, function()
			if onRebound and pulseTween then
				pulseTween:Play()
			end
		end)

		if ticker then
			ticker:Disconnect()
		end
		local closesAt = os.clock() + seconds
		ticker = RunService.RenderStepped:Connect(function()
			round:SetTime((closesAt - os.clock()) / seconds)
		end)
	end

	function hud:HideRebound(pressed: boolean)
		onRebound = nil
		touchZone.Visible = false
		if pulseTween then
			pulseTween:Cancel()
			pulseTween = nil
		end
		if ticker then
			ticker:Disconnect()
			ticker = nil
		end
		if not rebound.Visible then
			return
		end
		-- Pressé : éclair blanc, il gonfle puis disparaît ; raté : il se dégonfle
		local grow = 0
		if pressed then
			grow = POP_GROW
			round.Flash.BackgroundTransparency = 0.1
			UIKit.tween(round.Scale, POP_GROW, { Scale = UIKit.screenScale() * 1.25 }, Enum.EasingStyle.Quad)
		end
		task.delay(grow, function()
			UIKit.tween(round.Scale, Theme.Motion.Close, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		task.delay(grow + Theme.Motion.Close, function()
			rebound.Visible = false
		end)
	end

	function hud:Hide()
		hud:HideRebound(false)
		bannerSerial += 1
		bannerZone = nil
		banner.Position = bannerHidden
		gui.Enabled = false
	end

	return hud
end

return ThrowHud
