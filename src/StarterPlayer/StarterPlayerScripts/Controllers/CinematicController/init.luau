--!strict
-- Cinématique de capture (doc 07 §C1, doc 02 §8), sous forme de séquenceur d'étapes :
-- bandes cinéma, coup de pinceau et tirage de la chance (rouleaux), attaque selon le palier (1 à 5), coup final avec
-- éclatement en voxels, bouton PASSER. En Sniper, une lame qui a sa scène de lancer (ThrowScene,
-- Config/Throws) la joue à la place de l'attaque ; au palier 5, c'est ApexScene ; avec la mutation Diamant, DiamondScene. Le serveur a déjà tout décidé (dés, mutation, taille,
-- cote, palier) et l'animal est déjà dans le profil : ici on ne fait que le montrer.
-- La suite commune (mutation sur la silhouette, œuf, crans de taille, éclosion, révélation,
-- doc 07 §C2) est dans Outcome ; elle se termine par « CLIQUE POUR CONTINUER ».
-- La caméra est pilotée image par image pendant la séquence ; l'appelant (ThrowController,
-- SniperController) la rend au joueur ensuite, quoi qu'il arrive.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Animals = require(ReplicatedStorage.Config.Animals)
local Apex = require(ReplicatedStorage.Config.Apex)
local Blades = require(ReplicatedStorage.Config.Blades)
local ChestConfig = require(ReplicatedStorage.Config.ChestScene)
local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local Diamond = require(ReplicatedStorage.Config.Diamond)
local Provisional = require(ReplicatedStorage.Config.Provisional)
local Theme = require(ReplicatedStorage.Config.Theme)
local World = require(ReplicatedStorage.Config.World)
local Throws = require(ReplicatedStorage.Config.Throws)
local Signal = require(ReplicatedStorage.Shared.Signal)
local CameraShake = require(script.Parent.CameraShake)
local DataController = require(script.Parent.DataController)
local SoundController = require(script.Parent.SoundController)
local Fx = require(script.Parent.ThrowController.Fx)
local ApexScene = require(script.ApexScene)
local Attacker = require(script.Attacker)
local CatchHud = require(script.CatchHud)
local ChestScene = require(script.ChestScene)
local CinematicHud = require(script.CinematicHud)
local DiamondScene = require(script.DiamondScene)
local Outcome = require(script.Outcome)
local ReelShow = require(script.ReelShow)
local Path = require(script.Path)
local Sequencer = require(script.Sequencer)
local Stage = require(script.Stage)
local ThrowScene = require(script.ThrowScene)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

export type Params = {
	Result: any, -- `result` du serveur : mutation, taille, cote, palier
	Dice: any?, -- `dice` du serveur, à montrer avant l'attaque (mode Sniper)
	DiceHandle: ReelShow.Handle?, -- dés déjà montrés pendant l'élan (mode Lancer)
	First: boolean?, -- toute première capture : plus courte (Config/Cinematic.First)
	Skipped: boolean?, -- PASSER déjà pressé pendant le lancer : tout de suite la révélation
	Luck: any?, -- `dice` du serveur, déjà montré : seulement pour savoir si la lame s'éveille (mode Lancer)
	Blade: string?, -- lame utilisée
	Animal: Animals.Animal,
	Model: Model, -- l'animal touché, créé par l'appelant (qui le détruira)
	Spot: Vector3, -- ses pieds
	Height: number,
	Toward: Vector3, -- de l'animal vers la caméra, à l'horizontale
	Attacker: Attacker.Attacker,
	Character: Model,
	Finish: Vector3?, -- où l'attaquant va après le coup final (mode Sniper : à côté de l'animal)
	Fov: number?, -- champ pendant l'attaque (défaut : celui de la caméra à l'appel)
	OnAttack: (() -> ())?, -- la caméra quitte sa place pour l'attaque (Sniper : le corps réapparaît)
	OnEgg: ((shown: boolean) -> ())?, -- de la mort de l'animal à sa sortie de l'œuf (Sniper : le joueur disparaît)
	OnLight: ((seconds: number?) -> ())?, -- l'ambiance sombre de la visée s'en va (avec l'attaque, ou l'explosion d'un lancer)
}

export type ChestParams = {
	Chest: Model, -- modèle articulé, à sa place (l'appelant le détruira, ou le gardera)
	Falls: boolean, -- il tombe du ciel ; sinon il est déjà là
	Bursts: boolean?, -- un cadeau : il éclate au lieu de s'ouvrir
	Toward: Vector3, -- du coffre vers la caméra, à l'horizontale
	Gift: any, -- ce que le serveur a donné (QuestService.Gift)
	OnOpen: (() -> ())?, -- le couvercle s'ouvre
	Lifts: boolean?, -- une fois ouvert, la caméra est à l'appelant
	EggLook: string?, -- œuf montré (Assets/Eggs) ; défaut : celui de l'espèce
}

export type EggParams = {
	Egg: any, -- ce que le serveur a donné (EggService.EggGift)
	Look: string?, -- œuf montré (Assets/Eggs) ; défaut : celui de l'espèce
	Spot: Vector3, -- le sol où il se pose
	Toward: Vector3, -- de l'œuf vers la caméra, à l'horizontale
}

local FINISH_SECONDS = 0.3
local ON_ATTACK_DELAY = 0.12
local SLASH_SOUNDS = { "slash_1", "slash_2", "slash_3" }
-- « CLIQUE POUR CONTINUER » : clic, toucher, ou ces touches
local CONTINUE_KEYS = {
	[Enum.KeyCode.ButtonA] = true,
	[Enum.KeyCode.Return] = true,
	[Enum.KeyCode.Space] = true,
}

local CinematicController = {}

CinematicController.Killed = Signal.new() -- l'attaque est finie (ou passée) : l'animal est mort, place à l'œuf

CinematicController.Attacker = Attacker

local hud: CinematicHud.Hud
local catch: CatchHud.Hud

local function smooth(a: number): number
	local x = math.clamp(a, 0, 1)
	return x * x * (3 - 2 * x)
end

-- « CLIQUE POUR CONTINUER », puis on attend le clic. Sans clic, la séquence continue toute seule (doc 07 §C2).
-- `outcome` : nil pour un coffre sans œuf, qui n'a rien à animer. `stay` : la fiche s'en va seule après ce temps, sans
-- rien demander (un clic l'abrège quand même).
local function waitContinue(outcome: Outcome.Outcome?, stay: number?)
	local shownAt = if outcome then outcome.RevealedAt else nil
	local deadline = (shownAt or os.clock()) + (stay or Cinematic.Reveal.AutoSeconds)
	local pressed = false
	local connection = UserInputService.InputBegan:Connect(function(input: InputObject)
		if UserInputService:GetFocusedTextBox() then
			return
		end
		local kind = input.UserInputType
		if
			kind == Enum.UserInputType.MouseButton1
			or kind == Enum.UserInputType.Touch
			or CONTINUE_KEYS[input.KeyCode]
		then
			pressed = true
		end
	end)
	catch:Continue(stay == nil)
	while not pressed and os.clock() < deadline do
		RunService.RenderStepped:Wait()
		if outcome then
			outcome:Animate()
		end
	end
	connection:Disconnect()
	catch:Continue(false)
	if pressed then
		UIKit.playSound("ui_click")
	end
end

-- Va tout de suite à la révélation (PASSER, ou remise ratée côté serveur)
local function jumpToReveal(outcome: Outcome.Outcome)
	outcome:Reveal()
	local shownAt = (outcome.RevealedAt or os.clock()) + Cinematic.Reveal.ContinueAt
	while os.clock() < shownAt do
		RunService.RenderStepped:Wait()
		outcome:Animate()
	end
end

-- Montre les dés tout de suite, sans attendre (mode Lancer : pendant l'élan). Le total reste
-- en haut de l'écran jusqu'à ce que la poignée soit détruite (par Play, ou par l'appelant).
function CinematicController:ShowDice(dice: any): ReelShow.Handle?
	local handle = ReelShow.new(hud.Gui, dice, true)
	if handle then
		hud.Gui.Enabled = true
		task.spawn(function()
			Sequencer.play(handle.Steps, function()
				return handle.Dead
			end)
		end)
	end
	return handle
end

-- PASSER avant l'attaque : pendant le tout premier lancer (nil : cache le bouton)
function CinematicController:OfferSkip(onSkip: (() -> ())?)
	hud:Skip(onSkip)
end

-- Joue les dés (s'ils sont donnés), l'attaque du palier, le coup final, puis la suite commune
-- jusqu'à la révélation ; ne rend la main qu'après le clic sur « CLIQUE POUR CONTINUER » (ou
-- quelques secondes sans clic). PASSER saute à la révélation. Renvoie une fonction de
-- rangement, à appeler une fois la caméra revenue au joueur (ou sous le fondu au noir).
function CinematicController:Play(p: Params): () -> ()
	local camera = Workspace.CurrentCamera :: Camera
	local result = p.Result
	local attack, finisher = Cinematic.Attack, Cinematic.Finisher
	if type(result) ~= "table" then
		result = nil
	end
	local toward = Vector3.new(p.Toward.X, 0, p.Toward.Z).Unit
	local right = -toward:Cross(Vector3.yAxis) -- droite de l'écran, vue de la caméra
	local spot = p.Spot
	local baseFov = p.Fov or camera.FieldOfView
	local halfLane = World.Lane.Width / 2 - attack.Camera.WallMargin

	local diceHandle = p.DiceHandle
	local outcome = Outcome.new({
		Camera = camera,
		Hud = hud,
		Catch = catch,
		Animal = p.Animal,
		Result = result,
		Model = p.Model,
		Gui = hud.Gui,
		Spot = spot,
		Height = p.Height,
		Toward = toward,
		Right = right,
		Fov = baseFov,
		First = p.First,
		OnEgg = function(shown: boolean)
			if shown then
				CinematicController.Killed:Fire()
			end
			if p.OnEgg then
				p.OnEgg(shown)
			end
		end,
	})
	local stay = if p.First then Cinematic.First.StaySeconds else nil
	local skipped = false
	local attackStarted = false
	local lit = false
	local shattered = false
	local scene: ThrowScene.Scene? = nil

	local function light(seconds: number?)
		if not lit then
			lit = true
			if p.OnLight then
				p.OnLight(seconds)
			end
		end
	end
	local function beginAttack()
		if not attackStarted then
			attackStarted = true
			if p.OnAttack then
				p.OnAttack()
			end
		end
	end
	local function cleanup()
		if scene then
			scene:Destroy()
			scene = nil
		end
		if diceHandle then
			diceHandle:Destroy()
			diceHandle = nil
		end
		outcome:Destroy()
		catch:Clear()
		hud:Skip(nil)
		hud:Clear()
		hud:Bars(false)
		CameraShake.clear()
	end

	-- Caméra autour d'un animal de cette hauteur : de côté, au-dessus, en arrière ; jamais dans la falaise
	local function eyeFor(cfg: { Side: number, Height: number, Back: number }, height: number, angle: number): Vector3
		local scale = Cinematic.scaleFor(height)
		local offset = right * cfg.Side * scale + toward * cfg.Back * scale + Vector3.yAxis * (cfg.Height * scale)
		local eye = spot + Vector3.new(0, height / 2, 0) + CFrame.Angles(0, angle, 0) * offset
		return Stage.offHub(Vector3.new(math.clamp(eye.X, -halfLane, halfLane), eye.Y, eye.Z))
	end

	local ok, problem = pcall(function()
		-- Sans résultat du serveur (remise ratée), ou si le joueur a déjà passé, on présente seulement l'animal touché
		if not result or p.Skipped then
			beginAttack()
			light(if p.Skipped then 0 else nil)
			p.Attacker:Rest()
			if p.Skipped then
				SoundController:Hush()
				CinematicController.Killed:Fire()
				if p.Attacker.Held then
					p.Attacker.Held:Sheathe()
				end
			end
			hud:Bars(true)
			jumpToReveal(outcome)
			waitContinue(outcome, stay)
			return
		end

		local tierIndex = math.clamp(math.floor(tonumber(result.attackTier) or 1), 1, #Cinematic.Tiers)
		local tier = Cinematic.Tiers[tierIndex]
		local blade = Blades.ById[tostring(p.Blade)] or Blades.ById[Blades.StartBlade]
		local bladeColors = Provisional.Blade.Colors
		local bladeColor = Color3.fromHex(bladeColors[1])
		local height = p.Height
		local scale = Cinematic.scaleFor(height)
		local center = spot + Vector3.new(0, height / 2, 0)
		local animalRoot = p.Model.PrimaryPart
		local animalBase = if animalRoot then animalRoot.CFrame else CFrame.new(spot)

		local steps: { Sequencer.Step } = {}
		local diceSeconds = 0
		if p.Dice and not diceHandle then
			diceHandle = ReelShow.new(hud.Gui, p.Dice)
			if diceHandle then
				Sequencer.append(steps, diceHandle.Steps)
				diceSeconds = diceHandle.Seconds
			end
		end

		table.insert(steps, {
			t = 0,
			run = function()
				hud:Bars(true)
			end,
		})
		table.insert(steps, {
			t = if DataController:InTutorial() and not p.First then Cinematic.Skip.TutorialAfter else 0,
			run = function()
				hud:Skip(function()
					skipped = true
				end)
			end,
		})

		-- Le lancer en plusieurs plans, si la lame a le sien
		local held = p.Attacker.Held
		if held then
			local params: ThrowScene.Params = {
				Camera = camera,
				Gui = hud.Gui,
				Character = p.Character,
				Held = held,
				BladeId = blade.Id,
				Dice = p.Dice or p.Luck,
				-- Une grosse prise a la version longue, même dans les premiers biomes
				Tier = if result.oneIn >= Throws.LongOneIn then math.max(tierIndex, Throws.LongTier) else tierIndex,
				From = p.Attacker.From,
				Model = p.Model,
				Spot = spot,
				Height = height,
				Ahead = -toward,
				GroundOffset = if p.Finish then p.Finish.Y - spot.Y else 3,
				OnBlast = function()
					shattered = true
				end,
			}
			-- Mutation Diamant, ou dernier palier (les plus grandes lames) : leur propre scène, la même pour toutes les lames
			scene = (if result.mutation == Diamond.Id then DiamondScene.new(params, p.Animal.Id) else nil)
				or (if tierIndex >= Apex.Tier then ApexScene.new(params) else nil)
				or ThrowScene.new(params)
		end
		local playing = scene
		local outcomeAt: number -- quand commence la suite commune
		if playing then
			hud.Gui.Enabled = true
			Sequencer.append(steps, {
				{
					t = 0,
					run = function()
						if diceHandle then
							diceHandle:Destroy()
							diceHandle = nil
						end
						beginAttack()
					end,
				},
			}, diceSeconds)
			Sequencer.append(steps, playing.Steps, diceSeconds)
			table.insert(steps, {
				t = diceSeconds + playing.Seconds,
				run = function()
					-- Coupe franche sur l'œuf, qui jaillit des dernières flammes
					playing:Destroy()
					light(0)
					hud:Flash()
					p.Attacker:Rest()
					if held then
						held:Sheathe() -- il range sa lame : rien ne traverse l'œuf
					end
					camera.CFrame = CFrame.lookAt(eyeFor(attack.Camera, height, 0), center)
					camera.FieldOfView = baseFov
				end,
			})
			outcomeAt = diceSeconds + playing.Seconds - outcome.StartsAt + 0.02
		else
			-- Coups du palier, puis coup final avec son arrêt sur image
			local hits: { Path.Hit } = table.clone(tier.Hits) :: any
			local finisherStart = tier.Seconds + (tier.Silence or 0)
			local contact = finisherStart + finisher.Lead
			table.insert(hits, {
				At = contact,
				Angle = finisher.Angle,
				Pitch = finisher.Pitch,
				Hold = finisher.Freeze,
				Seconds = finisher.Lead * 2,
			})
			local shatterAt = contact + finisher.Freeze + finisher.WhiteSeconds
			-- La caméra de l'attaque (et ses secousses) tient jusqu'au premier événement de la suite
			local attackEnd = shatterAt + outcome.StartsAt

			local path: Path.Path? = nil
			local camFrom = camera.CFrame
			local lastHitAt, lastHold, lastTravel = -math.huge, 0, Vector3.zAxis
			local lastFrame = 0
			local ghostTemplate: Model? = nil
			local slashCount = 0

			table.insert(steps, {
				t = diceSeconds,
				run = function()
					camFrom = camera.CFrame
					UIKit.tween(camera, attack.Camera.TweenSeconds, { FieldOfView = baseFov })
					path = Path.new(
						center,
						attack.Reach * scale,
						p.Attacker:Position(),
						hits,
						right,
						toward,
						attack.DashSeconds,
						p.Finish,
						FINISH_SECONDS
					)
					if tier.Ghosts then
						ghostTemplate = Stage.ghostTemplate(p.Character, bladeColor)
					end
				end,
				-- Chaque image de l'attaque : caméra (cadrage, tour, secousses), attaquant, animal
				duration = attackEnd,
				update = function(_alpha: number, elapsed: number)
					local dt = elapsed - lastFrame
					lastFrame = elapsed
					local turn = (tier.Orbit or 0) * math.pi * 2 * smooth(elapsed / tier.Seconds)
					local goal = CFrame.lookAt(eyeFor(attack.Camera, height, turn), center)
					local blend = smooth(elapsed / attack.Camera.TweenSeconds)
					camera.CFrame = camFrom:Lerp(goal, blend) * CameraShake.offset()

					if path and not shattered then
						local position, direction = path:At(elapsed)
						p.Attacker:Place(position, direction, dt)
					end
					if animalRoot and not shattered then
						-- Il recule et penche dans le sens du dernier coup, autour de ses pieds
						local push, lean = Stage.flinch(lastTravel, height, elapsed - lastHitAt, lastHold)
						local axis = -lastTravel:Cross(Vector3.yAxis)
						local tilt = if axis.Magnitude > 0.01
							then CFrame.fromAxisAngle(axis.Unit, lean)
							else CFrame.identity
						animalRoot.CFrame = CFrame.new(animalBase.Position + push) * tilt * animalBase.Rotation
					end
				end,
			})
			table.insert(steps, {
				t = diceSeconds + ON_ATTACK_DELAY,
				run = function()
					beginAttack()
					light()
				end,
			})

			for index, hit in hits do
				local isFinisher = index == #hits
				local seconds = hit.Seconds or attack.DashSeconds
				local heavy = (hit :: any).Heavy == true or isFinisher
				-- Départ du coup : geste de l'attaquant, image rémanente du joueur
				table.insert(steps, {
					t = diceSeconds + hit.At - seconds / 2,
					run = function()
						p.Attacker:Strike(index, seconds)
						if ghostTemplate and path then
							local from = path:StartOf(index)
							Stage.ghost(ghostTemplate, CFrame.lookAt(from, Vector3.new(center.X, from.Y, center.Z)))
						end
					end,
				})
				-- Contact : arc de slash, l'animal encaisse, secousse
				table.insert(steps, {
					t = diceSeconds + hit.At,
					run = function()
						local travel = if path then path:TravelOf(index) else -right
						lastHitAt, lastHold, lastTravel = hit.At, hit.Hold or 0, travel
						Stage.slashArc(
							center,
							travel,
							attack.ArcLength * scale * (if isFinisher then 1.5 else 1),
							bladeColor,
							heavy
						)
						Fx.burst(center, Color3.fromHex(Theme.Colors.WarmWhite), attack.SparkCount, 0.3 * scale)
						if isFinisher then
							-- Arrêt sur image : rien ne tremble, le champ se resserre
							hud:InkSlash(bladeColors[1])
							SoundController:Play("slash_finisher")
							UIKit.tween(camera, finisher.FovSeconds, { FieldOfView = baseFov - finisher.FovDrop })
							return
						end
						if heavy then
							SoundController:Play("slash_heavy")
							CameraShake.shake(attack.Shake.Heavy, attack.Shake.Seconds, attack.Shake.Frequency)
						else
							slashCount += 1
							SoundController:Play(SLASH_SOUNDS[(slashCount - 1) % #SLASH_SOUNDS + 1])
							CameraShake.shake(attack.Shake.Hit, attack.Shake.Seconds, attack.Shake.Frequency)
						end
						local hold = hit.Hold or 0
						if hold > 0 then
							UIKit.tween(camera, 0.08, { FieldOfView = baseFov - attack.HoldFov })
							task.delay(hold, function()
								if not shattered and not skipped then
									UIKit.tween(camera, 0.15, { FieldOfView = baseFov })
								end
							end)
						end
					end,
				})
			end

			-- Étapes propres aux paliers 3 et 4
			local splitAt = tier.SplitAt
			if splitAt then
				table.insert(steps, {
					t = diceSeconds + splitAt,
					run = function()
						hud:Split(bladeColors[1])
						SoundController:Play("slash_heavy")
					end,
				})
			end
			if tier.Rays then
				table.insert(steps, {
					t = diceSeconds + (splitAt or 0) + attack.Split.DrawSeconds,
					run = function()
						hud:Rays(bladeColors[1])
					end,
				})
			end

			-- Coup final : l'animal devient blanc, puis éclate en voxels
			table.insert(steps, {
				t = diceSeconds + contact + finisher.Freeze,
				run = function()
					Stage.whiten(p.Model)
				end,
			})
			table.insert(steps, {
				t = diceSeconds + shatterAt,
				run = function()
					shattered = true
					hud:Flash() -- il part en l'air, puis retombe (Outcome)
					hud:Rays(nil)
					-- Le total de la chance laisse la place à la suite
					if diceHandle then
						diceHandle:Destroy()
						diceHandle = nil
					end
					SoundController:Play("voxel_shatter")
					CameraShake.shake(attack.Shake.Finisher, attack.Shake.Seconds * 1.6, attack.Shake.Frequency)
					UIKit.tween(camera, 0.25, { FieldOfView = baseFov })
					p.Attacker:Rest()
				end,
			})

			outcomeAt = diceSeconds + shatterAt
		end

		-- Mutation, œuf, crans de taille, éclosion, révélation (doc 07 §C2)
		Sequencer.append(steps, outcome.Steps, outcomeAt)

		local finished = Sequencer.play(steps, function()
			return skipped
		end)

		-- PASSER : on saute directement à la révélation
		if not finished then
			SoundController:Hush()
			CinematicController.Killed:Fire()
			hud:Clear()
			CameraShake.clear()
			if diceHandle then
				diceHandle:Destroy()
				diceHandle = nil
			end
			beginAttack()
			light(0)
			if playing then
				playing:Destroy()
				p.Attacker:Rest()
				if p.Attacker.Held then
					p.Attacker.Held:Sheathe()
				end
			end
			if not shattered then
				shattered = true
				p.Attacker:Rest()
			end
			jumpToReveal(outcome)
		end
		hud:Skip(nil)
		waitContinue(outcome, stay)
	end)

	-- Les textes s'en vont tout de suite ; l'animal reste jusqu'au rangement
	hud:Skip(nil)
	catch:Clear()
	CameraShake.clear()
	if not ok then
		cleanup()
		error(problem, 0)
	end
	if not p.Finish then
		outcome:Leave() -- en Sniper, c'est le fondu au noir qui cache le retour
	end
	return cleanup
end

-- Ouverture d'un coffre (doc 07 §E) : il tombe ou il est déjà là, on cogne trois fois, il s'ouvre, les lots jaillissent ;
-- s'il contient un œuf, l'œuf en saute et la suite est celle d'une capture (Outcome). Ne rend la main qu'après le clic.
-- Renvoie une fonction de rangement, comme Play ; l'appelant (ChestController) rend la caméra au joueur.
function CinematicController:Chest(p: ChestParams): () -> ()
	local camera = Workspace.CurrentCamera :: Camera
	local egg = p.Gift.egg
	local animal = if type(egg) == "table" then Animals.ById[tostring(egg.id)] else nil
	local scene = ChestScene.new({
		Camera = camera,
		Gui = hud.Gui,
		Chest = p.Chest,
		Falls = p.Falls,
		Bursts = p.Bursts == true,
		Toward = p.Toward,
		Gift = p.Gift,
		Egg = animal ~= nil,
		OnOpen = p.OnOpen,
		Lifts = p.Lifts,
	})
	local outcome: Outcome.Outcome? = nil
	if animal then
		outcome = Outcome.new({
			Camera = camera,
			Hud = hud,
			Catch = catch,
			Animal = animal,
			Result = ChestScene.result(egg),
			EggLook = p.EggLook,
			From = scene.Mouth,
			Gui = hud.Gui,
			Spot = scene.EggSpot,
			Height = ChestConfig.Egg.Height,
			Toward = p.Toward,
			Right = -p.Toward:Cross(Vector3.yAxis),
			Fov = ChestConfig.Camera.Fov,
		})
	end
	local function cleanup()
		scene:Destroy()
		if outcome then
			outcome:Destroy()
		end
		catch:Clear()
		hud:Skip(nil)
		hud:Clear()
		hud:Bars(false)
		CameraShake.clear()
	end

	local skipped = false
	local ok, problem = pcall(function()
		hud:Bars(true)
		hud:Skip(function()
			skipped = true
		end)
		local steps: { Sequencer.Step } = {}
		Sequencer.append(steps, scene.Steps)
		if outcome then
			Sequencer.append(steps, outcome.Steps, scene.Seconds)
		end
		local finished = Sequencer.play(steps, function()
			return skipped
		end)
		if not finished then
			SoundController:Hush()
			CameraShake.clear()
			scene:Finish()
			if outcome then
				jumpToReveal(outcome)
			end
		end
		hud:Skip(nil)
		waitContinue(outcome)
	end)
	hud:Skip(nil)
	catch:Clear()
	CameraShake.clear()
	if not ok then
		cleanup()
		error(problem, 0)
	end
	if outcome then
		outcome:Leave()
	end
	return cleanup
end

-- Éclosion d'un œuf de la boutique (doc 07 §E) : il tombe sur place, puis la suite est celle d'une capture (Outcome).
-- Ne rend la main qu'après le clic ; renvoie une fonction de rangement, comme Play.
function CinematicController:Egg(p: EggParams): () -> ()
	local cfg = ChestConfig.Shop
	local camera = Workspace.CurrentCamera :: Camera
	local outcome = Outcome.new({
		Camera = camera,
		Hud = hud,
		Catch = catch,
		Animal = Animals.ById[p.Egg.id],
		Result = ChestScene.result(p.Egg),
		EggLook = p.Look,
		From = p.Spot + Vector3.new(0, cfg.Drop, 0),
		Gui = hud.Gui,
		Spot = p.Spot,
		Height = cfg.Height,
		Toward = p.Toward,
		Right = -p.Toward:Cross(Vector3.yAxis),
		Fov = ChestConfig.Camera.Fov,
	})
	local function cleanup()
		outcome:Destroy()
		catch:Clear()
		hud:Skip(nil)
		hud:Clear()
		hud:Bars(false)
		CameraShake.clear()
	end

	local skipped = false
	local ok, problem = pcall(function()
		hud:Bars(true)
		hud:Skip(function()
			skipped = true
		end)
		local finished = Sequencer.play(outcome.Steps, function()
			return skipped
		end)
		if not finished then
			SoundController:Hush()
			jumpToReveal(outcome)
		end
		hud:Skip(nil)
		waitContinue(outcome)
	end)
	hud:Skip(nil)
	catch:Clear()
	CameraShake.clear()
	if not ok then
		cleanup()
		error(problem, 0)
	end
	outcome:Leave()
	return cleanup
end

function CinematicController:Init()
	hud = CinematicHud.new()
	catch = CatchHud.new(hud.Gui)
end

-- Bandes, « Passer » et éclairs, partagés avec les autres scènes (un seul jeu de bandes : le HUD les surveille)
function CinematicController:Hud(): CinematicHud.Hud
	return hud
end

function CinematicController:Start()
	ReelShow.preload()
end

return CinematicController
