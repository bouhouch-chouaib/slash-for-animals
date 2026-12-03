--!strict
-- Point d'entrée serveur : crée les Remotes, puis initialise et démarre les services (doc 06).
-- Init : références et état ; Start : connexions. Tous les Init passent avant le premier Start.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Net = require(ReplicatedStorage.Shared.Net)

-- Services qui doivent démarrer avant les autres ; le reste suit par ordre alphabétique
local PRIORITY = { "DataService" }

Net.createRemotes()

local modules: { ModuleScript } = {}
for _, child in ServerScriptService.Services:GetChildren() do
	if child:IsA("ModuleScript") then
		table.insert(modules, child)
	end
end

table.sort(modules, function(a, b)
	local pa = table.find(PRIORITY, a.Name) or math.huge
	local pb = table.find(PRIORITY, b.Name) or math.huge
	if pa ~= pb then
		return pa < pb
	end
	return a.Name < b.Name
end)

local services = {}
for _, module in modules do
	table.insert(services, { name = module.Name, service = (require :: any)(module) })
end

for _, entry in services do
	if entry.service.Init then
		entry.service:Init()
	end
end

for _, entry in services do
	if entry.service.Start then
		task.spawn(function()
			entry.service:Start()
		end)
	end
end
