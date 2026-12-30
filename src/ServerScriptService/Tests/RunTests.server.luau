--!strict
-- Lance RollTest, WorldTest, EconomyTest, LaunchTest, SniperTest, CaptureTest, ShopTest, AnimalTest,
-- ThrowTest et LightingTest au démarrage d'un playtest dans Studio, si l'attribut RunInStudio du dossier Tests est coché.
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
local LaunchTest = require(script.Parent.LaunchTest)
local SniperTest = require(script.Parent.SniperTest)
local AnimalTest = require(script.Parent.AnimalTest)
local CaptureTest = require(script.Parent.CaptureTest)
local CrossingTest = require(script.Parent.CrossingTest)
local TrafficTest = require(script.Parent.TrafficTest)
local RoamTest = require(script.Parent.RoamTest)
local ShopTest = require(script.Parent.ShopTest)
local LightingTest = require(script.Parent.LightingTest)
local ThrowTest = require(script.Parent.ThrowTest)
local SoundTest = require(script.Parent.SoundTest)
local Strings = require(Shared.Strings)

local SEED = 20261203
local rng = Random.new(SEED)

local result = RollTest.run({
	RollMath = require(Shared.RollMath),
	LaneMath = require(Shared.LaneMath),
	GaugeMath = require(Shared.GaugeMath),
	NumberFormat = require(Shared.NumberFormat),
	Rolls = require(Config.Rolls),
	Zones = require(Config.Zones),
	Animals = require(Config.Animals),
	Launch = require(Config.Launch),
	ClipMath = require(Shared.ClipMath),
	rng = function()
		return rng:NextNumber()
	end,
	log = print,
	stringTables = Strings.Languages,
	languageOf = Strings.languageOf,
})

local world = WorldTest.run({
	World = require(Config.World),
	Zones = require(Config.Zones),
	Dummies = require(Config.Dummies),
	Plot = require(Config.Plot),
	Launch = require(Config.Launch),
	LaneMath = require(Shared.LaneMath),
	WorldLayout = require(Shared.WorldLayout),
	Wind = require(Shared.Wind),
	GroundMarks = require(Shared.GroundMarks),
	log = print,
})

local economy = EconomyTest.run({
	Launch = require(Config.Launch),
	PlotMath = require(Shared.PlotMath),
	TrainingMath = require(Shared.TrainingMath),
	Animals = require(Config.Animals),
	Rolls = require(Config.Rolls),
	Plot = require(Config.Plot),
	Dummies = require(Config.Dummies),
	Zones = require(Config.Zones),
	Provisional = require(Config.Provisional),
	World = require(Config.World),
	Blades = require(Config.Blades),
	Choreo = require(Config.Choreo),
	ChoreoClips = require(Config.ChoreoClips),
	TrainingWeapons = require(Config.TrainingWeapons),
	ChoreoMath = require(Shared.ChoreoMath),
	log = print,
})

local launch = LaunchTest.run({
	GaugeMath = require(Shared.GaugeMath),
	LaneMath = require(Shared.LaneMath),
	RollMath = require(Shared.RollMath),
	WorldLayout = require(Shared.WorldLayout),
	Launch = require(Config.Launch),
	Zones = require(Config.Zones),
	Animals = require(Config.Animals),
	Rolls = require(Config.Rolls),
	World = require(Config.World),
	LancerTiers = require(Config.LancerTiers),
	LancerPoses = require(Config.LancerPoses),
	Impacts = require(Config.Impacts),
	rng = function()
		return rng:NextNumber()
	end,
	log = print,
})

local sniper = SniperTest.run({
	SniperMath = require(Shared.SniperMath),
	LaneMath = require(Shared.LaneMath),
	WorldLayout = require(Shared.WorldLayout),
	Launch = require(Config.Launch),
	Zones = require(Config.Zones),
	World = require(Config.World),
	DashConfig = require(Config.DashConfig),
	DashTiers = require(Config.DashTiers),
	log = print,
})

local capture = CaptureTest.run({
	Apex = require(Config.Apex),
	Diamond = require(Config.Diamond),
	RollMath = require(Shared.RollMath),
	Rolls = require(Config.Rolls),
	Launch = require(Config.Launch),
	Blades = require(Config.Blades),
	DashTiers = require(Config.DashTiers),
	SniperFocus = require(Config.SniperFocus),
	Cinematic = require(Config.Cinematic),
	LancerTiers = require(Config.LancerTiers),
	rng = function()
		return rng:NextNumber()
	end,
	log = print,
})

local shop = ShopTest.run({
	ShopMath = require(Shared.ShopMath),
	Blades = require(Config.Blades),
	Animals = require(Config.Animals),
	Zones = require(Config.Zones),
	Provisional = require(Config.Provisional),
	Sounds = require(Config.Sounds),
	Launch = require(Config.Launch),
	Rolls = require(Config.Rolls),
	RollMath = require(Shared.RollMath),
	Cinematic = require(Config.Cinematic),
	BladeAuras = require(Config.BladeAuras),
	Shop = require(Config.Shop),
	Berries = require(Config.Berries),
	OfferMath = require(Shared.OfferMath),
	Odds = require(Shared.Odds),
	LaneMath = require(Shared.LaneMath),
	WorldLayout = require(Shared.WorldLayout),
	QuestMath = require(Shared.QuestMath),
	Products = require(Config.Products),
	Quests = require(Config.Quests),
	Trails = require(Config.Trails),
	TrailLooks = require(Config.TrailLooks),
	TrailMath = require(Shared.TrailMath),
	Strings = Strings.Languages.en,
	Theme = require(Config.Theme),
	log = print,
})

local animal = AnimalTest.run({
	AnimalAnims = require(Config.AnimalAnims),
	AnimMath = require(Shared.AnimMath),
	Animals = require(Config.Animals),
	log = print,
})

local throw = ThrowTest.run({
	Apex = require(Config.Apex),
	Diamond = require(Config.Diamond),
	World = require(Config.World),
	Throws = require(Config.Throws),
	Impacts = require(Config.Impacts),
	Strikes = require(Config.Strikes),
	ThrowPoses = require(Config.ThrowPoses),
	BladeAuras = require(Config.BladeAuras),
	SoundCues = require(Config.SoundCues),
	RollMath = require(Shared.RollMath),
	Rolls = require(Config.Rolls),
	Blades = require(Config.Blades),
	log = print,
	Dummies = require(Config.Dummies),
	Gifts = require(Config.Gifts),
	Cinematic = require(Config.Cinematic),
})

local sound = SoundTest.run({
	Season = require(Config.Season),
	AnimalSounds = require(Config.AnimalSounds),
	AnimalAnims = require(Config.AnimalAnims),
	AnimMath = require(Shared.AnimMath),
	Music = require(Config.Music),
	Weather = require(Config.Weather),
	SoundCues = require(Config.SoundCues),
	Sounds = require(Config.Sounds),
	DashTiers = require(Config.DashTiers),
	Cinematic = require(Config.Cinematic),
	Blades = require(Config.Blades),
	Throws = require(Config.Throws),
	LancerTiers = require(Config.LancerTiers),
	log = print,
})

local lighting = LightingTest.run({
	Biomes = require(Config.Biomes),
	Zones = require(Config.Zones),
	log = print,
})

local crossing = CrossingTest.run({
	Crossing = require(Shared.Crossing),
	AnimalMoves = require(Config.AnimalMoves),
	AnimalAnims = require(Config.AnimalAnims),
	Animals = require(Config.Animals),
	World = require(Config.World),
	Launch = require(Config.Launch),
	Rolls = require(Config.Rolls),
	rng = function()
		return rng:NextNumber()
	end,
	log = print,
})

local traffic = TrafficTest.run({
	LaneTraffic = require(Shared.LaneTraffic),
	Crossing = require(Shared.Crossing),
	RollMath = require(Shared.RollMath),
	WorldLayout = require(Shared.WorldLayout),
	Animals = require(Config.Animals),
	AnimalMoves = require(Config.AnimalMoves),
	AnimalAnims = require(Config.AnimalAnims),
	Launch = require(Config.Launch),
	Rolls = require(Config.Rolls),
	World = require(Config.World),
	Zones = require(Config.Zones),
	Mystery = require(Config.Mystery),
	log = print,
})

local roam = RoamTest.run({
	Roam = require(Shared.Roam),
	AnimalMoves = require(Config.AnimalMoves),
	AnimalAnims = require(Config.AnimalAnims),
	Animals = require(Config.Animals),
	World = require(Config.World),
	Plot = require(Config.Plot),
	Rolls = require(Config.Rolls),
	rng = function()
		return rng:NextNumber()
	end,
	log = print,
})

local failed = result.failed
	+ world.failed
	+ economy.failed
	+ launch.failed
	+ sniper.failed
	+ capture.failed
	+ shop.failed
	+ animal.failed
	+ lighting.failed
	+ crossing.failed
	+ traffic.failed
	+ roam.failed
	+ throw.failed
	+ sound.failed
if failed > 0 then
	warn(`[Tests] {failed} test(s) en échec`)
end
