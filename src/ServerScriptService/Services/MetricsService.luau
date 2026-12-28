--!strict
-- Mesures pour savoir où les joueurs partent (Config/Metrics, docs/12 §11), envoyées à AnalyticsService :
--   • entonnoir d'accueil : les étapes du tutoriel, une fois par nouveau joueur ;
--   • survie de la première session, à 15 s, 30 s, 1 min… 30 min ;
--   • le tout premier départ, de l'arrivée à la jauge : consigne affichée, premier toucher, premier pas, ligne ;
--   • son arrivée : le jeu se télécharge, son premier script tourne, tout le code a démarré, consigne affichée ;
--   • temps de chargement, arrivée au mannequin 2 et au biome 2, et ce que le joueur faisait en partant.
-- Ce service écoute les autres et ne change rien au jeu. Tout vient du serveur, sauf quatre signaux du client
-- (Remote « FirstSteps ») : premier script, code démarré, consigne affichée et premier toucher.
-- Roblox ignore ces envois dans Studio : ils y sont écrits dans la console à la place, pour les vérifier.
-- Pas mesurés : le créateur en ligne (Shared/Testers) et les essais (/tutorial, /clip).

local AnalyticsService = game:GetService("AnalyticsService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Metrics = require(ReplicatedStorage.Config.Metrics)
local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local World = require(ReplicatedStorage.Config.World)
local Zones = require(ReplicatedStorage.Config.Zones)
local MetricsMath = require(ReplicatedStorage.Shared.MetricsMath)
local Net = require(ReplicatedStorage.Shared.Net)
local Testers = require(ReplicatedStorage.Shared.Testers)
local DailyService = require(ServerScriptService.Services.DailyService)
local DataService = require(ServerScriptService.Services.DataService)
local LaunchService = require(ServerScriptService.Services.LaunchService)
local PlotService = require(ServerScriptService.Services.PlotService)
local TrainingService = require(ServerScriptService.Services.TrainingService)

local FIELD = Enum.AnalyticsCustomFieldKeys
local IN_STUDIO = RunService:IsStudio()

type Visit = {
	JoinedAt: number,
	ControlAt: number?, -- os.clock() où il a pu jouer
	First: boolean, -- sa toute première session
	Loaded: boolean,
	Session: string, -- identifiant de l'entonnoir de survie
	Marks: number, -- repères de temps déjà envoyés
	Activity: string, -- dernière activité relevée
	Sent: { [string]: boolean },
	Steps: { [string]: boolean }, -- premiers pas faits (Metrics.FirstSteps et Metrics.Arrival)
	StartedAt: number?, -- os.clock() du premier signal de son client
	StepsSent: number,
	ArrivalSent: number,
	From: Vector3?, -- là où il était en prenant la main
}

local MetricsService = {}

local visits: { [Player]: Visit } = {}

-- Une mesure perdue ne doit jamais gêner le jeu
local function send(player: Player, label: string, call: () -> ())
	if IN_STUDIO then
		print(`[Metrics] {player.Name} · {label}`)
		return
	end
	local ok, problem = pcall(call)
	if not ok then
		warn(`[MetricsService] {label} : {problem}`)
	end
end

local function fields(second: string?, third: string?): { [string]: string }
	local list = { [FIELD.CustomField01.Name] = Metrics.Version }
	if second then
		list[FIELD.CustomField02.Name] = second
	end
	if third then
		list[FIELD.CustomField03.Name] = third
	end
	return list
end

local function event(player: Player, name: string, seconds: number, second: string?, third: string?)
	local value = math.floor(seconds + 0.5)
	send(player, `{name} = {value} s · {second or "-"} · {third or "-"}`, function()
		AnalyticsService:LogCustomEvent(player, name, value, fields(second, third))
	end)
end

-- Joueur mesuré, dont la vraie sauvegarde est en jeu
local function tracked(player: Player): Visit?
	local visit = visits[player]
	return if visit and visit.Loaded and not DataService:OnTrial(player) then visit else nil
end

-- Envoie toutes les étapes d'accueil jusqu'à celle-ci. La dernière envoyée est sauvegardée : un joueur qui revient
-- reprend là où il en était, et une sauvegarde d'avant les mesures (0) n'entre jamais dans l'entonnoir
local function reach(player: Player, step: number)
	local data = DataService:GetData(player)
	if not tracked(player) or not data or data.Onboarding <= 0 or step <= data.Onboarding then
		return
	end
	local from = data.Onboarding + 1
	data.Onboarding = step
	for index = from, step do
		send(player, `accueil {index} {Metrics.Onboarding[index]}`, function()
			AnalyticsService:LogOnboardingFunnelStepEvent(player, index, Metrics.Onboarding[index], fields())
		end)
	end
end

local function reachNamed(player: Player, name: string)
	reach(player, table.find(Metrics.Onboarding, name) or 0)
end

-- Ce que dit la sauvegarde : étapes d'accueil, mannequin 2, biome 2
local function review(player: Player)
	local visit = tracked(player)
	local data = DataService:GetData(player)
	if not visit or not data then
		return
	end
	reach(player, MetricsMath.onboardingStep(data.TutorialStep, data.Stats.Caught, Tutorial.Steps, Metrics))
	if not visit.First or not visit.ControlAt then
		return
	end
	local played = os.clock() - visit.ControlAt
	local function once(name: string, done: boolean)
		if done and not visit.Sent[name] then
			visit.Sent[name] = true
			event(player, name, played, MetricsMath.bucket(played, Metrics.PlayBuckets))
		end
	end
	once(Metrics.Events.Dummy, data.DummyLevel >= Metrics.DummyLevel)
	once(Metrics.Events.Biome, data.Range >= Zones.List[Metrics.BiomeIndex].RangeRequired)
end

local function onLoaded(player: Player)
	local visit, data = visits[player], DataService:GetData(player)
	if not visit or visit.Loaded or not data or DataService:OnTrial(player) then
		return
	end
	visit.Loaded = true
	local animals = 0
	for _ in data.Animals do
		animals += 1
	end
	local facts = {
		Caught = data.Stats.Caught,
		Animals = animals,
		DummyLevel = data.DummyLevel,
		Blades = #data.BladeOwned,
		TutorialStep = data.TutorialStep,
	}
	if data.Onboarding == 0 and MetricsMath.isNew(facts, Tutorial.Steps) then
		visit.First = true
		data.Onboarding = 1
		send(player, `accueil 1 {Metrics.Onboarding[1]}`, function()
			AnalyticsService:LogOnboardingFunnelStepEvent(player, 1, Metrics.Onboarding[1], fields())
		end)
	end
	review(player)
end

local function hasControl(player: Player): boolean
	local character = player.Character
	return player.Presence == Enum.PlayerPresence.Connected
		and character ~= nil
		and character:FindFirstChild("HumanoidRootPart") ~= nil
end

local function activityOf(player: Player, visit: Visit): string
	if not visit.ControlAt then
		return "Loading"
	elseif LaunchService:IsBusy(player) then
		return "Catching"
	elseif TrainingService:IsTraining(player) then
		return "Training"
	elseif PlotService:Held(player) then
		return "Carrying"
	end
	return "Walking"
end

-- Premier départ : note cette étape, et envoie celles qui sont maintenant prouvées
local function firstStep(player: Player, visit: Visit, name: string)
	if visit.Steps[name] then
		return
	end
	visit.Steps[name] = true
	if name == "ClientStarted" then
		visit.StartedAt = os.clock()
	end
	if name == "TextShown" and visit.First and tracked(player) then
		local waited = os.clock() - visit.JoinedAt
		event(player, Metrics.Events.Text, waited, MetricsMath.bucket(waited, Metrics.LoadBuckets))
	end
end

-- Son arrivée : ce que son client a annoncé, une étape après l'autre. Les signaux peuvent arriver avant sa sauvegarde,
-- qui seule dit s'il est nouveau : rien ne part avant
local function sendArrival(player: Player, visit: Visit)
	local cfg = Metrics.Arrival
	if not visit.First or visit.ArrivalSent >= #cfg.Order then
		return
	end
	local reached = MetricsMath.stepsReached(visit.Steps, cfg.Order, cfg.Proves)
	for index = visit.ArrivalSent + 1, reached do
		local name = cfg.Order[index]
		send(player, `arrivée {index} {name}`, function()
			AnalyticsService:LogFunnelStepEvent(player, cfg.Funnel, visit.Session, index, name, fields())
		end)
		if name == "ClientStarted" and visit.StartedAt then
			local waited = visit.StartedAt - visit.JoinedAt
			event(player, Metrics.Events.Client, waited, MetricsMath.bucket(waited, Metrics.LoadBuckets))
		end
	end
	visit.ArrivalSent = math.max(visit.ArrivalSent, reached)
end

local function sendFirstSteps(player: Player, visit: Visit)
	local cfg = Metrics.FirstSteps
	if not visit.First or not visit.ControlAt or visit.StepsSent >= #cfg.Order then
		return
	end
	-- Ce que le serveur voit lui-même : il a bougé, il est sur la ligne
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local data = DataService:GetData(player)
	if root and root:IsA("BasePart") and data and data.TutorialStep == Tutorial.Steps.Hunt then
		local from = visit.From or root.Position
		visit.From = from
		if ((root.Position - from) * Vector3.new(1, 0, 1)).Magnitude > cfg.MovedStuds then
			firstStep(player, visit, "FirstStep")
		end
		if root.Position.Z <= World.Hub.LaunchStrip.Depth then
			firstStep(player, visit, "LineReached")
		end
	end
	local reached = MetricsMath.stepsReached(visit.Steps, cfg.Order, cfg.Proves)
	for index = visit.StepsSent + 1, reached do
		local name = cfg.Order[index]
		send(player, `départ {index} {name}`, function()
			AnalyticsService:LogFunnelStepEvent(player, cfg.Funnel, visit.Session, index, name, fields())
		end)
	end
	visit.StepsSent = math.max(visit.StepsSent, reached)
end

local function tick(player: Player, now: number)
	local visit = tracked(player)
	if not visit then
		return
	end
	if not visit.ControlAt and hasControl(player) then
		visit.ControlAt = now
		local waited = now - visit.JoinedAt
		event(
			player,
			Metrics.Events.Load,
			waited,
			MetricsMath.bucket(waited, Metrics.LoadBuckets),
			if visit.First then "New" else "Returning"
		)
		reachNamed(player, "Control")
		firstStep(player, visit, "Arrived")
	end
	sendArrival(player, visit)
	sendFirstSteps(player, visit)
	visit.Activity = activityOf(player, visit)
	if visit.First and visit.ControlAt then
		local survival = Metrics.Survival
		local passed = MetricsMath.marksPassed(now - visit.ControlAt, survival.Marks)
		for index = visit.Marks + 1, passed do
			local name = survival.Marks[index].Name
			send(player, `survie {name}`, function()
				AnalyticsService:LogFunnelStepEvent(player, survival.Funnel, visit.Session, index, name, fields())
			end)
		end
		visit.Marks = passed
	end
end

local function onAdded(player: Player)
	if visits[player] or (not IN_STUDIO and Testers.allowed(player)) then
		return
	end
	visits[player] = {
		JoinedAt = os.clock(),
		ControlAt = nil,
		First = false,
		Loaded = false,
		Session = HttpService:GenerateGUID(false),
		Marks = 0,
		Activity = "Loading",
		Sent = {},
		Steps = { Joined = true },
		StartedAt = nil,
		StepsSent = 0,
		ArrivalSent = 0,
		From = nil,
	}
	onLoaded(player)
end

local function onRemoving(player: Player)
	-- L'activité vient du dernier relevé : ici, les autres services ont peut-être déjà oublié le joueur
	local visit = visits[player]
	visits[player] = nil
	if not visit or not visit.Loaded then
		return
	end
	local played = if visit.ControlAt then os.clock() - visit.ControlAt else 0
	local who = if visit.First then "New" else "Returning"
	event(
		player,
		Metrics.Events.Leave,
		played,
		`{who} {visit.Activity}`,
		MetricsMath.bucket(played, Metrics.PlayBuckets)
	)
end

function MetricsService:Init()
	-- Avant tout Start : aucun chargement de sauvegarde ne peut passer avant
	Players.PlayerAdded:Connect(onAdded)
	DataService.ProfileLoaded:Connect(onLoaded)
	Net.event("FirstSteps").OnServerEvent:Connect(function(player: Player, what: any)
		local visit = visits[player]
		if
			visit
			and type(what) == "string"
			and (Metrics.FirstSteps.FromClient[what] or Metrics.Arrival.FromClient[what])
		then
			firstStep(player, visit, what)
		end
	end)
	for _, player in Players:GetPlayers() do
		onAdded(player)
	end
end

function MetricsService:Start()
	Players.PlayerRemoving:Connect(onRemoving)
	DataService.Changed:Connect(function(player: Player, key: string)
		if key == "TutorialStep" or key == "Stats" or key == "DummyLevel" or key == "Range" then
			review(player)
		end
	end)
	DailyService.Hatched:Connect(function(player: Player, late: number, streak: number)
		if tracked(player) then
			event(player, Metrics.Events.Egg, late, MetricsMath.bucket(late, Metrics.EggBuckets))
			event(player, Metrics.Events.Flame, streak, MetricsMath.bucket(streak, Metrics.FlameBuckets))
		end
	end)
	LaunchService.GaugeOpened:Connect(function(player: Player)
		reachNamed(player, "GaugeOpened")
		local visit = tracked(player)
		if visit then
			firstStep(player, visit, "GaugeOpened")
		end
	end)
	LaunchService.GaugeStopped:Connect(function(player: Player)
		reachNamed(player, "GaugeStopped")
	end)

	while true do
		task.wait(Metrics.EverySeconds)
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			tick(player, now)
		end
	end
end

return MetricsService
