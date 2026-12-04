--!strict
-- Plateforme, jauge et mode Lancer (doc 02 §4, §5). Le serveur décide de tout :
--   • la valeur de jauge, recalculée à partir de l'heure de départ du curseur et de l'heure de
--     réception du clic (le client n'envoie aucune valeur) ;
--   • la Range effective, le biome et le point de chute, plafonnés au dernier biome débloqué ;
--   • si le REBOND est proposé, et s'il a été pressé dans sa fenêtre ;
--   • l'espèce touchée, selon les poids de la zone et le plafond de rang.
-- Le client joue le spectacle (LaunchController, ThrowController).
-- Le mode Sniper arrive à l'étape 5 ; dés, mutation, taille et remise de l'animal à l'étape 6
-- (CaptureService s'abonnera à LaunchService.ThrowResolved).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Animals = require(ReplicatedStorage.Config.Animals)
local Launch = require(ReplicatedStorage.Config.Launch)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local World = require(ReplicatedStorage.Config.World)
local Zones = require(ReplicatedStorage.Config.Zones)
local GaugeMath = require(ReplicatedStorage.Shared.GaugeMath)
local LaneMath = require(ReplicatedStorage.Shared.LaneMath)
local Net = require(ReplicatedStorage.Shared.Net)
local RollMath = require(ReplicatedStorage.Shared.RollMath)
local Signal = require(ReplicatedStorage.Shared.Signal)
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)
local DataService = require(ServerScriptService.Services.DataService)
local TrainingService = require(ServerScriptService.Services.TrainingService)

type Result = { ok: boolean, reason: string?, [string]: any }

type Session = {
	State: "Gauge" | "Flying",
	Mode: string,
	StartAt: number, -- heure serveur (GetServerTimeNow) du départ du curseur
	ReleasedAt: number, -- os.clock() à l'arrêt de la jauge
	Exceptional: boolean,
	Effective: number, -- Range effective après jauge et bonus
	Cap: number, -- fin du dernier biome débloqué
	Unlocked: number, -- index de ce biome
	Spot: LaneMath.Placement,
	LateralX: number, -- où la lame tombe en travers du couloir
	FlightTime: number,
	ReboundOffered: boolean,
}

export type Outcome = {
	Mode: string,
	Exceptional: boolean,
	Rebound: boolean,
	ZoneId: string,
	Progress: number,
	Distance: number,
	AnimalId: string,
	Rank: number,
	SpeciesOneIn: number,
}

local LAST_ZONE = Zones.lastPlayableIndex()
local LANE_LENGTH = WorldLayout.laneLength(Zones.Layout.ZoneLength, LAST_ZONE)

local LaunchService = {}

-- (player, outcome) : un lancer est conclu, l'espèce est tirée
LaunchService.ThrowResolved = Signal.new()

local sessions: { [Player]: Session } = {}
local readyAt: { [Player]: number } = {} -- os.clock() à partir duquel une nouvelle jauge est acceptée
local rng = Random.new()
local stripPad: BasePart

local function fail(reason: string): Result
	return { ok = false, reason = reason }
end

local function aliveRoot(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

-- Le personnage est-il sur la bande de lancement (avec une petite marge) ?
local function onStrip(root: BasePart): boolean
	local strip = Launch.Strip
	local offset = stripPad.CFrame:PointToObjectSpace(root.Position)
	local half = stripPad.Size / 2
	return math.abs(offset.X) <= half.X + strip.Margin
		and math.abs(offset.Z) <= half.Z + strip.Margin
		and offset.Y >= -strip.HeightBelow
		and offset.Y <= strip.HeightAbove
end

-- Point du sol du couloir à cette distance de l'entrée (le couloir part vers -Z, sol à Y = 0)
local function lanePoint(distance: number, lateralX: number): Vector3
	return Vector3.new(lateralX, 0, -distance)
end

-- Espèce tirée à cet endroit : poids « 1 sur N » du rang, rangs au-dessus du plafond retirés.
-- Retourne l'espèce et sa cote à cet endroit. Sert aussi aux tests en playtest.
function LaunchService:DrawSpecies(zoneIndex: number, progress: number): (Animals.Animal, number)
	local zone = Zones.List[math.clamp(zoneIndex, 1, LAST_ZONE)]
	local maxRank = RollMath.rankCap(progress, Rolls.RankCap)
	local ids, probs = RollMath.speciesProbabilities(Animals.ByZone[zone.Id], Rolls.RankOneIn, maxRank)
	local index = RollMath.pick(probs, function()
		return rng:NextNumber()
	end)
	return Animals.ById[ids[index]], 1 / probs[index]
end

function LaunchService:IsBusy(player: Player): boolean
	return sessions[player] ~= nil
end

----------------------------------------------------------------------------------------------------
-- Jauge

local function startGauge(player: Player, mode: any): Result
	if type(mode) ~= "string" or Launch.Modes[mode] == nil then
		return fail("BadRequest")
	end
	if not Launch.Modes[mode] then
		return fail("ModeUnavailable")
	end
	local data = DataService:GetData(player)
	if not data then
		return fail("NotLoaded")
	end
	local current = sessions[player]
	if current and current.State == "Flying" then
		return fail("Busy")
	end
	if os.clock() < (readyAt[player] or 0) then
		return fail("Cooldown")
	end
	if TrainingService:IsTraining(player) then
		return fail("Training")
	end
	local root = aliveRoot(player)
	if not root then
		return fail("NoCharacter")
	end
	if not onStrip(root) then
		return fail("NotOnStrip")
	end

	if data.Settings.PreferredMode ~= mode then
		data.Settings.PreferredMode = mode
		DataService:Replicate(player, "Settings")
	end

	local startAt = Workspace:GetServerTimeNow() + Launch.Gauge.LeadSeconds
	sessions[player] = {
		State = "Gauge",
		Mode = mode,
		StartAt = startAt,
		ReleasedAt = 0,
		Exceptional = false,
		Effective = 0,
		Cap = 0,
		Unlocked = 1,
		Spot = { zoneIndex = 1, progress = 0, distance = 0 },
		LateralX = 0,
		FlightTime = 0,
		ReboundOffered = false,
	}
	return { ok = true, startAt = startAt }
end

----------------------------------------------------------------------------------------------------
-- Mode Lancer

local function resolveThrow(player: Player, session: Session, wantsRebound: boolean): Result
	local rebound = false
	local spot = session.Spot
	if wantsRebound and session.ReboundOffered then
		rebound = true
		local effective = math.min(session.Effective * Launch.Rebound.DistanceMult, session.Cap)
		spot = LaneMath.locate(effective, Zones.List, LAST_ZONE, Zones.Layout, session.Unlocked)
	end

	local animal, oneIn = LaunchService:DrawSpecies(spot.zoneIndex, spot.progress)
	local zone = Zones.List[spot.zoneIndex]

	sessions[player] = nil
	readyAt[player] = os.clock() + Launch.Throw.Cooldown

	local data = DataService:GetData(player)
	if data and rebound then
		data.Stats.Rebounds += 1
		DataService:Replicate(player, "Stats")
	end

	local outcome: Outcome = {
		Mode = session.Mode,
		Exceptional = session.Exceptional,
		Rebound = rebound,
		ZoneId = zone.Id,
		Progress = spot.progress,
		Distance = spot.distance,
		AnimalId = animal.Id,
		Rank = animal.Rank,
		SpeciesOneIn = oneIn,
	}
	LaunchService.ThrowResolved:Fire(player, outcome)

	return {
		ok = true,
		rebound = rebound,
		zoneId = zone.Id,
		distance = spot.distance,
		impact = lanePoint(spot.distance, session.LateralX),
		animal = { id = animal.Id, rank = animal.Rank, oneIn = oneIn },
	}
end

local function releaseThrow(player: Player, session: Session, data: any, g: number): Result
	local gauge, throw = Launch.Gauge, Launch.Throw
	local range = math.max(tonumber(data.Range) or 0, 0)
	local target = math.clamp(tonumber(data.Settings.TargetDistance) or 1, 0, 1)

	session.Exceptional = GaugeMath.isExceptional(g, gauge)
	session.Unlocked = LaneMath.unlockedIndex(range, Zones.List, LAST_ZONE)
	session.Cap = LaneMath.unlockedCap(range, Zones.List, LAST_ZONE)
	session.Effective =
		LaneMath.effectiveRange(range, g, gauge.PowerMax, Launch.Exceptional.DistanceMult, target, session.Cap)
	session.Spot = LaneMath.locate(session.Effective, Zones.List, LAST_ZONE, Zones.Layout, session.Unlocked)
	session.LateralX = (rng:NextNumber() * 2 - 1) * World.Lane.Width / 2 * throw.LateralSpread
	session.FlightTime = LaneMath.flightTime(session.Spot.distance, LANE_LENGTH, throw.FlightMin, throw.FlightMax)

	-- REBOND : une chance sur 4, et seulement s'il fait vraiment gagner de la distance
	local bounced = LaneMath.locate(
		math.min(session.Effective * Launch.Rebound.DistanceMult, session.Cap),
		Zones.List,
		LAST_ZONE,
		Zones.Layout,
		session.Unlocked
	)
	session.ReboundOffered = rng:NextNumber() < Launch.Rebound.Chance
		and bounced.distance - session.Spot.distance >= Launch.Rebound.MinGain

	session.State = "Flying"
	session.ReleasedAt = os.clock()

	if session.Exceptional then
		data.Stats.Exceptional += 1
		DataService:Replicate(player, "Stats")
	end

	-- Sans nouvelles du client après le vol, le serveur conclut seul, sans rebond
	local window = if session.ReboundOffered then Launch.Rebound.Window else 0
	task.delay(throw.WindupSeconds + session.FlightTime + window + throw.ResolveTimeout, function()
		if sessions[player] == session then
			resolveThrow(player, session, false)
		end
	end)

	local zone = Zones.List[session.Spot.zoneIndex]
	return {
		ok = true,
		mode = session.Mode,
		g = g,
		exceptional = session.Exceptional,
		zoneId = zone.Id,
		distance = session.Spot.distance,
		impact = lanePoint(session.Spot.distance, session.LateralX),
		windup = throw.WindupSeconds,
		flightTime = session.FlightTime,
		rebound = { offered = session.ReboundOffered, window = Launch.Rebound.Window },
	}
end

local function releaseGauge(player: Player): Result
	local session = sessions[player]
	if not session or session.State ~= "Gauge" then
		return fail("NoGauge")
	end
	local data = DataService:GetData(player)
	local root = aliveRoot(player)
	if not data or not root or not onStrip(root) then
		sessions[player] = nil
		return fail("Cancelled")
	end

	-- Heure du clic vue par le joueur : heure de réception moins le trajet aller (demi-ping, plafonné)
	-- et les deux images perdues à l'envoi et à la lecture de la demande
	local gauge = Launch.Gauge
	local travel = gauge.FrameCompensation + math.clamp(player:GetNetworkPing() / 2, 0, gauge.MaxPingCompensation)
	local elapsed = Workspace:GetServerTimeNow() - travel - session.StartAt
	if elapsed > gauge.MaxSeconds then
		sessions[player] = nil
		return fail("Expired")
	end
	local g = GaugeMath.read(elapsed, gauge)

	return releaseThrow(player, session, data, g)
end

local function onResolveThrow(player: Player, payload: any): Result
	local session = sessions[player]
	if not session or session.State ~= "Flying" then
		return fail("NoThrow")
	end
	local throw = Launch.Throw
	local elapsed = os.clock() - session.ReleasedAt
	local landing = throw.WindupSeconds + session.FlightTime
	if elapsed < landing - throw.ResolveGrace then
		return fail("TooEarly") -- la lame vole encore : un client pressé ne gagne rien
	end
	-- Le rebond ne compte que s'il a été proposé et pressé dans sa fenêtre
	local wantsRebound = type(payload) == "table"
		and payload.rebound == true
		and elapsed <= landing + Launch.Rebound.Window + throw.ResolveGrace
	return resolveThrow(player, session, wantsRebound)
end

----------------------------------------------------------------------------------------------------

function LaunchService:Init()
	local hub = Workspace:WaitForChild("Hub")
	local pad = hub:WaitForChild("LaunchStrip"):WaitForChild("Pad")
	assert(pad:IsA("BasePart"), "Hub.LaunchStrip.Pad doit être une Part (voir WorldBuilder)")
	stripPad = pad

	Net.func("StartGauge").OnServerInvoke = function(player: Player, mode: any)
		return startGauge(player, mode)
	end
	Net.func("ReleaseGauge").OnServerInvoke = function(player: Player)
		return releaseGauge(player)
	end
	Net.func("ResolveThrow").OnServerInvoke = function(player: Player, payload: any)
		return onResolveThrow(player, payload)
	end
end

function LaunchService:Start()
	Players.PlayerRemoving:Connect(function(player: Player)
		sessions[player] = nil
		readyAt[player] = nil
	end)
end

return LaunchService
