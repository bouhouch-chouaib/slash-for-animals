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

-- Durée en deux unités au plus : « 45s », « 2m », « 3h 20m », « 2d 4h »
function Format.duration(seconds: number): string
	local whole = math.floor(seconds)
	if whole < 60 then
		return Strings.get("Format.Seconds", { n = whole })
	end
	local units = { { "Format.Days", 86400 }, { "Format.Hours", 3600 }, { "Format.Minutes", 60 } }
	local parts = {}
	for _, unit in units do
		local count = whole // (unit[2] :: number)
		whole -= count * (unit[2] :: number)
		if count > 0 then
			table.insert(parts, Strings.get(unit[1] :: string, { n = count }))
		elseif #parts > 0 then
			break -- « 2d », pas « 2d 5m »
		end
		if #parts == 2 then
			break
		end
	end
	return table.concat(parts, " ")
end

return Format
