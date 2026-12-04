--!strict
-- Construit le greybox du hub et du couloir dans Workspace, à partir de Config/World, Biomes et Zones.
-- Se lance en mode édition (pas en jeu) ; le résultat est enregistré dans la place.
-- Barre de commande de Studio :
--   print(require(game.ServerStorage.Builders.WorldBuilder:Clone()).build())
-- (le :Clone() évite la version en cache d'un require précédent)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Geometry = require(script.Geometry)
local Hub = require(script.Hub)
local Lane = require(script.Lane)

local BUILT_BY = "WorldBuilder"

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

function WorldBuilder.build(): string
	local config = ReplicatedStorage.Config
	local shared = ReplicatedStorage.Shared
	local strings = fresh(shared.Strings)
	local ctx = {
		World = fresh(config.World),
		Biomes = fresh(config.Biomes),
		Zones = fresh(config.Zones),
		Layout = fresh(shared.WorldLayout),
		Geometry = Geometry,
		-- Texte anglais posé dans la place ; le client le remplace par la langue du joueur
		text = function(key: string): string
			return strings.getIn("en", key)
		end,
	}

	Geometry.Tags = ctx.World.Tags
	clear("Hub")
	clear("Lane")

	local hub = Instance.new("Folder")
	hub.Name = "Hub"
	hub:SetAttribute("BuiltBy", BUILT_BY)
	Hub.build(hub, ctx)

	-- Le couloir est toujours envoyé en entier au client : il doit se voir depuis la plateforme
	-- jusqu'au bout, au-delà du rayon de streaming
	local lane = Instance.new("Model")
	lane.Name = "Lane"
	lane.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	lane:SetAttribute("BuiltBy", BUILT_BY)
	Lane.build(lane, ctx)

	hub.Parent = workspace
	lane.Parent = workspace

	local lighting = fresh(shared.BiomeLighting)
	lighting.setup(ctx.Biomes)
	lighting.apply("Hub", 0, ctx.Biomes)

	return `[WorldBuilder] Hub : {countParts(hub)} pièces · Couloir : {countParts(lane)} pièces`
end

return WorldBuilder
