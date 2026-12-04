--!strict
-- Plots (doc 02 §10) : un plot par joueur, animaux posés sur ses emplacements, revenu chaque
-- seconde, revente. Le serveur décide de tout ; le client affiche (PlotController) à partir des
-- attributs posés sur le plot (OwnerUserId, OwnerName, Income) et sur les animaux.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Animals = require(ReplicatedStorage.Config.Animals)
local PlotConfig = require(ReplicatedStorage.Config.Plot)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local World = require(ReplicatedStorage.Config.World)
local Net = require(ReplicatedStorage.Shared.Net)
local PlotMath = require(ReplicatedStorage.Shared.PlotMath)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Types = require(ReplicatedStorage.Shared.Types)
local DataService = require(ServerScriptService.Services.DataService)
local AnimalModel = require(script.AnimalModel)

export type Plot = {
	Index: number,
	Model: Model,
	CFrame: CFrame, -- centre du plot au sol ; -Z local = portillon, vers le canyon
	Slots: { [number]: BasePart },
	DummySpot: BasePart,
	DummySign: Model,
	Animals: Folder,
	Owner: Player?,
	Income: number,
}

type Result = { ok: boolean, reason: string?, [string]: any }

local UID_MAX_LENGTH = 16

local PlotService = {}

PlotService.PlotAssigned = Signal.new() -- (player, plot)
PlotService.PlotReleased = Signal.new() -- (player, plot)

local plots: { Plot } = {}
local plotOf: { [Player]: Plot } = {}

local function fail(reason: string): Result
	return { ok = false, reason = reason }
end

local function loadPlots()
	local hub = workspace:FindFirstChild("Hub")
	local folder = hub and hub:FindFirstChild("Plots")
	assert(folder, "Workspace.Hub.Plots introuvable : lancer WorldBuilder.build() en mode édition")

	for index = 1, World.Hub.PlotCount do
		local model = folder:FindFirstChild(`Plot_{index}`)
		assert(model and model:IsA("Model"), `Plot_{index} introuvable`)
		local floor = model.PrimaryPart
		local dummySpot = model:FindFirstChild("DummySpot")
		local dummySign = model:FindFirstChild("DummySign")
		local slotFolder = model:FindFirstChild("Slots")
		assert(floor and slotFolder, `Plot_{index} incomplet`)
		assert(dummySpot and dummySpot:IsA("BasePart"), `Plot_{index}.DummySpot introuvable`)
		assert(dummySign and dummySign:IsA("Model"), `Plot_{index}.DummySign introuvable`)

		local slots: { [number]: BasePart } = {}
		for _, slot in slotFolder:GetChildren() do
			local slotIndex = slot:GetAttribute("SlotIndex")
			if slot:IsA("BasePart") and type(slotIndex) == "number" then
				slots[slotIndex] = slot
			end
		end

		local animals = Instance.new("Folder")
		animals.Name = "Animals"
		animals.Parent = model

		-- Sol du plot : le dessus du Floor
		local ground = floor.CFrame * CFrame.new(0, -floor.Size.Y / 2, 0)
		model:SetAttribute("OwnerUserId", 0)
		model:SetAttribute("OwnerName", "")
		model:SetAttribute("Income", 0)
		CollectionService:AddTag(model, World.Tags.Plot)

		plots[index] = {
			Index = index,
			Model = model,
			CFrame = ground,
			Slots = slots,
			DummySpot = dummySpot,
			DummySign = dummySign,
			Animals = animals,
			Owner = nil,
			Income = 0,
		}
	end
end

-- Devant le portillon, face au canyon
local function spawnCFrame(plot: Plot): CFrame
	local hub = World.Hub
	return plot.CFrame * CFrame.new(0, 3, -hub.PlotSize / 2 - hub.PlotSpawnFront)
end

local function placeCharacter(player: Player, character: Model)
	local plot = plotOf[player]
	if not plot then
		return
	end
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if not root or not root:IsA("BasePart") then
		return
	end
	task.wait() -- laisse Roblox poser le personnage sur le SpawnLocation avant de le déplacer
	if character.Parent and plotOf[player] == plot then
		root.CFrame = spawnCFrame(plot)
	end
end

-- Recrée les modèles des animaux posés et recalcule le revenu du plot
local function sync(player: Player)
	local plot = plotOf[player]
	local data = DataService:GetData(player)
	if not plot or not data then
		return
	end

	local wanted: { [string]: Types.AnimalRecord } = {}
	for uid, record in data.Animals do
		if record.Placed and record.Slot and plot.Slots[record.Slot] then
			wanted[uid] = record
		end
	end

	for _, model in plot.Animals:GetChildren() do
		local uid = model:GetAttribute("Uid")
		local record = if type(uid) == "string" then wanted[uid] else nil
		if record and model:GetAttribute("Slot") == record.Slot then
			wanted[uid :: string] = nil -- déjà au bon endroit
		else
			model:Destroy()
		end
	end

	for uid, record in wanted do
		local slot = plot.Slots[record.Slot :: number]
		local income = PlotMath.animalIncome(record, Animals, Rolls)
		-- Sur l'emplacement, tourné vers le portillon
		local pivot = CFrame.new(slot.Position + Vector3.new(0, slot.Size.Y / 2, 0)) * plot.CFrame.Rotation
		local model = AnimalModel.build(uid, record, income, pivot)
		model:SetAttribute("Slot", record.Slot)
		CollectionService:AddTag(model, World.Tags.PlotAnimal)
		model.Parent = plot.Animals
	end

	plot.Income = PlotMath.totalIncome(data.Animals, Animals, Rolls)
	plot.Model:SetAttribute("Income", plot.Income)
end

local function assign(player: Player)
	if plotOf[player] then
		return
	end
	for _, plot in plots do
		if plot.Owner == nil then
			plot.Owner = player
			plotOf[player] = plot
			plot.Model:SetAttribute("OwnerUserId", player.UserId)
			plot.Model:SetAttribute("OwnerName", player.DisplayName)
			player:SetAttribute("PlotIndex", plot.Index)
			PlotService.PlotAssigned:Fire(player, plot)
			sync(player)
			return
		end
	end
	warn(`[PlotService] Aucun plot libre pour {player.Name} (serveur prévu pour {World.Hub.PlotCount} joueurs)`)
end

local function release(player: Player)
	local plot = plotOf[player]
	if not plot then
		return
	end
	plotOf[player] = nil
	plot.Owner = nil
	plot.Income = 0
	plot.Animals:ClearAllChildren()
	plot.Model:SetAttribute("OwnerUserId", 0)
	plot.Model:SetAttribute("OwnerName", "")
	plot.Model:SetAttribute("Income", 0)
	PlotService.PlotReleased:Fire(player, plot)
end

local function onPlayerAdded(player: Player)
	assign(player)
	player.CharacterAdded:Connect(function(character)
		placeCharacter(player, character)
	end)
	if player.Character then
		task.spawn(placeCharacter, player, player.Character)
	end
end

-- Animal du joueur d'après un uid reçu du client (nil si l'argument est invalide)
local function ownedAnimal(player: Player, uid: any): (Types.PlayerData?, Types.AnimalRecord?)
	local data = DataService:GetData(player)
	if not data or type(uid) ~= "string" or #uid > UID_MAX_LENGTH then
		return data, nil
	end
	return data, data.Animals[uid]
end

local function commit(player: Player)
	DataService:Replicate(player, "Animals")
	sync(player)
end

-- Où poser le joueur devant son plot, face au canyon (retour du mode Sniper)
function PlotService:SpawnCFrame(player: Player): CFrame?
	local plot = plotOf[player]
	return if plot then spawnCFrame(plot) else nil
end

function PlotService:GetPlot(player: Player): Plot?
	return plotOf[player]
end

-- Ajoute un animal au sac du joueur (pas encore posé). Retourne son uid.
function PlotService:GiveAnimal(player: Player, id: string, mutation: string, size: string, oneIn: number): string?
	local data = DataService:GetData(player)
	if not data or not (Animals.ById[id] and Rolls.MutationById[mutation] and Rolls.SizeById[size]) then
		return nil
	end
	local uid = `a{data.NextAnimalUid}`
	DataService:Set(player, "NextAnimalUid", data.NextAnimalUid + 1)
	data.Animals[uid] = {
		Id = id,
		Mutation = mutation,
		Size = size,
		Placed = false,
		CaughtAt = os.time(),
		OneIn = oneIn,
	}
	commit(player)
	return uid
end

function PlotService:Place(player: Player, uid: any): Result
	local data, record = ownedAnimal(player, uid)
	if not data or not record then
		return fail("UnknownAnimal")
	end
	if not plotOf[player] then
		return fail("NoPlot")
	end
	if record.Placed then
		return fail("AlreadyPlaced")
	end
	local slot = PlotMath.firstFreeSlot(data.Animals, data.PlotSlots)
	if not slot then
		return fail("PlotFull")
	end
	record.Placed = true
	record.Slot = slot
	commit(player)
	return { ok = true, slot = slot }
end

function PlotService:PickUp(player: Player, uid: any): Result
	local data, record = ownedAnimal(player, uid)
	if not data or not record then
		return fail("UnknownAnimal")
	end
	if not record.Placed then
		return fail("NotPlaced")
	end
	record.Placed = false
	record.Slot = nil
	commit(player)
	return { ok = true }
end

function PlotService:Sell(player: Player, uid: any): Result
	local data, record = ownedAnimal(player, uid)
	if not data or not record then
		return fail("UnknownAnimal")
	end
	local price = PlotMath.sellPrice(PlotMath.animalIncome(record, Animals, Rolls), PlotConfig.SellSeconds)
	data.Animals[uid] = nil
	commit(player)
	DataService:Increment(player, "Cash", price)
	return { ok = true, price = price }
end

function PlotService:EquipBest(player: Player): Result
	local data = DataService:GetData(player)
	if not data then
		return fail("NotLoaded")
	end
	if not plotOf[player] then
		return fail("NoPlot")
	end
	local placement = PlotMath.bestPlacement(data.Animals, data.PlotSlots, Animals, Rolls)
	for uid, record in data.Animals do
		local slot = placement[uid]
		record.Placed = slot ~= nil
		record.Slot = slot
	end
	commit(player)
	return { ok = true }
end

function PlotService:Init()
	loadPlots()
end

function PlotService:Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(release)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	DataService.ProfileLoaded:Connect(function(player: Player)
		sync(player)
	end)
	for _, player in Players:GetPlayers() do
		sync(player)
	end

	Net.func("PlaceAnimal").OnServerInvoke = function(player: Player, uid: any)
		return PlotService:Place(player, uid)
	end
	Net.func("PickUpAnimal").OnServerInvoke = function(player: Player, uid: any)
		return PlotService:PickUp(player, uid)
	end
	Net.func("SellAnimal").OnServerInvoke = function(player: Player, uid: any)
		return PlotService:Sell(player, uid)
	end
	Net.func("EquipBest").OnServerInvoke = function(player: Player)
		return PlotService:EquipBest(player)
	end

	-- Revenu : tombe directement dans l'argent à chaque tick (pas de collecte)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < PlotConfig.IncomeTick then
			return
		end
		elapsed -= PlotConfig.IncomeTick
		for player, plot in plotOf do
			local data = DataService:GetData(player)
			if data and plot.Income > 0 then
				local earned = plot.Income * PlotConfig.IncomeTick
				DataService:Increment(player, "Cash", earned)
				-- Compteur de stats : pas répliqué à chaque seconde, le client ne l'affiche pas
				data.Stats.TotalEarned += earned
			end
		end
	end)
end

return PlotService
