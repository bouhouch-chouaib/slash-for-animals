--!strict
-- Popups « NOUVELLE LAME DISPONIBLE ! » / « NOUVEAU MANNEQUIN DISPONIBLE ! » (doc 04 §2) : dès
-- que l'argent du joueur permet un achat qu'il ne pouvait pas faire. Une seule fois par objet et
-- par session. Elle est en haut au milieu de l'écran : elle attend la fin des séquences, du fondu, du toast de
-- capture et des menus ouverts, et se ferme si l'un d'eux commence.
-- Même popup quand un biome complet (ou le Père Noël) donne sa traînée : « NOUVELLE TRAÎNÉE ! », à équiper d'un clic.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Blades = require(ReplicatedStorage.Config.Blades)
local Dummies = require(ReplicatedStorage.Config.Dummies)
local Theme = require(ReplicatedStorage.Config.Theme)
local Trails = require(ReplicatedStorage.Config.Trails)
local ShopMath = require(ReplicatedStorage.Shared.ShopMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local CatchController = require(script.Parent.Parent.CatchController)
local DataController = require(script.Parent.Parent.DataController)
local Actions = require(script.Parent.Actions)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))
local Format = require(UI:WaitForChild("Format"))
local Icons = require(UI:WaitForChild("Icons"))
local Preview = require(UI:WaitForChild("Preview"))
local ScreenFade = require(UI:WaitForChild("ScreenFade"))

type Offer = { Kind: string, Id: string, Price: number }

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui
local RETRY_SECONDS = 0.5 -- attente tant qu'une séquence occupe l'écran

local Unlocks = {}

local announced: { [string]: boolean } = {}
local queue: { Offer } = {}
local primed = false -- au chargement, ce qui est déjà abordable n'est pas annoncé
local showing = false

local function offers(): { Offer }
	local cash = tonumber(DataController:Get("Cash")) or 0
	local found: { Offer } = {}
	for _, blade in ShopMath.affordableBlades(Blades.List, DataController:Get("BladeOwned") or {}, cash) do
		table.insert(found, { Kind = "Blade", Id = blade.Id, Price = blade.Price })
	end
	local level = tonumber(DataController:Get("DummyLevel")) or 0
	local dummy = Dummies.ByLevel[level + 1]
	if dummy and cash >= dummy.Price then
		table.insert(found, { Kind = "Dummy", Id = dummy.Id, Price = dummy.Price })
	end
	local unlocked = DataController:Get("TrailsUnlocked") or {}
	for _, trail in Trails.List do
		if unlocked[trail.Zone] then
			table.insert(found, { Kind = "Trail", Id = trail.Zone, Price = 0 })
		end
	end
	for _, id in Trails.Seasonal do
		if unlocked[id] then
			table.insert(found, { Kind = "Trail", Id = id, Price = 0 })
		end
	end
	return found
end

-- Popup d'une traînée gagnée : son biome, son bonus, et le bouton pour l'équiper. Celle d'un event n'a pas de bonus
local function trailPopup(id: string, onClosed: () -> ()): () -> ()
	local trail = Trails.ByZone[id]
	local hint, price, color = Strings.get("Season.QuestDone"), Strings.get("Season.Exclusive"), Theme.Rarity.Exclusive
	if trail then
		local bonus = Strings.get("Index.Bonus", { n = math.floor(trail.Bonus * 100 + 0.5) })
		hint = Strings.get("Unlock.BiomeDone", { zone = Strings.get(`Zone.{id}`) })
		price = `{bonus} {Strings.get(`Stat.{trail.Stat}`)}`
		color = if trail.Stat == "Cash" then Theme.Colors.Cash else Theme.Colors.Range
	end
	return UIKit.UnlockPopup({
		Title = Strings.get("Unlock.Trail"),
		Hint = hint,
		Name = Strings.get(`Trail.{id}`),
		Price = price,
		PriceColor = color,
		BuyText = Strings.get("Index.Equip"),
		Icon = function(holder: Frame)
			Icons.trail(id, UDim2.fromScale(1, 1)).Parent = holder
		end,
		OnBuy = function()
			task.spawn(Actions.equipTrail, id, id, nil)
		end,
		OnClosed = onClosed,
	})
end

local function stillValid(offer: Offer): boolean
	for _, current in offers() do
		if current.Kind == offer.Kind and current.Id == offer.Id then
			return true
		end
	end
	return false
end

-- L'écran est-il pris par une séquence, un menu ou une annonce ? (aussi pour Offers)
function Unlocks.occupied(ui: any): boolean
	return ui:IsBusy()
		or ui:Current() ~= nil
		or ScreenFade.isShown()
		or CatchController:IsShowing()
		or playerGui:FindFirstChild("TutorialDone") ~= nil -- « TUTORIEL TERMINÉ ! »
		or playerGui:FindFirstChild("WeatherBanner") ~= nil -- le titre d'un événement météo, au même endroit
end

-- Un déblocage est affiché, ou attend son tour : il passe avant les offres
function Unlocks.waiting(): boolean
	return showing
end

local function showNext(ui: any)
	if showing then
		return
	end
	showing = true
	task.spawn(function()
		while #queue > 0 do
			while Unlocks.occupied(ui) or ui:IsReserved() or UIKit.popupOpen() do
				task.wait(RETRY_SECONDS)
			end
			local offer = table.remove(queue) :: Offer -- la plus chère d'abord
			if offer.Kind == "Trail" then
				local closed = false
				local close = trailPopup(offer.Id, function()
					closed = true
				end)
				while not closed do
					task.wait(RETRY_SECONDS)
					if Unlocks.occupied(ui) then
						close()
					end
				end
			elseif stillValid(offer) then
				local isBlade = offer.Kind == "Blade"
				local name = Strings.get(`{offer.Kind}.{offer.Id}`)
				local closed = false
				local close = UIKit.UnlockPopup({
					Title = Strings.get(if isBlade then "Unlock.Blade" else "Unlock.Dummy"),
					Hint = Strings.get("Unlock.CanBuy"),
					Name = name,
					Price = Format.money(offer.Price),
					BuyText = Strings.get("Prompt.Buy"),
					Icon = function(holder: Frame)
						if isBlade then
							Preview.blade(holder, offer.Id)
						else
							Preview.dummy(holder, offer.Id)
						end
					end,
					OnBuy = function()
						local toast =
							Strings.get(if isBlade then "BladeShop.Bought" else "Notify.DummyBought", { name = name })
						task.spawn(Actions.buy, offer.Kind, offer.Id, toast, nil)
					end,
					OnClosed = function()
						closed = true
					end,
				})
				while not closed do
					task.wait(RETRY_SECONDS)
					if Unlocks.occupied(ui) then
						close()
					end
				end
			end
		end
		showing = false
	end)
end

local function check(ui: any)
	if not DataController:IsLoaded() then
		return
	end
	for _, offer in offers() do
		local key = `{offer.Kind}:{offer.Id}`
		if not announced[key] then
			announced[key] = true
			if primed and not DataController:InTutorial() then
				table.insert(queue, offer)
			end
		end
	end
	primed = true
	if #queue > 0 then
		showNext(ui)
	end
end

function Unlocks.start(ui: any)
	DataController.Loaded:Connect(function()
		check(ui)
	end)
	DataController.Changed:Connect(function(key: string)
		if key == "Cash" or key == "BladeOwned" or key == "DummyLevel" or key == "TrailsUnlocked" then
			check(ui)
		end
	end)
	check(ui)
end

return Unlocks
