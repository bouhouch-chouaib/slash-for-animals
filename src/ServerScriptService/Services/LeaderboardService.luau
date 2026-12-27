--!strict
-- Classements du lobby (doc 02 §14) : top mondial de l'argent gagné, de la Range et de la prise la plus rare. Les valeurs
-- viennent des sauvegardes (DataService) et sont gardées dans un OrderedDataStore par panneau. Chaque panneau est publié
-- en JSON dans un attribut du dossier ReplicatedStorage.Leaderboards, lu par LeaderboardController :
--   { Top = { {UserId, Name, Value} }, Here = { [userId] = {Rank?, Value} } }

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local UserService = game:GetService("UserService")

local Config = require(ReplicatedStorage.Config.Leaderboards)
local LeaderboardMath = require(ReplicatedStorage.Shared.LeaderboardMath)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Testers = require(ReplicatedStorage.Shared.Testers)
local DataService = require(ServerScriptService.Services.DataService)

type Values = { [string]: number }

local LeaderboardService = {}

LeaderboardService.Ranked = Signal.new() -- (player) : sa meilleure place mondiale vient de changer (AwardService : badge)

local folder: Folder
local saved: { [string]: { LeaderboardMath.Entry } } = {} -- dernier classement mondial lu, par panneau
local latest: { [Player]: Values } = {} -- dernières valeurs vues : la sauvegarde est déjà fermée quand un joueur part
local written: { [number]: Values } = {} -- dernières valeurs enregistrées : on n'écrit que ce qui a changé
local best: { [Player]: number } = {} -- meilleure place de chaque joueur présent, tous panneaux confondus
local names: { [number]: string } = {}
local warned = false

local function valuesOf(player: Player): Values?
	local data = DataService:GetData(player)
	if not data then
		return nil
	end
	return { Cash = data.Stats.TotalEarned, Range = data.Range, Catch = data.Stats.BestOneIn }
end

-- Le store d'un panneau (nil dans une place non publiée : seuls les joueurs présents sont alors classés)
local function storeOf(board: Config.Board): OrderedDataStore?
	local ok, store = pcall(function()
		return DataStoreService:GetOrderedDataStore(board.Store)
	end)
	return if ok then store else nil
end

local function failed(what: string, problem: any)
	-- Une panne des DataStores dure : un seul avertissement par serveur, et aucun dans Studio
	if not warned and not RunService:IsStudio() then
		warned = true
		warn(`[LeaderboardService] {what} : {problem}`)
	end
end

-- Les comptes qui ont les commandes de test ne sont jamais enregistrés (dans Studio, c'est tout le monde)
local function save(player: Player, values: Values)
	if Testers.allowed(player) then
		return
	end
	local before = written[player.UserId] or {}
	written[player.UserId] = before
	for _, board in Config.List do
		local value = values[board.Id]
		if value > 0 and value ~= before[board.Id] then
			local store = storeOf(board)
			local ok, problem = pcall(function()
				if store then
					store:SetAsync(tostring(player.UserId), LeaderboardMath.encode(value))
				end
			end)
			if ok then
				before[board.Id] = value
			else
				failed("enregistrement", problem)
			end
		end
	end
end

local function readNames(entries: { LeaderboardMath.Entry })
	local missing = {}
	for index = 1, math.min(#entries, Config.Shown) do
		if not names[entries[index].UserId] then
			table.insert(missing, entries[index].UserId)
		end
	end
	if #missing == 0 then
		return
	end
	local ok, infos = pcall(function()
		return UserService:GetUserInfosByUserIdsAsync(missing)
	end)
	if ok then
		for _, info in infos do
			names[info.Id] = info.DisplayName
		end
	end
end

local function read(board: Config.Board)
	local store = storeOf(board)
	if not store then
		return
	end
	local ok, result = pcall(function()
		return store:GetSortedAsync(false, Config.Ranked):GetCurrentPage()
	end)
	if not ok then
		failed("lecture", result)
		return
	end
	local entries = {}
	for _, item in result do
		local userId = tonumber(item.key)
		if userId then
			table.insert(entries, { UserId = userId, Value = LeaderboardMath.decode(item.value) })
		end
	end
	readNames(entries)
	saved[board.Id] = entries
end

local function publish()
	for _, player in Players:GetPlayers() do
		local values = valuesOf(player)
		if values then
			latest[player] = values
			names[player.UserId] = player.DisplayName
		end
	end
	local ranks: { [Player]: number } = {}
	for _, board in Config.List do
		local live = {}
		for player, values in latest do
			table.insert(live, { UserId = player.UserId, Value = values[board.Id] })
		end
		local all = LeaderboardMath.merge(saved[board.Id] or {}, live)
		local top = {}
		for index = 1, math.min(#all, Config.Shown) do
			local entry = all[index]
			table.insert(top, { UserId = entry.UserId, Name = names[entry.UserId] or "", Value = entry.Value })
		end
		local here = {}
		for player in latest do
			local place = LeaderboardMath.place(all, player.UserId, Config.Ranked)
			here[tostring(player.UserId)] = place
			-- Pas avant d'avoir lu le classement mondial : seul sur son serveur, tout le monde serait premier
			if saved[board.Id] and place.Rank and not Testers.allowed(player) then
				ranks[player] = math.min(ranks[player] or place.Rank, place.Rank)
			end
		end
		-- Un attribut inchangé n'est pas renvoyé aux clients
		folder:SetAttribute(board.Id, HttpService:JSONEncode({ Top = top, Here = here }))
	end
	local before = best
	best = ranks
	for player, rank in ranks do
		if before[player] ~= rank then
			LeaderboardService.Ranked:Fire(player)
		end
	end
end

-- Meilleure place mondiale du joueur ; nil : pas classé, pas encore lue, ou compte de test
function LeaderboardService:BestRank(player: Player): number?
	return best[player]
end

function LeaderboardService:Init()
	folder = Instance.new("Folder")
	folder.Name = Config.Folder
	folder.Parent = ReplicatedStorage
end

function LeaderboardService:Start()
	DataService.ProfileLoaded:Connect(publish)
	Players.PlayerRemoving:Connect(function(player)
		local values = latest[player]
		latest[player] = nil
		best[player] = nil
		if values then
			save(player, values)
		end
		written[player.UserId] = nil
	end)

	task.spawn(function()
		while true do
			for player, values in table.clone(latest) do
				if player.Parent == Players then
					save(player, values)
				end
			end
			for _, board in Config.List do
				read(board)
			end
			publish()
			task.wait(Config.Refresh)
		end
	end)
	while true do
		task.wait(Config.Live)
		publish()
	end
end

return LeaderboardService
