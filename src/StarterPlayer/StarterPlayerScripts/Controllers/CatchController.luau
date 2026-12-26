--!strict
-- Après la capture (doc 07 §D) : message de prise (UI/CatchBanner), et annonce des très grosses prises des autres
-- joueurs. L'animal, lui, est dans les mains du joueur : HoldController.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Animals = require(ReplicatedStorage.Config.Animals)
local Launch = require(ReplicatedStorage.Config.Launch)
local Net = require(ReplicatedStorage.Shared.Net)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Strings = require(ReplicatedStorage.Shared.Strings)
local SoundController = require(script.Parent.SoundController)

local localPlayer = Players.LocalPlayer
local UI = localPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local CatchBanner = require(UI:WaitForChild("CatchBanner"))
local UIKit = require(UI:WaitForChild("UIKit"))

local CatchController = {}

-- La cinématique de cette prise est finie et le joueur est devant sa base : le toast de capture s'affiche.
-- `top` : autre texte en haut du message (animal sorti d'un coffre)
function CatchController:Present(result: any, top: string?)
	if type(result) ~= "table" or type(result.uid) ~= "string" or not Animals.ById[tostring(result.id)] then
		return
	end
	local oneIn = tonumber(result.oneIn) or 1
	local lucky = top == nil and oneIn >= Launch.Catch.LuckyOneIn
	CatchBanner.show({
		AnimalId = tostring(result.id),
		Mutation = tostring(result.mutation),
		Size = tostring(result.size),
		OneIn = oneIn,
		Lucky = lucky,
		NewSpecies = result.newSpecies == true,
		Range = tonumber(result.range),
		Top = top,
	})
	SoundController:Play(if lucky then "catch_lucky" else "catch_toast")
	-- Sa Range a passé le seuil d'un biome : à l'entraînement, la barre le dit ; ici, un message
	if type(result.biome) == "string" then
		local zone = Strings.upper(Strings.get(`Zone.{result.biome}`))
		task.spawn(function()
			while CatchBanner.isShown() do -- même place à l'écran : l'un après l'autre
				task.wait(0.2)
			end
			UIKit.Toast(Strings.get("Train.NewBiome", { zone = zone }), "announce", { Icon = "Range" })
		end)
	end
end

-- Le toast de capture est à l'écran : les popups attendent qu'il parte (UIController/Unlocks)
function CatchController:IsShowing(): boolean
	return CatchBanner.isShown()
end

function CatchController:Start()
	-- Très grosse prise d'un autre joueur
	Net.event("CatchAnnounce").OnClientEvent:Connect(function(message: any)
		if type(message) ~= "table" or not Animals.ById[tostring(message.id)] then
			return
		end
		UIKit.Toast(
			Strings.get("Capture.Announce", {
				player = tostring(message.player),
				name = Strings.upper(
					Strings.catchName(tostring(message.id), tostring(message.mutation), tostring(message.size))
				),
				n = NumberFormat.odds(tonumber(message.oneIn) or 1, Strings.get("Format.DecimalSep")),
			}),
			"announce"
		)
	end)
end

return CatchController
