--!strict
-- Offres au bon moment (doc 05 §9, Config/Products.Moments), dans la même popup que les déblocages, en haut au milieu :
--   pack de départ, après les premières prises ; appât, quand il manque une ou deux espèces à un biome ; rappel,
--   quand un animal rare de la météo vient de partir.
-- Une seule à la fois, jamais pendant une séquence ni un menu. Fermée par le joueur, ou passée : elle ne revient
-- pas de la session.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Animals = require(ReplicatedStorage.Config.Animals)
local Products = require(ReplicatedStorage.Config.Products)
local Zones = require(ReplicatedStorage.Config.Zones)
local LaneMath = require(ReplicatedStorage.Shared.LaneMath)
local OfferMath = require(ReplicatedStorage.Shared.OfferMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.Parent.DataController)
local PurchaseController = require(script.Parent.Parent.PurchaseController)
local OddsPanel = require(script.Parent.OddsPanel)
local Unlocks = require(script.Parent.Unlocks)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Icons = require(UI:WaitForChild("Icons"))
local Preview = require(UI:WaitForChild("Preview"))
local UIKit = require(UI:WaitForChild("UIKit"))

type Offer = {
	Key: string, -- une seule fois par session
	Id: string, -- Config/Products
	Arg: any?,
	Title: string,
	Hint: string,
	Name: string,
	Animal: string?, -- sinon l'icône du produit
}

local STEP = 0.5
-- Écrans qui ont leur propre offre, ou demandent l'attention du joueur : pas de popup par-dessus
local BUSY_SCREENS = { "Launch", "Training", "Placing" }

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui

local Offers = {}

local seen: { [string]: boolean } = {}
local caughtAtStart: number? = nil -- les appâts attendent une prise de cette session

local function starter(): Offer?
	local data = DataController:Get("Starter")
	if OfferMath.starterLeft(data, os.time(), Products.Moments.Starter.Seconds) <= 0 then
		return nil
	end
	return {
		Key = "Starter",
		Id = "Starter",
		Title = Strings.get("Offer.Starter"),
		Hint = Strings.get("Offer.StarterHint"),
		Name = Strings.get("Offer.StarterName"),
	}
end

local function recall(): Offer?
	local id = Workspace:GetAttribute("WeatherLost")
	local at = tonumber(Workspace:GetAttribute("WeatherLostAt")) or 0
	local left = at + Products.Moments.Recall.Seconds - Workspace:GetServerTimeNow()
	if type(id) ~= "string" or not Animals.ById[id] or left < Products.Moments.Popup.Seconds then
		return nil
	end
	return {
		Key = `Recall:{id}`,
		Id = "Recall",
		Title = Strings.get("Offer.Recall"),
		Hint = Strings.get("Offer.RecallHint"),
		Name = Strings.get(`Animal.{id}`),
		Animal = id,
	}
end

-- Biome le plus loin où il ne manque presque rien : l'espèce la moins rare qui manque
local function lure(): Offer?
	local set = DataController:Get("Lure")
	local stats = DataController:Get("Stats")
	local caught = if type(stats) == "table" then tonumber(stats.Caught) or 0 else 0
	if (type(set) == "table" and set.Id ~= "") or caught <= (caughtAtStart or math.huge) then
		return nil
	end
	local range = tonumber(DataController:Get("Range")) or 0
	local index = DataController:Get("Index") or {}
	local cfg = Products.Moments.Lure
	for at = LaneMath.unlockedIndex(range, Zones.List, Zones.lastPlayableIndex()), 1, -1 do
		local zone = Zones.List[at]
		local animals = Animals.forZone(zone.Id)
		local animal = OfferMath.missing(animals, index)[1]
		local id = if animal then OfferMath.lure(animal.Id, animals, index, cfg) else nil
		if animal and id and not seen[`Lure:{zone.Id}`] then
			return {
				Key = `Lure:{zone.Id}`,
				Id = id,
				Arg = { Id = animal.Id, Zone = zone.Id },
				Title = Strings.get("Offer.Lure"),
				Hint = Strings.get("Offer.LureHint", { zone = Strings.get(`Zone.{zone.Id}`) }),
				Name = Strings.get(`Animal.{animal.Id}`),
				Animal = animal.Id,
			}
		end
	end
	return nil
end

-- (aussi pour DailyController)
function Offers.taken(ui: any): boolean
	for _, name in BUSY_SCREENS do
		local gui = playerGui:FindFirstChild(name)
		if gui and gui:IsA("ScreenGui") and gui.Enabled then
			return true
		end
	end
	return Unlocks.occupied(ui)
end

-- Dans l'ordre d'urgence : le rappel ne dure pas
local SOURCES = { recall, starter, lure }

local function pick(): Offer?
	for _, source in SOURCES do
		local offer = source()
		if offer and not seen[offer.Key] and PurchaseController:CanOffer(offer.Id) then
			return offer
		end
	end
	return nil
end

local function show(ui: any, offer: Offer)
	local closed, interrupted = false, false
	local tag, icon = PurchaseController:Tag(offer.Id)
	local close = UIKit.UnlockPopup({
		Title = offer.Title,
		Hint = offer.Hint,
		Name = offer.Name,
		Price = "",
		BuyText = tag,
		BuyIcon = icon,
		Seconds = Products.Moments.Popup.Seconds,
		Icon = function(holder: Frame)
			if offer.Animal then
				Preview.animalThumb(holder, offer.Animal, nil, 92)
			else
				local image = Icons.build(PurchaseController:Icon(offer.Id), 84)
				image.AnchorPoint = Vector2.new(0.5, 0.5)
				image.Position = UDim2.fromScale(0.5, 0.5)
				image.Parent = holder
			end
		end,
		OddsText = if Products.ById[offer.Id].Odds then Strings.get("Odds.Button") else nil,
		OnOdds = function()
			OddsPanel.show(offer.Id)
		end,
		OnBuy = function()
			task.spawn(function()
				PurchaseController:Buy(offer.Id, offer.Arg)
			end)
		end,
		OnClosed = function()
			closed = true
		end,
	})
	while not closed do
		task.wait(STEP)
		if closed then
			break
		end
		if Offers.taken(ui) then
			interrupted = true -- elle reviendra
			close()
		elseif offer.Id == "Recall" and Workspace:GetAttribute("WeatherLost") ~= offer.Animal then
			close() -- l'événement est fini, il ne peut plus revenir
		end
	end
	if not interrupted then
		seen[offer.Key] = true
	end
end

function Offers.start(ui: any)
	local function remember()
		local stats = DataController:Get("Stats")
		caughtAtStart = if type(stats) == "table" then tonumber(stats.Caught) or 0 else 0
	end
	DataController.Loaded:Connect(remember)
	if DataController:IsLoaded() then
		remember()
	end
	task.spawn(function()
		local calm = 0
		while true do
			task.wait(STEP)
			local held = Unlocks.waiting() or ui:IsReserved() or UIKit.popupOpen()
			if not DataController:IsLoaded() or held or Offers.taken(ui) then
				calm = 0
				continue
			end
			calm += STEP
			if calm >= Products.Moments.Popup.Calm then
				local offer = pick()
				if offer then
					calm = 0
					show(ui, offer)
				end
			end
		end
	end)
end

return Offers
