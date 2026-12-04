--!strict
-- Nombres affichés dans l'UI, dans la langue du joueur : « 1.23K », « $1.23K », « $115/s ».

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Strings = require(ReplicatedStorage.Shared.Strings)

local Format = {}

function Format.number(value: number): string
	return NumberFormat.abbreviate(value, Strings.get("Format.DecimalSep"))
end

function Format.money(value: number): string
	return Strings.get("Format.Money", { n = Format.number(value) })
end

function Format.perSecond(value: number): string
	return Strings.get("Format.PerSecond", { n = Format.number(value) })
end

return Format
