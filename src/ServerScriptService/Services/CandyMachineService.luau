--!strict
-- Machine du pôle Nord (doc 13 §6, Config/CandyMachine) : prend les sucres d'orge du joueur et donne à un de ses animaux la
-- mutation « Sucre d'orge », une seule fois par animal. Le client joue la scène ensuite (CandyController).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config.CandyMachine)
local Season = require(ReplicatedStorage.Config.Season)
local Net = require(ReplicatedStorage.Shared.Net)
local SeasonMath = require(ReplicatedStorage.Shared.SeasonMath)
local GiftService = require(ServerScriptService.Services.GiftService)
local PlotService = require(ServerScriptService.Services.PlotService)
local QuestService = require(ServerScriptService.Services.QuestService)
local SeasonService = require(ServerScriptService.Services.SeasonService)

type Result = { ok: boolean, reason: string? }

local CandyMachineService = {}

local spot = SeasonMath.prop(Season.ById[Config.Season], Config.Prop)

local function fail(reason: string): Result
	return { ok = false, reason = reason }
end

function CandyMachineService:Dip(player: Player, uid: any): Result
	local moment = SeasonService:Current()
	if moment.Id ~= Config.Season or moment.Stage < Config.Stage then
		return fail("MachineFrozen")
	end
	local state = GiftService:State(player)
	if not state then
		return fail("NotLoaded")
	end
	local candy = PlotService:IsCandy(player, uid)
	if candy == nil then
		return fail("UnknownAnimal")
	elseif candy then
		return fail("AlreadyCandy")
	end
	if not spot or not QuestService:IsNear(player, spot.X, spot.Z, Config.ServerDistance) then
		return fail("MachineFar")
	end
	if state.Candy < Config.Cost then
		return fail("NotEnoughCandy")
	end
	-- Payé et donné dans la même sauvegarde
	GiftService:AddCandy(player, -Config.Cost)
	PlotService:SetCandy(player, uid)
	return { ok = true }
end

function CandyMachineService:Init() end

function CandyMachineService:Start()
	Net.func("CandyAnimal").OnServerInvoke = function(player: Player, uid: any)
		return CandyMachineService:Dip(player, uid)
	end
end

return CandyMachineService
