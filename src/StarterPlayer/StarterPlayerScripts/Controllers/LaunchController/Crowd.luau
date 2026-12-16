--!strict
-- Tous les joueurs se préparent au même endroit, au centre de la bande : pendant sa préparation et son
-- lancer, chacun ne voit que lui. Les autres joueurs qui se trouvent là sont cachés sur son écran, avec
-- leur lame. Rien n'est répliqué. Sert aussi à l'ouverture d'un coffre (ChestController), qui cache aussi le joueur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Launch = require(ReplicatedStorage.Config.Launch)
local HeldBladeController = require(script.Parent.Parent.HeldBladeController)
local TrailController = require(script.Parent.Parent.TrailController)

local CHECK_SECONDS = 0.1

local Crowd = {}

local serial = 0
local hidden: { [Player]: Model } = {}

local function setHidden(character: Model, on: boolean)
	for _, item in character:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("Decal") then
			(item :: any).LocalTransparencyModifier = if on then 1 else 0
		end
	end
end

local function restore(player: Player)
	local character = hidden[player]
	if character then
		hidden[player] = nil
		setHidden(character, false)
		HeldBladeController:SetShown(player, true)
		TrailController:SetShown(player, true)
	end
end

-- Cache les joueurs proches de `center` jusqu'à `stop` ; `wide` : jusqu'à cette distance, et le joueur lui-même aussi
function Crowd.start(center: Vector3, wide: number?)
	local radius = wide or Launch.Show.Prep.HideRadius
	serial += 1
	local mine = serial
	task.spawn(function()
		while serial == mine do
			for _, player in Players:GetPlayers() do
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				local mineToo = wide ~= nil or player ~= Players.LocalPlayer
				if not mineToo or not character or not root or not root:IsA("BasePart") then
					continue
				end
				if (root.Position - center).Magnitude > radius then
					restore(player)
				else
					hidden[player] = character
					setHidden(character, true) -- à chaque passage : un accessoire a pu arriver
					HeldBladeController:SetShown(player, false)
					TrailController:SetShown(player, false)
				end
			end
			task.wait(CHECK_SECONDS)
		end
	end)
end

function Crowd.stop()
	serial += 1
	for player in table.clone(hidden) do
		restore(player)
	end
end

return Crowd
