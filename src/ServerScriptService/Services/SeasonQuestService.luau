--!strict
-- Quête de Noël (doc 13 §5, Config/SeasonQuest) : donne la récompense suivante si le joueur a trouvé assez d'animaux dans
-- les cadeaux. Season.Found est rempli par GiftService à l'ouverture ; Season.Claimed compte les récompenses prises.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Gifts = require(ReplicatedStorage.Config.Gifts)
local Quests = require(ReplicatedStorage.Config.Quests)
local SeasonQuest = require(ReplicatedStorage.Config.SeasonQuest)
local World = require(ReplicatedStorage.Config.World)
local GiftMath = require(ReplicatedStorage.Shared.GiftMath)
local Net = require(ReplicatedStorage.Shared.Net)
local BerryService = require(ServerScriptService.Services.BerryService)
local DataService = require(ServerScriptService.Services.DataService)
local GiftService = require(ServerScriptService.Services.GiftService)
local QuestService = require(ServerScriptService.Services.QuestService)
local SeasonService = require(ServerScriptService.Services.SeasonService)

type Result = { ok: boolean, reason: string?, step: number? }

local SeasonQuestService = {}

local function fail(reason: string): Result
	return { ok = false, reason = reason }
end

function SeasonQuestService:Claim(player: Player): Result
	local state = GiftService:State(player)
	if not state then
		return fail("NotLoaded")
	end
	if SeasonService:Current().Id ~= Gifts.Season then
		return fail("BadRequest")
	end
	local step = GiftMath.claimable(state.Found, state.Claimed, Gifts.Animals, #SeasonQuest.Steps)
	if not step then
		return fail("SeasonLeft")
	end
	local spot = World.Hub.Quests
	if not QuestService:IsNear(player, spot.X, spot.Z, Quests.ClaimDistance) then
		return fail("ChestFar")
	end
	-- Notée avant d'être donnée, dans la même sauvegarde : jamais deux fois
	state.Claimed = step
	local reward = SeasonQuest.Steps[step]
	if reward.LuckySlash then
		DataService:Increment(player, "LuckySlash", reward.LuckySlash)
	end
	if reward.Berry then
		BerryService:Give(player, reward.Berry, 1)
	end
	GiftService:AddCandy(player, reward.Candy or 0) -- envoie aussi la sauvegarde de l'event
	return { ok = true, step = step }
end

function SeasonQuestService:Init() end

function SeasonQuestService:Start()
	Net.func("ClaimSeasonQuest").OnServerInvoke = function(player: Player)
		return SeasonQuestService:Claim(player)
	end
end

return SeasonQuestService
