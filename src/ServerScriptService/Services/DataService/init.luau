--!strict
-- Sauvegarde des joueurs avec ProfileStore (session locking). Seul module qui touche aux DataStores.
-- Les autres services lisent avec GetData et écrivent avec Set / Increment / Update / Replicate,
-- pour que chaque changement parte aussi au client (Remote DataChanged).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local ProfileStore = require(ServerScriptService.ServerPackages.ProfileStore)
local Net = require(ReplicatedStorage.Shared.Net)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Types = require(ReplicatedStorage.Shared.Types)
local Template = require(script.Template)

-- Changer ce nom repart de zéro pour tout le monde : ne le modifier qu'en connaissance de cause.
-- v2 (12 déc.) : remise à zéro générale avec les nouveaux seuils de Range ; les anciennes sauvegardes
-- restent intactes sous « PlayerData_v1 »
local STORE_NAME = "PlayerData_v2"
local LOAD_TIMEOUT = 30
local SAVE_RETRY = 10
local SAVE_TIMEOUT = 60

type PlayerData = Types.PlayerData

local DataService = {}

DataService.ProfileLoaded = Signal.new() -- (player, data)
DataService.Changed = Signal.new() -- (player, key, value)

local store: any
local profiles: { [Player]: any } = {}
-- Essais (/tutorial) : une sauvegarde neuve, en mémoire, montrée à la place de la vraie jusqu'au départ du joueur
local trials: { [Player]: PlayerData } = {}
local dataChanged: RemoteEvent
local onMessage: ((player: Player, message: any) -> boolean)? = nil

local function profileKey(userId: number): string
	return `Player_{userId}`
end

local function onPlayerAdded(player: Player)
	local profile = store:StartSessionAsync(profileKey(player.UserId), {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})

	if profile == nil then
		-- Échec ou joueur parti pendant le chargement
		if player.Parent == Players then
			player:Kick(Strings.getFor(player.LocaleId, "Error.DataLoad"))
		end
		return
	end

	profile:AddUserId(player.UserId) -- RGPD
	profile:Reconcile()

	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		trials[player] = nil
		if player.Parent == Players then
			player:Kick(Strings.getFor(player.LocaleId, "Error.SessionEnded"))
		end
	end)

	if player.Parent ~= Players then
		profile:EndSession()
		return
	end

	profiles[player] = profile
	if RunService:IsStudio() then
		local data = profile.Data :: PlayerData
		print(
			`[DataService] {player.Name} chargé · Cash={data.Cash} · Range={data.Range}`
				.. ` · DataStore={ProfileStore.DataStoreState}`
		)
	end
	DataService.ProfileLoaded:Fire(player, profile.Data)

	-- Messages d'autres serveurs (cadeaux) : gardés par ProfileStore jusqu'à ce qu'on dise les avoir traités
	profile:MessageHandler(function(message: any, processed: () -> ())
		-- Pendant un essai, le cadeau attend : il irait dans la sauvegarde qu'on jette
		if trials[player] then
			return
		end
		if profiles[player] == profile and onMessage and onMessage(player, message) then
			processed()
		end
	end)
end

function DataService:Init()
	store = ProfileStore.New(STORE_NAME, Template)
	dataChanged = Net.event("DataChanged")
end

function DataService:Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		local profile = profiles[player]
		if profile then
			profile:EndSession()
		end
	end)

	Net.func("GetPlayerData").OnServerInvoke = function(player: Player)
		return DataService:WaitForData(player)
	end

	if RunService:IsStudio() and ProfileStore.DataStoreState ~= "Access" then
		task.delay(5, function()
			if ProfileStore.DataStoreState ~= "Access" then
				warn(
					"[DataService] Pas d'accès aux DataStores : les données ne seront pas sauvegardées."
						.. " Active « Enable Studio Access to API Services » (Game Settings > Security)."
				)
			end
		end)
	end
end

-- Données du joueur (nil si pas encore chargées). Ne pas modifier sans passer par Set / Replicate.
function DataService:GetData(player: Player): PlayerData?
	local profile = profiles[player]
	return if profile then trials[player] or profile.Data :: PlayerData else nil
end

-- Essai (DebugService) : le joueur repart d'une sauvegarde neuve qui ne sera jamais écrite. La vraie ne bouge plus ;
-- il la retrouve en revenant dans le jeu.
-- `keep` : clés reprises de la sauvegarde en cours (/clip : quêtes, récompenses du jour… pour qu'aucun panneau ne s'ouvre) ;
-- `set` : valeurs imposées (/clip : tutoriel fini).
function DataService:StartTrial(player: Player, keep: { string }?, set: { [string]: any }?)
	local profile = profiles[player]
	if not profile then
		return
	end
	local current = trials[player] or profile.Data
	local function copy(value: any): any
		if type(value) ~= "table" then
			return value
		end
		local new = {}
		for key, item in value do
			new[key] = copy(item)
		end
		return new
	end
	local data = copy(Template)
	for _, key in keep or {} do
		data[key] = copy(current[key])
	end
	for key, value in set or {} do
		data[key] = copy(value)
	end
	trials[player] = data
	-- TutorialStep d'abord : le client se tait avant de voir le reste changer
	self:Replicate(player, "TutorialStep")
	for key in data do
		if key ~= "TutorialStep" then
			self:Replicate(player, key)
		end
	end
	DataService.ProfileLoaded:Fire(player, data)
end

function DataService:OnTrial(player: Player): boolean
	return trials[player] ~= nil
end

function DataService:IsLoaded(player: Player): boolean
	return profiles[player] ~= nil
end

-- Attend le chargement (nil si le joueur part ou si c'est trop long)
function DataService:WaitForData(player: Player): PlayerData?
	local deadline = os.clock() + LOAD_TIMEOUT
	while player.Parent == Players and os.clock() < deadline do
		local data = self:GetData(player)
		if data then
			return data
		end
		task.wait(0.1)
	end
	return nil
end

-- Qui traite les messages reçus d'autres serveurs ; `handler` rend vrai quand c'est fait. À appeler dans un Init.
function DataService:OnMessage(handler: (player: Player, message: any) -> boolean)
	onMessage = handler
end

-- Envoie un message à la sauvegarde d'un joueur, où qu'il soit, même hors ligne. Attend la réponse.
function DataService:SendMessage(userId: number, message: any): boolean
	local ok, sent = pcall(function()
		return store:MessageAsync(profileKey(userId), message)
	end)
	return ok and sent == true
end

-- Enregistre tout de suite (achat)
function DataService:Save(player: Player)
	local profile = profiles[player]
	if profile then
		profile:Save()
	end
end

-- Attend que la sauvegarde écrite contienne ce que cherche `isSaved`. Faux si elle n'a pas pu l'être.
function DataService:WaitForSave(player: Player, isSaved: (saved: PlayerData) -> boolean): boolean
	local profile = profiles[player]
	if not profile then
		return false
	end
	local limit, retryAt = os.clock() + SAVE_TIMEOUT, 0
	while not isSaved(profile.LastSavedData) and profile:IsActive() and os.clock() < limit do
		if os.clock() >= retryAt then
			retryAt = os.clock() + SAVE_RETRY
			profile:Save()
		end
		task.wait(0.2)
	end
	return isSaved(profile.LastSavedData)
end

-- Renvoie la valeur d'une clé au client et prévient les autres services
function DataService:Replicate(player: Player, key: string)
	local data = self:GetData(player)
	if not data then
		return
	end
	local value = (data :: any)[key]
	dataChanged:FireClient(player, key, value)
	DataService.Changed:Fire(player, key, value)
end

function DataService:Set(player: Player, key: string, value: any)
	local data = self:GetData(player)
	assert(data, `Données non chargées pour {player.Name}`)
	assert((Template :: any)[key] ~= nil, `Clé de sauvegarde inconnue : {key}`)
	local writable = data :: any
	writable[key] = value
	self:Replicate(player, key)
end

function DataService:Update(player: Player, key: string, transform: (any) -> any)
	local data = self:GetData(player)
	assert(data, `Données non chargées pour {player.Name}`)
	self:Set(player, key, transform((data :: any)[key]))
end

function DataService:Increment(player: Player, key: string, delta: number): number
	local data = self:GetData(player)
	assert(data, `Données non chargées pour {player.Name}`)
	local current = (data :: any)[key]
	assert(type(current) == "number", `{key} n'est pas un nombre`)
	local new = current + delta
	self:Set(player, key, new)
	return new
end

return DataService
