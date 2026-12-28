--!strict
-- Aura d'une lame tenue en main (Config/BladeAuras) : boîtes d'émission invisibles soudées à la lame,
-- deux lumières qui se poursuivent autour (Wisps), nappe animée (Sheath), lumière fixe. La nappe réagit au
-- geste (BladeAuras.Motion) : elle a de l'inertie, s'étire et s'anime plus vite.
-- Effet local : appelé par les clients seulement.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BladeAuras = require(ReplicatedStorage.Config.BladeAuras)

export type Handle = {
	SetVisible: (self: Handle, on: boolean, clean: boolean?) -> (), -- `clean` : ce qui flotte encore disparaît aussi
	Destroy: (self: Handle) -> (),
}

-- Une des deux lumières : sa tête et les deux bords de chacune de ses traînées
type Mover = {
	Head: Attachment,
	Edges: { { At: Attachment, Offset: Vector3 } },
	Wisps: BladeAuras.Wisps,
	Index: number,
	Low: number,
	High: number,
	Trails: { Trail },
	Length: number, -- longueur de ses traînées au calme (studs)
}
-- La nappe : des cartes invisibles soudées à la lame, leur image, et l'axe qu'elles suivent en retard
type Slice = { Weld: Weld, Gui: SurfaceGui, Labels: { ImageLabel }, Wide: number, Shift: number }
type Flow = {
	Sheath: BladeAuras.Sheath,
	Mount: CFrame, -- de la lame à la nappe
	Slices: { Slice },
	End: { Sheath: BladeAuras.Sheath, Slice: Slice }?, -- la même, vue en bout de lame
	Over: { Sheath: BladeAuras.Sheath, Slice: Slice }?, -- le calque de devant
	Share: number, -- part de cette vue à l'écran (0 à 1)
	Frame: number,
	Flipped: boolean,
	Motion: BladeAuras.Motion,
	Phase: number, -- temps de l'animation : il avance plus vite quand la lame bouge
	Force: number, -- élan du geste (0 : immobile, 1 : frappe), qui retombe doucement
	Tip: Vector3?, -- bout de la nappe, masse au bout d'un ressort (position et vitesse, dans le monde)
	TipVelocity: Vector3,
	Gust: Vector3, -- vitesse de la main, lissée : le vent que reçoit la matière
	Last: CFrame?, -- lame à l'image d'avant
}
type Live = {
	Root: BasePart,
	Movers: { Mover },
	Flow: Flow?,
	Light: PointLight?,
	Brightness: number,
	Pulse: number,
}

local BladeAura = {}

local SHEATH_DEPTH = 0.01
local SHEATH_BEHIND = 0.05 -- recul derrière la lame, qui reste nette (studs)
local SHEATH_FRONT = 0.2 -- avance du calque `Over` devant la lame (studs)
local SHEATH_TURN = 0.15 -- zone morte du retournement (Rise)
local SHEATH_FLAT = 0.45 -- hauteur minimum d'une nappe `Spine`, lame vue par la tranche (part de sa hauteur)
local SHEATH_DISTANCE = 160 -- au-delà, la nappe n'est plus dessinée (studs)
local SHEET_WAITING = UDim2.fromOffset(1, 1) -- planche en attente
local GUST_SECONDS = 0.1 -- lissage du vent : il ne tremble pas à chaque foulée
local SPRING_STEP = 1 / 120 -- pas du ressort (secondes) : stable même à 30 images par seconde

local live: { [Live]: boolean } = {}
local loop: RBXScriptConnection? = nil

-- Aura du modèle `id` ; une main gauche sans aura propre reprend celle de la paire
function BladeAura.find(id: string): BladeAuras.Aura?
	return BladeAuras.List[id] or BladeAuras.List[(id:gsub("_Left$", ""))]
end

-- Zone d'émission d'une couche dans le repère de la lame : centre et taille
function BladeAura.region(aura: BladeAuras.Aura, layer: BladeAuras.Layer, tip: number): (Vector3, Vector3)
	local low = (layer.From or BladeAuras.From) * tip
	local high = (layer.To or BladeAuras.To) * tip
	return Vector3.new(0, (low + high) / 2, (aura.Back - aura.Front) / 2),
		Vector3.new(0.3, math.max(high - low, 0.1), math.max(aura.Front + aura.Back, 0.1))
end

-- Hauteur d'une case de la nappe, en studs
function BladeAura.sheathHeight(sheath: BladeAuras.Sheath): number
	return sheath.Width * sheath.Cell[2] / sheath.Cell[1]
end

-- Repère de la nappe dans celui de la lame : +Y le long de la lame, +Z vers son dos. Pour une faux
-- (`Mount`), la lame part en travers du manche, vers le tranchant (−Z), et son dos regarde le haut du manche
function BladeAura.sheathMount(sheath: BladeAuras.Sheath): CFrame
	local mount = sheath.Mount
	if not mount then
		return CFrame.identity
	end
	return CFrame.new(0, mount.Up, 0) * CFrame.Angles(-math.pi / 2, 0, 0)
end

-- La vue en bout de lame (`End`), décrite comme une nappe d'un seul tronçon
function BladeAura.sheathEnd(sheath: BladeAuras.Sheath): BladeAuras.Sheath?
	local view = sheath.End
	if not view then
		return nil
	end
	return {
		Images = view.Images,
		Columns = view.Columns,
		Rows = view.Rows,
		Cell = view.Cell,
		Rate = sheath.Rate,
		Left = -view.Width / 2,
		Width = view.Width,
		Slices = 1,
		Overlap = 0,
		Bend = { From = 0, To = 1, Depth = 0 },
		Lag = sheath.Lag,
		MaxLag = sheath.MaxLag,
	}
end

-- Le calque de devant (`Over`), décrit comme la nappe elle-même avec ses propres planches
function BladeAura.sheathOver(sheath: BladeAuras.Sheath): BladeAuras.Sheath?
	local images = sheath.Over
	if not images then
		return nil
	end
	local copy = table.clone(sheath)
	copy.Images = images
	copy.Over = nil
	copy.End = nil
	return copy
end

-- Part de la vue en bout de lame (0 à 1) ; `facing` : alignement de la caméra avec la lame (0 à 1)
function BladeAura.sheathEndShare(sheath: BladeAuras.Sheath, facing: number): number
	local view = sheath.End
	if not view then
		return 0
	end
	local part = math.clamp((facing - view.Facing[1]) / (view.Facing[2] - view.Facing[1]), 0, 1)
	return part * part * (3 - 2 * part)
end

function BladeAura.fadeSheath(labels: { ImageLabel }, shown: number)
	for _, label in labels do
		label.ImageTransparency = 1 - shown
	end
end

-- Image de la nappe à l'instant `now` (à partir de 0). Toutes les copies d'une lame sont au même point
function BladeAura.sheathFrame(sheath: BladeAuras.Sheath, now: number): number
	return math.floor(now * sheath.Rate) % (#sheath.Images * sheath.Columns * sheath.Rows)
end

-- Réaction au geste de cette aura : celle de toutes, avec ses propres réglages par-dessus
function BladeAura.motion(aura: BladeAuras.Aura): BladeAuras.Motion
	local motion = table.clone(BladeAuras.Motion)
	for key, value in (aura.Motion or {}) :: { [string]: any } do
		(motion :: any)[key] = value
	end
	return motion
end

-- Force du geste (0 à 1) selon la vitesse du bout de la nappe (studs/s)
function BladeAura.motionForce(motion: BladeAuras.Motion, speed: number): number
	local part = math.clamp((speed - motion.Speed[1]) / (motion.Speed[2] - motion.Speed[1]), 0, 1)
	return part * part * (3 - 2 * part)
end

-- Un pas du bout de la nappe : une masse tirée par la lame (`target`), freinée, qui la dépasse un peu quand
-- elle s'arrête. À vitesse constante, elle suit avec `lag` secondes de retard
function BladeAura.springStep(
	at: Vector3,
	velocity: Vector3,
	target: Vector3,
	lag: number,
	damping: number,
	dt: number
): (Vector3, Vector3)
	local pull = 2 * damping / lag
	local steps = math.max(math.ceil(dt / math.min(SPRING_STEP, 0.5 / pull)), 1)
	local h = dt / steps
	for _ = 1, steps do
		velocity += ((target - at) * pull * pull - velocity * 2 * damping * pull) * h
		at += velocity * h
	end
	return at, velocity
end

-- Limite `index` (0 à Slices) entre deux tronçons, dans le repère de la lame : elle suit sa cambrure
function BladeAura.sheathPoint(sheath: BladeAuras.Sheath, index: number): Vector3
	local along = sheath.Left + sheath.Width * index / sheath.Slices
	local bend = sheath.Bend
	local part = math.max((along - bend.From) / (bend.To - bend.From), 0)
	return Vector3.new(0, along, bend.Depth * part ^ 2)
end

-- Part de la case montrée par un tronçon (à partir de 1) : bord gauche et largeur, en pixels
function BladeAura.sheathWindow(sheath: BladeAuras.Sheath, slice: number): (number, number)
	local step = sheath.Cell[1] / sheath.Slices
	local left = math.max((slice - 1) * step - sheath.Overlap, 0)
	return left, math.min(slice * step + sheath.Overlap, sheath.Cell[1]) - left
end

-- Débordement d'un tronçon : largeur (part de sa longueur) et décalage de son milieu (idem)
function BladeAura.sheathSpill(sheath: BladeAuras.Sheath, slice: number): (number, number)
	local step = sheath.Cell[1] / sheath.Slices
	local left, width = BladeAura.sheathWindow(sheath, slice)
	return width / step, (left + width / 2) / step - (slice - 0.5)
end

-- Faut-il retourner le dessin pour que son haut reste côté ciel (`Rise`) ou côté dos de la lame (`Spine`, `Mount`) ?
-- `up` : part de son haut tournée de ce côté (-1 à 1). Lame presque verticale : on ne change rien, sinon l'image clignoterait d'un côté à l'autre
function BladeAura.sheathFlip(sheath: BladeAuras.Sheath, flipped: boolean, up: number): boolean
	if not sheath.Rise and not sheath.Spine and not sheath.Mount then
		return false
	elseif math.abs(up) < SHEATH_TURN then
		return flipped
	end
	return up < 0
end

-- Hauteur montrée d'une nappe `Spine` (part de sa hauteur) : elle s'aplatit comme la lame quand on la voit de
-- biais, pour que le contour dessiné reste posé sur le tranchant. `up` : comme pour sheathFlip
function BladeAura.sheathTall(sheath: BladeAuras.Sheath, up: number): number
	return if sheath.Spine then math.clamp(math.abs(up), SHEATH_FLAT, 1) else 1
end

-- Images d'un tronçon : une par planche, toutes chargées d'avance, seule celle de l'instant est en grand. Les autres
-- restent affichées sur un pixel : cachées, Roblox les décharge et l'aura clignote quand leur tour revient
function BladeAura.sheathLabels(sheath: BladeAuras.Sheath, parent: Instance, slice: number): { ImageLabel }
	local labels: { ImageLabel } = {}
	local _, width = BladeAura.sheathWindow(sheath, slice)
	for index, image in sheath.Images do
		local label = Instance.new("ImageLabel")
		label.Name = `Sheath{index}`
		label.BackgroundTransparency = 1
		label.Size = SHEET_WAITING
		label.Image = image
		label.ImageRectSize = Vector2.new(width, sheath.Cell[2])
		label.Parent = parent
		table.insert(labels, label)
	end
	return labels
end

-- Montre l'image `frame` de la nappe sur le tronçon `slice` (à partir de 1), tête en bas si `flipped`
function BladeAura.showSheath(
	sheath: BladeAuras.Sheath,
	labels: { ImageLabel },
	frame: number,
	slice: number,
	flipped: boolean
)
	local perSheet = sheath.Columns * sheath.Rows
	local cell = frame % perSheet
	local left, width = BladeAura.sheathWindow(sheath, slice)
	left += cell % sheath.Columns * sheath.Cell[1]
	local top, high = cell // sheath.Columns * sheath.Cell[2], sheath.Cell[2]
	if flipped then
		top, high = top + high, -high -- hauteur négative : Roblox lit la case de bas en haut
	end
	for index, label in labels do
		local shown = index == frame // perSheet + 1
		label.Size = if shown then UDim2.fromScale(1, 1) else SHEET_WAITING
		if shown then
			label.ImageRectOffset = Vector2.new(left, top)
			label.ImageRectSize = Vector2.new(width, high)
		end
	end
end

-- Zone parcourue par les deux lumières (hauteurs basse et haute)
function BladeAura.wispSpan(wisps: BladeAuras.Wisps, tip: number): (number, number)
	return (wisps.From or BladeAuras.From) * tip, (wisps.To or BladeAuras.To) * tip
end

-- Longueur des traînées au calme (studs) : `Reach`, sinon le chemin d'une tête pendant `Tail` secondes
function BladeAura.wispLength(wisps: BladeAuras.Wisps): number
	return wisps.Reach or wisps.Radius * wisps.Turns * wisps.Tail * math.pi * 2
end

-- Place de la lumière `index` (1 ou 2) à l'instant `now`, dans le repère de la lame
function BladeAura.wispPoint(wisps: BladeAuras.Wisps, index: number, low: number, high: number, now: number): Vector3
	local cfg = BladeAuras.Wisp
	local full = math.pi * 2
	local side = (index - 1) * math.pi
	local angle = side + now * wisps.Turns * full + cfg.Drift * math.sin(now * cfg.DriftRate * full + index * 2.1)
	local breath = 0.5 + 0.5 * math.sin(now * cfg.Breath * full + index * 1.7)
	local radius = wisps.Radius * (cfg.Near + (1 - cfg.Near) * breath)
	local climb = 0.5 - 0.5 * math.cos(now * cfg.Climb * full + side)
	return Vector3.new(math.cos(angle) * radius, low + (high - low) * climb, math.sin(angle) * radius)
end

local function sequence(values: { number }): NumberSequence
	local points = {}
	for index, value in values do
		table.insert(points, NumberSequenceKeypoint.new((index - 1) / math.max(#values - 1, 1), value))
	end
	if #points == 1 then
		table.insert(points, NumberSequenceKeypoint.new(1, values[1]))
	end
	return NumberSequence.new(points)
end

local function colors(hexes: { string }): ColorSequence
	local points = {}
	for index, hex in hexes do
		table.insert(points, ColorSequenceKeypoint.new((index - 1) / math.max(#hexes - 1, 1), Color3.fromHex(hex)))
	end
	if #points == 1 then
		table.insert(points, ColorSequenceKeypoint.new(1, Color3.fromHex(hexes[1])))
	end
	return ColorSequence.new(points)
end

local function newEmitter(parent: Instance, layer: BladeAuras.Layer, hexes: { string }, rate: number): ParticleEmitter
	local texture = BladeAuras.Textures[layer.Texture]
	assert(texture, `Texture d'aura inconnue : {layer.Texture}`)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = layer.Texture
	emitter.Texture = texture
	emitter.Color = colors(hexes)
	emitter.LightEmission = layer.Emission
	emitter.LightInfluence = 0
	emitter.Rate = rate
	emitter.Lifetime = NumberRange.new(layer.Lifetime[1], layer.Lifetime[2])
	emitter.Size = sequence(layer.Size)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(math.clamp(layer.FadeIn, 0.01, 0.9), layer.Transparency),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Speed = NumberRange.new(layer.Speed[1], layer.Speed[2])
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, layer.Rise, 0)
	emitter.Rotation = if layer.Upright then NumberRange.new(0) else NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-layer.Spin, layer.Spin)
	emitter.LockedToPart = layer.Locked == true
	emitter.ZOffset = 0.15
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.Parent = parent
	return emitter
end

local function newPoint(root: BasePart, made: { Instance }): Attachment
	local point = Instance.new("Attachment")
	point.Name = "AuraWisp"
	point.Parent = root
	table.insert(made, point)
	return point
end

type Ribbon = { Width: number, Emission: number, Brightness: number, Transparency: { number } }

local function newTrail(
	low: Attachment,
	high: Attachment,
	cfg: Ribbon,
	hexes: { string },
	wisps: BladeAuras.Wisps
): Trail
	local trail = Instance.new("Trail")
	trail.Name = "AuraTrail"
	trail.Attachment0 = low
	trail.Attachment1 = high
	trail.Texture = BladeAuras.Wisp.Texture
	trail.TextureMode = Enum.TextureMode.Stretch
	trail.Lifetime = wisps.Tail
	trail.MaxLength = BladeAura.wispLength(wisps)
	trail.MinLength = 0.02
	trail.FaceCamera = true
	trail.LightInfluence = 0
	trail.LightEmission = cfg.Emission
	trail.Brightness = cfg.Brightness
	trail.Color = colors(hexes)
	trail.Transparency = sequence(cfg.Transparency)
	trail.WidthScale = sequence(BladeAuras.Wisp.Shape)
	trail.Parent = low
	return trail
end

local function newWispEmitter(parent: Attachment, hex: string, size: number, locked: boolean): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = if locked then "WispHead" else "WispDust"
	emitter.Texture = BladeAuras.Textures.Glow
	emitter.Color = colors({ hex })
	emitter.LightInfluence = 0
	emitter.LockedToPart = locked
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.ZOffset = 0.15
	emitter.Size = NumberSequence.new(size, if locked then size else 0)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, if locked then 1 else 0),
		NumberSequenceKeypoint.new(0.4, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.LightEmission = BladeAuras.Wisp.Head.Emission
	emitter.Parent = parent
	return emitter
end

-- Une lumière : tête, poussière qu'elle perd, deux traînées (lueur et fil clair), lumière portée
local function newWisp(root: BasePart, wisps: BladeAuras.Wisps, index: number, tip: number, made: { Instance })
	local cfg = BladeAuras.Wisp
	local hexes = wisps.Colors[index]
	local low, high = BladeAura.wispSpan(wisps, tip)
	local head = newPoint(root, made)
	local glow = newWispEmitter(head, hexes[2] or hexes[1], wisps.Size, true)
	local heart = newWispEmitter(head, hexes[1], wisps.Size * cfg.Head.Heart, true)
	heart.ZOffset += 0.05 -- devant la lueur
	for _, emitter in { glow, heart } do
		emitter.Rate = cfg.Head.Rate
		emitter.Lifetime = NumberRange.new(cfg.Head.Seconds)
		emitter.Speed = NumberRange.new(0)
	end
	local dust = newWispEmitter(head, hexes[1], wisps.Size * cfg.Dust.Scale, false)
	dust.Rate = cfg.Dust.Rate
	dust.Lifetime = NumberRange.new(cfg.Dust.Lifetime[1], cfg.Dust.Lifetime[2])
	dust.Speed = NumberRange.new(cfg.Dust.Speed[1], cfg.Dust.Speed[2])
	dust.Acceleration = Vector3.new(0, cfg.Dust.Rise, 0)

	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex(hexes[2] or hexes[1])
	light.Brightness = wisps.Brightness
	light.Range = wisps.Range
	light.Parent = head

	local trails: { Trail } = {}
	local edges = {}
	-- La lueur est de la couleur franche, le fil part de la couleur claire
	local deep = { hexes[2] or hexes[1], hexes[3] or hexes[2] or hexes[1] }
	for _, kind in { { Cfg = cfg.Glow, Hexes = deep }, { Cfg = cfg.Core, Hexes = { hexes[1], deep[1] } } } do
		local half = Vector3.new(0, wisps.Size * kind.Cfg.Width / 2, 0)
		local bottom, top = newPoint(root, made), newPoint(root, made)
		table.insert(edges, { At = bottom, Offset = -half })
		table.insert(edges, { At = top, Offset = half })
		table.insert(trails, newTrail(bottom, top, kind.Cfg, kind.Hexes, wisps))
	end
	local mover: Mover = {
		Head = head,
		Edges = edges,
		Wisps = wisps,
		Index = index,
		Low = low,
		High = high,
		Trails = trails,
		Length = BladeAura.wispLength(wisps),
	}
	return mover, { glow, heart, dust }, trails, light
end

local function newSlice(root: BasePart, sheath: BladeAuras.Sheath, index: number, made: { Instance }): Slice
	local length = (BladeAura.sheathPoint(sheath, index) - BladeAura.sheathPoint(sheath, index - 1)).Magnitude
	local _, width = BladeAura.sheathWindow(sheath, index)
	local wide, shift = BladeAura.sheathSpill(sheath, index)
	local card = Instance.new("Part")
	card.Name = "AuraSheath"
	card.Size = Vector3.new(length * wide, BladeAura.sheathHeight(sheath), SHEATH_DEPTH)
	card.Transparency = 1
	card.CanCollide = false
	card.CanQuery = false
	card.CanTouch = false
	card.CastShadow = false
	card.Massless = true
	card.CFrame = root.CFrame
	local weld = Instance.new("Weld")
	weld.Part0 = root
	weld.Part1 = card
	weld.Parent = card
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sheath"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(width, sheath.Cell[2])
	gui.LightInfluence = 0
	gui.MaxDistance = SHEATH_DISTANCE
	gui.Parent = card
	card.Parent = root
	table.insert(made, card)
	return { Weld = weld, Gui = gui, Labels = BladeAura.sheathLabels(sheath, gui, index), Wide = wide, Shift = shift }
end

local function newFlow(root: BasePart, sheath: BladeAuras.Sheath, motion: BladeAuras.Motion, made: { Instance }): Flow
	local slices = {}
	for index = 1, sheath.Slices do
		table.insert(slices, newSlice(root, sheath, index, made))
	end
	task.spawn(function()
		ContentProvider:PreloadAsync(slices[1].Labels)
	end)
	local ending = BladeAura.sheathEnd(sheath)
	local last = if ending then { Sheath = ending, Slice = newSlice(root, ending, 1, made) } else nil
	if last then
		BladeAura.fadeSheath(last.Slice.Labels, 0)
		task.spawn(function()
			ContentProvider:PreloadAsync(last.Slice.Labels)
		end)
	end
	local front = BladeAura.sheathOver(sheath)
	local over = if front then { Sheath = front, Slice = newSlice(root, front, 1, made) } else nil
	if over then
		task.spawn(function()
			ContentProvider:PreloadAsync(over.Slice.Labels)
		end)
	end
	return {
		Sheath = sheath,
		Mount = BladeAura.sheathMount(sheath),
		Slices = slices,
		End = last,
		Over = over,
		Share = 0,
		Frame = -1,
		Flipped = false,
		Motion = motion,
		Phase = os.clock(),
		Force = 0,
		Tip = nil,
		TipVelocity = Vector3.zero,
		Gust = Vector3.zero,
		Last = nil,
	}
end

-- Longueur d'un tronçon : elle suit l'étirement de la nappe
local function fitSlice(slice: Slice, length: number)
	local card = slice.Weld.Part1
	local wide = length * slice.Wide
	if card and math.abs(card.Size.X - wide) > 0.02 then
		card.Size = Vector3.new(wide, card.Size.Y, SHEATH_DEPTH)
	end
end

-- Carte d'un tracé de `from` à `to` (studs), face avant (−Z) vers la caméra. La droite de l'image est −X : vers
-- la pointe. nil si on la regarde pile dans l'axe
local function facing(from: Vector3, to: Vector3, shift: number, toCamera: Vector3): CFrame?
	local run = to - from
	if run.Magnitude < 1e-3 then
		return nil
	end
	local along = run.Unit
	local normal = toCamera - along * toCamera:Dot(along)
	if normal.Magnitude < 1e-3 then
		return nil
	end
	normal = normal.Unit
	return CFrame.fromMatrix(from:Lerp(to, 0.5 + shift), -along, normal:Cross(along), -normal)
end

-- Pose la nappe le long de la lame, face à la caméra. Son bout est une masse au bout d'un ressort
-- (`Lag`) : il traîne derrière la lame, la dépasse quand elle s'arrête, et l'écart grandit de la garde à
-- la pointe. `MaxLag` borne l'écart au calme ; dans une frappe il s'ouvre (Motion.Whip)
local function stepFlow(flow: Flow, root: BasePart, dt: number)
	local sheath, motion = flow.Sheath, flow.Motion
	local here = root.CFrame
	local base = here * flow.Mount
	local blade = base.UpVector
	local reach = sheath.Left + sheath.Width
	local head = base * Vector3.new(0, reach, 0)

	local last = flow.Last
	local moved = 0
	if last then
		moved = (head - (last * flow.Mount) * Vector3.new(0, reach, 0)).Magnitude
	end
	if not last or moved > motion.Jump or dt <= 0 then
		-- Première image, ou perso déplacé d'un coup : rien ne traîne à travers la carte
		flow.Tip, flow.TipVelocity, flow.Force = head, Vector3.zero, 0
		flow.Gust = Vector3.zero
		moved = 0
	else
		local force = BladeAura.motionForce(motion, moved / dt)
		flow.Force = math.max(force, flow.Force * math.exp(-dt / motion.Settle))
		flow.Gust = flow.Gust:Lerp((here.Position - last.Position) / dt, 1 - math.exp(-dt / GUST_SECONDS))
	end
	flow.Last = here

	local tip, speed = BladeAura.springStep(
		flow.Tip or head,
		flow.TipVelocity,
		head,
		sheath.Lag * motion.Weight,
		motion.Damping,
		math.min(dt, 0.1)
	)
	local open = math.max(flow.Force, math.min(flow.Gust.Magnitude / motion.WindFull, 1))
	local limit = reach * math.tan(math.rad(sheath.MaxLag * (1 + motion.Whip * open)))
	local apart = tip - head
	apart -= blade * apart:Dot(blade)
	if apart.Magnitude > limit then
		apart = apart.Unit * limit
		tip = head + apart
	end
	flow.Tip, flow.TipVelocity = tip, speed
	-- Le vent couche la matière à l'opposé du déplacement
	local blown = flow.Gust * -motion.Wind
	apart += blown - blade * blown:Dot(blade)
	if apart.Magnitude > limit then
		apart = apart.Unit * limit
	end
	local sway = apart / reach
	local stretch = 1 + motion.Stretch * flow.Force
	flow.Phase += dt * (1 + motion.Hurry * flow.Force)

	local camera = workspace.CurrentCamera
	local middle = base * BladeAura.sheathPoint(sheath, sheath.Slices / 2)
	local toCamera = if camera then camera.CFrame.Position - middle else Vector3.zAxis
	local view = if toCamera.Magnitude > 1e-3 then toCamera.Unit else Vector3.zAxis
	-- Seulement de côté à l'écran : vers la caméra, l'eau passerait devant la lame et la cacherait
	local whip = sway - view * sway:Dot(view)
	local function point(index: number): Vector3
		local at = BladeAura.sheathPoint(sheath, index)
		return base * Vector3.new(at.X, at.Y * stretch, at.Z) + whip * (at.Y ^ 2 / reach) - view * SHEATH_BEHIND
	end

	local from = point(0)
	for index, slice in flow.Slices do
		local to = point(index)
		local card = facing(from, to, slice.Shift, toCamera)
		if card then
			slice.Weld.C0 = here:ToObjectSpace(card)
			fitSlice(slice, (to - from).Magnitude)
		end
		from = to
	end

	local over = flow.Over
	if over then
		-- Même carte que la nappe, avancée vers la caméra : elle passe devant la lame
		local lift = view * (SHEATH_BEHIND + SHEATH_FRONT)
		local first, final = point(0) + lift, point(sheath.Slices) + lift
		local card = facing(first, final, over.Slice.Shift, toCamera)
		if card then
			over.Slice.Weld.C0 = here:ToObjectSpace(card)
			fitSlice(over.Slice, (final - first).Magnitude)
		end
	end

	local ending, cfg = flow.End, sheath.End
	if ending and cfg then
		-- Debout sur la lame, face à la caméra, son haut du côté du dos
		local tall = base.ZVector
		local normal = toCamera - tall * toCamera:Dot(tall)
		if normal.Magnitude > 1e-3 then
			normal = normal.Unit
			local card = CFrame.fromMatrix(base * Vector3.new(0, cfg.At, 0), normal:Cross(tall), tall, -normal)
			ending.Slice.Weld.C0 = here:ToObjectSpace(card)
		end
		local share = BladeAura.sheathEndShare(sheath, math.abs(view:Dot(blade)))
		if share ~= flow.Share then
			flow.Share = share
			BladeAura.fadeSheath(ending.Slice.Labels, share)
			for _, slice in flow.Slices do
				BladeAura.fadeSheath(slice.Labels, 1 - share)
			end
		end
	end

	local up = view:Cross(blade)
	local skyward = if sheath.Mount or sheath.Spine then base.ZVector else Vector3.yAxis
	local rise = if up.Magnitude > 1e-3 then up.Unit:Dot(skyward) else 0
	local flipped = BladeAura.sheathFlip(sheath, flow.Flipped, rise)
	if sheath.Spine then
		local height = BladeAura.sheathHeight(sheath) * BladeAura.sheathTall(sheath, rise)
		for _, slice in flow.Slices do
			local card = slice.Weld.Part1
			if card and math.abs(card.Size.Y - height) > 0.02 then
				card.Size = Vector3.new(card.Size.X, height, SHEATH_DEPTH)
			end
		end
	end
	local frame = BladeAura.sheathFrame(sheath, flow.Phase)
	if frame ~= flow.Frame or flipped ~= flow.Flipped then
		flow.Frame, flow.Flipped = frame, flipped
		for index, slice in flow.Slices do
			BladeAura.showSheath(sheath, slice.Labels, frame, index, flipped)
		end
		if ending then
			BladeAura.showSheath(ending.Sheath, ending.Slice.Labels, frame, 1, false)
		end
		if over then
			BladeAura.showSheath(over.Sheath, over.Slice.Labels, frame, 1, flipped)
		end
	end
end

local function run()
	if loop then
		return
	end
	loop = RunService.PreRender:Connect(function(dt: number)
		local now = os.clock()
		for item in live do
			if not item.Root:IsDescendantOf(game) then
				live[item] = nil
				continue
			end
			for _, mover in item.Movers do
				local at = BladeAura.wispPoint(mover.Wisps, mover.Index, mover.Low, mover.High, now)
				mover.Head.Position = at
				for _, edge in mover.Edges do
					edge.At.Position = at + edge.Offset
				end
			end
			local flow = item.Flow
			if flow then
				stepFlow(flow, item.Root, dt)
				for _, mover in item.Movers do
					local short = math.min(flow.Motion.WispReach, mover.Length)
					for _, trail in mover.Trails do
						trail.MaxLength = mover.Length + (short - mover.Length) * flow.Force
					end
				end
			end
			local light = item.Light
			if light then
				local beat = if item.Pulse > 0 then 0.75 + 0.25 * math.sin(now * item.Pulse * math.pi * 2) else 1
				local flare = if flow then 1 + flow.Motion.Flare * flow.Force else 1 -- elle éclaire plus dans la frappe
				light.Brightness = item.Brightness * beat * flare
			end
		end
		if next(live) == nil and loop then
			loop:Disconnect()
			loop = nil
		end
	end)
end

-- Pose l'aura du modèle `id` sur `root` (pièce posée au pivot de la lame) ; `tip` : hauteur de la
-- pointe. nil si cette lame n'a pas d'aura
-- `fight` : en main pour frapper ou lancer ; certaines nappes s'éteignent (BladeAuras.Quiet)
function BladeAura.attach(root: BasePart, id: string, tip: number, fight: boolean?): Handle?
	local aura = BladeAura.find(id)
	if not aura then
		return nil
	end
	if fight and BladeAuras.Quiet[id] then
		aura = table.clone(aura)
		aura.Sheath = nil
	end
	local made: { Instance } = {}
	local emitters: { ParticleEmitter } = {}
	local trails: { Trail } = {}
	local wispLights: { PointLight } = {}
	local movers: { Mover } = {}
	for _, layer in aura.Layers do
		local center, size = BladeAura.region(aura, layer, tip)
		local box = Instance.new("Part")
		box.Name = "AuraBox"
		box.Size = size
		box.Transparency = 1
		box.CanCollide = false
		box.CanQuery = false
		box.CanTouch = false
		box.CastShadow = false
		box.Massless = true
		box.CFrame = root.CFrame * CFrame.new(center)
		local weld = Instance.new("Weld")
		weld.Part0 = root
		weld.Part1 = box
		weld.C0 = CFrame.new(center)
		weld.Parent = box
		box.Parent = root
		table.insert(made, box)
		if layer.Mix then
			-- Une couleur par particule : un émetteur par couleur
			for _, hex in layer.Color do
				table.insert(emitters, newEmitter(box, layer, { hex }, layer.Rate / #layer.Color))
			end
		else
			table.insert(emitters, newEmitter(box, layer, layer.Color, layer.Rate))
		end
	end
	local wisps = aura.Wisps
	if wisps then
		for index = 1, #wisps.Colors do
			local mover, glows, ribbons, lit = newWisp(root, wisps, index, tip, made)
			table.insert(movers, mover)
			table.move(glows, 1, #glows, #emitters + 1, emitters)
			table.move(ribbons, 1, #ribbons, #trails + 1, trails)
			table.insert(wispLights, lit)
		end
	end

	local flow = if aura.Sheath then newFlow(root, aura.Sheath, BladeAura.motion(aura), made) else nil

	local light: PointLight? = nil
	local shine = aura.Light
	if shine then
		local at = Instance.new("Attachment")
		at.Name = "AuraLight"
		at.Position = Vector3.new(0, tip * 0.6, 0)
		at.Parent = root
		table.insert(made, at)
		local point = Instance.new("PointLight")
		point.Color = Color3.fromHex(shine.Color)
		point.Brightness = shine.Brightness
		point.Range = shine.Range
		point.Parent = at
		light = point
	end

	local item: Live = {
		Root = root,
		Movers = movers,
		Flow = flow,
		Light = light,
		Brightness = if shine then shine.Brightness else 0,
		Pulse = if shine then shine.Pulse or 0 else 0,
	}
	live[item] = true
	run()

	local handle = {} :: Handle
	function handle:SetVisible(on: boolean, clean: boolean?)
		for _, emitter in emitters do
			emitter.Enabled = on
			if clean and not on then
				emitter:Clear()
			end
		end
		for _, trail in trails do
			trail.Enabled = on
			if clean and not on then
				trail:Clear()
			end
		end
		for _, lit in wispLights do
			lit.Enabled = on
		end
		if flow then
			for _, slice in flow.Slices do
				slice.Gui.Enabled = on
			end
			if flow.End then
				flow.End.Slice.Gui.Enabled = on
			end
			if flow.Over then
				flow.Over.Slice.Gui.Enabled = on
			end
		end
		if light then
			light.Enabled = on
		end
	end
	function handle:Destroy()
		live[item] = nil
		for _, instance in made do
			instance:Destroy()
		end
	end
	return handle
end

return BladeAura
