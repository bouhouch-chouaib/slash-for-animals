--!strict
-- Événements météo (doc 02 §14). Le serveur tient le calendrier (Shared/WeatherMath) et les apparitions des animaux
-- d'événement dans le couloir. L'état est publié en attributs du Workspace, lisibles aussi par qui arrive en cours :
--   Weather (« » sans événement), WeatherStarts, WeatherEnds, WeatherCycle et WeatherActive (calendrier suivi),
--   WeatherNext, WeatherNextAt, WeatherGuest, WeatherGuestAt, WeatherGuestUntil,
--   WeatherCaller (joueur qui a payé son retour), WeatherLost et WeatherLostAt (dernier rare parti)
-- (heures : Workspace:GetServerTimeNow()). Ciel, décor et annonces : WeatherController, chez le client.
-- LaunchService demande `Guest()` pour les tirages du Lancer, et `Visits()` pour vérifier les animaux visés en Sniper.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Season = require(ReplicatedStorage.Config.Season)
local Weather = require(ReplicatedStorage.Config.Weather)
local WeatherDecor = require(ReplicatedStorage.Config.WeatherDecor)
local Lane = require(ReplicatedStorage.Shared.Lane)
local LaneTraffic = require(ReplicatedStorage.Shared.LaneTraffic)
local WeatherMath = require(ReplicatedStorage.Shared.WeatherMath)
local SeasonService = require(script.Parent.SeasonService)

export type Guest = { Id: string, Chance: number }

local CHECK = 0.25 -- secondes entre deux lectures de l'horloge
local KEEP = 3 -- dernières visites gardées : un animal finit sa traversée après son départ annoncé

local WeatherService = {}

local running = "?" -- événement en cours (« » : aucun) ; « ? » : pas encore publié, le client attend le premier état
local visits: { WeatherMath.Visit } = {} -- heures absolues
local recall: { Visit: WeatherMath.Visit, By: string }? = nil -- retour acheté par un joueur
local guest: WeatherMath.Visit? = nil
local forced: { Event: string, StartsAt: number, EndsAt: number }? = nil -- commande de debug /weather
local rng = Random.new()
local recent: { LaneTraffic.Visit } = {}

local function now(): number
	return Workspace:GetServerTimeNow()
end

-- Calendrier de maintenant : pendant une saison, le sien remplace le normal
local function plan(): WeatherMath.Config
	local season = SeasonService:Current()
	return WeatherMath.plan(
		Weather :: any,
		Weather.ById,
		if season.Running then Season.ById[season.Id].Weather else nil
	)
end

local function setGuest(visit: WeatherMath.Visit?)
	if guest ~= visit then
		if guest and guest.Rare then
			Workspace:SetAttribute("WeatherLostAt", now())
			Workspace:SetAttribute("WeatherLost", guest.Id)
		end
		guest = visit
		if visit then
			table.insert(recent, 1, Lane.visit(Lane.Weather, visit.Id, visit.At, visit.Until))
			recent[KEEP + 1] = nil
			Workspace:SetAttribute("WeatherGuestAt", visit.At)
			if visit.Rare then
				Workspace:SetAttribute("WeatherLost", "")
			end
		end
		Workspace:SetAttribute("WeatherCaller", if visit and recall and recall.Visit == visit then recall.By else "")
		Workspace:SetAttribute("WeatherGuestUntil", if visit then visit.Until else 0)
		Workspace:SetAttribute("WeatherGuest", if visit then visit.Id else "")
	end
end

local function update()
	local time = now()
	local cfg = plan()
	local moment = WeatherMath.at(time, cfg)
	if forced and time >= forced.EndsAt then
		forced = nil
	end
	local event = if forced then forced.Event else moment.Event or ""
	local endsAt = if forced then forced.EndsAt else moment.EndsAt
	local startsAt = if forced then forced.StartsAt else moment.StartsAt

	-- Les heures d'abord : le client les lit quand « Weather » change
	Workspace:SetAttribute("WeatherNext", moment.Next)
	Workspace:SetAttribute("WeatherNextAt", moment.NextAt)
	Workspace:SetAttribute("WeatherCycle", cfg.Cycle)
	Workspace:SetAttribute("WeatherActive", cfg.Active)
	Workspace:SetAttribute("WeatherStarts", startsAt)
	Workspace:SetAttribute("WeatherEnds", endsAt)
	if event ~= running then
		setGuest(nil)
		running = event
		visits = if event ~= ""
			then WeatherMath.visits(Weather.ById[event].Guests, endsAt - time, Weather :: any, function()
				return rng:NextNumber()
			end)
			else {}
		for _, visit in visits do
			visit.At += time
			visit.Until += time
		end
		Workspace:SetAttribute("Weather", event)
	end

	local here: WeatherMath.Visit? = nil
	for _, visit in visits do
		if time >= visit.At and time < visit.Until then
			here = visit
		end
	end
	if recall and time >= recall.Visit.Until then
		recall = nil
	end
	if recall then
		here = recall.Visit
	end
	setGuest(here)
end

-- L'animal d'événement présent dans le couloir, et sa part des tirages (nil : personne)
function WeatherService:Guest(): Guest?
	local visit = guest
	return if visit then { Id = visit.Id, Chance = WeatherMath.drawChance(visit.Rare, Weather :: any) } else nil
end

-- Les dernières visites dans le couloir, en cours ou tout juste finies
function WeatherService:Visits(): { LaneTraffic.Visit }
	return recent
end

-- Debug : lance cet événement tout de suite ; nil revient au calendrier
function WeatherService:Force(event: string?)
	local at = now()
	forced = if event then { Event = event, StartsAt = at, EndsAt = at + plan().Active } else nil
	running = "?" -- relancé même si c'était déjà lui
	update()
end

-- Debug : fait venir un animal de l'événement en cours ; faux s'il n'en fait pas partie
function WeatherService:CallGuest(id: string): boolean
	local event = Weather.ById[running]
	for _, entry in if event then event.Guests else {} do
		if entry.Id == id then
			local at = now()
			visits = { { Id = id, Rare = entry.Rare, At = at, Until = at + Weather.Guests.Stay } }
			update()
			return true
		end
	end
	return false
end

-- L'animal rare parti depuis moins de `seconds` (nil : aucun, ou il est déjà là)
function WeatherService:LostRare(seconds: number): string?
	local id = Workspace:GetAttribute("WeatherLost")
	local at = tonumber(Workspace:GetAttribute("WeatherLostAt")) or 0
	if type(id) ~= "string" or id == "" or now() - at > seconds or (guest and guest.Rare) then
		return nil
	end
	return id
end

-- Achat « rappel » : cet animal rare revient pour tout le serveur, même si l'événement est fini. `by` : qui l'offre.
-- Faux s'il y en a déjà un.
function WeatherService:Recall(id: string, by: string): boolean
	if guest and guest.Rare then
		return false
	end
	local at = now()
	recall = { Visit = { Id = id, Rare = true, At = at, Until = at + Weather.Guests.Stay }, By = by }
	update()
	return true
end

-- Modèles du décor : rangés dans ServerStorage, invisibles pour le client ; seuls ceux des événements sont copiés
local function copyProps()
	local stored = ServerStorage:FindFirstChild("Assets")
	local props = stored and stored:FindFirstChild("Props")
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if not props or not assets then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = WeatherDecor.Folder
	for event, list in WeatherDecor.models() do
		local into = Instance.new("Folder")
		into.Name = event
		for _, entry in list do
			local from = props:FindFirstChild(entry.Biome)
			local model = from and from:FindFirstChild(entry.Name)
			if model then
				model:Clone().Parent = into
			else
				warn(`[WeatherService] Modèle absent : {entry.Biome}/{entry.Name}`)
			end
		end
		into.Parent = folder
	end
	folder.Parent = assets
end

function WeatherService:Init()
	copyProps()
	update()
end

function WeatherService:Start()
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed >= CHECK then
			elapsed = 0
			update()
		end
	end)
end

return WeatherService
