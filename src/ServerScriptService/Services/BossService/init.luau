--!strict
-- Boss du Nouvel An (doc 14) : un combat par serveur. Le portail du lobby s'ouvre à l'heure (Schedule), ou par les commandes
-- d'essai (/boss, DebugService). D'abord deux vagues de monstres (Shared/BossWave), puis le boss.
--
-- Le serveur décide de la vie, des dégâts, des attaques et de leur heure. Il ne juge pas les esquives le premier : il
-- annonce chaque attaque à l'avance, chaque client juge sur ce que son joueur voit, et le serveur vérifie ensuite que
-- c'est crédible (BossMath.verdict), à partir des positions et des roulades qu'il a gardées (doc 14 §7).
-- À la fin, chacun a son score et son œuf (BossMath.reward), enregistrés avant d'être montrés.
-- Rien n'est affiché ici : le portail, le boss et ses bras, les zones et l'interface sont dans BossController.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Animals = require(ReplicatedStorage.Config.Animals)
local Boss = require(ReplicatedStorage.Config.Boss)
local BossFinale = require(ReplicatedStorage.Config.BossFinale)
local BossScene = require(ReplicatedStorage.Config.BossScene)
local Quests = require(ReplicatedStorage.Config.Quests)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local Zones = require(ReplicatedStorage.Config.Zones)
local BossMath = require(ReplicatedStorage.Shared.BossMath)
local BossWave = require(ReplicatedStorage.Shared.BossWave)
local CurrentBlade = require(ReplicatedStorage.Shared.CurrentBlade)
local GaugeMath = require(ReplicatedStorage.Shared.GaugeMath)
local LaneMath = require(ReplicatedStorage.Shared.LaneMath)
local Net = require(ReplicatedStorage.Shared.Net)
local QuestMath = require(ReplicatedStorage.Shared.QuestMath)
local Signal = require(ReplicatedStorage.Shared.Signal)
local DataService = require(ServerScriptService.Services.DataService)
local LaunchService = require(ServerScriptService.Services.LaunchService)
local PlotService = require(ServerScriptService.Services.PlotService)
local QuestService = require(ServerScriptService.Services.QuestService)
local TrainingService = require(ServerScriptService.Services.TrainingService)
local Arena = require(script.Arena)
local Schedule = require(script.Schedule)

-- Ce qui fait le score
type Tally = {
	Hits: number,
	Dodged: number,
	Attacks: number, -- attaques qui comptent : évitées et reçues
}

type Fighter = Tally & {
	State: "Loading" | "In",
	Character: Model,
	Since: number, -- début du chargement
	Slot: number, -- sa place à l'arrivée
	Part: number, -- sa part de la vie du boss
	History: { BossMath.Sample },
	Rolls: { number },
	Touches: { [number]: boolean }, -- attaques qui l'ont touché, selon son client
	Safes: { number }, -- débuts de ses étourdissements
	StunUntil: number,
	Skipped: boolean, -- il a passé la cinématique en cours
	Bucket: { Tokens: number, At: number },
	ChargeAt: number, -- pas de nouvelle charge sur lui avant cette heure
	Cast: BossWave.Cast, -- les animaux qu'il amène dans les vagues
}

type Foe = BossWave.Mob & { Health: number }

-- Les monstres d'avant le boss
type Wave = {
	Round: number, -- la première, ou la seconde
	Mobs: { Foe },
	Queue: { BossWave.Coming }, -- pas encore arrivés, dans l'ordre
	Total: number, -- vie de tous, en coups de la lame moyenne
	Hit: number, -- ce que fait un coup de cette lame
	NextAt: number, -- prochaine arrivée
	Over: boolean, -- plus personne : tous libérés, ou temps écoulé
}

type Fight = {
	-- Gather : on entre ; Ready : compte à rebours ; Wave : les monstres ; Intro : le titan arrive ; Fight ; End : vaincu
	-- (il explose) ou enfui. Essai sans la vague : Gather, Intro, Ready, Fight
	Phase: "Gather" | "Ready" | "Wave" | "Intro" | "Fight" | "End",
	PhaseEnds: number,
	SceneAt: number, -- début de la cinématique, la même heure pour tous
	Won: boolean,
	Public: boolean, -- ouvert à tous par le portail
	Straight: boolean, -- essai : le boss tout de suite
	Given: Tally?, -- essai : gagné dès l'arrivée, avec ces coups et ces esquives
	InsideAt: number?, -- essai : le premier est arrivé
	Round: number, -- la vague par laquelle on commence
	Wave: Wave?,
	Late: boolean, -- la vague a duré trop longtemps : les monstres restants disparaissent
	Arena: Model,
	Fighters: { [Player]: Fighter },
	Left: { [Player]: Tally }, -- partis en plein combat, encore sur le serveur : leur score compte si le boss tombe
	Slots: number,
	Health: number,
	Full: number,
	Limbs: BossMath.Limbs,
	Second: { At: number, Kind: string }?, -- l'autre bras va suivre
	Hot: { number }, -- début et fin de la surchauffe
	NextAttackAt: number,
	LastKind: string?,
	Slam: string?, -- la dernière fois : la main (Claw) ou l'épée (Sword)
	Since: number, -- attaques depuis la dernière onde
	Beam: number, -- ondes depuis le dernier rayon
	Pending: { BossMath.Attack }, -- à juger
	Calmed: { [number]: boolean }, -- parmi elles, celles de monstres libérés entre-temps
}

local BossService = {
	Did = Signal.new(), -- (joueur, quoi, combien) : « Free », « Heart », « Dance », « Win » (Config/NewYear)
	Rounds = {} :: { [string]: number }, -- les vagues, par leur numéro tapé dans /boss
}
for round in Boss.Waves do
	BossService.Rounds[tostring(round)] = round
end

local fight: Fight? = nil
local serial = 0
local dirty = false
local rng = Random.new()
local LAST_ZONE = Zones.lastPlayableIndex()

local stateRemote: RemoteEvent
local attackRemote: RemoteEvent
local resultRemote: RemoteEvent
local rewardRemote: RemoteEvent
local notify: RemoteEvent

local function now(): number
	return Workspace:GetServerTimeNow()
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

-- Les animaux à charger : avant les vagues, tous ceux que ses joueurs amènent ; ensuite, les prochains
local function looksOf(current: Fight): { string }
	local looks: { string } = {}
	if current.Wave then
		for index = 1, math.min(Boss.Wave.Ahead, #current.Wave.Queue) do
			looks[index] = current.Wave.Queue[index].Look
		end
	elseif not current.Straight and (current.Phase == "Gather" or current.Phase == "Ready") then
		for _, fighter in current.Fighters do
			for kind in Boss.Mobs do
				table.move(fighter.Cast[kind], 1, #fighter.Cast[kind], #looks + 1, looks)
			end
		end
	end
	return looks
end

-- Où en est le combat, pour ses joueurs
local function stateFor(current: Fight): { [string]: any }
	local wave = current.Wave
	local mobs: { BossWave.Mob } = {}
	if wave then
		for index, foe in wave.Mobs do
			mobs[index] = { Id = foe.Id, Kind = foe.Kind, Look = foe.Look, Life = foe.Life, Legs = foe.Legs }
		end
	end
	return {
		mobs = mobs,
		looks = looksOf(current),
		round = if wave then wave.Round else 0,
		waiting = if wave then #wave.Queue else 0,
		left = if wave then BossWave.hits(wave.Queue, Boss) else 0,
		total = if wave then wave.Total else 0,
		late = current.Late,
		-- Le titan est encore dans le vide
		hidden = current.Phase == "Gather"
			or current.Phase == "Wave"
			or (current.Phase == "Ready" and not current.Straight),
		phase = current.Phase,
		endsAt = current.PhaseEnds,
		sceneAt = current.SceneAt,
		won = current.Won,
		health = current.Health,
		full = current.Full,
		hot = current.Hot,
	}
end

local function tell(player: Player, key: string)
	notify:FireClient(player, { key = key })
end

----------------------------------------------------------------------------------------------------
-- Entrer et sortir

-- Remet le joueur devant sa base. Le lobby a pu sortir de sa zone chargée : on le redemande d'abord, jamais longtemps
local function sendHome(player: Player)
	local home = PlotService:HomeCFrame(player)
	local root = aliveRoot(player)
	if not home or not root then
		return
	end
	local streamed = false
	task.spawn(function()
		pcall(function()
			player:RequestStreamAroundAsync(home.Position, Boss.Flow.StreamSeconds)
		end)
		streamed = true
	end)
	local limit = os.clock() + Boss.Flow.StreamSeconds
	while not streamed and os.clock() < limit do
		task.wait()
	end
	if root.Parent and player.Parent then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = home
	end
end

-- Il quitte le combat ; sa part de vie du boss part avec lui. `home` : on le ramène
local function remove(player: Player, home: boolean)
	local current = fight
	local fighter = current and current.Fighters[player]
	if not current or not fighter then
		return
	end
	current.Fighters[player] = nil
	local wave = current.Wave
	if current.Phase == "Wave" and wave then
		-- Sa part de monstres ne viendra pas
		local others = 0
		for _ in current.Fighters do
			others += 1
		end
		local share = #BossWave.order(wave.Round, others + 1, Boss) - #BossWave.order(wave.Round, others, Boss)
		for _ = 1, math.min(share, #wave.Queue) do
			table.remove(wave.Queue)
		end
	end
	if current.Phase == "Wave" or current.Phase == "Intro" then
		current.Left[player] = fighter
		dirty = true
	elseif current.Phase == "Fight" then
		current.Left[player] = fighter
		current.Health, current.Full = BossMath.withoutPart(current.Health, current.Full, fighter.Part)
		dirty = true
	end
	if player.Parent == Players then
		stateRemote:FireClient(player, { phase = "Out" })
		if home and fighter.State == "In" then
			task.spawn(sendHome, player)
		end
	end
end

-- Il passe le portail : l'arène part chez lui, et il n'y est posé que quand son client la dit complète
local function admit(player: Player, current: Fight): boolean
	if current.Fighters[player] then
		return true
	end
	-- Les retardataires entrent jusqu'à la fin de la vague
	if current.Phase ~= "Gather" and current.Phase ~= "Ready" and current.Phase ~= "Wave" then
		tell(player, "Boss.Closed")
		return false
	end
	local data = DataService:GetData(player)
	local character = player.Character
	if not data or data.TutorialStep < Tutorial.Steps.Done or not character or not aliveRoot(player) then
		return false
	end
	if LaunchService:IsBusy(player) or TrainingService:IsTraining(player) then
		tell(player, "Boss.Busy")
		return false
	end
	PlotService:Hold(player, nil) -- l'animal en main va dans le sac
	local before = current.Left[player] -- il était sorti pendant la vague : ses coups comptent encore
	current.Left[player] = nil
	current.Slots += 1
	local zone = Zones.List[LaneMath.unlockedIndex(data.Range, Zones.List, LAST_ZONE)]
	current.Fighters[player] = {
		State = "Loading",
		Character = character,
		Since = now(),
		Slot = current.Slots,
		Part = 0,
		History = {},
		Rolls = {},
		Touches = {},
		Safes = {},
		StunUntil = 0,
		Skipped = false,
		Bucket = { Tokens = 1, At = 0 },
		ChargeAt = 0,
		Cast = BossWave.draw(Animals.forZone(zone.Id) :: any, function()
			return rng:NextNumber()
		end, Boss),
		Hits = if before then before.Hits else 0,
		Dodged = 0,
		Attacks = 0,
	}
	current.Arena:AddPersistentPlayer(player)
	stateRemote:FireClient(player, stateFor(current))
	dirty = true -- les autres chargent les animaux qu'il amène
	return true
end

-- En arc au bord de l'arène, face au boss ; du milieu vers les côtés
local function spawnCFrame(slot: number): CFrame
	local arena = Boss.Arena
	local side = if slot % 2 == 0 then 1 else -1
	local angle = side * math.floor(slot / 2) * math.rad(14)
	local center = Vector3.new(arena.X, arena.Y + 3.5, arena.Z)
	local at = center + CFrame.Angles(0, angle, 0):VectorToWorldSpace(Vector3.zAxis) * arena.SpawnAt
	return CFrame.lookAt(at, center)
end

local function place(root: BasePart, fighter: Fighter)
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = spawnCFrame(fighter.Slot)
end

local function onEnter(player: Player, ready: any)
	local current = fight
	if not current then
		return
	end
	if ready ~= true then
		local root = aliveRoot(player)
		if not root or current.Fighters[player] then
			return
		end
		local portal = Boss.Portal
		local apart = Vector2.new(root.Position.X - portal.X, root.Position.Z - portal.Z).Magnitude
		if apart > portal.Front + portal.Distance + portal.Slack then
			tell(player, "Boss.TooFar")
			return
		end
		admit(player, current)
		return
	end
	local fighter = current.Fighters[player]
	local root = aliveRoot(player)
	if fighter and fighter.State == "Loading" and root then
		fighter.State = "In"
		place(root, fighter)
	end
end

----------------------------------------------------------------------------------------------------
-- Actions des joueurs

-- Le combattant, s'il est dans l'arène et que le combat a commencé
local function fighterOf(player: Player): (Fighter?, Fight?)
	local current = fight
	local fighter = current and current.Fighters[player]
	if current and fighter and fighter.State == "In" and (current.Phase == "Fight" or current.Phase == "Wave") then
		return fighter, current
	end
	return nil, nil
end

-- Heure de l'image que le joueur avait sous les yeux, si elle est plausible (même règle que la jauge)
local function pressTime(player: Player, shownAt: any): number
	return GaugeMath.pressTime(shownAt, now(), math.clamp(player:GetNetworkPing(), 0, Boss.Judge.MaxPing), Boss.Judge)
end

-- Le score d'un joueur, son œuf et ses compteurs : enregistrés tout de suite, montrés ensuite
local function reward(player: Player, tally: Tally, won: boolean)
	local data = DataService:GetData(player)
	if not data then
		return
	end
	local score, forHits, forDodges = BossMath.score(tally.Hits, tally.Dodged, tally.Attacks, Boss)
	local day = QuestMath.day(os.time(), Quests.DaySeconds)
	local save, egg, pet, floor = BossMath.reward(data.Boss, score, won, day, rng:NextNumber(), Boss)
	if save.Wins > data.Boss.Wins then
		BossService.Did:Fire(player, "Win", 1)
	end
	DataService:Set(player, "Boss", save)
	local gift = if egg then QuestService:Grant(player, { Egg = egg }, pet, floor) else nil
	rewardRemote:FireClient(player, {
		won = won,
		score = score,
		forHits = forHits,
		forDodges = forDodges,
		hits = tally.Hits,
		dodged = tally.Dodged,
		attacks = tally.Attacks,
		tier = egg,
		big = save.Big,
		wins = save.Wins,
		egg = if gift then gift.egg else nil,
	})
end

local function finish(current: Fight, won: boolean)
	-- L'état de fin d'abord : le client montre la victoire, puis le score
	current.Phase = "End"
	current.Won = won
	current.PhaseEnds = now() + Boss.Flow.EndSeconds
	if won then
		current.SceneAt = now() + Boss.Flow.DefeatLead
		-- Puis la suite de la fin dans l'arène (BossController/Finale) : chacun en part de lui-même
		current.PhaseEnds = current.SceneAt
			+ BossScene.Clips.Defeat.Seconds
			+ BossFinale.ArenaSeconds
			+ Boss.Flow.EndSeconds
	end
	table.clear(current.Pending)
	dirty = false
	local state = stateFor(current)
	for player, fighter in current.Fighters do
		fighter.Skipped = false
		stateRemote:FireClient(player, state)
	end
	-- Chacun à part : un problème chez l'un ne prive pas les autres
	for player, fighter in current.Fighters do
		task.spawn(reward, player, fighter, won)
	end
	if won then
		for player, tally in current.Left do
			task.spawn(reward, player, tally, true)
		end
	end
	table.clear(current.Left)
end

-- Ce monstre n'est plus là : la charge qu'il annonçait n'aura pas lieu. À un instant près, un joueur a pu la voir partir
-- avant de l'apprendre : on la garde donc, et seul compte ce que son écran a montré
local function calm(current: Fight, id: number)
	for _, pending in current.Pending do
		if pending.Mob == id and pending.StartAt > now() - Boss.Judge.Margin then
			current.Calmed[pending.Id] = true
		end
	end
end

-- Un coup sur un monstre. `id` : celui que le joueur a vu toucher ; à portée d'après les positions gardées
local function strike(player: Player, fighter: Fighter, current: Fight, wave: Wave, pressed: number, id: any)
	local reach = Boss.Swing.Reach + Boss.Swing.ReachSlack
	for index, foe in wave.Mobs do
		if foe.Id ~= id then
			continue
		end
		local close = false
		for at = #fighter.History, 1, -1 do
			local sample = fighter.History[at]
			close = BossWave.nearest({ foe }, sample, pressed, reach, Boss) ~= nil
			if close or sample.At < pressed - Boss.Judge.Margin then
				break
			end
		end
		if not close then
			return
		end
		fighter.Hits += 1
		foe.Health -= BossMath.damage(CurrentBlade.get(player).Order, false, Boss)
		foe.Life = math.max(foe.Health / (Boss.Mobs[foe.Kind].Hits * wave.Hit), 0)
		if foe.Life < 1e-6 then
			table.remove(wave.Mobs, index)
			calm(current, foe.Id)
			-- Libéré par toute l'équipe : il compte pour chacun de ceux qui ont frappé
			for other, tally in current.Fighters do
				if tally.Hits > 0 then
					BossService.Did:Fire(other, "Free", 1)
				end
			end
		end
		dirty = true
		return
	end
end

local function onSwing(player: Player, shownAt: any, mob: any)
	local fighter, current = fighterOf(player)
	if not fighter or not current then
		return
	end
	local time = now()
	if time < fighter.StunUntil or not BossMath.takeSwing(fighter.Bucket, time, Boss) then
		return
	end
	local pressed = pressTime(player, shownAt)
	if current.Phase == "Wave" then
		if current.Wave then
			strike(player, fighter, current, current.Wave, pressed, mob)
		end
		return
	end
	-- À portée de la main, de l'épée ou du cœur à un moment ou l'autre, depuis l'image où il a frappé : tout bouge
	local reach = Boss.Swing.Reach + Boss.Swing.ReachSlack
	local limb: BossMath.Limb? = nil
	for index = #fighter.History, 1, -1 do
		local sample = fighter.History[index]
		limb = BossMath.nearestLimb(current.Limbs, sample, pressed, reach, Boss)
		if limb or sample.At < pressed - Boss.Judge.Margin then
			break
		end
	end
	if not limb then
		return
	end
	fighter.Hits += 1
	if limb.Weak then
		BossService.Did:Fire(player, "Heart", 1)
	end
	current.Health = math.max(current.Health - BossMath.damage(CurrentBlade.get(player).Order, limb.Weak, Boss), 0)
	dirty = true
	if current.Health <= 0 then
		finish(current, true)
	end
end

local function onRoll(player: Player, shownAt: any)
	local fighter = fighterOf(player)
	if not fighter then
		return
	end
	local at = pressTime(player, shownAt)
	local last = fighter.Rolls[#fighter.Rolls]
	if last and at < last + Boss.Roll.Cooldown - Boss.Judge.CooldownSlack then
		return
	end
	table.insert(fighter.Rolls, at)
end

local function onTouched(player: Player, id: any, shownAt: any)
	local fighter, current = fighterOf(player)
	if not fighter or not current or type(id) ~= "number" or fighter.Touches[id] then
		return
	end
	for _, attack in current.Pending do
		if attack.Id == id then
			fighter.Touches[id] = true
			fighter.StunUntil = now() + Boss.Touch.Stun - Boss.Judge.CooldownSlack
			table.insert(fighter.Safes, pressTime(player, shownAt))
			return
		end
	end
end

-- PASSER : la cinématique s'arrête chez lui tout de suite. Quand tous l'ont passée, la suite n'attend plus
local function onSkip(player: Player)
	local current = fight
	local fighter = current and current.Fighters[player]
	if not current or not fighter then
		return
	end
	local ending = current.Phase == "End" and current.Won
	if current.Phase ~= "Intro" and not ending then
		return
	end
	fighter.Skipped = true
	for _, other in current.Fighters do
		if other.State == "In" and not other.Skipped then
			return
		end
	end
	local rest = if ending then BossFinale.ArenaSeconds + Boss.Flow.EndSeconds else 0
	current.PhaseEnds = math.min(current.PhaseEnds, now() + rest)
	dirty = true
end

----------------------------------------------------------------------------------------------------
-- Déroulé

-- Les messages en retard sont arrivés : évitée ou reçue ? Celui que son client a dit touché l'est ; les autres sont vérifiés
local function settle(current: Fight, attack: BossMath.Attack)
	for player, fighter in current.Fighters do
		if fighter.State ~= "In" then
			continue
		end
		local claimed = fighter.Touches[attack.Id] == true
		if current.Calmed[attack.Id] and not claimed then
			continue
		end
		local outcome: BossMath.Outcome = "Hit"
		if not claimed then
			local margin = BossMath.margin(player:GetNetworkPing(), Boss)
			outcome = BossMath.verdict(attack, fighter.History, fighter.Rolls, fighter.Safes, margin, Boss)
		end
		-- Les vagues apprennent à esquiver : leurs charges ne comptent pas dans le score
		if outcome ~= "Safe" and not attack.Mob then
			fighter.Attacks += 1
			fighter.Dodged += if outcome == "Dodge" then 1 else 0
			if outcome == "Dodge" then
				BossService.Did:Fire(player, "Dance", 1)
			end
		end
		resultRemote:FireClient(player, {
			attack = attack.Id,
			outcome = outcome,
			claimed = claimed,
			hits = fighter.Hits,
			dodged = fighter.Dodged,
			attacks = fighter.Attacks,
		})
	end
end

local function announce(current: Fight, made: BossMath.Attack)
	table.insert(current.Pending, made)
	for player in current.Fighters do
		attackRemote:FireClient(player, made)
	end
end

-- Annonce une attaque à tous, et la garde pour la juger
local function launch(
	current: Fight,
	kind: string,
	time: number,
	at: BossMath.Spot,
	axis: BossMath.Spot?,
	way: number?
): BossMath.Attack
	serial += 1
	local targets: { BossMath.Spot } = {}
	if kind == "Bolts" then
		for _, fighter in current.Fighters do
			local last = fighter.History[#fighter.History]
			if last then
				table.insert(targets, { X = last.X, Z = last.Z })
			end
		end
	end
	local made: BossMath.Attack = {
		Id = serial,
		Kind = kind,
		Seed = rng:NextInteger(1, 2 ^ 30),
		StartAt = time + Boss.Attacks.Lead + BossMath.warn(kind, Boss),
		X = at.X,
		Z = at.Z,
		Axis = axis or { X = 0, Z = 1 },
		Targets = targets,
		Way = way,
	}
	for _, limb in BossMath.limbsOf(kind) do
		current.Limbs[limb] = made
	end
	announce(current, made)
	return made
end

-- Ce qu'il lui faut, la main ou l'épée, est-il libre pour une attaque annoncée maintenant ?
local function free(current: Fight, kind: string, time: number): boolean
	for _, limb in BossMath.limbsOf(kind) do
		if BossMath.freeAt(current.Limbs, limb, Boss) > time + Boss.Attacks.Lead then
			return false
		end
	end
	return true
end

-- La main ou l'épée s'abat sur un joueur au hasard, parmi ceux qu'elle atteint. Faux si elle ne peut pas
local function slam(current: Fight, time: number, kind: string): boolean
	if not free(current, kind, time) then
		return false
	end
	local spots: { { At: BossMath.Spot, Axis: BossMath.Spot } } = {}
	for _, fighter in current.Fighters do
		local last = fighter.History[#fighter.History]
		if last then
			local at, axis = BossMath.slamSpot(kind, last, Boss)
			if at then
				table.insert(spots, { At = at, Axis = axis })
			end
		end
	end
	if #spots == 0 then
		return false
	end
	local spot = spots[rng:NextInteger(1, #spots)]
	launch(current, kind, time, spot.At, spot.Axis)
	return true
end

local function attack(current: Fight, time: number)
	local attacks, arena = Boss.Attacks, Boss.Arena
	local center: BossMath.Spot = { X = arena.X, Z = arena.Z }
	local share = current.Health / math.max(current.Full, 1)
	local kind = BossMath.nextKind(current.LastKind, current.Since, rng:NextNumber(), current.Slam, current.Beam, Boss)
	if kind == "Shock" and free(current, kind, time) then
		-- L'épée frappe le milieu, une onde en part ; puis il surchauffe et s'effondre
		local from, to = BossMath.hotSpan(launch(current, kind, time, center), Boss)
		current.Hot = { from, to }
		current.LastKind, current.Since, current.Beam = kind, 0, current.Beam + 1
		current.NextAttackAt = to + attacks.AfterHot
		dirty = true
		return
	end
	current.Since += 1
	if kind == "Beam" and free(current, kind, time) then
		local pivot = { X = arena.X + Boss.Beam.Pivot.X, Z = arena.Z + Boss.Beam.Pivot.Z }
		local made = launch(current, kind, time, pivot, nil, if rng:NextNumber() < 0.5 then 1 else -1)
		current.LastKind, current.Beam = kind, 0
		current.NextAttackAt = made.StartAt + Boss.Beam.Back + attacks.AfterBeam - attacks.Lead
		return
	end
	current.NextAttackAt = time + BossMath.every(share, Boss)
	if kind == "Claw" or kind == "Sword" then
		-- Trop loin pour la main ? L'épée, qui va partout
		local other = if kind == "Claw" then "Sword" else "Claw"
		for _, choice in { kind, other } do
			if slam(current, time, choice) then
				current.LastKind, current.Slam = choice, choice
				if share < attacks.DoubleBelow then
					current.Second = { At = time + attacks.DoubleGap, Kind = if choice == kind then other else kind }
					current.NextAttackAt = time + attacks.DoubleGap + attacks.AfterDouble
				end
				return
			end
		end
	end
	launch(current, "Bolts", time, center)
	current.LastKind = "Bolts"
end

----------------------------------------------------------------------------------------------------
-- Les vagues de monstres

local function roll(): number
	return rng:NextNumber()
end

local function startWave(current: Fight, round: number, time: number)
	local damages: { number }, casts: { BossWave.Cast } = {}, {}
	for player, fighter in current.Fighters do
		table.insert(damages, BossMath.damage(CurrentBlade.get(player).Order, false, Boss))
		table.insert(casts, fighter.Cast)
	end
	local queue = BossWave.queue(round, casts, Boss)
	current.Phase = "Wave"
	current.PhaseEnds = time + Boss.Waves[round].Seconds
	current.Late = false
	current.Wave = {
		Round = round,
		Mobs = {},
		Queue = queue,
		Total = BossWave.hits(queue, Boss),
		Hit = BossWave.average(damages),
		NextAt = time,
		Over = false,
	}
	dirty = true
end

local function ready(current: Fight, time: number)
	current.Phase = "Ready"
	current.PhaseEnds = time + Boss.Flow.ReadySeconds
	dirty = true
end

-- Les vagues sont finies, ou leur temps écoulé : le titan sort du vide, plus personne n'entre
local function intro(current: Fight, time: number)
	local wave = current.Wave
	current.Late = wave ~= nil and not wave.Over
	current.Wave = nil
	table.clear(current.Pending)
	current.Phase = "Intro"
	current.SceneAt = time + Boss.Flow.ArriveLead
	current.PhaseEnds = current.SceneAt + BossScene.Clips.Arrive.Seconds
	-- La vague les a éparpillés : la cinématique les cache, ils en sortent face au titan
	for player, fighter in current.Fighters do
		local root = aliveRoot(player)
		if root and fighter.State == "In" then
			place(root, fighter)
		end
	end
	Schedule.door(0)
	dirty = true
end

-- La vague est finie, ou son temps écoulé : la suivante, ou le titan
local function nextWave(current: Fight, wave: Wave, time: number)
	if not Boss.Waves[wave.Round + 1] then
		intro(current, time)
	elseif wave.Over then
		startWave(current, wave.Round + 1, time)
	else
		-- Trop longue : ceux qui restent disparaissent, et on souffle un peu
		for _, foe in wave.Mobs do
			calm(current, foe.Id)
		end
		table.clear(wave.Mobs)
		table.clear(wave.Queue)
		wave.Over, current.Late = true, true
		current.PhaseEnds = time + Boss.Wave.Rest
		dirty = true
	end
end

local function stepWave(current: Fight, wave: Wave, time: number)
	local cfg = Boss.Wave
	local targets: { BossWave.Target }, aimed: { Fighter } = {}, {}
	local players = 0
	for _, fighter in current.Fighters do
		players += 1
		local last = fighter.History[#fighter.History]
		if last and fighter.State == "In" then
			-- Étourdi, on le laisse se relever
			local freeAt = math.max(fighter.ChargeAt, fighter.StunUntil + Boss.Touch.Protect)
			table.insert(targets, { X = last.X, Z = last.Z, FreeAt = freeAt })
			table.insert(aimed, fighter)
		end
	end
	local coming = wave.Queue[1]
	if coming and time >= wave.NextAt and #wave.Mobs < BossWave.together(wave.Round, players, Boss) then
		serial += 1
		local mob = BossWave.arrive(serial, coming, targets, time, roll, Boss) :: any
		mob.Health = Boss.Mobs[coming.Kind].Hits * wave.Hit
		table.insert(wave.Mobs, mob)
		table.remove(wave.Queue, 1)
		wave.NextAt = time + cfg.Every
		dirty = true
	end
	for _, foe in wave.Mobs do
		local leg, charge = BossWave.think(foe, wave.Mobs :: any, targets, time, roll, Boss)
		if leg then
			table.insert(foe.Legs, leg)
			BossWave.trim(foe, time, Boss)
			dirty = true
		end
		if charge then
			serial += 1
			aimed[charge.Target].ChargeAt = time + cfg.Gap
			targets[charge.Target].FreeAt = time + cfg.Gap
			announce(current, {
				Id = serial,
				Kind = charge.Kind,
				Seed = 0,
				StartAt = charge.StartAt,
				X = charge.X,
				Z = charge.Z,
				Axis = charge.Axis,
				Targets = {},
				Length = charge.Length,
				Mob = foe.Id,
			})
		end
	end
end

local function close()
	local current = fight
	if not current then
		return
	end
	for player in table.clone(current.Fighters) do
		remove(player, true)
	end
	fight = nil
	Schedule.door(0)
	current.Arena.Name = "BossArenaOld" -- un nouveau combat a la sienne
	-- L'arène reste sous les pieds de ceux qui attendent leur lobby
	task.delay(Boss.Flow.StreamSeconds + 1, function()
		current.Arena:Destroy()
	end)
end

local function record(fighter: Fighter, root: BasePart, time: number)
	local judge = Boss.Judge
	local last = fighter.History[#fighter.History]
	if not last or time - last.At >= judge.SampleSeconds then
		local at = root.Position
		local humanoid = fighter.Character:FindFirstChildOfClass("Humanoid")
		local hips = if humanoid then humanoid.HipHeight else 2
		table.insert(
			fighter.History,
			{ At = time, X = at.X, Z = at.Z, Y = BossMath.feet(at.Y, root.Size.Y, hips, Boss) }
		)
		while #fighter.History > 0 and fighter.History[1].At < time - judge.HistorySeconds do
			table.remove(fighter.History, 1)
		end
	end
	if fighter.Rolls[1] and fighter.Rolls[1] < time - judge.HistorySeconds then
		table.remove(fighter.Rolls, 1)
	end
end

local function step(current: Fight)
	local time = now()
	local loading, inside = 0, 0
	for player, fighter in table.clone(current.Fighters) do
		local root = aliveRoot(player)
		if not root or player.Character ~= fighter.Character then
			remove(player, false) -- mort ou réinitialisé : il réapparaît chez lui
		elseif fighter.State == "In" then
			inside += 1
			record(fighter, root, time)
			if root.Position.Y < Boss.Arena.Y - Boss.Arena.FallDepth then
				place(root, fighter)
			end
		elseif time - fighter.Since > Boss.Flow.LoadSeconds then
			tell(player, "Boss.Slow")
			remove(player, false)
		else
			loading += 1
		end
	end

	if current.Phase == "Gather" then
		-- Un joueur dont l'arène charge encore rejoint la vague en route : les autres ne l'attendent pas
		if time >= current.PhaseEnds and (inside > 0 or loading == 0) then
			if inside == 0 then
				close()
				return
			end
			local given = current.Given
			if given then
				-- Le temps que chacun se voie dans l'arène, compté depuis son arrivée : elle peut être longue à charger
				local insideAt = current.InsideAt or time
				current.InsideAt = insideAt
				if time < insideAt + Boss.Flow.ReadySeconds then
					return
				end
				for _, fighter in current.Fighters do
					fighter.Hits, fighter.Dodged, fighter.Attacks = given.Hits, given.Dodged, given.Attacks
				end
				finish(current, true)
				return
			end
			if current.Straight then
				intro(current, time)
				return
			end
			if current.Public then
				Schedule.door(time + Boss.Flow.ReadySeconds + BossWave.longest(Boss))
			end
			ready(current, time)
		end
		return
	end
	if inside + loading == 0 then
		close()
		return
	end
	if time >= current.PhaseEnds then
		if current.Phase == "Ready" and not current.Straight then
			startWave(current, current.Round, time)
		elseif current.Phase == "Wave" and current.Wave then
			nextWave(current, current.Wave, time)
		elseif current.Phase == "Intro" and current.Straight then
			ready(current, time)
		elseif current.Phase == "Ready" or current.Phase == "Intro" then
			current.Phase = "Fight"
			current.PhaseEnds = time + Boss.Flow.FightSeconds
			current.NextAttackAt = time + Boss.Flow.FirstAttack
			for player, fighter in current.Fighters do
				fighter.Part = BossMath.healthOf(CurrentBlade.get(player).Order, Boss)
				current.Full += fighter.Part
			end
			current.Health = current.Full
			dirty = true
		elseif current.Phase == "Fight" then
			finish(current, false)
		else
			close()
			return
		end
	end
	if current.Phase ~= "Fight" and current.Phase ~= "Wave" then
		return
	end
	for index = #current.Pending, 1, -1 do
		local pending = current.Pending[index]
		if time >= BossMath.endsAt(pending, Boss) + Boss.Judge.Settle then
			table.remove(current.Pending, index)
			settle(current, pending)
		end
	end
	local wave = current.Wave
	if current.Phase == "Wave" and wave then
		stepWave(current, wave, time)
		if #wave.Queue == 0 and #wave.Mobs == 0 and not wave.Over then
			-- Le temps de voir partir le dernier animal
			wave.Over = true
			current.PhaseEnds = math.min(current.PhaseEnds, time + Boss.Wave.Rest)
			dirty = true
		end
		return
	end
	local second = current.Second
	if second and time >= second.At then
		current.Second = nil
		if slam(current, time, second.Kind) then
			current.LastKind, current.Slam = second.Kind, second.Kind
		end
	end
	if time >= current.NextAttackAt then
		attack(current, time)
	end
end

----------------------------------------------------------------------------------------------------

-- Un combat s'ouvre : on entre jusqu'à `closesAt`. `public` : par le portail ; `straight` : sans les vagues ; `round` : la
-- vague par laquelle on commence
local function gather(closesAt: number, public: boolean, straight: boolean, round: number?): Fight
	local current: Fight = {
		Phase = "Gather",
		PhaseEnds = closesAt,
		Won = false,
		SceneAt = 0,
		Public = public,
		Straight = straight,
		Round = round or 1,
		Late = false,
		Arena = Arena.build(),
		Fighters = {},
		Left = {},
		Slots = 0,
		Health = 0,
		Full = 0,
		Limbs = {},
		Hot = { 0, 0 },
		NextAttackAt = 0,
		Since = 0,
		Beam = 0,
		Pending = {},
		Calmed = {},
	}
	fight = current
	return current
end

-- Essai (/boss) : ouvre le portail du lobby, pour tous ; `alone` : ce joueur se bat seul, tout de suite, depuis cette
-- vague (son numéro) ou contre le boss (« Fight »).
-- Faux si un combat est déjà en cours
function BossService:Open(player: Player, alone: (number | "Fight")?): boolean
	if fight or not aliveRoot(player) then
		return false
	end
	if alone then
		if
			not admit(player, gather(now(), false, alone == "Fight", if type(alone) == "number" then alone else nil))
		then
			close()
		end
		return true
	end
	local closesAt = now() + Boss.Portal.OpenSeconds
	gather(closesAt, true, false)
	Schedule.door(closesAt)
	return true
end

-- Essai (/boss on|off|auto) : l'event sans attendre sa date, jamais, ou selon les dates
function BossService:Force(mode: Schedule.Mode)
	Schedule.force(mode)
end

-- Arrête le combat ; tout le monde rentre
function BossService:Reset()
	close()
end

local function tallyOf(hits: number, share: number): Tally
	return { Hits = hits, Dodged = math.round(share * 20), Attacks = 20 }
end

-- Essai (/boss egg) : la fin d'un combat gagné, avec tant de coups et cette part d'attaques esquivées, sans le jouer
function BossService:Prize(player: Player, hits: number, share: number)
	reward(player, tallyOf(hits, share), true)
end

-- Essai (/boss win) : pareil, mais dans l'arène : le titan explose dès l'arrivée, et toute la fin se joue
function BossService:Win(player: Player, hits: number, share: number): boolean
	local opened = BossService:Open(player, "Fight")
	if opened and fight then
		fight.Given = tallyOf(hits, share)
	end
	return opened
end

function BossService:IsIn(player: Player): boolean
	return fight ~= nil and fight.Fighters[player] ~= nil
end

function BossService:Init()
	stateRemote = Net.event("BossState")
	attackRemote = Net.event("BossAttack")
	resultRemote = Net.event("BossResult")
	rewardRemote = Net.event("BossReward")
	notify = Net.event("Notify")
	for _, pet in Boss.Pets do
		assert(Animals.ById[pet.Id], `[BossService] animal du boss inconnu : {pet.Id}`)
		assert(not pet.Wins or Rolls.MutationById[pet.Mutation], `[BossService] mutation inconnue : {pet.Mutation}`)
	end
	Net.event("BossEnter").OnServerEvent:Connect(onEnter)
	Net.event("BossLeave").OnServerEvent:Connect(function(player: Player)
		remove(player, true)
	end)
	Net.event("BossSwing").OnServerEvent:Connect(onSwing)
	Net.event("BossRoll").OnServerEvent:Connect(onRoll)
	Net.event("BossTouched").OnServerEvent:Connect(onTouched)
	Net.event("BossSkip").OnServerEvent:Connect(onSkip)
end

function BossService:Start()
	Schedule.door(0)
	task.spawn(Schedule.watch)
	local sentAt = 0
	RunService.Heartbeat:Connect(function()
		local closesAt = Schedule.step(now(), fight == nil)
		if closesAt then
			gather(closesAt, true, false)
			Schedule.door(closesAt)
		end
		local current = fight
		if current then
			step(current)
		end
		-- La vie change à chaque coup de chacun : un envoi groupé suffit
		if dirty and fight and os.clock() - sentAt >= Boss.Arena.StepSeconds then
			dirty = false
			sentAt = os.clock()
			local state = stateFor(fight)
			for player in fight.Fighters do
				stateRemote:FireClient(player, state)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		remove(player, false)
		if fight then
			fight.Left[player] = nil
		end
	end)
end

return BossService
