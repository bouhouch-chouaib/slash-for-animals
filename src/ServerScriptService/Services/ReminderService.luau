--!strict
-- Récompense du panneau de rappel (doc 13 §4, Config/Reminder) : une fois par rendez-vous de la saison. Roblox ne dit
-- qu'au client si le rappel est activé : c'est sur l'honneur, comme le coffre gratuit, donc la somme reste petite. Le
-- serveur choisit lui-même le rendez-vous : un client ne peut pas en inventer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Reminder = require(ReplicatedStorage.Config.Reminder)
local Season = require(ReplicatedStorage.Config.Season)
local Net = require(ReplicatedStorage.Shared.Net)
local SeasonMath = require(ReplicatedStorage.Shared.SeasonMath)
local DataService = require(ServerScriptService.Services.DataService)
local QuestService = require(ServerScriptService.Services.QuestService)

type Result = { ok: boolean, reason: string?, cash: number? }

local ReminderService = {}

local function fail(reason: string): Result
	return { ok = false, reason = reason }
end

function ReminderService:Claim(player: Player): Result
	local data = DataService:GetData(player)
	if not data then
		return fail("NotLoaded")
	end
	local coming = SeasonMath.next(Workspace:GetServerTimeNow(), Season.List)
	if not coming or data.Reminders[coming.Key] then
		return fail("ReminderOver")
	end
	if not QuestService:IsNear(player, Reminder.X, Reminder.Z, Reminder.ClaimDistance) then
		return fail("ReminderFar")
	end
	-- Notée avant d'être donnée, dans la même sauvegarde : jamais deux fois
	data.Reminders[coming.Key] = true
	local gift = QuestService:Grant(player, Reminder.Reward)
	DataService:Replicate(player, "Reminders")
	return { ok = true, cash = if gift then gift.cash else 0 }
end

-- Debug (/remind) : récompense à reprendre
function ReminderService:Reset(player: Player)
	if DataService:IsLoaded(player) then
		DataService:Set(player, "Reminders", {})
	end
end

function ReminderService:Init() end

function ReminderService:Start()
	Net.func("ClaimReminder").OnServerInvoke = function(player: Player)
		return ReminderService:Claim(player)
	end
end

return ReminderService
