--!strict
-- Bases (doc 02 §10) : une base par joueur, animaux posés (sans place attitrée), revenu chaque seconde, revente,
-- niveaux. Le serveur décide de tout ; le client affiche (PlotController, BaseController) à partir des attributs
-- posés sur le plot (OwnerUserId, OwnerName, Income, CashMult, CashPass, BaseLevel) et sur les animaux.
-- Un animal est soit dans la base (Placed), soit dans le sac. Un animal du sac peut être en main : le joueur le porte
-- au-dessus de sa tête (attribut « Carried » du joueur, dessiné par HoldController) et choisit où le poser.
-- Les animaux posés se promènent chez chaque client (PlotController, Shared/Roam).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Animals = require(ReplicatedStorage.Config.Animals)
local PlotConfig = require(ReplicatedStorage.Config.Plot)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Trails = require(ReplicatedStorage.Config.Trails)
local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local World = require(ReplicatedStorage.Config.World)
local Net = require(ReplicatedStorage.Shared.Net)
local PlotMath = require(ReplicatedStorage.Shared.PlotMath)
local Roam = require(ReplicatedStorage.Shared.Roam)
local Signal = require(ReplicatedStorage.Shared.Signal)
local TrailMath = require(ReplicatedStorage.Shared.TrailMath)
local Types = require(ReplicatedStorage.Shared.Types)
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)
local DataService = require(ServerScriptService.Services.DataService)
local BonusService = require(ServerScriptService.Services.BonusService)
local ShopService = require(ServerScriptService.Services.ShopService)
local AnimalModel = require(script.AnimalModel)
local BaseModel = require(script.BaseModel)

export type Plot = {
	Index: number,
	Model: Model,
	CFrame: CFrame, -- centre du plot au sol ; -Z local = portillon, vers le canyon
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
PlotService.Earned = Signal.new() -- (player, amount) : revenu de la base ou vente
PlotService.Sold = Signal.new() -- (player, count)

local plots: { Plot } = {}
local plotOf: { [Player]: Plot } = {}
local held: { [Player]: string } = {} -- uid de l'animal en main
local rng = Random.new()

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
		assert(floor, `Plot_{index} incomplet`)
		assert(dummySpot and dummySpot:IsA("BasePart"), `Plot_{index}.DummySpot introuvable`)
		assert(dummySign and dummySign:IsA("Model"), `Plot_{index}.DummySign introuvable`)

		local animals = Instance.new("Folder")
		animals.Name = "Animals"
		animals.Parent = model

		-- Sol du plot : le dessus du Floor
		local ground = floor.CFrame * CFrame.new(0, floor.Size.Y / 2, 0)
		model:SetAttribute("OwnerUserId", 0)
		model:SetAttribute("OwnerName", "")
		model:SetAttribute("Income", 0)
		model:SetAttribute("CashMult", 1)
		model:SetAttribute("CashPass", false)
		model:SetAttribute("BaseLevel", 1)
		CollectionService:AddTag(model, World.Tags.Plot)

		plots[index] = {
			Index = index,
			Model = model,
			CFrame = ground,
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

-- Tout premier départ : juste devant la bande de lancement, en face de sa base (Config/Tutorial.SpawnBehind)
local function firstCFrame(plot: Plot): CFrame
	local z = World.Hub.LaunchStrip.Depth + Tutorial.SpawnBehind
	return CFrame.new(plot.CFrame.X, spawnCFrame(plot).Y, z)
end

-- Où apparaît ce joueur
local function startCFrame(player: Player, plot: Plot): CFrame
	local data = DataService:GetData(player)
	local first = data ~= nil and data.TutorialStep == Tutorial.Steps.Hunt
	return if first then firstCFrame(plot) else spawnCFrame(plot)
end

-- Retour de capture : devant le portillon, face à sa base
local function homeCFrame(plot: Plot): CFrame
	local hub = World.Hub
	return plot.CFrame * CFrame.new(0, 3, -hub.PlotSize / 2 - hub.PlotReturnFront) * CFrame.Angles(0, math.pi, 0)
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
		root.CFrame = startCFrame(player, plot)
	end
end

-- Modèle de la base du joueur selon son niveau
local function syncBase(player: Player)
	local plot = plotOf[player]
	local data = DataService:GetData(player)
	if plot and data then
		local level = PlotMath.level(data.PlotSlots, PlotConfig.Levels)
		BaseModel.set(plot.Model, plot.CFrame, level)
		plot.Model:SetAttribute("BaseLevel", level)
	end
end

-- Multiplicateur d'argent du joueur : traînées de l'Index gagnées, pass x2 Argent et flamme du jour
local function cashMult(player: Player, data: Types.PlayerData): number
	return TrailMath.multiplier(data.TrailsUnlocked, Trails.List, "Cash")
		* BonusService:CashMult(player)
		* BonusService:FlameMult(player)
end

-- Revenu des animaux posés, en $/s, multiplicateur compris
function PlotService:IncomeOf(player: Player, data: Types.PlayerData): number
	return PlotMath.totalIncome(data.Animals, Animals, Rolls) * cashMult(player, data)
end

-- Emprise de la base du joueur, selon son niveau
local function yardOf(data: Types.PlayerData): PlotMath.Yard
	return PlotMath.yard(PlotMath.level(data.PlotSlots, PlotConfig.Levels), PlotConfig.Levels)
end

-- Recrée les modèles des animaux posés et recalcule le revenu du plot. `spots` : où poser ceux-là (repère du plot)
local function sync(player: Player, spots: { [string]: Vector3 }?)
	local plot = plotOf[player]
	local data = DataService:GetData(player)
	if not plot or not data then
		return
	end

	local wanted: { [string]: Types.AnimalRecord } = {}
	for uid, record in data.Animals do
		if record.Placed then
			wanted[uid] = record
		end
	end

	for _, model in plot.Animals:GetChildren() do
		local uid = model:GetAttribute("Uid")
		if type(uid) == "string" and wanted[uid] then
			wanted[uid] = nil -- déjà là
		else
			model:Destroy()
		end
	end

	for uid, record in wanted do
		local income = PlotMath.animalIncome(record, Animals, Rolls)
		-- À l'endroit choisi, sinon n'importe où dans la clôture ; chaque client l'y fait ensuite se promener
		local model = AnimalModel.build(uid, record, income, plot.CFrame)
		local height = tonumber(model:GetAttribute("Height")) or 1
		local reach = height * Animals.ById[record.Id].Long / 2
		local limit, back = Roam.bounds(PlotConfig.Roam, yardOf(data), reach)
		local spot = spots and spots[uid] or Vector3.new(rng:NextNumber(-limit, limit), 0, rng:NextNumber(-limit, back))
		model:PivotTo(plot.CFrame * CFrame.new(spot) * CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0))
		CollectionService:AddTag(model, World.Tags.PlotAnimal)
		model.Parent = plot.Animals
	end

	plot.Income = PlotService:IncomeOf(player, data)
	plot.Model:SetAttribute("Income", plot.Income)
	-- Badge au-dessus de la base, vu par tous : en or si un pass y est pour quelque chose
	plot.Model:SetAttribute("CashMult", cashMult(player, data))
	plot.Model:SetAttribute("CashPass", BonusService:CashMult(player) > 1)
end

local function assign(player: Player)
	if plotOf[player] then
		return
	end
	-- Le plot libre le plus proche du centre
	for _, index in WorldLayout.plotOrder(#plots) do
		local plot = plots[index]
		if plot.Owner == nil then
			plot.Owner = player
			plotOf[player] = plot
			plot.Model:SetAttribute("OwnerUserId", player.UserId)
			plot.Model:SetAttribute("OwnerName", player.DisplayName)
			player:SetAttribute("PlotIndex", plot.Index)
			PlotService.PlotAssigned:Fire(player, plot)
			syncBase(player)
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
	held[player] = nil
	plot.Owner = nil
	plot.Income = 0
	plot.Animals:ClearAllChildren()
	plot.Model:SetAttribute("OwnerUserId", 0)
	plot.Model:SetAttribute("OwnerName", "")
	plot.Model:SetAttribute("Income", 0)
	plot.Model:SetAttribute("CashMult", 1)
	plot.Model:SetAttribute("CashPass", false)
	plot.Model:SetAttribute("BaseLevel", 1)
	plot.Model:SetAttribute("UpgradedAt", nil)
	BaseModel.set(plot.Model, plot.CFrame, 1)
	PlotService.PlotReleased:Fire(player, plot)
end

-- Vitesse de marche du jeu (Config/World.WalkSpeed)
local function setWalkSpeed(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 5)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.WalkSpeed = World.WalkSpeed
	end
end

local function onPlayerAdded(player: Player)
	assign(player)
	player.CharacterAdded:Connect(function(character)
		task.spawn(setWalkSpeed, character)
		placeCharacter(player, character)
	end)
	if player.Character then
		task.spawn(setWalkSpeed, player.Character)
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

-- Attribut lu par tous les clients : « uid:Espèce:Mutation:Taille » (et « :Candy » pour un sucre d'orge) de l'animal en main, vide sinon
local function publishHeld(player: Player)
	local data = DataService:GetData(player)
	local uid = held[player]
	local record = uid and data and data.Animals[uid]
	local candy = if record and record.Candy then ":Candy" else ""
	player:SetAttribute("Carried", if record then `{uid}:{record.Id}:{record.Mutation}:{record.Size}{candy}` else "")
end

local function commit(player: Player, spots: { [string]: Vector3 }?)
	-- Un animal posé ou vendu n'est plus en main
	local uid = held[player]
	local data = DataService:GetData(player)
	if uid and data then
		local record = data.Animals[uid]
		if not record or record.Placed then
			held[player] = nil
			publishHeld(player)
		end
	end
	DataService:Replicate(player, "Animals")
	sync(player, spots)
end

-- Le joueur est-il assez près de sa base pour y poser un animal ?
local function nearPlot(player: Player, plot: Plot, yard: PlotMath.Yard): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	local point = plot.CFrame:PointToObjectSpace(root.Position)
	local place = PlotConfig.Place
	return PlotMath.fromYard(point.X, point.Z, yard) <= place.Reach + place.ServerSlack
end

-- Remet le joueur à son point de départ (TutorialService : sa sauvegarde arrive parfois après son perso)
function PlotService:ToStart(player: Player)
	local plot = plotOf[player]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if plot and root and root:IsA("BasePart") then
		root.CFrame = startCFrame(player, plot)
	end
end

-- Où ramener le joueur après une capture : face à sa base, pour y poser l'animal
function PlotService:HomeCFrame(player: Player): CFrame?
	local plot = plotOf[player]
	return if plot then homeCFrame(plot) else nil
end

function PlotService:GetPlot(player: Player): Plot?
	return plotOf[player]
end

-- Prend un animal du sac en main (il remplace celui qui y était), ou range celui en main (uid nil)
function PlotService:Hold(player: Player, uid: any): Result
	if uid == nil then
		if held[player] then
			held[player] = nil
			publishHeld(player)
		end
		return { ok = true }
	end
	local data, record = ownedAnimal(player, uid)
	if not data or not record then
		return fail("UnknownAnimal")
	end
	if record.Placed then
		return fail("AlreadyPlaced")
	end
	held[player] = uid
	publishHeld(player)
	return { ok = true }
end

-- Ajoute un animal au sac du joueur (pas encore posé). Retourne son uid. `zone` : biome de la capture, gardé
-- seulement pour un animal d'événement.
function PlotService:GiveAnimal(
	player: Player,
	id: string,
	mutation: string,
	size: string,
	oneIn: number,
	zone: string?
): string?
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
		Zone = if Animals.ById[id].Event then zone else nil,
	}
	commit(player)
	return uid
end

-- Un animal a changé d'allure : son modèle est refait là où il est, aux nouvelles couleurs
local function redraw(player: Player, uid: string)
	local plot = plotOf[player]
	local spots = {}
	for _, model in if plot then plot.Animals:GetChildren() else {} do
		if plot and model:GetAttribute("Uid") == uid and model:IsA("Model") then
			spots[uid] = plot.CFrame:PointToObjectSpace(model:GetPivot().Position) * Vector3.new(1, 0, 1)
			model:Destroy()
		end
	end
	commit(player, spots)
	if held[player] == uid then
		publishHeld(player)
	end
end

-- Change la mutation d'un animal (achat « Mutation +1 »)
function PlotService:SetMutation(player: Player, uid: any, mutation: string): boolean
	local data, record = ownedAnimal(player, uid)
	if not data or not record or not Rolls.MutationById[mutation] then
		return false
	end
	record.Mutation = mutation
	redraw(player, uid)
	return true
end

-- L'animal du joueur a-t-il déjà la mutation « Sucre d'orge » ? nil : pas à lui
function PlotService:IsCandy(player: Player, uid: any): boolean?
	local _, record = ownedAnimal(player, uid)
	return if record then record.Candy == true else nil
end

-- Donne la mutation « Sucre d'orge » (CandyMachineService), en plus de celle qu'il a
function PlotService:SetCandy(player: Player, uid: any)
	local _, record = ownedAnimal(player, uid)
	if record then
		record.Candy = true
		redraw(player, uid)
	end
end

function PlotService:Held(player: Player): string?
	return held[player]
end

-- Pose un animal dans la base, à cet endroit (repère du plot) ; sans endroit (debug), au hasard
function PlotService:Place(player: Player, uid: any, spot: Vector3?): Result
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
	if not PlotMath.hasRoom(data.Animals, data.PlotSlots) then
		return fail("PlotFull")
	end
	record.Placed = true
	commit(player, if spot then { [uid] = spot } else nil)
	return { ok = true }
end

-- Retire un animal de la base : il va dans le sac et ne rapporte plus rien
function PlotService:PickUp(player: Player, uid: any): Result
	local data, record = ownedAnimal(player, uid)
	if not data or not record then
		return fail("UnknownAnimal")
	end
	if not record.Placed then
		return fail("NotPlaced")
	end
	if data.TutorialStep < Tutorial.Steps.Done then
		return fail("Tutorial") -- son seul animal doit rapporter de quoi acheter la suite
	end
	record.Placed = false
	commit(player)
	return { ok = true }
end

function PlotService:Sell(player: Player, uid: any): Result
	local data, record = ownedAnimal(player, uid)
	if not data or not record then
		return fail("UnknownAnimal")
	end
	if data.TutorialStep < Tutorial.Steps.Done then
		return fail("Tutorial") -- sans son premier animal, il n'a plus rien à poser ni de quoi acheter la suite
	end
	local price = PlotMath.sellPrice(PlotMath.animalIncome(record, Animals, Rolls), PlotConfig.SellSeconds)
	data.Animals[uid] = nil
	data.Stats.TotalEarned += price
	commit(player)
	DataService:Increment(player, "Cash", price)
	PlotService.Earned:Fire(player, price)
	PlotService.Sold:Fire(player, 1)
	return { ok = true, price = price }
end

-- Vend tout le sac (les animaux qui ne sont pas posés), d'un coup
function PlotService:SellAll(player: Player): Result
	local data = DataService:GetData(player)
	if not data then
		return fail("NotLoaded")
	end
	if data.TutorialStep < Tutorial.Steps.Done then
		return fail("Tutorial")
	end
	local total, count = 0, 0
	for uid, record in data.Animals do
		if not record.Placed then
			total += PlotMath.sellPrice(PlotMath.animalIncome(record, Animals, Rolls), PlotConfig.SellSeconds)
			count += 1
			data.Animals[uid] = nil
		end
	end
	if count == 0 then
		return fail("EmptyBag")
	end
	data.Stats.TotalEarned += total
	commit(player)
	DataService:Increment(player, "Cash", total)
	PlotService.Earned:Fire(player, total)
	PlotService.Sold:Fire(player, count)
	return { ok = true, price = total, count = count }
end

-- Place demandée par le client : le serveur vérifie qu'il est près de sa base et garde l'endroit dans la clôture
local function placeAt(player: Player, uid: any, x: any, z: any): Result
	local plot = plotOf[player]
	if not plot then
		return fail("NoPlot")
	end
	if type(x) ~= "number" or type(z) ~= "number" or x ~= x or z ~= z then
		return fail("BadRequest")
	end
	local data = DataService:GetData(player)
	if not data then
		return fail("NotLoaded")
	end
	local yard = yardOf(data)
	if not nearPlot(player, plot, yard) then
		return fail("TooFar")
	end
	local px, pz = PlotMath.clampSpot(x, z, yard, PlotConfig.Place.Margin)
	return PlotService:Place(player, uid, Vector3.new(px, 0, pz))
end

-- Les plus rentables dans la base, les autres dans le sac. `heldPlaced` : celui en main en fait partie
function PlotService:EquipBest(player: Player): Result
	local data = DataService:GetData(player)
	if not data then
		return fail("NotLoaded")
	end
	if not plotOf[player] then
		return fail("NoPlot")
	end
	local best = PlotMath.best(data.Animals, data.PlotSlots, Animals, Rolls)
	for uid, record in data.Animals do
		record.Placed = best[uid] == true
	end
	local inHand = held[player]
	commit(player)
	return { ok = true, heldPlaced = inHand ~= nil and best[inHand] == true }
end

-- Achat du niveau suivant (Remote Purchase {kind = "Base", id})
local function buyBase(player: Player, id: string): (boolean, string?)
	local data = DataService:GetData(player)
	if not data or not plotOf[player] then
		return false, "NotLoaded"
	end
	local nextLevel = PlotConfig.Levels[PlotMath.level(data.PlotSlots, PlotConfig.Levels) + 1]
	if not nextLevel then
		return false, "MaxLevel"
	end
	if id ~= nextLevel.Id then
		return false, "WrongItem"
	end
	if not ShopService:Charge(player, nextLevel.Price) then
		return false, "NotEnoughCash"
	end
	DataService:Set(player, "PlotSlots", nextLevel.Slots)
	plotOf[player].Model:SetAttribute("UpgradedAt", workspace:GetServerTimeNow())
	syncBase(player)
	return true, nil
end

function PlotService:Init()
	loadPlots()
	ShopService:RegisterKind("Base", buyBase)
end

function PlotService:Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(release)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	DataService.ProfileLoaded:Connect(function(player: Player)
		syncBase(player)
		sync(player)
	end)
	for _, player in Players:GetPlayers() do
		syncBase(player)
		sync(player)
	end

	Net.func("HoldAnimal").OnServerInvoke = function(player: Player, uid: any)
		return PlotService:Hold(player, uid)
	end
	Net.func("PlaceAnimal").OnServerInvoke = function(player: Player, uid: any, x: any, z: any)
		return placeAt(player, uid, x, z)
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
	Net.func("SellAll").OnServerInvoke = function(player: Player)
		return PlotService:SellAll(player)
	end

	DataService.Changed:Connect(function(player: Player, key: string)
		if key == "TrailsUnlocked" then
			sync(player)
		end
	end)
	BonusService.Changed:Connect(function(player: Player)
		sync(player)
	end)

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
				-- Compteur de stats : pas répliqué à chaque seconde, LeaderboardService le lit ici
				data.Stats.TotalEarned += earned
				PlotService.Earned:Fire(player, earned)
			end
		end
	end)
end

return PlotService
