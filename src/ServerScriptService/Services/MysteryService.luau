--!strict
-- Animaux mystère (doc 02 §14). Le serveur tire au sort quand le prochain surgit et lequel (Shared/MysteryMath) ;
-- rien ne l'annonce à l'avance. L'état est publié en attributs du Workspace :
--   MysteryGuest (« » : personne), MysteryGuestUntil (heure : Workspace:GetServerTimeNow())
-- Glitch, annonce et passage dans le couloir : MysteryController, chez le client. LaunchService demande `Guest()`
-- pour les tirages.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Mystery = require(ReplicatedStorage.Config.Mystery)
local MysteryMath = require(ReplicatedStorage.Shared.MysteryMath)

export type Guest = { Id: string, Chance: number }

local CHECK = 0.25 -- secondes entre deux lectures de l'horloge

local MysteryService = {}

local rng = Random.new()
local current: MysteryMath.Guest? = nil
local untilAt = 0
local nextAt = math.huge

local function random(): number
	return rng:NextNumber()
end

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function enter(guest: MysteryMath.Guest)
	current = guest
	untilAt = now() + Mystery.Stay
	-- L'heure d'abord : le client la lit quand « MysteryGuest » change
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

-- L'animal mystère présent dans le couloir, et sa part des tirages (nil : personne)
function MysteryService:Guest(): Guest?
	local guest = current
	return if guest then { Id = guest.Id, Chance = guest.Draw } else nil
end

-- Debug : fait surgir celui-ci tout de suite (sans nom : au hasard) ; faux si ce n'est pas un animal mystère
function MysteryService:Call(id: string?): boolean
	local guest = if id then Mystery.ById[id] else MysteryMath.pick(Mystery.List, random)
	if not guest then
		return false
	end
	if current then
		leave()
		task.wait() -- le client voit partir l'autre
	end
	enter(guest)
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
