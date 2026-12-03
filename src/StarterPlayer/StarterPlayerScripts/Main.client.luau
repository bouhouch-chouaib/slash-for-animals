--!strict
-- Point d'entrée client : choisit la langue, puis initialise et démarre les contrôleurs (doc 06).

local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Strings = require(ReplicatedStorage.Shared.Strings)

-- Langue du joueur sur Roblox (réglage du compte), sinon celle du système
local localeOk, localeId = pcall(function()
	return LocalizationService.RobloxLocaleId
end)
Strings.setLocale(if localeOk and localeId ~= "" then localeId else LocalizationService.SystemLocaleId)

-- Contrôleurs qui doivent démarrer avant les autres ; le reste suit par ordre alphabétique
local PRIORITY = { "DataController" }

local modules: { ModuleScript } = {}
for _, child in script.Parent:WaitForChild("Controllers"):GetChildren() do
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

local controllers = {}
for _, module in modules do
	table.insert(controllers, (require :: any)(module))
end

for _, controller in controllers do
	if controller.Init then
		controller:Init()
	end
end

for _, controller in controllers do
	if controller.Start then
		task.spawn(function()
			controller:Start()
		end)
	end
end
