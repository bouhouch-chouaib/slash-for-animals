--!strict
-- Animaux mystère (doc 02 §14). Le serveur tire au sort quand le prochain surgit, lequel et dans quel biome
-- (Shared/MysteryMath) ;
-- rien ne l'annonce à l'avance. L'état est publié en attributs du Workspace :
--   MysteryGuest (« » : personne), MysteryGuestZone (son biome), MysteryGuestAt et MysteryGuestUntil (heures :
--   Workspace:GetServerTimeNow())
-- Glitch, annonce et passage dans le couloir : MysteryController, chez le client. LaunchService demande `Guest()`
-- pour les tirages du Lancer, et `Visits()` pour vérifier les animaux visés en Sniper.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Mystery = require(ReplicatedStorage.Config.Mystery)
local Zones = require(ReplicatedStorage.Config.Zones)
local Lane = require(ReplicatedStorage.Shared.Lane)
local LaneMath = require(ReplicatedStorage.Shared.LaneMath)
local LaneTraffic = require(ReplicatedStorage.Shared.LaneTraffic)
local MysteryMath = require(ReplicatedStorage.Shared.MysteryMath)
local DataService = require(ServerScriptService.Services.DataService)

export type Guest = { Id: string, Chance: number, Zone: string? }

local CHECK = 0.25 -- secondes entre deux lectures de l'horloge
local KEEP = 3 -- dernières visites gardées : le joueur a pu le viser juste avant qu'il parte

local MysteryService = {}

local rng = Random.new()
local current: MysteryMath.Guest? = nil
local zoneId = Zones.List[1].Id -- biome de l'animal présent
local untilAt = 0
local nextAt = math.huge
local recent: { LaneTraffic.Visit } = {}

local function random(): number
	return rng:NextNumber()
end

local function now(): number
	return Workspace:GetServerTimeNow()
end

-- Biome où le prochain surgit : à la portée d'un des joueurs présents
local function drawZone(): string
	local unlocked: { number } = {}
	for _, player in Players:GetPlayers() do
		local data = DataService:GetData(player)
		if data then
			local range = math.max(tonumber(data.Range) or 0, 0)
			table.insert(unlocked, LaneMath.unlockedIndex(range, Zones.List, Zones.lastPlayableIndex()))
		end
	end
	return Zones.List[MysteryMath.biome(unlocked, Mystery.Biomes, random)].Id
end

local function enter(guest: MysteryMath.Guest, zone: string?)
	current = guest
	zoneId = zone or drawZone()
	local at = now()
	untilAt = at + Mystery.Stay
	table.insert(recent, 1, Lane.visit(Lane.Mystery, guest.Id, at, untilAt, zoneId))
	recent[KEEP + 1] = nil
	-- L'heure et le biome d'abord : le client les lit quand « MysteryGuest » change
	Workspace:SetAttribute("MysteryGuestZone", zoneId)
	Workspace:SetAttribute("MysteryGuestAt", at)
	Workspace:SetAttribute("MysteryGuestUntil", untilAt)
	Workspace:SetAttribute("MysteryGuest", guest.Id)
end

local function leave()
	current = nil
	nextAt = now() + MysteryMath.between(Mystery.Wait, random)
	Workspace:SetAttribute("MysteryGuest", "")
end

local function update()
	local time = now()
	if current then
		if time >= untilAt then
			leave()
		end
	elseif time >= nextAt then
		enter(MysteryMath.pick(Mystery.List, random))
	end
end

-- L'animal mystère présent, son biome, et sa part des tirages dans ce biome (nil : personne)
function MysteryService:Guest(): Guest?
	local guest = current
	return if guest then { Id = guest.Id, Chance = guest.Draw, Zone = zoneId } else nil
end

-- Les dernières visites dans le couloir, en cours ou tout juste finies
function MysteryService:Visits(): { LaneTraffic.Visit }
	return recent
end

-- Debug : fait surgir celui-ci tout de suite, dans ce biome (sans nom : au hasard) ; faux si ce n'est pas un animal
-- mystère
function MysteryService:Call(id: string?, zone: string?): boolean
	local guest = if id then Mystery.ById[id] else MysteryMath.pick(Mystery.List, random)
	if not guest then
		return false
	end
	if current then
		leave()
		task.wait() -- le client voit partir l'autre
	end
	enter(guest, zone)
	return true
end

function MysteryService:Init()
	Workspace:SetAttribute("MysteryGuest", "")
	nextAt = now() + MysteryMath.between(Mystery.First, random)
end

function MysteryService:Start()
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed >= CHECK then
			elapsed = 0
			update()
		end
	end)
end

return MysteryService
