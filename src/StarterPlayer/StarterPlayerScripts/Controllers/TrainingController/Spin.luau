--!strict
-- Pièces animées des mannequins (Config/Dummies.Spinners) : chaque Motor6D tagué DummySpin (posé par
-- le serveur, attribut SpinSpeed en degrés/s) tourne autour de son axe vertical. Le même angle pour
-- tous les joueurs à un instant donné n'est pas nécessaire : c'est du décor.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local World = require(ReplicatedStorage.Config.World)

local Spin = {}

local speeds: { [Motor6D]: number } = {} -- radians par seconde
local connection: RBXScriptConnection? = nil

local function update()
	local now = os.clock()
	for motor, speed in speeds do
		if motor.Parent then
			motor.Transform = CFrame.Angles(0, now * speed, 0)
		else
			speeds[motor] = nil
		end
	end
	if next(speeds) == nil and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function add(instance: Instance)
	if not instance:IsA("Motor6D") then
		return
	end
	local speed = instance:GetAttribute("SpinSpeed")
	if typeof(speed) ~= "number" then
		return
	end
	speeds[instance] = math.rad(speed)
	if not connection then
		connection = RunService.RenderStepped:Connect(update)
	end
end

function Spin.start()
	local tag = World.Tags.DummySpin
	for _, instance in CollectionService:GetTagged(tag) do
		add(instance)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(instance)
		if instance:IsA("Motor6D") then
			speeds[instance] = nil
		end
	end)
end

return Spin
