--!strict
-- Entraînement au mannequin, côté client (doc 02 §11) : entrer dans le cercle de son plot lance la
-- séance (il faut en ressortir pour relancer après QUITTER), prompt ACHETER du panneau, mise en
-- garde figée (plus aucun déplacement ni saut ni réinitialisation : seul QUITTER fait sortir),
-- caméra derrière l'épaule, glissade des mannequins sur leur rail (Slide), chorégraphie de la
-- catégorie de sa lame (Choreography, Config/Choreo) ou gestes provisoires (Swing) sinon, réaction
-- du mannequin, « +X », série, bulle x2, QUITTER. Le client ne décide d'aucun gain : le serveur
-- compte un coup toutes les StrikeInterval s (Remote TrainStrike) ; avec une chorégraphie, ces gains
-- s'additionnent et le « +X » sort aux impacts de l'animation.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Blades = require(ReplicatedStorage.Config.Blades)
local Choreo = require(ReplicatedStorage.Config.Choreo)
local ChoreoClips = require(ReplicatedStorage.Config.ChoreoClips)
local ChoreoMath = require(ReplicatedStorage.Shared.ChoreoMath)
local Dummies = require(ReplicatedStorage.Config.Dummies)
local Theme = require(ReplicatedStorage.Config.Theme)
local World = require(ReplicatedStorage.Config.World)
local Net = require(ReplicatedStorage.Shared.Net)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Strings = require(ReplicatedStorage.Shared.Strings)
local TrainingMath = require(ReplicatedStorage.Shared.TrainingMath)
local CameraShake = require(script.Parent.CameraShake)
local DataController = require(script.Parent.DataController)
local PlotController = require(script.Parent.PlotController)
local SoundController = require(script.Parent.SoundController)
local Blade = require(script.Blade)
local BodyFx = require(script.BodyFx)
local Choreography = require(script.Choreography)
local Effects = require(script.Effects)
local Signs = require(script.Signs)
local Slide = require(script.Slide)
local Spin = require(script.Spin)
local Swing = require(script.Swing)
local TrainingCamera = require(script.TrainingCamera)
local TrainingHud = require(script.TrainingHud)
local WeaponFx = require(script.WeaponFx)

local localPlayer = Players.LocalPlayer
local UIKit = require(localPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

local PLUS_TEXT_HEIGHT = 1.5 -- taille du « +X » au-dessus du mannequin (studs)
local PLUS_TEXT_RISE = 1.2 -- montée du « +X » : il reste sous la barre de Range

local TrainingController = {}

TrainingController.Started = Signal.new()
TrainingController.Stopped = Signal.new()

local training = false
local busy = false -- une demande au serveur est en cours
local startedAfterLoad = false -- les mannequins déjà là au lancement n'ont pas de pop d'apparition
local armed = true -- faux après une séance tant que le joueur n'est pas sorti du cercle
local nextCheck = 0
local retries = 0 -- demandes refusées depuis l'entrée dans le cercle

local hud: TrainingHud.Hud
local swing: Swing.Handle? = nil
local blade: Blade.Handle? = nil
local choreo: Choreography.Handle? = nil
local leaving = false -- QUITTER cliqué : la sortie se joue
local trainingCamera: TrainingCamera.Handle? = nil
local groundY = 0 -- sol sous le joueur pendant la séance
-- Gains comptés par le serveur, pas encore montrés (ils sortent à l'impact suivant de l'animation)
local pending = { Gain = 0, BoostedHits = 0, Streak = 1 } -- BoostedHits : coups x2 dans ce gain
local hitCount = 0 -- impacts joués depuis le début de la séance
-- Bulle x2 : coups x2 accordés par le serveur et pas encore montrés ; actif jusqu'au dernier
local boost = { Left = 0, Active = false }
local session = 0 -- numéro de séance (les délais d'une séance finie ne touchent pas la suivante)
local ownDummy: Model? = nil
local buyPrompt: ProximityPrompt? = nil
local diedConnection: RBXScriptConnection? = nil
-- Vitesse et saut d'avant la séance, rendus à la sortie
local frozen: { Humanoid: Humanoid, WalkSpeed: number, CanJump: boolean }? = nil

local startRemote: RemoteFunction
local stopRemote: RemoteFunction
local popRemote: RemoteFunction
local purchaseRemote: RemoteFunction

local function abbreviate(value: number): string
	return NumberFormat.abbreviate(value, Strings.get("Format.DecimalSep"))
end

local function controls(): any
	local playerModule = localPlayer:WaitForChild("PlayerScripts"):FindFirstChild("PlayerModule")
	if not playerModule then
		return nil
	end
	local ok, module = pcall(function()
		return (require :: any)(playerModule)
	end)
	return if ok then module:GetControls() else nil
end

-- Bouton « Réinitialiser » du menu Roblox : coupé pendant la séance (seul QUITTER fait sortir)
local function allowReset(allowed: boolean)
	pcall(function()
		StarterGui:SetCore("ResetButtonCallback", allowed)
	end)
end

local function makePrompt(parent: Instance, name: string, distance: number): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.Style = Enum.ProximityPromptStyle.Custom -- dessiné par PromptController
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = distance
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.Parent = parent
	return prompt
end

local startTraining: () -> ()
local buyDummy: () -> ()

-- Met à jour son mannequin et le prompt d'achat de son plot
local function refresh()
	local plot = PlotController:GetOwnPlot()
	if not plot then
		return
	end

	local dummy = plot:FindFirstChild("Dummy")
	ownDummy = if dummy and dummy:IsA("Model") then dummy else nil

	local sign = plot:FindFirstChild("DummySign")
	local board = sign and sign:FindFirstChild("Board")
	if board and not buyPrompt then
		local prompt = makePrompt(board, "BuyPrompt", Dummies.SignPromptDistance)
		prompt.ActionText = Strings.get("Prompt.Buy")
		prompt.Triggered:Connect(function()
			buyDummy()
		end)
		buyPrompt = prompt
	end
	if buyPrompt then
		local level = tonumber(DataController:Get("DummyLevel")) or 0
		buyPrompt.Enabled = not training and Signs.nextDummy(level) ~= nil
	end
end

local function exit(tellServer: boolean)
	if not training then
		return
	end
	training = false

	if diedConnection then
		diedConnection:Disconnect()
		diedConnection = nil
	end
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.AutoRotate = true
	end
	local was = frozen
	frozen = nil
	if was and was.Humanoid.Parent then
		was.Humanoid.WalkSpeed = was.WalkSpeed
		was.Humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, was.CanJump)
	end
	local playerControls = controls()
	if playerControls then
		playerControls:Enable()
	end
	allowReset(true)
	local camera = workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
	end
	if swing then
		swing:Destroy()
		swing = nil
	end
	if choreo then
		choreo:Destroy()
		choreo = nil
	end
	if trainingCamera then
		trainingCamera:Stop()
		trainingCamera = nil
	end
	if character then
		BodyFx.clear(character)
	end
	WeaponFx.clear()
	CameraShake.clear()
	leaving = false
	pending.Gain = 0
	pending.BoostedHits = 0
	boost.Left = 0
	boost.Active = false
	if blade then
		blade:Destroy()
		blade = nil
	end
	hud:Hide()
	armed = false -- pour relancer, il faut sortir du cercle puis y revenir
	refresh()
	TrainingController.Stopped:Fire()

	if tellServer then
		task.spawn(function()
			pcall(function()
				stopRemote:InvokeServer()
			end)
		end)
	end
end

-- Lame équipée (ou celle du départ)
local function equippedBlade(): Blades.Blade?
	return Blades.ById[tostring(DataController:Get("BladeEquipped"))] or Blades.ById[Blades.StartBlade]
end

-- Catégorie de la lame équipée (famille de mouvements à l'entraînement)
local function bladeCategory(): string?
	local equipped = equippedBlade()
	return if equipped then equipped.Category else nil
end

-- Position au sol sous le bassin (le corps se déplace dans l'animation, la racine reste au centre)
local function bodyGround(): Vector3?
	local character = localPlayer.Character
	local lower = character and character:FindFirstChild("LowerTorso")
	if not lower or not lower:IsA("BasePart") then
		return nil
	end
	return Vector3.new(lower.Position.X, groundY, lower.Position.Z)
end

-- x2 allumé ou éteint : le joueur est recouvert de violet, la lame passe au violet
local function setBoost(on: boolean)
	if boost.Active == on then
		return
	end
	boost.Active = on
	if blade then
		blade:SetBoost(on)
	end
	local character = localPlayer.Character
	if character then
		BodyFx.aura(character, on)
	end
end

-- Le mannequin encaisse un coup : il est poussé (bascule et recul), flash, croissant de coupe, éclat,
-- petite secousse de caméra, son, et le « +X » des gains pas encore montrés
local function strikeDummy(index: number, gain: number, streak: number, boostedHits: number)
	local dummy = ownDummy
	local root = if dummy then dummy.PrimaryPart else nil
	if not training or not dummy or not root then
		return
	end
	-- Les coups x2 montrés sont décomptés ; le dernier éteint le x2
	local wasBoosted = boostedHits > 0
	if wasBoosted then
		boost.Left = math.max(boost.Left - boostedHits, 0)
		hud:SetBoost(boost.Left)
		if boost.Left == 0 then
			setBoost(false)
		end
	end
	local boosted = wasBoosted or boost.Active
	-- Croissant de coupe qui traverse le mannequin, tourné selon le coup (violet pendant le x2)
	local cut, sweep = WeaponFx.crescent(
		Vector3.new(root.Position.X, groundY + Dummies.Height * Choreo.Slash.Crescent.Height, root.Position.Z),
		boosted
	)
	-- Poussé en s'éloignant du joueur, dévié dans le sens de la coupe
	local impact = Dummies.Show.Impact
	local from = bodyGround()
	local away = if from then Vector3.new(root.Position.X - from.X, 0, root.Position.Z - from.Z) else Vector3.zero
	local along = Vector3.new(sweep.X, 0, sweep.Z)
	local push = (if away.Magnitude > 1e-3 then away.Unit else Vector3.zero) * (1 - impact.Sweep)
		+ (if along.Magnitude > 1e-3 then along.Unit else Vector3.zero) * impact.Sweep
	Effects.hit(dummy, index, push, boosted)
	WeaponFx.impact(cut, sweep, boosted)
	local shake = Choreo.Camera.HitShake
	CameraShake.shake(shake.Amplitude * (if boosted then shake.BoostScale else 1), shake.Seconds, shake.Frequency)
	if trainingCamera then
		trainingCamera:Hit(boosted)
	end
	SoundController:Play(`dummy_hit_{tostring(dummy:GetAttribute("Debris"))}`, root)
	if gain <= 0 then
		return
	end
	local streakCfg = Dummies.Streak
	local color = if streak >= streakCfg.GoldFrom then Theme.Colors.Energy else Theme.Colors.Range
	local height = PLUS_TEXT_HEIGHT * (if wasBoosted then Dummies.Show.BoostTextScale else 1)
	local top = root.Position + Vector3.new((math.random() - 0.5) * 2, Dummies.Height + 0.5, 0)
	UIKit.WorldFloatingText(top, "+" .. abbreviate(gain), color, height, PLUS_TEXT_RISE)
end

-- Où la lame lancée s'arrête : plantée dans le mannequin, la poignée dépasse côté joueur
local function stickPoint(): Vector3?
	local dummy = ownDummy
	local root = dummy and dummy.PrimaryPart
	local from = bodyGround()
	if not root or not from then
		return nil
	end
	local center = Vector3.new(root.Position.X, groundY + Choreo.Blade.StickHeight, root.Position.Z)
	local flat = Vector3.new(center.X - from.X, 0, center.Z - from.Z)
	local back = if flat.Magnitude > 1e-3 then flat.Unit * Choreo.Blade.StickBack else Vector3.zero
	return center - back
end

-- Point sur l'axe du mannequin, à `height` du sol
local function dummyPoint(height: number): Vector3?
	local root = ownDummy and ownDummy.PrimaryPart
	if not root then
		return nil
	end
	return Vector3.new(root.Position.X, groundY + height, root.Position.Z)
end

-- Arme vue le long de son vol : lookAt vers `toward`, qui tourne bout par-dessus bout (ou à plat)
local function spun(at: Vector3, toward: Vector3, angle: number, flat: boolean): CFrame
	local dir = Vector3.new(toward.X - at.X, if flat then 0 else toward.Y - at.Y, toward.Z - at.Z)
	local look = if dir.Magnitude > 1e-3 then CFrame.lookAt(at, at + dir) else CFrame.new(at)
	local turn = if flat then CFrame.Angles(0, angle, 0) else CFrame.Angles(-angle, 0, 0)
	return look * turn * CFrame.Angles(-math.pi / 2, 0, 0)
end

-- Trajets des armes qui reviennent dans la main (Config/Choreo.Blade), u de 0 à 1 sur `seconds`.
-- Le retour vise la main où elle est à cet instant (le corps bouge pendant le vol)
local function flightPath(kind: string, held: Blade.Handle, seconds: number): Blade.Path?
	local cfg = Choreo.Blade
	local start = held:GripCFrame().Position
	local target = dummyPoint(cfg.OrbitHeight)
	local character = localPlayer.Character
	if not target or not character then
		return nil
	end
	local turns = cfg.FlightTurnsPerSecond * math.pi * 2 * seconds
	if kind == "Boomerang" then
		-- Bout par-dessus bout jusqu'au mannequin (u = 0,5), puis retour en cloche
		local up = Vector3.new(0, cfg.BoomerangHeight, 0)
		return function(u: number): CFrame
			local hand = held:HandCFrame().Position
			local at = if u < 0.5
				then start:Lerp(target, u * 2) + up * math.sin(math.pi * u * 2)
				else target:Lerp(hand, u * 2 - 1) + up * 0.6 * math.sin(math.pi * (u * 2 - 1))
			return spun(at, target, u * turns, false)
		end
	elseif kind == "Sidearm" then
		-- À plat : traverse le mannequin, fait une boucle derrière lui, le retraverse au retour
		local flat = Vector3.new(target.X - start.X, 0, target.Z - start.Z)
		if flat.Magnitude < 1e-3 then
			return nil
		end
		local unit = flat.Unit
		local side = unit:Cross(Vector3.yAxis)
		local radius = cfg.SidearmWidth / 2
		local beyond = target + unit * radius
		return function(u: number): CFrame
			local hand = held:HandCFrame().Position
			local at
			if u < 0.4 then
				at = start:Lerp(beyond, u / 0.4)
			elseif u < 0.6 then
				local a = (u - 0.4) / 0.2 * math.pi * 2
				at = beyond + side * radius * (1 - math.cos(a)) + unit * radius * math.sin(a)
			else
				at = beyond:Lerp(hand, (u - 0.6) / 0.4)
			end
			return spun(at, target, u * turns, true)
		end
	elseif kind == "Orbit" then
		-- Rejoint le cercle autour du mannequin, en fait OrbitLaps tours, revient
		local flat = Vector3.new(start.X - target.X, 0, start.Z - target.Z)
		local a0 = math.atan2(flat.Z, flat.X)
		local function around(a: number): Vector3
			return target + Vector3.new(math.cos(a), 0, math.sin(a)) * cfg.OrbitRadius
		end
		return function(u: number): CFrame
			local hand = held:HandCFrame().Position
			local at
			if u < 0.15 then
				at = start:Lerp(around(a0), u / 0.15)
			elseif u < 0.85 then
				at = around(a0 + (u - 0.15) / 0.7 * cfg.OrbitLaps * math.pi * 2)
			else
				at = around(a0 + cfg.OrbitLaps * math.pi * 2):Lerp(hand, (u - 0.85) / 0.15)
			end
			return spun(at, target, u * turns, true)
		end
	elseif kind == "Roll" then
		-- Le manche roule autour de la nuque : son milieu tourne autour du cou, à plat
		local head = character:FindFirstChild("Head")
		if not head or not head:IsA("BasePart") then
			return nil
		end
		return function(u: number): CFrame
			local neck = head.Position - Vector3.new(0, head.Size.Y * 0.55, 0)
			local a = u * cfg.RollTurns * math.pi * 2
			return CFrame.new(neck)
				* CFrame.Angles(0, a, 0)
				* CFrame.new(0, 0, cfg.RollRadius)
				* CFrame.Angles(0, 0, -math.pi / 2)
				* CFrame.new(0, -0.4, 0)
		end
	end
	return nil
end

-- Repères de la chorégraphie : impacts, ruées, sauts, lame
local function onChoreoEvent(name: string, info: Choreography.EventInfo)
	if not training then
		return
	end
	local held = blade
	local clip = ChoreoClips[info.Clip]
	if name == "Hit" then
		hitCount += 1
		SoundController:Play("slash_light")
		strikeDummy(
			TrainingMath.strikeIndex(hitCount, Dummies.StrikesPerSet),
			pending.Gain,
			pending.Streak,
			pending.BoostedHits
		)
		pending.Gain = 0
		pending.BoostedHits = 0
	elseif name == "Dash" then
		-- La traînée du corps s'allume seule avec la vitesse (BodyFx)
		SoundController:Play("train_dash")
	elseif name == "Land" then
		SoundController:Play("train_land")
	elseif not held then
		return
	elseif name == "Spin" then
		held:SetSpinning(true)
	elseif name == "SpinEnd" then
		held:SetSpinning(false)
	elseif name == "Grip" then
		held:SetGrip("Reverse")
	elseif name == "Throw" then
		local target = stickPoint()
		local flight = ChoreoMath.timeUntil(clip.Events, info.Time, "Stick")
		if target and flight then
			held:Throw(target, flight / math.max(info.Speed, 0.1))
			SoundController:Play("blade_throw")
		end
	elseif name == "Toss" then
		local flight = ChoreoMath.timeUntil(clip.Events, info.Time, "Catch")
		if flight then
			held:Toss(flight / math.max(info.Speed, 0.1))
			SoundController:Play("blade_throw")
		end
	elseif name == "Catch" then
		held:Catch()
		SoundController:Play("blade_catch")
	elseif name == "Sheathe" then
		held:Sheathe()
		SoundController:Play("blade_sheathe")
	elseif name == "Draw" then
		held:Draw()
		SoundController:Play("blade_draw")
	elseif name == "Ground" then
		SoundController:Play("train_ground")
	elseif name == "Shock" then
		SoundController:Play("train_shock")
	elseif name == "Wave" or name == "Crescent" then
		SoundController:Play("train_wave")
	elseif name == "Boomerang" or name == "Sidearm" or name == "Orbit" or name == "Roll" then
		local flight = ChoreoMath.timeUntil(clip.Events, info.Time, "Catch")
		if flight then
			local seconds = flight / math.max(info.Speed, 0.1)
			local path = flightPath(name, held, seconds)
			if path then
				held:Fly(path, seconds)
				SoundController:Play("blade_throw")
			end
		end
	elseif name == "Swap" then
		held:SwapHands()
	elseif name == "Crack" then
		SoundController:Play("train_crack")
	elseif name == "Flick" then
		SoundController:Play("train_flick")
	end
end

-- Début d'une phrase (traînée) ou retour en garde (tout remis en place, même après une coupure)
local function onChoreoPhrase(clip: string?)
	if clip and trainingCamera then
		trainingCamera:Phrase()
	end
	local held = blade
	if held then
		held:SetSwinging(clip ~= nil)
		if not clip then
			held:SetSpinning(false)
			held:Catch()
			held:Draw()
		end
	end
end

-- Renvoie faux si la séance ne peut pas se jouer ici (pas de personnage) : le serveur est prévenu
local function enter(stand: CFrame, fight: CFrame, dummy: Model): boolean
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or not root or not root:IsA("BasePart") or not dummy.PrimaryPart then
		return false
	end
	session += 1
	-- Sol sous le joueur : la hauteur de la mise en garde moins celle de ses jambes (TrainingService)
	groundY = stand.Position.Y - humanoid.HipHeight - root.Size.Y / 2
	-- Le mannequin vient de la réponse du serveur : ne pas dépendre de refresh() (il peut être en retard)
	ownDummy = dummy
	training = true

	-- Mise en garde figée (la racine est aussi ancrée par le serveur) : plus de déplacement, de saut
	-- ni de réinitialisation, il fait face au mannequin
	humanoid.AutoRotate = false
	humanoid:Move(Vector3.zero)
	-- PlayerModule absent dans certains Studio : les commandes ne se coupent pas toujours, on fige aussi
	-- la vitesse et le saut (sinon les animations de marche et de saut se jouent sur place)
	frozen = {
		Humanoid = humanoid,
		WalkSpeed = humanoid.WalkSpeed,
		CanJump = humanoid:GetStateEnabled(Enum.HumanoidStateType.Jumping),
	}
	humanoid.WalkSpeed = 0
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	local playerControls = controls()
	if playerControls then
		playerControls:Disable()
	end
	allowReset(false)
	diedConnection = humanoid.Died:Connect(function()
		exit(false)
	end)

	-- Caméra de la séance : derrière l'épaule à l'arrivée, puis des cadrages qui changent (TrainingCamera)
	local camera = workspace.CurrentCamera
	if camera then
		trainingCamera = TrainingCamera.start(camera, stand, fight, function(): BasePart?
			local lower = character:FindFirstChild("LowerTorso")
			return if lower and lower:IsA("BasePart") then lower else nil
		end)
	end

	hitCount = 0
	pending.Gain = 0
	pending.BoostedHits = 0
	pending.Streak = Dummies.Streak.Start
	boost.Left = 0
	boost.Active = false
	local category = bladeCategory()
	local equipped = equippedBlade()
	blade = Blade.equip(character, category, nil, if equipped then equipped.Id else nil)
	-- Traînée de déplacement pendant toute la séance (elle s'allume quand il va vite)
	BodyFx.trail(character, function(): boolean
		return boost.Active
	end)
	choreo = if category
		then Choreography.start(character, category, {
			Event = onChoreoEvent,
			Phrase = onChoreoPhrase,
			Streak = function(): number
				return pending.Streak
			end,
			Boosted = function(): boolean
				return boost.Active
			end,
		})
		else nil
	if not choreo then
		-- Catégorie sans chorégraphie (ou animations absentes) : gestes provisoires
		swing = Swing.attach(character, Dummies.Show.ImpactDelay, Dummies.StrikeInterval)
	end

	hud:Show()
	hud:SetRange(tonumber(DataController:Get("Range")) or 0)
	hud:SetStreak(Dummies.Streak.Start)
	refresh()
	TrainingController.Started:Fire()
	return true
end

startTraining = function()
	if training or busy then
		return
	end
	busy = true
	local ok, result = pcall(function()
		return startRemote:InvokeServer()
	end)
	busy = false
	if
		ok
		and type(result) == "table"
		and result.ok
		and typeof(result.stand) == "CFrame"
		and typeof(result.fight) == "CFrame"
		and typeof(result.dummy) == "Instance"
		and result.dummy:IsA("Model")
	then
		retries = 0
		armed = false
		if not enter(result.stand, result.fight, result.dummy) then
			task.spawn(function()
				pcall(function()
					stopRemote:InvokeServer()
				end)
			end)
		end
		return
	end
	-- Refus : le plus souvent le serveur ne le voit pas encore dans le cercle (latence). Tant qu'il y
	-- est, watchRing redemande un peu plus tard ; sans mannequin, ou après trop d'essais, on abandonne.
	local reason = if ok and type(result) == "table" then result.reason else nil
	retries += 1
	nextCheck = os.clock() + Dummies.Ring.RetrySeconds
	if reason == "NoDummy" or retries >= Dummies.Ring.MaxRetries then
		retries = 0
		armed = false -- plus d'essai tant qu'il reste dans le cercle
		SoundController:Play("error_buzz")
	end
end

-- Cercle de son plot : y entrer lance la séance ; après une séance, il faut d'abord en sortir
local function watchRing()
	local now = os.clock()
	if now < nextCheck then
		return
	end
	nextCheck = now + Dummies.Ring.CheckSeconds
	if training or busy then
		return
	end
	local plot = PlotController:GetOwnPlot()
	local ring = plot and plot:FindFirstChild("TrainingRing")
	local spot = plot and plot:FindFirstChild("DummySpot")
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (ring and spot and spot:IsA("BasePart") and root and root:IsA("BasePart") and humanoid) then
		return
	end
	local offset = root.Position - spot.Position
	local inside = Vector3.new(offset.X, 0, offset.Z).Magnitude <= Dummies.Ring.Radius
		and math.abs(offset.Y) < Dummies.Height * 2
	if not inside then
		armed = true
		retries = 0
	elseif armed and humanoid.Health > 0 then
		startTraining()
	end
end

buyDummy = function()
	if training or busy then
		return
	end
	local level = tonumber(DataController:Get("DummyLevel")) or 0
	local nextDummy = Signs.nextDummy(level)
	if not nextDummy then
		return
	end
	busy = true
	local ok, result = pcall(function()
		return purchaseRemote:InvokeServer({ kind = "Dummy", id = nextDummy.Id })
	end)
	busy = false
	if ok and type(result) == "table" and result.ok then
		SoundController:Play("purchase_success")
		UIKit.Toast(
			Strings.get("Notify.DummyBought", { name = Strings.get(`Dummy.{nextDummy.Id}`) }),
			Theme.Colors.Cash
		)
	else
		SoundController:Play("error_buzz")
		local plot = PlotController:GetOwnPlot()
		if plot then
			Signs.shake(plot)
		end
		if ok and type(result) == "table" and result.reason == "NotEnoughCash" then
			UIKit.Toast(Strings.get("Notify.NotEnoughCash"), Theme.Buttons.locked.Fill)
		end
	end
end

-- Un coup compté par le serveur : geste, puis à l'impact le mannequin réagit et le « +X » sort
local function onStrike(payload: any)
	if not training or type(payload) ~= "table" then
		return
	end
	local gain, streak, count = tonumber(payload.gain), tonumber(payload.streak), tonumber(payload.count)
	if not (gain and streak and count) then
		return
	end
	local boosted = payload.boosted == true
	local index = TrainingMath.strikeIndex(count, math.min(Dummies.StrikesPerSet, Swing.Count))
	local streakCfg = Dummies.Streak
	local show = Dummies.Show
	hud:SetStreak(streak)
	local held = blade
	if held then
		-- La traînée s'épaissit avec la série
		local progress = (streak - streakCfg.Start) / math.max(streakCfg.Max - streakCfg.Start, 0.1)
		held:SetWidth(1 + (show.MaxTrailScale - 1) * progress)
	end

	if choreo then
		-- Chorégraphie : le gain attend le prochain impact de l'animation
		pending.Gain += gain
		pending.Streak = streak
		pending.BoostedHits += if boosted then 1 else 0
		if leaving then
			pending.Gain = 0
		end
		return
	end

	if swing then
		swing:Strike(index)
	end
	if held then
		held:SetSwinging(true)
		task.delay(show.ImpactDelay * 2, function()
			if blade == held then
				held:SetSwinging(false)
			end
		end)
	end
	SoundController:Play("slash_light")
	task.delay(show.ImpactDelay, function()
		strikeDummy(index, gain, streak, if boosted then 1 else 0)
	end)
end

local function onBubble(payload: any)
	if not training or type(payload) ~= "table" then
		return
	end
	local id, x, y, expiresIn =
		tonumber(payload.id), tonumber(payload.x), tonumber(payload.y), tonumber(payload.expiresIn)
	if not (id and x and y and expiresIn) then
		return
	end
	SoundController:Play("train_bubble")
	hud:ShowBubble(id, x, y, expiresIn, function(bubbleId: number)
		-- Retour immédiat : la bulle éclate et la caméra zoome au clic, le x2 arrive avec la réponse
		hud:PopBubble(bubbleId, true)
		if trainingCamera then
			trainingCamera:Punch()
		end
		local ok, result = pcall(function()
			return popRemote:InvokeServer(bubbleId)
		end)
		if ok and type(result) == "table" and result.ok and training then
			local strikes = tonumber(result.strikes) or Dummies.Bubble.Strikes.Min
			boost.Left += strikes
			hud:SetBoost(boost.Left)
			setBoost(true)
			SoundController:Play("purchase_success")
		end
	end)
end

-- Mannequins de tous les plots : pop à l'apparition, réaction aux coups des autres joueurs
local function watchDummy(model: Instance)
	if not model:IsA("Model") then
		return
	end
	Slide.track(model)
	if startedAfterLoad then
		task.defer(function()
			if model.Parent then
				Effects.pop(model)
				local plot = PlotController:GetOwnPlot()
				if plot and model:IsDescendantOf(plot) then
					SoundController:Play("dummy_upgrade", model.PrimaryPart)
				end
			end
		end)
	end
	model:GetAttributeChangedSignal("Strikes"):Connect(function()
		local strikes = tonumber(model:GetAttribute("Strikes")) or 0
		-- Son propre mannequin réagit déjà au Remote TrainStrike, calé sur le geste
		if strikes > 0 and not (training and model == ownDummy) then
			Effects.hit(model, TrainingMath.strikeIndex(strikes, Dummies.StrikesPerSet))
		end
	end)
	task.defer(refresh)
end

function TrainingController:IsTraining(): boolean
	return training
end

function TrainingController:Init()
	startRemote = Net.func("StartTraining")
	stopRemote = Net.func("StopTraining")
	popRemote = Net.func("PopBubble")
	purchaseRemote = Net.func("Purchase")
	hud = TrainingHud.create()
	hud:OnQuit(function()
		if not training or leaving then
			return
		end
		SoundController:Play("ui_click")
		local active = choreo
		if not active then
			exit(true)
			return
		end
		-- La lame est rangée, puis il est libre (filet de sécurité si la sortie ne finit pas)
		leaving = true
		local mySession = session
		active:Stop(function()
			if session == mySession then
				exit(true)
			end
		end)
		local set = Choreo.Sets[bladeCategory() or ""]
		local exitClip = set and ChoreoClips[set.Exit]
		task.delay((if exitClip then exitClip.Length else 0) + Choreo.FadeSeconds * 2 + 1, function()
			if session == mySession and leaving then
				exit(true)
			end
		end)
	end)
end

function TrainingController:Start()
	Spin.start()
	Slide.setEvents({
		Kicked = function(model: Model)
			SoundController:Play("dummy_slide", model.PrimaryPart)
		end,
		Bumped = function(model: Model, speed: number)
			SoundController:Play(
				"dummy_bump",
				model.PrimaryPart,
				math.clamp(speed / Dummies.Slide.ArriveSpeed, 0.8, 1.2)
			)
		end,
	})
	Net.event("TrainStrike").OnClientEvent:Connect(onStrike)
	Net.event("TrainBubble").OnClientEvent:Connect(onBubble)
	Net.event("TrainStopped").OnClientEvent:Connect(function()
		exit(false)
	end)

	Signs.start(function(): number
		return tonumber(DataController:Get("Cash")) or 0
	end)

	DataController.Changed:Connect(function(key: string, value: any)
		if key == "Range" and training and type(value) == "number" then
			hud:SetRange(value)
		elseif key == "Cash" then
			Signs.refreshAll()
		elseif key == "DummyLevel" then
			refresh()
		end
	end)
	DataController.Loaded:Connect(function()
		Signs.refreshAll()
		refresh()
	end)

	local dummyTag = World.Tags.Dummy
	CollectionService:GetInstanceAddedSignal(dummyTag):Connect(watchDummy)
	CollectionService:GetInstanceRemovedSignal(dummyTag):Connect(function()
		task.defer(refresh)
	end)
	for _, model in CollectionService:GetTagged(dummyTag) do
		watchDummy(model)
	end

	-- Son plot peut arriver après le contrôleur (attribution, streaming)
	local function watchPlot(plot: Instance)
		plot:GetAttributeChangedSignal("OwnerUserId"):Connect(refresh)
		refresh()
	end
	CollectionService:GetInstanceAddedSignal(World.Tags.Plot):Connect(watchPlot)
	for _, plot in CollectionService:GetTagged(World.Tags.Plot) do
		watchPlot(plot)
	end

	localPlayer.CharacterRemoving:Connect(function()
		exit(false)
	end)
	RunService.Heartbeat:Connect(watchRing)

	task.delay(3, function()
		startedAfterLoad = true
	end)
end

return TrainingController
