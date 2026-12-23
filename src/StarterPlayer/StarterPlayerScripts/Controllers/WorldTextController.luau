--!strict
-- Textes du décor (panneaux, arches) dans la langue du joueur : chaque TextLabel tagué
-- porte un attribut TextKey, remplacé par Strings.get(TextKey). Le texte anglais reste dans la place.
-- Pendant un event de saison, certains textes changent (Strings.setVariant) : ils sont réécrits au début et à la fin.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Strings = require(ReplicatedStorage.Shared.Strings)
local World = require(ReplicatedStorage.Config.World)

local WorldTextController = {}

local function localize(instance: Instance)
	local key = instance:GetAttribute("TextKey")
	if type(key) == "string" and (instance:IsA("TextLabel") or instance:IsA("TextButton")) then
		instance.Text = Strings.get(key)
	end
end

local function vary()
	Strings.setVariant(Workspace:GetAttribute("Season") or "")
end

function WorldTextController:Init()
	vary()
end

function WorldTextController:Start()
	local tag = World.Tags.LocalizedText
	Workspace:GetAttributeChangedSignal("Season"):Connect(function()
		vary()
		for _, instance in CollectionService:GetTagged(tag) do
			localize(instance)
		end
	end)
	CollectionService:GetInstanceAddedSignal(tag):Connect(localize)
	for _, instance in CollectionService:GetTagged(tag) do
		localize(instance)
	end
end

return WorldTextController
