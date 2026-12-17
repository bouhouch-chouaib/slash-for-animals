--!strict
-- Baies de chance (Config/Berries, doc 02 §7) : le joueur en mange une de son stock (`EatBerry`) ; elle attend la
-- prochaine capture, qui la consomme (CaptureService). Au plus une baie par sorte (mutation, taille).
-- Attributs du joueur, lus par tous les clients (BerryController) : BerryMutation, BerrySize (baie active, "" :
-- aucune), BerryEaten (« Id:numéro », change à chaque baie mangée : la scène se joue chez tout le monde).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Berries = require(ReplicatedStorage.Config.Berries)
local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(ServerScriptService.Services.DataService)

type Result = { ok: boolean, reason: string? }

local BerryService = {}

local eaten = 0 -- numéro de la dernière baie mangée, tous joueurs confondus

local function publish(player: Player)
	local data = DataService:GetData(player)
	if not data then
		return
	end
	for _, kind in Berries.Kinds do
		player:SetAttribute(`Berry{kind}`, (data.BerryActive :: any)[kind] or "")
	end
end

-- Mange une baie du stock. Refusée si une baie de la même sorte attend déjà sa capture.
function BerryService:Eat(player: Player, id: any): Result
	local berry = if type(id) == "string" then Berries.ById[id] else nil
	if not berry then
		return { ok = false, reason = "BadRequest" }
	end
	local data = DataService:GetData(player)
	if not data then
		return { ok = false, reason = "NotLoaded" }
	end
	if data.TutorialStep < Tutorial.Steps.Done then
		return { ok = false, reason = "Tutorial" }
	end
	if (data.Berries[berry.Id] or 0) <= 0 then
		return { ok = false, reason = "NoBerry" }
	end
	local active = data.BerryActive :: any
	if active[berry.Kind] ~= "" then
		return { ok = false, reason = "BerryActive" }
	end
	data.Berries[berry.Id] -= 1
	active[berry.Kind] = berry.Id
	DataService:Replicate(player, "Berries")
	DataService:Replicate(player, "BerryActive")
	-- La scène d'abord : les clients la voient avant l'éclat
	eaten += 1
	player:SetAttribute("BerryEaten", `{berry.Id}:{eaten}`)
	publish(player)
	return { ok = true }
end

-- Ajoute des baies au stock (achat, commande de debug)
function BerryService:Give(player: Player, id: string, count: number)
	local data = DataService:GetData(player)
	if not data or not Berries.ById[id] or count <= 0 then
		return
	end
	data.Berries[id] = (data.Berries[id] or 0) + math.floor(count)
	DataService:Replicate(player, "Berries")
end

-- Multiplicateurs des baies actives, par issue de Config/Rolls (nil : aucune baie)
function BerryService:Boost(player: Player): { [string]: number }?
	local data = DataService:GetData(player)
	if not data then
		return nil
	end
	local boost: { [string]: number } = {}
	local any = false
	for _, kind in Berries.Kinds do
		local berry = Berries.ById[(data.BerryActive :: any)[kind] or ""]
		if berry then
			boost[berry.Target] = Berries.Mult
			any = true
		end
	end
	return if any then boost else nil
end

-- La capture vient de profiter des baies actives : elles sont finies
function BerryService:Consume(player: Player)
	local data = DataService:GetData(player)
	if not data then
		return
	end
	local active = data.BerryActive :: any
	local changed = false
	for _, kind in Berries.Kinds do
		if active[kind] ~= "" then
			active[kind] = ""
			changed = true
		end
	end
	if changed then
		DataService:Replicate(player, "BerryActive")
		publish(player)
	end
end

function BerryService:Init() end

function BerryService:Start()
	Net.func("EatBerry").OnServerInvoke = function(player: Player, id: any)
		return BerryService:Eat(player, id)
	end
	DataService.ProfileLoaded:Connect(publish)
	for _, player in Players:GetPlayers() do
		publish(player)
	end
end

return BerryService
