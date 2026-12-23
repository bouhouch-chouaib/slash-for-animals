--!strict
-- Fin d'une capture, commune au Lancer et au Sniper (doc 07 §D) : fondu au noir, le serveur ramène le joueur devant sa
-- base avec l'animal dans les mains, la caméra se pose derrière lui, face à la base, et l'image revient.
-- Réglages : Config/Launch.Return.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Launch = require(ReplicatedStorage.Config.Launch)
local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local World = require(ReplicatedStorage.Config.World)
local Net = require(ReplicatedStorage.Shared.Net)
local DataController = require(script.Parent.DataController)
local HoldController = require(script.Parent.HoldController)
local PlotController = require(script.Parent.PlotController)

local localPlayer = Players.LocalPlayer
local ScreenFade = require(localPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("ScreenFade"))

local Homecoming = {}

local function isHome(root: BasePart): boolean
	local plot = PlotController:GetOwnPlot()
	local floor = plot and plot.PrimaryPart
	if not floor then
		return root.Position.Z >= 0
	end
	local hub = World.Hub
	local away = (root.Position - floor.Position) * Vector3.new(1, 0, 1)
	return away.Magnitude < hub.PlotSize / 2 + hub.PlotReturnFront + Launch.Return.Slack
end

-- `whileBlack` : ranger le spectacle, une fois l'écran noir. `prize` : une prise est attendue dans les mains
function Homecoming.play(root: BasePart, prize: boolean, whileBlack: () -> ())
	local cfg = Launch.Return
	ScreenFade.toBlack(cfg.FadeSeconds)
	task.wait(cfg.FadeSeconds)
	-- Même si le rangement échoue, le joueur doit revenir
	local ok, problem = pcall(whileBlack)
	Net.event("CaptureFinished"):FireServer()

	local limit = os.clock() + cfg.WaitSeconds
	local retryAt = os.clock() + cfg.RetrySeconds
	while os.clock() < limit and root.Parent and not isHome(root) do
		task.wait()
		if os.clock() >= retryAt then
			retryAt = os.clock() + cfg.RetrySeconds
			Net.event("CaptureFinished"):FireServer()
		end
	end
	limit = os.clock() + cfg.PrizeSeconds
	while prize and os.clock() < limit and (localPlayer:GetAttribute("Carried") or "") == "" do
		task.wait()
	end

	local camera = Workspace.CurrentCamera
	local closest = localPlayer.CameraMinZoomDistance
	if camera then
		if root.Parent and isHome(root) then
			local frame = root.CFrame
			local eye = cfg.Camera
			task.wait() -- l'animal est dessiné : sa hauteur est connue
			local back = math.clamp((HoldController:MyHeight() + eye.Body) * eye.PerStud, eye.Back, eye.Most)
			camera.CFrame = CFrame.lookAt(
				frame * Vector3.new(0, eye.Height, back),
				frame * Vector3.new(0, eye.LookHeight, -eye.LookAhead)
			)
			if DataController:InTutorial() then
				local side = Tutorial.Camera.Home
				local from = Vector3.new(-side.Side, side.Up, side.Back) * (back / eye.Back) -- un grand animal tient aussi à l'écran
				camera.CFrame = CFrame.lookAt(frame * from, frame * Vector3.new(0, side.LookUp, -side.LookAhead))
				back = from.Magnitude
			end
			-- La caméra du joueur garde son propre recul : on le force, puis on lui rend la main
			localPlayer.CameraMinZoomDistance = back
		end
		camera.CameraType = Enum.CameraType.Custom
	end
	task.wait(cfg.BlackSeconds) -- les bras se lèvent, l'animal est en place
	localPlayer.CameraMinZoomDistance = closest
	ScreenFade.clear(cfg.FadeSeconds)
	if not ok then
		error(problem, 0)
	end
end

return Homecoming
