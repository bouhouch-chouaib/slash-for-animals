--!strict
-- Effets du décollage Sniper : sol qui éclate (couronnes de dalles, fissures, débris, éclats qui flottent,
-- poussière), ondes de choc, filaments de vent autour du torse. Dosage par palier : Config/DashTiers ;
-- matières : Config/DashConfig. Lumières : DashLights. Tout est local et se range tout seul.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Choreo = require(ReplicatedStorage.Config.Choreo)
local DashConfig = require(ReplicatedStorage.Config.DashConfig)
local DashTiers = require(ReplicatedStorage.Config.DashTiers)

local FLOAT_SECONDS = 0.7 -- les éclats suspendus, une fois soufflés
local EDGE_STEP = 0.5 -- précision du bord du canyon (studs)
local LOW = 0.35 -- part de leur relief que gardent les dalles côté caméra
local STEP = 1.2 -- plus haut ou plus bas que ça sous le perso (studs), ce n'est plus le même sol

export type Wind = {
	Update: (self: Wind, position: Vector3, velocity: Vector3, dt: number) -> (),
	Fade: (self: Wind, transparency: number, seconds: number) -> (),
	Destroy: (self: Wind) -> (),
}

local DashFx = {}

local rng = Random.new()

local function between(pair: { number }): number
	return rng:NextNumber(pair[1], pair[2])
end

local function ghost(name: string, size: Vector3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	return part
end

local function tween(
	item: Instance,
	seconds: number,
	goal: { [string]: any },
	style: Enum.EasingStyle,
	out: Enum.EasingDirection
)
	TweenService:Create(item, TweenInfo.new(seconds, style, out), goal):Play()
end

-- Image à plat sur une ou deux faces d'une pièce invisible
local function picture(part: BasePart, faces: { Enum.NormalId }, texture: string, color: string, transparency: number)
	part.Transparency = 1
	local decals = {}
	for _, face in faces do
		local decal = Instance.new("Decal")
		decal.Face = face
		decal.Texture = texture
		decal.Color3 = Color3.fromHex(color)
		decal.Transparency = transparency
		decal.Parent = part
		table.insert(decals, decal)
	end
	return decals
end

local function soilColor(): Color3
	local soil = DashConfig.Crater.Soil
	return Color3.fromHex(soil[rng:NextInteger(1, #soil)])
end

local function ignore(character: Model): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	return params
end

-- Le sol sous `spot`, s'il est à peu près à la même hauteur (sinon : le vide, au bord du canyon)
local function floorAt(spot: Vector3, params: RaycastParams): RaycastResult?
	return Workspace:Raycast(spot + Vector3.yAxis * 2, -Vector3.yAxis * (2 + STEP), params)
end

-- `out` est-il entre la caméra et le perso ?
local function inView(out: Vector3, side: Vector3): boolean
	return out:Dot(side) > math.cos(math.rad(DashConfig.Crater.Clear))
end

function DashFx.dust(ground: Vector3, dust: { Count: number, Ring: number, Size: { number }, Speed: { number } })
	local cfg = DashConfig.Dust
	local part = ghost("DashDust", Vector3.new(dust.Ring, 0.2, dust.Ring))
	part.Transparency = 1
	part.CFrame = CFrame.new(ground + Vector3.new(0, 0.4, 0))
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = DashConfig.Textures.Dust
	emitter.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
	emitter.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	emitter.Color = ColorSequence.new(Color3.fromHex(cfg.Color))
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(cfg.Lifetime[1], cfg.Lifetime[2])
	emitter.Speed = NumberRange.new(dust.Speed[1], dust.Speed[2])
	emitter.Drag = cfg.Drag
	emitter.Size = NumberSequence.new(dust.Size[1], dust.Size[2])
	emitter.Rotation = NumberRange.new(-25, 25)
	emitter.Transparency = NumberSequence.new(cfg.Transparency)
	emitter.LightInfluence = 0.6
	-- En couronne, au ras du sol : le perso reste visible au milieu
	emitter.Shape = Enum.ParticleEmitterShape.Cylinder
	emitter.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Parent = part
	part.Parent = Workspace
	emitter:Emit(dust.Count)
	Debris:AddItem(part, cfg.Lifetime[2] + 0.2)
end

-- Fissures peintes qui courent sur le sol (et le fond du trou), coupées net au bord du canyon.
-- `dir` : vers le couloir ; `tint` : lumière au fond des fissures
function DashFx.cracks(
	ground: Vector3,
	dir: Vector3,
	cracks: { Size: number, GrowSeconds: number, Glow: number, Pit: number },
	stay: number,
	tint: Color3,
	character: Model
)
	local cfg = DashConfig.Crater
	local params = ignore(character)
	local half = cracks.Size / 2
	local ahead = 0
	while ahead < half and floorAt(ground + dir * (ahead + EDGE_STEP), params) do
		ahead += EDGE_STEP
	end
	ahead = math.min(ahead, half)

	-- Plaque invisible dont le haut porte l'image : face du dessus, X à droite, -Z vers le couloir
	local paint = ghost("DashCracks", Vector3.new(cracks.Size, 0.05, half + ahead))
	paint.Transparency = 1
	local middle = ground + dir * (ahead - half) / 2 + Vector3.yAxis * 0.05
	paint.CFrame = CFrame.lookAt(middle, middle + dir)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = cfg.PixelsPerStud
	gui.ClipsDescendants = true
	gui.LightInfluence = 0
	gui.Brightness = 1 + (cfg.GlowBrightness - 1) * cracks.Glow
	gui.Parent = paint

	local images: { ImageLabel } = {}
	local function image(texture: string, color: Color3, size: number, transparency: number, seconds: number)
		local label = Instance.new("ImageLabel")
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, ahead / (half + ahead))
		label.Image = texture
		label.ImageColor3 = color
		label.ImageTransparency = transparency
		label.ZIndex = #images + 1
		local pixels = size * cfg.PixelsPerStud
		label.Size = UDim2.fromOffset(pixels * 0.25, pixels * 0.25)
		label.Parent = gui
		tween(
			label,
			seconds,
			{ Size = UDim2.fromOffset(pixels, pixels) },
			Enum.EasingStyle.Quart,
			Enum.EasingDirection.Out
		)
		table.insert(images, label)
	end
	local textures = DashConfig.Textures
	image(textures.Cracks, Color3.fromHex(cfg.CrackColor), cracks.Size, 0, cracks.GrowSeconds)
	if cracks.Glow > 0 then
		image(textures.Cracks, tint, cracks.Size * 0.8, 1 - cracks.Glow, cracks.GrowSeconds * 1.3)
	end
	if cracks.Pit > 0 then
		image(textures.Pit, Color3.fromHex(cfg.PitColor), cracks.Pit, 0, cracks.GrowSeconds)
	end
	paint.Parent = Workspace
	task.delay(stay, function()
		for _, label in images do
			tween(label, cfg.SinkSeconds, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end)
	Debris:AddItem(paint, stay + cfg.SinkSeconds + 0.1)
end

-- Une couronne de dalles se soulève ; `side` : côté caméra, où elles restent presque à plat
function DashFx.ring(ground: Vector3, ring: DashTiers.Ring, stay: number, side: Vector3, character: Model)
	local cfg = DashConfig.Crater
	local folder = Instance.new("Folder")
	folder.Name = "DashCrater"
	folder.Parent = Workspace
	local params = ignore(character)
	local turn = rng:NextNumber() * math.pi * 2
	for index = 1, ring.Slabs do
		local angle = turn + (index + rng:NextNumber(-0.25, 0.25)) / ring.Slabs * math.pi * 2
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local hit = floorAt(ground + out * ring.Radius * rng:NextNumber(0.85, 1.15), params)
		if not hit then
			continue -- au-dessus du vide
		end
		local low = if inView(out, side) then LOW else 1
		local width, depth = between(ring.Width), between(ring.Depth)
		local soil = ghost("Slab", Vector3.new(width, ring.Thickness, depth))
		soil.Color = soilColor()
		soil.CastShadow = true
		local top = ghost("SlabTop", Vector3.new(width + 0.06, cfg.TopThickness, depth + 0.06))
		top.Color = hit.Instance.Color
		-- Le bord extérieur se lève, comme un pétale
		local placed = CFrame.lookAt(hit.Position, hit.Position + out)
			* CFrame.new(0, between(ring.Rise) * low, 0)
			* CFrame.Angles(math.rad(between(ring.Tilt) * low), rng:NextNumber(-0.3, 0.3), rng:NextNumber(-0.2, 0.2))
			* CFrame.new(0, -ring.Thickness / 2, 0)
		local lid = CFrame.new(0, (ring.Thickness + cfg.TopThickness) / 2, 0)
		local below = CFrame.new(0, -ring.Thickness - depth, 0)
		for part, offset in { [soil] = CFrame.identity, [top] = lid } do
			part.CFrame = below * placed * offset
			part.Parent = folder
			tween(part, cfg.RiseSeconds, { CFrame = placed * offset }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			task.delay(stay, function()
				tween(
					part,
					cfg.SinkSeconds,
					{ CFrame = below * placed * offset },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
			end)
		end
	end
	Debris:AddItem(folder, stay + cfg.SinkSeconds + 0.1)
end

-- Éclats de terre et de sol qui giclent
function DashFx.bits(
	ground: Vector3,
	bits: { Count: number, Size: { number }, Speed: { number }, Seconds: number },
	character: Model
)
	local under = floorAt(ground, ignore(character))
	for index = 1, bits.Count do
		local bit = ghost("DashBit", Vector3.one * between(bits.Size))
		bit.Anchored = false
		bit.Color = if under and index % 3 == 0 then under.Instance.Color else soilColor()
		local angle = rng:NextNumber() * math.pi * 2
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		bit.CFrame = CFrame.new(ground + out * rng:NextNumber(0.5, 2) + Vector3.yAxis * 0.5)
			* CFrame.Angles(rng:NextNumber() * 6, rng:NextNumber() * 6, 0)
		bit.Parent = Workspace
		bit.AssemblyLinearVelocity = (out + Vector3.yAxis * rng:NextNumber(0.8, 2.2)).Unit * between(bits.Speed)
		bit.AssemblyAngularVelocity = rng:NextUnitVector() * 20
		tween(bit, bits.Seconds, { Size = Vector3.one * 0.05 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		Debris:AddItem(bit, bits.Seconds)
	end
end

-- Éclats arrachés au sol qui restent suspendus autour de lui, jusqu'à l'appel de la fonction rendue :
-- soufflés en arrière (`dir`, sens du départ), ou simplement retirés (nil)
function DashFx.float(
	ground: Vector3,
	float: { Count: number, Size: { number }, Radius: { number }, Height: { number } },
	side: Vector3
): (dir: Vector3?) -> ()
	local cfg = DashConfig.Crater
	local chunks: { Part } = {}
	for _ = 1, float.Count do
		local size = between(float.Size)
		local chunk =
			ghost("DashChunk", Vector3.new(size, size * rng:NextNumber(0.6, 1), size * rng:NextNumber(0.6, 1)))
		chunk.Color = soilColor()
		chunk.CastShadow = true
		local angle = rng:NextNumber() * math.pi * 2
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		if inView(out, side) then
			out = -out
		end
		local from = CFrame.new(ground + out * between(float.Radius) - Vector3.yAxis * size)
			* CFrame.Angles(rng:NextNumber() * 6, rng:NextNumber() * 6, 0)
		chunk.CFrame = from
		chunk.Parent = Workspace
		tween(chunk, cfg.FloatRise * rng:NextNumber(0.8, 1.4), {
			CFrame = (from + Vector3.yAxis * (between(float.Height) + size))
				* CFrame.Angles(rng:NextNumber() * 2, rng:NextNumber() * 2, 0),
		}, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		table.insert(chunks, chunk)
	end
	return function(dir: Vector3?)
		for _, chunk in chunks do
			if not dir then
				chunk:Destroy()
				continue
			end
			local out = chunk.Position - ground
			local way = (Vector3.new(out.X, 0, out.Z).Unit - dir * 1.2 + Vector3.yAxis * rng:NextNumber(0.1, 0.9)).Unit
			local speed = between(cfg.FloatSpeed)
			tween(chunk, FLOAT_SECONDS, {
				CFrame = (chunk.CFrame + way * speed * FLOAT_SECONDS) * CFrame.Angles(rng:NextNumber() * 9, 3, 0),
				Size = chunk.Size * 0.2,
			}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			Debris:AddItem(chunk, FLOAT_SECONDS)
		end
		table.clear(chunks)
	end
end

-- Ondes de choc : au sol, ou traversées par le joueur dans l'axe du départ (`dir`, unitaire)
function DashFx.waves(waves: { DashTiers.Wave }, ground: Vector3, body: Vector3, dir: Vector3)
	local cfg = DashConfig.Shockwave
	for _, ring in waves do
		local flat = ring.On == "Ground"
		local function size(d: number): Vector3
			return if flat then Vector3.new(d, 0.05, d) else Vector3.new(d, d, 0.05)
		end
		local turn = rng:NextNumber() * 6
		local at = body + dir * ring.Ahead
		local part = ghost("DashWave", size(ring.From))
		part.CFrame = if flat
			then CFrame.new(ground + Vector3.yAxis * 0.5) * CFrame.Angles(0, turn, 0)
			else CFrame.lookAt(at, at + dir) * CFrame.Angles(0, 0, turn)
		local faces = if flat
			then { Enum.NormalId.Top, Enum.NormalId.Bottom }
			else { Enum.NormalId.Front, Enum.NormalId.Back }
		task.delay(ring.Delay, function()
			local decals = picture(part, faces, DashConfig.Textures.Ring, cfg.Color, cfg.Transparency)
			part.Parent = Workspace
			tween(part, ring.Seconds, { Size = size(ring.To) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			for _, decal in decals do
				tween(decal, ring.Seconds, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end
			Debris:AddItem(part, ring.Seconds + 0.1)
		end)
	end
end

-- Cône de vent : des filaments tendus du nez vers l'arrière, qui tournent autour de l'axe du vol
-- Aux grands paliers, des anneaux volent avec lui (cône de Mach)
function DashFx.wind(tier: DashTiers.Tier): Wind
	local cfg, look = DashConfig.Wind, tier.Wind
	local part = ghost("DashWind", Vector3.one * 0.2)
	part.Transparency = 1
	local beams: { Beam } = {}
	for index = 1, look.Streaks do
		local angle = (index + rng:NextNumber(-0.3, 0.3)) / look.Streaks * math.pi * 2
		local out = Vector3.new(math.cos(angle), math.sin(angle), 0)
		local nose = Instance.new("Attachment")
		nose.Position = out * cfg.NoseRadius - Vector3.zAxis * cfg.Nose
		nose.Axis = out
		nose.Parent = part
		local tail = Instance.new("Attachment")
		tail.Position = out * look.TailRadius * rng:NextNumber(0.75, 1.1)
			+ Vector3.zAxis * (look.Length * rng:NextNumber(0.6, 1) - cfg.Nose)
		tail.Axis = Vector3.zAxis
		tail.Parent = part
		local beam = Instance.new("Beam")
		beam.Attachment0 = nose
		beam.Attachment1 = tail
		beam.CurveSize0 = look.TailRadius * cfg.Curve
		beam.CurveSize1 = look.Length * cfg.Curve
		beam.Segments = 12
		beam.Width0 = cfg.Width[1]
		beam.Width1 = cfg.Width[2]
		beam.FaceCamera = true
		beam.Texture = Choreo.FxTextures.DashGlow
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureSpeed = 0
		beam.Color = ColorSequence.new(Color3.fromHex(cfg.Color))
		beam.LightEmission = 0.6
		beam.LightInfluence = 0
		beam.Transparency = NumberSequence.new(1)
		beam.Parent = part
		table.insert(beams, beam)
	end

	local rings: { { Part: Part, Back: number, Decals: { Decal }, Transparency: number } } = {}
	for _, ring in tier.Cone do
		local disc = ghost("DashCone", Vector3.new(ring.Size, ring.Size, 0.05))
		table.insert(rings, {
			Part = disc,
			Back = ring.Back,
			Decals = picture(disc, { Enum.NormalId.Front, Enum.NormalId.Back }, DashConfig.Textures.Ring, cfg.Color, 1),
			Transparency = ring.Transparency,
		})
	end

	local spin = 0
	local last: Vector3? = nil
	local shown, from, goal = 1, 1, look.Transparency -- transparence des filaments
	local elapsed, duration = 0, cfg.FadeIn
	local wind = {} :: Wind
	function wind:Update(position: Vector3, velocity: Vector3, dt: number)
		elapsed += dt
		shown = from + (goal - from) * math.clamp(elapsed / duration, 0, 1)
		-- Il ralentit, la caméra arrive sur lui : plus de vent
		local speed = if last and dt > 0 then (position - last).Magnitude / dt else cfg.FullSpeed
		last = position
		local seen = 1 - (1 - shown) * math.clamp(speed / cfg.FullSpeed, 0, 1)
		spin += math.rad(cfg.Spin) * dt
		if velocity.Magnitude > 1 then
			part.CFrame = CFrame.lookAt(position, position + velocity) * CFrame.Angles(0, 0, spin)
		end
		if not part.Parent then
			part.Parent = Workspace
		end
		local fade = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.15, seen),
			NumberSequenceKeypoint.new(0.6, seen),
			NumberSequenceKeypoint.new(1, 1),
		})
		for _, beam in beams do
			beam.Transparency = fade
		end
		local full = (1 - seen) / math.max(1 - look.Transparency, 0.01) -- 1 : le vent est à fond
		for index, ring in rings do
			if velocity.Magnitude > 1 then
				ring.Part.CFrame = CFrame.lookAt(position, position + velocity)
					* CFrame.new(0, 0, ring.Back)
					* CFrame.Angles(0, 0, spin * (if index % 2 == 0 then -1.6 else 1.6))
			end
			ring.Part.Parent = part
			for _, decal in ring.Decals do
				decal.Transparency = 1 - (1 - ring.Transparency) * math.clamp(full, 0, 1)
			end
		end
	end
	function wind:Fade(transparency: number, seconds: number)
		from, goal, elapsed, duration = shown, transparency, 0, math.max(seconds, 0.01)
	end
	function wind:Destroy()
		part:Destroy()
	end
	return wind
end

return DashFx
