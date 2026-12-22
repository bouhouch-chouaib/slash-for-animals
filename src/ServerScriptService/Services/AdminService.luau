--!strict
-- « Admin abuse » (doc 02 §14, Config/AdminAbuse) : le créateur offre des choses à tout le serveur depuis le chat.
--   /all cash [minutes]            chacun reçoit ce que SA base gagne en tant de minutes
--   /all berry <baie> [nombre]     des baies de chance
--   /all boost [minutes]           x2 Range
--   /luck [multiplicateur] [min]   mutations et grandes tailles plus fréquentes pour tous (off : arrête)
--   /say <texte>                   message en grand, filtré par Roblox
--   /rain [nombre]                 animaux mystère et rares de la météo à la chaîne (off : arrête)
--   /global <commande sans « / »>  la même chose dans tous les serveurs ; aussi « weather … » et « mystery … »
-- DebugService enregistre ces commandes et vérifie qui les tape. Les clients montrent tout avec AdminController.

local HttpService = game:GetService("HttpService")
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local TextService = game:GetService("TextService")

local AdminAbuse = require(ReplicatedStorage.Config.AdminAbuse)
local Berries = require(ReplicatedStorage.Config.Berries)
local Mystery = require(ReplicatedStorage.Config.Mystery)
local Weather = require(ReplicatedStorage.Config.Weather)
local AdminMath = require(ReplicatedStorage.Shared.AdminMath)
local Net = require(ReplicatedStorage.Shared.Net)
local BerryService = require(ServerScriptService.Services.BerryService)
local BonusService = require(ServerScriptService.Services.BonusService)
local CaptureService = require(ServerScriptService.Services.CaptureService)
local DataService = require(ServerScriptService.Services.DataService)
local MysteryService = require(ServerScriptService.Services.MysteryService)
local PlotService = require(ServerScriptService.Services.PlotService)
local WeatherService = require(ServerScriptService.Services.WeatherService)

local SUBSCRIBE_TRIES = 5
local MAX_NAME = 60 -- nom d'admin reçu d'un autre serveur (octets)
local MAX_TEXT = 1000 -- texte filtré reçu d'un autre serveur (octets)
local TABLES = { Admin = AdminAbuse, Berries = Berries.ById, Weather = Weather.ById, Mystery = Mystery.ById }

local AdminService = {}

local notify: RemoteEvent
local show: RemoteEvent
local server = HttpService:GenerateGUID(false) -- pour ignorer ses propres messages
local rain = 0 -- numéro de la pluie en cours : une nouvelle arrête l'ancienne
local lastSay = -math.huge

local rares: { string } = {} -- animaux rares de la météo
for _, event in Weather.List do
	for _, guest in event.Guests do
		if guest.Rare then
			table.insert(rares, guest.Id)
		end
	end
end

local function reply(player: Player, key: string, vars: { [string]: any }?)
	notify:FireClient(player, { key = key, vars = vars })
end

local function startRain(count: number, by: string)
	rain += 1
	local mine = rain
	task.spawn(function()
		for wave = 1, count do
			if rain ~= mine then
				return
			end
			MysteryService:Call()
			-- Refusé tant que le rare d'avant est encore là : il revient à une vague suivante
			WeatherService:Recall(rares[(wave - 1) % #rares + 1], by)
			task.wait(AdminAbuse.Rain.Every)
		end
	end)
end

-- Exécute un ordre dans ce serveur. `text` : le message déjà filtré
local function run(order: AdminMath.Order, by: string, text: string?)
	if order.Kind == "Cash" then
		for _, player in Players:GetPlayers() do
			local data = DataService:GetData(player)
			if data then
				local cash = AdminMath.gift(PlotService:IncomeOf(player, data), order.Minutes, AdminAbuse.Cash.Min)
				DataService:Increment(player, "Cash", cash)
				show:FireClient(player, { kind = "Cash", by = by, cash = cash })
			end
		end
	elseif order.Kind == "Berry" then
		for _, player in Players:GetPlayers() do
			if DataService:IsLoaded(player) then
				BerryService:Give(player, order.Id, order.Count)
				show:FireClient(player, { kind = "Berry", by = by, id = order.Id, count = order.Count })
			end
		end
	elseif order.Kind == "Boost" then
		for _, player in Players:GetPlayers() do
			if DataService:IsLoaded(player) then
				BonusService:AddBoost(player, order.Minutes * 60)
				show:FireClient(player, { kind = "Boost", by = by, minutes = order.Minutes })
			end
		end
	elseif order.Kind == "Luck" then
		CaptureService:SetLuck(order.Mult, order.Minutes * 60)
		if order.Mult > 1 then
			show:FireAllClients({ kind = "Luck", by = by, mult = order.Mult, minutes = order.Minutes })
		end
	elseif order.Kind == "Say" then
		if text then
			show:FireAllClients({ kind = "Say", by = by, text = text })
		end
	elseif order.Kind == "Rain" then
		startRain(order.Count, by)
		if order.Count > 0 then
			show:FireAllClients({ kind = "Rain", by = by })
		end
	elseif order.Kind == "Weather" then
		WeatherService:Force(if order.Id ~= "" then order.Id else nil)
	elseif order.Kind == "Mystery" then
		MysteryService:Call(if order.Id ~= "" then order.Id else nil)
	end
end

-- Texte montrable à tout le monde ; nil si Roblox n'a pas pu le vérifier : on ne montre alors rien
local function filter(player: Player, text: string): string?
	local ok, result = pcall(function()
		return TextService:FilterStringAsync(text, player.UserId):GetNonChatStringForBroadcastAsync()
	end)
	return if ok and type(result) == "string" and result ~= "" then result else nil
end

-- Commande tapée par le créateur (droits déjà vérifiés par DebugService)
function AdminService:Order(player: Player, verb: string, words: { string }, everywhere: boolean)
	local order = AdminMath.parse(verb, words, TABLES)
	if not order then
		reply(player, if everywhere then "Debug.BadGlobal" else `Debug.BadOrder.{verb}`)
		return
	end
	local text: string? = nil
	if order.Kind == "Say" then
		local left = lastSay + AdminAbuse.Say.Every - os.clock()
		if left > 0 then
			reply(player, "Debug.SayWait", { n = math.ceil(left) })
			return
		end
		lastSay = os.clock()
		text = filter(player, order.Text)
		if not text then
			reply(player, "Debug.SayFailed")
			return
		end
	end
	local by = player.DisplayName
	run(order, by, text)
	if not everywhere then
		return
	end
	if RunService:IsStudio() then
		reply(player, "Debug.GlobalStudio") -- un essai ne doit jamais toucher les vrais serveurs
		return
	end
	local ok, problem = pcall(function()
		-- Le texte d'origine ne part pas : seulement sa version filtrée
		MessagingService:PublishAsync(AdminAbuse.Topic, {
			from = server,
			by = by,
			verb = verb,
			words = if text then { "-" } else words,
			text = text,
		})
	end)
	if not ok then
		warn(`[AdminService] /global : {problem}`)
	end
	reply(player, if ok then "Debug.GlobalSent" else "Debug.GlobalFailed")
end

-- Ordre venu d'un autre serveur
local function receive(message: any)
	local data = if type(message) == "table" then message.Data else nil
	if type(data) ~= "table" or data.from == server then
		return
	end
	local by, text = data.by, data.text
	if type(data.verb) ~= "string" or type(data.words) ~= "table" or type(by) ~= "string" or #by > MAX_NAME then
		return
	end
	for _, word in data.words do
		if type(word) ~= "string" then
			return
		end
	end
	if text ~= nil and (type(text) ~= "string" or #text > MAX_TEXT) then
		return
	end
	local order = AdminMath.parse(data.verb, data.words, TABLES)
	if order then
		run(order, by, text)
	end
end

function AdminService:Init()
	notify = Net.event("Notify")
	show = Net.event("AdminEvent")
end

function AdminService:Start()
	if RunService:IsStudio() then
		return
	end
	for try = 1, SUBSCRIBE_TRIES do
		local ok, problem = pcall(function()
			MessagingService:SubscribeAsync(AdminAbuse.Topic, receive)
		end)
		if ok then
			return
		end
		warn(`[AdminService] abonnement {try}/{SUBSCRIBE_TRIES} : {problem}`)
		task.wait(2 ^ try)
	end
end

return AdminService
