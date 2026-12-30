--!strict
-- Quêtes du jour (doc 02 §14, Config/Quests). Le serveur tire les quêtes, compte leur avancement à partir de ce que
-- font les autres services, et remplit les coffres. Le client ne fait que demander l'ouverture d'un coffre fini.
-- Au changement de jour (minuit UTC), les coffres finis et jamais ouverts sont donnés, puis tout repart de zéro.
-- `Grant` sert aussi au coffre gratuit (FreeChestService) et aux récompenses du jour (DailyService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Animals = require(ReplicatedStorage.Config.Animals)
local Dummies = require(ReplicatedStorage.Config.Dummies)
local Quests = require(ReplicatedStorage.Config.Quests)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local World = require(ReplicatedStorage.Config.World)
local Zones = require(ReplicatedStorage.Config.Zones)
local Beginner = require(ReplicatedStorage.Shared.Beginner)
local LaneMath = require(ReplicatedStorage.Shared.LaneMath)
local Net = require(ReplicatedStorage.Shared.Net)
local PlotMath = require(ReplicatedStorage.Shared.PlotMath)
local QuestMath = require(ReplicatedStorage.Shared.QuestMath)
local TrainingMath = require(ReplicatedStorage.Shared.TrainingMath)
local BonusService = require(ServerScriptService.Services.BonusService)
local DataService = require(ServerScriptService.Services.DataService)
local EggService = require(ServerScriptService.Services.EggService)
local LaunchService = require(ServerScriptService.Services.LaunchService)
local PlotService = require(ServerScriptService.Services.PlotService)
local TrainingService = require(ServerScriptService.Services.TrainingService)

-- Ce qu'un coffre a donné, pour le spectacle du client
export type Gift = { cash: number, range: number, luckySlash: number, boost: number, egg: EggService.EggGift? }

type Result = { ok: boolean, reason: string?, [string]: any }

local LAST_ZONE = Zones.lastPlayableIndex()
local SIZES: { string } = {}
for index, size in Rolls.Sizes do
	SIZES[index] = size.Id
end

local QuestService = {}

local notify: RemoteEvent
local rng = Random.new()
local dirty: { [Player]: boolean } = {} -- avancement pas encore envoyé au client

local function random(): number
	return rng:NextNumber()
end

local function fail(reason: string): Result
	return { ok = false, reason = reason }
end

local function today(): number
	return QuestMath.day(os.time(), Quests.DaySeconds)
end

local function unlockedZone(data: any): Zones.Zone
	return Zones.List[LaneMath.unlockedIndex(data.Range, Zones.List, LAST_ZONE)]
end

local function incomeOf(player: Player, data: any): number
	local plot = PlotService:GetPlot(player)
	return math.max(if plot then plot.Income else 0, PlotMath.totalIncome(data.Animals, Animals, Rolls))
end

-- Ce joueur, pour tirer des quêtes à sa mesure
local function portrait(player: Player, data: any): QuestMath.Player
	local zone = unlockedZone(data)
	local rarities = {}
	for index, animal in Animals.forZone(zone.Id) do
		rarities[index] = animal.Rarity
	end
	local dummy = Dummies.ByLevel[math.max(data.DummyLevel, 1)]
	return {
		Zone = { Id = zone.Id, BaseIncome = zone.BaseIncome },
		Rarities = rarities,
		StrikeGain = dummy.Gain,
		StrikeSeconds = Dummies.StrikeInterval,
		Income = incomeOf(player, data),
	}
end

local function deal(player: Player, data: any)
	local state = data.Quests
	local tier = state.Finished + 1
	state.List = if tier <= #Quests.Tiers
		then QuestMath.draw(tier, state.Last, portrait(player, data), Quests, random)
		else {}
end

local function publish(player: Player)
	dirty[player] = nil
	DataService:Replicate(player, "Quests")
end

-- Donne une récompense de coffre (Config/Quests, Reward) et dit ce qu'elle contenait. `species` : l'espèce qui sort de l'œuf,
-- au lieu d'une de son dernier biome (animal du boss) ; `floor` : la mutation qu'elle a au moins
function QuestService:Grant(player: Player, reward: Quests.Reward, species: string?, floor: string?): Gift?
	local data = DataService:GetData(player)
	if not data then
		return nil
	end
	local zone = unlockedZone(data)
	local _, span = TrainingMath.zoneProgress(data.Range, Zones.List)
	local gift: Gift = {
		cash = QuestMath.cash(reward, incomeOf(player, data), zone.BaseIncome),
		range = QuestMath.range(reward, span),
		luckySlash = reward.LuckySlash or 0,
		boost = reward.Boost or 0,
	}
	if reward.Egg then
		local egg = Quests.Eggs[reward.Egg]
		local id, mutation, size = QuestMath.egg(egg, Animals.forZone(zone.Id), random)
		id = species or id
		if floor then
			mutation = QuestMath.atLeast(mutation, floor, Rolls)
		end
		-- Compté maintenant, d'après ce que sa base gagne au moment où il le prend
		local worth = egg.Worth
		if worth then
			local goal = worth.Share * PlotMath.totalIncome(data.Animals, Animals, Rolls)
			mutation, size = QuestMath.lift(worth, mutation, size, goal, function(m: string, s: string): number
				return PlotMath.animalIncome(
					{ Id = id, Mutation = m, Size = s, Placed = false, Zone = zone.Id },
					Animals,
					Rolls
				)
			end, Rolls)
		end
		-- Même cote que si elle sortait du couloir, sans aucune chance ; une espèce hors biome a celle du plus rare
		local oneIn = Rolls.RankOneIn[math.min(Animals.ById[id].Rank + 1, #Rolls.RankOneIn)]
			/ Rolls.MutationById[mutation].P
			/ Rolls.SizeById[size].P
		gift.egg = EggService:Give(player, id, mutation, size, oneIn, zone.Id)
	end
	if gift.luckySlash > 0 then
		DataService:Increment(player, "LuckySlash", gift.luckySlash)
	end
	if gift.boost > 0 then
		BonusService:AddBoost(player, gift.boost)
	end
	if gift.range > 0 then
		DataService:Increment(player, "Range", gift.range)
	end
	if gift.cash > 0 then
		DataService:Increment(player, "Cash", gift.cash)
	end
	return gift
end

-- Nouveau jour : les coffres oubliés sont donnés, puis les quêtes repartent du premier coffre
local function renew(player: Player, data: any)
	local state = data.Quests
	local forgotten = 0
	if state.Day > 0 then
		for tier = 1, state.Finished do
			if not state.Claimed[tier] then
				state.Claimed[tier] = true
				QuestService:Grant(player, Quests.Tiers[tier].Reward)
				forgotten += 1
			end
		end
	end
	state.Day = today()
	state.Finished = 0
	state.Claimed = table.create(#Quests.Tiers, false)
	state.Last = {}
	state.Swaps = 0
	deal(player, data)
	publish(player)
	if forgotten > 0 then
		notify:FireClient(player, { key = "Quests.Forgotten", vars = { n = forgotten }, kind = "success" })
	end
end

-- Les quêtes d'hier ne comptent plus, même si l'horloge du service n'est pas encore passée
local function current(player: Player): any
	local data = DataService:GetData(player)
	if data and data.Quests.Day ~= today() then
		renew(player, data)
	end
	return data
end

-- Les 3 quêtes sont faites : le coffre attend, et celles du suivant commencent
local function finishTier(player: Player, data: any)
	local state = data.Quests
	state.Last = {}
	for index, quest in state.List do
		state.Last[index] = quest.Kind
	end
	state.Finished += 1
	deal(player, data)
end

local function progress(player: Player, event: QuestMath.Event)
	local data = current(player)
	if not data then
		return
	end
	local state = data.Quests
	local moved, finished = false, false
	for _, quest in state.List do
		if QuestMath.isDone(quest) then
			continue
		end
		local step = QuestMath.step(quest, event, Quests.Rarities, SIZES)
		if step > 0 then
			moved = true
			quest.Progress = math.min(quest.Progress + step, quest.Goal)
			finished = finished or QuestMath.isDone(quest)
		end
	end
	if not moved then
		return
	end
	if not finished then
		dirty[player] = true
		return
	end
	if QuestMath.allDone(state.List) then
		finishTier(player, data)
	end
	publish(player)
end

function QuestService:Claim(player: Player, tier: any): Result
	local data = current(player)
	if not data then
		return fail("NotLoaded")
	end
	local entry = if type(tier) == "number" then Quests.Tiers[tier] else nil
	if not entry then
		return fail("BadRequest")
	end
	local state = data.Quests
	if tier > state.Finished then
		return fail("QuestsLeft")
	end
	if Beginner.is(data) then
		return fail("Beginner")
	end
	if state.Claimed[tier] then
		return fail("ChestEmpty")
	end
	local spot = World.Hub.Quests
	if not QuestService:IsNear(player, spot.X, spot.Z, Quests.ClaimDistance) then
		return fail("ChestFar")
	end
	state.Claimed[tier] = true
	local gift = QuestService:Grant(player, entry.Reward)
	publish(player)
	return { ok = true, reward = gift }
end

-- La quête `index` du coffre en cours, si elle peut être changée
function QuestService:Swappable(player: Player, index: any): QuestMath.Quest?
	local data = current(player)
	local quest = if data and type(index) == "number" then data.Quests.List[index] else nil
	return if quest and not QuestMath.isDone(quest) then quest else nil
end

-- Lui reste-t-il un changement gratuit aujourd'hui ?
function QuestService:HasFreeSwap(player: Player): boolean
	local data = current(player)
	return data ~= nil and data.Quests.Swaps < Quests.FreeSwaps
end

-- Remplace la quête `index` si c'est encore une `kind`
function QuestService:Swap(player: Player, index: any, kind: string): boolean
	local quest = QuestService:Swappable(player, index)
	local data = DataService:GetData(player)
	if not quest or not data or quest.Kind ~= kind then
		return false
	end
	local state = data.Quests
	local other = QuestMath.swap(state.Finished + 1, index, kind, portrait(player, data), Quests, random)
	if not other then
		return false
	end
	state.List[index] = other
	state.Swaps += 1
	publish(player)
	return true
end

-- Les 4 coffres du jour sont-ils tous faits et ouverts ?
function QuestService:AllOpened(player: Player): boolean
	local data = current(player)
	if not data or data.Quests.Finished < #Quests.Tiers then
		return false
	end
	return QuestMath.ready(data.Quests) == nil
end

-- Achat « nouveaux coffres » : 4 coffres de plus aujourd'hui
function QuestService:Restart(player: Player): boolean
	local data = DataService:GetData(player)
	if not data or not QuestService:AllOpened(player) then
		return false
	end
	local swaps = data.Quests.Swaps
	renew(player, data)
	data.Quests.Swaps = swaps -- le changement gratuit est pour la journée
	publish(player)
	return true
end

-- Le personnage est-il à moins de `distance` studs de ce point du hub ?
function QuestService:IsNear(player: Player, x: number, z: number, distance: number): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	return (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(x, 0, z)).Magnitude <= distance
end

-- Debug : finit les quêtes du coffre en cours, ou repart d'un jour neuf
function QuestService:Complete(player: Player): boolean
	local data = current(player)
	if not data or #data.Quests.List == 0 then
		return false
	end
	finishTier(player, data)
	publish(player)
	return true
end

function QuestService:Reset(player: Player)
	local data = DataService:GetData(player)
	if data then
		data.Quests.Day = 0
		renew(player, data)
	end
end

function QuestService:Init()
	notify = Net.event("Notify")
end

function QuestService:Start()
	DataService.ProfileLoaded:Connect(function(player: Player)
		current(player)
	end)
	LaunchService.ThrowResolved:Connect(function(player: Player, outcome: any)
		local capture = outcome.Capture
		if capture then
			progress(player, {
				Kind = "Catch",
				Zone = outcome.ZoneId,
				Rarity = Animals.ById[outcome.AnimalId].Rarity,
				Mutation = capture.mutation,
				Size = capture.size,
				Mode = outcome.Mode,
				Exceptional = outcome.Exceptional,
			})
		end
	end)
	TrainingService.Trained:Connect(function(player: Player, gain: number)
		progress(player, { Kind = "Range", Amount = gain })
	end)
	TrainingService.BubblePopped:Connect(function(player: Player)
		progress(player, { Kind = "Bubbles" })
	end)
	PlotService.Earned:Connect(function(player: Player, amount: number)
		progress(player, { Kind = "Earn", Amount = amount })
	end)
	PlotService.Sold:Connect(function(player: Player, count: number)
		progress(player, { Kind = "Sell", Amount = count })
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		dirty[player] = nil
	end)

	Net.func("ClaimQuestChest").OnServerInvoke = function(player: Player, tier: any)
		return QuestService:Claim(player, tier)
	end

	while true do
		task.wait(Quests.SyncSeconds)
		for _, player in Players:GetPlayers() do
			if current(player) and dirty[player] then
				publish(player)
			end
		end
	end
end

return QuestService
