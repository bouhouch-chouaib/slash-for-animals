--!strict
-- Coffre gratuit du hub (doc 02 §12, Config/FreeChest) : le serveur retient les étapes faites et n'ouvre le coffre
-- qu'une fois par joueur. Aucune étape n'est vérifiable (Roblox ne dit ni qui aime un jeu, ni si une invitation est
-- partie) : le serveur vérifie seulement qu'elle a été commencée un peu avant.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local FreeChest = require(ReplicatedStorage.Config.FreeChest)
local World = require(ReplicatedStorage.Config.World)
local Beginner = require(ReplicatedStorage.Shared.Beginner)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(ServerScriptService.Services.DataService)
local QuestService = require(ServerScriptService.Services.QuestService)

type Result = { ok: boolean, reason: string?, [string]: any }

local STEPS: { [string]: FreeChest.Step } = {}
for _, step in FreeChest.Steps do
	STEPS[step.Id] = step
end

local FreeChestService = {}

local started: { [Player]: { [string]: number } } = {} -- os.clock() du début de chaque étape

local function fail(reason: string): Result
	return { ok = false, reason = reason }
end

function FreeChestService:Step(player: Player, id: any, phase: any): Result
	local data = DataService:GetData(player)
	if not data then
		return fail("NotLoaded")
	end
	local step = if type(id) == "string" then STEPS[id] else nil
	if not step or (phase ~= "start" and phase ~= "done") then
		return fail("BadRequest")
	end
	if data.FreeChest.Steps[id] then
		return { ok = true }
	end
	local clocks = started[player]
	if not clocks then
		clocks = {}
		started[player] = clocks
	end
	if phase == "start" then
		clocks[id] = os.clock()
		return { ok = true }
	end
	local since = clocks[id]
	if not since or os.clock() - since < step.MinSeconds then
		return fail("TooFast")
	end
	data.FreeChest.Steps[id] = true
	DataService:Replicate(player, "FreeChest")
	return { ok = true }
end

function FreeChestService:Open(player: Player): Result
	local data = DataService:GetData(player)
	if not data then
		return fail("NotLoaded")
	end
	if Beginner.is(data) then
		return fail("Beginner")
	end
	if data.FreeChest.Opened then
		return fail("ChestEmpty")
	end
	for _, step in FreeChest.Steps do
		if not data.FreeChest.Steps[step.Id] then
			return fail("StepsLeft")
		end
	end
	local spot = World.Hub.FreeChest
	if not QuestService:IsNear(player, spot.X, spot.Z, FreeChest.ClaimDistance) then
		return fail("ChestFar")
	end
	data.FreeChest.Opened = true
	local gift = QuestService:Grant(player, FreeChest.Reward)
	DataService:Replicate(player, "FreeChest")
	return { ok = true, reward = gift }
end

-- Debug : le coffre est de nouveau fermé, étapes à refaire
function FreeChestService:Reset(player: Player)
	if DataService:IsLoaded(player) then
		DataService:Set(player, "FreeChest", { Steps = {}, Opened = false })
	end
end

function FreeChestService:Init() end

function FreeChestService:Start()
	Players.PlayerRemoving:Connect(function(player: Player)
		started[player] = nil
	end)
	Net.func("FreeChestStep").OnServerInvoke = function(player: Player, id: any, phase: any)
		return FreeChestService:Step(player, id, phase)
	end
	Net.func("OpenFreeChest").OnServerInvoke = function(player: Player)
		return FreeChestService:Open(player)
	end
end

return FreeChestService
