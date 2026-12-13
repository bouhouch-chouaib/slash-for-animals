--!strict
-- Caméra de la plateforme (doc 02 §4.1, Config/Launch.Show.GaugeCamera) : basse, derrière l'épaule
-- droite, le couloir devant. Le joueur ne bouge pas tant que la jauge est là : elle est fixe.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Launch = require(ReplicatedStorage.Config.Launch)

local BINDING = "LaunchStandCamera"

local StandCamera = {}

local bound = false
local playerFov: number? = nil -- champ de vision du joueur, rendu avec la caméra

-- Pose voulue pour un perso centré en `position`
local function frameFor(position: Vector3): CFrame
	local cfg = Launch.Show.GaugeCamera
	return CFrame.new(position + Vector3.new(cfg.Side, cfg.Height, cfg.Back))
		* CFrame.Angles(0, math.rad(cfg.Yaw), 0)
		* CFrame.Angles(-math.rad(cfg.Pitch), 0, 0)
end

-- Champ de vision à rendre au joueur : à retenir avant que la scène de préparation ne le change
function StandCamera.remember()
	local camera = Workspace.CurrentCamera
	if camera and not playerFov then
		playerFov = camera.FieldOfView
	end
end

-- `instant` : déjà en place (l'écran est noir) ; sinon elle y glisse depuis la caméra actuelle
function StandCamera.start(root: BasePart, instant: boolean)
	local camera = Workspace.CurrentCamera
	if bound or not camera then
		return
	end
	bound = true
	local cfg = Launch.Show.GaugeCamera
	StandCamera.remember()
	local from, fromFov = camera.CFrame, camera.FieldOfView
	local goal = frameFor(root.Position)
	local elapsed = if instant then cfg.TweenSeconds else 0
	camera.CameraType = Enum.CameraType.Scriptable

	RunService:BindToRenderStep(BINDING, Enum.RenderPriority.Camera.Value + 1, function(dt: number)
		elapsed += dt
		local blend = math.clamp(elapsed / cfg.TweenSeconds, 0, 1)
		blend = blend * blend * (3 - 2 * blend)
		camera.CFrame = from:Lerp(goal, blend)
		camera.FieldOfView = fromFov + (cfg.Fov - fromFov) * blend
	end)
end

-- Arrête de suivre : la caméra reste où elle est pour le lancer, ou revient au joueur (`release`)
function StandCamera.stop(release: boolean)
	if bound then
		bound = false
		RunService:UnbindFromRenderStep(BINDING)
	end
	local camera = Workspace.CurrentCamera
	if release and camera then
		camera.CameraType = Enum.CameraType.Custom
		if playerFov then
			camera.FieldOfView = playerFov
			playerFov = nil
		end
	end
end

return StandCamera
