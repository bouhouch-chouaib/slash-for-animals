--!strict
-- L'œuf du lendemain (doc 02 §14 bis, Config/BaseEgg). Le serveur note l'heure où il sera prêt, à la fin du tutoriel ; le
-- client le dessine et demande l'éclosion, sans rien dire d'autre. L'œuf est retiré avant de donner l'animal, dans la même
-- sauvegarde : ni double clic ni reconnexion ne le font éclore deux fois.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local BaseEgg = require(ReplicatedStorage.Config.BaseEgg)
local Quests = require(ReplicatedStorage.Config.Quests)
local World = require(ReplicatedStorage.Config.World)
local DailyMath = require(ReplicatedStorage.Shared.DailyMath)
local Net = require(ReplicatedStorage.Shared.Net)
local Signal = require(ReplicatedStorage.Shared.Signal)
local DataService = require(ServerScriptService.Services.DataService)
local PlotService = require(ServerScriptService.Services.PlotService)
local QuestService = require(ServerScriptService.Services.QuestService)

type Result = { ok: boolean, reason: string?, [string]: any }

local BaseEggService = {}

BaseEggService.Hatched = Signal.new() -- (player, late) : `late`, secondes entre l'heure prévue et l'éclosion

-- Pose l'œuf devant sa base ; `seconds` : prêt dans tant de secondes (debug), sinon demain
function BaseEggService:Lay(player: Player, seconds: number?)
	local now = os.time()
	local readyAt = if seconds
		then now + seconds
		else DailyMath.eggReadyAt(now, Quests.DaySeconds, BaseEgg.LeastSeconds)
	DataService:Set(player, "BaseEgg", { ReadyAt = readyAt })
end

function BaseEggService:Hatch(player: Player): Result
	local data = DataService:GetData(player)
	local plot = PlotService:GetPlot(player)
	if not data or not plot then
		return { ok = false, reason = "NotLoaded" }
	end
	local readyAt = data.BaseEgg.ReadyAt
	local now = os.time()
	if readyAt <= 0 then
		return { ok = false, reason = "BadRequest" }
	elseif now < readyAt then
		return { ok = false, reason = "EggNotReady" }
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local spot = plot.CFrame * Vector3.new(BaseEgg.Spot.X, 0, -World.Hub.PlotSize / 2 - BaseEgg.Spot.Front)
	if not root or not root:IsA("BasePart") or (root.Position - spot).Magnitude > BaseEgg.ClaimDistance then
		return { ok = false, reason = "TooFar" }
	end
	DataService:Set(player, "BaseEgg", { ReadyAt = 0 })
	local gift = QuestService:Grant(player, BaseEgg.Reward)
	BaseEggService.Hatched:Fire(player, now - readyAt)
	return { ok = true, egg = if gift then gift.egg else nil }
end

function BaseEggService:Init() end

function BaseEggService:Start()
	Net.func("HatchBaseEgg").OnServerInvoke = function(player: Player)
		return BaseEggService:Hatch(player)
	end
end

return BaseEggService
