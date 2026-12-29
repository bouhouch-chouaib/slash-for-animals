--!strict
-- L'entrée du titan (`Arrive`) et sa fin (`Defeat`), à l'écran (doc 14 §5) : caméra, bandes noires, répliques, sons, bouton
-- PASSER, joueurs cachés, et le professeur. Le titan et ses effets sont joués par Machine, à la même heure. Tout dépend de
-- l'heure du serveur : chacun voit la même chose au même instant. Réglages : Config/BossScene.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Boss = require(ReplicatedStorage.Config.Boss)
local BossScene = require(ReplicatedStorage.Config.BossScene)
local BossActor = require(ReplicatedStorage.Shared.BossActor)
local BossPose = require(ReplicatedStorage.Shared.BossPose)
local Strings = require(ReplicatedStorage.Shared.Strings)
local CinematicController = require(script.Parent.Parent.CinematicController)
local Crowd = require(script.Parent.Parent.LaunchController.Crowd)
local SoundController = require(script.Parent.Parent.SoundController)

export type Scene = {
	Step: (self: Scene, now: number) -> boolean, -- faux : elle est finie
	Destroy: (self: Scene) -> (),
}

local LATE = 0.3 -- un son en retard de plus que ça ne part pas
local HUSH = 0.25

local Scene = {}

local function controls(): any
	local scripts = Players.LocalPlayer:FindFirstChild("PlayerScripts")
	local module = scripts and scripts:FindFirstChild("PlayerModule")
	if not module then
		return nil
	end
	local ok, made = pcall(function()
		return (require :: any)(module):GetControls()
	end)
	return if ok then made else nil
end

-- Le serveur le range sous l'arène (BossService/Arena) ; il n'en faut qu'une copie, l'explosion le noircit
local function professor(origin: CFrame): BossActor.Actor?
	local arena = Workspace:FindFirstChild("BossArena")
	local source = arena and arena:FindFirstChild("ProfessorMidnight")
	if not source or not source:IsA("Model") or not source:FindFirstChild("Professor__Body", true) then
		return nil
	end
	local made = source:Clone()
	made.Parent = Workspace
	return BossActor.new(made, origin)
end

-- `start` : l'heure annoncée par le serveur
function Scene.new(name: string, start: number, onSkip: () -> ()): Scene
	local origin = CFrame.new(Boss.Arena.X, Boss.Arena.Y, Boss.Arena.Z)
	local actor = professor(origin)
	local screen = CinematicController:Hud()
	local moves = controls()
	if moves then
		moves:Disable()
	end
	Crowd.start(origin.Position, BossScene.HideRadius)
	screen:Bars(true)
	screen:Skip(onSkip)
	local played = 0

	local scene = {} :: Scene
	function scene:Step(now: number): boolean
		local since = now - start
		if since >= BossScene.Clips[name].Seconds then
			return false
		end
		local camera = Workspace.CurrentCamera
		if camera then
			local view, fov = BossPose.camera(name, math.max(since, 0))
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame, camera.FieldOfView = origin * view, fov
		end
		if actor then
			BossActor.apply(actor, math.max(since, 0), name)
		end
		local said: string? = nil
		for _, line in BossScene.Lines[name] or {} do
			if since >= line[2] and since < line[3] then
				said = Strings.get(line[1])
			end
		end
		screen:Line(said)
		local cues = BossScene.Cues[name]
		while played < #cues and since >= cues[played + 1][2] do
			played += 1
			if since < cues[played][2] + LATE then
				SoundController:Play(cues[played][1])
			end
		end
		return true
	end

	function scene:Destroy()
		if Workspace:GetServerTimeNow() - start < BossScene.Clips[name].Seconds then
			SoundController:Hush(HUSH)
		end
		screen:Line(nil)
		screen:Skip(nil)
		screen:Bars(false)
		Crowd.stop()
		if moves then
			moves:Enable()
		end
		if actor then
			actor.Model:Destroy()
		end
	end
	return scene
end

return Scene
