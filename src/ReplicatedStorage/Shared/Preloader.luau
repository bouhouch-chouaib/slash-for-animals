--!strict
-- Seul endroit du client qui charge d'avance images, sons et modèles (ordre et débit : Config/Loading).
-- Avant, chaque contrôleur lançait sa liste à l'arrivée : des milliers de téléchargements en même temps, et le
-- décor, l'interface et les animaux affichés attendaient derrière ceux qui ne servaient que bien plus tard.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Loading = require(ReplicatedStorage.Config.Loading)
local LoadQueue = require(script.Parent.LoadQueue)

export type Ticket = LoadQueue.Ticket

local Preloader = {}

local queue = LoadQueue.new()
local workers = 0
local born = os.clock()
local lobbyReady = false

local function load(items: { any })
	local ok, problem = pcall(function()
		ContentProvider:PreloadAsync(items)
	end)
	if not ok then
		warn(`[Preloader] {problem}`)
	end
end

-- Le lobby est prêt (LobbyController), ou il a eu tout le temps prévu : la suite peut se charger
function Preloader.opened(): boolean
	return lobbyReady or os.clock() - born >= Loading.LobbySeconds
end

function Preloader.open()
	lobbyReady = true
end

-- Attend le tour du prochain lot : le lobby d'abord, puis ce que le jeu affiche. Une demande plus pressée arrivée
-- entre-temps n'attend pas
local function giveWay()
	local since = os.clock()
	while true do
		local order = queue:Peek()
		if not order then
			return
		end
		local held = order > Loading.FirstOrders and not Preloader.opened()
		local limit = Loading.QueueLimit[order]
		local busy = limit ~= nil
			and ContentProvider.RequestQueueSize >= limit
			and os.clock() - since < Loading.PatienceSeconds
		if not held and not busy then
			return
		end
		task.wait(Loading.PollSeconds)
	end
end

local function work()
	while queue:Peek() do
		giveWay()
		local ticket, batch = queue:Take(Loading.Batch)
		if ticket then
			load(batch)
			queue:Finish(ticket)
		end
	end
	workers -= 1
end

-- Met `items` (instances ou « rbxassetid://… ») dans la file. `Ticket.Done` : tout est chargé
function Preloader.add(order: number, items: { any }): Ticket
	local ticket = queue:Add(order, items)
	if not ticket.Done and workers < Loading.Workers then
		workers += 1
		task.spawn(work)
	end
	return ticket
end

function Preloader.promote(ticket: Ticket, order: number)
	queue:Promote(ticket, order)
end

-- Charge tout de suite, sans faire la queue : ce que la scène en cours va montrer
function Preloader.now(items: { any })
	task.spawn(load, items)
end

return Preloader
