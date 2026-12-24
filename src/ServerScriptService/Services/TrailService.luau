--!strict
-- Traînées de récompense de l'Index (doc 02 §13) : un biome complet donne la sienne, pour toujours. Le bonus compte dès
-- qu'elle est gagnée (PlotService pour l'argent, TrainingService pour la Range) ; l'équiper ne change que l'apparence.
-- La quête du Père Noël donne aussi la sienne (Config/SeasonQuest) : une fois donnée, elle reste après l'event.
-- La traînée portée est publiée dans l'attribut « Trail » du joueur : chaque client la dessine (TrailController).
-- Essai (Shared/Testers) : un testeur peut porter n'importe quelle traînée (/trail), sans rien sauvegarder.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Animals = require(ReplicatedStorage.Config.Animals)
local Gifts = require(ReplicatedStorage.Config.Gifts)
local SeasonQuest = require(ReplicatedStorage.Config.SeasonQuest)
local Trails = require(ReplicatedStorage.Config.Trails)
local Net = require(ReplicatedStorage.Shared.Net)
local TrailMath = require(ReplicatedStorage.Shared.TrailMath)
local DataService = require(ServerScriptService.Services.DataService)

local ID_MAX_LENGTH = 40

local TrailService = {}

local trials: { [Player]: string } = {} -- traînée prêtée pour l'essai

local function publish(player: Player)
	local data = DataService:GetData(player)
	if data then
		player:SetAttribute("Trail", trials[player] or data.TrailEquipped)
	end
end

-- Donne les traînées des biomes complets, et de la quête de Noël, qui manquent encore. `wear` : met la dernière gagnée si le joueur n'en porte
-- aucune (à la connexion, où aucune popup ne la propose)
local function award(player: Player, wear: boolean?)
	local data = DataService:GetData(player)
	if not data then
		return
	end
	local earned =
		TrailMath.earned(data.Index, data.TrailsUnlocked, Trails.List, Animals.ByZone :: any, Trails.SpeciesNeeded)
	if data.Season.Id == Gifts.Season then
		local rewarded = TrailMath.rewarded(data.Season.Claimed, SeasonQuest.Steps, data.TrailsUnlocked)
		table.move(rewarded, 1, #rewarded, #earned + 1, earned)
	end
	if #earned == 0 then
		return
	end
	for _, id in earned do
		data.TrailsUnlocked[id] = true
	end
	DataService:Replicate(player, "TrailsUnlocked")
	if wear and data.TrailEquipped == "" then
		DataService:Set(player, "TrailEquipped", earned[#earned])
	end
end

-- Équipe une traînée gagnée ; "" : aucune
function TrailService:Equip(player: Player, id: any): { ok: boolean, reason: string? }
	local data = DataService:GetData(player)
	if not data then
		return { ok = false, reason = "NotLoaded" }
	end
	if type(id) ~= "string" or #id > ID_MAX_LENGTH or (id ~= "" and not Trails.exists(id)) then
		return { ok = false, reason = "BadRequest" }
	end
	if id ~= "" and not data.TrailsUnlocked[id] then
		return { ok = false, reason = "NotOwned" }
	end
	trials[player] = nil
	if data.TrailEquipped ~= id then
		DataService:Set(player, "TrailEquipped", id)
	end
	publish(player)
	return { ok = true }
end

-- Essai d'un testeur : prête une traînée sans la donner (nil : reprend la sienne)
function TrailService:Try(player: Player, id: string?)
	trials[player] = id
	publish(player)
end

function TrailService:Init() end

function TrailService:Start()
	Net.func("EquipTrail").OnServerInvoke = function(player: Player, id: any)
		return TrailService:Equip(player, id)
	end
	DataService.ProfileLoaded:Connect(function(player: Player)
		award(player, true) -- biomes complétés avant que les traînées existent
		publish(player)
	end)
	DataService.Changed:Connect(function(player: Player, key: string)
		if key == "Index" or key == "Season" then
			award(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		trials[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		award(player, true)
		publish(player)
	end
end

return TrailService
