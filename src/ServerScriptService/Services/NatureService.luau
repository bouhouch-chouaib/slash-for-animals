--!strict
-- Donne aux joueurs les modèles de décor de la scène « l'animal chez lui » (Config/Nature) : les modèles finis
-- sont dans ServerStorage/Assets/Props, invisibles pour le client ; ceux des biomes qui ont des animaux sont
-- copiés sous ReplicatedStorage/Assets/Nature/<biome> à l'ouverture du serveur. Rien n'est enregistré dans la place.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Animals = require(ReplicatedStorage.Config.Animals)
local Nature = require(ReplicatedStorage.Config.Nature)
local NaturePlan = require(ReplicatedStorage.Shared.NaturePlan)

local NatureService = {}

function NatureService:Init()
	local stored = ServerStorage:FindFirstChild("Assets")
	local props = stored and stored:FindFirstChild("Props")
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if not props or not assets then
		return -- place sans modèles finis : la scène n'a que son sol et ses collines
	end
	local folder = Instance.new("Folder")
	folder.Name = Nature.Folder
	for zone in Animals.ByZone do
		local plan = NaturePlan.of(zone)
		local from = props:FindFirstChild(plan.Folder)
		if not from then
			continue
		end
		local into = Instance.new("Folder")
		into.Name = zone
		for _, name in plan.Models do
			local model = from:FindFirstChild(name)
			if model then
				model:Clone().Parent = into
			end
		end
		into.Parent = folder
	end
	folder.Parent = assets
end

return NatureService
