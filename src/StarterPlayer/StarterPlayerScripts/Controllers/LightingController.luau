--!strict
-- Éclairage par biome (doc 03 §3) : quand la caméra entre dans le volume d'un biome
-- (Part « Bounds » taguée, attribut BiomeId), transition vers son preset.
-- Hors de tout volume, on garde le biome courant.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Biomes = require(ReplicatedStorage.Config.Biomes)
local BiomeLighting = require(ReplicatedStorage.Shared.BiomeLighting)
local Signal = require(ReplicatedStorage.Shared.Signal)
local World = require(ReplicatedStorage.Config.World)

local LightingController = {}

LightingController.BiomeChanged = Signal.new() -- (biomeId)

local current = "Hub"
local mood: BiomeLighting.Mood? = nil -- ambiance passagère (SetMood), gardée si le biome change

local function contains(part: BasePart, point: Vector3): boolean
	local rel = part.CFrame:PointToObjectSpace(point)
	local half = part.Size / 2
	return math.abs(rel.X) <= half.X and math.abs(rel.Y) <= half.Y and math.abs(rel.Z) <= half.Z
end

local function biomeAt(point: Vector3): string?
	for _, volume in CollectionService:GetTagged(World.Tags.BiomeBounds) do
		if volume:IsA("BasePart") and volume:IsDescendantOf(workspace) and contains(volume, point) then
			local id = volume:GetAttribute("BiomeId")
			if type(id) == "string" and Biomes.ById[id] then
				return id
			end
		end
	end
	return nil
end

function LightingController:GetBiome(): string
	return current
end

-- Pose une ambiance par-dessus l'éclairage du biome (visée Sniper) ; nil rend l'éclairage normal
function LightingController:SetMood(wanted: BiomeLighting.Mood?, seconds: number)
	if mood ~= wanted then
		mood = wanted
		BiomeLighting.apply(current, seconds, nil, mood)
	end
end

function LightingController:Init()
	BiomeLighting.setup()
	BiomeLighting.apply(current, 0)
end

function LightingController:Start()
	-- Le ciel tourne lentement : les nuages dessinés défilent
	local spin = Biomes.Common.Sky.SpinDegreesPerSecond
	local angle = 0
	RunService.RenderStepped:Connect(function(dt)
		local sky = Lighting:FindFirstChildOfClass("Sky")
		if sky then
			angle = (angle + spin * dt) % 360
			sky.SkyboxOrientation = Vector3.new(0, angle, 0)
		end
	end)

	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < World.BiomeCheckSeconds then
			return
		end
		elapsed = 0

		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local biome = biomeAt(camera.CFrame.Position)
		if biome and biome ~= current then
			current = biome
			BiomeLighting.apply(biome, Biomes.Common.TweenSeconds, nil, mood)
			LightingController.BiomeChanged:Fire(biome)
		end
	end)
end

return LightingController
