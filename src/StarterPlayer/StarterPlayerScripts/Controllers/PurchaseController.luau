--!strict
-- Achats Robux côté joueur (doc 05 §9) : prix, boutons d'achat, fenêtre de Roblox, et le retour quand c'est livré.
-- Le serveur décide de tout (MonetizationService) ; ici on demande, puis on ouvre la fenêtre de Roblox, ce qui donne
-- au joueur le prix de son pays.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Products = require(ReplicatedStorage.Config.Products)
local Net = require(ReplicatedStorage.Shared.Net)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.DataController)
local Actions = require(script.Parent.UIController.Actions)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))

local PurchaseController = {}

PurchaseController.Delivered = Signal.new() -- (id) : un achat vient d'être donné
PurchaseController.Hatched = Signal.new() -- (id, œufs) : des œufs à faire éclore (ChestController)

local localPlayer = Players.LocalPlayer
local prices: { [string]: number } = {} -- prix vu par ce joueur
local priced = Signal.new() -- (id)
local busy = false

-- Icône du message et du bouton de chaque achat
local ICONS: { [string]: string } = {
	BladeEgg1 = "Egg",
	BladeEgg3 = "Egg",
	BladeEgg10 = "Egg",
	RainbowEgg1 = "Egg",
	RainbowEgg3 = "Egg",
	DiamondEgg1 = "Egg",
	DiamondEgg3 = "Egg",
	PassCash = "GoldCash",
	PassRange = "GoldRange",
	LuckySlash1 = "Clover",
	LuckySlash3 = "Clover",
	LuckySlash10 = "Clover",
	CashS = "Cash",
	CashM = "Cash",
	CashL = "Cash",
	CashXL = "GoldCash",
	RangeS = "Range",
	RangeM = "Range",
	RangeL = "GoldRange",
	DiceGold = "GoldDice",
	DiceRainbow = "Dice",
	BerryGold1 = "BerryGold",
	BerryGold3 = "BerryGold",
	BerryRainbow1 = "BerryRainbow",
	BerryRainbow3 = "BerryRainbow",
	BerryDiamond1 = "BerryDiamond",
	BerryDiamond3 = "BerryDiamond",
	BerryMassive1 = "BerryMassive",
	BerryMassive3 = "BerryMassive",
	GiftCash = "GoldCash",
	GiftRange = "GoldRange",
	Starter = "ChestFree",
	MutationUp = "GaugeStar",
	Twin = "Animals",
	Ticket = "Range",
	Lure = "Animals",
	LureLast = "Animals",
	Recall = "Animals",
	RangeBoost = "GoldRange",
	OfflineDouble = "GoldCash",
	QuestSwap = "Kitsu",
	QuestChests = "ChestDragon",
}

function PurchaseController:Icon(id: string): string
	return ICONS[id] or "Robux"
end

function PurchaseController:Owns(pass: string): boolean
	return localPlayer:GetAttribute(pass) == true
end

function PurchaseController:Credits(id: string): number
	local credits = DataController:Get("Credits")
	return if type(credits) == "table" then tonumber(credits[id]) or 0 else 0
end

-- Peut-on proposer cet achat à ce joueur, sur l'écran ? La boutique, elle, montre tout.
function PurchaseController:CanOffer(id: string): boolean
	local product = Products.ById[id]
	if product.Soon or DataController:InTutorial() then
		return false
	end
	if PurchaseController:Credits(id) > 0 then
		return true
	end
	if DataController:IsBeginner() then
		return false -- d'abord la boucle du jeu
	end
	if product.Retired then
		return false
	end
	local sales = localPlayer:GetAttribute("Sales")
	if sales ~= "Open" and sales ~= "Test" then
		return false
	end
	if product.Odds and localPlayer:GetAttribute("PaidRandom") ~= true then
		return false
	end
	return sales == "Test" or product.Asset > 0
end

-- Son prix en Robux : celui de Roblox dès qu'il est connu
function PurchaseController:Price(id: string): number
	return prices[id] or Products.ById[id].Robux
end

-- Texte et icône d'un bouton d'achat : son prix, « FREE » s'il est déjà payé, « SOON » s'il n'est pas en vente
function PurchaseController:Tag(id: string): (string, string?)
	if Products.ById[id].Soon then
		return Strings.get("Buy.Soon"), nil
	end
	if PurchaseController:Credits(id) > 0 then
		return Strings.get("Buy.Free"), nil
	end
	return tostring(PurchaseController:Price(id)), "Robux"
end

local function askPrice(id: string)
	local product = Products.ById[id]
	if prices[id] or product.Asset <= 0 or product.Retired then
		return
	end
	task.spawn(function()
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfoAsync(
				product.Asset,
				if product.Pass then Enum.InfoType.GamePass else Enum.InfoType.Product
			)
		end)
		if ok and type(info) == "table" and type(info.PriceInRobux) == "number" then
			prices[id] = info.PriceInRobux
			priced:Fire(id)
		end
	end)
end

-- Demande l'achat. `arg` : à quoi il sert (animal, joueur, quête…). Rend vrai s'il est déjà livré.
function PurchaseController:Buy(id: string, arg: any?, object: GuiObject?): boolean
	if busy then
		return false
	end
	busy = true
	local result = Actions.invoke("RequestPurchase", id, arg)
	busy = false
	if not result.ok then
		if result.reason == "ShopClosed" then
			UIKit.Toast(Strings.get("Shop.Soon"), "info")
		else
			Actions.refuse(result.reason, object)
		end
		return false
	end
	if result.delivered then
		return true
	end
	local ok, problem = pcall(function()
		if result.pass then
			MarketplaceService:PromptGamePassPurchase(localPlayer, result.asset)
		else
			MarketplaceService:PromptProductPurchase(localPlayer, result.asset)
		end
	end)
	if not ok then
		warn(`[PurchaseController] {id} : {problem}`)
		Actions.refuse("Failed", object)
	end
	return false
end

-- Bouton d'achat : prix à jour, « FREE » si c'est déjà payé. `title` : texte devant le prix. `arg` : lu à l'appui.
function PurchaseController:Button(
	id: string,
	width: number,
	height: number,
	title: string?,
	arg: (() -> any)?
): UIKit.Button
	local button = UIKit.Button(if title then "primary" else "buy", "", width, height, "Robux")
	if title then
		-- Devant l'icône et le prix, dans la même rangée centrée
		local lead = UIKit.chunkyLabel({
			Name = "Lead",
			Text = title,
			TextSize = button.Label.TextSize,
			Size = UDim2.fromScale(0, 1),
			Parent = button.Label.Parent :: Instance,
		})
		lead.AutomaticSize = Enum.AutomaticSize.X
		lead.LayoutOrder = 0
	end
	local function refresh()
		local text, icon = PurchaseController:Tag(id)
		button:SetText(text)
		button:SetIcon(icon)
	end
	local connections = {
		priced:Connect(function(changed: string)
			if changed == id then
				refresh()
			end
		end),
		DataController.Changed:Connect(function(key: string)
			if key == "Credits" then
				refresh()
			end
		end),
	}
	button.Root.Destroying:Connect(function()
		for _, connection in connections do
			connection:Disconnect()
		end
	end)
	button.Face.Activated:Connect(function()
		PurchaseController:Buy(id, if arg then arg() else nil, button.Root)
	end)
	refresh()
	askPrice(id)
	return button
end

-- Ce qu'on dit au joueur quand c'est livré
local function thank(message: any)
	local id = message.id
	local name = Strings.get(`Product.{id}`)
	local intent = if type(message.intent) == "table" then message.intent else {}
	local icon = PurchaseController:Icon(id)
	if message.from then
		UIKit.Toast(
			Strings.get("Bought.Received", { player = message.from, name = name }),
			"success",
			{ Icon = icon, Detail = Strings.get("Shop.Forever") }
		)
	elseif message.credit then
		UIKit.Toast(
			Strings.get("Bought.Credit", { name = name }),
			"info",
			{ Icon = icon, Detail = Strings.get("Bought.CreditText") }
		)
	elseif Products.ById[id].Gift then
		UIKit.Toast(Strings.get("Bought.Gift", { player = intent.Name or "?" }), "success", { Icon = icon })
	elseif id == "Lure" or id == "LureLast" then
		UIKit.Toast(
			Strings.get("Bought.Lure", { name = Strings.get(`Animal.{intent.Id}`) }),
			"success",
			{ Icon = icon }
		)
	elseif id == "Ticket" then
		UIKit.Toast(
			Strings.get("Bought.Ticket", { zone = Strings.get(`Zone.{intent.Zone}`) }),
			"success",
			{ Icon = icon }
		)
	else
		UIKit.Toast(Strings.get("Bought.Done", { name = name }), "success", { Icon = icon })
	end
end

function PurchaseController:Init() end

function PurchaseController:Start()
	Net.event("Purchased").OnClientEvent:Connect(function(message: any)
		if type(message) ~= "table" or not Products.ById[message.id] then
			return
		end
		UIKit.playSound("purchase_success")
		if type(message.eggs) == "table" and #message.eggs > 0 then
			PurchaseController.Hatched:Fire(message.id, message.eggs) -- l'éclosion sert de merci
		else
			thank(message)
		end
		if not message.credit and not message.from then
			PurchaseController.Delivered:Fire(message.id)
		end
	end)
end

return PurchaseController
