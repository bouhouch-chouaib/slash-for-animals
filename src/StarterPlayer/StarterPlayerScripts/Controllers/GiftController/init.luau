--!strict
-- Cadeaux du traîneau de Noël, côté joueur (doc 13 §2) : les fait apparaître pendant le passage (Field), ramasse ceux du
-- lobby quand on marche dessus, et joue leur ouverture (ChestController). Un cadeau pris au Sniper ou au Lancer s'ouvre
-- une fois rentré. Le contenu est décidé par le serveur (GiftService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Gifts = require(ReplicatedStorage.Config.Gifts)
local Sleigh = require(ReplicatedStorage.Config.Sleigh)
local Zones = require(ReplicatedStorage.Config.Zones)
local LaneMath = require(ReplicatedStorage.Shared.LaneMath)
local Net = require(ReplicatedStorage.Shared.Net)
local ChestController = require(script.Parent.ChestController)
local DataController = require(script.Parent.DataController)
local SleighController = require(script.Parent.SleighController)
local SoundController = require(script.Parent.SoundController)
local Field = require(script.Field)

local GiftController = {}

local localPlayer = Players.LocalPlayer
local collect: RemoteFunction
local shownPass = 0 -- passage dont les cadeaux sont dans le monde
local waiting: { any } = {} -- à ouvrir dès que le joueur est libre
local asking = false

-- Les cadeaux du passage en cours, une fois la sauvegarde là et le tutoriel fini
local function refresh()
	local here = Workspace:GetAttribute("Weather") == Sleigh.Event
	local starts = if here then tonumber(Workspace:GetAttribute("WeatherStarts")) or 0 else 0
	if starts > 0 and (not DataController:IsLoaded() or DataController:InTutorial()) then
		return
	end
	if starts == shownPass then
		return
	end
	shownPass = starts
	if starts == 0 then
		Field.clear(true)
		return
	end
	local season = DataController:Get("Season")
	local taken = if type(season) == "table" and season.Pass == math.floor(starts) then season.Taken else {}
	local range = tonumber(DataController:Get("Range")) or 0
	Field.open(starts, LaneMath.unlockedIndex(range, Zones.List, Zones.lastPlayableIndex()), taken)
end

-- Joue l'ouverture. `spot` : là où il était (lobby) ; sinon il tombe à la place des coffres
local function open(prize: any, spot: Vector3?)
	ChestController:Gift(prize, spot)
end

-- Marcher sur un cadeau du lobby l'ouvre
local function touch()
	local root = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
	if asking or not root or not root:IsA("BasePart") then
		return
	end
	local gift = Field.touched(root.Position)
	if not gift or not SleighController:IsFree() then
		return
	end
	asking = true
	local ok, result = pcall(function()
		return collect:InvokeServer(gift.Key)
	end)
	if ok and type(result) == "table" and result.ok then
		SoundController:Play("gift_pick")
		open(result.gift, Field.pick(gift.Key))
	elseif ok and type(result) == "table" and result.reason == "NoGift" then
		Field.pick(gift.Key) -- déjà pris : le serveur ne le donnera plus
	else
		task.wait(1)
	end
	asking = false
end

-- Les cadeaux du couloir attendent que le joueur soit rentré et libre
local function serve()
	while true do
		task.wait(Gifts.Open.Check)
		if #waiting > 0 and not asking and SleighController:IsFree() then
			task.wait(Gifts.Open.After) -- il voit d'abord sa prise
			if SleighController:IsFree() then
				open(table.remove(waiting, 1))
			end
		elseif #waiting == 0 then
			touch()
		end
	end
end

function GiftController:Init()
	collect = Net.func("CollectGift")
end

function GiftController:Start()
	for _, name in { "Weather", "WeatherStarts" } do
		Workspace:GetAttributeChangedSignal(name):Connect(refresh)
	end
	DataController.Loaded:Connect(refresh)
	DataController.Changed:Connect(function(key: string)
		if key == "TutorialStep" then
			refresh()
		end
	end)
	Field.Caught:Connect(function(prize: any)
		table.insert(waiting, prize)
	end)
	Field.Landed:Connect(function()
		SoundController:Play("gift_land")
	end)
	Net.event("GiftCaught").OnClientEvent:Connect(function(prize: any)
		table.insert(waiting, prize)
	end)
	RunService.RenderStepped:Connect(function()
		if Field.count() > 0 then
			Field.step(Workspace:GetServerTimeNow(), SleighController:IsPlaying())
		end
	end)
	refresh()
	serve()
end

return GiftController
