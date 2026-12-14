--!strict
-- Décor de la scène « l'animal chez lui » pour une zone : les modèles choisis dans Config/Nature, sinon ceux que
-- le couloir de ce biome utilise déjà (Config/World.Lane.Props). Pur : lu par le serveur (modèles à copier) et
-- par le client (scène à construire).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nature = require(ReplicatedStorage.Config.Nature)
local World = require(ReplicatedStorage.Config.World)

export type Plan = {
	Folder: string, -- dossier du biome dans ServerStorage/Assets/Props
	Near: { string },
	Far: { string },
	Landmark: string?,
	LandmarkScale: number,
	LandmarkAt: { number },
	Dense: number,
	Motes: Nature.Motes,
	Models: { string }, -- tous, une seule fois
}

local NaturePlan = {}

local function names(list: any): { string }
	local found = {}
	for _, entry in list or {} do
		table.insert(found, entry[1])
	end
	return found
end

function NaturePlan.of(zone: string): Plan
	local place = Nature.ById[zone] or {} :: Nature.Place
	local lane: any = (World.Lane.Props.ById :: any)[zone] or {}
	local landmark: string? = place.Landmark or (lane.Landmark and lane.Landmark.Asset)
	if landmark == "" then
		landmark = nil
	end
	local plan: Plan = {
		Folder = lane.Folder or zone,
		Near = place.Near or names(lane.Floor and lane.Floor.Assets),
		Far = place.Far or names(lane.Terraces and lane.Terraces.Assets),
		Landmark = landmark,
		LandmarkScale = place.LandmarkScale or Nature.Landmark.Scale,
		LandmarkAt = place.LandmarkAt or Nature.Landmark.At,
		Dense = place.Dense or 1,
		Motes = place.Motes or Nature.Motes,
		Models = {},
	}
	local seen: { [string]: boolean } = {}
	for _, list in { plan.Near, plan.Far, { landmark :: any } } do
		for _, name in list do
			if not seen[name] then
				seen[name] = true
				table.insert(plan.Models, name)
			end
		end
	end
	return plan
end

return NaturePlan
