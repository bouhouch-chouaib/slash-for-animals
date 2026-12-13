--!strict
-- Scène de préparation (doc 02 §4.1, doc 07 §A) : le joueur vient de passer la ligne, l'image s'ouvre
-- sur lui vu de face, bandes cinéma en haut et en bas. Il lance sa lame en l'air, la caméra la suit,
-- passe de côté quand elle retombe ; il la rattrape et la pointe vers le couloir.
-- À appeler dans le noir (ScreenFade), et finit dans le noir : la jauge s'ouvre ensuite.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local Launch = require(ReplicatedStorage.Config.Launch)
local Theme = require(ReplicatedStorage.Config.Theme)

local Controllers = script.Parent.Parent
local CameraShake = require(Controllers.CameraShake)
local Sequencer = require(Controllers.CinematicController.Sequencer)
local SoundController = require(Controllers.SoundController)
local Fx = require(Controllers.ThrowController.Fx)
local HeldBlade = require(Controllers.TrainingController.Blade)
local PrepPose = require(script.Parent.PrepPose)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local ScreenFade = require(UI:WaitForChild("ScreenFade"))
local UIKit = require(UI:WaitForChild("UIKit"))

local BARS_ORDER = 30 -- comme les bandes de la capture : au-dessus du HUD

local PrepScene = {}

local barsGui: ScreenGui? = nil

local function bars(): ScreenGui
	if barsGui then
		return barsGui
	end
	local gui = UIKit.screen("PrepBars", BARS_ORDER)
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.Enabled = false
	for index = 0, 1 do
		local bar = UIKit.frame(gui, "Bar", UDim2.fromScale(1, Cinematic.Bars.Height), Theme.Colors.Ink)
		bar.AnchorPoint = Vector2.new(0, index)
		bar.Position = UDim2.fromScale(0, index)
	end
	barsGui = gui
	return gui
end

-- Avancement de 0 à 1 entre deux instants de la scène, adouci aux deux bouts
local function between(t: number, from: number, to: number): number
	local a = math.clamp((t - from) / (to - from), 0, 1)
	return a * a * (3 - 2 * a)
end

-- `blade` : lame en main ; `stop` : vrai dès que le joueur veut passer la scène
function PrepScene.play(character: Model, root: BasePart, blade: HeldBlade.Handle?, stop: () -> boolean)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local cfg = Launch.Show.Prep
	local front, side = cfg.Front, cfg.Side
	local catchAt = cfg.TossAt + cfg.TossSeconds
	local center = root.Position

	local pose = PrepPose.start(character)
	local screen = bars()
	screen.Enabled = true
	camera.CameraType = Enum.CameraType.Scriptable
	local lamp = Instance.new("Attachment")
	local light = Instance.new("PointLight")
	light.Color = UIKit.hex(Theme.Colors.WarmWhite)
	light.Brightness = cfg.Light.Brightness
	light.Range = cfg.Light.Range
	light.Parent = lamp
	lamp.Parent = Workspace.Terrain

	-- Caméra sur un cercle autour du joueur : 0° en face de lui, 90° sur son flanc gauche
	local function frame(t: number)
		local turn = between(t, cfg.TurnAt, catchAt)
		local function mix(a: number, b: number): number
			return a + (b - a) * turn
		end
		local angle = math.rad(mix(front.Angle, side.Angle))
		local distance = mix(front.Distance, side.Distance) - cfg.Push * math.clamp(t / cfg.Seconds, 0, 1)
		local eye = center
			+ Vector3.new(-math.sin(angle) * distance, mix(front.Height, side.Height), -math.cos(angle) * distance)
		local look = center + Vector3.new(0, mix(front.LookY, side.LookY), -side.Ahead * turn)
		if blade then
			local follow = between(t, cfg.TossAt, cfg.TossAt + cfg.FollowSeconds) * (1 - turn) * cfg.Follow
			look = look:Lerp(blade:GripCFrame().Position, follow)
		end
		camera.CFrame = CFrame.lookAt(eye, look) * CameraShake.offset()
		camera.FieldOfView = mix(front.Fov, side.Fov)
		lamp.WorldPosition = eye
	end

	local function toss()
		if not blade then
			return
		end
		SoundController:Play("blade_throw")
		blade:SetSwinging(true)
		-- La lame monte tout droit en tournoyant et retombe dans la main, où qu'elle soit
		local from = blade:GripCFrame()
		blade:Fly(function(u: number): CFrame
			local hand = blade:HandCFrame()
			local rise = Vector3.new(0, 4 * cfg.TossHeight * u * (1 - u), 0)
			return CFrame.new(from.Position:Lerp(hand.Position, u) + rise)
				* from.Rotation:Lerp(hand.Rotation, u)
				* CFrame.Angles(u * cfg.TossTurns * math.pi * 2, 0, 0)
		end, cfg.TossSeconds)
	end

	local function catch()
		if blade then
			blade:Catch()
			SoundController:Play("blade_catch")
			local spark = UIKit.hex(Theme.Colors.WarmWhite)
			Fx.burst(blade:HandCFrame().Position, spark, cfg.Burst.Count, cfg.Burst.Size)
		end
		CameraShake.shake(cfg.Shake.Amplitude, cfg.Shake.Seconds)
		pose:To("Aim", cfg.AimSeconds)
	end

	local steps: { Sequencer.Step } = {
		{
			t = 0,
			duration = cfg.Seconds,
			run = function()
				ScreenFade.clear(cfg.FadeSeconds)
			end,
			update = function(_alpha: number, elapsed: number)
				frame(elapsed)
			end,
		},
		{
			t = cfg.TossAt - cfg.WindSeconds,
			run = function()
				pose:To("Wind", cfg.WindSeconds * 0.6)
			end,
		},
		{
			t = cfg.TossAt - cfg.WindSeconds * 0.35,
			run = function()
				pose:To("Toss", cfg.WindSeconds * 0.35)
			end,
		},
		{ t = cfg.TossAt, run = toss },
		{
			t = cfg.TossAt + cfg.TossSeconds * 0.3,
			run = function()
				pose:To("Wait", cfg.TossSeconds * 0.4)
			end,
		},
		{ t = catchAt, run = catch },
		{
			t = catchAt + cfg.AimSeconds,
			run = function()
				if blade then
					blade:SetSwinging(false)
				end
			end,
		},
		{
			t = cfg.Seconds - cfg.FadeSeconds,
			run = function()
				ScreenFade.toBlack(cfg.FadeSeconds)
			end,
		},
	}

	local ok, problem = pcall(function()
		if not Sequencer.play(steps, stop) then
			ScreenFade.toBlack(cfg.FadeSeconds)
			task.wait(cfg.FadeSeconds)
		end
	end)
	if blade then
		blade:Catch()
		blade:SetSwinging(false)
	end
	pose:Destroy()
	lamp:Destroy()
	screen.Enabled = false
	if not ok then
		warn(`[PrepScene] scène interrompue : {tostring(problem)}`)
	end
end

return PrepScene
