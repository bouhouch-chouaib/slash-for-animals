--!strict
-- Lance RollTest, WorldTest et EconomyTest au démarrage d'un playtest dans Studio, si l'attribut RunInStudio du dossier Tests est coché.
-- Jamais en ligne (RunService:IsStudio()).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

if not RunService:IsStudio() or script.Parent:GetAttribute("RunInStudio") ~= true then
	return
end

local Shared = ReplicatedStorage.Shared
local Config = ReplicatedStorage.Config
local RollTest = require(script.Parent.RollTest)
local WorldTest = require(script.Parent.WorldTest)
local EconomyTest = require(script.Parent.EconomyTest)
local Strings = require(Shared.Strings)

local SEED = 20261203
local rng = Random.new(SEED)

local result = RollTest.run({
	RollMath = require(Shared.RollMath),
	LaneMath = require(Shared.LaneMath),
	NumberFormat = require(Shared.NumberFormat),
	Rolls = require(Config.Rolls),
	Zones = require(Config.Zones),
	Animals = require(Config.Animals),
	Launch = require(Config.Launch),
	rng = function()
		return rng:NextNumber()
	end,
	log = print,
	stringTables = Strings.Languages,
})

local world = WorldTest.run({
	World = require(Config.World),
	Zones = require(Config.Zones),
	Launch = require(Config.Launch),
	LaneMath = require(Shared.LaneMath),
	WorldLayout = require(Shared.WorldLayout),
	log = print,
})

local economy = EconomyTest.run({
	PlotMath = require(Shared.PlotMath),
	TrainingMath = require(Shared.TrainingMath),
	Animals = require(Config.Animals),
	Rolls = require(Config.Rolls),
	Plot = require(Config.Plot),
	Dummies = require(Config.Dummies),
	Zones = require(Config.Zones),
	Provisional = require(Config.Provisional),
	log = print,
})

local failed = result.failed + world.failed + economy.failed
if failed > 0 then
	warn(`[Tests] {failed} test(s) en échec`)
end
