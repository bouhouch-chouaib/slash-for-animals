--!strict
-- Animaux mystère chez le joueur (doc 02 §14) : lit l'état publié par MysteryService (attributs du Workspace), fait
-- surgir l'animal dans le couloir (AmbientController) et l'annonce : l'écran saute, puis un message « ¿¿¿ » qui dit
-- dans quel biome, mais pas lequel c'est. Pendant une scène, l'annonce attend ; elle se perd s'il est parti entre-temps.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Mystery = require(ReplicatedStorage.Config.Mystery)
local Theme = require(ReplicatedStorage.Config.Theme)
local Zones = require(ReplicatedStorage.Config.Zones)
local Strings = require(ReplicatedStorage.Shared.Strings)
local AmbientController = require(script.Parent.AmbientController)
local DataController = require(script.Parent.DataController)
local LightingController = require(script.Parent.LightingController)
local SoundController = require(script.Parent.SoundController)
local UIController = require(script.Parent.UIController)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local MysteryMark = require(UI:WaitForChild("MysteryMark"))
local UIKit = require(UI:WaitForChild("UIKit"))

local RETRY = 0.25 -- une annonce retenue par une scène réessaie toutes les … (secondes)
local MIN_LEFT = 4 -- plus d'annonce s'il part avant ce temps (secondes)
local JOLT = "MysteryJolt"

local MysteryController = {}

local guest: string? = nil
local place: string? = nil -- son biome

local function busy(): boolean
	return UIController:IsBusy() or LightingController:HasMood() or DataController:InTutorial()
end

-- L'écran saute : des bandes de couleur à des hauteurs au hasard, et un sursaut de la caméra si c'est celle du jeu
local function breakScreen()
	local cfg = Mystery.Screen
	local rng = Random.new()
	local gui = Instance.new("ScreenGui")
	gui.Name = "MysteryScreen"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = Theme.Mystery.ScreenOrder
	local bars: { Frame } = {}
	for index = 1, cfg.Bars do
		local bar = Instance.new("Frame")
		bar.BorderSizePixel = 0
		bar.BackgroundColor3 = Color3.fromHex(cfg.Colors[(index - 1) % #cfg.Colors + 1])
		bar.Parent = gui
		bars[index] = bar
	end
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local jolt = Vector3.zero
	RunService:BindToRenderStep(JOLT, Enum.RenderPriority.Last.Value, function()
		local camera = Workspace.CurrentCamera
		if camera and camera.CameraType == Enum.CameraType.Custom then
			camera.CFrame *= CFrame.new(jolt)
		end
	end)
	local stopAt = os.clock() + cfg.Seconds
	while os.clock() < stopAt do
		local force = (stopAt - os.clock()) / cfg.Seconds
		jolt = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.3, 0.3), 0) * cfg.Jolt * force
		for _, bar in bars do
			local width = rng:NextNumber(cfg.Width[1], cfg.Width[2])
			bar.Visible = rng:NextNumber() < 0.35 + 0.5 * force
			bar.Size = UDim2.fromScale(width, rng:NextNumber(cfg.Height[1], cfg.Height[2]))
			bar.Position = UDim2.fromScale(rng:NextNumber(0, 1 - width), rng:NextNumber(0, 1))
			bar.BackgroundTransparency = rng:NextNumber(cfg.Transparency[1], cfg.Transparency[2])
		end
		task.wait(cfg.Frame)
	end
	RunService:UnbindFromRenderStep(JOLT)
	gui:Destroy()
end

local function announce(id: string, zoneId: string, ends: number)
	local function left(): number
		return ends - Workspace:GetServerTimeNow()
	end
	while busy() do
		if guest ~= id or place ~= zoneId or left() < MIN_LEFT then
			return
		end
		task.wait(RETRY)
	end
	if guest ~= id or place ~= zoneId or left() < MIN_LEFT then
		return
	end
	SoundController:Play("mystery_guest")
	task.spawn(breakScreen)
	UIKit.Toast(Strings.get("Mystery.Guest", { zone = Strings.get(`Zone.{zoneId}`) }), "Mystery", {
		Detail = Strings.get("Mystery.GuestLeft", { n = math.ceil(left()) }),
		Stay = Theme.Mystery.Guest.Stay,
		IconSize = Theme.Mystery.Guest.Size,
		Draw = function(parent: Instance, size: number)
			MysteryMark.build(size).Parent = parent
		end,
	})
end

local function read()
	local id = Workspace:GetAttribute("MysteryGuest")
	local now = if type(id) == "string" and Mystery.ById[id] then id else nil
	local at = Workspace:GetAttribute("MysteryGuestZone")
	local zoneId = if type(at) == "string" and Zones.ById[at] then at else Zones.List[1].Id
	if now == guest and (now == nil or zoneId == place) then
		return
	end
	guest, place = now, zoneId
	local startAt = tonumber(Workspace:GetAttribute("MysteryGuestAt")) or 0
	local endAt = tonumber(Workspace:GetAttribute("MysteryGuestUntil")) or 0
	AmbientController:SetGuest(Mystery.Id, now, startAt, endAt, zoneId)
	if now then
		task.spawn(announce, now, zoneId, tonumber(Workspace:GetAttribute("MysteryGuestUntil")) or 0)
	end
end

function MysteryController:Start()
	read()
	Workspace:GetAttributeChangedSignal("MysteryGuest"):Connect(read)
end

return MysteryController
