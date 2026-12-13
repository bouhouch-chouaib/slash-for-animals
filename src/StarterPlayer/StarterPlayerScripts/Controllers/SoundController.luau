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
local turns: { [string]: number } = {} -- sons à plusieurs versions : nombre de fois joués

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
	local id = definition.Id
	if definition.Others then
		local turn = (turns[name] or 0) % (#definition.Others + 1)
		turns[name] = turn + 1
		if turn > 0 then
			id = definition.Others[turn]
		end
	end
	local vary = definition.Vary or 0
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = id
	sound.Volume = definition.Volume or Sounds.Volumes[definition.Category] or 0.5
	sound.PlaybackSpeed = (speed or 1) * (1 + (math.random() * 2 - 1) * vary)
	sound.RollOffMinDistance = Sounds.FullVolumeDistance
	sound.Parent = at or SoundService
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	Debris:AddItem(sound, MAX_SECONDS)
	sound:Play()
end

-- Charge tous les sons à l'arrivée du joueur et garde un exemplaire de chacun : sans lui, Roblox les
-- oublie dès qu'ils ne jouent plus, et le coup suivant part jusqu'à 350 ms en retard.
local function preload()
	local bank = Instance.new("Folder")
	bank.Name = "SoundBank"
	for _, definition in Sounds.List do
		for _, id in { definition.Id, table.unpack(definition.Others or {}) } do
			if id ~= "" then
				local sound = Instance.new("Sound")
				sound.SoundId = id
				sound.Parent = bank
			end
		end
	end
	bank.Parent = SoundService
	ContentProvider:PreloadAsync(bank:GetChildren())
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
