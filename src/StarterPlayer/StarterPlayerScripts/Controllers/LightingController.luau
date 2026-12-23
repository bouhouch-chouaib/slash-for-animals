--!strict
-- Éclairage par biome (doc 03 §3) : quand la caméra entre dans le volume d'un biome
-- (Part « Bounds » taguée, attribut BiomeId), transition vers son preset.
-- Hors de tout volume, on garde le biome courant.
-- Deux couches par-dessus : l'événement météo (SetWeather : ciel et ambiance, WeatherController), puis l'ambiance
-- passagère d'une scène (SetMood), qui l'emporte.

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
-- Ciel et ambiance d'un événement météo : `Hub` dans le lobby, `Lane` dans le couloir
export type Weather = {
	Skybox: { [string]: string }?, -- nil : le ciel du jour reste
	Light: { Hub: BiomeLighting.Mood, Lane: BiomeLighting.Mood },
	Spin: number,
}
local weather: Weather? = nil
local mainSky: Sky? = nil -- gardé ici : les scènes le retirent de Lighting et le remettent
local angle = 0
local ahead = 0

-- Les deux couches réunies, celle de la scène par-dessus
local function layers(): BiomeLighting.Mood?
	local under: BiomeLighting.Mood? = if weather
		then (if current == "Hub" then weather.Light.Hub else weather.Light.Lane)
		else nil
	if not under or not mood then
		return mood or under
	end
	local merged = {}
	for _, layer in { under, mood } do
		for class, props in layer do
			merged[class] = merged[class] or {}
			for prop, value in props do
				merged[class][prop] = value
			end
		end
	end
	return merged
end

local function apply(seconds: number)
	BiomeLighting.apply(current, seconds, nil, layers())
end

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

-- La caméra vise de haut et de loin : la lumière est celle du biome qu'elle regarde, `studs` plus loin dans le couloir
function LightingController:SetAhead(studs: number)
	ahead = studs
end

function LightingController:GetBiome(): string
	return current
end

-- Pose une ambiance par-dessus l'éclairage du biome (visée Sniper) ; nil rend l'éclairage normal
function LightingController:SetMood(wanted: BiomeLighting.Mood?, seconds: number)
	if mood ~= wanted then
		mood = wanted
		apply(seconds)
	end
end

-- Une scène tient-elle la lumière ?
function LightingController:HasMood(): boolean
	return mood ~= nil
end

-- Événement météo : change le ciel et pose son ambiance sous celle des scènes ; nil rend le ciel du jour
function LightingController:SetWeather(wanted: Weather?, seconds: number)
	weather = wanted
	angle = 0
	if mainSky then
		local sky = if wanted then wanted.Skybox else nil
		for face, id in sky or Biomes.Common.Sky.Skybox do
			(mainSky :: any)["Skybox" .. face] = id
		end
		mainSky.CelestialBodiesShown = sky == nil
	end
	-- Pendant une scène, sa lumière ne bouge pas : l'événement sera là à la fin
	if mood == nil then
		apply(seconds)
	end
end

function LightingController:Init()
	BiomeLighting.setup()
	mainSky = Lighting:FindFirstChildOfClass("Sky")
	apply(0)
end

function LightingController:Start()
	-- Le ciel tourne lentement : les nuages dessinés défilent
	RunService.RenderStepped:Connect(function(dt)
		if mainSky then
			local spin = if weather and weather.Skybox then weather.Spin else Biomes.Common.Sky.SpinDegreesPerSecond
			angle = (angle + spin * dt) % 360
			mainSky.SkyboxOrientation = Vector3.new(0, angle, 0)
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
		local biome = biomeAt(camera.CFrame.Position - Vector3.zAxis * ahead)
		if biome and biome ~= current then
			current = biome
			apply(Biomes.Common.TweenSeconds)
			LightingController.BiomeChanged:Fire(biome)
		end
	end)
end

return LightingController
