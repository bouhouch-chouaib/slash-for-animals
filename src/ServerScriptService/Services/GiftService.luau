--!strict
-- Cadeaux du traîneau de Noël (doc 13 §2, Config/Gifts). Leurs places viennent de l'heure du passage (Shared/GiftMath) ;
-- le serveur retient ceux que chaque joueur a déjà pris (sauvegardés : changer de serveur ne les rend pas), vérifie qu'il
-- pouvait prendre celui-ci, et tire ce qu'il contient : des sucres d'orge ou un animal de Noël. Trois façons :
--   • dans le lobby, à pied : le remote CollectGift ;
--   • au Sniper, visé comme un animal : LaunchService appelle `Aim` ;
--   • au Lancer, par chance, en plus de l'animal : LaunchService appelle `Throw`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Gifts = require(ReplicatedStorage.Config.Gifts)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Sleigh = require(ReplicatedStorage.Config.Sleigh)
local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local World = require(ReplicatedStorage.Config.World)
local Zones = require(ReplicatedStorage.Config.Zones)
local GiftMath = require(ReplicatedStorage.Shared.GiftMath)
local LaneMath = require(ReplicatedStorage.Shared.LaneMath)
local Net = require(ReplicatedStorage.Shared.Net)
local RollMath = require(ReplicatedStorage.Shared.RollMath)
local Signal = require(ReplicatedStorage.Shared.Signal)
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)
local DataService = require(ServerScriptService.Services.DataService)
local EggService = require(ServerScriptService.Services.EggService)
local SeasonService = require(ServerScriptService.Services.SeasonService)

-- Ce que le client montre (ChestController). `candy` ou `egg`
export type Prize = { key: string, kind: string, candy: number, egg: EggService.EggGift? }
type Result = { ok: boolean, reason: string?, gift: Prize? }

local LAST_ZONE = Zones.lastPlayableIndex()
local MAX_KEY = 64

local GiftService = {}

-- (player, prize) : un cadeau vient d'être ouvert (AwardService : badge)
GiftService.Opened = Signal.new()

local rng = Random.new()
local passAt = 0 -- passage dont `gifts` sont les cadeaux
local gifts: { GiftMath.Gift } = {}

local function random(): number
	return rng:NextNumber()
end

local function fail(reason: string): Result
	return { ok = false, reason = reason }
end

-- Les cadeaux présents maintenant (aucun hors du passage)
local function present(): { GiftMath.Gift }
	local grace = Gifts.Lane.Grace
	local starts = tonumber(Workspace:GetAttribute("WeatherStarts")) or 0
	local here = Workspace:GetAttribute("Weather") == Sleigh.Event
	if here and starts ~= passAt then
		passAt = starts
		gifts = GiftMath.layout(starts, Gifts, LAST_ZONE, function(zone: number)
			return WorldLayout.zoneSpan(zone, Zones.Layout)
		end, World.Hub.FloorY)
	end
	local ends = if here then tonumber(Workspace:GetAttribute("WeatherEnds")) or 0 else 0
	-- L'événement vient de finir : une demande partie juste avant compte encore
	if not here and passAt > 0 then
		ends = passAt + (tonumber(Workspace:GetAttribute("WeatherActive")) or 0)
	end
	return if Workspace:GetServerTimeNow() < ends + grace then gifts else {}
end

-- Sauvegarde de l'event, remise à neuf si elle date d'un autre ; ses cadeaux pris, d'un autre passage, sont oubliés
local function stateOf(data: any): any
	local state = data.Season
	if state.Id ~= Gifts.Season then
		state.Id, state.Candy, state.Claimed, state.Pass = Gifts.Season, 0, 0, 0
		state.Found, state.Taken = {}, {}
	end
	if passAt > 0 and state.Pass ~= math.floor(passAt) then
		state.Pass = math.floor(passAt)
		state.Taken = {}
	end
	return state
end

-- Le cadeau que ce joueur peut encore prendre, et sa sauvegarde
local function free(player: Player, key: string): (GiftMath.Gift?, any)
	local list = present()
	local data = DataService:GetData(player)
	if not data or data.TutorialStep < Tutorial.Steps.Done then
		return nil, data
	end
	local taken = stateOf(data).Taken
	for _, gift in list do
		if gift.Key == key and not table.find(taken, key) then
			return gift, data
		end
	end
	return nil, data
end

-- Donne le contenu d'un cadeau
local function open(player: Player, data: any, key: string, kindId: string, zone: Zones.Zone): Prize
	local state = stateOf(data)
	local content = GiftMath.content(Gifts.ById[kindId], SeasonService:Current().Stage, Gifts.Animals, random)
	local prize: Prize = { key = key, kind = kindId, candy = content.Candy, egg = nil }
	if content.Animal then
		-- Mutation et taille d'une prise sans aucune chance
		local mutation = Rolls.Mutations[RollMath.pick(RollMath.normalize(Rolls.Mutations), random)]
		local size = Rolls.Sizes[RollMath.pick(RollMath.normalize(Rolls.Sizes), random)]
		local oneIn = content.OneIn / mutation.P / size.P
		prize.egg = EggService:Give(player, content.Animal, mutation.Id, size.Id, oneIn, zone.Id)
		state.Found[content.Animal] = true
	end
	state.Candy += prize.candy
	DataService:Replicate(player, "Season")
	GiftService.Opened:Fire(player, prize)
	return prize
end

local function take(player: Player, data: any, gift: GiftMath.Gift, zone: Zones.Zone): Prize
	table.insert(stateOf(data).Taken, gift.Key)
	return open(player, data, gift.Key, gift.Kind, zone)
end

-- Cadeau du lobby : le joueur doit être à côté. Son animal rapporte selon le dernier biome débloqué
function GiftService:Collect(player: Player, key: any): Result
	if type(key) ~= "string" or #key > MAX_KEY then
		return fail("BadRequest")
	end
	local gift, data = free(player, key)
	if not gift or gift.Zone > 0 then
		return fail("NoGift")
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local x, _, z = GiftMath.at(gift, Workspace:GetServerTimeNow(), Gifts)
	if not root or not root:IsA("BasePart") or not x then
		return fail("GiftFar")
	end
	local away = Vector3.new(root.Position.X - x, 0, root.Position.Z - z)
	if away.Magnitude > Gifts.Lobby.Near + Gifts.Lobby.Slack then
		return fail("GiftFar")
	end
	local zone = Zones.List[LaneMath.unlockedIndex(data.Range, Zones.List, LAST_ZONE)]
	return { ok = true, gift = take(player, data, gift, zone) }
end

-- Sniper : ce cadeau, s'il est entre ces deux distances. Rend aussi sa place et son biome
function GiftService:Aim(player: Player, key: string, from: number, to: number): (Prize?, Vector3?, Zones.Zone?)
	local gift, data = free(player, key)
	if not gift or gift.Zone == 0 then
		return nil
	end
	local x, y, z = GiftMath.at(gift, Workspace:GetServerTimeNow(), Gifts)
	if not x or -z < from or -z > to then
		return nil
	end
	local zone = Zones.List[gift.Zone]
	return take(player, data, gift, zone), Vector3.new(x, y, z), zone
end

-- Lancer : parfois, la lame décroche en passant un des cadeaux du biome atteint
function GiftService:Throw(player: Player, zone: Zones.Zone): Prize?
	if random() >= Gifts.Throw.Chance then
		return nil
	end
	local time = Workspace:GetServerTimeNow()
	local list = {}
	for _, gift in present() do
		if gift.Zone == zone.Index and GiftMath.at(gift, time, Gifts) and free(player, gift.Key) then
			table.insert(list, gift)
		end
	end
	local data = DataService:GetData(player)
	return if data and #list > 0 then take(player, data, list[rng:NextInteger(1, #list)], zone) else nil
end

-- La sauvegarde de l'event de ce joueur (SeasonQuestService)
function GiftService:State(player: Player): any
	local data = DataService:GetData(player)
	return if data then stateOf(data) else nil
end

-- Debug (/gift) : un cadeau de cette sorte, tout de suite
function GiftService:Drop(player: Player, kind: string)
	local data = DataService:GetData(player)
	if data and Gifts.ById[kind] then
		local zone = Zones.List[LaneMath.unlockedIndex(data.Range, Zones.List, LAST_ZONE)]
		Net.event("GiftCaught"):FireClient(player, open(player, data, "", kind, zone))
	end
end

-- Ajoute ou retire des sucres d'orge
function GiftService:AddCandy(player: Player, count: number)
	local data = DataService:GetData(player)
	if data then
		local state = stateOf(data)
		state.Candy = math.max(state.Candy + math.floor(count), 0)
		DataService:Replicate(player, "Season")
	end
end

function GiftService:Init() end

function GiftService:Start()
	Net.func("CollectGift").OnServerInvoke = function(player: Player, key: any)
		return GiftService:Collect(player, key)
	end
end

return GiftService
