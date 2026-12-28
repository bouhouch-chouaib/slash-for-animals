--!strict
-- Débutant (demande de Chouaib, 26 déc.) : du début du tutoriel à la Jungle, un joueur n'avance que par la boucle du
-- jeu : s'entraîner, lancer, poser, acheter. Cadeaux, quêtes, offres et baies attendent (Config/Tutorial.Beginner). Même réponse pour le serveur et le client.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local Zones = require(ReplicatedStorage.Config.Zones)
local TutorialMath = require(ReplicatedStorage.Shared.TutorialMath)
local Types = require(ReplicatedStorage.Shared.Types)

local UNTIL = Zones.ById[Tutorial.Beginner.Until].RangeRequired

local Beginner = {}

function Beginner.is(data: Types.PlayerData): boolean
	return TutorialMath.isBeginner({
		Learning = data.TutorialStep < Tutorial.Steps.Done,
		Range = data.Range,
		Gifted = data.Daily.Streak >= 2, -- la fin du tutoriel allume la flamme à 1
	}, UNTIL)
end

return Beginner
