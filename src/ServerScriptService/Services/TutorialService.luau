--!strict
-- Tutoriel du nouveau joueur (doc 02 §15, Config/Tutorial). Le serveur fait avancer `TutorialStep` d'après ce que le
-- joueur a vraiment fait (une prise, un animal posé, un achat…) : le client n'envoie rien, il montre le chemin.
-- Les modes imposés et la première prise sont dans LaunchService ; les achats permis, dans ShopService.
-- Un joueur qui part au milieu reprend à la même étape.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local Net = require(ReplicatedStorage.Shared.Net)
local TutorialMath = require(ReplicatedStorage.Shared.TutorialMath)
local Types = require(ReplicatedStorage.Shared.Types)
local BaseEggService = require(ServerScriptService.Services.BaseEggService)
local DataService = require(ServerScriptService.Services.DataService)
local LaunchService = require(ServerScriptService.Services.LaunchService)
local PlotService = require(ServerScriptService.Services.PlotService)
local TrainingService = require(ServerScriptService.Services.TrainingService)

local Steps = Tutorial.Steps
-- Ce qui peut faire avancer une étape
local WATCHED = { Stats = true, Animals = true, DummyLevel = true, BladeOwned = true }
local HAND_EVERY = 1

local TutorialService = {}

local notify: RemoteEvent

local function factsOf(player: Player, data: Types.PlayerData): TutorialMath.Facts
	local animals, placed = 0, 0
	for _, record in data.Animals do
		animals += 1
		if record.Placed then
			placed += 1
		end
	end
	return {
		Caught = data.Stats.Caught,
		Animals = animals,
		Placed = placed,
		DummyLevel = data.DummyLevel,
		Trained = data.Range >= Tutorial.LeaveRange and not TrainingService:IsTraining(player),
		Blades = #data.BladeOwned,
	}
end

local function advance(player: Player)
	local data = DataService:GetData(player)
	if not data or data.TutorialStep >= Steps.Done then
		return
	end
	local step = TutorialMath.advance(data.TutorialStep, factsOf(player, data), Steps)
	if step ~= data.TutorialStep then
		DataService:Set(player, "TutorialStep", step)
	end
end

local function finish(player: Player)
	DataService:Set(player, "TutorialStep", Steps.Done)
	DataService:Increment(player, "Cash", Tutorial.Reward)
	BaseEggService:Lay(player) -- sa raison de revenir demain
	if DataService:OnTrial(player) then
		notify:FireClient(player, { key = "Debug.TutorialOver" })
	end
end

local function onLoaded(player: Player)
	local data = DataService:GetData(player)
	if not data then
		return
	end
	if data.TutorialStep == Steps.Hunt and TutorialMath.isVeteran(factsOf(player, data)) then
		DataService:Set(player, "TutorialStep", Steps.Done)
	elseif data.TutorialStep == Steps.Home then
		finish(player) -- parti pendant l'attaque : il revient devant sa base
	else
		advance(player)
	end
end

-- Tutoriel en cours (faux tant que la sauvegarde n'est pas chargée)
function TutorialService:IsActive(player: Player): boolean
	local data = DataService:GetData(player)
	return data ~= nil and data.TutorialStep < Steps.Done
end

-- Essai (/tutorial) : recommence tout avec une sauvegarde neuve, jamais enregistrée
function TutorialService:Try(player: Player)
	if LaunchService:IsBusy(player) or TrainingService:IsTraining(player) then
		return
	end
	PlotService:Hold(player, nil)
	DataService:StartTrial(player)
	local spawn = PlotService:SpawnCFrame(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if spawn and root and root:IsA("BasePart") then
		root.CFrame = spawn
	end
end

function TutorialService:Init()
	notify = Net.event("Notify")
end

function TutorialService:Start()
	DataService.ProfileLoaded:Connect(onLoaded)
	for _, player in Players:GetPlayers() do
		onLoaded(player)
	end
	DataService.Changed:Connect(function(player: Player, key: string)
		if WATCHED[key] then
			advance(player)
		end
	end)
	TrainingService.Stopped:Connect(advance)
	LaunchService.Returned:Connect(function(player: Player)
		local data = DataService:GetData(player)
		if data and data.TutorialStep == Steps.Home then
			finish(player)
		end
	end)

	-- L'animal à poser reste dans les mains, même après une reconnexion ou une mort
	while true do
		task.wait(HAND_EVERY)
		for _, player in Players:GetPlayers() do
			local data = DataService:GetData(player)
			if
				data
				and data.TutorialStep == Steps.Place
				and not PlotService:Held(player)
				and not LaunchService:IsBusy(player)
			then
				for uid, record in data.Animals do
					if not record.Placed then
						PlotService:Hold(player, uid)
						break
					end
				end
			end
		end
	end
end

return TutorialService
