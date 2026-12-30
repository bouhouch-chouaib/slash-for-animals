--!strict
-- Lames (doc 05 §5, doc 04 §4.1) : achat au Blade Shop (sorte « Blade » du remote Purchase) et
-- choix de la lame équipée (remote EquipBlade). Une lame achetée est équipée tout de suite.
-- Le prix est lu ici, jamais reçu du client. La lame équipée est publiée dans l'attribut « Blade » du
-- joueur : chaque client la dessine dans sa main (HeldBladeController).
-- Essai (Shared/Testers) : un testeur équipe gratuitement une lame qu'il n'a pas. Elle n'est que
-- prêtée : rien n'est sauvegardé, il retrouve sa vraie lame en revenant.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Blades = require(ReplicatedStorage.Config.Blades)
local Net = require(ReplicatedStorage.Shared.Net)
local ShopMath = require(ReplicatedStorage.Shared.ShopMath)
local Testers = require(ReplicatedStorage.Shared.Testers)
local DataService = require(ServerScriptService.Services.DataService)
local ShopService = require(ServerScriptService.Services.ShopService)

local ID_MAX_LENGTH = 40

local BladeService = {}

local trials: { [Player]: string } = {} -- lame prêtée pour l'essai

local function publish(player: Player)
	local data = DataService:GetData(player)
	if data then
		player:SetAttribute("BladeBase", Blades.best(data.BladeOwned)) -- d'abord : le client lit les deux ensemble
		player:SetAttribute("Blade", trials[player] or data.BladeEquipped)
	end
end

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
	trials[player] = nil
	table.insert(data.BladeOwned, blade.Id)
	DataService:Replicate(player, "BladeOwned")
	DataService:Set(player, "BladeEquipped", blade.Id)
	return true, nil
end

-- Donne une lame d'event (résolutions 2027) et l'équipe
function BladeService:Give(player: Player, id: string)
	local data = DataService:GetData(player)
	if not data or not Blades.ById[id] then
		return
	end
	trials[player] = nil
	if not ShopMath.owns(data.BladeOwned, id) then
		table.insert(data.BladeOwned, id)
		DataService:Replicate(player, "BladeOwned")
	end
	DataService:Set(player, "BladeEquipped", id)
	publish(player)
end

function BladeService:Equip(player: Player, id: any): { ok: boolean, reason: string? }
	local data = DataService:GetData(player)
	if not data then
		return { ok = false, reason = "NotLoaded" }
	end
	if type(id) ~= "string" or #id > ID_MAX_LENGTH or not Blades.ById[id] then
		return { ok = false, reason = "BadRequest" }
	end
	if ShopMath.canTryBlade(Blades.ById[id], data.BladeOwned, Testers.allowed(player)) then
		trials[player] = id
		publish(player)
		return { ok = true }
	end
	if not ShopMath.owns(data.BladeOwned, id) then
		return { ok = false, reason = "NotOwned" }
	end
	trials[player] = nil
	if data.BladeEquipped ~= id then
		DataService:Set(player, "BladeEquipped", id)
	end
	publish(player)
	return { ok = true }
end

function BladeService:Init()
	ShopService:RegisterKind("Blade", buyBlade)
end

function BladeService:Start()
	Net.func("EquipBlade").OnServerInvoke = function(player: Player, id: any)
		return BladeService:Equip(player, id)
	end
	DataService.ProfileLoaded:Connect(function(player: Player)
		publish(player)
	end)
	DataService.Changed:Connect(function(player: Player, key: string)
		if key == "BladeEquipped" or key == "BladeOwned" then
			publish(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		trials[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		publish(player)
	end
end

return BladeService
