--!strict
-- Récompenses du jour (doc 02 §14, Config/Daily), côté client : dit si une récompense attend (pastille du HUD), ouvre le
-- panneau une fois à la connexion quand l'écran est libre, et prévient d'un message si le jour change en pleine partie.
-- Rien pendant le tutoriel. L'heure sert seulement à l'affichage : le serveur décide.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Daily = require(ReplicatedStorage.Config.Daily)
local Quests = require(ReplicatedStorage.Config.Quests)
local DailyMath = require(ReplicatedStorage.Shared.DailyMath)
local QuestMath = require(ReplicatedStorage.Shared.QuestMath)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.DataController)
local UIController = require(script.Parent.UIController)
local Offers = require(script.Parent.UIController.Offers)

local player = Players.LocalPlayer
local UI = player:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))

local MENU = "Daily"
local STEP = 0.25

local DailyController = {}

DailyController.Changed = Signal.new() -- (ready)

-- Où en est le joueur aujourd'hui ; nil tant que la sauvegarde n'est pas là
function DailyController:View(): DailyMath.View?
	local state = DataController:Get("Daily")
	if type(state) ~= "table" then
		return nil
	end
	local today = QuestMath.day(Workspace:GetServerTimeNow(), Quests.DaySeconds)
	return DailyMath.view(state :: any, today, #Daily.Days, Daily.MissedAllowed)
end

-- Secondes avant la prochaine récompense
function DailyController:TimeLeft(): number
	return QuestMath.timeLeft(Workspace:GetServerTimeNow(), Quests.DaySeconds)
end

function DailyController:IsReady(): boolean
	local view = DailyController:View()
	return view ~= nil and view.Ready and not DataController:IsBeginner()
end

-- Le gain hors ligne passe avant (UIController/WelcomeBack) ; le serveur le compte un peu après le chargement
local function offlineWaits(): boolean
	if not player:GetAttribute("OfflineCounted") then
		return true
	end
	local offline = DataController:Get("Offline")
	return type(offline) == "table" and offline.Cash > 0
end

function DailyController:Start()
	local known: boolean? = nil -- une récompense attendait déjà au dernier passage
	local toOpen, toTell = false, false
	local calm, needed = 0, Daily.Popup.Calm
	while true do
		task.wait(STEP)
		if DataController:IsBeginner() then
			if DataController:IsLoaded() then
				needed = Daily.Popup.AfterTutorial -- il arrive au premier nouveau biome : on le laisse jouer un peu
			end
			known, toOpen, toTell, calm = nil, false, false, 0
			UIController:Reserve(false) -- /tutorial peut l'avoir coupé avant l'ouverture : les messages ne doivent pas l'attendre
			continue
		end
		local ready = DailyController:IsReady()
		if ready ~= known then
			toOpen = ready and known == nil
			toTell = ready and known == false
			known = ready
			-- Au retour du joueur, le cadeau passe avant les « nouvelle lame » que son gain hors ligne vient de permettre
			UIController:Reserve(toOpen and needed == Daily.Popup.Calm)
			DailyController.Changed:Fire(ready)
		end
		if not toOpen and not toTell then
			continue
		end
		if Offers.taken(UIController) or UIKit.popupOpen() or offlineWaits() then
			calm = 0
			continue
		end
		calm += STEP
		if calm < needed then
			continue
		end
		if toOpen then
			UIController:Open(MENU)
		else
			UIKit.playSound("unlock_popup")
			UIKit.Toast(Strings.get("Daily.New"), "announce", { Icon = "Daily", Detail = Strings.get("Daily.NewText") })
		end
		toOpen, toTell, calm = false, false, 0
		UIController:Reserve(false)
	end
end

return DailyController
