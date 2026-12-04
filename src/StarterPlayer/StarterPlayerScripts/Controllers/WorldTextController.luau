--!strict
-- Textes du décor (panneaux, arches) dans la langue du joueur : chaque TextLabel tagué
-- porte un attribut TextKey, remplacé par Strings.get(TextKey). Le texte anglais reste dans la place.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Strings = require(ReplicatedStorage.Shared.Strings)
local World = require(ReplicatedStorage.Config.World)

local WorldTextController = {}

local function localize(instance: Instance)
	local key = instance:GetAttribute("TextKey")
	if type(key) == "string" and (instance:IsA("TextLabel") or instance:IsA("TextButton")) then
		instance.Text = Strings.get(key)
	end
end

function WorldTextController:Start()
	local tag = World.Tags.LocalizedText
	CollectionService:GetInstanceAddedSignal(tag):Connect(localize)
	for _, instance in CollectionService:GetTagged(tag) do
		localize(instance)
	end
end

return WorldTextController
