--!strict
-- Ce que vaut aujourd'hui une récompense (Config/Quests, Reward) pour ce joueur, pour l'affichage : mêmes calculs que
-- le serveur, d'après sa Range et le revenu de sa base, bonus compris (attribut Income de son plot).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Zones = require(ReplicatedStorage.Config.Zones)
local LaneMath = require(ReplicatedStorage.Shared.LaneMath)
local QuestMath = require(ReplicatedStorage.Shared.QuestMath)
local TrainingMath = require(ReplicatedStorage.Shared.TrainingMath)
local DataController = require(script.Parent.Parent.DataController)
local PlotController = require(script.Parent.Parent.PlotController)

local RewardValue = {}

local function rangeNow(): number
	return tonumber(DataController:Get("Range")) or 0
end

function RewardValue.cash(reward: any): number
	local zone = Zones.List[LaneMath.unlockedIndex(rangeNow(), Zones.List, Zones.lastPlayableIndex())]
	local plot = PlotController:GetOwnPlot()
	local income = if plot then tonumber(plot:GetAttribute("Income")) or 0 else 0
	return QuestMath.cash(reward, income, zone.BaseIncome)
end

function RewardValue.range(reward: any): number
	local _, span = TrainingMath.zoneProgress(rangeNow(), Zones.List)
	return QuestMath.range(reward, span)
end

return RewardValue
