--!strict
-- Combat du boss du Nouvel An, côté joueur (doc 14). Le serveur (BossService) tient la vie et annonce les attaques ; ici on
-- frappe, on roule, et surtout on juge ses propres esquives, sur ce qu'on voit, à l'heure du serveur : la réaction est
-- immédiate, et le serveur vérifie après coup que c'est crédible (§7). Sous-modules : Body (gestes et poussées), Machine (le
-- titan ; Gesture pour sa pose, StandIn pour son corps provisoire), Wave (les monstres d'avant), Marks (attaques au sol),
-- BossHud (écran), ScoreCard (score et œuf de la fin), Portal (portail du lobby et annonces), Scene (son entrée et sa fin),
-- Storm (le ciel), View (la caméra), Finale (après la victoire : l'Œuf 2027 et la chute jusqu'au lobby, avec Puppet et
-- Props). Sans Finale, l'œuf éclot une fois revenu au lobby.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Boss = require(ReplicatedStorage.Config.Boss)
local BossFinale = require(ReplicatedStorage.Config.BossFinale)
local BossScene = require(ReplicatedStorage.Config.BossScene)
local Loading = require(ReplicatedStorage.Config.Loading)
local Music = require(ReplicatedStorage.Config.Music)
local Theme = require(ReplicatedStorage.Config.Theme)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)
local BossMath = require(ReplicatedStorage.Shared.BossMath)
local BossWave = require(ReplicatedStorage.Shared.BossWave)
local CurrentBlade = require(ReplicatedStorage.Shared.CurrentBlade)
local Net = require(ReplicatedStorage.Shared.Net)
local Preloader = require(ReplicatedStorage.Shared.Preloader)
local Strings = require(ReplicatedStorage.Shared.Strings)
local CameraShake = require(script.Parent.CameraShake)
local CatchController = require(script.Parent.CatchController)
local ChestController = require(script.Parent.ChestController)
local SoundController = require(script.Parent.SoundController)
local Fx = require(script.Parent.ThrowController.Fx)
local UIController = require(script.Parent.UIController)
local Actions = require(script.Parent.UIController.Actions)
local Body = require(script.Body)
local BossHud = require(script.BossHud)
local Finale = require(script.Finale)
local Machine = require(script.Machine)
local Marks = require(script.Marks)
local Portal = require(script.Portal)
local Scene = require(script.Scene)
local ScoreCard = require(script.ScoreCard)
local Storm = require(script.Storm)
local View = require(script.View)
local Wave = require(script.Wave)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

-- Ni Maj (verrouillage de la souris) ni clic droit (caméra) ni Espace (saut). Q : la touche « A » d'un clavier français
local ROLL_KEYS = { [Enum.KeyCode.Q] = true, [Enum.KeyCode.ButtonB] = true }
local HIT_KEYS = { [Enum.KeyCode.ButtonR2] = true, [Enum.KeyCode.ButtonX] = true }
-- Projeté, Roblox le ferait trébucher et rester par terre bien plus longtemps que l'étourdissement
local TRIPS = { Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll }
local HIT_DELAY = 0.13 -- de l'appui au choc de la lame
local LOAD_POLL = 0.1
local HEIGHT_TEXT = 2.6 -- chiffres de dégâts, en studs
local ADVICE = { Shock = "Boss.Jump", Beam = "Boss.RollThrough" } -- la première du combat dit quoi faire
local STUCK_TEXT = { Claw = 25, Sword = 15 } -- hauteur du mot « coincée », au-dessus de la main ou de la lame

type Threat = { Attack: BossMath.Attack, Judge: BossMath.Judge, Marks: Marks.Marks, Started: boolean }
type Session = {
	Humanoid: Humanoid,
	Root: BasePart,
	Body: Body.Body,
	Machine: Machine.Machine,
	Wave: Wave.Wave,
	Storm: Storm.Storm,
	View: View.View,
	Scene: Scene.Scene?, -- la cinématique en cours
	Seen: { [string]: boolean }, -- celles déjà jouées
	Reward: ScoreCard.Reward?, -- reçu pendant sa fin : montré après
	Cast: Finale.Cast?, -- les acteurs de la suite, préparés pendant sa fin
	WalkSpeed: number,
	Threats: { Threat },
	Limbs: BossMath.Limbs,
	Last: BossMath.Sample?,
	RollAt: number?,
	RollFrom: BossMath.Spot?,
	StunUntil: number, -- heures du serveur
	SafeUntil: number,
	NextSwing: number,
	Counted: number, -- dernière seconde annoncée du compte à rebours
	WasHot: boolean,
	Bed: (() -> ())?, -- arrête le fond sonore de l'arène
	Warned: { [string]: boolean }, -- sortes d'attaques déjà expliquées
	Connections: { RBXScriptConnection },
}

local BossController = {}

local localPlayer = Players.LocalPlayer
local state: any = nil -- dernier état reçu (BossService.stateFor), nil hors du combat
local session: Session? = nil
local loading = false
local holding, clicked = false, false
local playing = false -- la fin se joue (Finale) : le ciel de l'arène reste jusqu'à la chute
local keptSky: Storm.Storm? = nil
local hud: BossHud.Hud

local enterRemote: RemoteEvent
local leaveRemote: RemoteEvent
local swingRemote: RemoteEvent
local rollRemote: RemoteEvent
local touchedRemote: RemoteEvent
local skipRemote: RemoteEvent

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function aliveRoot(): (BasePart?, Humanoid?)
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root, humanoid
	end
	return nil, nil
end

local function isHot(time: number): boolean
	return state ~= nil and time >= state.hot[1] and time <= state.hot[2]
end

local function fighting(): boolean
	return state ~= nil and (state.phase == "Fight" or state.phase == "Wave")
end

local function title()
	hud:Title(Strings.get(if state and state.hidden then "Boss.WaveName" else "Boss.Name"))
end

----------------------------------------------------------------------------------------------------
-- L'entrée du titan et sa fin

local function inArena(root: BasePart): boolean
	local at = root.Position - Vector3.new(Boss.Arena.X, Boss.Arena.Y, Boss.Arena.Z)
	return at.Magnitude < Boss.Arena.Radius * 1.5
end

-- Son perso, une fois rentré au lobby
local function home(): BasePart?
	local root = aliveRoot()
	return if root and not state and not session and not inArena(root) then root else nil
end

local function releaseSky()
	if keptSky then
		keptSky:Destroy()
		keptSky = nil
	end
end

-- Son œuf l'attend dans le lobby : il éclot quand il y est revenu et que l'écran est libre
local function hatch(egg: any)
	repeat
		task.wait(LOAD_POLL)
		local root = aliveRoot()
	until not state and not session and root and not inArena(root)
	local eggs = ReplicatedStorage.Assets:FindFirstChild("Eggs")
	local look = if eggs and eggs:FindFirstChild(Boss.EggLook) then Boss.EggLook else nil
	ChestController:Hatch(egg, look)
	CatchController:Present(egg, "Boss.From")
end

-- Victoire avec un œuf : la suite, jusqu'à l'éclosion au lobby (Finale), puis le score. Faux s'il n'y en a pas
local function epilogue(current: Session, reward: ScoreCard.Reward): boolean
	local egg = reward.egg
	if not egg then
		-- Rien à attendre dans l'arène : son score, puis le lobby
		task.delay(Boss.Flow.EndSeconds, function()
			if session == current then
				leaveRemote:FireServer()
			end
		end)
		return false
	end
	local cast = current.Cast or Finale.cast({})
	current.Cast = nil
	playing = true
	hud:Show(false)
	current.View:Hold(true)
	task.spawn(function()
		-- Les acteurs arrivent pendant l'explosion ; seulement si elle a été passée, on les attend un instant
		local since = os.clock()
		while cast.Waiting > 0 and os.clock() - since < BossFinale.CastSeconds do
			task.wait()
		end
		Finale.play(cast, {
			Egg = egg,
			Leave = function()
				leaveRemote:FireServer()
			end,
			Home = home,
			Released = releaseSky,
		})
		playing = false
		releaseSky()
		if session then
			-- La fin s'est interrompue dans l'arène
			current.View:Hold(false)
			leaveRemote:FireServer()
		end
		UIController:SetEngaged(false)
		Actions.invoke("HoldAnimal", egg.uid)
		CatchController:Present(egg, "Boss.From")
		local screen = UIKit.screen("BossScore", 40)
		local hide = ScoreCard.show(screen, reward)
		task.wait(BossFinale.ScoreSeconds)
		hide()
		task.wait(1)
		screen:Destroy()
	end)
	return true
end

-- La cinématique est finie ou passée : la caméra, l'écran et les commandes reviennent au joueur
local function endScene(current: Session)
	local scene = current.Scene
	if not scene then
		return
	end
	current.Scene = nil
	scene:Destroy()
	hud:Show(true)
	current.View:Hold(false)
	current.View:Aim(current.Root)
	if state and state.phase == "End" then
		hud:Call(Strings.get("Boss.Won"), Theme.Colors.Energy)
		SoundController:Play(Boss.Sounds.Won)
	else
		hud:Help(false)
	end
	local reward = current.Reward
	if reward then
		current.Reward = nil
		if not epilogue(current, reward) then
			hud:Score(reward)
		end
	end
end

-- Joue celle de la phase en cours, une fois, à l'heure donnée par le serveur
local function stage(current: Session)
	local name = if state.phase == "Intro" then "Arrive" elseif state.phase == "End" and state.won then "Defeat" else nil
	if not name or current.Seen[name] then
		return
	end
	current.Seen[name] = true
	hud:Show(false)
	current.View:Hold(true)
	current.Machine:Play(name, state.sceneAt)
	if name == "Defeat" then
		local others = Players:GetPlayers()
		for index = #others, 1, -1 do
			local character = others[index].Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if others[index] == localPlayer or not root or not root:IsA("BasePart") or not inArena(root) then
				table.remove(others, index)
			end
		end
		current.Cast = Finale.cast(others)
		current.Storm:Open(state.sceneAt + BossScene.Clips.Defeat.Blast)
	end
	current.Scene = Scene.new(name, state.sceneAt, function()
		skipRemote:FireServer()
		if session == current then
			current.Machine:Halt()
			if name == "Defeat" then
				current.Storm:Open(0)
			end
			endScene(current)
		end
	end)
end

----------------------------------------------------------------------------------------------------
-- Entrer et sortir de l'arène

local function finish()
	local current = session
	if not current then
		return
	end
	session = nil
	if current.Bed then
		current.Bed()
	end
	holding, clicked = false, false
	for _, connection in current.Connections do
		connection:Disconnect()
	end
	for _, threat in current.Threats do
		threat.Marks:Destroy()
	end
	if current.Scene then
		current.Scene:Destroy()
	end
	current.Machine:Destroy()
	current.Wave:Destroy()
	if playing then
		keptSky = current.Storm
	else
		current.Storm:Destroy()
	end
	if current.Cast then
		Finale.dismiss(current.Cast)
	end
	-- Sorti pendant l'explosion : son œuf éclot simplement au lobby
	if current.Reward and current.Reward.egg then
		task.spawn(hatch, current.Reward.egg)
	end
	current.Body:Destroy()
	if current.Humanoid.Parent then
		current.Humanoid.WalkSpeed = current.WalkSpeed
		for _, trip in TRIPS do
			current.Humanoid:SetStateEnabled(trip, true)
		end
	end
	current.View:Destroy()
	hud:Show(false)
	if not playing then
		UIController:SetEngaged(false)
	end
end

-- Reçue : il est projeté tout de suite, sans attendre le serveur
local function hurt(current: Session, threat: Threat, time: number)
	touchedRemote:FireServer(threat.Attack.Id, time)
	current.StunUntil = time + Boss.Touch.Stun
	current.SafeUntil = current.StunUntil + Boss.Touch.Protect
	local from: BossMath.Spot = { X = threat.Attack.X, Z = threat.Attack.Z }
	local nearest = math.huge
	for _, circle in threat.Judge.Circles do
		local distance = (Vector3.new(circle.X, current.Root.Position.Y, circle.Z) - current.Root.Position).Magnitude
		if distance < nearest then
			nearest, from = distance, circle
		end
	end
	local way = Vector3.new(current.Root.Position.X - from.X, 0, current.Root.Position.Z - from.Z)
	if threat.Attack.Kind == "Sword" then
		-- De côté : la lame reste plantée sur toute sa longueur
		local across = Vector3.new(threat.Attack.Axis.Z, 0, -threat.Attack.Axis.X)
		way = across * (if way:Dot(across) < 0 then -1 else 1)
	elseif threat.Attack.Mob then
		way = Vector3.new(threat.Attack.Axis.X, 0, threat.Attack.Axis.Z) -- bousculé dans le sens de la course
	end
	current.Body:Knock(if way.Magnitude > 0.5 then way.Unit else -current.Root.CFrame.LookVector)
	SoundController:Play(Boss.Sounds.Touched)
	Fx.burst(current.Root.Position, UIKit.hex(Theme.Boss.Bolt), 14, 1.2)
	CameraShake.shake(1.1, 0.45)
	hud:Call(Strings.get("Boss.Touched"), Theme.Boss.Bolt)
end

local function dodged(current: Session, attack: BossMath.Attack, time: number)
	-- Sortir d'un cercle en marchant suffit, mais seuls une vraie roulade et un saut par-dessus l'onde se fêtent
	local jumped = attack.Kind == "Shock" and current.Humanoid.FloorMaterial == Enum.Material.Air
	if jumped or (current.RollAt and time - current.RollAt < Boss.Roll.Cooldown) then
		SoundController:Play(Boss.Sounds.Dodge)
		UIKit.WorldFloatingText(
			current.Root.Position + Vector3.yAxis * 4,
			Strings.get("Boss.Dodged"),
			Theme.Colors.Energy,
			1.8
		)
	end
end

local function roll()
	local current = session
	local time = now()
	if not current or not fighting() or time < current.StunUntil then
		return
	end
	if current.RollAt and time < current.RollAt + Boss.Roll.Cooldown then
		return
	end
	rollRemote:FireServer(time)
	current.RollAt = time
	current.RollFrom = { X = current.Root.Position.X, Z = current.Root.Position.Z }
	local way = current.Humanoid.MoveDirection
	if way.Magnitude < 0.1 then
		way = current.Root.CFrame.LookVector * Vector3.new(1, 0, 1)
	end
	current.Body:Roll(way.Unit)
	SoundController:Play(Boss.Sounds.Roll)
end

-- La lame touche un monstre
local function strike(current: Session, id: number, edge: Vector3)
	local damage = BossMath.damage(CurrentBlade.get(localPlayer).Order, false, Boss)
	task.delay(HIT_DELAY, function()
		if session ~= current then
			return
		end
		SoundController:Play(Boss.Sounds.HitMob, current.Wave:Struck(id))
		CameraShake.shake(0.2, 0.16)
		local shift = current.Root.CFrame.RightVector * (math.random() * 3 - 1.5)
		UIKit.WorldFloatingText(
			edge + shift + Vector3.yAxis * 4,
			tostring(math.round(damage)),
			Theme.Boss.Damage,
			HEIGHT_TEXT
		)
	end)
end

local function swing(current: Session, time: number)
	local here = current.Root.Position
	local at: BossMath.Spot = { X = here.X, Z = here.Z }
	local waving = state.phase == "Wave"
	local facing: BossMath.Spot?
	if waving then
		_, facing = BossWave.nearest(state.mobs, at, time, Boss.Swing.Face, Boss)
	else
		_, facing = BossMath.nearestLimb(current.Limbs, at, time, Boss.Swing.Face, Boss)
	end
	if facing then
		local toward = Vector3.new(facing.X - here.X, 0, facing.Z - here.Z)
		if toward.Magnitude > 0.1 then
			current.Root.CFrame = CFrame.lookAlong(here, toward.Unit)
		end
	end
	local mob: BossWave.Mob?, body: BossMath.Spot? = nil, nil
	if waving then
		mob, body = BossWave.nearest(state.mobs, at, time, Boss.Swing.Reach, Boss)
	end
	swingRemote:FireServer(time, if mob then mob.Id else nil)
	current.Body:Swing()
	SoundController:Play(Boss.Sounds.Swing)
	if waving then
		if mob and body then
			strike(current, mob.Id, Vector3.new(body.X, here.Y, body.Z))
		end
		return
	end
	local limb, touched = BossMath.nearestLimb(current.Limbs, at, time, Boss.Swing.Reach, Boss)
	if not limb or not touched then
		return
	end
	local hot = limb.Weak
	local damage = BossMath.damage(CurrentBlade.get(localPlayer).Order, hot, Boss)
	task.delay(HIT_DELAY, function()
		if session ~= current then
			return
		end
		local edge = Vector3.new(touched.X, here.Y + 1.5, touched.Z)
		local root = current.Machine:Struck(limb.Name, edge, hot, now())
		SoundController:Play(Boss.Sounds.Hit, root)
		if hot then
			SoundController:Play(Boss.Sounds.HitHot, root)
		end
		CameraShake.shake(if hot then 0.35 else 0.2, 0.16)
		local shift = current.Root.CFrame.RightVector * (math.random() * 5 - 2.5)
		UIKit.WorldFloatingText(
			edge + shift + Vector3.yAxis * 3,
			tostring(math.round(damage)),
			if hot then Theme.Boss.DamageHot else Theme.Boss.Damage,
			if hot then HEIGHT_TEXT * 1.4 else HEIGHT_TEXT
		)
	end)
end

-- Après la physique : la place du joueur est celle qu'il va voir
local function judge(current: Session, time: number)
	local here = current.Root.Position
	local feet = BossMath.feet(here.Y, current.Root.Size.Y, current.Humanoid.HipHeight, Boss)
	local sample: BossMath.Sample = { At = time, X = here.X, Z = here.Z, Y = feet }
	local last = current.Last
	current.Last = sample
	if not last or time <= last.At then
		return
	end
	for _, threat in current.Threats do
		local outcome = BossMath.judge(threat.Judge, threat.Attack, {
			From = last,
			To = sample,
			RollAt = current.RollAt,
			RollFrom = current.RollFrom,
			SafeUntil = current.SafeUntil,
		}, Boss)
		if outcome == "Hit" and fighting() then
			hurt(current, threat, time)
		elseif outcome == "Dodge" then
			dodged(current, threat.Attack, time)
		end
	end
end

-- Le boss n'est pas solide (il bouge chez chacun) : on glisse autour de ce qui est au sol
local function keepOut(current: Session, time: number, dt: number)
	local here = current.Root.Position
	local free = BossMath.pushOut(BossMath.blocksAt(current.Limbs, time, Boss), { X = here.X, Z = here.Z }, Boss)
	if free then
		local way = Vector3.new(free.X - here.X, 0, free.Z - here.Z)
		if way.Magnitude > 0.01 then
			current.Root.CFrame += way.Unit * math.min(way.Magnitude, Boss.Hand.PushSpeed * dt)
		end
	end
end

local function onHeartbeat(dt: number)
	local current = session
	if not current then
		return
	end
	if not current.Root.Parent or current.Humanoid.Health <= 0 then
		finish()
		return
	end
	local time = now()
	-- Dès son entrée : pendant la cinématique, personne ne voit qu'on est écarté de sa main
	if state and not state.hidden then
		keepOut(current, time, dt)
	end
	judge(current, time)
	local stunned = time < current.StunUntil
	current.Humanoid.WalkSpeed = if stunned then 0 else current.WalkSpeed
	local rolling = current.RollAt ~= nil and time < current.RollAt + Boss.Roll.Seconds
	if (holding or clicked) and fighting() and not stunned and not rolling and os.clock() >= current.NextSwing then
		clicked = false
		current.NextSwing = os.clock() + Boss.Swing.Interval
		swing(current, time)
	end
end

-- La main ou l'épée vient de tomber et reste coincée : c'est le moment de la frapper
local function landed(attack: BossMath.Attack)
	local at = Vector3.new(attack.X, Boss.Arena.Y, attack.Z)
	UIKit.WorldFloatingText(
		at + Vector3.yAxis * STUCK_TEXT[attack.Kind],
		Strings.get("Boss.Stuck", { mult = Boss.Damage.Hot }),
		Theme.Boss.DamageHot,
		HEIGHT_TEXT * 1.5
	)
end

local function onRender(dt: number)
	local current = session
	if not current or not state then
		return
	end
	local time = now()
	for index = #current.Threats, 1, -1 do
		local threat = current.Threats[index]
		if not threat.Started and time >= threat.Attack.StartAt then
			threat.Started = true
			local kind = threat.Attack.Kind
			SoundController:Play(Boss.Sounds[`{kind}Go`])
			local shake = if kind == "Bolts" or kind == "Ram" then 0.5 else 0.9
			if kind ~= "Charge" then
				CameraShake.shake(shake, 0.35)
			end
			if kind == "Claw" or kind == "Sword" then
				landed(threat.Attack)
			end
		end
		local visible = threat.Marks:Step(time)
		if not visible and threat.Judge.Outcome then
			threat.Marks:Destroy()
			table.remove(current.Threats, index)
		end
	end
	local hot = isHot(time) and state.phase == "Fight"
	if hot and not current.WasHot then
		SoundController:Play(Boss.Sounds.Hot)
		SoundController:Play(Boss.Sounds.Fall)
		CameraShake.shake(0.9, 0.4)
		hud:Call(Strings.get("Boss.Hot", { mult = Boss.Damage.Hot }), Theme.Boss.DamageHot)
	elseif current.WasHot and not hot and state.phase == "Fight" then
		SoundController:Play(Boss.Sounds.Cool)
	end
	current.WasHot = hot
	-- Le fond de l'arène ne tourne que pendant le combat, comme sa musique : une cinématique a sa propre partition
	local loud = BossController:Music() == Music.Boss
	if not loud and current.Bed then
		current.Bed()
		current.Bed = nil
	elseif loud and not current.Bed then
		current.Bed = SoundController:Loop(Boss.Sounds.Ambience)
	end
	current.Machine:Step(current.Limbs, current.Root.Position, time, dt)
	current.Wave:Step(state.mobs, time, dt, state.late)
	current.Storm:Step(time)
	if current.Scene and not current.Scene:Step(time) then
		endScene(current)
	end

	if state.phase == "Wave" then
		-- Ce qu'il reste à libérer, et combien d'animaux
		local life, left = state.left, state.waiting + #state.mobs
		for _, mob in state.mobs do
			life += mob.Life * Boss.Mobs[mob.Kind].Hits
		end
		hud:Health(life, state.total, false, tostring(left))
	elseif state.hidden then
		hud:Health(1, 1, false, "")
	else
		hud:Health(state.health, state.full, hot)
	end
	hud:Waiting(state.phase == "Gather")
	-- Entrée passée avant les autres : le temps qui reste avant la suite
	local timed = state.phase == "Fight"
		or state.phase == "Gather"
		or state.phase == "Intro"
		or (state.phase == "Wave" and state.waiting + #state.mobs > 0)
	hud:Time(if timed then state.endsAt - time else nil)
	hud:Cooldown(if current.RollAt then math.clamp((time - current.RollAt) / Boss.Roll.Cooldown, 0, 1) else 1)
	if state.phase == "Ready" then
		local left = math.ceil(state.endsAt - time)
		if left ~= current.Counted and left > 0 then
			current.Counted = left
			SoundController:Play(Boss.Sounds.Tick)
			hud:Call(tostring(left), Theme.Colors.Energy)
		end
	end
end

local function begin(root: BasePart, humanoid: Humanoid)
	local character = root.Parent
	if session or not character or not character:IsA("Model") then
		return
	end
	local made: Session = {
		Humanoid = humanoid,
		Root = root,
		Body = Body.new(character, root),
		Machine = Machine.new(state.hidden or state.phase == "Intro"),
		Wave = Wave.new(),
		Storm = Storm.new(CFrame.new(Boss.Arena.X, Boss.Arena.Y, Boss.Arena.Z)),
		View = View.new(),
		Seen = {},
		WalkSpeed = humanoid.WalkSpeed,
		Threats = {},
		Limbs = {},
		StunUntil = 0,
		SafeUntil = 0,
		NextSwing = 0,
		Counted = -1,
		WasHot = false,
		Warned = {},
		Connections = {},
	}
	session = made
	for _, trip in TRIPS do
		humanoid:SetStateEnabled(trip, false)
	end
	UIController:SetEngaged(true)
	hud:Show(true)
	title()
	hud:Help(state.hidden)
	made.Connections = {
		RunService.Heartbeat:Connect(onHeartbeat),
		RunService.RenderStepped:Connect(onRender),
		UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
			made.View:Follow()
		end),
	}
	CameraShake.clear()
	made.View:Aim(root)
	stage(made)
end

-- L'arène, si toutes ses pièces sont chez ce joueur
local function wholeArena(): Instance?
	local arena = Workspace:FindFirstChild("BossArena")
	local parts = arena and arena:GetAttribute("Parts")
	return if arena and type(parts) == "number" and #arena:GetDescendants() >= parts then arena else nil
end

-- Ses maillages et ses textures, demandés avant tout le reste : les pièces arrivent d'abord sans eux, invisibles
local function fetch(arena: Instance): Preloader.Ticket
	local meshes: { any } = {}
	for _, item in arena:GetDescendants() do
		if item:IsA("MeshPart") then
			table.insert(meshes, item)
		end
	end
	return Preloader.add(Loading.Order.Lobby, meshes)
end

-- Attend l'arène, prévient le serveur, puis attend d'y être posé
local function load()
	if loading or session then
		return
	end
	loading = true
	UIController:SetEngaged(true) -- ni menu ni éclosion d'œuf ne démarre pendant l'attente
	local told, noticed = false, false
	local since = os.clock()
	local ticket: Preloader.Ticket? = nil
	local askedAt = 0
	while state do
		local root, humanoid = aliveRoot()
		if root and humanoid and inArena(root) then
			begin(root, humanoid)
			break
		end
		if not noticed and os.clock() - since > Boss.Flow.LoadNotice then
			noticed = true
			UIKit.Toast(Strings.get("Boss.Coming"), "info")
		end
		local arena = if ticket then nil else wholeArena()
		if arena then
			ticket, askedAt = fetch(arena), os.clock()
		end
		local loaded = ticket and (ticket.Done or os.clock() - askedAt > Boss.Flow.MeshSeconds)
		if loaded and not told and not ChestController:IsPlaying() then
			told = true
			enterRemote:FireServer(true)
		end
		task.wait(LOAD_POLL)
	end
	loading = false
	if not session then
		UIController:SetEngaged(false)
	end
end

----------------------------------------------------------------------------------------------------

local function onState(new: any)
	local before, round = state and state.phase, state and state.round
	if new.phase == "Out" then
		state = nil
		finish()
		return
	end
	state = new
	for _, look in new.looks do
		AnimalRig.load(look, Loading.Order.Lobby)
	end
	local fighter = session
	if fighter then
		title()
		-- Libéré avant d'avoir foncé : sa charge n'a pas lieu
		local alive: { [number]: boolean } = {}
		for _, mob in new.mobs do
			alive[mob.Id] = true
		end
		for index = #fighter.Threats, 1, -1 do
			local threat = fighter.Threats[index]
			if threat.Attack.Mob and not alive[threat.Attack.Mob] and not threat.Started then
				threat.Marks:Destroy()
				table.remove(fighter.Threats, index)
			end
		end
	end
	if new.phase == "Fight" and before ~= "Fight" then
		hud:Call(Strings.get("Boss.Go"), Theme.Colors.Slash)
		SoundController:Play(Boss.Sounds.Begin)
	elseif new.phase == "Wave" and (before == "Ready" or (before == "Wave" and round ~= new.round)) then
		hud:Call(Strings.get("Boss.Wave", { n = new.round }), Theme.Colors.Energy)
		SoundController:Play(Boss.Sounds.Wave)
	elseif new.phase == "End" and before ~= "End" then
		local current = session
		if current then
			for _, threat in current.Threats do
				threat.Marks:Destroy()
			end
			table.clear(current.Threats)
		end
		if not new.won then
			SoundController:Play(Boss.Sounds.Lost)
			hud:Call(Strings.get("Boss.Lost"), Theme.Colors.WarmWhite)
		end
	end
	if session then
		stage(session)
	else
		task.spawn(load)
	end
end

-- Fin du combat : son score, puis son œuf. Celui qui était parti avant la victoire a un message à la place du tableau
local function onReward(reward: ScoreCard.Reward)
	if session and session.Scene then
		session.Reward = reward -- la suite (endScene) montre l'œuf
		return
	elseif session then
		if reward.won and epilogue(session, reward) then
			return
		end
		hud:Score(reward)
	elseif reward.egg then
		UIKit.Toast(Strings.get("Boss.WonAway", { n = reward.score }), "success", { Icon = "Egg" })
	end
	if reward.egg then
		task.spawn(hatch, reward.egg)
	end
end

local function onAttack(attack: BossMath.Attack)
	local current = session
	if not current then
		return
	end
	table.insert(current.Threats, {
		Attack = attack,
		Judge = BossMath.newJudge(attack, Boss),
		Marks = Marks.new(attack),
		Started = false,
	})
	local advice = ADVICE[attack.Kind]
	if advice and not current.Warned[attack.Kind] then
		current.Warned[attack.Kind] = true
		hud:Call(Strings.get(advice), Theme.Colors.Slash)
	end
	for _, limb in BossMath.limbsOf(attack.Kind) do
		current.Limbs[limb] = attack
	end
	if not attack.Mob then
		current.Machine:Announce(attack)
	end
	task.delay(math.max(attack.StartAt - BossMath.warn(attack.Kind, Boss) - now(), 0), function()
		if session == current then
			-- L'annonce monte, puis s'arrête net quand le coup tombe
			SoundController:Play(Boss.Sounds[attack.Kind], nil, nil, math.max(attack.StartAt - now(), 0.2))
		end
	end)
end

-- Le serveur a jugé autrement que l'écran du joueur : cela ne doit jamais arriver (doc 14 §7). Visible dans Studio
local function onResult(result: any)
	if RunService:IsStudio() and result.outcome == "Hit" and not result.claimed then
		warn(`[BossController] attaque {result.attack} : esquivée à l'écran, refusée par le serveur`)
	end
end

-- Sa musique (MusicController) : celle du combat, « » pour le silence d'une cinématique, nil hors de l'arène
function BossController:Music(): string?
	if playing then
		return ""
	elseif not session or not state then
		return nil
	end
	local loud = not session.Scene and (state.phase == "Ready" or fighting())
	return if loud then Music.Boss else ""
end

function BossController:Init()
	enterRemote = Net.event("BossEnter")
	leaveRemote = Net.event("BossLeave")
	swingRemote = Net.event("BossSwing")
	rollRemote = Net.event("BossRoll")
	touchedRemote = Net.event("BossTouched")
	skipRemote = Net.event("BossSkip")
	hud = BossHud.new({
		Hold = function(on: boolean)
			holding = on
			clicked = clicked or on
		end,
		Roll = roll,
		Leave = function()
			leaveRemote:FireServer()
		end,
	})
end

function BossController:Start()
	Net.event("BossState").OnClientEvent:Connect(onState)
	Net.event("BossAttack").OnClientEvent:Connect(onAttack)
	Net.event("BossResult").OnClientEvent:Connect(onResult)
	Net.event("BossReward").OnClientEvent:Connect(onReward)

	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if not session or UserInputService:GetFocusedTextBox() then
			return
		end
		if ROLL_KEYS[input.KeyCode] then
			roll()
		elseif
			not processed and (input.UserInputType == Enum.UserInputType.MouseButton1 or HIT_KEYS[input.KeyCode])
		then
			holding, clicked = true, true
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or HIT_KEYS[input.KeyCode] then
			holding = false
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		holding = false
	end)

	task.spawn(Portal.start, function()
		enterRemote:FireServer(false)
	end, function(): boolean
		return state ~= nil
	end)
end

return BossController
