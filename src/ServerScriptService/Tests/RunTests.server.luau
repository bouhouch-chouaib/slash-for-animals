--!strict
-- Lance RollTest au démarrage d'un playtest dans Studio, si l'attribut RunInStudio du dossier Tests est coché.
-- Jamais en ligne (RunService:IsStudio()).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

if not RunService:IsStudio() or script.Parent:GetAttribute("RunInStudio") ~= true then
	return
end

local Shared = ReplicatedStorage.Shared
local Config = ReplicatedStorage.Config
local RollTest = require(script.Parent.RollTest)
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

if result.failed > 0 then
	warn(`[Tests] {result.failed} test(s) en échec`)
end
