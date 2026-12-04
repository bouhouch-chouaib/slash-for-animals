--!strict
-- Demandes au serveur depuis les menus, avec leur retour : son + toast, tremblement en cas de refus.
-- Le client ne décide de rien : il demande, puis affiche la réponse.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Config.Theme)
local Net = require(ReplicatedStorage.Shared.Net)
local Strings = require(ReplicatedStorage.Shared.Strings)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

export type Result = { ok: boolean, reason: string?, [string]: any }

-- Texte du toast selon la raison du refus
local REASONS: { [string]: string } = {
	NotEnoughCash = "Notify.NotEnoughCash",
	PlotFull = "Animals.PlotFull",
}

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

-- Refus : son, toast rouge, et l'objet cliqué tremble
function Actions.refuse(reason: string?, object: GuiObject?)
	UIKit.playSound("error_buzz")
	if object then
		UIKit.shake(object)
	end
	UIKit.Toast(Strings.get(REASONS[reason or ""] or "Notify.Failed"), Theme.Colors.Close)
end

-- Achat (remote Purchase). `toast` : texte affiché si l'achat réussit.
function Actions.buy(kind: string, id: string, toast: string, object: GuiObject?): boolean
	local result = Actions.invoke("Purchase", { kind = kind, id = id })
	if result.ok then
		UIKit.playSound("purchase_success")
		UIKit.Toast(toast, Theme.Colors.Cash)
		return true
	end
	Actions.refuse(result.reason, object)
	return false
end

return Actions
