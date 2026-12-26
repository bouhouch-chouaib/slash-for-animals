--!strict
-- Demandes au serveur depuis les menus et le panneau du mannequin, avec leur retour : son + message,
-- tremblement en cas de refus.
-- Le client ne décide de rien : il demande, puis affiche la réponse.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Blades = require(ReplicatedStorage.Config.Blades)
local Dummies = require(ReplicatedStorage.Config.Dummies)
local PlotConfig = require(ReplicatedStorage.Config.Plot)
local Net = require(ReplicatedStorage.Shared.Net)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.Parent.DataController)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Format = require(UI:WaitForChild("Format"))
local UIKit = require(UI:WaitForChild("UIKit"))

export type Result = { ok: boolean, reason: string?, [string]: any }

-- Message selon la raison du refus : texte et icône
local REASONS: { [string]: { Key: string, Icon: string? } } = {
	NotEnoughCash = { Key = "Notify.NotEnoughCash", Icon = "Cash" },
	PlotFull = { Key = "Animals.PlotFull", Icon = "Animals" },
	TooFar = { Key = "Place.Far", Icon = "Animals" },
	QuestsLeft = { Key = "Quests.Refuse.Left", Icon = "ChestWood" },
	ChestEmpty = { Key = "Quests.Refuse.Empty", Icon = "OpenWood" },
	ChestFar = { Key = "Quests.Refuse.Far", Icon = "ChestWood" },
	SeasonLeft = { Key = "Season.Refuse", Icon = "WeatherSleigh" },
	NotEnoughCandy = { Key = "Candy.Refuse.Left", Icon = "Candy" },
	AlreadyCandy = { Key = "Candy.Refuse.Already", Icon = "Candy" },
	MachineFar = { Key = "Candy.Refuse.Far", Icon = "Candy" },
	MachineFrozen = { Key = "Candy.Refuse.Frozen", Icon = "Candy" },
	StepsLeft = { Key = "FreeChest.Refuse.Steps", Icon = "ChestFree" },
	EggNotReady = { Key = "BaseEgg.Refuse", Icon = "Egg" },
	DailyTaken = { Key = "Daily.Refuse.Taken", Icon = "Daily" },
	ReminderOver = { Key = "Reminder.Refuse.Over" },
	ReminderFar = { Key = "Reminder.Refuse.Far" },
	TooFast = { Key = "FreeChest.Refuse.Fast" },
	PassOwned = { Key = "Buy.Refuse.PassOwned" },
	GiftOwned = { Key = "Buy.Refuse.GiftOwned" },
	PlayerGone = { Key = "Buy.Refuse.PlayerGone" },
	OfferOver = { Key = "Buy.Refuse.OfferOver" },
	LureSet = { Key = "Buy.Refuse.LureSet", Icon = "Animals" },
	TicketSet = { Key = "Buy.Refuse.TicketSet", Icon = "Range" },
	RandomRestricted = { Key = "Buy.Refuse.Random", Icon = "Dice" },
	Tutorial = { Key = "Notify.Tutorial" },
	Beginner = { Key = "Notify.Beginner", Icon = "Range" },
	Failed = { Key = "Notify.Failed" },
}

-- Ce qui s'achète : icône du message de réussite
local BOUGHT_ICONS: { [string]: string } = { Blade = "BladeShop", Dummy = "Range", Base = "Animals" }

local Actions = {}

-- Appelle une RemoteFunction ; une erreur réseau devient un refus
function Actions.invoke(name: string, ...: any): Result
	local ok, result = pcall(function(...: any)
		return Net.func(name):InvokeServer(...)
	end, ...)
	if ok and type(result) == "table" then
		return result
	end
	return { ok = false, reason = "Failed" }
end

-- Refus : son, message rouge, et l'objet cliqué tremble. `price` : prix de l'achat refusé, pour dire
-- combien il manque.
function Actions.refuse(reason: string?, object: GuiObject?, price: number?)
	UIKit.playSound("error_buzz")
	if object then
		UIKit.shake(object)
	end
	local look = REASONS[reason or ""] or REASONS.Failed
	local detail: string? = nil
	if reason == "NotEnoughCash" and price then
		local missing = price - (tonumber(DataController:Get("Cash")) or 0)
		if missing > 0 then
			detail = Strings.get("Notify.MissingCash", { price = Format.money(missing) })
		end
	end
	UIKit.Toast(Strings.get(look.Key), "error", { Icon = look.Icon, Detail = detail })
end

local function priceOf(kind: string, id: string): number?
	if kind == "Base" then
		for _, level in PlotConfig.Levels do
			if level.Id == id then
				return level.Price
			end
		end
		return nil
	end
	local item = if kind == "Blade" then Blades.ById[id] else Dummies.ById[id]
	return if item then item.Price else nil
end

-- Achat (remote Purchase). `toast` : texte affiché si l'achat réussit.
function Actions.buy(kind: string, id: string, toast: string, object: GuiObject?): boolean
	local result = Actions.invoke("Purchase", { kind = kind, id = id })
	if result.ok then
		UIKit.playSound("purchase_success")
		UIKit.Toast(toast, "success", { Icon = BOUGHT_ICONS[kind] })
		return true
	end
	Actions.refuse(result.reason, object, priceOf(kind, id))
	return false
end

-- Équipe une traînée gagnée (`id`), ou l'enlève (""). `shown` : traînée nommée dans le message.
function Actions.equipTrail(id: string, shown: string, object: GuiObject?): boolean
	local result = Actions.invoke("EquipTrail", id)
	if not result.ok then
		Actions.refuse(result.reason, object)
		return false
	end
	local name = Strings.get(`Trail.{shown}`)
	if id ~= "" then
		UIKit.playSound("purchase_success")
		UIKit.Toast(Strings.get("Index.TrailOn", { name = name }), "success", { Icon = "Index" })
	else
		UIKit.Toast(Strings.get("Index.TrailOff", { name = name }), "info", { Icon = "Index" })
	end
	return true
end

return Actions
