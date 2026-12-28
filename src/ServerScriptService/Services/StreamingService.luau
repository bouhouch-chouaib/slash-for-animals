--!strict
-- Envoi des biomes du couloir (doc 06 §5). On doit voir le couloir jusqu'au bout, mais ses 20 biomes envoyés dès
-- l'arrivée passaient devant le lobby. Chaque biome est un modèle « PersistentPerPlayer » : les proches arrivent avec le
-- streaming, et les autres un par un quand le client dit que son lobby est prêt (LobbyReady). Un lancer n'attend pas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Loading = require(ReplicatedStorage.Config.Loading)
local Net = require(ReplicatedStorage.Shared.Net)

type State = { Ready: boolean, Hurry: boolean }

local StreamingService = {}

local zones: { Model } = {} -- du plus proche au plus lointain
local states: { [Player]: State } = {}

local function send(player: Player)
	if states[player] then
		return
	end
	local state: State = { Ready = false, Hurry = false }
	states[player] = state
	local deadline = os.clock() + Loading.ZonesAfterSeconds
	while not state.Ready and os.clock() < deadline do
		task.wait(Loading.PollSeconds)
	end
	for _, zone in zones do
		if states[player] ~= state or not player:IsDescendantOf(Players) then
			return -- parti entre-temps
		end
		zone:AddPersistentPlayer(player)
		if not state.Hurry then
			task.wait(Loading.ZoneEverySeconds)
		end
	end
end

-- Le joueur va lancer : tout le couloir lui part sans attendre
function StreamingService:Hurry(player: Player)
	local state = states[player]
	if state then
		state.Ready = true
		state.Hurry = true
	end
end

function StreamingService:Init()
	local lane = Workspace:FindFirstChild("Lane")
	for _, zone in if lane then lane:GetChildren() else {} do
		if zone:IsA("Model") then
			table.insert(zones, zone)
		end
	end
	table.sort(zones, function(a, b)
		return a.Name < b.Name -- Zone_01_…, Zone_02_…
	end)
	Net.event("LobbyReady").OnServerEvent:Connect(function(player: Player)
		local state = states[player]
		if state then
			state.Ready = true
		end
	end)
end

function StreamingService:Start()
	Players.PlayerAdded:Connect(send)
	for _, player in Players:GetPlayers() do
		task.spawn(send, player)
	end
	-- Roblox retire lui-même le joueur parti de ses modèles ; RemovePersistentPlayer échouait ici (« player isn't in
	-- datamodel »), car il n'est déjà plus dans le jeu
	Players.PlayerRemoving:Connect(function(player: Player)
		states[player] = nil
	end)
end

return StreamingService
