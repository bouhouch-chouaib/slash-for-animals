--!strict
-- La flamme du jour (doc 02 §14, Config/Daily), côté client : où elle en est, l'éclosion de l'œuf du jour, l'écran ouvert
-- une fois à la connexion quand l'œuf est prêt et l'écran libre, et un message quand la flamme s'allume (fin du tutoriel)
-- ou que le jour change en pleine partie. Rien pendant le tutoriel. L'heure sert seulement à l'affichage : le serveur
-- décide (DailyService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BaseEgg = require(ReplicatedStorage.Config.BaseEgg)
local Daily = require(ReplicatedStorage.Config.Daily)
local Quests = require(ReplicatedStorage.Config.Quests)
local Theme = require(ReplicatedStorage.Config.Theme)
local DailyMath = require(ReplicatedStorage.Shared.DailyMath)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Strings = require(ReplicatedStorage.Shared.Strings)
local CatchController = require(script.Parent.CatchController)
local ChestController = require(script.Parent.ChestController)
local DataController = require(script.Parent.DataController)
local UIController = require(script.Parent.UIController)
local Actions = require(script.Parent.UIController.Actions)
local Offers = require(script.Parent.UIController.Offers)

local player = Players.LocalPlayer
local UI = player:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))

local MENU = "Daily"
local STEP = 0.25
local WALK_LIMIT = 5 -- secondes : l'œuf éclot même si la frise ne bouge pas

local DailyController = {}

DailyController.Changed = Signal.new() -- (ready)

local spot: CFrame? = nil -- pied de l'œuf devant sa base (BaseEggController)
local hatching = false
local litBefore: number? = nil -- jours de flamme avant la dernière éclosion
local lighting = false -- la frise s'ouvre pour montrer sa flamme qui s'allume, à la fin du tutoriel
local walks, walking = 0, false -- trajets de la flamme sur la frise (UIController/Daily)

-- Où en est sa flamme ; nil avant la fin du tutoriel
function DailyController:View(): DailyMath.View?
	local state, egg = DataController:Get("Daily"), DataController:Get("BaseEgg")
	if DataController:InTutorial() or type(state) ~= "table" or type(egg) ~= "table" then
		return nil
	end
	return DailyMath.view(
		state,
		egg.ReadyAt,
		Workspace:GetServerTimeNow(),
		Quests.DaySeconds,
		Daily.Weaken,
		Daily.FreezeDays
	)
end

-- L'œuf du jour `streak` de sa flamme (Config/Daily.Eggs)
function DailyController:EggAt(streak: number): Daily.Egg
	return DailyMath.egg(streak, DataController:Get("Daily").Best, Daily.Eggs)
end

-- Secondes avant l'éclosion (0 : prêt) ; nil : pas d'œuf
function DailyController:TimeLeft(): number?
	local view = DailyController:View()
	if not view then
		return nil
	end
	return if view.Ready then 0 else math.max(view.At - Workspace:GetServerTimeNow(), 0)
end

function DailyController:IsReady(): boolean
	local view = DailyController:View()
	return view ~= nil and view.Ready
end

function DailyController:IsHatching(): boolean
	return hatching
end

function DailyController:LitBefore(): number?
	return litBefore
end

function DailyController:IsLighting(): boolean
	return lighting
end

function DailyController:SetWalking(on: boolean)
	walks += if on then 1 else 0
	walking = on
end

function DailyController:SetSpot(at: CFrame?)
	spot = at
end

-- « +15 % »
function DailyController:BonusText(streak: number): string
	return Strings.get("Daily.Percent", { n = math.floor(DailyMath.bonus(streak, Daily.Bonus) * 100 + 0.5) })
end

-- « +15 % argent et Range » ; tant qu'il n'y a rien, le premier bonus à venir
function DailyController:BonusLine(streak: number): string
	local rise = DailyMath.nextBonus(streak, Daily.Bonus)
	if DailyMath.bonus(streak, Daily.Bonus) == 0 and rise then
		return Strings.get("Daily.NextBonus", { n = rise, bonus = DailyController:BonusText(rise) })
	end
	return Strings.get("Daily.RevivedText", { bonus = DailyController:BonusText(streak) })
end

-- La frise d'abord : il voit sa flamme avancer d'un jour. false : il est occupé, elle ne s'est pas ouverte
local function showWalk(before: number): boolean
	-- Débutant compris : son premier retour est le moment où il doit comprendre la flamme
	if not UIController:IsOpen(MENU) then
		UIController:Open(MENU)
	end
	if not UIController:IsOpen(MENU) then
		return false
	end
	local limit = os.clock() + WALK_LIMIT
	while (walks == before or walking) and UIController:IsOpen(MENU) and os.clock() < limit do
		task.wait()
	end
	local hold = os.clock() + Theme.Daily.Walk.Hold
	while UIController:IsOpen(MENU) and os.clock() < hold do -- il peut fermer pour aller plus vite
		task.wait()
	end
	return true
end

-- Ouvre l'œuf du jour : la flamme avance, puis l'œuf éclot. `button` : le bouton touché, qui tremble si c'est refusé
function DailyController:Hatch(button: GuiObject?)
	if hatching then
		return
	end
	hatching = true
	local at = spot
	local view, before = DailyController:View(), walks
	litBefore = if view then view.Lit else nil
	local result = Actions.invoke("ClaimDaily")
	if result.ok and type(result.egg) == "table" then
		local seen = showWalk(before)
		UIController:Close(MENU)
		ChestController:Hatch(result.egg, result.look, at)
		CatchController:Present(result.egg, "BaseEgg.Hatched")
		if not seen then
			local streak = tonumber(result.streak) or 1
			task.spawn(function()
				while CatchController:IsShowing() do -- même place à l'écran : l'un après l'autre
					task.wait(STEP)
				end
				UIKit.Toast(Strings.get("Daily.Revived", { n = streak }), "announce", {
					Icon = "Flame",
					Detail = DailyController:BonusLine(streak),
				})
			end)
		end
	elseif not result.ok then
		Actions.refuse(result.reason, button)
	end
	hatching = false
end

-- Fin du tutoriel : la frise s'ouvre une seule fois, sa flamme s'allume au jour 1. false : l'écran était pris
local function showLight(): boolean
	local view = DailyController:View()
	if not view or view.Lit ~= 1 then
		return false -- /tutorial sur une flamme plus vieille
	end
	lighting = true
	UIController:Open(MENU)
	lighting = false
	return UIController:IsOpen(MENU)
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
	local known: boolean? = nil -- un œuf attendait déjà au dernier passage
	local learned = false -- il vient de finir le tutoriel : sa flamme s'allume
	local toOpen, message = false, nil :: string?
	local calm = 0
	while true do
		task.wait(STEP)
		if DataController:InTutorial() then
			learned = learned or DataController:IsLoaded()
			known, toOpen, message, calm = nil, false, nil, 0
			UIController:Reserve(false) -- /tutorial peut l'avoir coupé avant l'ouverture : les messages ne doivent pas l'attendre
			continue
		end
		local ready = DailyController:IsReady()
		if ready ~= known then
			toOpen = ready and known == nil
			message = if learned and not ready then "New" elseif ready and known == false then "Ready" else nil
			learned = false
			known, calm = ready, 0
			-- Avant les « nouvelle lame », que son premier argent ou son gain hors ligne vient de permettre
			UIController:Reserve(toOpen or message ~= nil)
			DailyController.Changed:Fire(ready)
		end
		if not toOpen and not message then
			continue
		end
		if hatching or Offers.taken(UIController) or UIKit.popupOpen() or offlineWaits() then
			calm = 0
			continue
		end
		calm += STEP
		local first = message == "New"
		if calm < (if toOpen then Daily.Popup.Calm elseif first then Daily.Popup.First else BaseEgg.Calm) then
			continue
		end
		if toOpen then
			UIController:Open(MENU)
		elseif not (first and showLight()) then
			UIKit.playSound("unlock_popup")
			UIKit.Toast(Strings.get(`BaseEgg.{message}Title`), "announce", {
				Icon = "Flame",
				Detail = Strings.get(`BaseEgg.{message}Text`),
			})
		end
		toOpen, message, calm = false, nil, 0
		UIController:Reserve(false)
	end
end

return DailyController
