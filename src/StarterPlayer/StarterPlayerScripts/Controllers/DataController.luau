--!strict
-- Copie locale des données du joueur, tenue à jour par le Remote DataChanged.
-- Lecture seule côté client : toute modification passe par une demande au serveur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local NewYear = require(ReplicatedStorage.Config.NewYear)
local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local Beginner = require(ReplicatedStorage.Shared.Beginner)
local Net = require(ReplicatedStorage.Shared.Net)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Types = require(ReplicatedStorage.Shared.Types)

local DataController = {}

DataController.Loaded = Signal.new() -- (data)
DataController.Changed = Signal.new() -- (key, value)

local data: Types.PlayerData? = nil

function DataController:Init() end

function DataController:Start()
	-- Changements reçus avant la copie complète : gardés, le dernier de chaque clé est toujours le plus récent
	local early: { [string]: any } = {}
	Net.event("DataChanged").OnClientEvent:Connect(function(key: string, value: any)
		if data then
			(data :: any)[key] = value
		else
			early[key] = value
		end
		DataController.Changed:Fire(key, value)
	end)

	local loaded = Net.func("GetPlayerData"):InvokeServer()
	if loaded then
		for key, value in early do
			loaded[key] = value
		end
		data = loaded
		DataController.Loaded:Fire(loaded)
	end
end

function DataController:IsLoaded(): boolean
	return data ~= nil
end

function DataController:Get(key: string): any
	return if data then (data :: any)[key] else nil
end

-- Étape du tutoriel (Config/Tutorial.Steps) ; nil tant que la sauvegarde n'est pas arrivée
function DataController:TutorialStep(): number?
	return if data then data.TutorialStep else nil
end

-- Tutoriel en cours : tout ce qui n'est pas lui se tait (annonces, offres, menus). Vrai aussi avant le chargement.
function DataController:InTutorial(): boolean
	return data == nil or data.TutorialStep < Tutorial.Steps.Done
end

-- Tutoriel, ou premier biome : seule la boucle du jeu se montre (Shared/Beginner). Vrai aussi avant le chargement.
function DataController:IsBeginner(): boolean
	return data == nil or Beginner.is(data)
end

-- Kitsu donne ses quêtes : après le premier biome. Celles du Nouvel An dès la fin du tutoriel, comme le boss : l'event ne
-- dure que deux jours
function DataController:SeesQuests(): boolean
	if Workspace:GetAttribute("Season") == NewYear.Season then
		return not DataController:InTutorial()
	end
	return not DataController:IsBeginner()
end

return DataController
