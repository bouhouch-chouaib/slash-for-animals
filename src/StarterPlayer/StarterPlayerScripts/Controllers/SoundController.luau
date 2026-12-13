--!strict
-- Banque de sons (Config/Sounds). Un son sans Id est muet.
-- Les autres contrôleurs appellent SoundController:Play("nom") ; UIKit passe par UIKit.playSound.

local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Sounds = require(ReplicatedStorage.Config.Sounds)
local DataController = require(script.Parent.DataController)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

local MAX_SECONDS = 15 -- au-delà, un son qui n'a jamais pu se charger est retiré

local SoundController = {}

local warned: { [string]: boolean } = {}

-- Joue un son par son nom ; `at` le place dans le monde (sinon son d'interface) ; `speed`
-- change sa hauteur (1 = normale)
function SoundController:Play(name: string, at: Instance?, speed: number?)
	local definition = Sounds.List[name]
	if not definition then
		if not warned[name] then
			warned[name] = true
			warn(`[SoundController] Son inconnu : {name}`)
		end
		return
	end
	if definition.Id == "" then
		return
	end
	local settings = DataController:Get("Settings")
	if settings and settings.Sfx == false then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = definition.Id
	sound.Volume = Sounds.Volumes[definition.Category] or 0.5
	sound.PlaybackSpeed = speed or 1
	sound.Parent = at or SoundService
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	Debris:AddItem(sound, MAX_SECONDS)
	sound:Play()
end

-- Charge tous les sons à l'arrivée du joueur, sinon le premier de chaque sorte part en retard
local function preload()
	local list: { Instance } = {}
	for _, definition in Sounds.List do
		if definition.Id ~= "" then
			local sound = Instance.new("Sound")
			sound.SoundId = definition.Id
			table.insert(list, sound)
		end
	end
	ContentProvider:PreloadAsync(list)
	for _, sound in list do
		sound:Destroy()
	end
end

function SoundController:Init()
	UIKit.playSound = function(name: string)
		SoundController:Play(name)
	end
end

function SoundController:Start()
	task.spawn(preload)
end

return SoundController
