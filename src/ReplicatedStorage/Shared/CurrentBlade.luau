--!strict
-- Lame que le joueur a en main : attribut « Blade », publié par le serveur (BladeService). C'est sa
-- lame équipée, ou une lame prêtée pour l'essai (testeurs), qui n'est jamais dans la sauvegarde.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Blades = require(ReplicatedStorage.Config.Blades)

local CurrentBlade = {}

function CurrentBlade.get(player: Player): Blades.Blade
	return Blades.ById[tostring(player:GetAttribute("Blade"))] or Blades.ById[Blades.StartBlade]
end

return CurrentBlade
