--!strict
-- Les passages du couloir (Shared/LaneTraffic) avec la config du jeu : le même calcul pour le serveur
-- (LaunchService) et pour le client (AmbientController). Graine : attribut « LaneSeed » du Workspace.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage.Config
local AnimalAnims = require(Config.AnimalAnims)
local AnimalMoves = require(Config.AnimalMoves)
local Animals = require(Config.Animals)
local Launch = require(Config.Launch)
local Mystery = require(Config.Mystery)
local Rolls = require(Config.Rolls)
local Weather = require(Config.Weather)
local World = require(Config.World)
local Zones = require(Config.Zones)
local Crossing = require(script.Parent.Crossing)
local LaneTraffic = require(script.Parent.LaneTraffic)
local RollMath = require(script.Parent.RollMath)
local WeatherMath = require(script.Parent.WeatherMath)
local WorldLayout = require(script.Parent.WorldLayout)

local Lane = {}

Lane.SeedAttribute = "LaneSeed"
Lane.Weather = "Weather" -- sources des animaux de passage
Lane.Mystery = Mystery.Id

function Lane.traffic(seed: number): LaneTraffic.Traffic
	return LaneTraffic.new({
		Seed = seed,
		Animals = Animals,
		AnimalMoves = AnimalMoves,
		AnimalAnims = AnimalAnims,
		Launch = Launch,
		Rolls = Rolls,
		World = World,
		Zones = Zones,
		Crossing = Crossing,
		RollMath = RollMath,
		WorldLayout = WorldLayout,
	})
end

-- Visite d'un animal de passage annoncé par le serveur. `zoneId` : le seul biome où il passe (nil : tous)
function Lane.visit(source: string, id: string, at: number, untilAt: number, zoneId: string?): LaneTraffic.Visit
	if source == Lane.Mystery then
		return {
			Source = source,
			Id = id,
			At = at,
			Until = untilAt,
			Zone = zoneId,
			OneIn = 1 / Mystery.ById[id].Draw,
			Pause = Mystery.Pause,
			Enter = Mystery.Glitch.Enter,
			Leave = Mystery.Glitch.Leave,
		}
	end
	local rare = false
	for _, event in Weather.List do
		for _, guest in event.Guests do
			rare = rare or (guest.Id == id and guest.Rare)
		end
	end
	local pause = Weather.Guests.Pause
	return {
		Source = source,
		Id = id,
		At = at,
		Until = untilAt,
		Zone = zoneId,
		OneIn = 1 / WeatherMath.drawChance(rare, Weather :: any),
		Pause = if rare then pause.Rare else pause.Common,
	}
end

return Lane
