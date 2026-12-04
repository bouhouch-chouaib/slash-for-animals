--!strict
-- Écran de la cinématique de capture (doc 04 §5, doc 07 §C1) : bandes cinéma, bouton PASSER
-- dans la bande du bas, nom de la technique, écran fendu et rayons du palier 4, grande entaille
-- d'encre et flash du coup final. Tout est PROVISOIRE côté formes (cadres pleins, sans textures
-- d'encre) jusqu'à l'étape 10 ; les mesures viennent de Config/Cinematic.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local Theme = require(ReplicatedStorage.Config.Theme)
local Strings = require(ReplicatedStorage.Shared.Strings)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

export type Hud = {
	Gui: ScreenGui, -- les rouleaux s'y affichent (ReelShow)
	Bars: (self: Hud, shown: boolean, instant: boolean?) -> (),
	Skip: (self: Hud, onSkip: (() -> ())?) -> (), -- nil : cache le bouton
	Technique: (self: Hud, name: string, colors: { string }, seconds: number) -> (),
	Split: (self: Hud, colorHex: string) -> (),
	Rays: (self: Hud, colorHex: string?) -> (), -- nil : les éteint
	InkSlash: (self: Hud, colorHex: string) -> (),
	Flash: (self: Hud) -> (),
	Clear: (self: Hud) -> (), -- enlève les effets en cours (PASSER), garde les bandes
}

local DISPLAY_ORDER = 30 -- au-dessus du HUD, sous les toasts et le fondu du Sniper
local SCREEN_DIAGONAL = 2400 -- plus long que la diagonale de la maquette : traverse tout l'écran
local NAME_WIDTH = 1700
local FLASH_SECONDS = 0.25

local CinematicHud = {}

function CinematicHud.new(): Hud
	local colors = Theme.Colors
	local attack = Cinematic.Attack

	-- Bandes : dans leur propre écran, jusqu'aux bords (encoche comprise)
	local barsGui = UIKit.screen("CinematicBars", DISPLAY_ORDER)
	barsGui.ScreenInsets = Enum.ScreenInsets.None
	barsGui.Enabled = false
	local barHeight = Cinematic.Bars.Height
	local top = UIKit.frame(barsGui, "Top", UDim2.fromScale(1, barHeight), colors.Ink)
	top.AnchorPoint = Vector2.new(0, 1)
	local bottom = UIKit.frame(barsGui, "Bottom", UDim2.fromScale(1, barHeight), colors.Ink)
	bottom.Position = UDim2.fromScale(0, 1)
	local barsShown = false

	local gui = UIKit.screen("Cinematic", DISPLAY_ORDER + 1)
	gui.Enabled = false

	-- Rayons : derrière tout le reste
	local rays = UIKit.frame(gui, "Rays", UDim2.fromOffset(SCREEN_DIAGONAL, SCREEN_DIAGONAL))
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(0.5, 0.5)
	rays.ZIndex = 0
	rays.Visible = false
	local rayFrames: { Frame } = {}
	for index = 1, attack.Rays.Count do
		local ray = UIKit.frame(rays, "Ray", UDim2.new(1, 0, 0, 70), colors.WarmWhite)
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Rotation = (index - 1) * 180 / attack.Rays.Count
		ray.BackgroundTransparency = 1
		rayFrames[index] = ray
	end
	local raysTween: Tween? = nil

	local effects = UIKit.frame(gui, "Effects", UDim2.fromScale(1, 1))

	-- Bouton PASSER : discret, dans la bande du bas, à droite
	local skipCfg = Cinematic.Skip
	local skip = Instance.new("TextButton")
	skip.Name = "Skip"
	skip.AnchorPoint = Vector2.new(1, 0.5)
	skip.Position = UDim2.new(1, -skipCfg.Margin, 1 - barHeight / 2, 0)
	skip.Size = UDim2.fromOffset(skipCfg.Width, skipCfg.Height)
	skip.BackgroundColor3 = UIKit.hex(colors.PanelBody)
	skip.BackgroundTransparency = 0.35
	skip.AutoButtonColor = false
	skip.BorderSizePixel = 0
	skip.Text = ""
	skip.Visible = false
	skip.ZIndex = 5
	skip.Parent = gui
	UIKit.corner(skip, Theme.Corner.Button)
	local skipStroke = UIKit.stroke(skip, 2, colors.WarmWhite, true)
	skipStroke.Transparency = 0.6
	UIKit.autoScale(skip)
	local skipLabel = UIKit.label({
		Name = "Label",
		Text = Strings.get("Capture.Skip"),
		TextSize = skipCfg.TextSize,
		Stroke = 0,
		Parent = skip,
	})
	skipLabel.TextTransparency = 0.25
	local onSkip: (() -> ())? = nil
	skip.MouseEnter:Connect(function()
		UIKit.tween(skip, Theme.Motion.Hover, { BackgroundTransparency = 0 })
		UIKit.tween(skipLabel, Theme.Motion.Hover, { TextTransparency = 0 })
	end)
	skip.MouseLeave:Connect(function()
		UIKit.tween(skip, Theme.Motion.Hover, { BackgroundTransparency = 0.35 })
		UIKit.tween(skipLabel, Theme.Motion.Hover, { TextTransparency = 0.25 })
	end)
	skip.Activated:Connect(function()
		local callback = onSkip
		onSkip = nil
		if callback then
			UIKit.playSound("ui_click")
			skip.Visible = false
			callback()
		end
	end)

	local hud = { Gui = gui } :: Hud

	function hud:Bars(shown: boolean, instant: boolean?)
		if shown == barsShown then
			return
		end
		barsShown = shown
		local seconds = if instant then 0 else Cinematic.Bars.Seconds
		if shown then
			barsGui.Enabled = true
			gui.Enabled = true
			UIKit.tween(top, seconds, { Position = UDim2.fromScale(0, barHeight) })
			UIKit.tween(bottom, seconds, { Position = UDim2.fromScale(0, 1 - barHeight) })
		else
			UIKit.tween(top, seconds, { Position = UDim2.fromScale(0, 0) }, nil, Enum.EasingDirection.In)
			local tween =
				UIKit.tween(bottom, seconds, { Position = UDim2.fromScale(0, 1) }, nil, Enum.EasingDirection.In)
			tween.Completed:Once(function()
				if not barsShown then
					barsGui.Enabled = false
				end
			end)
		end
	end

	function hud:Skip(callback: (() -> ())?)
		onSkip = callback
		gui.Enabled = true
		skip.Visible = callback ~= nil
	end

	-- Nom de la technique : il claque à l'écran, reste, puis s'efface
	function hud:Technique(name: string, hexes: { string }, seconds: number)
		gui.Enabled = true
		local label = UIKit.label({
			Name = "Technique",
			Text = Strings.get("Capture.Technique", { name = name }),
			Title = true,
			TextSize = attack.NameSize,
			Size = UDim2.fromOffset(NAME_WIDTH, attack.NameSize + 40),
			Stroke = 6,
			Parent = effects,
		})
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, attack.NameY)
		label.Rotation = -3
		local keys = {}
		for i, hex in hexes do
			table.insert(keys, ColorSequenceKeypoint.new((i - 1) / math.max(#hexes - 1, 1), UIKit.hex(hex)))
		end
		if #keys >= 2 then
			local gradient = Instance.new("UIGradient")
			gradient.Color = ColorSequence.new(keys)
			gradient.Rotation = 90
			gradient.Parent = label
		elseif hexes[1] then
			label.TextColor3 = UIKit.hex(hexes[1])
		end
		local screen = UIKit.screenScale()
		local scale = Instance.new("UIScale")
		scale.Scale = screen * 2.4
		scale.Parent = label
		UIKit.tween(scale, 0.16, { Scale = screen }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(math.max(seconds - Theme.Motion.Close, 0), function()
			if label.Parent then
				UIKit.tween(scale, Theme.Motion.Close, { Scale = screen * 1.3 })
				local stroke = label:FindFirstChildOfClass("UIStroke")
				if stroke then
					UIKit.tween(stroke, Theme.Motion.Close, { Transparency = 1 })
				end
				UIKit.tween(label, Theme.Motion.Close, { TextTransparency = 1 }).Completed:Once(function()
					label:Destroy()
				end)
			end
		end)
	end

	-- Un trait qui traverse tout l'écran : `core` est la couleur prise entre deux bords d'encre
	local function streak(name: string, rotation: number, thickness: number, coreHex: string): (Frame, Frame)
		local line = UIKit.frame(effects, name, UDim2.fromOffset(0, thickness), colors.Ink)
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Position = UDim2.fromScale(0.5, 0.5)
		line.Rotation = rotation
		UIKit.autoScale(line)
		local core = UIKit.frame(line, "Core", UDim2.fromScale(1, 0.36), coreHex)
		core.AnchorPoint = Vector2.new(0.5, 0.5)
		core.Position = UDim2.fromScale(0.5, 0.5)
		return line, core
	end

	local function fadeOut(line: Frame, core: Frame, seconds: number)
		UIKit.tween(core, seconds, { BackgroundTransparency = 1 })
		UIKit.tween(line, seconds, { BackgroundTransparency = 1 }).Completed:Once(function()
			line:Destroy()
		end)
	end

	-- Palier 4 : un trait d'encre fend l'écran, puis s'ouvre sur la couleur de la lame
	function hud:Split(colorHex: string)
		gui.Enabled = true
		local cfg = attack.Split
		local line, core = streak("Split", cfg.Rotation, cfg.Thickness, colorHex)
		UIKit.tween(line, cfg.DrawSeconds, { Size = UDim2.fromOffset(SCREEN_DIAGONAL, cfg.Thickness) })
		task.delay(cfg.DrawSeconds + cfg.StaySeconds, function()
			if not line.Parent then
				return
			end
			UIKit.tween(line, cfg.OpenSeconds, { Size = UDim2.fromOffset(SCREEN_DIAGONAL, cfg.Gap + cfg.Thickness) })
			UIKit.tween(core, cfg.OpenSeconds, { Size = UDim2.fromScale(1, 0.7) })
			task.delay(cfg.OpenSeconds, function()
				if line.Parent then
					fadeOut(line, core, Theme.Motion.Open)
				end
			end)
		end)
	end

	function hud:Rays(colorHex: string?)
		if raysTween then
			raysTween:Cancel()
			raysTween = nil
		end
		if not colorHex then
			for _, ray in rayFrames do
				UIKit.tween(ray, Theme.Motion.Open, { BackgroundTransparency = 1 })
			end
			task.delay(Theme.Motion.Open, function()
				if not raysTween then
					rays.Visible = false
				end
			end)
			return
		end
		gui.Enabled = true
		rays.Visible = true
		rays.Rotation = 0
		for _, ray in rayFrames do
			ray.BackgroundColor3 = UIKit.hex(colorHex)
			ray.BackgroundTransparency = 1
			UIKit.tween(ray, Theme.Motion.Open, { BackgroundTransparency = attack.Rays.Transparency })
		end
		local spin = TweenService:Create(
			rays,
			TweenInfo.new(attack.Rays.Seconds, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
			{ Rotation = 360 }
		)
		raysTween = spin
		spin:Play()
	end

	-- Coup final : grande entaille d'encre en diagonale, à travers tout l'écran
	function hud:InkSlash(colorHex: string)
		gui.Enabled = true
		local cfg = Cinematic.Finisher.Slash
		local line, core = streak("InkSlash", cfg.Rotation, cfg.Thickness, colorHex)
		UIKit.tween(
			line,
			cfg.Seconds,
			{ Size = UDim2.fromOffset(SCREEN_DIAGONAL, cfg.Thickness) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		task.delay(cfg.Seconds + cfg.StaySeconds, function()
			if line.Parent then
				UIKit.tween(line, cfg.FadeSeconds, { Size = UDim2.fromOffset(SCREEN_DIAGONAL, 2) })
				fadeOut(line, core, cfg.FadeSeconds)
			end
		end)
	end

	function hud:Flash()
		gui.Enabled = true
		local flash = UIKit.frame(effects, "Flash", UDim2.fromScale(1, 1), colors.WarmWhite)
		flash.BackgroundTransparency = 0.35
		UIKit.tween(flash, FLASH_SECONDS, { BackgroundTransparency = 1 }).Completed:Once(function()
			flash:Destroy()
		end)
	end

	function hud:Clear()
		effects:ClearAllChildren()
		if raysTween then
			raysTween:Cancel()
			raysTween = nil
		end
		rays.Visible = false
	end

	return hud
end

return CinematicHud
