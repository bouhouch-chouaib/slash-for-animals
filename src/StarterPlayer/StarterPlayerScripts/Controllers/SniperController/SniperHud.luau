--!strict
-- UI de la visée Sniper (Config/SniperFocus, doc 04 §5, doc 07 §B2) : coupure d'entrée, bords sombres et
-- lignes de concentration, « CHOISIS TA PROIE ! », viseur et son chrono, croissants qui encadrent la proie,
-- puis au clic le trait de lame et le nom de l'animal au pinceau. Étiquettes des animaux : FocusTags.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Loading = require(ReplicatedStorage.Config.Loading)
local Focus = require(ReplicatedStorage.Config.SniperFocus)
local Theme = require(ReplicatedStorage.Config.Theme)
local Preloader = require(ReplicatedStorage.Shared.Preloader)
local Strings = require(ReplicatedStorage.Shared.Strings)
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)
local DataController = require(script.Parent.Parent.DataController)
local Zones = require(ReplicatedStorage.Config.Zones)
local FocusTags = require(script.Parent.FocusTags)
local Prey = require(script.Parent.Prey)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

export type Aim = {
	Pointer: Vector2, -- viseur, en px
	Targets: { Prey.Target },
	Hovered: number?,
	Seconds: number, -- reste du chrono ; 0 : pas de chrono (la visée n'a plus de limite, 17 déc.)
	Total: number,
}

export type Hud = {
	Warm: (self: Hud) -> (), -- pendant le vol : les images se chargent, invisibles
	Cut: (self: Hud) -> (), -- le trait de lame traverse l'image figée
	Open: (self: Hud, items: { Prey.Item }, known: { [string]: boolean }) -> (),
	Step: (self: Hud, dt: number, aim: Aim) -> (),
	Refuse: (self: Hud) -> (), -- clic sur un animal trop loin
	ShowBack: (self: Hud, onBack: () -> ()) -> (), -- bouton RETOUR en bas à droite, jusqu'au tir (HideBack)
	HideBack: (self: Hud) -> (),
	-- Barre de recul jusqu'au tir. `landing` : distance du point d'arrivée ; `room` : recul possible ; `onRewind` :
	-- le joueur demande ce recul (studs)
	ShowRewind: (self: Hud, landing: number, room: number, onRewind: (rewind: number) -> ()) -> (),
	StepRewind: (self: Hud, rewind: number) -> (),
	HideRewind: (self: Hud) -> (),
	Strike: (self: Hud, item: Prey.Item, random: boolean) -> (), -- `random` : tiré au hasard, on le dit
	StrikeStep: (self: Hud, dt: number, elapsed: number, target: Prey.Target) -> (),
	HideFocus: (self: Hud, seconds: number?) -> (),
	Hide: (self: Hud) -> (),
}

local INK, WHITE = Theme.Colors.Ink, Theme.Colors.WarmWhite
local LINES_CELL = 512 -- une case de la planche des lignes
local REVEAL_FROM, REVEAL_TO = Vector2.new(-0.62, 0), Vector2.new(0.52, 0) -- course du dégradé qui révèle
local HIDDEN = 0.985 -- presque invisible, mais dessiné : l'image se charge

local SniperHud = {}

local function image(parent: Instance, name: string, id: string, colorHex: string?): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Image = id
	label.ImageColor3 = UIKit.hex(colorHex or "#FFFFFF")
	label.Parent = parent
	return label
end

-- Révèle une image de gauche à droite, comme un coup de pinceau
local function wipe(label: ImageLabel): UIGradient
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(0.58, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Offset = REVEAL_FROM
	gradient.Parent = label
	return gradient
end

-- Arc de cercle qui se vide dans le sens des aiguilles : deux moitiés coupées, chacune son dégradé
local function radial(
	parent: Instance,
	size: number,
	thickness: number,
	colorHex: string,
	order: number
): (number) -> ()
	local full = size + thickness * 2
	local holder = UIKit.frame(parent, "Arc", UDim2.fromOffset(full, full))
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.ZIndex = order
	local function half(name: string, side: number): UIGradient
		local clip = UIKit.frame(holder, name, UDim2.fromScale(0.5, 1))
		clip.Position = UDim2.fromScale(side * 0.5, 0)
		clip.ClipsDescendants = true
		local circle = UIKit.frame(clip, "Circle", UDim2.fromOffset(size, size))
		circle.AnchorPoint = Vector2.new(0.5, 0.5)
		circle.Position = UDim2.fromScale(1 - side, 0.5)
		UIKit.corner(circle, full)
		local stroke = UIKit.stroke(circle, thickness, colorHex, true)
		local gradient = Instance.new("UIGradient")
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.499, 1),
			NumberSequenceKeypoint.new(0.501, 0),
			NumberSequenceKeypoint.new(1, 0),
		})
		gradient.Parent = stroke
		return gradient
	end
	local left, right = half("Left", 0), half("Right", 1)
	return function(remaining: number)
		local gone = (1 - math.clamp(remaining, 0, 1)) * 360
		right.Rotation = math.min(gone, 180)
		left.Rotation = 180 + math.max(gone - 180, 0)
	end
end

function SniperHud.new(): Hud
	local textures = Focus.Textures
	local enter, edges, reticleCfg, claws, titleCfg, lock =
		Focus.Enter, Focus.Edges, Focus.Reticle, Focus.Claws, Focus.Title, Focus.Lock

	-- Bords de l'écran : leur propre écran, sous le viseur, jusqu'à l'encoche
	local edgeGui = UIKit.screen("SniperVeil", 6)
	edgeGui.ScreenInsets = Enum.ScreenInsets.None
	edgeGui.Enabled = false
	local veil = image(edgeGui, "Veil", textures.Veil)
	veil.Size = UDim2.fromScale(1, 1)
	local lines = image(edgeGui, "Lines", textures.Lines)
	lines.ImageRectSize = Vector2.new(LINES_CELL, LINES_CELL)

	-- Viseur, cadre, textes : dans le repère de la caméra, pour tomber pile sur les animaux
	local gui = UIKit.screen("Sniper", 7)
	gui.Enabled = false

	-- Coupure d'entrée, par-dessus tout
	local cutGui = UIKit.screen("SniperCut", 9)
	cutGui.ScreenInsets = Enum.ScreenInsets.None
	cutGui.Enabled = false
	local halves: { Frame } = {}
	for index = 1, 2 do
		local half = UIKit.frame(cutGui, `Half{index}`, UDim2.fromScale(1, 1), INK)
		half.AnchorPoint = Vector2.new(0.5, 0.5)
		half.Rotation = enter.Angle
		local edge = UIKit.frame(half, "Edge", UDim2.new(1, 0, 0, 5), WHITE)
		edge.AnchorPoint = Vector2.new(0, if index == 1 then 1 else 0)
		edge.Position = UDim2.fromScale(0, if index == 1 then 1 else 0)
		halves[index] = half
	end
	local cutLine = image(cutGui, "Slash", textures.Slash)
	cutLine.Rotation = enter.Angle
	cutLine.ZIndex = 3
	local cutWipe = wipe(cutLine)

	-- RETOUR : annule la visée (le serveur ramène au hub). En bas à droite, il disparaît dès le tir.
	local backCfg = Focus.Back
	local backHolder = UIKit.frame(gui, "Back", UDim2.fromOffset(backCfg.Width, backCfg.Height))
	backHolder.AnchorPoint = Vector2.new(1, 1)
	backHolder.Position = UDim2.fromScale(backCfg.X, backCfg.Y)
	backHolder.ZIndex = 8
	backHolder.Visible = false
	UIKit.autoScale(backHolder, backCfg.PhoneFactor)
	local backButton = UIKit.Button("idle", Strings.get("Launch.Leave"), backCfg.Width, backCfg.Height)
	backButton.Root.Parent = backHolder
	local onBackPressed: (() -> ())? = nil
	backButton.Face.Activated:Connect(function()
		local pressed = onBackPressed
		if pressed then
			onBackPressed = nil
			pressed()
		end
	end)

	-- Barre de recul : glisser le curseur vers le bas ramène le point de vue vers les biomes déjà passés
	local rewindCfg = Focus.Rewind
	local rewindBar = Instance.new("TextButton")
	rewindBar.Name = "Rewind"
	rewindBar.Text = ""
	rewindBar.AutoButtonColor = false
	rewindBar.BackgroundTransparency = 1
	rewindBar.Size = UDim2.fromOffset(rewindCfg.Touch, rewindCfg.Height + rewindCfg.Knob.Height)
	rewindBar.AnchorPoint = Vector2.new(0.5, 0.5)
	rewindBar.Position = UDim2.fromScale(rewindCfg.X, rewindCfg.Y)
	rewindBar.ZIndex = 4
	rewindBar.Visible = false
	rewindBar.Parent = gui
	UIKit.autoScale(rewindBar, rewindCfg.PhoneFactor)
	local rewindTrack =
		UIKit.frame(rewindBar, "Track", UDim2.fromOffset(rewindCfg.Width, rewindCfg.Height), Theme.Colors.Track)
	rewindTrack.AnchorPoint = Vector2.new(0.5, 0.5)
	rewindTrack.Position = UDim2.fromScale(0.5, 0.5)
	UIKit.corner(rewindTrack, rewindCfg.Width)
	UIKit.stroke(rewindTrack, Theme.Outline, nil, true)
	local rewindFill = UIKit.frame(rewindTrack, "Fill", UDim2.fromScale(1, 0), Theme.Colors.Range)
	UIKit.corner(rewindFill, rewindCfg.Width)
	local rewindTicks = UIKit.frame(rewindTrack, "Ticks", UDim2.fromScale(1, 1))
	rewindTicks.ZIndex = 2
	local rewindKnob =
		UIKit.frame(rewindTrack, "Knob", UDim2.fromOffset(rewindCfg.Knob.Width, rewindCfg.Knob.Height), WHITE)
	rewindKnob.AnchorPoint = Vector2.new(0.5, 0.5)
	rewindKnob.ZIndex = 3
	UIKit.corner(rewindKnob, rewindCfg.Knob.Height / 3)
	UIKit.stroke(rewindKnob, Theme.Outline, nil, true)
	local rewindName = UIKit.label({
		Font = Theme.Fonts.Capture,
		Name = "Zone",
		TextSize = rewindCfg.TextSize,
		Title = true,
		Size = UDim2.fromOffset(320, rewindCfg.TextSize + 6),
		XAlign = Enum.TextXAlignment.Left,
		Parent = rewindKnob,
	})
	rewindName.AnchorPoint = Vector2.new(0, 0.5)
	rewindName.Position = UDim2.new(1, 14, 0.5, 0)
	local rewindLanding, rewindRoom, rewindZone = 0, 1, 0
	local onRewound: ((rewind: number) -> ())? = nil
	local rewindGrip: InputObject? = nil -- doigt ou bouton de souris qui tient le curseur

	local function dragRewind(input: InputObject)
		local asked = onRewound
		if asked and rewindTrack.AbsoluteSize.Y > 0 then
			local part = (input.Position.Y - rewindTrack.AbsolutePosition.Y) / rewindTrack.AbsoluteSize.Y
			asked(math.clamp(part, 0, 1) * rewindRoom)
		end
	end
	rewindBar.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if not rewindGrip and (kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch) then
			rewindGrip = input
			dragRewind(input)
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		local grip = rewindGrip
		if
			grip
			and (
				input == grip
				or (
					grip.UserInputType == Enum.UserInputType.MouseButton1
					and input.UserInputType == Enum.UserInputType.MouseMovement
				)
			)
		then
			dragRewind(input)
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input == rewindGrip then
			rewindGrip = nil
		end
	end)

	-- Titre, sans fond : le contour du texte suffit à le lire
	local title = UIKit.frame(gui, "Title", UDim2.fromOffset(titleCfg.Width, titleCfg.Height))
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Rotation = titleCfg.Angle
	local titleScale = Instance.new("UIScale")
	titleScale.Parent = title
	local titleText = UIKit.chunkyLabel({
		Name = "Text",
		Text = Strings.get("Launch.PickPrey"),
		TextSize = titleCfg.Size,
		Title = true,
		Parent = title,
	})

	-- Croissants
	local leftClaw, rightClaw = image(gui, "ClawLeft", textures.Claw), image(gui, "ClawRight", textures.Claw)
	leftClaw.Rotation, rightClaw.Rotation = claws.Tilt, claws.Tilt + 180
	leftClaw.ZIndex, rightClaw.ZIndex = 3, 3

	-- Viseur : arcs et lames, point, chrono, secondes
	local reticle = UIKit.frame(gui, "Reticle", UDim2.fromOffset(reticleCfg.Size, reticleCfg.Size))
	reticle.AnchorPoint = Vector2.new(0.5, 0.5)
	reticle.ZIndex = 5
	local reticleScale = Instance.new("UIScale")
	reticleScale.Parent = reticle
	local ring = image(reticle, "Ring", textures.Ring)
	ring.Size = UDim2.fromScale(1, 1)
	local dot = UIKit.frame(reticle, "Dot", UDim2.fromOffset(reticleCfg.Dot, reticleCfg.Dot), WHITE)
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	UIKit.corner(dot, reticleCfg.Dot)
	UIKit.stroke(dot, 2, nil, true)

	local chronoCfg = reticleCfg.Chrono
	local chronoSize = reticleCfg.Size + chronoCfg.Gap * 2
	local chrono = UIKit.frame(reticle, "Chrono", UDim2.fromScale(1, 1))
	radial(chrono, chronoSize - 3, chronoCfg.Thickness + 6, INK, 1)(1)
	local setGold = radial(chrono, chronoSize, chronoCfg.Thickness, Theme.Colors.Energy, 2)
	local redHolder = UIKit.frame(chrono, "Red", UDim2.fromScale(1, 1))
	redHolder.ZIndex = 3
	local setRed = radial(redHolder, chronoSize, chronoCfg.Thickness, Theme.Colors.Close, 3)
	local count = UIKit.label({
		Font = Theme.Fonts.Capture,
		Name = "Seconds",
		TextSize = reticleCfg.CountSize,
		Title = true,
		Size = UDim2.fromOffset(80, reticleCfg.CountSize + 6),
		Parent = reticle,
	})
	count.AnchorPoint = Vector2.new(0.5, 0)
	count.Position = UDim2.new(0.5, 0, 0.5, chronoSize / 2 + 12)
	local countScale = Instance.new("UIScale")
	countScale.Parent = count

	-- Nom de la proie
	local bannerCfg = lock.Banner
	local banner = UIKit.frame(gui, "Banner", UDim2.fromOffset(bannerCfg.Width, bannerCfg.Height))
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, bannerCfg.Y)
	banner.Rotation = bannerCfg.Angle
	banner.ZIndex = 7
	local bannerScale = Instance.new("UIScale")
	bannerScale.Parent = banner
	local bannerName = UIKit.label({
		Font = Theme.Fonts.Capture,
		Name = "Name",
		TextSize = bannerCfg.Name,
		Title = true,
		Size = UDim2.new(1, 0, 0, bannerCfg.Name),
		Parent = banner,
	})
	bannerName.Position = UDim2.new(0, 0, 0.5, -bannerCfg.Name * 0.72)
	local bannerLine = UIKit.label({
		Font = Theme.Fonts.Capture,
		Name = "Line",
		TextSize = bannerCfg.Line,
		Size = UDim2.new(1, 0, 0, bannerCfg.Line + 4),
		Parent = banner,
	})
	bannerLine.Position = UDim2.new(0, 0, 0.5, bannerCfg.Name * 0.26)

	local tags: FocusTags.Tags? = nil
	local scale = 1
	local clock = 0 -- temps depuis l'ouverture
	local lineClock, lineCell = 0, 0
	local grip = 0 -- 0 : croissants loin et invisibles ; 1 : sur la proie
	local lastTarget: Prey.Target? = nil
	local lastHovered: number? = nil
	local prey: { Prey.Item } = {}
	local shownSeconds = -1
	local titleSmall = false
	local run = 0 -- change à chaque visée : un délai d'une visée finie ne touche pas la suivante

	local hud = {} :: Hud

	-- `force` : 0 au calme, 1 au plus fort
	local function drawLines(dt: number, force: number)
		lineClock += dt
		if lineClock >= edges.Lines.EverySeconds then
			lineClock = 0
			lineCell = (lineCell + 1) % 4
			lines.ImageRectOffset = Vector2.new(lineCell % 2, math.floor(lineCell / 2)) * LINES_CELL
		end
		local size = edges.Lines.CalmScale + (edges.Lines.StrongScale - edges.Lines.CalmScale) * force
		lines.Size = UDim2.fromScale(size, size)
		lines.ImageTransparency = edges.Lines.Calm + (edges.Lines.Strong - edges.Lines.Calm) * force
	end

	-- Cadre la proie : `gap` = écart des croissants (px de maquette), `shown` = opacité
	local function drawClaws(target: Prey.Target, gap: number, shown: number)
		local radius = math.max(target.radius * claws.Body, claws.MinRadius * scale)
		local size = radius * 2 / claws.Inner
		local away = gap * scale
		for _, claw in { leftClaw, rightClaw } do
			claw.Size = UDim2.fromOffset(size, size)
			claw.ImageTransparency = 1 - shown
		end
		leftClaw.Position = UDim2.fromOffset(target.x - away, target.y)
		rightClaw.Position = UDim2.fromOffset(target.x + away, target.y)
	end

	local function tint(item: Prey.Item)
		local color = item.Color:Lerp(Color3.new(1, 1, 1), claws.White)
		leftClaw.ImageColor3, rightClaw.ImageColor3 = color, color
	end

	-- Les deux moitiés d'encre, écartées de `open` (0 = fermé, 1 = hors de l'écran)
	local function drawHalves(open: number)
		local size = cutGui.AbsoluteSize
		local long = size.Magnitude * 1.1
		local angle = math.rad(enter.Angle)
		local normal = Vector2.new(-math.sin(angle), math.cos(angle))
		for index, half in halves do
			local side = if index == 1 then -1 else 1
			local at = size / 2 + normal * side * (long / 2 + open * long * 0.62)
			half.Size = UDim2.fromOffset(long * 1.4, long)
			half.Position = UDim2.fromOffset(at.X, at.Y)
		end
	end

	function hud:Warm()
		run += 1
		scale = UIKit.screenScale()
		for _, label in { veil, lines, leftClaw, rightClaw, ring } do
			label.ImageTransparency = HIDDEN
		end
		cutWipe.Offset = REVEAL_TO
		lines.Size = UDim2.fromScale(1, 1)
		cutLine.ImageTransparency = HIDDEN
		cutLine.Size = UDim2.fromScale(1, 0.3)
		for _, half in halves do
			half.Visible = false
		end
		for _, label in { leftClaw, rightClaw } do
			label.Position = UDim2.fromScale(0.5, 0.5)
			label.Size = UDim2.fromOffset(300, 300)
		end
		titleText.Visible = false
		bannerName.Visible = false
		bannerLine.Visible = false
		chrono.Visible = false
		dot.Visible = false
		count.Visible = false
		banner.Visible = true
		title.Visible = true
		reticle.Visible = true
		reticle.Position = UDim2.fromScale(0.5, 0.5)
		gui.Enabled = true
		edgeGui.Enabled = true
		cutGui.Enabled = true
	end

	function hud:Cut()
		local size = cutGui.AbsoluteSize
		cutGui.Enabled = true
		cutLine.ImageTransparency = 0
		cutLine.Size = UDim2.fromOffset(size.Magnitude * 1.25, size.Y * 0.16)
		cutWipe.Offset = REVEAL_FROM
		UIKit.tween(
			cutWipe,
			enter.Freeze * 0.75,
			{ Offset = REVEAL_TO },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
	end

	function hud:Open(items: { Prey.Item }, known: { [string]: boolean })
		local mine = run
		clock, grip, shownSeconds = 0, 0, -1
		prey = items
		lastTarget, lastHovered = nil, nil
		titleSmall = false
		for _, half in halves do
			half.Visible = true
		end
		drawHalves(0)
		UIKit.tween(cutLine, enter.Open * 0.5, { Size = UDim2.fromOffset(cutGui.AbsoluteSize.Magnitude * 1.25, 0) })

		veil.ImageTransparency = edges.Veil
		banner.Visible = false
		drawClaws({ x = 0, y = 0, radius = 0, top = 0 }, 0, 0)
		reticle.Visible = true
		ring.ImageTransparency = 0
		chrono.Visible = true
		dot.Visible = true
		count.Visible = true
		redHolder.Visible = false

		title.Visible = true
		title.Position = UDim2.fromScale(0.5, titleCfg.Top + 0.04)
		-- Tutoriel : le geste, en clair
		titleText.Text = Strings.get(
			if not DataController:InTutorial()
				then "Launch.PickPrey"
				elseif UserInputService.PreferredInput == Enum.PreferredInput.Touch then "Tutorial.PickTouch"
				else "Tutorial.PickClick"
		)
		titleText.Visible = true
		titleScale.Scale = scale * 1.25
		UIKit.tween(titleScale, 0.35, { Scale = scale }, Enum.EasingStyle.Back)

		if tags then
			tags:Destroy()
		end
		tags = FocusTags.new(gui, items, known, DataController:InTutorial())
		task.delay(enter.Open * 1.5, function()
			if run == mine then
				cutGui.Enabled = false
			end
		end)
	end

	function hud:Step(dt: number, aim: Aim)
		clock += dt
		local opening = math.clamp(clock / enter.Open, 0, 1)
		if cutGui.Enabled then
			drawHalves(opening * opening * (3 - 2 * opening))
		end
		if not titleSmall and (clock >= titleCfg.Stay or (aim.Hovered and clock >= titleCfg.StayMin)) then
			-- Le titre a été lu : il laisse la place aux animaux et revient en petit, tout en bas
			titleSmall = true
			UIKit.tween(titleScale, 0.15, { Scale = 0 })
			task.delay(0.15, function()
				if titleSmall then
					title.Position = UDim2.fromScale(0.5, titleCfg.Rest)
					UIKit.tween(titleScale, 0.25, { Scale = scale * titleCfg.Small }, Enum.EasingStyle.Back)
				end
			end)
		end

		-- Dernières secondes : tout passe au rouge et bat à chaque seconde
		local whole = math.max(math.ceil(aim.Seconds), 0)
		local last = aim.Seconds <= reticleCfg.LastSeconds
		local beat = if last then (1 - (whole - aim.Seconds)) ^ 3 else 0
		if whole ~= shownSeconds then
			shownSeconds = whole
			count.Text = tostring(whole)
			count.TextColor3 = UIKit.hex(if last then Theme.Colors.Close else WHITE)
			if whole > 0 then
				UIKit.playSound(if last then "focus_beat" else "focus_heart")
			end
		end
		countScale.Scale = (if last then 1.5 else 1) + 0.6 * beat
		chrono.Visible = aim.Seconds > 0 -- chrono écoulé : le viseur court d'un animal à l'autre, sans « 0 »
		count.Visible = aim.Seconds > 0
		redHolder.Visible = last
		setGold(if last then 0 else aim.Seconds / aim.Total)
		setRed(aim.Seconds / aim.Total)
		drawLines(dt, math.max((1 - opening) ^ 2, beat * 0.75))

		-- Viseur
		local far = aim.Hovered ~= nil and prey[aim.Hovered].Far
		local onTarget = aim.Hovered ~= nil and not far
		ring.ImageColor3 = if far then UIKit.hex(Theme.Colors.Close) else Color3.new(1, 1, 1)
		reticleScale.Scale = scale
		local blades = ring.Size.X.Scale
		blades += ((if onTarget then reticleCfg.OnTarget else 1) - blades) * (1 - math.exp(-claws.Speed * dt))
		ring.Size = UDim2.fromScale(blades, blades)
		reticle.Position = UDim2.fromOffset(aim.Pointer.X, aim.Pointer.Y)
		ring.Rotation += reticleCfg.Spin * dt * (if onTarget then 9 else 1)

		-- Croissants : ils arrivent sur chaque nouvelle proie
		local target = if aim.Hovered then aim.Targets[aim.Hovered] else lastTarget
		if aim.Hovered and aim.Hovered ~= lastHovered then
			grip = 0
			tint(prey[aim.Hovered])
			if not far then
				UIKit.playSound("hover_tick")
			end
		end
		lastHovered = aim.Hovered
		grip += ((if onTarget then 1 else 0) - grip) * (1 - math.exp(-claws.Speed * dt))
		if target then
			lastTarget = target
			local breathe = claws.Beat * math.sin(clock * 7)
			drawClaws(target, claws.Open + breathe + claws.Far * (1 - grip), grip)
		end
		if tags then
			tags:Step(dt, aim.Targets, aim.Hovered)
		end
	end

	function hud:ShowBack(onBack: () -> ())
		local input = UserInputService.PreferredInput
		local touch = input == Enum.PreferredInput.Touch
		local text = Strings.get("Launch.Leave")
		-- La touche à côté du mot, comme sur la bande de lancement
		backButton:SetText(
			if touch then text else `{if input == Enum.PreferredInput.Gamepad then "B" else "X"}  {text}`
		)
		onBackPressed = onBack
		backHolder.Visible = true
	end

	function hud:HideBack()
		onBackPressed = nil
		backHolder.Visible = false
	end

	function hud:ShowRewind(landing: number, room: number, onRewind: (rewind: number) -> ())
		if room < rewindCfg.MinRoom then
			return
		end
		rewindLanding, rewindRoom, rewindZone = landing, room, 0
		onRewound = onRewind
		rewindGrip = nil
		rewindTicks:ClearAllChildren()
		for index = 2, WorldLayout.zoneAt(landing, Zones.Layout, #Zones.List) do
			local part = (landing - WorldLayout.zoneSpan(index, Zones.Layout)) / room
			if part > 0 and part < 1 then
				local tick = UIKit.frame(rewindTicks, "Tick", UDim2.new(1, 0, 0, rewindCfg.Tick), INK)
				tick.AnchorPoint = Vector2.new(0, 0.5)
				tick.Position = UDim2.fromScale(0, part)
			end
		end
		hud:StepRewind(0)
		rewindBar.Visible = true
	end

	function hud:StepRewind(rewind: number)
		if not onRewound then
			return
		end
		local part = math.clamp(rewind / rewindRoom, 0, 1)
		rewindKnob.Position = UDim2.fromScale(0.5, part)
		rewindFill.Size = UDim2.fromScale(1, part)
		local index = WorldLayout.zoneAt(rewindLanding - rewind, Zones.Layout, #Zones.List)
		if index ~= rewindZone then
			if rewindZone > 0 then
				UIKit.playSound("focus_hop") -- on passe dans un autre biome
			end
			rewindZone = index
			rewindName.Text = Strings.upper(Strings.get(`Zone.{Zones.List[index].Id}`))
		end
	end

	function hud:HideRewind()
		onRewound = nil
		rewindGrip = nil
		rewindBar.Visible = false
	end

	function hud:Refuse()
		UIKit.playSound("error_buzz")
		if tags then
			tags:Nudge()
		end
	end

	function hud:Strike(item: Prey.Item, random: boolean)
		hud:HideBack() -- il a tiré : plus de retour possible
		hud:HideRewind()
		local mine = run
		if tags then
			tags:Destroy()
			tags = nil
		end
		cutGui.Enabled = false
		title.Visible = false
		reticle.Visible = false
		tint(item)

		local gift = item.Gift ~= nil
		bannerName.Text =
			Strings.upper(Strings.get(if gift then `Gift.{item.Animal.Id}` else `Animal.{item.Animal.Id}`))
		-- Un nom long rétrécit pour tenir dans la largeur de l'écran
		bannerName.TextSize = UIKit.fitText(bannerName.Text, bannerCfg.Name, bannerCfg.MinName, UIKit.room(math.huge))
		local words = if gift
			then { Strings.upper(Strings.get("Gift.Caught")) }
			else { Strings.upper(Strings.get(`Rarity.{item.Animal.Rarity}`)), FocusTags.odds(item.OneIn) }
		if random then
			table.insert(words, 1, Strings.get("Launch.RandomPick"))
		end
		bannerLine.Text = table.concat(words, "   ")
		banner.Visible = false
		task.delay(bannerCfg.At, function()
			if run ~= mine then
				return
			end
			banner.Visible = true
			bannerName.Visible = true
			bannerLine.Visible = true
			bannerScale.Scale = scale * 1.18
			UIKit.tween(bannerScale, 0.22, { Scale = scale }, Enum.EasingStyle.Back)
		end)
	end

	function hud:StrikeStep(dt: number, elapsed: number, target: Prey.Target)
		-- Les croissants prennent leur élan, claquent, puis s'effacent
		local gap = claws.Open
		if elapsed < lock.Windup then
			gap += 34 * (elapsed / lock.Windup)
		else
			local shut = math.clamp((elapsed - lock.Windup) / lock.Snap, 0, 1)
			gap = (claws.Open + 34) * (1 - shut * shut) - 6 * shut
		end
		local fade = 1 - math.clamp((elapsed - 0.35) / 0.25, 0, 1)
		drawClaws(target, gap, fade)
		drawLines(dt, (1 - math.clamp(elapsed / lock.Seconds, 0, 1)) ^ 1.5)
	end

	function hud:HideFocus(seconds: number?)
		run += 1
		hud:HideBack()
		hud:HideRewind()
		if tags then
			tags:Destroy()
			tags = nil
		end
		prey = {}
		cutGui.Enabled = false
		if not seconds then
			gui.Enabled = false
			edgeGui.Enabled = false
			return
		end
		-- Le nom se replie, les bords s'éclaircissent
		UIKit.tween(bannerScale, seconds, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		UIKit.tween(veil, seconds, { ImageTransparency = 1 })
		UIKit.tween(lines, seconds, { ImageTransparency = 1 })
		local mine = run
		task.delay(seconds, function()
			if run == mine then
				gui.Enabled = false
				edgeGui.Enabled = false
			end
		end)
	end

	function hud:Hide()
		hud:HideFocus()
	end

	local ids: { any } = {}
	for _, id in textures do
		table.insert(ids, id)
	end
	Preloader.add(Loading.Order.Scenes, ids)

	return hud
end

return SniperHud
