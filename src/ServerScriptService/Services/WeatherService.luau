--!strict
-- Événements météo (doc 02 §14). Le serveur tient le calendrier (Shared/WeatherMath) et les apparitions des animaux
-- d'événement dans le couloir. L'état est publié en attributs du Workspace, lisibles aussi par qui arrive en cours :
--   Weather (« » sans événement), WeatherEnds, WeatherNext, WeatherNextAt, WeatherGuest, WeatherGuestAt, WeatherGuestUntil
-- (heures : Workspace:GetServerTimeNow()). Ciel, décor et annonces : WeatherController, chez le client.
-- LaunchService demande `Guest()` pour les tirages du Lancer, et `Visits()` pour vérifier les animaux visés en Sniper.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Weather = require(ReplicatedStorage.Config.Weather)
local WeatherDecor = require(ReplicatedStorage.Config.WeatherDecor)
local Lane = require(ReplicatedStorage.Shared.Lane)
local LaneTraffic = require(ReplicatedStorage.Shared.LaneTraffic)
local WeatherMath = require(ReplicatedStorage.Shared.WeatherMath)

export type Guest = { Id: string, Chance: number }

local CHECK = 0.25 -- secondes entre deux lectures de l'horloge
local KEEP = 3 -- dernières visites gardées : un animal finit sa traversée après son départ annoncé

local WeatherService = {}

local running = "?" -- événement en cours (« » : aucun) ; « ? » : pas encore publié, le client attend le premier état
local startedAt = 0
local visits: { WeatherMath.Visit } = {}
local guest: WeatherMath.Visit? = nil
local forced: { Event: string, EndsAt: number }? = nil -- commande de debug /weather
local rng = Random.new()
local recent: { LaneTraffic.Visit } = {}

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function setGuest(visit: WeatherMath.Visit?)
	if guest ~= visit then
		guest = visit
		if visit then
			local at, untilAt = startedAt + visit.At, startedAt + visit.Until
			table.insert(recent, 1, Lane.visit(Lane.Weather, visit.Id, at, untilAt))
			recent[KEEP + 1] = nil
			Workspace:SetAttribute("WeatherGuestAt", at)
		end
		Workspace:SetAttribute("WeatherGuestUntil", if visit then startedAt + visit.Until else 0)
		Workspace:SetAttribute("WeatherGuest", if visit then visit.Id else "")
	end
end

local function update()
	local time = now()
	local moment = WeatherMath.at(time, Weather :: any)
	if forced and time >= forced.EndsAt then
		forced = nil
	end
	local event = if forced then forced.Event else moment.Event or ""
	local endsAt = if forced then forced.EndsAt else moment.EndsAt

	-- Les heures d'abord : le client les lit quand « Weather » change
	Workspace:SetAttribute("WeatherNext", moment.Next)
	Workspace:SetAttribute("WeatherNextAt", moment.NextAt)
	Workspace:SetAttribute("WeatherEnds", endsAt)
	if event ~= running then
		setGuest(nil)
		running = event
		startedAt = time
		visits = if event ~= ""
			then WeatherMath.visits(Weather.ById[event].Guests, endsAt - time, Weather :: any, function()
				return rng:NextNumber()
			end)
			else {}
		Workspace:SetAttribute("Weather", event)
	end

	local since = time - startedAt
	local here: WeatherMath.Visit? = nil
	for _, visit in visits do
		if since >= visit.At and since < visit.Until then
			here = visit
		end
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
	forced = if event then { Event = event, EndsAt = now() + Weather.Active } else nil
	running = "?" -- relancé même si c'était déjà lui
	update()
end

-- Debug : fait venir un animal de l'événement en cours ; faux s'il n'en fait pas partie
function WeatherService:CallGuest(id: string): boolean
	local event = Weather.ById[running]
	for _, entry in if event then event.Guests else {} do
		if entry.Id == id then
			local since = now() - startedAt
			visits = { { Id = id, Rare = entry.Rare, At = since, Until = since + Weather.Guests.Stay } }
			update()
			return true
		end
	end
	return false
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
