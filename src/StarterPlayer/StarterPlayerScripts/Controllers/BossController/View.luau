--!strict
-- La caméra du combat : celle de Roblox, que le joueur tourne lui-même, mais plus loin, plus large et relevée de quelques
-- degrés, pour voir la tête du titan (Config/BossScene.View). Le relevé et les secousses s'ajoutent après elle, et sont
-- retirés avant qu'elle ne calcule l'image suivante : elle repart de son propre angle, sinon elle dériverait vers le ciel.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Boss = require(ReplicatedStorage.Config.Boss)
local BossScene = require(ReplicatedStorage.Config.BossScene)
local CameraShake = require(script.Parent.Parent.CameraShake)
local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

export type View = {
	Aim: (self: View, root: BasePart) -> (), -- derrière lui, face au boss
	Follow: (self: View) -> (), -- rend la caméra au joueur
	Hold: (self: View, on: boolean) -> (), -- une cinématique la tient
	Destroy: (self: View) -> (),
}

local BEFORE, AFTER = "BossViewBefore", "BossViewAfter"
local FRAMES = 3 -- le temps que la caméra de Roblox prenne ce qu'on lui demande
local PRIORITY = Enum.RenderPriority.Camera.Value
local cfg = BossScene.View
-- Sur téléphone, plus près : de si loin, le héros n'est plus qu'un point sur un petit écran
local function distance(): number
	return if UIKit.isPhone() then cfg.PhoneDistance else cfg.Distance
end
local tilt = CFrame.Angles(math.rad(cfg.Tilt), 0, 0)

local localPlayer = Players.LocalPlayer

local View = {}

local function wait(frames: number)
	for _ = 1, frames do
		RunService.RenderStepped:Wait()
	end
end

function View.new(): View
	local closest, farthest = localPlayer.CameraMinZoomDistance, localPlayer.CameraMaxZoomDistance
	local first = Workspace.CurrentCamera :: Camera
	local fov = first.FieldOfView
	local zoom = math.clamp((first.CFrame.Position - first.Focus.Position).Magnitude, closest, farthest)
	local held, over = false, false
	local turn = 0
	local plain, shown = CFrame.identity, nil :: CFrame?

	RunService:BindToRenderStep(BEFORE, PRIORITY - 1, function()
		local camera = Workspace.CurrentCamera
		if camera and shown and camera.CFrame == shown then
			camera.CFrame = plain
		end
		shown = nil
	end)
	RunService:BindToRenderStep(AFTER, PRIORITY + 1, function()
		local camera = Workspace.CurrentCamera
		if camera and camera.CameraType ~= Enum.CameraType.Scriptable then
			plain = camera.CFrame
			camera.CFrame = plain * tilt * CameraShake.offset()
			shown = camera.CFrame
			camera.FieldOfView = cfg.Fov
		end
	end)

	local view = {} :: View
	-- Sur téléphone, `Custom` tourne avec le perso : projeté de côté, il perdrait le boss de vue ; `Track` est la même
	-- caméra, qui ne tourne qu'au doigt
	function view:Follow()
		local camera = Workspace.CurrentCamera
		if camera and not held then
			local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
			camera.CameraType = if touch and not over then Enum.CameraType.Track else Enum.CameraType.Custom
		end
	end

	-- On reprend la main à la caméra de Roblox pendant quelques images : sur téléphone, elle se cale sur sa place d'avant (le
	-- lobby) et se retournerait dos au boss ; ainsi elle l'oublie
	function view:Aim(root: BasePart)
		local camera = Workspace.CurrentCamera
		if not camera or held then
			return
		end
		turn += 1
		local mine = turn
		local at = root.Position + Vector3.yAxis * 1.5
		local toward = (Vector3.new(Boss.Arena.X, at.Y, Boss.Arena.Z - Boss.Arena.Radius) - at).Unit
		local look = CFrame.lookAlong(at, toward) * CFrame.Angles(math.rad(-cfg.Down), 0, 0)
		camera.CameraType = Enum.CameraType.Scriptable
		local away = distance()
		camera.CFrame = look * CFrame.new(0, 0, away)
		camera.FieldOfView = cfg.Fov
		localPlayer.CameraMaxZoomDistance = math.max(farthest, away)
		localPlayer.CameraMinZoomDistance = away
		task.spawn(function()
			wait(FRAMES)
			if turn ~= mine then
				return
			end
			view:Follow()
			wait(FRAMES)
			if turn == mine then
				localPlayer.CameraMinZoomDistance = closest
			end
		end)
	end

	function view:Hold(on: boolean)
		held = on
		turn += 1
		local camera = Workspace.CurrentCamera
		if camera and on then
			camera.CameraType = Enum.CameraType.Scriptable
		end
	end

	function view:Destroy()
		RunService:UnbindFromRenderStep(BEFORE)
		RunService:UnbindFromRenderStep(AFTER)
		held, over = false, true
		turn += 1
		local mine = turn
		local camera = Workspace.CurrentCamera
		if camera then
			if shown and camera.CFrame == shown then
				camera.CFrame = plain
			end
			camera.FieldOfView = fov
		end
		view:Follow()
		-- Son recul d'avant, puis il zoome comme il veut
		localPlayer.CameraMinZoomDistance = closest
		localPlayer.CameraMaxZoomDistance = zoom
		task.spawn(function()
			wait(FRAMES)
			if turn == mine then
				localPlayer.CameraMaxZoomDistance = farthest
			end
		end)
	end
	return view
end

return View
