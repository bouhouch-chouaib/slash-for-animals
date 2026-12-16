--!strict
-- Récompenses du jour (doc 02 §14, Config/Daily). Le serveur seul compte les jours, avec son heure : le client demande
-- « la récompense d'aujourd'hui », sans dire laquelle. Le jour est noté avant de donner, dans la même sauvegarde que
-- ce qui est donné : ni double clic ni reconnexion ne la donne deux fois.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Daily = require(ReplicatedStorage.Config.Daily)
local Quests = require(ReplicatedStorage.Config.Quests)
local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local DailyMath = require(ReplicatedStorage.Shared.DailyMath)
local Net = require(ReplicatedStorage.Shared.Net)
local QuestMath = require(ReplicatedStorage.Shared.QuestMath)
local DataService = require(ServerScriptService.Services.DataService)
local QuestService = require(ServerScriptService.Services.QuestService)

type Result = { ok: boolean, reason: string?, [string]: any }

local DailyService = {}

function DailyService:Claim(player: Player): Result
	local data = DataService:GetData(player)
	if not data then
		return { ok = false, reason = "NotLoaded" }
	end
	if data.TutorialStep < Tutorial.Steps.Done then
		return { ok = false, reason = "BadRequest" }
	end
	local today = QuestMath.day(os.time(), Quests.DaySeconds)
	local view = DailyMath.view(data.Daily, today, #Daily.Days, Daily.MissedAllowed)
	if not view.Ready then
		return { ok = false, reason = "DailyTaken" }
	end
	data.Daily.Day = today
	data.Daily.Streak = view.Streak
	local gift = QuestService:Grant(player, Daily.Days[view.Slot])
	DataService:Replicate(player, "Daily")
	return { ok = true, reward = gift }
end

-- Debug : fait comme si `days` jours étaient passés depuis la dernière récompense ; nil : jamais venu
function DailyService:Pass(player: Player, days: number?)
	local data = DataService:GetData(player)
	if not data then
		return
	end
	if not days then
		data.Daily.Day = 0
		data.Daily.Streak = 0
	elseif data.Daily.Day > 0 then
		data.Daily.Day -= days
	end
	DataService:Replicate(player, "Daily")
end

function DailyService:Init() end

function DailyService:Start()
	Net.func("ClaimDaily").OnServerInvoke = function(player: Player)
		return DailyService:Claim(player)
	end
end

return DailyService
