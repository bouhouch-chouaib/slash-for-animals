--!strict
-- Qui a droit aux outils de test : tout le monde dans Studio, et le créateur du jeu en ligne.
-- Sert aux commandes de chat (DebugService) et à l'essai des lames (BladeService, Blade Shop). Le client
-- s'en sert seulement pour l'affichage : le serveur refait toujours la vérification.

local RunService = game:GetService("RunService")

local Testers = {}

function Testers.allowed(player: Player): boolean
	if RunService:IsStudio() then
		return true
	end
	return game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId
end

return Testers
