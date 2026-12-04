--!strict
-- Lames (doc 05 §5, doc 04 §4.1) : achat au Blade Shop (sorte « Blade » du remote Purchase) et
-- choix de la lame équipée (remote EquipBlade). Une lame achetée est équipée tout de suite.
-- Le prix est lu ici, jamais reçu du client.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Blades = require(ReplicatedStorage.Config.Blades)
local Net = require(ReplicatedStorage.Shared.Net)
local ShopMath = require(ReplicatedStorage.Shared.ShopMath)
local DataService = require(ServerScriptService.Services.DataService)
local ShopService = require(ServerScriptService.Services.ShopService)

local ID_MAX_LENGTH = 40

local BladeService = {}

local function buyBlade(player: Player, id: string): (boolean, string?)
	local data = DataService:GetData(player)
	if not data then
		return false, "NotLoaded"
	end
	local blade = Blades.ById[id]
	local allowed, reason = ShopMath.canBuyBlade(blade, data.BladeOwned, data.Cash)
	if not allowed then
		return false, reason
	end
	if not ShopService:Charge(player, blade.Price) then
		return false, "NotEnoughCash"
	end
	table.insert(data.BladeOwned, blade.Id)
	DataService:Replicate(player, "BladeOwned")
	DataService:Set(player, "BladeEquipped", blade.Id)
	return true, nil
end

function BladeService:Equip(player: Player, id: any): { ok: boolean, reason: string? }
	local data = DataService:GetData(player)
	if not data then
		return { ok = false, reason = "NotLoaded" }
	end
	if type(id) ~= "string" or #id > ID_MAX_LENGTH or not Blades.ById[id] then
		return { ok = false, reason = "BadRequest" }
	end
	if not ShopMath.owns(data.BladeOwned, id) then
		return { ok = false, reason = "NotOwned" }
	end
	if data.BladeEquipped ~= id then
		DataService:Set(player, "BladeEquipped", id)
	end
	return { ok = true }
end

function BladeService:Init()
	ShopService:RegisterKind("Blade", buyBlade)
end

function BladeService:Start()
	Net.func("EquipBlade").OnServerInvoke = function(player: Player, id: any)
		return BladeService:Equip(player, id)
	end
end

return BladeService
