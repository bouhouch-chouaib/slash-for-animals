--!strict
-- Bonus achetés (doc 05 §9) : passes x2 Argent et x2 Range, x2 Range à durée limitée, et bonus de la flamme du jour
-- (Config/Daily). Les autres services demandent leur multiplicateur ici ; les achats eux-mêmes sont dans
-- MonetizationService.
-- Un pass acheté n'est pas écrit dans la sauvegarde : Roblox dit s'il est possédé, relu régulièrement (essai gratuit
-- fini, achat sur le site). Seul un pass reçu en cadeau est sauvegardé (`Passes`).
-- Attributs du joueur, lus par son client : PassCash, PassRange (vrai s'il l'a), BoostUntil (heure serveur, 0 : aucun).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Daily = require(ReplicatedStorage.Config.Daily)
local Products = require(ReplicatedStorage.Config.Products)
local DailyMath = require(ReplicatedStorage.Shared.DailyMath)
local Signal = require(ReplicatedStorage.Shared.Signal)
local DataService = require(ServerScriptService.Services.DataService)

local READY_TIMEOUT = 6 -- on n'attend pas Roblox plus longtemps pour savoir quels passes il possède

local BonusService = {}

BonusService.Changed = Signal.new() -- (player) : un de ses multiplicateurs a changé

local owned: { [Player]: { [string]: boolean } } = {} -- passes possédés sur Roblox, ou donnés à un testeur
local ready: { [Player]: boolean } = {} -- première lecture faite
local boostUntil: { [Player]: number } = {}

local function now(): number
	return Workspace:GetServerTimeNow()
end

function BonusService:Owns(player: Player, pass: string): boolean
	local data = DataService:GetData(player)
	return (owned[player] ~= nil and owned[player][pass] == true) or (data ~= nil and data.Passes[pass] == true)
end

-- A-t-il payé un pass lui-même ? Un pass reçu en cadeau ne compte pas (AwardService : badge)
function BonusService:Bought(player: Player): boolean
	for _, product in Products.List do
		if product.Pass and owned[player] and owned[player][product.Id] then
			return true
		end
	end
	return false
end

local function publish(player: Player)
	local changed = false
	for _, product in Products.List do
		if product.Pass then
			local owns = BonusService:Owns(player, product.Id)
			changed = changed or owns ~= (player:GetAttribute(product.Id) == true)
			player:SetAttribute(product.Id, owns)
		end
	end
	if changed then
		BonusService.Changed:Fire(player)
	end
end

-- Produit des passes qui agissent sur cette valeur (« Cash » ou « Range »)
local function passes(player: Player, stat: string): number
	local mult = 1
	for _, product in Products.List do
		local bonus = product.Bonus
		if bonus and bonus.Stat == stat and BonusService:Owns(player, product.Id) then
			mult *= bonus.Mult
		end
	end
	return mult
end

function BonusService:CashMult(player: Player): number
	return passes(player, "Cash")
end

function BonusService:RangeMult(player: Player): number
	local boosted = (boostUntil[player] or 0) > now()
	return passes(player, "Range") * (if boosted then Products.BoostMult else 1)
end

-- Flamme du jour : elle augmente l'argent et la Range autant l'un que l'autre
function BonusService:FlameMult(player: Player): number
	local data = DataService:GetData(player)
	return 1 + (if data then DailyMath.bonus(data.Daily.Streak, Daily.Bonus) else 0)
end

-- Pass qu'on vient d'acheter (`saved` : reçu en cadeau, donc gardé dans la sauvegarde)
function BonusService:GivePass(player: Player, pass: string, saved: boolean?)
	local data = DataService:GetData(player)
	if saved and data then
		data.Passes[pass] = true
		DataService:Replicate(player, "Passes")
	elseif owned[player] then
		owned[player][pass] = true
	end
	publish(player)
end

-- Ajoute du x2 Range ; le temps ne passe qu'en jeu
function BonusService:AddBoost(player: Player, seconds: number)
	local data = DataService:GetData(player)
	if not data then
		return
	end
	data.RangeBoost = math.max(data.RangeBoost, 0) + seconds
	boostUntil[player] = now() + data.RangeBoost
	player:SetAttribute("BoostUntil", boostUntil[player])
	DataService:Replicate(player, "RangeBoost")
end

-- Relit sur Roblox les passes du joueur. Un échec garde ce qu'on savait.
local function check(player: Player)
	for _, product in Products.List do
		if product.Pass and product.Asset > 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, product.Asset)
			end)
			if ok and owned[player] then
				owned[player][product.Id] = owns
			end
		end
	end
	if player.Parent and DataService:IsLoaded(player) then
		publish(player)
	end
end

-- Attend de savoir quels passes ce joueur possède (revenu hors ligne) ; ne bloque jamais longtemps
function BonusService:WaitReady(player: Player)
	local limit = os.clock() + READY_TIMEOUT
	while player.Parent and not ready[player] and os.clock() < limit do
		task.wait()
	end
end

local function welcome(player: Player)
	if owned[player] then
		return
	end
	owned[player] = {}
	local data = DataService:GetData(player)
	if data and data.RangeBoost > 0 then
		BonusService:AddBoost(player, 0)
	end
	check(player)
	if owned[player] then
		ready[player] = true
	end
end

function BonusService:Init() end

function BonusService:Start()
	DataService.ProfileLoaded:Connect(welcome)
	for _, player in Players:GetPlayers() do
		if DataService:IsLoaded(player) then
			task.spawn(welcome, player)
		end
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		owned[player] = nil
		ready[player] = nil
		boostUntil[player] = nil
	end)

	-- Acheté à l'instant : Roblox garde un moment son ancienne réponse, on donne donc le pass tout de suite
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, id: number, bought: boolean)
		for _, product in Products.List do
			if bought and product.Pass and product.Asset == id then
				BonusService:GivePass(player, product.Id)
			end
		end
	end)

	local elapsed = 0
	while true do
		elapsed += task.wait(1)
		for player, untilAt in boostUntil do
			local data = DataService:GetData(player)
			if data then
				data.RangeBoost = math.max(untilAt - now(), 0)
				if data.RangeBoost == 0 then
					boostUntil[player] = nil
					player:SetAttribute("BoostUntil", 0)
					DataService:Replicate(player, "RangeBoost")
				end
			end
		end
		if elapsed >= Products.PassCheckSeconds then
			elapsed = 0
			for player in ready do
				task.spawn(check, player)
			end
		end
	end
end

return BonusService
