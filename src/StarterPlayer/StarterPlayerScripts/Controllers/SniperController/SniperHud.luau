--!strict
-- UI du mode concentration (doc 04 §5, doc 07 §B2) : vignette sombre, « CHOISIS TA PROIE ! »,
-- réticule entouré de son anneau de chrono, marque rouge de verrouillage, et le fondu au noir
-- du retour au plot.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Launch = require(ReplicatedStorage.Config.Launch)
local Theme = require(ReplicatedStorage.Config.Theme)
local Strings = require(ReplicatedStorage.Shared.Strings)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

export type Hud = {
	ShowFocus: (self: Hud, seconds: number) -> (),
	SetReticle: (self: Hud, position: Vector2, onTarget: boolean) -> (),
	SetCountdown: (self: Hud, seconds: number) -> (),
	Lock: (self: Hud, position: Vector2) -> (),
	HideFocus: (self: Hud) -> (),
	Fade: (self: Hud, toBlack: boolean) -> (),
	Hide: (self: Hud) -> (),
}

local TITLE_SIZE, TITLE_TOP = 68, 0.07
local COUNT_SIZE = 30
local VIGNETTE = { Edge = 0.3, Side = 0.24, Strength = 0.3 } -- part de l'écran, transparence au bord
local LOCK_THICKNESS = 6
local DOT_SIZE = 6
local ON_TARGET_SCALE = 1.25

local SniperHud = {}

local function circle(parent: Instance, name: string, size: number, thickness: number, colorHex: string): Frame
	local frame = UIKit.frame(parent, name, UDim2.fromOffset(size, size))
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
	UIKit.stroke(frame, thickness, colorHex, true)
	return frame
end

function SniperHud.new(): Hud
	local colors = Theme.Colors
	local show = Launch.SniperShow
	local gui = UIKit.screen("Sniper", 7)
	gui.Enabled = false

	-- Fondu au noir du retour : dans son propre écran, au-dessus de tout, il survit au reste
	local fadeGui = UIKit.screen("SniperFade", 100)
	fadeGui.ScreenInsets = Enum.ScreenInsets.None -- jusqu'aux bords de l'écran, encoche comprise
	fadeGui.Enabled = false
	local cover = UIKit.frame(fadeGui, "Cover", UDim2.fromScale(1, 1), colors.Ink)
	cover.BackgroundTransparency = 1
	local fadeSerial = 0

	-- Vignette : quatre bandes sombres qui s'effacent vers le centre. Dans son propre écran, sous
	-- le viseur : elle va jusqu'aux bords (encoche comprise), alors que le viseur reste dans le
	-- repère de la caméra pour tomber pile sur les animaux.
	local veilGui = UIKit.screen("SniperVeil", 6)
	veilGui.ScreenInsets = Enum.ScreenInsets.None
	veilGui.Enabled = false
	local vignette = UIKit.frame(veilGui, "Vignette", UDim2.fromScale(1, 1))
	local bands: { Frame } = {}
	local function band(name: string, size: UDim2, position: UDim2, rotation: number)
		local frame = UIKit.frame(vignette, name, size, colors.Ink)
		frame.Position = position
		frame.BackgroundTransparency = 0
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = rotation
		gradient.Transparency = NumberSequence.new(VIGNETTE.Strength, 1)
		gradient.Parent = frame
		table.insert(bands, frame)
	end
	band("Top", UDim2.fromScale(1, VIGNETTE.Edge), UDim2.fromScale(0, 0), 90)
	band("Bottom", UDim2.fromScale(1, VIGNETTE.Edge), UDim2.fromScale(0, 1 - VIGNETTE.Edge), 270)
	band("Left", UDim2.fromScale(VIGNETTE.Side, 1), UDim2.fromScale(0, 0), 0)
	band("Right", UDim2.fromScale(VIGNETTE.Side, 1), UDim2.fromScale(1 - VIGNETTE.Side, 0), 180)

	-- Titre
	local titleHolder = UIKit.frame(gui, "TitleHolder", UDim2.fromOffset(1200, TITLE_SIZE + 20))
	titleHolder.AnchorPoint = Vector2.new(0.5, 0)
	titleHolder.Position = UDim2.fromScale(0.5, TITLE_TOP)
	UIKit.autoScale(titleHolder)
	local titleScale = Instance.new("UIScale")
	local title = UIKit.label({
		Name = "Title",
		Text = Strings.get("Launch.PickPrey"),
		TextSize = TITLE_SIZE,
		Title = true,
		Parent = titleHolder,
	})
	titleScale.Parent = title

	-- Réticule : cercle fin blanc cerné d'encre, point central, anneau de chrono doré, secondes
	local reticleSize = show.Reticle.Size
	local reticle = UIKit.frame(gui, "Reticle", UDim2.fromOffset(reticleSize, reticleSize))
	reticle.AnchorPoint = Vector2.new(0.5, 0.5)
	reticle.Position = UDim2.fromScale(0.5, 0.5)
	local reticleScale = UIKit.autoScale(reticle)
	local aim = UIKit.frame(reticle, "Aim", UDim2.fromScale(1, 1))
	local aimScale = Instance.new("UIScale")
	aimScale.Parent = aim
	circle(aim, "Outline", reticleSize, show.Reticle.Thickness + 3, colors.Ink)
	circle(aim, "Circle", reticleSize, show.Reticle.Thickness, colors.WarmWhite)
	local dot = UIKit.frame(aim, "Dot", UDim2.fromOffset(DOT_SIZE, DOT_SIZE), colors.WarmWhite)
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	UIKit.corner(dot, DOT_SIZE)
	UIKit.stroke(dot, 2, nil, true)
	local ring = circle(reticle, "Chrono", reticleSize, show.Reticle.Thickness + 1, colors.Energy)
	local ringScale = Instance.new("UIScale")
	ringScale.Parent = ring
	local count = UIKit.label({
		Name = "Seconds",
		TextSize = COUNT_SIZE,
		Size = UDim2.fromOffset(80, COUNT_SIZE + 6),
		Parent = reticle,
	})
	count.AnchorPoint = Vector2.new(0.5, 0)
	count.Position = UDim2.new(0.5, 0, 1, 14)
	local ringTween: Tween? = nil
	local shownSeconds = -1

	-- Marque rouge qui se resserre sur l'animal choisi
	local lock = circle(gui, "Lock", reticleSize * 1.6, LOCK_THICKNESS, colors.Close)
	lock.Visible = false
	local lockScale = Instance.new("UIScale")
	lockScale.Parent = lock

	local hud = {} :: Hud

	function hud:ShowFocus(seconds: number)
		gui.Enabled = true
		veilGui.Enabled = true
		vignette.Visible = true
		titleHolder.Visible = true
		reticle.Visible = true
		lock.Visible = false
		for _, frame in bands do
			frame.BackgroundTransparency = 1
			UIKit.tween(frame, show.EnterSeconds, { BackgroundTransparency = 0 })
		end
		titleScale.Scale = 0.6
		UIKit.tween(titleScale, Theme.Motion.Open, { Scale = 1 }, Enum.EasingStyle.Back)
		ringScale.Scale = show.Reticle.RingStart
		ringTween = UIKit.tween(ringScale, seconds, { Scale = 1 }, Enum.EasingStyle.Linear)
		shownSeconds = -1
		hud:SetCountdown(seconds)
	end

	-- Position du réticule en px (repère de l'écran entier) ; il grossit sur un animal
	function hud:SetReticle(position: Vector2, onTarget: boolean)
		reticle.Position = UDim2.fromOffset(position.X, position.Y)
		aimScale.Scale = if onTarget then ON_TARGET_SCALE else 1
	end

	function hud:SetCountdown(seconds: number)
		local whole = math.max(math.ceil(seconds), 0)
		if whole ~= shownSeconds then
			shownSeconds = whole
			count.Text = tostring(whole)
		end
	end

	function hud:Lock(position: Vector2)
		if ringTween then
			ringTween:Cancel()
			ringTween = nil
		end
		reticle.Visible = false
		lock.Position = UDim2.fromOffset(position.X, position.Y)
		lock.Visible = true
		lockScale.Scale = show.LockStart * reticleScale.Scale
		UIKit.tween(lockScale, show.LockSeconds, { Scale = reticleScale.Scale }, Enum.EasingStyle.Quad)
		UIKit.playSound("target_lock")
	end

	function hud:HideFocus()
		if ringTween then
			ringTween:Cancel()
			ringTween = nil
		end
		vignette.Visible = false
		veilGui.Enabled = false
		titleHolder.Visible = false
		reticle.Visible = false
		lock.Visible = false
		gui.Enabled = false
	end

	function hud:Fade(toBlack: boolean)
		fadeSerial += 1
		local serial = fadeSerial
		fadeGui.Enabled = true
		UIKit.tween(cover, show.FadeSeconds, { BackgroundTransparency = if toBlack then 0 else 1 })
		if not toBlack then
			task.delay(show.FadeSeconds, function()
				if fadeSerial == serial then
					fadeGui.Enabled = false
				end
			end)
		end
	end

	function hud:Hide()
		hud:HideFocus()
	end

	return hud
end

return SniperHud
