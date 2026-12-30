--!strict
-- Écrans de menu (doc 04 §4) : Shop, Blade Shop, Index, Mes animaux, Vente, Paramètres, Quêtes du jour, Récompenses du jour, Coffre gratuit,
-- machine du pôle Nord,
-- lot d'œufs éclos. Chaque écran est un sous-module construit à sa première ouverture ; un seul est ouvert à la fois (UIKit.Panel).
-- Entrer dans la zone d'un stand ouvre son menu, en sortir le ferme. Tout se ferme dès qu'une
-- séquence prend la caméra (entraînement, lancer, cinématique). Sous-module Unlocks : popups
-- « NOUVELLE LAME DISPONIBLE ! » ; WelcomeBack : gain hors ligne, ouvert seul à la connexion.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local World = require(ReplicatedStorage.Config.World)
local Signal = require(ReplicatedStorage.Shared.Signal)
local DataController = require(script.Parent.DataController)
local Actions = require(script.Actions)
local Offers = require(script.Offers)
local Unlocks = require(script.Unlocks)
local WelcomeBack = require(script.WelcomeBack)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

type Screen = { Panel: UIKit.Panel }

-- Stand du hub (Workspace.Hub.Center) → écran ouvert dans sa zone
local STANDS: { [string]: string } = { BladeShop = "BladeShop", SellStand = "Sell" }
local WAIT_SECONDS = 30

local UIController = {}

local reserved = false

UIController.Opened = Signal.new() -- (name)
UIController.Closed = Signal.new() -- (name)
UIController.EngagedChanged = Signal.new() -- le joueur passe la ligne de tir, ou en revient

local builders: { [string]: ModuleScript } = {
	BladeShop = script.BladeShop,
	Shop = script.Shop,
	Index = script.Index,
	Animals = script.Animals,
	Sell = script.Sell,
	Settings = script.Settings,
	Quests = script.Quests,
	FreeChest = script.FreeChest,
	Daily = script.Daily,
	WelcomeBack = script.WelcomeBack,
	Hatch = script.HatchPanel,
	CandyMachine = script.CandyMachine,
}
local screens: { [string]: Screen } = {}

local engaged = false -- du passage de la ligne au retour à la base

-- Pas de menu pendant un tir (demande de Chouaib du 23 déc.), même aux instants où la caméra est libre
function UIController:SetEngaged(value: boolean)
	if engaged ~= value then
		engaged = value
		if value then
			UIKit.closePanels()
		end
		UIController.EngagedChanged:Fire()
	end
end

-- Un tir est en cours, ou une séquence a pris la caméra : pas de menu pendant ce temps
function UIController:IsBusy(): boolean
	local camera = workspace.CurrentCamera
	return engaged or camera ~= nil and camera.CameraType == Enum.CameraType.Scriptable
end

local function screenFor(name: string): Screen?
	local screen = screens[name]
	if screen then
		return screen
	end
	local module = builders[name]
	if not module then
		warn(`[UIController] Écran inconnu : {name}`)
		return nil
	end
	local built: Screen = (require :: any)(module).build(UIController)
	local refresh = built.Panel.OnOpen
	built.Panel.OnOpen = function()
		if refresh then
			refresh()
		end
		UIController.Opened:Fire(name)
	end
	local closing = built.Panel.OnClose
	built.Panel.OnClose = function()
		if closing then
			closing()
		end
		UIController.Closed:Fire(name)
	end
	screens[name] = built
	return built
end

-- Tutoriel : les menus de Tutorial.Menus, et la boutique de lames à son étape. Ouverte, elle le reste :
-- TutorialController la ferme.
local function allowed(name: string): boolean
	if not DataController:IsLoaded() then
		return false
	end
	return not DataController:InTutorial()
		or Tutorial.Menus[name] == true
		or UIController:IsOpen(name)
		or (name == "BladeShop" and DataController:TutorialStep() == Tutorial.Steps.Blade)
end

-- Un menu va s'ouvrir dès que l'écran sera libre : les popups du haut (Unlocks, Offers) le laissent passer
function UIController:Reserve(on: boolean)
	reserved = on
end

function UIController:IsReserved(): boolean
	return reserved
end

function UIController:Open(name: string)
	if UIController:IsBusy() or not allowed(name) then
		return
	end
	local early = if name == "Quests" then not DataController:SeesQuests() else DataController:IsBeginner()
	if Tutorial.Beginner.Later[name] and early then
		Actions.refuse("Beginner")
		return
	end
	local screen = screenFor(name)
	if screen then
		screen.Panel:Open()
	end
end

function UIController:Close(name: string)
	local screen = screens[name]
	if screen then
		screen.Panel:Close()
	end
end

function UIController:Toggle(name: string)
	if UIController:IsOpen(name) then
		UIController:Close(name)
	else
		UIController:Open(name)
	end
end

function UIController:IsOpen(name: string): boolean
	local screen = screens[name]
	return screen ~= nil and screen.Panel.IsOpen
end

-- Nom de l'écran ouvert, s'il y en a un
function UIController:Current(): string?
	for name, screen in screens do
		if screen.Panel.IsOpen then
			return name
		end
	end
	return nil
end

-- Ferme les menus dès que la caméra passe en Scriptable
local function watchCamera()
	local connection: RBXScriptConnection? = nil
	local function bind()
		if connection then
			connection:Disconnect()
			connection = nil
		end
		local camera = workspace.CurrentCamera
		if camera then
			connection = camera:GetPropertyChangedSignal("CameraType"):Connect(function()
				if UIController:IsBusy() then
					UIKit.closePanels()
				end
			end)
		end
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bind)
	bind()
end

-- Zones au sol devant les stands : y entrer ouvre le menu, en sortir le ferme. Fermé à la croix,
-- le menu ne se rouvre qu'en revenant dans la zone.
local function watchStands()
	local hub = workspace:WaitForChild("Hub", WAIT_SECONDS)
	local center = hub and hub:WaitForChild("Center", WAIT_SECONDS)
	if not center then
		return
	end
	local zones: { [string]: BasePart } = {}
	for standName, screenName in STANDS do
		local stand = center:WaitForChild(standName, WAIT_SECONDS)
		local zone = stand and stand:WaitForChild("Zone", WAIT_SECONDS)
		if zone and zone:IsA("BasePart") then
			zones[screenName] = zone
		end
	end

	local inside: string? = nil
	while true do
		task.wait(World.Hub.StandCheckSeconds)
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local now: string? = nil
		if root and root:IsA("BasePart") and not UIController:IsBusy() then
			for screenName, zone in zones do
				local point = zone.CFrame:PointToObjectSpace(root.Position)
				if
					math.abs(point.X) <= zone.Size.X / 2
					and math.abs(point.Z) <= zone.Size.Z / 2
					and point.Y > 0
					and point.Y < World.Hub.StandZoneHeight
					and allowed(screenName)
				then
					now = screenName
				end
			end
		end
		if now ~= inside then
			if inside then
				UIController:Close(inside)
			end
			if now then
				UIController:Open(now)
			end
			inside = now
		end
	end
end

function UIController:Init() end

function UIController:Start()
	watchCamera()
	Unlocks.start(UIController)
	Offers.start(UIController) -- offres Robux au bon moment
	WelcomeBack.start(UIController)
	watchStands()
end

return UIController
