-- Lance les tests purs hors de Studio : `lune run tests/run-tests`
-- Mêmes modules que dans Studio (src/ServerScriptService/Tests), graine fixe.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local src = "../src"
local RollTest = require(src .. "/ServerScriptService/Tests/RollTest")
local WorldTest = require(src .. "/ServerScriptService/Tests/WorldTest")
local EconomyTest = require(src .. "/ServerScriptService/Tests/EconomyTest")
local LaunchTest = require(src .. "/ServerScriptService/Tests/LaunchTest")
local SniperTest = require(src .. "/ServerScriptService/Tests/SniperTest")
local CaptureTest = require(src .. "/ServerScriptService/Tests/CaptureTest")
local AnimalTest = require(src .. "/ServerScriptService/Tests/AnimalTest")
local CrossingTest = require(src .. "/ServerScriptService/Tests/CrossingTest")
local TrafficTest = require(src .. "/ServerScriptService/Tests/TrafficTest")
local RoamTest = require(src .. "/ServerScriptService/Tests/RoamTest")
local ThrowTest = require(src .. "/ServerScriptService/Tests/ThrowTest")
local SoundTest = require(src .. "/ServerScriptService/Tests/SoundTest")
local ShopTest = require(src .. "/ServerScriptService/Tests/ShopTest")
local LightingTest = require(src .. "/ServerScriptService/Tests/LightingTest")
local WeatherTest = require(src .. "/ServerScriptService/Tests/WeatherTest")
local MysteryTest = require(src .. "/ServerScriptService/Tests/MysteryTest")
local DailyTest = require(src .. "/ServerScriptService/Tests/DailyTest")
local QuestTest = require(src .. "/ServerScriptService/Tests/QuestTest")
local LeaderboardTest = require(src .. "/ServerScriptService/Tests/LeaderboardTest")
local TutorialTest = require(src .. "/ServerScriptService/Tests/TutorialTest")
local LoadingTest = require(src .. "/ServerScriptService/Tests/LoadingTest")
local MetricsTest = require(src .. "/ServerScriptService/Tests/MetricsTest")
local AdminTest = require(src .. "/ServerScriptService/Tests/AdminTest")
local BadgeTest = require(src .. "/ServerScriptService/Tests/BadgeTest")
local SeasonTest = require(src .. "/ServerScriptService/Tests/SeasonTest")
local GiftTest = require(src .. "/ServerScriptService/Tests/GiftTest")
local BossTest = require(src .. "/ServerScriptService/Tests/BossTest")
local NewYearTest = require(src .. "/ServerScriptService/Tests/NewYearTest")

local SEED = 20261203
math.randomseed(SEED)

local result = RollTest.run({
	RollMath = require(src .. "/ReplicatedStorage/Shared/RollMath"),
	LaneMath = require(src .. "/ReplicatedStorage/Shared/LaneMath"),
	GaugeMath = require(src .. "/ReplicatedStorage/Shared/GaugeMath"),
	NumberFormat = require(src .. "/ReplicatedStorage/Shared/NumberFormat"),
	Rolls = require(src .. "/ReplicatedStorage/Config/Rolls"),
	Zones = require(src .. "/ReplicatedStorage/Config/Zones"),
	Animals = require(src .. "/ReplicatedStorage/Config/Animals"),
	Launch = require(src .. "/ReplicatedStorage/Config/Launch"),
	ClipMath = require(src .. "/ReplicatedStorage/Shared/ClipMath"),
	rng = function()
		return math.random()
	end,
	log = print,
	stringTables = {
		en = require(src .. "/ReplicatedStorage/Shared/Strings/En"),
		fr = require(src .. "/ReplicatedStorage/Shared/Strings/Fr"),
	},
})

local world = WorldTest.run({
	World = require(src .. "/ReplicatedStorage/Config/World"),
	Zones = require(src .. "/ReplicatedStorage/Config/Zones"),
	Dummies = require(src .. "/ReplicatedStorage/Config/Dummies"),
	Plot = require(src .. "/ReplicatedStorage/Config/Plot"),
	Launch = require(src .. "/ReplicatedStorage/Config/Launch"),
	LaneMath = require(src .. "/ReplicatedStorage/Shared/LaneMath"),
	WorldLayout = require(src .. "/ReplicatedStorage/Shared/WorldLayout"),
	Wind = require(src .. "/ReplicatedStorage/Shared/Wind"),
	GroundMarks = require(src .. "/ReplicatedStorage/Shared/GroundMarks"),
	log = print,
})

local economy = EconomyTest.run({
	Launch = require(src .. "/ReplicatedStorage/Config/Launch"),
	PlotMath = require(src .. "/ReplicatedStorage/Shared/PlotMath"),
	TrainingMath = require(src .. "/ReplicatedStorage/Shared/TrainingMath"),
	Animals = require(src .. "/ReplicatedStorage/Config/Animals"),
	Rolls = require(src .. "/ReplicatedStorage/Config/Rolls"),
	Plot = require(src .. "/ReplicatedStorage/Config/Plot"),
	Dummies = require(src .. "/ReplicatedStorage/Config/Dummies"),
	Zones = require(src .. "/ReplicatedStorage/Config/Zones"),
	Provisional = require(src .. "/ReplicatedStorage/Config/Provisional"),
	World = require(src .. "/ReplicatedStorage/Config/World"),
	Blades = require(src .. "/ReplicatedStorage/Config/Blades"),
	Choreo = require(src .. "/ReplicatedStorage/Config/Choreo"),
	ChoreoClips = require(src .. "/ReplicatedStorage/Config/ChoreoClips"),
	TrainingWeapons = require(src .. "/ReplicatedStorage/Config/TrainingWeapons"),
	ChoreoMath = require(src .. "/ReplicatedStorage/Shared/ChoreoMath"),
	log = print,
})

local launch = LaunchTest.run({
	GaugeMath = require(src .. "/ReplicatedStorage/Shared/GaugeMath"),
	LaneMath = require(src .. "/ReplicatedStorage/Shared/LaneMath"),
	RollMath = require(src .. "/ReplicatedStorage/Shared/RollMath"),
	WorldLayout = require(src .. "/ReplicatedStorage/Shared/WorldLayout"),
	Launch = require(src .. "/ReplicatedStorage/Config/Launch"),
	Zones = require(src .. "/ReplicatedStorage/Config/Zones"),
	Animals = require(src .. "/ReplicatedStorage/Config/Animals"),
	Rolls = require(src .. "/ReplicatedStorage/Config/Rolls"),
	World = require(src .. "/ReplicatedStorage/Config/World"),
	LancerTiers = require(src .. "/ReplicatedStorage/Config/LancerTiers"),
	LancerPoses = require(src .. "/ReplicatedStorage/Config/LancerPoses"),
	Impacts = require(src .. "/ReplicatedStorage/Config/Impacts"),
	rng = function()
		return math.random()
	end,
	log = print,
})

local sniper = SniperTest.run({
	SniperMath = require(src .. "/ReplicatedStorage/Shared/SniperMath"),
	LaneMath = require(src .. "/ReplicatedStorage/Shared/LaneMath"),
	WorldLayout = require(src .. "/ReplicatedStorage/Shared/WorldLayout"),
	Launch = require(src .. "/ReplicatedStorage/Config/Launch"),
	Zones = require(src .. "/ReplicatedStorage/Config/Zones"),
	World = require(src .. "/ReplicatedStorage/Config/World"),
	DashConfig = require(src .. "/ReplicatedStorage/Config/DashConfig"),
	DashTiers = require(src .. "/ReplicatedStorage/Config/DashTiers"),
	log = print,
})

local capture = CaptureTest.run({
	Apex = require(src .. "/ReplicatedStorage/Config/Apex"),
	Diamond = require(src .. "/ReplicatedStorage/Config/Diamond"),
	RollMath = require(src .. "/ReplicatedStorage/Shared/RollMath"),
	Rolls = require(src .. "/ReplicatedStorage/Config/Rolls"),
	Launch = require(src .. "/ReplicatedStorage/Config/Launch"),
	Blades = require(src .. "/ReplicatedStorage/Config/Blades"),
	DashTiers = require(src .. "/ReplicatedStorage/Config/DashTiers"),
	SniperFocus = require(src .. "/ReplicatedStorage/Config/SniperFocus"),
	Cinematic = require(src .. "/ReplicatedStorage/Config/Cinematic"),
	LancerTiers = require(src .. "/ReplicatedStorage/Config/LancerTiers"),
	rng = function()
		return math.random()
	end,
	log = print,
})

local shop = ShopTest.run({
	ShopMath = require(src .. "/ReplicatedStorage/Shared/ShopMath"),
	Blades = require(src .. "/ReplicatedStorage/Config/Blades"),
	Animals = require(src .. "/ReplicatedStorage/Config/Animals"),
	Zones = require(src .. "/ReplicatedStorage/Config/Zones"),
	Provisional = require(src .. "/ReplicatedStorage/Config/Provisional"),
	Sounds = require(src .. "/ReplicatedStorage/Config/Sounds"),
	Launch = require(src .. "/ReplicatedStorage/Config/Launch"),
	Rolls = require(src .. "/ReplicatedStorage/Config/Rolls"),
	RollMath = require(src .. "/ReplicatedStorage/Shared/RollMath"),
	Cinematic = require(src .. "/ReplicatedStorage/Config/Cinematic"),
	BladeAuras = require(src .. "/ReplicatedStorage/Config/BladeAuras"),
	Shop = require(src .. "/ReplicatedStorage/Config/Shop"),
	Berries = require(src .. "/ReplicatedStorage/Config/Berries"),
	OfferMath = require(src .. "/ReplicatedStorage/Shared/OfferMath"),
	Odds = require(src .. "/ReplicatedStorage/Shared/Odds"),
	LaneMath = require(src .. "/ReplicatedStorage/Shared/LaneMath"),
	WorldLayout = require(src .. "/ReplicatedStorage/Shared/WorldLayout"),
	QuestMath = require(src .. "/ReplicatedStorage/Shared/QuestMath"),
	Products = require(src .. "/ReplicatedStorage/Config/Products"),
	Quests = require(src .. "/ReplicatedStorage/Config/Quests"),
	Trails = require(src .. "/ReplicatedStorage/Config/Trails"),
	TrailLooks = require(src .. "/ReplicatedStorage/Config/TrailLooks"),
	TrailMath = require(src .. "/ReplicatedStorage/Shared/TrailMath"),
	Strings = require(src .. "/ReplicatedStorage/Shared/Strings/En"),
	log = print,
})

local animal = AnimalTest.run({
	AnimalAnims = require(src .. "/ReplicatedStorage/Config/AnimalAnims"),
	AnimMath = require(src .. "/ReplicatedStorage/Shared/AnimMath"),
	Animals = require(src .. "/ReplicatedStorage/Config/Animals"),
	log = print,
})

local crossing = CrossingTest.run({
	Crossing = require(src .. "/ReplicatedStorage/Shared/Crossing"),
	AnimalMoves = require(src .. "/ReplicatedStorage/Config/AnimalMoves"),
	AnimalAnims = require(src .. "/ReplicatedStorage/Config/AnimalAnims"),
	Animals = require(src .. "/ReplicatedStorage/Config/Animals"),
	World = require(src .. "/ReplicatedStorage/Config/World"),
	Launch = require(src .. "/ReplicatedStorage/Config/Launch"),
	Rolls = require(src .. "/ReplicatedStorage/Config/Rolls"),
	rng = function()
		return math.random()
	end,
	log = print,
})

local traffic = TrafficTest.run({
	LaneTraffic = require(src .. "/ReplicatedStorage/Shared/LaneTraffic"),
	Crossing = require(src .. "/ReplicatedStorage/Shared/Crossing"),
	RollMath = require(src .. "/ReplicatedStorage/Shared/RollMath"),
	WorldLayout = require(src .. "/ReplicatedStorage/Shared/WorldLayout"),
	Animals = require(src .. "/ReplicatedStorage/Config/Animals"),
	AnimalMoves = require(src .. "/ReplicatedStorage/Config/AnimalMoves"),
	AnimalAnims = require(src .. "/ReplicatedStorage/Config/AnimalAnims"),
	Launch = require(src .. "/ReplicatedStorage/Config/Launch"),
	Rolls = require(src .. "/ReplicatedStorage/Config/Rolls"),
	World = require(src .. "/ReplicatedStorage/Config/World"),
	Zones = require(src .. "/ReplicatedStorage/Config/Zones"),
	Mystery = require(src .. "/ReplicatedStorage/Config/Mystery"),
	log = print,
})

-- Graine remise à zéro : le tirage ne dépend pas du nombre d'animaux que les tests d'avant ont consommé
math.randomseed(SEED)
local roam = RoamTest.run({
	Roam = require(src .. "/ReplicatedStorage/Shared/Roam"),
	AnimalMoves = require(src .. "/ReplicatedStorage/Config/AnimalMoves"),
	AnimalAnims = require(src .. "/ReplicatedStorage/Config/AnimalAnims"),
	Animals = require(src .. "/ReplicatedStorage/Config/Animals"),
	World = require(src .. "/ReplicatedStorage/Config/World"),
	Plot = require(src .. "/ReplicatedStorage/Config/Plot"),
	Rolls = require(src .. "/ReplicatedStorage/Config/Rolls"),
	rng = function()
		return math.random()
	end,
	reseed = function()
		math.randomseed(SEED)
	end,
	log = print,
})

local throw = ThrowTest.run({
	Apex = require(src .. "/ReplicatedStorage/Config/Apex"),
	Diamond = require(src .. "/ReplicatedStorage/Config/Diamond"),
	World = require(src .. "/ReplicatedStorage/Config/World"),
	Throws = require(src .. "/ReplicatedStorage/Config/Throws"),
	Impacts = require(src .. "/ReplicatedStorage/Config/Impacts"),
	Strikes = require(src .. "/ReplicatedStorage/Config/Strikes"),
	ThrowPoses = require(src .. "/ReplicatedStorage/Config/ThrowPoses"),
	BladeAuras = require(src .. "/ReplicatedStorage/Config/BladeAuras"),
	SoundCues = require(src .. "/ReplicatedStorage/Config/SoundCues"),
	RollMath = require(src .. "/ReplicatedStorage/Shared/RollMath"),
	Rolls = require(src .. "/ReplicatedStorage/Config/Rolls"),
	Blades = require(src .. "/ReplicatedStorage/Config/Blades"),
	log = print,
	Dummies = require(src .. "/ReplicatedStorage/Config/Dummies"),
	Gifts = require(src .. "/ReplicatedStorage/Config/Gifts"),
	Cinematic = require(src .. "/ReplicatedStorage/Config/Cinematic"),
})

local sound = SoundTest.run({
	Season = require(src .. "/ReplicatedStorage/Config/Season"),
	AnimalSounds = require(src .. "/ReplicatedStorage/Config/AnimalSounds"),
	AnimalAnims = require(src .. "/ReplicatedStorage/Config/AnimalAnims"),
	AnimMath = require(src .. "/ReplicatedStorage/Shared/AnimMath"),
	Music = require(src .. "/ReplicatedStorage/Config/Music"),
	Weather = require(src .. "/ReplicatedStorage/Config/Weather"),
	SoundCues = require(src .. "/ReplicatedStorage/Config/SoundCues"),
	Sounds = require(src .. "/ReplicatedStorage/Config/Sounds"),
	DashTiers = require(src .. "/ReplicatedStorage/Config/DashTiers"),
	Cinematic = require(src .. "/ReplicatedStorage/Config/Cinematic"),
	Blades = require(src .. "/ReplicatedStorage/Config/Blades"),
	Throws = require(src .. "/ReplicatedStorage/Config/Throws"),
	LancerTiers = require(src .. "/ReplicatedStorage/Config/LancerTiers"),
	log = print,
})

local lighting = LightingTest.run({
	Biomes = require(src .. "/ReplicatedStorage/Config/Biomes"),
	Zones = require(src .. "/ReplicatedStorage/Config/Zones"),
	log = print,
})

math.randomseed(SEED)
local weather = WeatherTest.run({
	WeatherMath = require(src .. "/ReplicatedStorage/Shared/WeatherMath"),
	Weather = require(src .. "/ReplicatedStorage/Config/Weather"),
	WeatherDecor = require(src .. "/ReplicatedStorage/Config/WeatherDecor"),
	Animals = require(src .. "/ReplicatedStorage/Config/Animals"),
	Zones = require(src .. "/ReplicatedStorage/Config/Zones"),
	SoundCues = require(src .. "/ReplicatedStorage/Config/SoundCues"),
	PlotMath = require(src .. "/ReplicatedStorage/Shared/PlotMath"),
	En = require(src .. "/ReplicatedStorage/Shared/Strings/En"),
	Fr = require(src .. "/ReplicatedStorage/Shared/Strings/Fr"),
	rng = function()
		return math.random()
	end,
	log = print,
})

local mystery = MysteryTest.run({
	Mystery = require(src .. "/ReplicatedStorage/Config/Mystery"),
	MysteryMath = require(src .. "/ReplicatedStorage/Shared/MysteryMath"),
	Weather = require(src .. "/ReplicatedStorage/Config/Weather"),
	WeatherMath = require(src .. "/ReplicatedStorage/Shared/WeatherMath"),
	Animals = require(src .. "/ReplicatedStorage/Config/Animals"),
	Nature = require(src .. "/ReplicatedStorage/Config/Nature"),
	SoundCues = require(src .. "/ReplicatedStorage/Config/SoundCues"),
	PlotMath = require(src .. "/ReplicatedStorage/Shared/PlotMath"),
	En = require(src .. "/ReplicatedStorage/Shared/Strings/En"),
	Fr = require(src .. "/ReplicatedStorage/Shared/Strings/Fr"),
	rng = function()
		return math.random()
	end,
	log = print,
})

math.randomseed(SEED)
local quest = QuestTest.run({
	ChestScene = require(src .. "/ReplicatedStorage/Config/ChestScene"),
	Quests = require(src .. "/ReplicatedStorage/Config/Quests"),
	FreeChest = require(src .. "/ReplicatedStorage/Config/FreeChest"),
	QuestMath = require(src .. "/ReplicatedStorage/Shared/QuestMath"),
	Rolls = require(src .. "/ReplicatedStorage/Config/Rolls"),
	Zones = require(src .. "/ReplicatedStorage/Config/Zones"),
	Animals = require(src .. "/ReplicatedStorage/Config/Animals"),
	Dummies = require(src .. "/ReplicatedStorage/Config/Dummies"),
	En = require(src .. "/ReplicatedStorage/Shared/Strings/En"),
	Fr = require(src .. "/ReplicatedStorage/Shared/Strings/Fr"),
	rng = function()
		return math.random()
	end,
	log = print,
})

math.randomseed(SEED)
local daily = DailyTest.run({
	BaseEgg = require(src .. "/ReplicatedStorage/Config/BaseEgg"),
	Daily = require(src .. "/ReplicatedStorage/Config/Daily"),
	DailyMath = require(src .. "/ReplicatedStorage/Shared/DailyMath"),
	Quests = require(src .. "/ReplicatedStorage/Config/Quests"),
	QuestMath = require(src .. "/ReplicatedStorage/Shared/QuestMath"),
	En = require(src .. "/ReplicatedStorage/Shared/Strings/En"),
	Fr = require(src .. "/ReplicatedStorage/Shared/Strings/Fr"),
	Rolls = require(src .. "/ReplicatedStorage/Config/Rolls"),
	log = print,
})

local leaderboard = LeaderboardTest.run({
	LeaderboardMath = require(src .. "/ReplicatedStorage/Shared/LeaderboardMath"),
	Leaderboards = require(src .. "/ReplicatedStorage/Config/Leaderboards"),
	World = require(src .. "/ReplicatedStorage/Config/World"),
	NumberFormat = require(src .. "/ReplicatedStorage/Shared/NumberFormat"),
	En = require(src .. "/ReplicatedStorage/Shared/Strings/En"),
	Fr = require(src .. "/ReplicatedStorage/Shared/Strings/Fr"),
	log = print,
})

local tutorial = TutorialTest.run({
	Tutorial = require(src .. "/ReplicatedStorage/Config/Tutorial"),
	TutorialMath = require(src .. "/ReplicatedStorage/Shared/TutorialMath"),
	PlotMath = require(src .. "/ReplicatedStorage/Shared/PlotMath"),
	Animals = require(src .. "/ReplicatedStorage/Config/Animals"),
	Blades = require(src .. "/ReplicatedStorage/Config/Blades"),
	Dummies = require(src .. "/ReplicatedStorage/Config/Dummies"),
	Rolls = require(src .. "/ReplicatedStorage/Config/Rolls"),
	World = require(src .. "/ReplicatedStorage/Config/World"),
	Plot = require(src .. "/ReplicatedStorage/Config/Plot"),
	En = require(src .. "/ReplicatedStorage/Shared/Strings/En"),
	Fr = require(src .. "/ReplicatedStorage/Shared/Strings/Fr"),
	log = print,
})

local loading = LoadingTest.run({
	LoadQueue = require(src .. "/ReplicatedStorage/Shared/LoadQueue"),
	Loading = require(src .. "/ReplicatedStorage/Config/Loading"),
	log = print,
})

local metrics = MetricsTest.run({
	Metrics = require(src .. "/ReplicatedStorage/Config/Metrics"),
	MetricsMath = require(src .. "/ReplicatedStorage/Shared/MetricsMath"),
	Tutorial = require(src .. "/ReplicatedStorage/Config/Tutorial"),
	log = print,
})

local admin = AdminTest.run({
	Admin = require(src .. "/ReplicatedStorage/Config/AdminAbuse"),
	AdminMath = require(src .. "/ReplicatedStorage/Shared/AdminMath"),
	RollMath = require(src .. "/ReplicatedStorage/Shared/RollMath"),
	Rolls = require(src .. "/ReplicatedStorage/Config/Rolls"),
	Berries = require(src .. "/ReplicatedStorage/Config/Berries"),
	Weather = require(src .. "/ReplicatedStorage/Config/Weather"),
	Mystery = require(src .. "/ReplicatedStorage/Config/Mystery"),
	SoundCues = require(src .. "/ReplicatedStorage/Config/SoundCues"),
	En = require(src .. "/ReplicatedStorage/Shared/Strings/En"),
	Fr = require(src .. "/ReplicatedStorage/Shared/Strings/Fr"),
	log = print,
})

local badge = BadgeTest.run({
	Badges = require(src .. "/ReplicatedStorage/Config/Badges"),
	BadgeMath = require(src .. "/ReplicatedStorage/Shared/BadgeMath"),
	Blades = require(src .. "/ReplicatedStorage/Config/Blades"),
	Rolls = require(src .. "/ReplicatedStorage/Config/Rolls"),
	Animals = require(src .. "/ReplicatedStorage/Config/Animals"),
	Plot = require(src .. "/ReplicatedStorage/Config/Plot"),
	Zones = require(src .. "/ReplicatedStorage/Config/Zones"),
	log = print,
})

local season = SeasonTest.run({
	Reminder = require(src .. "/ReplicatedStorage/Config/Reminder"),
	Season = require(src .. "/ReplicatedStorage/Config/Season"),
	SeasonMath = require(src .. "/ReplicatedStorage/Shared/SeasonMath"),
	Weather = require(src .. "/ReplicatedStorage/Config/Weather"),
	WeatherMath = require(src .. "/ReplicatedStorage/Shared/WeatherMath"),
	WeatherDecor = require(src .. "/ReplicatedStorage/Config/WeatherDecor"),
	Sleigh = require(src .. "/ReplicatedStorage/Config/Sleigh"),
	Music = require(src .. "/ReplicatedStorage/Config/Music"),
	Animals = require(src .. "/ReplicatedStorage/Config/Animals"),
	SoundCues = require(src .. "/ReplicatedStorage/Config/SoundCues"),
	En = require(src .. "/ReplicatedStorage/Shared/Strings/En"),
	Fr = require(src .. "/ReplicatedStorage/Shared/Strings/Fr"),
	log = print,
})

local gift = GiftTest.run({
	CandyMachine = require(src .. "/ReplicatedStorage/Config/CandyMachine"),
	MutationGlow = require(src .. "/ReplicatedStorage/Config/MutationGlow"),
	Rolls = require(src .. "/ReplicatedStorage/Config/Rolls"),
	PlotMath = require(src .. "/ReplicatedStorage/Shared/PlotMath"),
	SeasonMath = require(src .. "/ReplicatedStorage/Shared/SeasonMath"),
	ShopMath = require(src .. "/ReplicatedStorage/Shared/ShopMath"),
	Gifts = require(src .. "/ReplicatedStorage/Config/Gifts"),
	GiftMath = require(src .. "/ReplicatedStorage/Shared/GiftMath"),
	Season = require(src .. "/ReplicatedStorage/Config/Season"),
	SeasonQuest = require(src .. "/ReplicatedStorage/Config/SeasonQuest"),
	Trails = require(src .. "/ReplicatedStorage/Config/Trails"),
	Berries = require(src .. "/ReplicatedStorage/Config/Berries"),
	ChestScene = require(src .. "/ReplicatedStorage/Config/ChestScene"),
	Animals = require(src .. "/ReplicatedStorage/Config/Animals"),
	Zones = require(src .. "/ReplicatedStorage/Config/Zones"),
	World = require(src .. "/ReplicatedStorage/Config/World"),
	WorldLayout = require(src .. "/ReplicatedStorage/Shared/WorldLayout"),
	stringTables = {
		En = require(src .. "/ReplicatedStorage/Shared/Strings/En"),
		Fr = require(src .. "/ReplicatedStorage/Shared/Strings/Fr"),
	},
	log = print,
})

-- Réglages du titan : ils utilisent Vector3 et Color3, que Lune seul n'a pas
local function drawn(name: string): any
	local path = `src/ReplicatedStorage/Config/{name}.luau`
	local environment = {
		Vector3 = roblox.Vector3,
		CFrame = roblox.CFrame,
		Color3 = roblox.Color3,
		-- Un réglage qui en lit un autre : `require(script.Parent.Nom)`
		script = { Parent = setmetatable({}, {
			__index = function(_, key)
				return key
			end,
		}) },
		require = drawn,
	} :: any
	return luau.load(fs.readFile(path), { debugName = path, environment = environment })()
end

math.randomseed(SEED)
local boss = BossTest.run({
	Boss = require(src .. "/ReplicatedStorage/Config/Boss"),
	BossMath = require(src .. "/ReplicatedStorage/Shared/BossMath"),
	BossWave = require(src .. "/ReplicatedStorage/Shared/BossWave"),
	QuestMath = require(src .. "/ReplicatedStorage/Shared/QuestMath"),
	Rolls = require(src .. "/ReplicatedStorage/Config/Rolls"),
	Zones = require(src .. "/ReplicatedStorage/Config/Zones"),
	Animals = require(src .. "/ReplicatedStorage/Config/Animals"),
	Blades = require(src .. "/ReplicatedStorage/Config/Blades"),
	World = require(src .. "/ReplicatedStorage/Config/World"),
	Sounds = require(src .. "/ReplicatedStorage/Config/Sounds"),
	SoundCues = require(src .. "/ReplicatedStorage/Config/SoundCues"),
	Quests = require(src .. "/ReplicatedStorage/Config/Quests"),
	ThemeText = fs.readFile("src/ReplicatedStorage/Config/Theme.luau"), -- polices de Roblox : illisible comme module ici
	Scene = drawn("BossScene"),
	BossFx = drawn("BossFx"),
	En = require(src .. "/ReplicatedStorage/Shared/Strings/En"),
	Fr = require(src .. "/ReplicatedStorage/Shared/Strings/Fr"),
	rng = function()
		return math.random()
	end,
	log = print,
})

local newYear = NewYearTest.run({
	NewYear = require(src .. "/ReplicatedStorage/Config/NewYear"),
	NewYearMath = require(src .. "/ReplicatedStorage/Shared/NewYearMath"),
	Boss = require(src .. "/ReplicatedStorage/Config/Boss"),
	Blades = require(src .. "/ReplicatedStorage/Config/Blades"),
	Season = require(src .. "/ReplicatedStorage/Config/Season"),
	SoundCues = require(src .. "/ReplicatedStorage/Config/SoundCues"),
	Scene = drawn("BossScene"),
	Finale = drawn("BossFinale"),
	Fireworks = drawn("Fireworks"),
	En = require(src .. "/ReplicatedStorage/Shared/Strings/En"),
	Fr = require(src .. "/ReplicatedStorage/Shared/Strings/Fr"),
	log = print,
})

local failed = result.failed
	+ newYear.failed
	+ boss.failed
	+ season.failed
	+ gift.failed
	+ badge.failed
	+ admin.failed
	+ metrics.failed
	+ loading.failed
	+ tutorial.failed
	+ quest.failed
	+ daily.failed
	+ leaderboard.failed
	+ weather.failed
	+ mystery.failed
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
process.exit(if failed > 0 then 1 else 0)
