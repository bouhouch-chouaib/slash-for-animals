--!strict
-- Construit le greybox du hub et du couloir dans Workspace, à partir de Config/World, Biomes et Zones.
-- Se lance en mode édition (pas en jeu) ; le résultat est enregistré dans la place.
-- Barre de commande de Studio :
--   print(require(game.ServerStorage.Builders.WorldBuilder:Clone()).build())
-- (le :Clone() évite la version en cache d'un require précédent)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Geometry = require(script.Geometry)
local Hub = require(script.Hub)
local HubBoards = require(script.HubBoards)
local HubHeights = require(script.HubHeights)
local HubProps = require(script.HubProps)
local HubPlot = require(script.HubPlot)
local HubStands = require(script.HubStands)
local Kit = require(script.Kit)
local Lane = require(script.Lane)

local BUILT_BY = "WorldBuilder"
-- Pièces posées entre deux pauses : Studio reste réactif (le plugin qui lance la commande ne passe pas
-- pour « ne répond pas »)
local YIELD_EVERY = 250

local WorldBuilder = {}

-- En édition, require garde l'ancienne version d'un module modifié par un envoi : on charge une copie
local function fresh(module: Instance): any
	return (require :: any)(module:Clone())
end

local function countParts(root: Instance): number
	local count = 0
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") then
			count += 1
		end
	end
	return count
end

-- Remplace Workspace.Hub et Workspace.Lane s'ils viennent de ce constructeur ; refuse sinon
local function clear(name: string)
	local existing = workspace:FindFirstChild(name)
	if existing == nil then
		return
	end
	if existing:GetAttribute("BuiltBy") ~= BUILT_BY then
		error(
			`Workspace.{name} existe mais n'a pas été construit par {BUILT_BY} : à vérifier avant de le remplacer`
		)
	end
	existing:Destroy()
end

local function context(): any
	local config = ReplicatedStorage.Config
	local shared = ReplicatedStorage.Shared
	local strings = fresh(shared.Strings)
	local ctx = {
		World = fresh(config.World),
		Biomes = fresh(config.Biomes),
		PlotBases = fresh(config.PlotBases),
		Plot = fresh(config.Plot),
		Doors = fresh(config.Doors),
		Theme = fresh(config.Theme),
		Leaderboards = fresh(config.Leaderboards),
		Zones = fresh(config.Zones),
		Layout = fresh(shared.WorldLayout),
		Geometry = Geometry,
		Kit = Kit,
		-- Texte anglais posé dans la place ; le client le remplace par la langue du joueur
		text = function(key: string): string
			return strings.getIn("en", key)
		end,
	}

	Geometry.Tags = ctx.World.Tags
	Geometry.Studs = ctx.World.Studs
	Geometry.YieldEvery = YIELD_EVERY
	-- Modèles finis rangés dans la place (pas dans le dépôt) : voir Config/World.Hub.PropAssets et
	-- Config/World.Lane.Props
	local assets = ServerStorage:FindFirstChild("Assets")
	ctx.Props = if assets then assets:FindFirstChild("Props") else nil
	return ctx
end

-- Le couloir finit par être envoyé en entier au client : il doit se voir depuis la plateforme
-- jusqu'au bout, au-delà du rayon de streaming. Biome par biome, après le lobby (StreamingService).
-- Renvoie le nombre de pièces (0 si Config/World.Lane.Build est faux).
local function buildLane(ctx: any): number
	clear("Lane")
	if not ctx.World.Lane.Build then
		return 0
	end
	local lane = Instance.new("Folder")
	lane.Name = "Lane"
	lane:SetAttribute("BuiltBy", BUILT_BY)
	lane.Parent = workspace
	Lane.build(lane, ctx)
	return countParts(lane)
end

-- Reconstruit seulement le couloir, sans toucher au hub :
--   print(require(game.ServerStorage.Builders.WorldBuilder:Clone()).buildLane())
function WorldBuilder.buildLane(): string
	local ctx = context()
	local laneParts = buildLane(ctx)
	Geometry.YieldEvery = 0
	return `[WorldBuilder] Couloir : {laneParts} pièces`
end

-- Reconstruit seulement les plots (bases de niveau 1, panneaux, repères) :
--   print(require(game.ServerStorage.Builders.WorldBuilder:Clone()).buildPlots())
function WorldBuilder.buildPlots(): string
	local ctx = context()
	local hub = workspace:FindFirstChild("Hub")
	assert(hub and hub:GetAttribute("BuiltBy") == BUILT_BY, "Workspace.Hub absent : lancer build()")
	local plots = Geometry.folder(hub, "NewPlots")
	for index = 1, ctx.World.Hub.PlotCount do
		HubPlot.build(plots, index, ctx)
	end
	Geometry.YieldEvery = 0
	local previous = hub:FindFirstChild("Plots")
	if previous then
		previous:Destroy()
	end
	plots.Name = "Plots"
	return `[WorldBuilder] Plots : {countParts(plots)} pièces`
end

-- Reconstruit seulement les panneaux des murs (classements et événements) :
--   print(require(game.ServerStorage.Builders.WorldBuilder:Clone()).buildBoards())
function WorldBuilder.buildBoards(): string
	local ctx = context()
	local hub = workspace:FindFirstChild("Hub")
	assert(hub and hub:GetAttribute("BuiltBy") == BUILT_BY, "Workspace.Hub absent : lancer build()")
	local boards = Geometry.folder(hub, "NewBoards")
	HubBoards.build(boards, ctx)
	Geometry.YieldEvery = 0
	local previous = hub:FindFirstChild("Boards")
	if previous then
		previous:Destroy()
	end
	boards.Name = "Boards"
	return `[WorldBuilder] Panneaux : {countParts(boards)} pièces`
end

-- Reconstruit seulement les stands et le coffre du hub (Hub/Center) :
--   print(require(game.ServerStorage.Builders.WorldBuilder:Clone()).buildStands())
function WorldBuilder.buildStands(): string
	local ctx = context()
	local hub = workspace:FindFirstChild("Hub")
	assert(hub and hub:GetAttribute("BuiltBy") == BUILT_BY, "Workspace.Hub absent : lancer build()")
	local center = Geometry.folder(hub, "NewCenter")
	HubStands.build(center, ctx)
	Geometry.YieldEvery = 0
	local previous = hub:FindFirstChild("Center")
	if previous then
		previous:Destroy()
	end
	center.Name = "Center"
	return `[WorldBuilder] Stands : {countParts(center)} pièces`
end

-- Reconstruit seulement la nature du hub : hauteurs (Hub/Heights) et touffes (Hub/LawnTufts) :
--   print(require(game.ServerStorage.Builders.WorldBuilder:Clone()).buildNature())
function WorldBuilder.buildNature(): string
	local ctx = context()
	local hub = workspace:FindFirstChild("Hub")
	assert(hub and hub:GetAttribute("BuiltBy") == BUILT_BY, "Workspace.Hub absent : lancer build()")
	for _, name in { "Heights", "LawnTufts" } do
		local previous = hub:FindFirstChild(name)
		if previous then
			previous:Destroy()
		end
	end
	HubProps.tufts(hub, ctx)
	HubHeights.build(hub, ctx)
	Geometry.YieldEvery = 0
	return `[WorldBuilder] Nature : {countParts(hub.Heights)} pièces sur les hauteurs, {countParts(hub.LawnTufts)} brins d'herbe`
end

function WorldBuilder.build(): string
	local ctx = context()
	clear("Hub")

	local hub = Instance.new("Folder")
	hub.Name = "Hub"
	hub:SetAttribute("BuiltBy", BUILT_BY)
	-- Rattachés à Workspace avant d'être remplis : chaque pièce s'ajoute seule, sans gros envoi d'un coup
	hub.Parent = workspace
	Hub.build(hub, ctx)

	local laneParts = buildLane(ctx)
	Geometry.YieldEvery = 0

	local lighting = fresh(ReplicatedStorage.Shared.BiomeLighting)
	lighting.setup(ctx.Biomes)
	lighting.apply("Hub", 0, ctx.Biomes)

	return `[WorldBuilder] Hub : {countParts(hub)} pièces · Couloir : {laneParts} pièces`
end

return WorldBuilder
