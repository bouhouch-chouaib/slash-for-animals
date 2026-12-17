-- À lancer une fois par place (mode édition, après l'envoi du code), puis enregistrer la place. Sans effet si c'est
-- déjà fait. Évite de reconstruire tout le décor :
-- 1. les brouillons d'animations d'entraînement quittent ReplicatedStorage, que chaque joueur télécharge en entier ;
-- 2. le couloir devient un simple dossier, et chaque biome un Model envoyé joueur par joueur (StreamingService).
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local function convert(old, className)
	if old.ClassName == className then
		return old, false
	end
	local new = Instance.new(className)
	new.Name = old.Name
	for name, value in old:GetAttributes() do
		new:SetAttribute(name, value)
	end
	for _, tag in old:GetTags() do
		new:AddTag(tag)
	end
	for _, child in old:GetChildren() do
		child.Parent = new
	end
	return new, true
end

local report = {}

local drafts = ReplicatedStorage:FindFirstChild("TrainingAnimations")
if drafts then
	assert(not ServerStorage:FindFirstChild("TrainingAnimations"), "ServerStorage.TrainingAnimations existe déjà")
	drafts.Parent = ServerStorage
	table.insert(report, "animations rangées dans ServerStorage")
end

local lane = workspace:FindFirstChild("Lane")
assert(lane, "Workspace.Lane introuvable")
local before = #lane:GetDescendants()

local zones = 0
for _, zone in lane:GetChildren() do
	if string.match(zone.Name, "^Zone_%d+") then
		local model, changed = convert(zone, "Model")
		model.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
		if changed then
			model.Parent = lane
			zone:Destroy()
			zones += 1
		end
		task.wait()
	end
end

local folder, changed = convert(lane, "Folder")
if changed then
	folder.Parent = workspace
	lane:Destroy()
end

local after = #folder:GetDescendants()
assert(before == after, string.format("couloir : %d objets avant, %d après", before, after))
table.insert(report, string.format("%d biomes convertis, couloir = %s, %d objets", zones, folder.ClassName, after))
return table.concat(report, " ; ")
