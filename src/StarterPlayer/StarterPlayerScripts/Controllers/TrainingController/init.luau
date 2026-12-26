--!strict
-- Entraînement au mannequin, côté client (doc 02 §11) : entrer dans le cercle de son plot lance la
-- séance (il faut en ressortir pour relancer après QUITTER), prompt ACHETER du panneau, mise en
-- garde figée (plus aucun déplacement ni saut ni réinitialisation : seul QUITTER fait sortir),
-- caméra derrière l'épaule, glissade des mannequins sur leur rail (Slide), chorégraphie sans temps mort de la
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
local CurrentBlade = require(ReplicatedStorage.Shared.CurrentBlade)
local Net = require(ReplicatedStorage.Shared.Net)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Strings = require(ReplicatedStorage.Shared.Strings)
local TrainingMath = require(ReplicatedStorage.Shared.TrainingMath)
local CameraShake = require(script.Parent.CameraShake)
local DataController = require(script.Parent.DataController)
local PlotController = require(script.Parent.PlotController)
local SoundController = require(script.Parent.SoundController)
local Actions = require(script.Parent.UIController.Actions)
local Blade = require(script.Blade)
local BodyFx = require(script.BodyFx)
local Choreography = require(script.Choreography)
local Effects = require(script.Effects)
local Ghosts = require(script.Ghosts)
local Signs = require(script.Signs)
local Slide = require(script.Slide)
local Spin = require(script.Spin)
local Swing = require(script.Swing)
local TrainingCamera = require(script.TrainingCamera)
local TrainingHud = require(script.TrainingHud)
local WeaponFx = require(script.WeaponFx)

local localPlayer = Players.LocalPlayer
local UIKit = require(localPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

local GROUND_COLORS = { Color3.fromHex("#6B4A2E"), Color3.fromHex("#4F9A3A") } -- terre et herbe qui giclent
local HOLD_TOLERANCE = 0.05 -- écart de la racine au centre du cercle avant de la remettre en place (studs)
local PLUS_TEXT_AT = 0.62 -- hauteur où il apparaît (part du mannequin)
local PLUS_TEXT_SIDE = 2.6 -- à côté de lui (studs)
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
local trainingCamera: TrainingCamera.Handle? = nil
local groundY = 0 -- sol sous le joueur pendant la séance
-- Gains comptés par le serveur, pas encore montrés (ils sortent à l'impact suivant de l'animation)
local pending = { Gain = 0, BoostedHits = 0, Mult = 1, Streak = 1 } -- BoostedHits : coups x2 ou x3 dans ce gain
local hitCount = 0 -- impacts joués depuis le début de la séance
local ghosts: Ghosts.Handle? = nil
local holding: { Root: BasePart, Connection: RBXScriptConnection }? = nil -- racine tenue au centre du cercle
local plusSide = 1 -- côté du prochain « +X »
local power = 1 -- palier de puissance en cours (Config/Choreo.Power)
-- Bulle x2 ou x3 : coups accordés par le serveur et pas encore montrés ; Mult revient à 1 au dernier
local boost = { Left = 0, Mult = 1 }
local session = 0 -- numéro de séance (les délais d'une séance finie ne touchent pas la suivante)
local ownDummy: Model? = nil
local buyPrompt: ProximityPrompt? = nil
local diedConnection: RBXScriptConnection? = nil
-- Vitesse et saut d'avant la séance, rendus à la sortie
local frozen: { Humanoid: Humanoid, WalkSpeed: number, CanJump: boolean }? = nil

local startRemote: RemoteFunction
local stopRemote: RemoteFunction
local popRemote: RemoteFunction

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

-- Garde la racine au centre du cercle, face au mannequin, pendant toute la séance. Le serveur l'ancre déjà, mais
-- une autre scène (ruée, saut Sniper) peut la libérer sur cet écran seulement : le joueur glisserait alors
-- petit à petit, poussé par ses propres mouvements
local function hold(root: BasePart, stand: CFrame)
	local function pin()
		if not root.Anchored then
			root.Anchored = true
		end
		if (root.Position - stand.Position).Magnitude > HOLD_TOLERANCE then
			root.CFrame = stand
		end
	end
	pin()
	holding = { Root = root, Connection = RunService.Heartbeat:Connect(pin) }
end

local function exit(tellServer: boolean)
	if not training then
		return
	end
	training = false
	local held = holding
	holding = nil
	if held then
		held.Connection:Disconnect()
		if held.Root.Parent then
			held.Root.Anchored = false -- libre tout de suite, sans attendre la réponse du serveur
		end
	end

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
	if ghosts then
		ghosts:Destroy()
		ghosts = nil
	end
	WeaponFx.clear()
	CameraShake.clear()
	pending.Gain = 0
	pending.BoostedHits = 0
	pending.Mult = 1
	boost.Left = 0
	boost.Mult = 1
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
local function equippedBlade(): Blades.Blade
	return CurrentBlade.get(localPlayer)
end

-- Catégorie de la lame équipée (famille de mouvements à l'entraînement)
local function bladeCategory(): string?
	return equippedBlade().Category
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

-- Bonus allumé (2 ou 3) ou éteint (1) : le joueur et la barre prennent sa couleur
local function setBoost(mult: number)
	if boost.Mult == mult then
		return
	end
	boost.Mult = mult
	hud:SetBoost(mult)
	if blade then
		blade:SetBoost(mult > 1)
	end
	local character = localPlayer.Character
	if character then
		BodyFx.aura(character, mult)
	end
end

-- Couleurs des coups : la lame équipée, ou le bonus en cours
local function strikeLook(mult: number): WeaponFx.Look
	return WeaponFx.look(equippedBlade().Id, mult)
end

-- Palier de puissance de la série : traînée, braises et caméra suivent ; un palier passé se fête
local function setPower(streak: number, quiet: boolean?)
	local tier = ChoreoMath.tier(Choreo.Power, streak)
	if tier == power and not quiet then
		return
	end
	local up = tier > power and not quiet
	power = tier
	local cfg = Choreo.Power[tier]
	if blade then
		blade:SetLength(cfg.Trail)
	end
	local character = localPlayer.Character
	if character then
		BodyFx.embers(character, cfg.Embers, strikeLook(1).Main)
	end
	if trainingCamera then
		trainingCamera:Power(cfg.Fov, up)
	end
	if up then
		SoundController:Play("train_shock")
	end
end

-- Le mannequin encaisse un coup : il est poussé (bascule et recul), flash, coupe dans le sens de la lame,
-- éclats, petite secousse de caméra, son, et le « +X » des gains pas encore montrés. `heavy` : finition
local function strikeDummy(
	index: number,
	gain: number,
	streak: number,
	boostedHits: number,
	hitMult: number,
	heavy: boolean
)
	local dummy = ownDummy
	local root = if dummy then dummy.PrimaryPart else nil
	if not training or not dummy or not root then
		return
	end
	-- Les coups du bonus montrés sont décomptés ; le dernier l'éteint
	local mult = math.max(hitMult, boost.Mult)
	if boostedHits > 0 then
		boost.Left = math.max(boost.Left - boostedHits, 0)
		if boost.Left == 0 then
			setBoost(1)
		end
	end
	local boosted = mult > 1
	local strong = Choreo.Power[power]
	local slash = Choreo.Slash
	local tall = tonumber(dummy:GetAttribute("Height")) or Dummies.Height

	-- Coupe à la hauteur de la lame et dans son sens, si c'est bien elle qui touche
	local axis = Vector3.new(root.Position.X, groundY + tall * (slash.Height[1] + slash.Height[2]) / 2, root.Position.Z)
	local way: Vector3? = nil
	local height = axis.Y - groundY
	local held = blade
	if held then
		local tip, velocity = held:TipMotion(axis)
		local away = Vector3.new(tip.X - axis.X, 0, tip.Z - axis.Z).Magnitude
		if away <= slash.OwnReach then
			height = math.clamp(tip.Y - groundY, tall * slash.Height[1], tall * slash.Height[2])
			if velocity.Magnitude > 1 then
				way = velocity
			end
		end
	end
	local sweep = WeaponFx.strike({
		At = Vector3.new(axis.X, groundY + height, axis.Z),
		Way = way,
		Heavy = heavy,
		Scale = strong.Impact,
		Chunks = strong.Chunks,
		Dummy = dummy,
		Floor = groundY,
		Look = strikeLook(mult),
	})

	-- Poussé en s'éloignant du joueur, dévié dans le sens de la coupe
	local impact = Dummies.Show.Impact
	local from = bodyGround()
	local back = if from then Vector3.new(root.Position.X - from.X, 0, root.Position.Z - from.Z) else Vector3.zero
	local along = Vector3.new(sweep.X, 0, sweep.Z)
	local push = (if back.Magnitude > 1e-3 then back.Unit else Vector3.zero) * (1 - impact.Sweep)
		+ (if along.Magnitude > 1e-3 then along.Unit else Vector3.zero) * impact.Sweep
	local force = if heavy then impact.HeavyScale else impact.LightScale
	Effects.hit(dummy, index, push, force * (if boosted then impact.BoostScale else 1), not heavy)
	local shake = Choreo.Camera.HitShake
	CameraShake.shake(
		shake.Amplitude
			* strong.Shake
			* (if boosted then shake.BoostScale else 1)
			* (if heavy then shake.HeavyScale else 1),
		if heavy then shake.HeavySeconds else shake.Seconds,
		shake.Frequency
	)
	if trainingCamera then
		trainingCamera:Hit(boosted, heavy)
	end
	if heavy then
		SoundController:Play("train_impact", root)
		SoundController:Play("train_ground")
	end
	SoundController:Play(`dummy_hit_{tostring(dummy:GetAttribute("Debris"))}`, root)
	if not equippedBlade().Wood then
		SoundController:Play(if heavy then "train_slash_heavy" else "train_slash", root)
	end
	if gain <= 0 then
		return
	end
	local streakCfg = Dummies.Streak
	local color = if streak >= streakCfg.GoldFrom then Theme.Colors.Energy else Theme.Colors.Range
	local textHeight = PLUS_TEXT_HEIGHT * (Dummies.Show.BoostTextScale[hitMult] or 1)
	-- À côté du mannequin, à gauche puis à droite : au-dessus de sa tête, la barre de Range le cacherait
	local camera = workspace.CurrentCamera
	local side = if camera then camera.CFrame.RightVector else Vector3.xAxis
	plusSide = -plusSide
	-- Sur un géant, il reste à la hauteur d'un mannequin ordinaire : plus haut, il couvrirait la série
	local top = Vector3.new(root.Position.X, groundY + math.min(tall, Dummies.Height) * PLUS_TEXT_AT, root.Position.Z)
		+ side * plusSide * (PLUS_TEXT_SIDE + math.random() * 0.8)
	UIKit.WorldFloatingText(top, "+" .. abbreviate(gain), color, textHeight, PLUS_TEXT_RISE)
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

-- Trajet de la hache lancée, u de 0 à 1 sur `seconds` : elle rejoint le cercle autour du mannequin, en fait
-- plusieurs tours à plat et revient (Config/Choreo.Blade). Le retour vise la main où elle est à cet
-- instant (le corps bouge pendant le vol)
local function orbitPath(held: Blade.Handle, seconds: number, laps: number): Blade.Path?
	local cfg = Choreo.Blade
	local start = held:GripCFrame().Position
	local target = dummyPoint(cfg.OrbitHeight)
	if not target then
		return nil
	end
	local turns = cfg.FlightTurnsPerSecond * math.pi * 2 * seconds
	local flat = Vector3.new(start.X - target.X, 0, start.Z - target.Z)
	local a0 = math.atan2(flat.Z, flat.X)
	local function around(a: number): Vector3
		return target + Vector3.new(math.cos(a), 0, math.sin(a)) * cfg.OrbitRadius
	end
	return function(u: number): CFrame
		local at
		if u < 0.15 then
			at = start:Lerp(around(a0), u / 0.15)
		elseif u < 0.85 then
			at = around(a0 + (u - 0.15) / 0.7 * laps * math.pi * 2)
		else
			at = around(a0 + laps * math.pi * 2):Lerp(held:HandCFrame().Position, (u - 0.85) / 0.15)
		end
		-- À plat, la tête tourne autour du manche
		local dir = Vector3.new(target.X - at.X, 0, target.Z - at.Z)
		local look = if dir.Magnitude > 1e-3 then CFrame.lookAt(at, at + dir) else CFrame.new(at)
		return look * CFrame.Angles(0, u * turns, 0) * CFrame.Angles(-math.pi / 2, 0, 0)
	end
end

-- Sol au pied du mannequin, du côté du joueur : là où un coup abattu finit
local function groundPoint(): Vector3?
	local center, from = dummyPoint(0), bodyGround()
	if not center or not from then
		return nil
	end
	local flat = from - center
	return center + (if flat.Magnitude > 1e-3 then flat.Unit * Dummies.Plinth.Size / 2 else Vector3.zero)
end

-- Repères de la chorégraphie : impacts, ruées, sauts, lame. Aucun bruit de métal entre les coups :
-- la lame rangée, dégainée, rattrapée ou secouée est muette.
local function onChoreoEvent(name: string, info: Choreography.EventInfo)
	if not training then
		return
	end
	local held = blade
	local clip = ChoreoClips[info.Clip]
	if ChoreoMath.isHit(name) then
		hitCount += 1
		SoundController:Play("slash_light")
		strikeDummy(
			TrainingMath.strikeIndex(hitCount, Dummies.StrikesPerSet),
			pending.Gain,
			pending.Streak,
			pending.BoostedHits,
			pending.Mult,
			name == "Heavy"
		)
		pending.Gain = 0
		pending.BoostedHits = 0
		pending.Mult = 1
	elseif name == "Dash" or name == "Jump" then
		-- Ruée ou salto : un souffle, et des silhouettes derrière lui. La traînée du corps s'allume seule
		-- avec la vitesse (BodyFx)
		SoundController:Play("train_dash")
		if ghosts then
			ghosts:Dash(Choreo.Power[power].Ghosts)
		end
	elseif name == "Land" then
		SoundController:Play("train_land")
		local feet = bodyGround()
		if feet then
			WeaponFx.land(feet, GROUND_COLORS)
		end
	elseif name == "Ground" then
		local at = groundPoint()
		if at then
			WeaponFx.ground(at, Choreo.Power[power].Impact, GROUND_COLORS)
		end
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
	elseif name == "Catch" then
		held:Catch()
	elseif name == "Sheathe" then
		held:Sheathe()
	elseif name == "Draw" then
		held:Draw()
	elseif name == "Orbit" then
		local flight = ChoreoMath.timeUntil(clip.Events, info.Time, "Catch")
		if flight then
			local seconds = flight / math.max(info.Speed, 0.1)
			local laps = math.max(1, math.round(flight / Choreo.Blade.OrbitLapSeconds))
			local path = orbitPath(held, seconds, laps)
			if path then
				held:Fly(path, seconds)
				SoundController:Play("blade_throw")
			end
		end
	end
end

-- Début d'une phrase : tout est remis en place, même après une coupure. La traînée ne s'éteint jamais
local function onChoreoPhrase(_clip: string)
	if trainingCamera then
		trainingCamera:Phrase()
	end
	local held = blade
	if held then
		held:SetSwinging(true)
		held:SetSpinning(false)
		held:Catch()
		held:Draw()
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
	hold(root, stand)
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
	pending.Mult = 1
	pending.Streak = Dummies.Streak.Start
	boost.Left = 0
	boost.Mult = 1
	local category = bladeCategory()
	blade = Blade.equip(character, category, nil, equippedBlade().Id)
	-- Traînée de déplacement pendant toute la séance (elle s'allume quand il va vite) et silhouettes
	local bladeColor = strikeLook(1).Main
	BodyFx.trail(character, function(): number
		return boost.Mult
	end, { MinSpeed = Choreo.TrainTrail.MinSpeed, Lifetime = Choreo.TrainTrail.Lifetime, Color = bladeColor })
	ghosts = Ghosts.attach(character, bladeColor)
	setPower(Dummies.Streak.Start, true)
	choreo = if category
		then Choreography.start(character, category, {
			Event = onChoreoEvent,
			Phrase = onChoreoPhrase,
			Streak = function(): number
				return pending.Streak
			end,
			Boosted = function(): boolean
				return boost.Mult > 1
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
	local text = Strings.get("Notify.DummyBought", { name = Strings.get(`Dummy.{nextDummy.Id}`) })
	local bought = Actions.buy("Dummy", nextDummy.Id, text)
	busy = false
	if not bought then
		local plot = PlotController:GetOwnPlot()
		if plot then
			Signs.shake(plot)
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
	local mult = tonumber(payload.mult) or 1
	local index = TrainingMath.strikeIndex(count, math.min(Dummies.StrikesPerSet, Swing.Count))
	local show = Dummies.Show
	hud:SetStreak(streak)
	setPower(streak)
	local held = blade

	if choreo then
		-- Chorégraphie : le gain attend le prochain impact de l'animation
		pending.Gain += gain
		pending.Streak = streak
		if mult > 1 then
			pending.BoostedHits += 1
			pending.Mult = mult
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
		strikeDummy(index, gain, streak, if mult > 1 then 1 else 0, mult, false)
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
	if DataController:InTutorial() then
		return -- une seule chose à toucher : QUITTER
	end
	local mult = tonumber(payload.mult) or Dummies.Bubble.Mult
	SoundController:Play("toast")
	hud:ShowBubble(id, x, y, expiresIn, mult, function(bubbleId: number)
		-- Retour immédiat : la bulle éclate et la caméra zoome au clic, le bonus arrive avec la réponse
		hud:PopBubble(bubbleId, true)
		SoundController:Play("train_bubble")
		if trainingCamera then
			trainingCamera:Punch()
		end
		local ok, result = pcall(function()
			return popRemote:InvokeServer(bubbleId)
		end)
		if ok and type(result) == "table" and result.ok and training then
			local strikes = tonumber(result.strikes) or Dummies.Bubble.Strikes.Min
			boost.Left = strikes
			setBoost(tonumber(result.mult) or mult)
		end
	end)
end

-- Le coup d'un autre joueur, vu d'ici : une coupe aux couleurs de sa lame et quelques éclats, s'il est
-- assez près ; tous les StrikesPerSet coups, une finition
local function othersStrike(model: Model, strikes: number)
	local root = model.PrimaryPart
	local camera = workspace.CurrentCamera
	if not root or not camera then
		return
	end
	if (camera.CFrame.Position - root.Position).Magnitude > Choreo.Slash.OthersWithin then
		return
	end
	local plot = model:FindFirstAncestorWhichIsA("Model")
	local owner = plot and Players:GetPlayerByUserId(tonumber(plot:GetAttribute("OwnerUserId")) or 0)
	local bladeId = if owner then CurrentBlade.get(owner).Id else ""
	local tall = tonumber(model:GetAttribute("Height")) or Dummies.Height
	local cfg = Choreo.Slash.Height
	local floor = root.Position.Y - root.Size.Y / 2
	WeaponFx.strike({
		At = Vector3.new(root.Position.X, floor + tall * (cfg[1] + cfg[2]) / 2, root.Position.Z),
		Way = nil,
		Heavy = strikes % Dummies.StrikesPerSet == 0,
		Scale = 1,
		Chunks = 1,
		Dummy = model,
		Floor = floor,
		Look = WeaponFx.look(bladeId, 1),
	})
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
			othersStrike(model, strikes)
		end
	end)
	task.defer(refresh)
end

function TrainingController:IsTraining(): boolean
	return training
end

-- Tutoriel : QUITTER n'apparaît qu'après un peu d'entraînement
function TrainingController:SetQuit(shown: boolean)
	hud:SetQuit(shown)
end

function TrainingController:Init()
	startRemote = Net.func("StartTraining")
	stopRemote = Net.func("StopTraining")
	popRemote = Net.func("PopBubble")
	hud = TrainingHud.create()
	hud:OnQuit(function()
		if not training then
			return
		end
		-- Libre tout de suite, même en plein coup : l'animation s'efface en fondu
		exit(true)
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
	end, function()
		buyDummy()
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
