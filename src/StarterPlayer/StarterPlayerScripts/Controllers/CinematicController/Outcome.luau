--!strict
-- Suite commune de la capture, après le coup final (doc 07 §C2) : l'animal retombe mort, part en fumée de gros
-- cubes et l'œuf en jaillit. Avant chaque cran l'œuf gonfle en tremblant, puis saute à la taille suivante (coup de
-- zoom, couleur de la taille, un éclat tombe) ; la dernière fois il gonfle pour rien. Trois craquements, un silence,
-- une image d'impact, il explose, l'animal bondit, et on le retrouve chez lui, dans la nature de son biome
-- (NatureScene), avec sa mutation puis sa fiche. Les moments viennent de Cinematic.outcome ; tout ce qui est montré
-- a été décidé par le serveur (`result`). Les étapes sont comptées depuis le coup final.
-- Œuf sorti d'un coffre (`From`, ChestScene) ou de la boutique : ni mort ni fumée, il saute, et aucune cote n'est affichée.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Animals = require(ReplicatedStorage.Config.Animals)
local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local Diamond = require(ReplicatedStorage.Config.Diamond)
local Impacts = require(ReplicatedStorage.Config.Impacts)
local Mystery = require(ReplicatedStorage.Config.Mystery)
local Provisional = require(ReplicatedStorage.Config.Provisional)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local SoundCues = require(ReplicatedStorage.Config.SoundCues)
local Theme = require(ReplicatedStorage.Config.Theme)
local Weather = require(ReplicatedStorage.Config.Weather)
local World = require(ReplicatedStorage.Config.World)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local ProvisionalAnimal = require(ReplicatedStorage.Shared.ProvisionalAnimal)
local Strings = require(ReplicatedStorage.Shared.Strings)
local SoundController = require(script.Parent.Parent.SoundController)
local Fx = require(script.Parent.Parent.ThrowController.Fx)
local CatchHud = require(script.Parent.CatchHud)
local CinematicHud = require(script.Parent.CinematicHud)
local Egg = require(script.Parent.Egg)
local NatureScene = require(script.Parent.NatureScene)
local Sequencer = require(script.Parent.Sequencer)
local Stage = require(script.Parent.Stage)
local Impact = require(script.Parent.ThrowScene.Impact)
local Glitch = require(script.Parent.Parent.Parent.UI.Glitch)
local MutationShine = require(script.Parent.Parent.Parent.UI.MutationShine)

export type Context = {
	Camera: Camera,
	Hud: CinematicHud.Hud,
	Catch: CatchHud.Hud,
	Animal: Animals.Animal,
	Result: any, -- `result` du serveur, ou nil si la remise a raté
	Model: Model?, -- l'animal touché : caché dès qu'il tombe (nil : œuf d'un coffre)
	From: Vector3?, -- œuf d'un coffre : d'où il saute
	EggLook: string?, -- œuf acheté (Assets/Eggs) ; défaut : celui de l'espèce
	Spot: Vector3, -- pieds de l'animal touché
	Height: number, -- sa hauteur (taille Normal)
	Toward: Vector3, -- de l'animal vers la caméra, à l'horizontale
	Right: Vector3, -- droite de l'écran
	Fov: number,
	First: boolean?, -- toute première capture : plus courte (Cinematic.First)
	Gui: ScreenGui,
	OnEgg: ((shown: boolean) -> ())?, -- l'animal meurt (vrai), puis on est dans la nature (faux)
}

export type Outcome = {
	Steps: { Sequencer.Step },
	StartsAt: number, -- premier événement, en secondes après le coup final
	RevealedAt: number?, -- os.clock() du début de la fiche
	Reveal: (self: Outcome) -> (), -- va tout de suite à la fiche (fin normale ou PASSER)
	Animate: (self: Outcome) -> (), -- à appeler à chaque image pendant l'attente du clic
	Leave: (self: Outcome) -> (), -- quitte la nature, sous un éclat blanc : la caméra est de nouveau dans le couloir
	Destroy: (self: Outcome) -> (),
}

type SizeStep = { id: string, oneIn: number }
type CameraFrame = { Side: number, Height: number, Back: number, Look: number }

local SHAKE_SOUNDS = 3
local TOP_JINGLE = "reveal_Celestial"
local SAME_COLOR = 0.01

local Outcome = {}

local function colors(hexes: { string }): { Color3 }
	local list = {}
	for index, hex in hexes do
		list[index] = Color3.fromHex(hex)
	end
	return list
end

function Outcome.new(ctx: Context): Outcome
	local mutCfg, eggCfg, revealCfg = Cinematic.Mutation, Cinematic.Egg, Cinematic.Reveal
	local deathCfg = Cinematic.Death
	local camera, hud, catch, animal = ctx.Camera, ctx.Hud, ctx.Catch, ctx.Animal
	local spot, toward, right = ctx.Spot, ctx.Toward, ctx.Right
	local scale = Cinematic.scaleFor(ctx.Height)
	local halfLane = World.Lane.Width / 2
	local decimal = Strings.get("Format.DecimalSep")
	local rainbow = colors(Provisional.Animal.RainbowTints)

	-- Ce que le serveur a décidé
	local mutation, size = "None", "Normal"
	local income: number? = nil
	local speciesOdds: number? = nil
	local mutationOdds: number? = nil
	local finalOdds: number? = nil
	local sizeSteps: { SizeStep } = {}
	local result = ctx.Result
	if type(result) == "table" then
		if Theme.Mutation[tostring(result.mutation)] then
			mutation = tostring(result.mutation)
		end
		if Theme.Size[tostring(result.size)] then
			size = tostring(result.size)
		end
		income = tonumber(result.income)
		finalOdds = tonumber(result.oneIn)
		if type(result.oneInSteps) == "table" then
			for _, step in result.oneInSteps do
				local odds = if type(step) == "table" then tonumber(step.oneIn) else nil
				if odds and step.kind == "Species" then
					speciesOdds = odds
				elseif odds and step.kind == "Mutation" then
					mutationOdds = odds
				elseif odds and step.kind == "Size" and Theme.Size[tostring(step.id)] then
					table.insert(sizeSteps, { id = tostring(step.id), oneIn = odds })
				end
				finalOdds = odds or finalOdds
			end
		end
	end
	-- Un œuf de coffre n'a pas les chances du couloir : montrer une cote serait mentir
	local from = ctx.From
	if from then
		speciesOdds, mutationOdds, finalOdds = nil, nil, nil
	end
	local eggLook = ctx.EggLook or animal.Egg or animal.Id
	AnimalRig.fetch(animal.Id, mutation, eggLook)
	local mutated = mutation ~= "None"
	local times = Cinematic.outcome(mutated, #sizeSteps, ctx.First)
	local crackCount = #sizeSteps + #times.LastAt
	local tintHexes = Theme.Mutation[mutation]
	local tint = colors(tintHexes)
	local rarityHex = Theme.Rarity[animal.Rarity]
	local rarityColor = Color3.fromHex(rarityHex)
	local warmWhite = Color3.fromHex(Theme.Colors.WarmWhite)

	-- La mutation reste une surprise jusqu'à la sortie de l'animal : la cote de l'œuf compte
	-- l'espèce et la taille, sans la mutation
	local function eggOdds(oneIn: number): number
		if mutationOdds and speciesOdds and mutationOdds > 0 then
			return oneIn * speciesOdds / mutationOdds
		end
		return oneIn
	end

	local outcome = { Steps = {}, StartsAt = 0 } :: Outcome
	local steps = outcome.Steps

	local egg: Egg.Egg? = nil
	local mystery = animal.Event == Mystery.Id -- son œuf et lui buguent
	local eggGlitch: Glitch.Glitch? = nil
	local caught: Model? = nil
	local nature: NatureScene.Scene? = nil
	local corpse: Model? = nil
	local impact: Impact.Impact? = nil
	local caughtHeight = ProvisionalAnimal.height(animal.Id, size, "Caught")
	local eggHeight = eggCfg.Height * scale
	local oddsAnchor: BasePart? = nil -- porte la cote au-dessus de l'œuf, hors du modèle (elle ne grossit pas)
	local oddsValue: NumberValue? = nil
	local oddsLabel: TextLabel? = nil
	local eggGrowth = 1
	local shakeAt, shakeAngle, shakeSeconds = -math.huge, 0, 1
	local tenseAt = -math.huge
	local hushed = false
	local revealed = false
	local inNature = false
	local living: RBXScriptConnection? = nil -- anime la scène de nature, jusqu'au bout de la séquence

	local function oddsText(oneIn: number): string
		return Strings.get("Capture.Odds", { n = NumberFormat.odds(oneIn, decimal) })
	end

	-- Les mouvements de caméra en cours s'arrêtent net (changement de scène)
	local moves: { Tween } = {}
	local function moveCamera(info: TweenInfo, goal: { [string]: any }): Tween
		local move = TweenService:Create(camera, info, goal)
		table.insert(moves, move)
		move:Play()
		return move
	end
	local function stopCamera()
		for _, move in moves do
			move:Cancel()
		end
		table.clear(moves)
	end

	-- Caméra autour d'un point au sol : de côté, au-dessus, en arrière ; jamais dans la falaise.
	-- `keepFov` : laisse le champ à un coup de zoom en cours
	local function look(
		frame: CameraFrame,
		feet: Vector3,
		height: number,
		angle: number,
		seconds: number,
		keepFov: boolean?
	)
		local focus = feet + Vector3.new(0, height * frame.Look, 0)
		-- La caméra recule un peu moins que l'œuf ne grandit : il prend de plus en plus de place
		local wide = scale * math.max(eggGrowth ^ eggCfg.CameraPower, eggGrowth / eggCfg.CameraRoom)
		local offset = right * frame.Side * wide + toward * frame.Back * wide + Vector3.yAxis * (frame.Height * wide)
		local eye = focus + CFrame.Angles(0, angle, 0) * offset
		local margin = Cinematic.Attack.Camera.WallMargin
		if not from then -- dans le hub, pas de falaise
			eye = Stage.offHub(Vector3.new(math.clamp(eye.X, -halfLane + margin, halfLane - margin), eye.Y, eye.Z))
		end
		local goal: { [string]: any } = { CFrame = CFrame.lookAt(eye, focus) }
		if not keepFov then
			goal.FieldOfView = ctx.Fov
		end
		if seconds <= 0 then
			stopCamera()
			camera.CFrame = goal.CFrame
			camera.FieldOfView = ctx.Fov
			return
		end
		moveCamera(TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), goal)
	end

	-- Coup de zoom : le champ se resserre d'un coup, puis revient
	local function punch()
		local cfg = eggCfg.Punch
		local zoom = moveCamera(
			TweenInfo.new(cfg.InSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ FieldOfView = ctx.Fov * cfg.Fov }
		)
		zoom.Completed:Once(function(state: Enum.PlaybackState)
			if state == Enum.PlaybackState.Completed then
				moveCamera(
					TweenInfo.new(cfg.OutSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ FieldOfView = ctx.Fov }
				)
			end
		end)
	end

	local function confetti(at: Vector3, palette: { Color3 }, count: number, cube: number)
		local each = math.max(math.ceil(count / #palette), 1)
		for _, color in palette do
			Fx.burst(at, color, each, cube)
		end
	end

	-- Arc-en-ciel animé : les teintes glissent d'un bloc au suivant
	local rainbowParts: { [Model]: { BasePart } } = {}
	local function watchRainbow(model: Model)
		if mutation ~= "Rainbow" then
			return
		end
		local parts = {}
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") and part.Transparency < 1 then
				for _, tone in rainbow do
					local c = part.Color
					if
						math.abs(c.R - tone.R) < SAME_COLOR
						and math.abs(c.G - tone.G) < SAME_COLOR
						and math.abs(c.B - tone.B) < SAME_COLOR
					then
						table.insert(parts, part)
						break
					end
				end
			end
		end
		rainbowParts[model] = parts
	end
	local function animateRainbow()
		local shift = math.floor(os.clock() / mutCfg.RainbowSeconds)
		for model, parts in rainbowParts do
			if model.Parent then
				for index, part in parts do
					part.Color = rainbow[(index + shift) % #rainbow + 1]
				end
			end
		end
	end

	local function clearEgg()
		if oddsAnchor then
			oddsAnchor:Destroy()
			oddsAnchor = nil
		end
		oddsValue = nil
		oddsLabel = nil
		if egg then
			egg:Destroy()
			egg = nil
		end
	end

	-- La cote au-dessus de l'œuf défile jusqu'à sa nouvelle valeur
	local function countOdds(to: number)
		local value = oddsValue
		if not value then
			return
		end
		TweenService:Create(value, TweenInfo.new(eggCfg.CountSeconds, Enum.EasingStyle.Quad), { Value = to }):Play()
	end

	-- Prépare la fin, hors de l'écran : le décor et l'animal, blanc, avec sa mutation et sa taille
	local function prepare()
		if nature then
			return
		end
		-- Un animal d'événement n'a pas de biome à lui : Config/Weather dit quel décor lui va
		-- et un animal mystère se retrouve n'importe où
		local event = if animal.Event then Weather.ById[animal.Event] else nil
		local home = if event
			then event.Nature
			elseif mystery then Mystery.Natures[math.random(1, #Mystery.Natures)]
			else animal.Home or animal.Zone
		local scene = NatureScene.new(camera, home, spot, caughtHeight, animal.Long * caughtHeight)
		nature = scene
		local model = ProvisionalAnimal.build(
			"CaughtAnimal",
			animal.Id,
			mutation,
			size,
			CFrame.new(scene:Where() - Vector3.new(0, caughtHeight / 2, 0)),
			"Caught"
		)
		MutationShine.attach(model, mutation, caughtHeight)
		local white = Instance.new("Highlight")
		white.Name = "HatchWhite"
		white.FillColor = warmWhite
		white.FillTransparency = 0
		white.OutlineTransparency = 1
		white.DepthMode = Enum.HighlightDepthMode.Occluded
		white.Adornee = model
		white.Parent = model
		caught = model
		model.Parent = Workspace
	end

	------------------------------------------------------------------------------------------------
	-- Mort de l'animal : il retombe en tournant, rebondit, reste couché sur le flanc, puis part en fumée

	-- Pose du corps à l'instant `t` : face à la caméra, il bascule sur le côté autour de son milieu
	local lying = CFrame.lookAlong(Vector3.zero, toward).Rotation * CFrame.Angles(0, math.rad(-28), 0)
	local corpseHalf, corpseThick = ctx.Height / 2, ctx.Height / 4
	local function fall(t: number)
		local body = corpse
		if not body then
			return
		end
		local u = math.clamp(t / deathCfg.FallSeconds, 0, 1)
		local hop = math.clamp((t - deathCfg.FallSeconds) / deathCfg.Bounce.Seconds, 0, 1)
		local up = (1 - u * u) * deathCfg.Height + 4 * hop * (1 - hop) * deathCfg.Bounce.Height
		local roll = (deathCfg.Turns * 2 * math.pi + math.pi / 2) * u
		local middle = spot + Vector3.new(0, corpseThick + up * ctx.Height, 0)
		body:PivotTo((lying * CFrame.Angles(0, 0, roll) + middle) * CFrame.new(0, -corpseHalf, 0))
	end

	if not from then
		table.insert(steps, {
			t = 0,
			run = function()
				if ctx.Model then
					Stage.hide(ctx.Model)
				end
				if ctx.OnEgg then
					ctx.OnEgg(true)
				end
				-- Le diamant, on l'a vu le devenir (DiamondScene) ; les autres mutations restent une surprise
				local shown = if mutation == Diamond.Id then mutation else nil
				local body = ProvisionalAnimal.build("DeadAnimal", animal.Id, shown, nil, CFrame.new(spot))
				local box = body:GetExtentsSize()
				corpseHalf, corpseThick = box.Y / 2, box.X / 2
				corpse = body
				fall(0)
				body.Parent = Workspace
				look(deathCfg.Camera, spot, ctx.Height, 0, 0)
				SoundController:Play("animal_fall", nil, nil, deathCfg.FallSeconds)
			end,
			duration = times.PoofAt,
			update = function(_alpha: number, elapsed: number)
				fall(elapsed)
			end,
		})
		table.insert(steps, {
			t = times.LandAt,
			run = function()
				Fx.burst(spot, Color3.fromHex(deathCfg.DustColor), deathCfg.DustCount, 0.28 * scale)
				SoundController:Play("animal_land")
			end,
		})
		table.insert(steps, {
			t = times.PoofAt,
			run = function()
				if corpse then
					Stage.smoke(corpse)
					corpse:Destroy()
					corpse = nil
				end
				SoundController:Play("animal_poof")
			end,
		})
	end

	------------------------------------------------------------------------------------------------
	-- Œuf : il jaillit de la fumée, monte en grossissant et en tournant, retombe à la place de l'animal

	table.insert(steps, {
		t = times.EggAt,
		run = function()
			local new = Egg.new(eggLook, animal.Rarity, eggHeight, CFrame.lookAt(spot, spot + toward))
			egg = new

			if speciesOdds then
				local tag = eggCfg.OddsTag
				local anchor = Instance.new("Part")
				anchor.Name = "OddsAnchor"
				anchor.Size = Vector3.one * 0.2
				anchor.Transparency = 1
				anchor.Anchored = true
				anchor.CanCollide = false
				anchor.CanQuery = false
				anchor.CanTouch = false
				anchor.CFrame = CFrame.new(spot)
				anchor.Parent = Workspace
				oddsAnchor = anchor
				local gui = Instance.new("BillboardGui")
				gui.Name = "OddsTag"
				gui.Adornee = anchor
				gui.Size = UDim2.fromScale(tag.Width * scale, tag.Height * scale)
				gui.LightInfluence = 0
				gui.AlwaysOnTop = true
				gui.Parent = anchor
				local label = Instance.new("TextLabel")
				label.Name = "Odds"
				label.BackgroundTransparency = 1
				label.Size = UDim2.fromScale(1, 1)
				label.FontFace = Theme.Fonts.Capture
				label.TextScaled = true
				label.TextColor3 = warmWhite
				label.Text = oddsText(speciesOdds)
				local stroke = Instance.new("UIStroke")
				stroke.Thickness = 3
				stroke.Color = Color3.fromHex(Theme.Colors.Ink)
				stroke.Parent = label
				label.Parent = gui
				local value = Instance.new("NumberValue")
				value.Value = speciesOdds
				value.Changed:Connect(function(current: number)
					label.Text = oddsText(math.floor(current + 0.5))
				end)
				value.Parent = gui
				oddsValue = value
				oddsLabel = label
			end
			-- Les rayons d'abord : Model:ScaleTo les fait grandir avec l'œuf
			Stage.rays(new.Root, eggHeight / 2, eggCfg.Rays.Size * eggHeight, warmWhite, eggCfg.Rays, eggCfg.PopSeconds)

			new.Model.Parent = Workspace
			Fx.pop(new.Model, eggCfg.PopSeconds * 0.6, true)
			if mystery then
				new:Glow(Color3.fromHex(Mystery.Glitch.Egg.Light))
				eggGlitch = Glitch.attach(new.Model, true)
			end
			catch:SizeLabel(Strings.upper(Strings.get("Size.Normal")), Theme.Size.Normal)
			SoundController:Play("egg_pop")
			local manga = Impact.new(camera, ctx.Gui, "", function()
				return Impacts.hatch(if mutated then tintHexes else Theme.RarityDuo[animal.Rarity] or { rarityHex })
			end)
			impact = manga
			look(eggCfg.Camera, spot, eggHeight, 0, eggCfg.Camera.TweenSeconds)
		end,
	})
	table.insert(steps, {
		t = times.EggAt + eggCfg.PopSeconds,
		run = function()
			-- Posé : un peu de poussière
			Fx.burst(spot, warmWhite, eggCfg.SparkCount, 0.2 * scale)
			if eggGlitch then
				eggGlitch:Burst(Mystery.Glitch.Egg.Pop)
				SoundController:Play("mystery_glitch")
			end
			-- Le décor de la fin se construit ici, loin au-dessus, pendant que l'œuf tient l'écran
			prepare()
		end,
	})

	------------------------------------------------------------------------------------------------
	-- Suspense : il gonfle en tremblant, puis prend un cran de taille, ou retombe pour rien

	for index, at in times.TenseAt do
		table.insert(steps, {
			t = at,
			run = function()
				tenseAt = at
				if egg then
					egg:Tense()
				end
				SoundController:Play("egg_tense", nil, 1 + (index - 1) * eggCfg.RankPitch, eggCfg.Tense.Seconds)
			end,
		})
	end

	local function middle(): Vector3
		return spot + Vector3.new(0, eggHeight * eggGrowth / 2, 0)
	end
	-- Un craquement : l'œuf tremble, un ou plusieurs morceaux de coquille tombent
	local function crack(at: number, index: number, angle: number, seconds: number)
		tenseAt = -math.huge
		shakeAt, shakeAngle, shakeSeconds = at, math.rad(angle), seconds
		if eggGlitch then
			eggGlitch:Calm() -- les éclats qui tombent doivent se voir
		end
		if egg then
			egg:Crack(Cinematic.crackLevel(index, crackCount), Cinematic.shards(index, #sizeSteps))
			if index == 1 and eggCfg.GoldBand[animal.Rarity] then
				egg:GoldBand()
			end
			local cube = eggCfg.Shards.CubeSize * scale * eggGrowth
			Fx.burst(middle(), egg.Color, eggCfg.Shards.Cubes, cube)
			Fx.burst(middle(), warmWhite, eggCfg.Shards.Cubes, cube)
		end
		if eggGlitch then
			eggGlitch:Burst(Mystery.Glitch.Egg.Crack)
			SoundController:Play("mystery_glitch", nil, 1 + (index - 1) * eggCfg.RankPitch)
		end
	end

	for index, at in times.CrackAt do
		local step = sizeSteps[index]
		table.insert(steps, {
			t = at,
			run = function()
				local angles = eggCfg.ShakeAngles
				local hex = Theme.Size[step.id]
				local name = Strings.upper(Strings.get(`Size.{step.id}`))
				local side = if index % 2 == 1 then 1 else -1
				crack(at, index, angles[math.min(index, #angles)], eggCfg.ShakeSeconds)
				catch:SizePop(Strings.get("Capture.Shout", { text = name }), hex, side)
				catch:SizeLabel(name, hex)
				-- La cote et l'écran prennent la couleur de la taille
				countOdds(eggOdds(step.oneIn))
				if oddsLabel then
					TweenService:Create(
						oddsLabel,
						TweenInfo.new(eggCfg.CountSeconds, Enum.EasingStyle.Quad),
						{ TextColor3 = Color3.fromHex(hex) }
					):Play()
				end
				catch:Flash(hex, eggCfg.SizeTint.Seconds, eggCfg.SizeTint.Transparency)
				-- L'œuf prend la vraie taille de l'animal
				eggGrowth = Rolls.SizeById[step.id].Scale
				if egg then
					egg:Grow(eggGrowth)
				end
				Fx.burst(middle(), Color3.fromHex(hex), eggCfg.SparkCount, 0.25 * scale * eggGrowth)
				SoundController:Play(`egg_shake_{math.min(index, SHAKE_SOUNDS)}`)
				SoundController:Play("rank_up", nil, 1 + (index - 1) * eggCfg.RankPitch)
				-- Coup de zoom, et la caméra change de côté à chaque cran
				look(
					eggCfg.Camera,
					spot,
					eggHeight * eggGrowth,
					math.rad(if side > 0 then eggCfg.Camera.Swing else -eggCfg.Camera.SwingBack),
					eggCfg.Camera.StepSeconds,
					true
				)
				punch()
			end,
		})
	end
	local falseAt = times.FalseAt
	if falseAt then
		table.insert(steps, {
			t = falseAt,
			run = function()
				tenseAt = -math.huge
				if egg then
					egg:Relax()
				end
				SoundController:Play("egg_relax")
			end,
		})
	end

	------------------------------------------------------------------------------------------------
	-- Éclosion : trois craquements de plus en plus rapprochés, silence, image d'impact, explosion

	for rank, at in times.LastAt do
		table.insert(steps, {
			t = at,
			run = function()
				crack(at, #sizeSteps + rank, eggCfg.LastShakeAngles[rank], eggCfg.LastShakeSeconds)
				if rank == 1 then
					-- L'œuf revient au milieu de l'image
					look(eggCfg.Camera, spot, eggHeight * eggGrowth, 0, times.LastAt[2] - at, true)
				end
				if rank == #times.LastAt and egg then
					-- La lumière trahit la mutation, juste avant la fin
					if mutated then
						egg:Glow(tint[math.min(2, #tint)])
					end
					egg:HatchCrack()
					if impact then
						impact:Ready("Blast", { { Model = egg.Model } }, middle())
					end
				end
				moveCamera(
					TweenInfo.new(eggCfg.Punch.InSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ FieldOfView = ctx.Fov * eggCfg.LastFov[rank] }
				)
				SoundController:Play(`egg_shake_{math.min(rank, SHAKE_SOUNDS)}`, nil, 1 + rank * eggCfg.RankPitch)
			end,
		})
	end
	table.insert(steps, {
		t = times.HushAt,
		run = function()
			hushed = true
			if eggGlitch then
				eggGlitch:Destroy() -- silence : il redevient net avant d'exploser
				eggGlitch = nil
			end
			if egg then
				egg:Hold()
			end
			SoundController:Hush(eggCfg.HushSeconds / 2)
		end,
	})
	table.insert(steps, {
		t = times.ImpactAt,
		run = function()
			catch:SizeLabel(nil)
			if oddsAnchor then
				oddsAnchor:Destroy()
				oddsAnchor = nil
			end
			if impact and egg then
				impact:Play("Blast", { { Model = egg.Model } }, middle())
			end
			SoundController:Play("hatch_impact")
		end,
	})
	table.insert(steps, {
		t = times.HatchAt,
		run = function()
			if impact then
				impact:Cut()
			end
			stopCamera()
			camera.FieldOfView = ctx.Fov
			catch:Flash(Theme.Colors.WarmWhite, eggCfg.BurstSeconds, eggCfg.BurstFlash)
			SoundController:Play("hatch_blast")
			if egg then
				Stage.shatter(egg.Model)
			end
			local palette = if mutated then tint else { rarityColor, warmWhite }
			confetti(middle(), palette, mutCfg.SparkCount, 0.3 * scale)
			-- L'animal bondit hors de la coquille, tout blanc, vers la caméra
			prepare()
		end,
		duration = eggCfg.BurstSeconds,
		update = function(alpha: number)
			local model = caught
			if not model or inNature then
				return
			end
			local grown = eggCfg.Leap.From + (1 - eggCfg.Leap.From) * alpha
			local goal = camera.CFrame.Position:Lerp(middle(), 1 - eggCfg.Leap.Toward * alpha)
			model:ScaleTo(grown)
			model:PivotTo(
				CFrame.lookAlong(goal - Vector3.new(0, caughtHeight * grown / 2, 0), toward)
					* CFrame.Angles(math.rad(eggCfg.Leap.Pitch) * (1 - alpha), 0, 0)
			)
		end,
	})

	-- À chaque image : l'œuf jaillit de la fumée, se balance, tremble ; arc-en-ciel
	local first = times.EggAt
	table.insert(steps, {
		t = first,
		duration = times.HatchAt - first,
		update = function(_alpha: number, elapsed: number)
			local now = first + elapsed
			local current = egg
			if impact then
				impact:Step()
			end
			if current and not revealed then
				local s = math.clamp((now - times.EggAt) / eggCfg.PopSeconds, 0, 1)
				local bounce = eggCfg.Bounce
				local jump = eggCfg.JumpHeight * scale
				local lift, turn = 0, 0
				if s < bounce.At then
					-- Part du milieu de la fumée, monte et retombe en faisant ses tours
					local u = s / bounce.At
					lift = (if from then 0 else eggCfg.RiseFrom * ctx.Height * (1 - u)) + 4 * u * (1 - u) * jump
					turn = eggCfg.Spins * 2 * math.pi * (1 - (1 - u) ^ 2)
				else
					local u = (s - bounce.At) / (1 - bounce.At)
					lift = 4 * u * (1 - u) * bounce.Height * jump
				end
				local ground = if from then from:Lerp(spot, math.min(s / bounce.At, 1)) else spot
				local feet = ground + Vector3.new(0, lift, 0)
				current:Place(feet, turn)
				if oddsAnchor then
					local tag = eggCfg.OddsTag
					local above = eggHeight * current.Model:GetScale() + (tag.Height / 2 + tag.Gap) * scale
					oddsAnchor.CFrame = CFrame.new(feet + Vector3.new(0, above, 0))
				end

				-- Posé, il se balance doucement ; les tremblements s'ajoutent au balancement
				local landed = now - (times.EggAt + eggCfg.PopSeconds)
				local tilt = 0
				if landed > 0 then
					local wobble = eggCfg.Wobble
					tilt = math.rad(wobble.Angle) * math.sin(landed * wobble.Frequency * 2 * math.pi)
				end
				local since = now - shakeAt
				if since >= 0 and since < shakeSeconds then
					local fadeOut = 1 - since / shakeSeconds
					tilt += shakeAngle * fadeOut * math.sin(since * eggCfg.ShakeFrequency * 2 * math.pi)
				end
				-- Il gonfle : un frémissement rapide, de plus en plus fort
				local tense = eggCfg.Tense
				local waiting = (now - tenseAt) / tense.Seconds
				if waiting >= 0 and waiting <= 1.2 then
					tilt += math.rad(tense.ShakeAngle) * waiting * math.sin(now * tense.Frequency * 2 * math.pi)
				end
				current:Tilt(if hushed then 0 else tilt)
			end
			animateRainbow()
		end,
	})

	------------------------------------------------------------------------------------------------
	-- L'animal chez lui : coupe sous le blanc, il arrive en marchant dans la nature de son biome

	local function showAnimal()
		if inNature then
			return
		end
		inNature = true
		clearEgg()
		if impact then
			impact:Destroy()
			impact = nil
		end
		if corpse then
			corpse:Destroy()
			corpse = nil
		end
		if ctx.Model then
			Stage.hide(ctx.Model)
		end
		prepare()
		if ctx.OnEgg then
			ctx.OnEgg(false)
		end
		local model, scene = caught, nature
		if not model or not scene then
			return
		end
		catch:Flash(Theme.Colors.WarmWhite, eggCfg.WhiteSeconds, 0)
		stopCamera()
		camera.FieldOfView = ctx.Fov
		scene:Start(model, animal.Id, caughtHeight)
		if mystery then
			Glitch.attach(model, true):Burst(Mystery.Glitch.Hatch)
			SoundController:Play("mystery_glitch")
		end
		watchRainbow(model)
		-- Il sort de la lumière tout blanc, puis prend ses couleurs
		local white = model:FindFirstChild("HatchWhite")
		if white then
			local fade = TweenService:Create(
				white,
				TweenInfo.new(revealCfg.WhiteSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ FillTransparency = 1 }
			)
			fade.Completed:Once(function()
				white:Destroy()
			end)
			fade:Play()
		end
		living = RunService.RenderStepped:Connect(function(dt: number)
			scene:Step(dt)
		end)
		SoundController:Play("nature_in")
	end
	table.insert(steps, { t = times.AnimalAt, run = showAnimal })

	-- Mutation : il est déjà teinté ; son nom en grand avec la cote finale
	local mutationAt = times.MutationAt
	if mutationAt then
		table.insert(steps, {
			t = mutationAt,
			run = function()
				if nature then
					confetti(
						nature:Where(),
						tint,
						mutCfg.SparkCount,
						0.35 * Cinematic.scaleFor(caughtHeight * nature.Shrink)
					)
				end
				local odds = finalOdds or mutationOdds
				catch:Shout(
					Strings.get("Capture.Shout", { text = Strings.upper(Strings.get(`Mutation.{mutation}`)) }),
					tintHexes,
					if odds then oddsText(odds) else nil
				)
				SoundController:Play("mutation_reveal")
			end,
		})
	end

	------------------------------------------------------------------------------------------------
	-- Fiche : nom, rareté, revenu, taille

	function outcome:Reveal()
		if revealed then
			return
		end
		revealed = true
		self.RevealedAt = os.clock()
		catch:Clear()
		hud:Skip(nil)
		showAnimal()

		catch:Reveal({
			Name = Strings.upper(Strings.catchName(animal.Id, mutation, nil)),
			Tint = tintHexes,
			Rarity = Strings.get(`Rarity.{animal.Rarity}`),
			RarityHex = rarityHex,
			RarityId = animal.Rarity,
			Income = if income
				then Strings.get("Capture.Income", { n = NumberFormat.abbreviate(income, decimal) })
				else nil,
			Size = if size ~= "Normal" then Strings.upper(Strings.get(`Size.{size}`)) else nil,
			SizeHex = Theme.Size[size],
		})
		local jingle = `reveal_{animal.Rarity}`
		-- Une rareté sans jingle à elle (Secret) prend celui du Céleste
		SoundController:Play(if SoundCues.List[jingle] then jingle else TOP_JINGLE)

		-- Plus hautes raretés : des gerbes d'éclats en plus autour de l'animal (couleur de la rareté et blanc)
		local model, scene = caught, nature
		local extra = revealCfg.ExtraBursts[animal.Rarity]
		if extra and model and scene then
			local tall = caughtHeight * scene.Shrink -- sa hauteur dans la scène de nature
			local cube = revealCfg.BurstSize * Cinematic.scaleFor(tall)
			local side = camera.CFrame.RightVector -- vers la droite de l'écran, dans la scène de nature
			for burst = 1, extra do
				task.delay((burst - 1) * revealCfg.BurstEvery, function()
					if caught == model then
						local sign = if burst % 2 == 0 then 1 else -1
						local at = scene:Where()
							+ Vector3.new(0, tall * revealCfg.BurstRise, 0)
							+ side * (sign * tall * revealCfg.BurstSide)
						confetti(at, { rarityColor, warmWhite }, revealCfg.BurstCount, cube)
					end
				end)
			end
		end
	end

	table.insert(steps, {
		t = times.RevealAt,
		run = function()
			outcome:Reveal()
		end,
	})
	-- Rien de plus ici : « CLIQUE POUR CONTINUER » est affiché par l'appelant, qui attend le clic
	table.insert(steps, { t = times.ContinueAt })
	if from then
		-- Sans la mort, la suite commence quand l'œuf saute
		for _, step in steps do
			step.t -= times.EggAt
		end
	end

	function outcome:Animate()
		animateRainbow()
	end

	function outcome:Leave()
		if not inNature then
			return
		end
		if living then
			living:Disconnect()
			living = nil
		end
		catch:Flash(Theme.Colors.WarmWhite, eggCfg.WhiteSeconds, 0)
		eggGrowth = 1
		look(eggCfg.Camera, spot, eggHeight, 0, 0)
	end

	function outcome:Destroy()
		if living then
			living:Disconnect()
			living = nil
		end
		clearEgg()
		if corpse then
			corpse:Destroy()
			corpse = nil
		end
		if impact then
			impact:Destroy()
			impact = nil
		end
		if nature then
			nature:Destroy()
			nature = nil
		end
		if caught then
			rainbowParts[caught] = nil
			caught:Destroy()
			caught = nil
		end
	end

	return outcome
end

return Outcome
