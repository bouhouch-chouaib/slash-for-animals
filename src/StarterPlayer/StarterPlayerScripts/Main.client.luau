--!strict
-- Point d'entrée client : choisit la langue, puis initialise et démarre les contrôleurs (doc 06).

local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Strings = require(ReplicatedStorage.Shared.Strings)

-- Mesures de l'arrivée (MetricsService) : à part, le jeu démarre même si elles échouent
local function report(what: string)
	task.spawn(function()
		Net.event("FirstSteps"):FireServer(what)
	end)
end
report("ClientStarted")

-- Langue du compte Roblox (Player.LocaleId), sinon celle du système.
-- Pas RobloxLocaleId : c'est la langue des menus de Roblox, qui peut différer de celle du compte.
local localeOk, localeId = pcall(function()
	return Players.LocalPlayer.LocaleId
end)
Strings.setLocale(if localeOk and localeId ~= "" then localeId else LocalizationService.SystemLocaleId)

-- Tout l'écran est dessiné en largeur : sur téléphone et tablette, le jeu reste couché même si on tient l'appareil debout
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui
playerGui.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor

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

report("ControllersReady")
