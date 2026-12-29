--!strict
-- Boss du Nouvel An (doc 14) : un combat par serveur. Le portail du lobby s'ouvre à l'heure (Schedule), ou par les commandes
-- d'essai (/boss, DebugService). Pour l'instant le boss seul, sans les vagues.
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
local BossScene = require(ReplicatedStorage.Config.BossScene)
local Quests = require(ReplicatedStorage.Config.Quests)
local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local BossMath = require(ReplicatedStorage.Shared.BossMath)
local CurrentBlade = require(ReplicatedStorage.Shared.CurrentBlade)
local GaugeMath = require(ReplicatedStorage.Shared.GaugeMath)
local Net = require(ReplicatedStorage.Shared.Net)
local QuestMath = require(ReplicatedStorage.Shared.QuestMath)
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
}

type Fight = {
	-- Gather : on entre ; Intro : le titan arrive ; Ready : compte à rebours ; Fight ; End : vaincu (il explose) ou enfui
	Phase: "Gather" | "Intro" | "Ready" | "Fight" | "End",
	PhaseEnds: number,
	SceneAt: number, -- début de la cinématique, la même heure pour tous
	Won: boolean,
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
	Pending: { BossMath.Attack }, -- à juger
}

local LATE = 1 -- le portail vient de se fermer : une demande partie avant passe encore (secondes)

local BossService = {}

local fight: Fight? = nil
local serial = 0
local dirty = false
local rng = Random.new()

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

-- Où en est le combat, pour ses joueurs
local function stateFor(current: Fight): { [string]: any }
	return {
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
	if current.Phase == "Fight" then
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
	if current.Phase ~= "Gather" then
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
	current.Slots += 1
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
		Hits = 0,
		Dodged = 0,
		Attacks = 0,
	}
	current.Arena:AddPersistentPlayer(player)
	stateRemote:FireClient(player, stateFor(current))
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
		if now() > current.PhaseEnds + LATE then
			tell(player, "Boss.Closed")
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
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = spawnCFrame(fighter.Slot)
	end
end

----------------------------------------------------------------------------------------------------
-- Actions des joueurs

-- Le combattant, s'il est dans l'arène et que le combat a commencé
local function fighterOf(player: Player): (Fighter?, Fight?)
	local current = fight
	local fighter = current and current.Fighters[player]
	if current and fighter and fighter.State == "In" and current.Phase == "Fight" then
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
	local save, egg, pet = BossMath.reward(data.Boss, score, won, day, rng:NextNumber(), Boss)
	DataService:Set(player, "Boss", save)
	local gift = if egg then QuestService:Grant(player, { Egg = egg }, if pet then Boss.Pet.Id else nil) else nil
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
		current.PhaseEnds = current.SceneAt + BossScene.Clips.Defeat.Seconds + Boss.Flow.EndSeconds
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

local function onSwing(player: Player, shownAt: any)
	local fighter, current = fighterOf(player)
	if not fighter or not current then
		return
	end
	local time = now()
	if time < fighter.StunUntil or not BossMath.takeSwing(fighter.Bucket, time, Boss) then
		return
	end
	-- À portée de la main, de l'épée ou du cœur à un moment ou l'autre, depuis l'image où il a frappé : tout bouge
	local pressed = pressTime(player, shownAt)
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
		if not other.Skipped then
			return
		end
	end
	local rest = if ending then Boss.Flow.EndSeconds else 0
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
		local outcome: BossMath.Outcome = "Hit"
		if not claimed then
			local margin = BossMath.margin(player:GetNetworkPing(), Boss)
			outcome = BossMath.verdict(attack, fighter.History, fighter.Rolls, fighter.Safes, margin, Boss)
		end
		if outcome ~= "Safe" then
			fighter.Attacks += 1
			fighter.Dodged += if outcome == "Dodge" then 1 else 0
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

-- Annonce une attaque à tous, et la garde pour la juger
local function launch(
	current: Fight,
	kind: string,
	time: number,
	at: BossMath.Spot,
	axis: BossMath.Spot?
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
	}
	table.insert(current.Pending, made)
	local limb = BossMath.limbOf(kind)
	if limb then
		current.Limbs[limb] = made
	end
	for player in current.Fighters do
		attackRemote:FireClient(player, made)
	end
	return made
end

-- La main ou l'épée est-elle libre pour une attaque annoncée maintenant ?
local function free(current: Fight, kind: string, time: number): boolean
	local limb = BossMath.limbOf(kind)
	return limb == nil or BossMath.freeAt(current.Limbs, limb, Boss) <= time + Boss.Attacks.Lead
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
	local kind = BossMath.nextKind(current.LastKind, current.Since, rng:NextNumber(), current.Slam, Boss)
	if kind == "Shock" and free(current, kind, time) then
		-- L'épée frappe le milieu, une onde en part ; puis il surchauffe et s'effondre
		local from, to = BossMath.hotSpan(launch(current, kind, time, center), Boss)
		current.Hot = { from, to }
		current.LastKind, current.Since = kind, 0
		current.NextAttackAt = to + attacks.AfterHot
		dirty = true
		return
	end
	current.Since += 1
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
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = spawnCFrame(fighter.Slot)
			end
		elseif time - fighter.Since > Boss.Flow.LoadSeconds then
			tell(player, "Boss.Slow")
			remove(player, false)
		else
			loading += 1
		end
	end

	if current.Phase == "Gather" then
		if time >= current.PhaseEnds and loading == 0 then
			if inside == 0 then
				close()
				return
			end
			current.Phase = "Intro"
			current.SceneAt = time + Boss.Flow.ArriveLead
			current.PhaseEnds = current.SceneAt + BossScene.Clips.Arrive.Seconds
			dirty = true
		end
		return
	end
	if inside == 0 then
		close()
		return
	end
	if time >= current.PhaseEnds then
		if current.Phase == "Intro" then
			current.Phase = "Ready"
			current.PhaseEnds = time + Boss.Flow.ReadySeconds
			dirty = true
		elseif current.Phase == "Ready" then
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
	if current.Phase ~= "Fight" then
		return
	end
	for index = #current.Pending, 1, -1 do
		local pending = current.Pending[index]
		if time >= BossMath.endsAt(pending, Boss) + Boss.Judge.Settle then
			table.remove(current.Pending, index)
			settle(current, pending)
		end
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

-- Un combat s'ouvre : on entre jusqu'à `closesAt`
local function gather(closesAt: number): Fight
	local current: Fight = {
		Phase = "Gather",
		PhaseEnds = closesAt,
		Won = false,
		SceneAt = 0,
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
		Pending = {},
	}
	fight = current
	return current
end

-- Essai (/boss) : ouvre le portail du lobby, pour tous ; `alone` : ce joueur se bat seul, tout de suite.
-- Faux si un combat est déjà en cours
function BossService:Open(player: Player, alone: boolean): boolean
	if fight or not aliveRoot(player) then
		return false
	end
	if alone then
		if not admit(player, gather(now())) then
			close()
		end
		return true
	end
	local closesAt = now() + Boss.Portal.OpenSeconds
	gather(closesAt)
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

-- Essai (/boss egg) : la fin d'un combat gagné, avec tant de coups et cette part d'attaques esquivées, sans le jouer
function BossService:Prize(player: Player, hits: number, share: number)
	reward(player, { Hits = hits, Dodged = math.round(share * 20), Attacks = 20 }, true)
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
	assert(Boss.Pet.Id == "" or Animals.ById[Boss.Pet.Id], `[BossService] animal du boss inconnu : {Boss.Pet.Id}`)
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
			gather(closesAt)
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
