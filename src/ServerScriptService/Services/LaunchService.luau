--!strict
-- Plateforme, jauge, modes Lancer et Sniper (doc 02 §4 à §6). Le serveur décide de tout :
--   • la valeur de jauge, recalculée à partir de l'heure de départ du curseur et de l'heure de
--     réception du clic (le client n'envoie aucune valeur) ;
--   • la Range effective, le biome et le point de chute, plafonnés au dernier biome débloqué ;
--   • Lancer : si le REBOND est proposé, et s'il a été pressé dans sa fenêtre ; l'espèce touchée ;
--   • Sniper : les 7 animaux autour du point d'arrivée (espèce, rang, place), le chrono de 7 s,
--     l'animal choisi (ou un au hasard à la fin du chrono), puis le retour du joueur à son plot.
-- Le client joue le spectacle (LaunchController, ThrowController, SniperController,
-- CinematicController).
-- Un animal de passage dans le couloir, d'un événement météo (WeatherService) ou mystère (MysteryService), prend une part
-- des tirages ; les deux peuvent y être en même temps.
-- Les dés, la mutation, la taille et la remise de l'animal sont faits par CaptureService, appelé
-- ici aux moments fixés par le GDD §7 : les dés juste après la jauge en Lancer et juste après le
-- choix en Sniper ; la capture quand la cible est fixée (impact, verrouillage).

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Animals = require(ReplicatedStorage.Config.Animals)
local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local DashTiers = require(ReplicatedStorage.Config.DashTiers)
local LancerTiers = require(ReplicatedStorage.Config.LancerTiers)
local Launch = require(ReplicatedStorage.Config.Launch)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local World = require(ReplicatedStorage.Config.World)
local Zones = require(ReplicatedStorage.Config.Zones)
local GaugeMath = require(ReplicatedStorage.Shared.GaugeMath)
local LaneMath = require(ReplicatedStorage.Shared.LaneMath)
local Net = require(ReplicatedStorage.Shared.Net)
local PlotMath = require(ReplicatedStorage.Shared.PlotMath)
local RollMath = require(ReplicatedStorage.Shared.RollMath)
local Signal = require(ReplicatedStorage.Shared.Signal)
local SniperMath = require(ReplicatedStorage.Shared.SniperMath)
local WeatherMath = require(ReplicatedStorage.Shared.WeatherMath)
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)
local CaptureService = require(ServerScriptService.Services.CaptureService)
local DataService = require(ServerScriptService.Services.DataService)
local MysteryService = require(ServerScriptService.Services.MysteryService)
local PlotService = require(ServerScriptService.Services.PlotService)
local TrainingService = require(ServerScriptService.Services.TrainingService)
local WeatherService = require(ServerScriptService.Services.WeatherService)

local PLAYERS_GROUP = "Players" -- groupe de collision des personnages

type Result = { ok: boolean, reason: string?, [string]: any }
-- Animal de passage, sa part des tirages, et le seul biome où il est (nil : tous)
type Guest = { Id: string, Chance: number, Zone: string? }

-- Un des 7 animaux du mode Sniper : le serveur garde la vérité, le client n'en reçoit qu'une copie
type Prey = {
	Uid: number,
	Animal: Animals.Animal,
	OneIn: number,
	Position: Vector3,
}

type Session = {
	-- Gauge : curseur en route ; Flying : lame en vol (Lancer) ; Aiming : saut puis concentration
	-- (Sniper) ; Returning : animal choisi, le joueur va être ramené à son plot (Sniper)
	State: "Gauge" | "Flying" | "Aiming" | "Returning",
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
	Windup: number, -- élan : avant le décollage (Sniper), ou jusqu'au départ de la lame (Lancer), le temps des dés
	ReboundOffered: boolean,
	Prey: { Prey }, -- mode Sniper
	Guests: { Guest }, -- animaux de passage à l'arrêt de la jauge : ils le restent jusqu'au tirage
	Dice: CaptureService.Dice?, -- mode Lancer : lancés dès la jauge, utilisés à l'impact
	Prize: string?, -- uid de l'animal capturé, en main au retour
	Gone: boolean?, -- mode Lancer : le client a arrêté le spectacle avant l'impact, il reste où il est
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
	Capture: CaptureService.Result?, -- mutation, taille, cote, palier (nil si la remise a échoué)
}

local LAST_ZONE = Zones.lastPlayableIndex()
local LANE_LENGTH = WorldLayout.laneLength(Zones.Layout.ZoneLength, LAST_ZONE)
-- Au-delà, le vol ne s'allonge plus que de FarSeconds (Launch.Lane)
local SHOW_LENGTH = WorldLayout.laneLength(Zones.Layout.ZoneLength, math.min(LAST_ZONE, Launch.Lane.ShowZones))

local LaunchService = {}

-- (player, outcome) : un lancer ou un saut est conclu, l'animal est tiré et remis
LaunchService.ThrowResolved = Signal.new()

local sessions: { [Player]: Session } = {}
local dashRemote: RemoteEvent
local readyAt: { [Player]: number } = {} -- os.clock() à partir duquel une nouvelle jauge est acceptée
local rng = Random.new()
local stripPad: BasePart

local function fail(reason: string): Result
	return { ok = false, reason = reason }
end

local function random(): number
	return rng:NextNumber()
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

-- Palier du spectacle à ce point d'arrivée
local function showTier(spot: LaneMath.Placement): number
	return LaneMath.showTier(spot.zoneIndex, Launch.ShowTiers.Biomes, Launch.ShowTiers.Count)
end

-- Durée du vol jusqu'à cette distance
local function flightTime(distance: number, minSeconds: number, maxSeconds: number): number
	return LaneMath.flightTime(distance, SHOW_LENGTH, minSeconds, maxSeconds, LANE_LENGTH, Launch.Lane.FarSeconds)
end

-- Chances de chaque espèce à cet endroit : celles de la paire de portes où l'on arrive
local function speciesAt(zoneId: string, progress: number, maxRank: number?): ({ string }, { number })
	return RollMath.laneProbabilities(Animals.forZone(zoneId), Rolls.RankOneIn, progress, Rolls.DoorPairs, maxRank)
end

-- Espèce tirée à cet endroit : plus elle est rare dans le biome, moins elle a de chances de sortir.
-- Retourne l'espèce et sa cote à cet endroit. Sert aussi aux tests en playtest.
function LaunchService:DrawSpecies(zoneIndex: number, progress: number): (Animals.Animal, number)
	local zone = Zones.List[math.clamp(zoneIndex, 1, LAST_ZONE)]
	local ids, probs = speciesAt(zone.Id, progress)
	local index = RollMath.pick(probs, random)
	return Animals.ById[ids[index]], 1 / probs[index]
end

-- Cote d'une espèce à cet endroit (la même que pour un tirage normal)
local function speciesOneIn(zoneIndex: number, progress: number, animalId: string): number
	local zone = Zones.List[math.clamp(zoneIndex, 1, LAST_ZONE)]
	local ids, probs = speciesAt(zone.Id, progress)
	local index = table.find(ids, animalId)
	return if index then 1 / probs[index] else 1
end

-- Les animaux d'un saut Sniper : tirages indépendants, avec au moins un animal courant
-- (rang ≤ GuaranteedMaxRank). Retourne la liste des espèces. Sert aussi aux tests en playtest.
function LaunchService:DrawPrey(zoneIndex: number, progress: number): { Animals.Animal }
	local sniper = Launch.Sniper
	local zone = Zones.List[math.clamp(zoneIndex, 1, LAST_ZONE)]
	local lowIds, lowProbs = speciesAt(zone.Id, progress, sniper.GuaranteedMaxRank)
	return SniperMath.drawSet(sniper.AnimalCount, sniper.GuaranteedMaxRank, function(animal: Animals.Animal)
		return animal.Rank
	end, function()
		return (LaunchService:DrawSpecies(zoneIndex, progress))
	end, function()
		return Animals.ById[lowIds[RollMath.pick(lowProbs, random)]]
	end, random)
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
	if current and current.State ~= "Gauge" then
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

	PlotService:Hold(player, nil) -- l'animal en main va dans le sac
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
		Windup = 0,
		ReboundOffered = false,
		Prey = {},
		Guests = {},
		Dice = nil,
	}
	return { ok = true, startAt = startAt }
end

-- Animaux de passage dans le couloir en ce moment
local function guestsNow(): { Guest }
	local list: { Guest } = {}
	table.insert(list, WeatherService:Guest() :: any)
	table.insert(list, MysteryService:Guest() :: any)
	return list
end

-- Ceux qu'on peut croiser dans ce biome
local function guestsIn(guests: { Guest }, zoneId: string): { Guest }
	local list: { Guest } = {}
	for _, guest in guests do
		if guest.Zone == nil or guest.Zone == zoneId then
			table.insert(list, guest)
		end
	end
	return list
end

-- Part des tirages prise par tous les animaux de passage
local function guestShare(guests: { Guest }): number
	local share = 0
	for _, guest in guests do
		share += guest.Chance
	end
	return share
end

-- Jauge arrêtée, commun aux deux modes : Range effective, biome, point d'arrivée
local function aim(player: Player, session: Session, data: any, g: number, lateralSpread: number)
	local gauge = Launch.Gauge
	local range = math.max(tonumber(data.Range) or 0, 0)
	local target = LaneMath.targetFraction(range, tonumber(data.Settings.TargetRange) or 0)

	session.Exceptional = GaugeMath.isExceptional(g, gauge)
	session.Unlocked = LaneMath.unlockedIndex(range, Zones.List, LAST_ZONE)
	session.Cap = LaneMath.unlockedCap(range, Zones.List, LAST_ZONE)
	session.Effective =
		LaneMath.effectiveRange(range, g, gauge.PowerMax, Launch.Exceptional.DistanceMult, target, session.Cap)
	session.Spot = LaneMath.locate(session.Effective, Zones.List, LAST_ZONE, Zones.Layout, session.Unlocked)
	session.LateralX = (rng:NextNumber() * 2 - 1) * World.Lane.Width / 2 * lateralSpread
	session.ReleasedAt = os.clock()
	session.Guests = guestsNow()

	if session.Exceptional then
		data.Stats.Exceptional += 1
		DataService:Replicate(player, "Stats")
	end
end

----------------------------------------------------------------------------------------------------
-- Fin d'une capture, commune aux deux modes

-- Ramène le joueur face à sa base, l'animal capturé dans les mains, et clôt la session (fin du spectacle, ou client
-- muet). `stay` : il reste où il est
local function bringBack(player: Player, session: Session, stay: boolean?)
	if sessions[player] ~= session then
		return
	end
	sessions[player] = nil
	readyAt[player] = os.clock() + (if session.Mode == "Sniper" then Launch.Sniper.Cooldown else Launch.Throw.Cooldown)

	local home = PlotService:HomeCFrame(player)
	local root = aliveRoot(player)
	if home and root and not stay then
		-- Le hub a pu sortir de la zone chargée du joueur pendant le saut : on le redemande d'abord
		pcall(function()
			player:RequestStreamAroundAsync(home.Position)
		end)
		if root.Parent and player.Parent then
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			root.CFrame = home
		end
	end
	if session.Prize and player.Parent then
		PlotService:Hold(player, session.Prize)
	end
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
	-- Les animaux de passage dans ce biome (après le REBOND) prennent chacun leur part des tirages
	local zone = Zones.List[spot.zoneIndex]
	local guests = guestsIn(session.Guests, zone.Id)
	oneIn = WeatherMath.shared(oneIn, guestShare(guests))
	local roll = rng:NextNumber()
	for _, guest in guests do
		if roll >= 0 and roll < guest.Chance then
			animal, oneIn = Animals.ById[guest.Id], 1 / guest.Chance
		end
		roll -= guest.Chance
	end

	session.State = "Returning"

	local data = DataService:GetData(player)
	if data and rebound then
		data.Stats.Rebounds += 1
		DataService:Replicate(player, "Stats")
	end

	-- La cible est fixée : mutation, taille, cote, palier, et l'animal est remis tout de suite (dans le sac)
	local dice = session.Dice or CaptureService:RollDice(player, session.Exceptional)
	local result = if dice then CaptureService:Capture(player, animal.Id, oneIn, dice, zone.Id) else nil
	session.Prize = if result then result.uid else nil
	if session.Gone then
		task.defer(bringBack, player, session, true)
	else
		task.delay(Launch.Sniper.ReturnTimeout, bringBack, player, session)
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
		Capture = result,
	}
	LaunchService.ThrowResolved:Fire(player, outcome)

	return {
		ok = true,
		rebound = rebound,
		zoneId = zone.Id,
		distance = spot.distance,
		impact = lanePoint(spot.distance, session.LateralX),
		animal = { id = animal.Id, rank = animal.Rank, oneIn = oneIn },
		result = result,
	}
end

local function releaseThrow(player: Player, session: Session, data: any, g: number): Result
	local throw = Launch.Throw
	aim(player, session, data, g, throw.LateralSpread)
	-- Un geste et un vol plus grands tous les 4 biomes (Launch.ShowTiers, Config/LancerTiers)
	local tier = LancerTiers.forTier(showTier(session.Spot))
	session.FlightTime = flightTime(session.Spot.distance, throw.FlightMin, throw.FlightMax)
		+ LancerTiers.get(tier).Flight.More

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

	-- Les dés roulent tout de suite, pendant l'élan (doc 02 §5)
	session.Dice = CaptureService:RollDice(player, session.Exceptional)
	session.Windup = throw.WindupSeconds
	if session.Dice then
		-- Plus la lame a de dés, plus il y a de multiplications à montrer
		local reels = Cinematic.reels(#session.Dice.Types, session.Exceptional, true)
		session.Windup = math.max(throw.WindupSeconds, reels.EndAt)
	end
	session.Windup += LancerTiers.get(tier).Stage.Windup -- le geste suit les rouleaux

	session.State = "Flying"

	-- Sans nouvelles du client après le vol, le serveur conclut seul, sans rebond
	local window = if session.ReboundOffered then Launch.Rebound.Window else 0
	task.delay(session.Windup + session.FlightTime + window + throw.ResolveTimeout, function()
		-- « Flying » : sinon la prise est déjà tirée, et la session attend la fin du spectacle
		if sessions[player] == session and session.State == "Flying" then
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
		tier = tier,
		impact = lanePoint(session.Spot.distance, session.LateralX),
		windup = session.Windup,
		flightTime = session.FlightTime,
		rebound = { offered = session.ReboundOffered, window = Launch.Rebound.Window },
		dice = if session.Dice then CaptureService.dicePayload(session.Dice) else nil,
	}
end

----------------------------------------------------------------------------------------------------
-- Mode Sniper

-- Animal choisi (ou tiré au hasard) : le saut est conclu
local function resolveSniper(player: Player, session: Session, uid: number?): Result
	local sniper = Launch.Sniper
	local prey = if uid then session.Prey[uid] else nil
	local randomPick = prey == nil
	if not prey then
		-- TimeoutPick = "Uniform" : chacun des animaux présents a la même chance
		prey = session.Prey[rng:NextInteger(1, #session.Prey)]
	end
	local chosen = prey :: Prey
	local spot = session.Spot
	local zone = Zones.List[spot.zoneIndex]

	session.State = "Returning"
	task.delay(sniper.ReturnTimeout, bringBack, player, session)

	-- La cible est fixée : les dés roulent, puis mutation, taille, cote, palier, et l'animal
	-- est remis tout de suite
	local dice = CaptureService:RollDice(player, session.Exceptional)
	local result = if dice then CaptureService:Capture(player, chosen.Animal.Id, chosen.OneIn, dice, zone.Id) else nil
	session.Prize = if result then result.uid else nil

	local outcome: Outcome = {
		Mode = session.Mode,
		Exceptional = session.Exceptional,
		Rebound = false,
		ZoneId = zone.Id,
		Progress = spot.progress,
		Distance = spot.distance,
		AnimalId = chosen.Animal.Id,
		Rank = chosen.Animal.Rank,
		SpeciesOneIn = chosen.OneIn,
		Capture = result,
	}
	LaunchService.ThrowResolved:Fire(player, outcome)

	return {
		ok = true,
		uid = chosen.Uid,
		random = randomPick,
		zoneId = zone.Id,
		distance = spot.distance,
		position = chosen.Position,
		animal = { id = chosen.Animal.Id, rank = chosen.Animal.Rank, oneIn = chosen.OneIn },
		dice = if dice then CaptureService.dicePayload(dice) else nil,
		result = result,
	}
end

local function vector(v: SniperMath.Vec): Vector3
	return Vector3.new(v.x, v.y, v.z)
end

local function releaseSniper(player: Player, session: Session, data: any, g: number, root: BasePart): Result
	local sniper = Launch.Sniper
	aim(player, session, data, g, sniper.LateralSpread)
	local spot = session.Spot
	local zone = Zones.List[spot.zoneIndex]
	session.FlightTime = flightTime(spot.distance, sniper.FlightMin, sniper.FlightMax)
	-- Variante du décollage : une plus grande tous les 4 biomes (Launch.ShowTiers)
	local tier = DashTiers.forTier(showTier(spot))
	session.Windup = DashTiers.get(tier).Windup

	-- Point de vue de la concentration, puis des places visibles de là, dans le couloir et le biome
	local start = { x = root.Position.X, y = root.Position.Y, z = root.Position.Z }
	local landing = { x = session.LateralX, y = 0, z = -spot.distance }
	local view = SniperMath.focus(start, landing, sniper.Focus)
	local d0, d1 = WorldLayout.zoneSpan(spot.zoneIndex, Zones.Layout.ZoneLength)
	local halfLane = World.Lane.Width / 2 - sniper.Scatter.WallMargin
	local drawn = LaunchService:DrawPrey(spot.zoneIndex, spot.progress)
	local guests = guestsIn(session.Guests, zone.Id)
	local share = guestShare(guests)
	local odds: { [string]: number } = {}
	for _, guest in guests do
		odds[guest.Id] = guest.Chance
		local ranks = {}
		for uid, animal in drawn do
			ranks[uid] = animal.Rank
		end
		local slot = WeatherMath.preySlot(ranks, sniper.GuaranteedMaxRank, guest.Chance, random)
		if slot then
			drawn[slot] = Animals.ById[guest.Id]
		end
	end
	local bodies = {}
	for uid, animal in drawn do
		bodies[uid] = { Radius = animal.Height * animal.Long / 2, Height = animal.Height }
	end
	local places = SniperMath.scatter(landing, view, sniper.AnimalCount, sniper.Scatter, sniper.Focus, {
		minX = -halfLane,
		maxX = halfLane,
		minZ = -(d1 - sniper.Scatter.ZoneMargin),
		maxZ = -(d0 + sniper.Scatter.ZoneMargin),
	}, random, bodies)

	local list = {}
	session.Prey = {}
	for uid, animal in drawn do
		local prey: Prey = {
			Uid = uid,
			Animal = animal,
			OneIn = if odds[animal.Id]
				then 1 / odds[animal.Id]
				else WeatherMath.shared(speciesOneIn(spot.zoneIndex, spot.progress, animal.Id), share),
			Position = vector(places[uid]),
		}
		session.Prey[uid] = prey
		list[uid] = {
			uid = uid,
			id = animal.Id,
			rank = animal.Rank,
			oneIn = prey.OneIn,
			position = prey.Position,
			income = PlotMath.speciesIncome(animal.Id, zone.Id, Animals),
		}
	end

	session.State = "Aiming"

	-- Les autres joueurs voient le décollage (DashController) : c'est le serveur qui l'annonce, un client
	-- ne peut ni le déclencher ni le répéter
	for _, other in Players:GetPlayers() do
		if other ~= player then
			dashRemote:FireClient(other, {
				player = player,
				apex = vector(view.from) - Vector3.yAxis * Launch.SniperShow.EyeHeight,
				tier = tier,
				flightTime = session.FlightTime,
			})
		end
	end

	-- Sans nouvelles du client après le chrono, le serveur choisit seul : jamais d'échec
	local focusAt = session.Windup + session.FlightTime
	task.delay(focusAt + sniper.SlowMoDuration + sniper.SelectTimeout, function()
		if sessions[player] == session and session.State == "Aiming" then
			resolveSniper(player, session, nil)
		end
	end)

	return {
		ok = true,
		mode = session.Mode,
		g = g,
		exceptional = session.Exceptional,
		zoneId = zone.Id,
		distance = spot.distance,
		start = root.Position,
		landing = vector(landing),
		tier = tier,
		flightTime = session.FlightTime,
		slowMo = { duration = sniper.SlowMoDuration, timeScale = sniper.TimeScale },
		view = { from = vector(view.from), to = vector(view.to), look = vector(view.look) },
		animals = list,
	}
end

local function onSelectTarget(player: Player, uid: any): Result
	local session = sessions[player]
	if not session or session.State ~= "Aiming" then
		return fail("NoHunt")
	end
	local sniper = Launch.Sniper
	local elapsed = os.clock() - session.ReleasedAt
	local focusAt = session.Windup + session.FlightTime
	if elapsed < focusAt - sniper.SelectGrace then
		return fail("TooEarly") -- le joueur est encore en plein saut
	end
	-- Le choix ne compte que s'il désigne un des 7 animaux, avant la fin du chrono
	local valid = type(uid) == "number"
		and uid == math.floor(uid)
		and session.Prey[uid] ~= nil
		and elapsed <= focusAt + sniper.SlowMoDuration + sniper.SelectGrace
	return resolveSniper(player, session, if valid then uid else nil)
end

local function onCaptureFinished(player: Player)
	local session = sessions[player]
	if session and session.State == "Returning" then
		bringBack(player, session)
	elseif session and session.State == "Flying" and session.Mode == "Throw" then
		session.Gone = true
	end
end

----------------------------------------------------------------------------------------------------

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

	if session.Mode == "Sniper" then
		return releaseSniper(player, session, data, g, root)
	end
	return releaseThrow(player, session, data, g)
end

local function onResolveThrow(player: Player, payload: any): Result
	local session = sessions[player]
	if not session or session.State ~= "Flying" then
		return fail("NoThrow")
	end
	local throw = Launch.Throw
	local elapsed = os.clock() - session.ReleasedAt
	local landing = session.Windup + session.FlightTime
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

-- Les joueurs se traversent : tous se préparent au même point, au centre de la bande
local function passThrough(character: Model)
	local function join(item: Instance)
		if item:IsA("BasePart") then
			item.CollisionGroup = PLAYERS_GROUP
		end
	end
	character.DescendantAdded:Connect(join)
	for _, item in character:GetDescendants() do
		join(item)
	end
end

function LaunchService:Init()
	local hub = Workspace:WaitForChild("Hub")
	local pad = hub:WaitForChild("LaunchStrip"):WaitForChild("Pad")
	assert(pad:IsA("BasePart"), "Hub.LaunchStrip.Pad doit être une Part (voir WorldBuilder)")
	stripPad = pad

	dashRemote = Net.event("SniperDash")
	Net.func("StartGauge").OnServerInvoke = function(player: Player, mode: any)
		return startGauge(player, mode)
	end
	Net.func("ReleaseGauge").OnServerInvoke = function(player: Player)
		return releaseGauge(player)
	end
	Net.func("ResolveThrow").OnServerInvoke = function(player: Player, payload: any)
		return onResolveThrow(player, payload)
	end
	Net.func("SelectTarget").OnServerInvoke = function(player: Player, uid: any)
		return onSelectTarget(player, uid)
	end
	Net.event("CaptureFinished").OnServerEvent:Connect(onCaptureFinished)
end

function LaunchService:Start()
	PhysicsService:RegisterCollisionGroup(PLAYERS_GROUP)
	PhysicsService:CollisionGroupSetCollidable(PLAYERS_GROUP, PLAYERS_GROUP, false)
	local function watch(player: Player)
		player.CharacterAdded:Connect(passThrough)
		if player.Character then
			passThrough(player.Character)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		sessions[player] = nil
		readyAt[player] = nil
	end)
end

return LaunchService
