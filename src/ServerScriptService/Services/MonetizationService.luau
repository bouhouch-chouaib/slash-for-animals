--!strict
-- Achats Robux (doc 05 §9, Config/Products). Le client demande (`RequestPurchase`), le serveur vérifie que l'achat a
-- un sens à cet instant et note à quoi il servira (`Intents`), puis le client ouvre la fenêtre de Roblox. L'effet
-- n'est donné qu'ici, quand Roblox confirme le paiement (ProcessReceipt) : une fois par reçu, et le reçu n'est
-- validé qu'une fois la sauvegarde écrite.
-- Payé trop tard (l'animal est vendu, la journée a changé…) : l'achat devient un CRÉDIT, réutilisable gratuitement
-- par le même bouton. On ne prend jamais d'argent pour rien.
-- Vente fermée (Products.Open) : seuls les testeurs achètent, sans payer.
-- Attributs du joueur lus par son client : Sales (« Open », « Test » ou « Closed »), PaidRandom (achats au hasard
-- permis dans son pays).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Animals = require(ReplicatedStorage.Config.Animals)
local Products = require(ReplicatedStorage.Config.Products)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Zones = require(ReplicatedStorage.Config.Zones)
local LaneMath = require(ReplicatedStorage.Shared.LaneMath)
local Net = require(ReplicatedStorage.Shared.Net)
local OfferMath = require(ReplicatedStorage.Shared.OfferMath)
local ShopMath = require(ReplicatedStorage.Shared.ShopMath)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Testers = require(ReplicatedStorage.Shared.Testers)
local TrainingMath = require(ReplicatedStorage.Shared.TrainingMath)
local Types = require(ReplicatedStorage.Shared.Types)
local BerryService = require(ServerScriptService.Services.BerryService)
local BonusService = require(ServerScriptService.Services.BonusService)
local CaptureService = require(ServerScriptService.Services.CaptureService)
local DataService = require(ServerScriptService.Services.DataService)
local EggService = require(ServerScriptService.Services.EggService)
local OfflineService = require(ServerScriptService.Services.OfflineService)
local PlotService = require(ServerScriptService.Services.PlotService)
local QuestService = require(ServerScriptService.Services.QuestService)
local WeatherService = require(ServerScriptService.Services.WeatherService)

type Data = Types.PlayerData
type Product = Products.Product
type Eggs = { EggService.EggGift }
type Intent = { [string]: any }
type Result = { ok: boolean, reason: string?, [string]: any }
-- `check` : l'achat a-t-il un sens maintenant ? Rend ce qu'il faut retenir, ou nil et la raison du refus.
-- `apply` : livre. Faux si ce n'est plus possible : l'achat devient un crédit.
type Moment = {
	check: (player: Player, data: Data, arg: any) -> (Intent?, string?),
	apply: (player: Player, data: Data, intent: Intent) -> boolean,
}

local LAST_ZONE = Zones.lastPlayableIndex()
local MAX_TEXT = 40
local POLICY_RETRY = 20
local REQUEST_GAP = 0.3 -- secondes entre deux demandes d'un joueur

local MonetizationService = {}

MonetizationService.Paid = Signal.new() -- (player) : un article payé en Robux est livré et enregistré (AwardService : badge)

local purchased: RemoteEvent
local rng = Random.new()
local handling: { [string]: boolean } = {} -- reçus en cours de livraison
local askedAt: { [Player]: number } = {}

local function fail(reason: string): Result
	return { ok = false, reason = reason }
end

local function text(value: any): string?
	return if type(value) == "string" and #value <= MAX_TEXT then value else nil
end

----------------------------------------------------------------------------------------------------
-- Achats simples

-- Œufs de la boutique : tirés ici, déjà dans le sac quand le client les fait éclore
local function hatch(player: Player, data: Data, egg: Products.Egg, count: number): Eggs
	local zone = Zones.List[LaneMath.unlockedIndex(data.Range, Zones.List, LAST_ZONE)]
	local residents = Animals.forZone(zone.Id)
	local eggs: Eggs = {}
	for _ = 1, count do
		local id, mutation, size, oneIn = OfferMath.hatch(egg, residents, function()
			return rng:NextNumber()
		end)
		local given = EggService:Give(player, id, mutation, size, oneIn, zone.Id)
		if given then
			table.insert(eggs, given)
		end
	end
	return eggs
end

local function give(player: Player, data: Data, gift: Products.Give): Eggs?
	if gift.LuckySlash then
		DataService:Increment(player, "LuckySlash", gift.LuckySlash)
	end
	if gift.Dice then
		local dice = data.ExtraDice :: { [string]: number }
		dice[gift.Dice] = (dice[gift.Dice] or 0) + 1
		DataService:Replicate(player, "ExtraDice")
	end
	if gift.Berry then
		BerryService:Give(player, gift.Berry, gift.Count or 1)
	end
	if gift.Minutes then
		local income = PlotService:IncomeOf(player, data)
		DataService:Increment(player, "Cash", ShopMath.cashPack(income, gift.Minutes, gift.Least or 0))
	end
	if gift.Share then
		local zone = TrainingMath.nextZone(data.Range, Zones.List, LAST_ZONE) or Zones.List[LAST_ZONE]
		DataService:Increment(player, "Range", ShopMath.rangePack(zone.RangeRequired, gift.Share))
	end
	if gift.Boost then
		BonusService:AddBoost(player, gift.Boost)
	end
	if gift.Egg then
		return hatch(player, data, Products.Eggs[gift.Egg], gift.Count or 1)
	end
	return nil
end

----------------------------------------------------------------------------------------------------
-- Achats liés à un moment du jeu

local function starterLeft(data: Data): number
	return OfferMath.starterLeft(data.Starter, os.time(), Products.Moments.Starter.Seconds)
end

local function catch(data: Data, uid: any, oneIn: number): Types.AnimalRecord?
	local id = text(uid)
	local record = if id then data.Animals[id] else nil
	return if record and (record.OneIn or 0) >= oneIn then record else nil
end

local function sellLure(key: string): Moment
	return {
		check = function(_, data, arg)
			local id = if type(arg) == "table" then text(arg.Id) else nil
			local zoneId = if type(arg) == "table" then text(arg.Zone) else nil
			local zone = if zoneId then Zones.ById[zoneId] else nil
			if not id or not zone or zone.Index > LaneMath.unlockedIndex(data.Range, Zones.List, LAST_ZONE) then
				return nil, "BadRequest"
			end
			if data.Lure.Id ~= "" then
				return nil, "LureSet"
			end
			if OfferMath.lure(id, Animals.forZone(zone.Id), data.Index, Products.Moments.Lure) ~= key then
				return nil, "OfferOver"
			end
			return { Id = id, Zone = zone.Id }
		end,
		apply = function(player, data, intent)
			if data.Lure.Id ~= "" or not Animals.ById[intent.Id] or not Zones.ById[intent.Zone] then
				return false
			end
			DataService:Set(player, "Lure", { Id = intent.Id, Zone = intent.Zone })
			return true
		end,
	}
end

local moments: { [string]: Moment } = {
	Starter = {
		check = function(_, data)
			if starterLeft(data) <= 0 then
				return nil, "OfferOver"
			end
			return {}
		end,
		apply = function(player, data)
			data.Starter.Bought = true
			DataService:Replicate(player, "Starter")
			give(player, data, Products.ById.Starter.Give :: Products.Give)
			return true
		end,
	},
	MutationUp = {
		check = function(_, data, arg)
			local record = catch(data, arg, Products.Moments.MutationUp.OneIn)
			local last = Products.Moments.MutationUp.Last
			if not record or not OfferMath.nextMutation(record.Mutation, Rolls.Mutations, last) then
				return nil, "OfferOver"
			end
			return { Uid = arg }
		end,
		apply = function(player, data, intent)
			local record = data.Animals[intent.Uid]
			local last = Products.Moments.MutationUp.Last
			local better = if record then OfferMath.nextMutation(record.Mutation, Rolls.Mutations, last) else nil
			return better ~= nil and PlotService:SetMutation(player, intent.Uid, better)
		end,
	},
	Twin = {
		check = function(_, data, arg)
			local record = catch(data, arg, Products.Moments.Twin.OneIn)
			if not record then
				return nil, "OfferOver"
			end
			-- Copié maintenant : le jumeau arrive même si l'original est vendu pendant le paiement
			return {
				Id = record.Id,
				Mutation = record.Mutation,
				Size = record.Size,
				OneIn = record.OneIn,
				Zone = record.Zone,
			}
		end,
		apply = function(player, _, intent)
			return type(intent.Id) == "string"
				and PlotService:GiveAnimal(
						player,
						intent.Id,
						intent.Mutation,
						intent.Size,
						intent.OneIn,
						intent.Zone
					)
					~= nil
		end,
	},
	Ticket = {
		check = function(_, data)
			local zone = Zones.List[LaneMath.unlockedIndex(data.Range, Zones.List, LAST_ZONE) + 1]
			if not zone or zone.Index > LAST_ZONE or data.TicketZones[zone.Id] then
				return nil, "OfferOver"
			end
			if data.Ticket > 0 then
				return nil, "TicketSet"
			end
			return { Zone = zone.Id }
		end,
		apply = function(player, data, intent)
			if
				not Zones.ById[intent.Zone]
				or LaneMath.unlockedIndex(data.Range, Zones.List, LAST_ZONE) >= LAST_ZONE
			then
				return false
			end
			data.TicketZones[intent.Zone] = true
			DataService:Replicate(player, "TicketZones")
			DataService:Set(player, "Ticket", data.Ticket + 1)
			return true
		end,
	},
	Lure = sellLure("Lure"),
	LureLast = sellLure("LureLast"),
	Recall = {
		check = function()
			local id = WeatherService:LostRare(Products.Moments.Recall.Seconds)
			if not id then
				return nil, "OfferOver"
			end
			return { Id = id }
		end,
		apply = function(player, _, intent)
			return Animals.ById[intent.Id] ~= nil and WeatherService:Recall(intent.Id, player.DisplayName)
		end,
	},
	OfflineDouble = {
		check = function(player)
			local cash = OfflineService:Waiting(player)
			if cash <= 0 then
				return nil, "NothingToClaim"
			end
			return { Cash = cash }
		end,
		apply = function(player, _, intent)
			if type(intent.Cash) ~= "number" then
				return false
			end
			OfflineService:Double(player, intent.Cash)
			return true
		end,
	},
	QuestSwap = {
		check = function(player, _, arg)
			local quest = QuestService:Swappable(player, arg)
			if not quest then
				return nil, "OfferOver"
			end
			return { Index = arg, Kind = quest.Kind }
		end,
		apply = function(player, _, intent)
			return QuestService:Swap(player, intent.Index, intent.Kind)
		end,
	},
	QuestChests = {
		check = function(player)
			if not QuestService:AllOpened(player) then
				return nil, "QuestsLeft"
			end
			return {}
		end,
		apply = function(player)
			return QuestService:Restart(player)
		end,
	},
}

----------------------------------------------------------------------------------------------------
-- Livraison

-- Offre un pass : au joueur s'il est là, sinon dans sa sauvegarde. Peut attendre Roblox.
local function deliverGift(player: Player, pass: string, intent: Intent): boolean
	local userId = tonumber(intent.UserId)
	if not userId or userId == player.UserId then
		return false
	end
	local target = Players:GetPlayerByUserId(userId)
	if target and DataService:IsLoaded(target) then
		if BonusService:Owns(target, pass) then
			return false
		end
		BonusService:GivePass(target, pass, true)
		DataService:Save(target)
		purchased:FireClient(target, { id = pass, from = player.DisplayName })
		return true
	end
	return DataService:SendMessage(userId, { Kind = "Pass", Pass = pass, From = player.DisplayName })
end

-- Livré ou non, et les œufs à faire éclore
local function deliver(player: Player, data: Data, product: Product, intent: Intent): (boolean, Eggs?)
	local moment = moments[product.Id]
	if product.Pass then
		BonusService:GivePass(player, product.Id)
		return true
	elseif product.Gift then
		return deliverGift(player, product.Gift, intent)
	elseif moment then
		return moment.apply(player, data, intent)
	elseif product.Give then
		return true, give(player, data, product.Give)
	end
	return false
end

-- Livre, ou garde en crédit, et le dit au client
local function settle(player: Player, data: Data, product: Product, intent: Intent)
	local done, eggs = deliver(player, data, product, intent)
	if not done then
		data.Credits[product.Id] = (data.Credits[product.Id] or 0) + 1
		DataService:Replicate(player, "Credits")
	end
	data.Intents[product.Id] = nil
	purchased:FireClient(player, { id = product.Id, credit = not done, intent = intent, eggs = eggs })
end

local function processReceipt(receipt: any): Enum.ProductPurchaseDecision
	local later = Enum.ProductPurchaseDecision.NotProcessedYet
	local product: Product? = nil
	for _, entry in Products.List do
		if not entry.Pass and entry.Asset > 0 and entry.Asset == receipt.ProductId then
			product = entry
		end
	end
	if not product then
		warn(`[MonetizationService] Produit inconnu : {receipt.ProductId}`)
		return later
	end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local data = if player then DataService:WaitForData(player) else nil
	if not player or not data then
		return later -- Roblox redonne le reçu à sa prochaine visite
	end

	local id = tostring(receipt.PurchaseId)
	if not table.find(data.Receipts, id) then
		if handling[id] then
			return later
		end
		handling[id] = true
		local ok, problem = pcall(settle, player, data, product, data.Intents[product.Id] or {})
		handling[id] = nil
		if not ok then
			warn(`[MonetizationService] {product.Id} pas livré : {problem}`)
			return later
		end
		table.insert(data.Receipts, id)
		while #data.Receipts > Products.ReceiptsKept do
			table.remove(data.Receipts, 1)
		end
	end
	local saved = DataService:WaitForSave(player, function(kept)
		return kept.Receipts ~= nil and table.find(kept.Receipts, id) ~= nil
	end)
	if saved then
		MonetizationService.Paid:Fire(player)
	end
	return if saved then Enum.ProductPurchaseDecision.PurchaseGranted else later
end

----------------------------------------------------------------------------------------------------
-- Demandes du client

local function salesFor(player: Player): string
	return if Products.Open then "Open" elseif Testers.allowed(player) then "Test" else "Closed"
end

-- À quoi servira cet achat, ou la raison du refus
local function contextOf(player: Player, data: Data, product: Product, arg: any): (Intent?, string?)
	if product.Pass then
		if BonusService:Owns(player, product.Id) then
			return nil, "PassOwned"
		end
		return {}
	elseif product.Gift then
		local target = if type(arg) == "number" then Players:GetPlayerByUserId(arg) else nil
		if not target or target == player or not DataService:IsLoaded(target) then
			return nil, "PlayerGone"
		end
		if BonusService:Owns(target, product.Gift) then
			return nil, "GiftOwned"
		end
		return { UserId = target.UserId, Name = target.DisplayName }
	end
	local moment = moments[product.Id]
	if moment then
		return moment.check(player, data, arg)
	end
	return {}
end

-- Réponses : `delivered` (déjà donné, rien à payer) ou `asset` (ouvrir la fenêtre de Roblox)
function MonetizationService:Request(player: Player, id: any, arg: any): Result
	local key = text(id)
	local product = if key then Products.ById[key] else nil
	if not product then
		return fail("BadRequest")
	end
	if product.Soon then
		return fail("ShopClosed")
	end
	local data = DataService:GetData(player)
	if not data then
		return fail("NotLoaded")
	end
	local intent, reason = contextOf(player, data, product, arg)
	if not intent then
		return fail(reason or "Failed")
	end

	-- Déjà payé, ou premier changement de quête du jour
	local credit = data.Credits[product.Id] or 0
	local free = product.Id == "QuestSwap" and QuestService:HasFreeSwap(player)
	if free or credit > 0 then
		if not free then
			data.Credits[product.Id] = if credit > 1 then credit - 1 else nil :: any
			DataService:Replicate(player, "Credits")
		end
		settle(player, data, product, intent)
		return { ok = true, delivered = true }
	end
	if product.Retired then
		return fail("OfferOver")
	end

	local sales = salesFor(player)
	if sales == "Closed" then
		return fail("ShopClosed")
	end
	if product.Odds and player:GetAttribute("PaidRandom") ~= true then
		return fail("RandomRestricted")
	end
	if sales == "Test" then
		settle(player, data, product, intent)
		return { ok = true, delivered = true }
	end
	if product.Asset <= 0 then
		return fail("ShopClosed")
	end
	data.Intents[product.Id] = intent
	return { ok = true, asset = product.Asset, pass = product.Pass == true }
end

-- Le pack de départ apparaît après les premières prises, si la vente est ouverte : son compte à rebours ne court
-- pas pour rien
local function offerStarter(player: Player)
	local data = DataService:GetData(player)
	local caught = Products.Moments.Starter.Caught
	if data and data.Starter.Since == 0 and data.Stats.Caught >= caught and salesFor(player) ~= "Closed" then
		data.Starter.Since = os.time()
		DataService:Replicate(player, "Starter")
	end
end

-- Achats au hasard : permis dans le pays de ce joueur ? Tant qu'on ne sait pas, ils sont refusés.
local function readPolicy(player: Player)
	while player.Parent do
		local ok, policy = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if ok then
			player:SetAttribute("PaidRandom", not policy.ArePaidRandomItemsRestricted)
			return
		end
		task.wait(POLICY_RETRY)
	end
end

-- Debug : refait voir le pack de départ, rend les tickets
function MonetizationService:Reset(player: Player)
	local data = DataService:GetData(player)
	if data then
		DataService:Set(player, "Starter", { Since = os.time(), Bought = false })
		DataService:Set(player, "Ticket", 0)
		DataService:Set(player, "TicketZones", {})
		DataService:Set(player, "Lure", { Id = "", Zone = "" })
		DataService:Set(player, "Credits", {})
	end
end

function MonetizationService:Init()
	purchased = Net.event("Purchased")
	DataService:OnMessage(function(player: Player, message: any): boolean
		if type(message) ~= "table" or message.Kind ~= "Pass" or not Products.ById[message.Pass] then
			return false
		end
		BonusService:GivePass(player, message.Pass, true)
		purchased:FireClient(player, { id = message.Pass, from = message.From })
		return true
	end)
end

function MonetizationService:Start()
	MarketplaceService.ProcessReceipt = processReceipt

	local function welcome(player: Player)
		player:SetAttribute("Sales", salesFor(player))
		readPolicy(player)
	end
	Players.PlayerAdded:Connect(welcome)
	for _, player in Players:GetPlayers() do
		task.spawn(welcome, player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		askedAt[player] = nil
	end)

	CaptureService.Captured:Connect(offerStarter)
	DataService.ProfileLoaded:Connect(offerStarter)

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, asset: number, bought: boolean)
		for _, product in Products.List do
			if bought and product.Pass and product.Asset == asset then
				purchased:FireClient(player, { id = product.Id })
			end
		end
	end)

	Net.func("RequestPurchase").OnServerInvoke = function(player: Player, id: any, arg: any)
		if os.clock() - (askedAt[player] or 0) < REQUEST_GAP then
			return fail("Busy")
		end
		askedAt[player] = os.clock()
		return MonetizationService:Request(player, id, arg)
	end
end

return MonetizationService
