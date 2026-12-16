--!strict
-- Revenu hors ligne (doc 02 §10, Config/Plot.Offline) : les animaux posés rapportent aussi quand le joueur est parti.
-- L'heure de sa dernière présence est notée chaque seconde dans sa sauvegarde, donc juste même si le serveur plante.
-- À son retour, le gain attend dans Offline.Cash : le panneau « WELCOME BACK! » l'affiche (UIController/WelcomeBack),
-- et Remote ClaimOffline le verse. Parti sans l'avoir pris, il le retrouve la fois suivante, ajouté au nouveau.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local PlotConfig = require(ReplicatedStorage.Config.Plot)
local Net = require(ReplicatedStorage.Shared.Net)
local PlotMath = require(ReplicatedStorage.Shared.PlotMath)
local DataService = require(ServerScriptService.Services.DataService)
local BonusService = require(ServerScriptService.Services.BonusService)
local PlotService = require(ServerScriptService.Services.PlotService)

local OfflineService = {}

local welcomed: { [Player]: boolean } = {} -- absence déjà comptée : on peut noter sa présence

local function pay(player: Player, cash: number)
	local data = DataService:GetData(player)
	if data then
		data.Stats.TotalEarned += cash
		DataService:Increment(player, "Cash", cash)
	end
end

-- Compte une absence de `away` secondes
function OfflineService:Credit(player: Player, away: number)
	local data = DataService:GetData(player)
	if not data then
		return
	end
	local cfg = PlotConfig.Offline
	local cash = PlotMath.offlineCash(PlotService:IncomeOf(player, data), away, cfg)
	if cash <= 0 then
		return
	end
	if away < cfg.PanelSeconds and data.Offline.Cash <= 0 then
		pay(player, cash) -- simple reconnexion : versé sans panneau
		return
	end
	data.Offline.Cash += cash
	data.Offline.Seconds += away
	data.Offline.Capped = data.Offline.Capped or away > cfg.MaxSeconds
	DataService:Replicate(player, "Offline")
end

function OfflineService:Claim(player: Player): { ok: boolean, reason: string?, cash: number? }
	local data = DataService:GetData(player)
	if not data then
		return { ok = false, reason = "NotLoaded" }
	end
	local cash = data.Offline.Cash
	if cash <= 0 then
		return { ok = false, reason = "NothingToClaim" }
	end
	data.Offline.Cash = 0
	data.Offline.Seconds = 0
	data.Offline.Capped = false
	DataService:Replicate(player, "Offline")
	pay(player, cash)
	return { ok = true, cash = cash }
end

-- Gain qui attend d'être versé
function OfflineService:Waiting(player: Player): number
	local data = DataService:GetData(player)
	return if data then data.Offline.Cash else 0
end

-- Achat « x2 hors ligne » : verse `extra` en plus, et le gain affiché s'il attend encore
function OfflineService:Double(player: Player, extra: number)
	OfflineService:Claim(player)
	pay(player, extra)
end

local function welcome(player: Player)
	BonusService:WaitReady(player) -- le pass x2 Argent compte aussi pour l'absence
	local data = DataService:GetData(player)
	if not data or welcomed[player] then
		return
	end
	welcomed[player] = true
	local now = os.time()
	local seen = data.Offline.SeenAt
	data.Offline.SeenAt = now
	if seen > 0 then -- 0 : nouveau joueur, ou sauvegarde d'avant le revenu hors ligne
		OfflineService:Credit(player, now - seen)
	end
	player:SetAttribute("OfflineCounted", true) -- le client sait si un panneau l'attend (DailyController)
end

function OfflineService:Init() end

function OfflineService:Start()
	DataService.ProfileLoaded:Connect(welcome)
	for _, player in Players:GetPlayers() do
		welcome(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		welcomed[player] = nil
	end)

	Net.func("ClaimOffline").OnServerInvoke = function(player: Player)
		return OfflineService:Claim(player)
	end

	-- Pas répliqué : le client n'en a pas besoin
	while true do
		task.wait(1)
		for player in welcomed do
			local data = DataService:GetData(player)
			if data then
				data.Offline.SeenAt = os.time()
			end
		end
	end
end

return OfflineService
