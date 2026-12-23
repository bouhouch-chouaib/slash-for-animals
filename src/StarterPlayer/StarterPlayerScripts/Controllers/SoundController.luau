--!strict
-- Banque de sons (Config/Sounds). Un son sans Id est muet.
-- Les grands moments de la capture viennent de la partition (Config/SoundCues) : plusieurs couches à la fois,
-- jouées par CuePlayer. Même appel pour les deux.
-- Les autres contrôleurs appellent SoundController:Play("nom") ; UIKit passe par UIKit.playSound.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local AnimalSounds = require(ReplicatedStorage.Config.AnimalSounds)
local Loading = require(ReplicatedStorage.Config.Loading)
local SoundCues = require(ReplicatedStorage.Config.SoundCues)
local Sounds = require(ReplicatedStorage.Config.Sounds)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)
local Preloader = require(ReplicatedStorage.Shared.Preloader)
local CuePlayer = require(script.Parent.CuePlayer)
local DataController = require(script.Parent.DataController)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

local MAX_SECONDS = 15 -- au-delà, un son qui n'a jamais pu se charger est retiré

local SoundController = {}

local warned: { [string]: boolean } = {}
local turns: { [string]: number } = {} -- sons à plusieurs versions : nombre de fois joués

local function muted(): boolean
	local settings = DataController:Get("Settings")
	return settings ~= nil and settings.Sfx == false
end

-- Joue un son par son nom ; `at` le place dans le monde (sinon son d'interface) ; `speed`
-- change sa hauteur (1 = normale) ; `lead` : l'impact tombe dans tant de secondes, les sons qui montent
-- s'arrêtent net à ce moment-là
function SoundController:Play(name: string, at: Instance?, speed: number?, lead: number?)
	if SoundCues.List[name] then
		if not muted() then
			CuePlayer.play(name, { At = at, Speed = speed, Lead = lead })
		end
		return
	end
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
	if muted() then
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

-- Un fond qui tourne (vent, cœur du temps arrêté) : renvoie de quoi l'arrêter en fondu
function SoundController:Loop(name: string, speed: number?): (seconds: number?) -> ()
	if muted() then
		return function() end
	end
	return CuePlayer.play(name, { Speed = speed })
end

-- Tout ce que joue la partition se tait (scène passée ou interrompue)
function SoundController:Hush(seconds: number?)
	CuePlayer.hush(seconds)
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
	Preloader.add(Loading.Order.Sounds, bank:GetChildren())
end

function SoundController:Init()
	UIKit.playSound = function(name: string)
		SoundController:Play(name)
	end
end

-- Petits bruits des animaux (Config/AnimalSounds) : seulement de près, et jamais deux à la fois
local lastAnimal = 0
local function animalSound(name: string, at: BasePart, speed: number)
	local camera = workspace.CurrentCamera
	local now = os.clock()
	if
		not camera
		or now - lastAnimal < AnimalSounds.Gap
		or (at.Position - camera.CFrame.Position).Magnitude > AnimalSounds.MaxDistance
	then
		return
	end
	lastAnimal = now
	SoundController:Play(name, at, speed)
end

function SoundController:Start()
	AnimalRig.onSound = animalSound
	preload()
	task.spawn(CuePlayer.init)
end

return SoundController
