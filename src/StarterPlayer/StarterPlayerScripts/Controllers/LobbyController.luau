--!strict
-- Le lobby d'abord (doc 06 §5) : à l'arrivée, charge les modèles et images du hub à mesure que ses pièces arrivent
-- (streaming), les plus proches en premier. Quand il est complet, ouvre la suite du chargement (Shared/Preloader) et
-- prévient le serveur, qui envoie alors les biomes lointains (StreamingService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Loading = require(ReplicatedStorage.Config.Loading)
local Net = require(ReplicatedStorage.Shared.Net)
local Preloader = require(ReplicatedStorage.Shared.Preloader)

local LobbyController = {}

type Found = { Item: any, Away: number }

-- Ce que charge cette pièce : une clé par modèle ou image, et la pièce (ou l'image) à donner à PreloadAsync
local function assetOf(instance: Instance): (string?, any)
	if instance:IsA("MeshPart") then
		return instance.MeshId .. instance.TextureID, instance
	elseif instance:IsA("Decal") then
		return instance.Texture, instance.Texture
	elseif instance:IsA("ImageLabel") then
		return instance.Image, instance.Image
	end
	return nil, nil
end

local function eye(): Vector3
	local character = Players.LocalPlayer.Character
	local camera = Workspace.CurrentCamera
	return if character then character:GetPivot().Position elseif camera then camera.CFrame.Position else Vector3.zero
end

local function loadLobby()
	local started = os.clock()
	local hub = Workspace:WaitForChild("Hub", Loading.LobbySeconds)
	local known: { [string]: boolean } = {}
	local tickets: { Preloader.Ticket } = {}
	local pieces, changedAt = 0, os.clock()

	local function scan(root: Instance)
		local from = eye()
		local all = root:GetDescendants()
		local fresh: { Found } = {}
		for _, instance in all do
			local key, item = assetOf(instance)
			if key and key ~= "" and not known[key] then
				known[key] = true
				local part = if instance:IsA("BasePart")
					then instance
					else instance:FindFirstAncestorWhichIsA("BasePart")
				table.insert(fresh, { Item = item, Away = if part then (part.Position - from).Magnitude else 0 })
			end
		end
		if #all ~= pieces then
			pieces, changedAt = #all, os.clock()
		end
		if #fresh > 0 then
			table.sort(fresh, function(a, b)
				return a.Away < b.Away
			end)
			local items = {}
			for _, found in fresh do
				table.insert(items, found.Item)
			end
			table.insert(tickets, Preloader.add(Loading.Order.Lobby, items))
		end
	end

	local function ready(): boolean
		for _, ticket in tickets do
			if not ticket.Done then
				return false
			end
		end
		return #tickets > 0 and os.clock() - changedAt >= Loading.SettleSeconds
	end

	while hub and os.clock() - started < Loading.LobbySeconds do
		scan(hub)
		if ready() then
			break
		end
		task.wait(Loading.ScanSeconds)
	end
end

function LobbyController:Start()
	local ok, problem = pcall(loadLobby)
	if not ok then
		warn(`[LobbyController] {problem}`)
	end
	Preloader.open()
	Net.event("LobbyReady"):FireServer()
end

return LobbyController
