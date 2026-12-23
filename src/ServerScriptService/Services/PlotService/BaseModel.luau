--!strict
-- Modèle de la base d'un plot, selon son niveau (Builders/WorldBuilder/PlotBases). Remplacé sur place quand le joueur
-- l'améliore ; chaque client joue alors sa montée (BaseController).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Biomes = require(ReplicatedStorage.Config.Biomes)
local PlotBasesConfig = require(ReplicatedStorage.Config.PlotBases)
local Plot = require(ReplicatedStorage.Config.Plot)
local World = require(ReplicatedStorage.Config.World)

local Builder = ServerStorage.Builders.WorldBuilder
local Geometry = require(Builder.Geometry) :: any
local Kit = require(Builder.Kit) :: any
local PlotBases = require(Builder.PlotBases) :: any

local BaseModel = {}

local context = {
	Geometry = Geometry,
	Kit = Kit,
	World = World,
	Colors = PlotBasesConfig.Colors,
	Props = Biomes.Props,
	Levels = Plot.Levels,
}

function BaseModel.set(plot: Model, cf: CFrame, level: number)
	local current = plot:FindFirstChild("Base")
	if current and current:GetAttribute("Level") == level then
		return
	end
	Geometry.Tags = World.Tags
	Geometry.Studs = World.Studs
	local model = PlotBases.build(level, cf, context)
	if current then
		current:Destroy()
	end
	model.Parent = plot
end

return BaseModel
