--!strict
-- Lame que le joueur a en main : attribut « Blade », publié par le serveur (BladeService). C'est sa
-- lame équipée, ou une lame prêtée pour l'essai (testeurs), qui n'est jamais dans la sauvegarde.
-- Une lame d'event (Follows) prend la force de sa meilleure lame à lui, attribut « BladeBase », avec un dé de mieux.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Blades = require(ReplicatedStorage.Config.Blades)

local CurrentBlade = {}

local made: { [string]: Blades.Blade } = {} -- une copie par lame suivie

-- `blade`, à la force de `baseId`
function CurrentBlade.follow(blade: Blades.Blade, baseId: string): Blades.Blade
	local base = Blades.ById[baseId] or Blades.ById[Blades.StartBlade]
	if not blade.Follows or base.Follows then
		return blade
	end
	local key = `{blade.Id}/{base.Id}`
	local copy = made[key]
	if not copy then
		copy = table.clone(blade)
		copy.Order = base.Order
		copy.Dice = Blades.better(base.Dice)
		made[key] = copy
	end
	return copy
end

function CurrentBlade.get(player: Player): Blades.Blade
	local blade = Blades.ById[tostring(player:GetAttribute("Blade"))] or Blades.ById[Blades.StartBlade]
	return CurrentBlade.follow(blade, tostring(player:GetAttribute("BladeBase")))
end

return CurrentBlade
