--!strict
-- Cadeaux du traîneau de Noël, côté joueur (doc 13 §2) : les fait apparaître pendant le passage (Field), ramasse ceux du
-- lobby quand on marche dessus, et joue leur ouverture : un animal en sort dans une cinématique (ChestController) ; des
-- sucres d'orge, le joueur tranche le paquet (Slice) et les ramasse au sol (Spill). Un cadeau pris au Sniper ou au Lancer
-- s'ouvre une fois rentré. Le contenu est décidé par le serveur (GiftService), qui l'a déjà donné.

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
local HudController = require(script.Parent.HudController)
local SleighController = require(script.Parent.SleighController)
local SoundController = require(script.Parent.SoundController)
local Field = require(script.Field)
local Slice = require(script.Slice)
local Spill = require(script.Spill)

local GiftController = {}

local localPlayer = Players.LocalPlayer
local collect: RemoteFunction
local shownPass = 0 -- passage dont les cadeaux sont dans le monde
local waiting: { any } = {} -- à ouvrir dès que le joueur est libre
local freeSince = 0 -- libre depuis, avec un cadeau à ouvrir
local asking = false
local poked: string? = nil -- cadeau du lobby déjà touché : son retour ne joue qu'une fois

-- Les cadeaux du passage en cours, une fois la sauvegarde là et la boucle de base apprise
local function refresh()
	local here = Workspace:GetAttribute("Weather") == Sleigh.Event
	local starts = if here then tonumber(Workspace:GetAttribute("WeatherStarts")) or 0 else 0
	if starts > 0 and (not DataController:IsLoaded() or DataController:IsBeginner()) then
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

-- Joue l'ouverture. `spot` : là où il était (lobby) ; sinon il tombe devant le joueur, ou à la place des coffres
local function open(prize: any, spot: Vector3?)
	local candy = tonumber(prize.candy) or 0
	if candy <= 0 then
		ChestController:Gift(prize, spot)
		return
	end
	local ok, at = pcall(Slice.play, prize.kind, spot)
	if not ok then
		warn(`[GiftController] Cadeau interrompu : {at}`)
	end
	if ok and at then
		Spill.start(at, candy, function(count: number)
			HudController:HoldCandy(-count)
		end)
	else
		HudController:HoldCandy(-candy)
	end
end

-- Un cadeau à ouvrir plus tard : ses sucres d'orge ne comptent pas encore à l'écran
local function queue(prize: any)
	HudController:HoldCandy(tonumber(prize.candy) or 0)
	table.insert(waiting, prize)
end

-- On peut ouvrir celui-ci : pour trancher, le joueur pose d'abord l'animal qu'il porte
local function canOpen(prize: any): boolean
	if not SleighController:IsFree() then
		freeSince = 0
		return false
	end
	if freeSince == 0 then
		freeSince = os.clock()
	end
	return (tonumber(prize.candy) or 0) <= 0
		or SleighController:CanPlay()
		or os.clock() - freeSince > Gifts.Land.HandsFull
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
	-- Le retour part tout de suite, sans attendre la réponse du serveur
	if poked ~= gift.Key then
		poked = gift.Key
		SoundController:Play("gift_pick")
		Field.poke(gift.Key)
	end
	HudController:LockCandy(true)
	local ok, result = pcall(function()
		return collect:InvokeServer(gift.Key)
	end)
	if ok and type(result) == "table" and result.ok then
		HudController:HoldCandy(tonumber(result.gift.candy) or 0)
	end
	HudController:LockCandy(false)
	if ok and type(result) == "table" and result.ok then
		open(result.gift, Field.pick(gift.Key))
	elseif ok and type(result) == "table" and result.reason == "NoGift" then
		Field.pick(gift.Key) -- déjà pris : le serveur ne le donnera plus
	else
		task.wait(Gifts.Open.Retry) -- souvent, le serveur ne le voit pas encore arrivé
	end
	asking = false
end

-- Les cadeaux du couloir attendent que le joueur soit rentré et libre
local function serve()
	while true do
		task.wait(Gifts.Open.Check)
		if #waiting > 0 and not asking and canOpen(waiting[1]) then
			local cut = (tonumber(waiting[1].candy) or 0) > 0
			task.wait(if cut then Gifts.Open.Cut else Gifts.Open.After) -- il voit d'abord sa prise
			if canOpen(waiting[1]) then
				freeSince = 0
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
		if key == "TutorialStep" or key == "Range" then
			refresh()
		end
	end)
	Field.Caught:Connect(queue)
	Field.Landed:Connect(function()
		SoundController:Play("gift_land")
	end)
	Net.event("GiftCaught").OnClientEvent:Connect(queue)
	RunService.RenderStepped:Connect(function()
		if Field.count() > 0 then
			Field.step(Workspace:GetServerTimeNow(), SleighController:IsPlaying())
		end
	end)
	refresh()
	serve()
end

return GiftController
