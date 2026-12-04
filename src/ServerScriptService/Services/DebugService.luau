--!strict
-- Commandes de debug dans le chat, pour tester sans attendre. Réservées à Studio et au créateur
-- du jeu : pour tous les autres joueurs elles ne font rien.
--   /addanimal [Espèce] [Mutation] [Taille]   pose un animal sur ton plot (défaut : Chick Gold Large)
--   /cash <montant>                           ajoute de l'argent
--   /range <montant>                          fixe la Range (pour tester les biomes du couloir)
--   /tier <1-4>                               palier d'attaque de la prochaine capture (0 : annule)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local TextChatService = game:GetService("TextChatService")

local Animals = require(ReplicatedStorage.Config.Animals)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Net = require(ReplicatedStorage.Shared.Net)
local CaptureService = require(ServerScriptService.Services.CaptureService)
local DataService = require(ServerScriptService.Services.DataService)
local PlotService = require(ServerScriptService.Services.PlotService)

local DEFAULT_ANIMAL = { "Chick", "Gold", "Large" }
local MAX_CASH = 1e15
local MAX_RANGE = 1e12

local DebugService = {}

local notify: RemoteEvent

local function allowed(player: Player): boolean
	if RunService:IsStudio() then
		return true
	end
	return game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId
end

-- Retrouve une clé de config sans tenir compte de la casse ("chick" → "Chick")
local function matchKey(source: { [string]: any }, text: string?): string?
	if not text then
		return nil
	end
	for key in source do
		if string.lower(key) == string.lower(text) then
			return key
		end
	end
	return nil
end

local function reply(player: Player, key: string, vars: { [string]: any }?)
	notify:FireClient(player, { key = key, vars = vars })
end

local commands: { [string]: (player: Player, args: { string }) -> () } = {}

commands["/addanimal"] = function(player, args)
	local id = matchKey(Animals.ById, args[1] or DEFAULT_ANIMAL[1])
	local mutation = matchKey(Rolls.MutationById, args[2] or DEFAULT_ANIMAL[2])
	local size = matchKey(Rolls.SizeById, args[3] or DEFAULT_ANIMAL[3])
	if not (id and mutation and size) then
		reply(player, "Debug.BadAnimal")
		return
	end
	local uid = PlotService:GiveAnimal(player, id, mutation, size, 1)
	if not uid then
		reply(player, "Debug.BadAnimal")
		return
	end
	local placed = PlotService:Place(player, uid)
	reply(player, if placed.ok then "Debug.AnimalPlaced" else "Debug.AnimalInBag", { id = id })
end

commands["/cash"] = function(player, args)
	local amount = tonumber(args[1])
	if not amount or amount ~= amount or math.abs(amount) > MAX_CASH or not DataService:IsLoaded(player) then
		reply(player, "Debug.BadAmount")
		return
	end
	DataService:Increment(player, "Cash", amount)
end

-- Force le palier d'attaque de la prochaine capture (1 à 4) ; « /tier 0 » annule
commands["/tier"] = function(player, args)
	local tier = tonumber(args[1])
	if tier == 0 then
		CaptureService:ForceTier(player, nil)
		reply(player, "Debug.TierCleared")
	elseif tier and tier == tier and CaptureService:ForceTier(player, tier) then
		reply(player, "Debug.TierForced", { tier = tier })
	else
		reply(player, "Debug.BadTier")
	end
end

commands["/range"] = function(player, args)
	local amount = tonumber(args[1])
	if not amount or amount ~= amount or amount < 0 or amount > MAX_RANGE or not DataService:IsLoaded(player) then
		reply(player, "Debug.BadRange")
		return
	end
	DataService:Set(player, "Range", amount)
end

function DebugService:Init()
	notify = Net.event("Notify")
end

function DebugService:Start()
	for alias, run in commands do
		local command = Instance.new("TextChatCommand")
		command.Name = "Debug" .. string.sub(alias, 2)
		command.PrimaryAlias = alias
		command.Triggered:Connect(function(source: TextSource, message: string)
			local player = Players:GetPlayerByUserId(source.UserId)
			if not player or not allowed(player) then
				return
			end
			local args = string.split(message, " ")
			table.remove(args, 1) -- l'alias lui-même
			run(player, args)
		end)
		command.Parent = TextChatService
	end
end

return DebugService
