--!strict
-- Réglages du joueur (doc 04 §4.7) : distance visée, sons, musique. Remote SetSetting(key, value).
-- La valeur est vérifiée et bornée ici (Shared/ShopMath.cleanSetting) avant d'être sauvegardée.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Zones = require(ReplicatedStorage.Config.Zones)
local LaneMath = require(ReplicatedStorage.Shared.LaneMath)
local Net = require(ReplicatedStorage.Shared.Net)
local ShopMath = require(ReplicatedStorage.Shared.ShopMath)
local DataService = require(ServerScriptService.Services.DataService)

local RANGE_CAP = LaneMath.rangeCap(Zones.List, Zones.lastPlayableIndex())

local SettingsService = {}

function SettingsService:Set(player: Player, key: any, value: any): { ok: boolean, reason: string? }
	local data = DataService:GetData(player)
	if not data then
		return { ok = false, reason = "NotLoaded" }
	end
	local clean = ShopMath.cleanSetting(key, value, RANGE_CAP)
	if clean == nil then
		return { ok = false, reason = "BadRequest" }
	end
	local settings = data.Settings :: any
	if settings[key] ~= clean then
		settings[key] = clean
		DataService:Replicate(player, "Settings")
	end
	return { ok = true }
end

function SettingsService:Init() end

function SettingsService:Start()
	Net.func("SetSetting").OnServerInvoke = function(player: Player, key: any, value: any)
		return SettingsService:Set(player, key, value)
	end
end

return SettingsService
