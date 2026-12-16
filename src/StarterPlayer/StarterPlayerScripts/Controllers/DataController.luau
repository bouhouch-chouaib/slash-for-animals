--!strict
-- Copie locale des données du joueur, tenue à jour par le Remote DataChanged.
-- Lecture seule côté client : toute modification passe par une demande au serveur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local Net = require(ReplicatedStorage.Shared.Net)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Types = require(ReplicatedStorage.Shared.Types)

local DataController = {}

DataController.Loaded = Signal.new() -- (data)
DataController.Changed = Signal.new() -- (key, value)

local data: Types.PlayerData? = nil

function DataController:Init() end

function DataController:Start()
	Net.event("DataChanged").OnClientEvent:Connect(function(key: string, value: any)
		if data then
			(data :: any)[key] = value
		end
		DataController.Changed:Fire(key, value)
	end)

	data = Net.func("GetPlayerData"):InvokeServer()
	if data then
		DataController.Loaded:Fire(data)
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

return DataController
