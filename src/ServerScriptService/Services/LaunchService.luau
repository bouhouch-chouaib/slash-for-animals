--!strict
-- Plateforme, jauge, modes Lancer et Sniper (doc 02 §4 à §6). Le serveur décide de tout :
--   • la valeur de jauge, recalculée à partir de l'heure de départ du curseur et de l'heure de
--     réception du clic (le client n'envoie aucune valeur) ;
--   • la Range effective, le biome et le point de chute, plafonnés au dernier biome débloqué ;
--   • Lancer : si le REBOND est proposé, et s'il a été pressé dans sa fenêtre ; l'espèce touchée ;
--   • Sniper : le chrono de 7 s, l'animal visé parmi ceux qui traversent vraiment le couloir (Shared/LaneTraffic) et
--     pas au-delà du mur de la Range (ou un au hasard à la fin du chrono), puis le retour du joueur à son plot.
-- Le client joue le spectacle (LaunchController, ThrowController, SniperController,
-- CinematicController).
-- Un animal de passage dans le couloir, d'un événement météo (WeatherService) ou mystère (MysteryService), prend une part
-- des tirages du Lancer ; les deux peuvent y être en même temps. En Sniper, le joueur le vise comme les autres.
-- Pendant le traîneau de Noël, un cadeau se vise au Sniper à la place d'un animal, et la lame du Lancer en décroche un
-- par chance, en plus de l'animal (GiftService).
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
local Products = require(ReplicatedStorage.Config.Products)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local World = require(ReplicatedStorage.Config.World)
local Zones = require(ReplicatedStorage.Config.Zones)
local CurrentBlade = require(ReplicatedStorage.Shared.CurrentBlade)
local GaugeMath = require(ReplicatedStorage.Shared.GaugeMath)
local GiftMath = require(ReplicatedStorage.Shared.GiftMath)
local Lane = require(ReplicatedStorage.Shared.Lane)
local LaneMath = require(ReplicatedStorage.Shared.LaneMath)
local LaneTraffic = require(ReplicatedStorage.Shared.LaneTraffic)
local Crossing = require(ReplicatedStorage.Shared.Crossing)
local Net = require(ReplicatedStorage.Shared.Net)
local RollMath = require(ReplicatedStorage.Shared.RollMath)
local Signal = require(ReplicatedStorage.Shared.Signal)
local SniperMath = require(ReplicatedStorage.Shared.SniperMath)
local TrainingMath = require(ReplicatedStorage.Shared.TrainingMath)
local WeatherMath = require(ReplicatedStorage.Shared.WeatherMath)
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)
local CaptureService = require(ServerScriptService.Services.CaptureService)
local DataService = require(ServerScriptService.Services.DataService)
local GiftService = require(ServerScriptService.Services.GiftService)
local MysteryService = require(ServerScriptService.Services.MysteryService)
local PlotService = require(ServerScriptService.Services.PlotService)
local StreamingService = require(ServerScriptService.Services.StreamingService)
local TrainingService = require(ServerScriptService.Services.TrainingService)
local WeatherService = require(ServerScriptService.Services.WeatherService)

local PLAYERS_GROUP = "Players" -- groupe de collision des personnages
local MAX_KEY = 64 -- nom d'un passage du couloir (Shared/LaneTraffic)

type Result = { ok: boolean, reason: string?, [string]: any }
-- Animal de passage, sa part des tirages, et le seul biome où il est (nil : tous)
type Guest = { Id: string, Chance: number, Zone: string? }

type Session = {
	-- Gauge : curseur en route ; Flying : lame en vol (Lancer) ; Aiming : saut puis concentration
	-- (Sniper) ; Returning : animal choisi, le joueur va être ramené à son plot (Sniper)
	State: "Gauge" | "Flying" | "Aiming" | "Returning",
	Mode: string,
	StartAt: number, -- heure serveur (GetServerTimeNow) du départ du curseur
	ReleasedAt: number, -- os.clock() à l'arrêt de la jauge
	Exceptional: boolean,
	ShowTier: number, -- palier du spectacle, selon la lame et la jauge (Launch.ShowTiers)
	Effective: number, -- Range effective après jauge et bonus
	Cap: number, -- fin du dernier biome débloqué
	Unlocked: number, -- index de ce biome
	Spot: LaneMath.Placement,
	LateralX: number, -- où la lame tombe en travers du couloir
	FlightTime: number,
	Windup: number, -- élan : avant le décollage (Sniper), ou jusqu'au départ de la lame (Lancer), le temps des dés
	ReboundOffered: boolean,
	Limit: number, -- mode Sniper : distance du mur de la Range
	Eye: number, -- mode Sniper : distance d'où le joueur regarde, au début de la visée
	Rewind: number, -- mode Sniper : de combien il peut reculer (Launch.Sniper.Rewind)
	Guests: { Guest }, -- animaux de passage à l'arrêt de la jauge : ils le restent jusqu'au tirage
	Dice: CaptureService.Dice?, -- mode Lancer : lancés dès la jauge, utilisés à l'impact
	Prize: string?, -- uid de l'animal capturé, en main au retour
	Training: number, -- secondes d'entraînement que vaut la prise, selon la jauge (Launch.CatchRange)
	RangeGain: number, -- Range de la prise, versée au retour
	Ticket: boolean?, -- ticket du prochain biome utilisé
	Lure: Animals.Animal?, -- mode Lancer : espèce de l'appât
	Clip: boolean?, -- mode Lancer : prise imposée par la commande de debug /clip (pas d'appât à consommer)
	First: boolean?, -- toute première prise du tutoriel : la même pour tous (Config/Tutorial.FirstCatch)
	Second: boolean?, -- deuxième prise du tutoriel : son résultat est promis (Config/Tutorial.SecondCatch)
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
local LANE_LENGTH = WorldLayout.laneLength(Zones.Layout, LAST_ZONE)
-- Au-delà, le vol ne s'allonge plus que de FarSeconds (Launch.Lane)
local SHOW_LENGTH = WorldLayout.laneLength(Zones.Layout, math.min(LAST_ZONE, Launch.Lane.ShowZones))

local LaunchService = {}

local clips: { [Player]: { Species: string, Zone: string } } = {} -- commande de debug /clip

-- (player, outcome) : un lancer ou un saut est conclu, l'animal est tiré et remis
LaunchService.ThrowResolved = Signal.new()
-- (player) : le spectacle est fini, le joueur est de retour devant sa base
LaunchService.Returned = Signal.new()
-- (player) : sa jauge s'ouvre, puis il l'arrête (MetricsService)
LaunchService.GaugeOpened = Signal.new()
LaunchService.GaugeStopped = Signal.new()

local sessions: { [Player]: Session } = {}
local dashRemote: RemoteEvent
local readyAt: { [Player]: number } = {} -- os.clock() à partir duquel une nouvelle jauge est acceptée
local rng = Random.new()
local traffic: LaneTraffic.Traffic
-- Passages déjà capturés par ce joueur : ils ne se prennent pas deux fois
local taken: { [Player]: { string } } = {}
local TAKEN_KEPT = 8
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

-- Durée du vol jusqu'à cette distance
local function flightTime(distance: number, minSeconds: number, maxSeconds: number): number
	return LaneMath.flightTime(distance, SHOW_LENGTH, minSeconds, maxSeconds, LANE_LENGTH, Launch.Lane.FarSeconds)
end

-- Chances de chaque espèce à cet endroit : celles de la paire de portes où l'on arrive
local function speciesAt(zoneId: string, progress: number): ({ string }, { number })
	return RollMath.laneProbabilities(Animals.forZone(zoneId), Rolls.RankOneIn, progress, Rolls.DoorPairs)
end

-- Espèce tirée à cet endroit : plus elle est rare dans le biome, moins elle a de chances de sortir.
-- Retourne l'espèce et sa cote à cet endroit. Sert aussi aux tests en playtest.
function LaunchService:DrawSpecies(zoneIndex: number, progress: number): (Animals.Animal, number)
	local zone = Zones.List[math.clamp(zoneIndex, 1, LAST_ZONE)]
	local ids, probs = speciesAt(zone.Id, progress)
	local index = RollMath.pick(probs, random)
	return Animals.ById[ids[index]], 1 / probs[index]
end

-- La même, relevée par la malchance du joueur (Config/Rolls.Pity). Rend aussi sa malchance s'il garde cet animal.
local function drawFor(debt: number, zoneIndex: number, progress: number): (Animals.Animal, number, number)
	local ids, probs = speciesAt(Zones.List[zoneIndex].Id, progress)
	local rare = table.create(#ids, false)
	for index, id in ids do
		rare[index] = Animals.ById[id].Rank >= Rolls.Pity.Rank
	end
	local raised, normal = RollMath.withPity(probs, rare, debt, Rolls.Pity)
	local index = RollMath.pick(raised, random)
	return Animals.ById[ids[index]], 1 / probs[index], RollMath.debtAfter(normal, debt, rare[index])
end

-- Debug /clip : le prochain Lancer du joueur va dans ce biome, sur cette espèce, avec la plus grande attaque
-- (nil : annule). Le biome est vérifié par l'appelant (ClipMath).
function LaunchService:ForceClip(player: Player, species: string?, zone: string?)
	clips[player] = if species and zone then { Species = species, Zone = zone } else nil
end

-- Un /clip attend encore son Lancer
function LaunchService:HasClip(player: Player): boolean
	return clips[player] ~= nil
end

-- Il quitte la bande sans tirer : rien ne le dit au serveur, et sa jauge ne compte plus (elle serait refusée)
function LaunchService:IsBusy(player: Player): boolean
	local session = sessions[player]
	if session and session.State == "Gauge" then
		local root = aliveRoot(player)
		return root ~= nil and onStrip(root)
	end
	return session ~= nil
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

	-- Tutoriel : le mode est imposé, et la jauge ne s'ouvre qu'à ses étapes (Config/Tutorial.Modes)
	local step = data.TutorialStep
	if step < Tutorial.Steps.Done then
		mode = Tutorial.Modes[step]
		if not mode then
			return fail("Tutorial")
		end
	elseif data.Settings.PreferredMode ~= mode then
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
		ShowTier = 1,
		Effective = 0,
		Cap = 0,
		Unlocked = 1,
		Spot = { zoneIndex = 1, progress = 0, distance = 0 },
		LateralX = 0,
		FlightTime = 0,
		Windup = 0,
		ReboundOffered = false,
		Limit = 0,
		Rewind = 0,
		Eye = 0,
		Guests = {},
		Dice = nil,
		Training = 0,
		RangeGain = 0,
		First = step == Tutorial.Steps.Hunt,
		Second = step == Tutorial.Steps.HuntAgain,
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

-- Achats qui décident du biome (doc 05 §9) : la jauge ne choisit plus que l'endroit, entre `From` et `To`.
--   Appât (Lancer seulement) : le biome de l'espèce, dans le secteur où elles passent toutes.
--   Ticket : le biome d'après le dernier débloqué.
--   Clip (debug /clip, Lancer seulement) : comme un appât, et la plus grande attaque.
local function special(player: Player, session: Session, data: any, g: number)
	local clip = if session.Mode == "Throw" then clips[player] else nil
	local lured = if clip
		then Animals.ById[clip.Species]
		elseif session.Mode == "Throw" then Animals.ById[data.Lure.Id]
		else nil
	local zone = if clip
		then Zones.ById[clip.Zone]
		elseif lured then Zones.ById[data.Lure.Zone]
		else Zones.List[session.Unlocked + 1]
	if not zone or zone.Index > LAST_ZONE or (not lured and data.Ticket <= 0) then
		return
	end
	local span = if lured then Products.Moments.Lure else Products.Moments.Ticket
	local power = math.min(g / Launch.Gauge.PowerMax, 1)
	if clip then
		clips[player] = nil
		session.Clip = true
		session.ShowTier = Launch.ShowTiers.Count
	end
	session.Lure = lured
	session.Ticket = lured == nil
	session.Unlocked = zone.Index
	session.Cap = LaneMath.unlockedCap(zone.RangeRequired, Zones.List, LAST_ZONE)
	session.Spot, session.Effective =
		LaneMath.placeIn(zone.Index, span.From + (span.To - span.From) * power, Zones.List, LAST_ZONE, Zones.Layout)
end

-- L'animal est remis : l'achat a servi
local function useSpecial(player: Player, session: Session)
	local data = DataService:GetData(player)
	if data and session.Lure and not session.Clip then
		DataService:Set(player, "Lure", { Id = "", Zone = "" })
	elseif data and session.Ticket then
		DataService:Set(player, "Ticket", math.max(data.Ticket - 1, 0))
	end
end

-- Jauge arrêtée, commun aux deux modes : Range effective, biome, point d'arrivée
local function aim(player: Player, session: Session, data: any, g: number, lateralSpread: number)
	local gauge = Launch.Gauge
	local range = math.max(tonumber(data.Range) or 0, 0)
	local target = LaneMath.targetFraction(range, tonumber(data.Settings.TargetRange) or 0)

	session.Exceptional = GaugeMath.isExceptional(g, gauge)
	session.Training = TrainingMath.catchSeconds(g, session.Exceptional, gauge.PowerMax, Launch.CatchRange)
	session.ShowTier = GaugeMath.showTier(g, CurrentBlade.get(player).Order, Launch.ShowTiers, gauge)
	session.Unlocked = LaneMath.unlockedIndex(range, Zones.List, LAST_ZONE)
	session.Cap = LaneMath.unlockedCap(range, Zones.List, LAST_ZONE)
	session.Effective =
		LaneMath.effectiveRange(range, g, gauge.PowerMax, Launch.Exceptional.DistanceMult, target, session.Cap)
	session.Spot = LaneMath.locate(session.Effective, Zones.List, LAST_ZONE, Zones.Layout, session.Unlocked)
	special(player, session, data, g)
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

-- Pose le joueur face à sa base
local function sendHome(player: Player)
	local home = PlotService:HomeCFrame(player)
	local root = aliveRoot(player)
	if not home or not root then
		return
	end
	-- Le hub a pu sortir de la zone chargée du joueur pendant le saut : on le redemande d'abord. Jamais longtemps :
	-- l'image se rouvrirait dans le couloir
	local streamed = false
	task.spawn(function()
		pcall(function()
			player:RequestStreamAroundAsync(home.Position, Launch.Return.StreamSeconds)
		end)
		streamed = true
	end)
	local limit = os.clock() + Launch.Return.StreamSeconds
	while not streamed and os.clock() < limit do
		task.wait()
	end
	if root.Parent and player.Parent then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = home
	end
end

-- La prise est faite : la Range qu'elle rapporte, et le biome qu'elle débloque. Versée au retour, pour que rien ne bouge
-- pendant le spectacle. Pas pendant le tutoriel, qui compte sa Range
local function earn(player: Player, session: Session, result: CaptureService.Result)
	local data = DataService:GetData(player)
	if not data or data.TutorialStep < Tutorial.Steps.Done then
		return
	end
	local gain = TrainingService:Worth(player, session.Training)
	session.RangeGain = gain
	result.range = gain
	local zone = LaneMath.unlockedIndex(data.Range + gain, Zones.List, LAST_ZONE)
	if zone > LaneMath.unlockedIndex(data.Range, Zones.List, LAST_ZONE) then
		result.biome = Zones.List[zone].Id
	end
end

-- Ramène le joueur face à sa base, l'animal capturé dans les mains, et clôt la session (fin du spectacle, ou client
-- muet). `stay` : il reste où il est
local function bringBack(player: Player, session: Session, stay: boolean?)
	if sessions[player] ~= session then
		return
	end
	sessions[player] = nil
	readyAt[player] = os.clock() + (if session.Mode == "Sniper" then Launch.Sniper.Cooldown else Launch.Throw.Cooldown)

	if not stay then
		sendHome(player)
	end
	if session.Prize and player.Parent then
		PlotService:Hold(player, session.Prize)
	end
	if session.RangeGain > 0 and DataService:IsLoaded(player) then
		DataService:Increment(player, "Range", session.RangeGain)
	end
	LaunchService.Returned:Fire(player)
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

	local data = DataService:GetData(player)
	local debt = if data then data.Pity.Species else 0
	local animal, oneIn, debtAfter = drawFor(debt, spot.zoneIndex, spot.progress)
	local wished = if session.First then Tutorial.FirstCatch else nil
	local chosen = if wished then Animals.ById[wished.Id] else session.Lure
	if chosen then
		local ids, probs = speciesAt(Zones.List[spot.zoneIndex].Id, spot.progress)
		animal, debtAfter = chosen, debt
		oneIn = 1 / probs[table.find(ids, animal.Id) or 1]
	end
	-- Les animaux de passage dans ce biome (après le REBOND) prennent chacun leur part des tirages
	local zone = Zones.List[spot.zoneIndex]
	local guests = if chosen then {} else guestsIn(session.Guests, zone.Id)
	oneIn = WeatherMath.shared(oneIn, guestShare(guests))
	local roll = rng:NextNumber()
	for _, guest in guests do
		if roll >= 0 and roll < guest.Chance then
			animal, oneIn = Animals.ById[guest.Id], 1 / guest.Chance
			debtAfter = debt
		end
		roll -= guest.Chance
	end

	session.State = "Returning"

	if data and rebound then
		data.Stats.Rebounds += 1
		DataService:Replicate(player, "Stats")
	end

	-- La cible est fixée : mutation, taille, cote, palier, et l'animal est remis tout de suite (dans le sac)
	local dice = session.Dice or CaptureService:RollDice(player, session.Exceptional)
	local result = if dice
		then CaptureService:Capture(player, animal.Id, oneIn, dice, zone.Id, session.ShowTier, wished)
		else nil
	session.Prize = if result then result.uid else nil
	if result then
		earn(player, session, result)
		useSpecial(player, session)
		if data then
			data.Pity.Species = debtAfter
		end
	end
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
		gift = if result and not session.Gone then GiftService:Throw(player, zone) else nil,
	}
end

local function releaseThrow(player: Player, session: Session, data: any, g: number): Result
	local throw = Launch.Throw
	aim(player, session, data, g, throw.LateralSpread)
	-- Un geste et un vol plus grands avec la lame et la jauge (Launch.ShowTiers, Config/LancerTiers)
	local tier = LancerTiers.forTier(session.ShowTier)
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
	session.ReboundOffered = not session.Lure
		and not session.First
		and rng:NextNumber() < Launch.Rebound.Chance
		and bounced.distance - session.Spot.distance >= Launch.Rebound.MinGain

	-- Les dés roulent tout de suite, pendant l'élan (doc 02 §5)
	session.Dice = CaptureService:RollDice(player, session.Exceptional)
	session.Windup = throw.WindupSeconds
	if session.Dice then
		-- Plus la lame a de dés, plus il y a de multiplications à montrer
		local reels = Cinematic.reels(#session.Dice.Types, session.Exceptional, true)
		session.Windup = math.max(throw.WindupSeconds, reels.EndAt)
	end
	if session.First then
		-- Toute première capture : plus courte, sans rouleaux (Cinematic.First)
		session.Windup, session.FlightTime = Cinematic.First.WindupSeconds, Cinematic.First.FlightSeconds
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
		dice = if session.Dice and not session.First then CaptureService.dicePayload(session.Dice) else nil,
		first = session.First,
	}
end

----------------------------------------------------------------------------------------------------
-- Mode Sniper

-- Un animal visé (ou tiré au hasard) : qui, où, et d'où il vient
type Prey = { Key: string, Animal: Animals.Animal, OneIn: number, Zone: Zones.Zone, Position: Vector3 }

-- Tout ce qui traverse ce biome à cette heure
local function passagesIn(zoneIndex: number, time: number): { LaneTraffic.Passage }
	local list: { LaneTraffic.Passage } = {}
	for doorIndex in traffic.Doors[zoneIndex] do
		for _, passage in traffic:Around(zoneIndex, doorIndex, time) do
			table.insert(list, passage)
		end
	end
	for _, visits in { WeatherService:Visits(), MysteryService:Visits() } do
		for _, visit in visits do
			for _, passage in traffic:Guests(visit, zoneIndex, time) do
				table.insert(list, passage)
			end
		end
	end
	return list
end

-- L'animal de ce passage à cette heure, nil s'il n'est plus là ou s'il est au-delà du mur. `grace` : il vient
-- peut-être d'arriver en face (trajet de la demande). `from`, `to` : distances entre lesquelles il est à portée
local function preyOf(
	player: Player,
	passage: LaneTraffic.Passage,
	time: number,
	grace: number,
	from: number,
	to: number
): Prey?
	if table.find(taken[player] or {}, passage.Key) then
		return nil
	end
	local track = traffic:Track(passage)
	local _, gone = track:To(time - grace)
	if gone or passage.Start > time then
		return nil
	end
	local distance = track:To(time)
	local x, z = Crossing.at(track.Path, distance)
	if -z > to or -z < from then
		return nil
	end
	return {
		Key = passage.Key,
		Animal = Animals.ById[passage.Id],
		OneIn = passage.OneIn,
		Zone = Zones.List[passage.Zone],
		Position = Vector3.new(x, 0, z),
	}
end

-- Sans clic (TimeoutPick = "Uniform") : chacun des animaux à portée devant le joueur a la même chance. S'il n'y en a
-- aucun, un animal sort au point d'arrivée : un saut ne rate jamais. `rewind` : de combien le joueur a reculé
local function anyPrey(player: Player, session: Session, time: number, rewind: number): Prey
	local from, to = session.Eye - rewind, session.Limit
	if rewind > 0 then
		to = math.min(to, from + Launch.Sniper.Rewind.Ahead)
	end
	local list: { Prey } = {}
	local layout = Zones.Layout
	for zoneIndex = WorldLayout.zoneAt(from, layout, LAST_ZONE), WorldLayout.zoneAt(to, layout, LAST_ZONE) do
		for _, passage in passagesIn(zoneIndex, time) do
			local prey = preyOf(player, passage, time, 0, from, to + Launch.Wall.Slack)
			-- Encore dans le noir de sa porte : on ne le voit pas
			if prey and math.abs(prey.Position.X) < World.Lane.Width / 2 then
				table.insert(list, prey)
			end
		end
	end
	if #list > 0 then
		return list[rng:NextInteger(1, #list)]
	end
	local spot = session.Spot
	local animal, oneIn = LaunchService:DrawSpecies(spot.zoneIndex, spot.progress)
	return {
		Key = "",
		Animal = animal,
		OneIn = oneIn,
		Zone = Zones.List[spot.zoneIndex],
		Position = lanePoint(spot.distance, session.LateralX),
	}
end

-- Animal choisi (ou tiré au hasard) : le saut est conclu
local function resolveSniper(player: Player, session: Session, key: string?, rewind: number): Result
	local sniper = Launch.Sniper
	local time = Workspace:GetServerTimeNow()
	local aimed: Prey? = nil
	if key and GiftMath.isKey(key) then
		-- Un cadeau : ni dés ni animal, il s'ouvrira au retour. Ticket et appât sont gardés
		local prize, position, zone =
			GiftService:Aim(player, key, session.Eye - rewind, session.Limit + Launch.Wall.Slack)
		if prize and zone then
			session.State = "Returning"
			task.delay(sniper.ReturnTimeout, bringBack, player, session)
			return {
				ok = true,
				key = key,
				random = false,
				zoneId = zone.Id,
				distance = session.Spot.distance,
				position = position,
				gift = prize,
			}
		end
	elseif key then
		local visits = table.clone(WeatherService:Visits())
		table.move(MysteryService:Visits(), 1, #MysteryService:Visits(), #visits + 1, visits)
		local passage = traffic:Find(key, visits, time)
		local from, to = session.Eye - rewind, session.Limit + Launch.Wall.Slack
		aimed = if passage then preyOf(player, passage, time, sniper.SelectGrace, from, to) else nil
	end
	local chosen = aimed or anyPrey(player, session, time, rewind)
	local spot = session.Spot

	session.State = "Returning"
	task.delay(sniper.ReturnTimeout, bringBack, player, session)

	local list = taken[player] or {}
	taken[player] = list
	table.insert(list, 1, chosen.Key)
	list[TAKEN_KEPT + 1] = nil

	-- La cible est fixée : les dés roulent, puis mutation, taille, cote, palier, et l'animal
	-- est remis tout de suite
	local dice = CaptureService:RollDice(player, session.Exceptional)
	local promised = if session.Second then Tutorial.SecondCatch else nil
	local result = if dice
		then CaptureService:Capture(
			player,
			chosen.Animal.Id,
			chosen.OneIn,
			dice,
			chosen.Zone.Id,
			session.ShowTier,
			promised
		)
		else nil
	session.Prize = if result then result.uid else nil
	if result then
		earn(player, session, result)
		useSpecial(player, session)
	end

	local outcome: Outcome = {
		Mode = session.Mode,
		Exceptional = session.Exceptional,
		Rebound = false,
		ZoneId = chosen.Zone.Id,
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
		key = chosen.Key,
		random = aimed == nil,
		zoneId = chosen.Zone.Id,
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
	-- Variante du décollage : plus grande avec la lame et la jauge (Launch.ShowTiers)
	local tier = DashTiers.forTier(session.ShowTier)
	session.Windup = DashTiers.get(tier).Windup

	-- Point de vue de la concentration, et le mur de la Range : jamais avant le point d'arrivée (EXCEPTIONNEL)
	local start = { x = root.Position.X, y = root.Position.Y, z = root.Position.Z }
	local landing = { x = session.LateralX, y = 0, z = -spot.distance }
	local view = SniperMath.focus(start, landing, sniper.Focus)
	local range = math.max(tonumber(data.Range) or 0, 0)
	local target = LaneMath.targetFraction(range, tonumber(data.Settings.TargetRange) or 0)
	local full = LaneMath.fullPower(range, target, Zones.List, LAST_ZONE, Zones.Layout)
	if session.Ticket then -- le mur recule jusqu'au bout du biome offert
		full = LaneMath.placeIn(spot.zoneIndex, Products.Moments.Ticket.To, Zones.List, LAST_ZONE, Zones.Layout)
	end
	session.Limit = math.max(full.distance, spot.distance) + Launch.Wall.Ahead
	session.Eye = -view.from.z
	session.Rewind = SniperMath.rewindRoom(session.Eye, sniper.Rewind)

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

	-- La visée n'a pas de limite de temps ; une visée oubliée (joueur parti, client planté) est annulée d'office
	local focusAt = session.Windup + session.FlightTime
	task.delay(focusAt + sniper.AimIdleSeconds + sniper.SelectTimeout, function()
		if sessions[player] == session and session.State == "Aiming" then
			bringBack(player, session)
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
		focusSeconds = sniper.FocusSeconds,
		limit = session.Limit,
		rewind = session.Rewind,
		view = { from = vector(view.from), to = vector(view.to), look = vector(view.look) },
	}
end

local function onSelectTarget(player: Player, key: any, rewind: any): Result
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
	-- Plus de chrono : resolveSniper vérifie que l'animal est là et à portée
	local valid = type(key) == "string" and #key <= MAX_KEY
	return resolveSniper(player, session, if valid then key else nil, SniperMath.rewindBy(rewind, session.Rewind))
end

-- Le joueur renonce à viser : retour au hub, sans capture ni dés, ticket et appât gardés
local function onCancelAim(player: Player): Result
	local session = sessions[player]
	if not session or session.State ~= "Aiming" then
		return fail("NoHunt")
	end
	local data = DataService:GetData(player)
	if not data or data.TutorialStep < Tutorial.Steps.Done then
		return fail("Tutorial") -- le tutoriel mène jusqu'à la prise
	end
	bringBack(player, session)
	return { ok = true }
end

local function onCaptureFinished(player: Player)
	local session = sessions[player]
	if session and session.State == "Returning" then
		bringBack(player, session)
	elseif session and session.State == "Flying" and session.Mode == "Throw" then
		session.Gone = true
	elseif not session and readyAt[player] then
		-- Déjà ramené d'office (ReturnTimeout) pendant que son spectacle durait encore : la scène l'a remis dans le
		-- couloir. Ou il redemande, car il ne se voit pas rentré (Homecoming)
		sendHome(player)
	end
end

----------------------------------------------------------------------------------------------------

local function releaseGauge(player: Player, shownAt: any): Result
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

	-- Ce que le joueur voyait en appuyant : l'heure donnée par son client si elle est plausible. Sinon, heure de réception
	-- moins le trajet aller (demi-ping, plafonné) et les deux images perdues à l'envoi et à la lecture de la demande
	local gauge = Launch.Gauge
	local travel = gauge.FrameCompensation + math.clamp(player:GetNetworkPing() / 2, 0, gauge.MaxPingCompensation)
	local pressedAt = GaugeMath.pressTime(shownAt, Workspace:GetServerTimeNow(), travel, gauge)
	local elapsed = pressedAt - session.StartAt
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
	-- Toute première prise : la même pour tous, et PASSER marche dès le lancer. Rien à gagner à être pressé
	if elapsed < landing - throw.ResolveGrace and not session.First then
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

	-- Graine des passages du couloir, la même pour tous (Shared/Lane)
	local seed = rng:NextInteger(1, 2 ^ 31 - 2)
	traffic = Lane.traffic(seed)
	Workspace:SetAttribute(Lane.SeedAttribute, seed)

	dashRemote = Net.event("SniperDash")
	Net.func("StartGauge").OnServerInvoke = function(player: Player, mode: any)
		StreamingService:Hurry(player)
		local result = startGauge(player, mode)
		if result.ok then
			LaunchService.GaugeOpened:Fire(player)
		end
		return result
	end
	Net.func("ReleaseGauge").OnServerInvoke = function(player: Player, shownAt: any)
		local result = releaseGauge(player, shownAt)
		if result.ok then
			LaunchService.GaugeStopped:Fire(player)
		end
		return result
	end
	Net.func("ResolveThrow").OnServerInvoke = function(player: Player, payload: any)
		return onResolveThrow(player, payload)
	end
	Net.func("SelectTarget").OnServerInvoke = function(player: Player, key: any, rewind: any)
		return onSelectTarget(player, key, rewind)
	end
	Net.func("CancelAim").OnServerInvoke = function(player: Player)
		return onCancelAim(player)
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
		taken[player] = nil
		clips[player] = nil
	end)
end

return LaunchService
