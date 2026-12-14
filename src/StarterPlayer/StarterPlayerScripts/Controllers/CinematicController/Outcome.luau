--!strict
-- Suite commune de la capture, après le coup final (doc 07 §C2) : l'animal est parti en fumée,
-- l'œuf en jaillit, chaque craquement monte la taille d'un cran (coup de zoom, couleur de la
-- taille), l'œuf se balance, éclot par le haut et explose dans un flash blanc ; l'animal en sort
-- blanc puis prend ses couleurs, avec sa mutation (annoncée en grand), puis sa fiche. Les moments viennent de
-- Cinematic.outcome ; tout ce qui est montré a été décidé par le serveur (`result`). Les étapes
-- sont comptées depuis le coup final.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local AnimalAnims = require(ReplicatedStorage.Config.AnimalAnims)
local Animals = require(ReplicatedStorage.Config.Animals)
local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local Provisional = require(ReplicatedStorage.Config.Provisional)
local SoundCues = require(ReplicatedStorage.Config.SoundCues)
local Theme = require(ReplicatedStorage.Config.Theme)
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
local Sequencer = require(script.Parent.Sequencer)
local Stage = require(script.Parent.Stage)

export type Context = {
	Camera: Camera,
	Hud: CinematicHud.Hud,
	Catch: CatchHud.Hud,
	Animal: Animals.Animal,
	Result: any, -- `result` du serveur, ou nil si la remise a raté
	Spot: Vector3, -- pieds de l'animal touché
	Height: number, -- sa hauteur (taille Normal)
	Toward: Vector3, -- de l'animal vers la caméra, à l'horizontale
	Right: Vector3, -- droite de l'écran
	Fov: number,
	OnEgg: ((shown: boolean) -> ())?, -- l'œuf est là (vrai), puis l'animal en est sorti (faux)
}

export type Outcome = {
	Steps: { Sequencer.Step },
	StartsAt: number, -- premier événement, en secondes après le coup final
	RevealedAt: number?, -- os.clock() du début de la fiche
	Reveal: (self: Outcome) -> (), -- va tout de suite à la fiche (fin normale ou PASSER)
	Animate: (self: Outcome) -> (), -- à appeler à chaque image pendant l'attente du clic
	Destroy: (self: Outcome) -> (),
}

type SizeStep = { id: string, oneIn: number }
type CameraFrame = { Side: number, Height: number, Back: number, Look: number }

local SHAKE_SOUNDS = 3
local TOP_JINGLE = "reveal_Exotic"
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
	local mutated = mutation ~= "None"
	local times = Cinematic.outcome(mutated, #sizeSteps)
	local crackCount = #times.CrackAt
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

	local outcome = { Steps = {}, StartsAt = times.EggAt } :: Outcome
	local steps = outcome.Steps

	local egg: Egg.Egg? = nil
	local caught: Model? = nil
	local caughtAt = spot
	local caughtHeight = ctx.Height
	local eggHeight = eggCfg.Height * scale
	local oddsAnchor: BasePart? = nil -- porte la cote au-dessus de l'œuf, hors du modèle (elle ne grossit pas)
	local oddsValue: NumberValue? = nil
	local oddsLabel: TextLabel? = nil
	local eggGrowth = 1
	local shakeAt, shakeAngle, shakeSeconds = -math.huge, 0, 1
	local dolly: Tween? = nil
	local revealed = false
	local living: RBXScriptConnection? = nil -- anime l'animal sorti de l'œuf, jusqu'au bout de la séquence

	local function oddsText(oneIn: number): string
		return Strings.get("Capture.Odds", { n = NumberFormat.odds(oneIn, decimal) })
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
		local offset = right * frame.Side * scale + toward * frame.Back * scale + Vector3.yAxis * (frame.Height * scale)
		local eye = focus + CFrame.Angles(0, angle, 0) * offset
		local margin = Cinematic.Attack.Camera.WallMargin
		eye = Vector3.new(math.clamp(eye.X, -halfLane + margin, halfLane - margin), eye.Y, eye.Z)
		local goal: { [string]: any } = { CFrame = CFrame.lookAt(eye, focus) }
		if not keepFov then
			goal.FieldOfView = ctx.Fov
		end
		TweenService:Create(camera, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), goal)
			:Play()
	end

	-- Coup de zoom : le champ se resserre d'un coup, puis revient
	local function punch()
		local cfg = eggCfg.Punch
		local zoom = TweenService:Create(
			camera,
			TweenInfo.new(cfg.InSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ FieldOfView = ctx.Fov * cfg.Fov }
		)
		zoom.Completed:Once(function(state: Enum.PlaybackState)
			if state == Enum.PlaybackState.Completed then
				TweenService:Create(
					camera,
					TweenInfo.new(cfg.OutSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ FieldOfView = ctx.Fov }
				):Play()
			end
		end)
		zoom:Play()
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

	------------------------------------------------------------------------------------------------
	-- Œuf : il jaillit de la fumée, monte en grossissant et en tournant, retombe à la place de l'animal

	table.insert(steps, {
		t = times.EggAt,
		run = function()
			local new = Egg.new(animal.Id, animal.Rarity, eggHeight, CFrame.lookAt(spot, spot + toward))
			egg = new
			if ctx.OnEgg then
				ctx.OnEgg(true)
			end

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
			catch:SizeLabel(Strings.upper(Strings.get("Size.Normal")), Theme.Size.Normal)
			SoundController:Play("egg_pop")
			look(eggCfg.Camera, spot, eggHeight, 0, eggCfg.Camera.TweenSeconds)
		end,
	})
	table.insert(steps, {
		t = times.EggAt + eggCfg.PopSeconds,
		run = function()
			-- Posé : un peu de poussière
			Fx.burst(spot, warmWhite, eggCfg.SparkCount, 0.2 * scale)
		end,
	})

	------------------------------------------------------------------------------------------------
	-- Craquements : l'œuf tremble et se fissure ; chacun monte la taille d'un cran

	for index, at in times.CrackAt do
		local step = sizeSteps[index]
		table.insert(steps, {
			t = at,
			run = function()
				local angles = eggCfg.ShakeAngles
				shakeAt, shakeAngle = at, math.rad(angles[math.min(index, #angles)])
				shakeSeconds = eggCfg.ShakeSeconds
				if egg then
					egg:Crack(Cinematic.crackLevel(index, crackCount))
					if index == 1 and eggCfg.GoldBand[animal.Rarity] then
						egg:GoldBand()
					end
				end
				local middle = spot + Vector3.new(0, eggHeight * eggGrowth / 2, 0)
				Fx.burst(middle, rarityColor, eggCfg.SparkCount, 0.25 * scale)
				SoundController:Play(`egg_shake_{math.min(index, SHAKE_SOUNDS)}`)
				if not step then
					look(eggCfg.Camera, spot, eggHeight * eggGrowth, 0, eggCfg.Camera.StepSeconds)
					return
				end
				local hex = Theme.Size[step.id]
				local name = Strings.upper(Strings.get(`Size.{step.id}`))
				local side = if index % 2 == 1 then 1 else -1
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
				if egg then
					egg:Grow(index)
				end
				eggGrowth = 1 + index * eggCfg.StepGrow
				Fx.burst(middle, Color3.fromHex(hex), eggCfg.SparkCount, 0.25 * scale)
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

	------------------------------------------------------------------------------------------------
	-- Éclosion : fissure verticale, l'œuf gonfle et tremble, le haut saute en éclats ; puis un flash
	-- blanc couvre l'écran et l'œuf éclate

	local hatchCfg = eggCfg.Hatch
	table.insert(steps, {
		t = times.HatchAt,
		run = function()
			if egg then
				egg:HatchCrack()
				egg:Swell(hatchCfg.Swell, eggCfg.HatchSeconds)
			end
			shakeAt, shakeAngle = times.HatchAt, math.rad(hatchCfg.ShakeAngle)
			shakeSeconds = eggCfg.HatchSeconds
			SoundController:Play("hatch_burst", nil, nil, eggCfg.HatchSeconds)
		end,
	})
	table.insert(steps, {
		t = times.HatchAt + eggCfg.HatchSeconds * hatchCfg.CapAt,
		run = function()
			local current = egg
			if not current then
				return
			end
			-- Le haut de la coquille saute en éclats
			local top = current.Root.Position + Vector3.new(0, eggHeight * current.Model:GetScale() * 0.85, 0)
			local each = math.ceil(hatchCfg.CapCount / 2)
			Fx.burst(top, current.Color, each, hatchCfg.CapSize * scale)
			Fx.burst(top, warmWhite, each, hatchCfg.CapSize * scale)
		end,
	})
	table.insert(steps, {
		t = times.HatchAt + eggCfg.HatchSeconds,
		run = function()
			catch:Flash(Theme.Colors.WarmWhite, hatchCfg.WhiteSeconds, 0)
			SoundController:Play("hatch_blast")
			catch:SizeLabel(nil)
			if oddsAnchor then
				oddsAnchor:Destroy()
				oddsAnchor = nil
			end
			if egg then
				Stage.shatter(egg.Model)
			end
			local palette = if mutated then tint else { rarityColor, warmWhite }
			confetti(spot + Vector3.new(0, eggHeight * eggGrowth / 2, 0), palette, mutCfg.SparkCount, 0.3 * scale)
		end,
	})

	-- À chaque image : l'œuf jaillit de la fumée, se balance, tremble ; arc-en-ciel
	local first = outcome.StartsAt
	table.insert(steps, {
		t = first,
		duration = times.RevealAt - first,
		update = function(_alpha: number, elapsed: number)
			local now = first + elapsed
			local current = egg
			if current and not revealed then
				local s = math.clamp((now - times.EggAt) / eggCfg.PopSeconds, 0, 1)
				local bounce = eggCfg.Bounce
				local jump = eggCfg.JumpHeight * scale
				local lift, turn = 0, 0
				if s < bounce.At then
					-- Part du milieu de la fumée, monte et retombe en faisant ses tours
					local u = s / bounce.At
					lift = eggCfg.RiseFrom * ctx.Height * (1 - u) + 4 * u * (1 - u) * jump
					turn = eggCfg.Spins * 2 * math.pi * (1 - (1 - u) ^ 2)
				else
					local u = (s - bounce.At) / (1 - bounce.At)
					lift = 4 * u * (1 - u) * bounce.Height * jump
				end
				local feet = spot + Vector3.new(0, lift, 0)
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
				current:Tilt(tilt)
			end
			animateRainbow()
		end,
	})

	------------------------------------------------------------------------------------------------
	-- L'animal sort de l'œuf, face à la caméra, avec sa mutation et sa taille

	local function showAnimal()
		if caught then
			return
		end
		clearEgg()
		if ctx.OnEgg then
			ctx.OnEgg(false)
		end
		local height = ProvisionalAnimal.height(animal.Id, size, "Caught")
		local model = ProvisionalAnimal.build("CaughtAnimal", animal.Id, mutation, size, CFrame.new(spot), "Caught")
		-- Un gros animal se décale vers la droite : la place du joueur, à gauche, reste libre
		local half = model:GetExtentsSize().X / 2
		local at = spot + right * math.max(0, half - revealCfg.SideClear)
		local room = math.max(halfLane - half, 0)
		at = Vector3.new(math.clamp(at.X, -room, room), at.Y, at.Z)
		model:PivotTo(CFrame.lookAt(at, at + toward))
		caught = model
		caughtAt, caughtHeight = at, height
		watchRainbow(model)
		local tone = if mutated then tint[math.min(2, #tint)] else rarityColor
		-- Les rayons d'abord : ils grandissent avec l'animal
		local root = model.PrimaryPart
		if root then
			Stage.rays(root, height / 2, revealCfg.Rays.Size * height, tone, revealCfg.Rays, revealCfg.PopSeconds)
		end
		model.Parent = Workspace
		Fx.pop(model, revealCfg.PopSeconds, true)
		-- Il sort de la lumière tout blanc, puis prend ses couleurs
		local white = Instance.new("Highlight")
		white.Name = "HatchWhite"
		white.FillColor = warmWhite
		white.FillTransparency = 0
		white.OutlineTransparency = 1
		white.DepthMode = Enum.HighlightDepthMode.Occluded
		white.Adornee = model
		white.Parent = model
		local fade = TweenService:Create(
			white,
			TweenInfo.new(revealCfg.WhiteSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ FillTransparency = 1 }
		)
		fade.Completed:Once(function()
			white:Destroy()
		end)
		fade:Play()
		-- Un animal fini fête sa capture : il commence par son moment le plus joyeux
		local set = AnimalAnims.ById[animal.Id]
		local rig = if set then AnimalRig.animate(model, animal.Id, set.JoyAt / set.Idle.Seconds) else nil
		if rig then
			living = RunService.RenderStepped:Connect(function(dt: number)
				rig:Step(dt, 0)
			end)
		end

		local palette = if mutated then tint else { rarityColor, warmWhite }
		local burstAt = at + Vector3.new(0, height * 0.6, 0)
		for burst = 1, revealCfg.Confetti.Bursts + (revealCfg.ExtraBursts[animal.Rarity] or 0) do
			task.delay((burst - 1) * revealCfg.ConfettiEvery, function()
				if caught == model then
					confetti(
						burstAt,
						palette,
						revealCfg.Confetti.Count,
						revealCfg.Confetti.Size * Cinematic.scaleFor(height)
					)
				end
			end)
		end

		-- Caméra face à l'animal, puis léger travelling avant
		local cam = revealCfg.Camera
		local focus = at + Vector3.new(0, height * cam.LookHeight, 0)
		local function eye(back: number): Vector3
			return at + toward * (back * height) + Vector3.new(0, height * cam.EyeHeight, 0)
		end
		TweenService:Create(
			camera,
			TweenInfo.new(cam.TweenSeconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
			{ CFrame = CFrame.lookAt(eye(cam.Back), focus), FieldOfView = ctx.Fov }
		):Play()
		task.delay(cam.TweenSeconds, function()
			if caught == model then
				local travelling = TweenService:Create(
					camera,
					TweenInfo.new(cam.DollySeconds, Enum.EasingStyle.Linear),
					{ CFrame = CFrame.lookAt(eye(cam.Back * cam.Dolly), focus) }
				)
				dolly = travelling
				travelling:Play()
			end
		end)
	end

	-- Mutation : l'animal sort déjà teinté, son nom en grand avec la cote finale
	local mutationAt = times.MutationAt
	if mutationAt then
		table.insert(steps, {
			t = mutationAt,
			run = function()
				showAnimal()
				confetti(caughtAt + Vector3.new(0, caughtHeight / 2, 0), tint, mutCfg.SparkCount, 0.35 * scale)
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
		-- Au-delà d'Exotique, le jingle le plus long
		SoundController:Play(if SoundCues.List[jingle] then jingle else TOP_JINGLE)
	end

	table.insert(steps, {
		t = times.RevealAt,
		run = function()
			outcome:Reveal()
		end,
	})
	-- Rien de plus ici : « CLIQUE POUR CONTINUER » est affiché par l'appelant, qui attend le clic
	table.insert(steps, { t = times.ContinueAt })

	function outcome:Animate()
		animateRainbow()
	end

	function outcome:Destroy()
		if dolly then
			dolly:Cancel()
			dolly = nil
		end
		if living then
			living:Disconnect()
			living = nil
		end
		clearEgg()
		if caught then
			rainbowParts[caught] = nil
			caught:Destroy()
			caught = nil
		end
	end

	return outcome
end

return Outcome
