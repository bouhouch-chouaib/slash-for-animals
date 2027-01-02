--!strict
-- La flamme du jour (doc 02 §14, Config/Daily). Le serveur seul compte les jours, avec son heure : le client demande de
-- faire éclore l'œuf, sans rien dire d'autre. Le jour est noté avant de donner, dans la même sauvegarde que l'animal :
-- ni double clic ni reconnexion ne le font éclore deux fois.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local BaseEgg = require(ReplicatedStorage.Config.BaseEgg)
local Daily = require(ReplicatedStorage.Config.Daily)
local Quests = require(ReplicatedStorage.Config.Quests)
local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local DailyMath = require(ReplicatedStorage.Shared.DailyMath)
local Net = require(ReplicatedStorage.Shared.Net)
local Signal = require(ReplicatedStorage.Shared.Signal)
local BonusService = require(ServerScriptService.Services.BonusService)
local DataService = require(ServerScriptService.Services.DataService)
local QuestService = require(ServerScriptService.Services.QuestService)

type Result = { ok: boolean, reason: string?, [string]: any }

local DailyService = {}

-- (player, late, streak) : `late`, secondes entre l'heure prévue et l'éclosion ; `streak`, jours de flamme
DailyService.Hatched = Signal.new()

local function save(player: Player, state: DailyMath.State, notBefore: number)
	DataService:Set(player, "Daily", state)
	DataService:Set(player, "BaseEgg", { ReadyAt = notBefore })
	BonusService.Changed:Fire(player)
end

-- Fin du tutoriel : allume la flamme et pose le premier œuf, prêt le lendemain
function DailyService:Light(player: Player)
	local data = DataService:GetData(player)
	if data and data.Daily.Day <= 0 then
		save(player, DailyMath.light(os.time(), Quests.DaySeconds, BaseEgg.LeastSeconds, Daily.FreezeDays))
	end
end

function DailyService:Claim(player: Player): Result
	local data = DataService:GetData(player)
	if not data then
		return { ok = false, reason = "NotLoaded" }
	end
	if data.TutorialStep < Tutorial.Steps.Done then
		return { ok = false, reason = "Tutorial" }
	end
	local now = os.time()
	local state = data.Daily
	local view = DailyMath.view(state, data.BaseEgg.ReadyAt, now, Quests.DaySeconds, Daily.Weaken, Daily.FreezeDays)
	if not view.Ready then
		return { ok = false, reason = "EggNotReady" }
	end
	local egg = DailyMath.egg(view.Streak, state.Best, Daily.Eggs)
	save(player, DailyMath.revive(state, view, now, Quests.DaySeconds, Daily.FreezeDays), 0)
	local gift = QuestService:Grant(player, { Egg = egg.Id })
	DailyService.Hatched:Fire(player, if view.At > 0 then now - view.At else 0, view.Streak)
	return { ok = true, egg = if gift then gift.egg else nil, look = egg.Look, streak = view.Streak }
end

-- Debug : l'œuf est prêt dans `seconds` secondes. `missed` : jours ratés ; `streak` : jours de flamme jusque-là, 0 :
-- jamais allumée, et le gel est rendu
function DailyService:Pass(player: Player, missed: number, seconds: number, streak: number?)
	local data = DataService:GetData(player)
	if not data then
		return
	end
	local lit = math.max(streak or data.Daily.Streak, 0)
	save(player, {
		Day = if lit == 0 then 0 else os.time() // Quests.DaySeconds - 1 - missed,
		Streak = lit,
		Best = if streak then streak else data.Daily.Best,
		Freeze = if streak then Daily.FreezeDays else data.Daily.Freeze,
	}, os.time() + seconds)
end

local function onLoaded(player: Player)
	local data = DataService:GetData(player)
	if data then
		DailyMath.migrate(data.Daily, data.BaseEgg.ReadyAt, Quests.DaySeconds)
		DataService:Replicate(player, "Daily")
	end
end

function DailyService:Init()
	DataService.ProfileLoaded:Connect(onLoaded)
end

function DailyService:Start()
	Net.func("ClaimDaily").OnServerInvoke = function(player: Player)
		return DailyService:Claim(player)
	end
end

return DailyService
