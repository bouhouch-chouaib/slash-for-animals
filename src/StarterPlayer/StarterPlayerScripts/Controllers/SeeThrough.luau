--!strict
-- Un grand animal (suiveur ou dans une base) entre la caméra et le joueur devient transparent, chez ce joueur
-- seulement : on voit toujours où on va, même derrière un éléphant colossal. Réglages : Config/Plot.SeeThrough.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local cfg = require(ReplicatedStorage.Config.Plot).SeeThrough

local SeeThrough = {}

local shown: { [Model]: { Value: number } } = setmetatable({}, { __mode = "k" }) :: any

-- L'animal couvre-t-il la ligne qui va de la caméra au joueur ?
local function hides(feet: Vector3, reach: number, height: number): boolean
	local camera = Workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (camera and root and root:IsA("BasePart")) or camera.CameraType == Enum.CameraType.Scriptable then
		return false
	end
	local from, to = camera.CFrame.Position, root.Position
	local line = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local away = Vector3.new(feet.X - from.X, 0, feet.Z - from.Z)
	local along = if line.Magnitude > 0.1 then math.clamp(away:Dot(line) / line:Dot(line), 0, 1) else 0
	local low = from.Y + (to.Y - from.Y) * along
	return (away - line * along).Magnitude < reach * cfg.Reach and low < feet.Y + height
end

-- À appeler à chaque image pour chaque animal affiché
function SeeThrough.step(model: Model, feet: Vector3, reach: number, height: number, dt: number)
	local state = shown[model]
	if height < cfg.MinHeight and (not state or state.Value == 0) then
		return
	end
	if not state then
		state = { Value = 0 }
		shown[model] = state
	end
	local goal = if height >= cfg.MinHeight and hides(feet, reach, height) then cfg.Fade else 0
	local value = state.Value + math.clamp(goal - state.Value, -cfg.PerSecond * dt, cfg.PerSecond * dt)
	if value == state.Value then
		return
	end
	state.Value = value
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = value
		end
	end
end

return SeeThrough
