--!strict
-- Quêtes 2027 (doc 14 §11, Config/NewYear) : compte ce que fait le joueur pendant le Nouvel An, dans sa sauvegarde
-- `NewYear`, et donne les récompenses demandées. Une récompense gagnée et jamais prise est donnée toute seule quand
-- l'event est fini : à l'arrivée du joueur, ou tout de suite s'il est là.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Boss = require(ReplicatedStorage.Config.Boss)
local NewYear = require(ReplicatedStorage.Config.NewYear)
local Quests = require(ReplicatedStorage.Config.Quests)
local World = require(ReplicatedStorage.Config.World)
local BossMath = require(ReplicatedStorage.Shared.BossMath)
local Net = require(ReplicatedStorage.Shared.Net)
local NewYearMath = require(ReplicatedStorage.Shared.NewYearMath)
local BladeService = require(ServerScriptService.Services.BladeService)
local BossService = require(ServerScriptService.Services.BossService)
local DataService = require(ServerScriptService.Services.DataService)
local LaunchService = require(ServerScriptService.Services.LaunchService)
local QuestService = require(ServerScriptService.Services.QuestService)
local SeasonService = require(ServerScriptService.Services.SeasonService)
local TrainingService = require(ServerScriptService.Services.TrainingService)

type Result = { ok: boolean, reason: string?, step: number?, reward: any?, blade: string? }

local NewYearQuestService = {}

local notify: RemoteEvent
local rng = Random.new()
local dirty: { [Player]: boolean } = {} -- avancement pas encore envoyé au client

local function fail(reason: string): Result
	return { ok = false, reason = reason }
end

local function running(): boolean
	return SeasonService:Current().Id == NewYear.Season
end

local function progress(player: Player, id: string, amount: number)
	local data = DataService:GetData(player)
	if data and running() and NewYearMath.add(data.NewYear, NewYear.ById[id], amount) then
		dirty[player] = true
	end
end

local function publish(player: Player)
	dirty[player] = nil
	DataService:Replicate(player, "NewYear")
end

-- Donne la récompense `index`, notée prise avant d'être donnée : jamais deux fois
local function give(player: Player, data: any, index: number): (any?, string?)
	local step = NewYear.Steps[index]
	data.NewYear.Claimed = index
	local gift = nil
	if step.LuckySlash then
		gift = QuestService:Grant(player, { LuckySlash = step.LuckySlash })
	elseif step.Pet then
		local egg = NewYear.PetEgg
		local pet = NewYearMath.missing(data.Index, Boss.Pets, egg, step.Pet, rng:NextNumber())
		if not pet then
			egg = NewYear.AllEgg
			pet = BossMath.draw(egg, true, rng:NextNumber(), Boss.Pets)
		end
		gift = QuestService:Grant(player, { Egg = egg }, pet)
	elseif step.Blade then
		BladeService:Give(player, step.Blade)
	end
	publish(player)
	return gift, step.Blade
end

function NewYearQuestService:Claim(player: Player): Result
	local data = DataService:GetData(player)
	if not data then
		return fail("NotLoaded")
	end
	if not running() then
		return fail("BadRequest")
	end
	local index = NewYearMath.claimable(data.NewYear, NewYear.Quests, NewYear.Steps)
	if not index then
		return fail("NewYearLeft")
	end
	local spot = World.Hub.Quests
	if not QuestService:IsNear(player, spot.X, spot.Z, Quests.ClaimDistance) then
		return fail("ChestFar")
	end
	local gift, blade = give(player, data, index)
	return { ok = true, step = index, reward = gift, blade = blade }
end

-- L'event est fini : ce qui était gagné et jamais pris
local function settle(player: Player)
	local data = DataService:GetData(player)
	if not data or running() or os.time() < Boss.EndsAt then
		return
	end
	local count = 0
	while true do
		local index = NewYearMath.claimable(data.NewYear, NewYear.Quests, NewYear.Steps)
		if not index then
			break
		end
		give(player, data, index)
		count += 1
	end
	if count > 0 then
		notify:FireClient(player, { key = "NewYear.Forgotten", vars = { n = count }, kind = "success" })
	end
end

-- Debug (/newyear) : tient `count` résolutions, ou repart de zéro
function NewYearQuestService:Fill(player: Player, count: number)
	local data = DataService:GetData(player)
	if not data then
		return
	end
	data.NewYear.Counts = {}
	data.NewYear.Claimed = 0
	for index, quest in NewYear.Quests do
		data.NewYear.Counts[quest.Id] = if index <= count then quest.Goal else 0
	end
	publish(player)
end

function NewYearQuestService:Init()
	notify = Net.event("Notify")
end

function NewYearQuestService:Start()
	BossService.Did:Connect(progress)
	LaunchService.ThrowResolved:Connect(function(player: Player, outcome: any)
		local capture = outcome.Capture
		if not capture then
			return
		end
		progress(player, "Twelve", 1)
		if outcome.Exceptional then
			progress(player, "Exact", 1)
		end
		if capture.mutation ~= "None" then
			progress(player, "Confetti", 1)
		end
	end)
	TrainingService.BubblePopped:Connect(function(player: Player)
		progress(player, "Bubbles", 1)
	end)
	DataService.ProfileLoaded:Connect(settle)
	Players.PlayerRemoving:Connect(function(player: Player)
		dirty[player] = nil
	end)
	Net.func("ClaimNewYear").OnServerInvoke = function(player: Player)
		return NewYearQuestService:Claim(player)
	end

	local was = running()
	while true do
		task.wait(NewYear.CheckSeconds)
		for player in table.clone(dirty) do
			publish(player)
		end
		local now = running()
		if was and not now then
			for _, player in Players:GetPlayers() do
				settle(player)
			end
		end
		was = now
	end
end

return NewYearQuestService
