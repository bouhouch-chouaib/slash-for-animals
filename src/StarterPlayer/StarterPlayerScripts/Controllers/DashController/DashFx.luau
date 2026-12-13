--!strict
-- Effets du décollage Sniper (Config/DashConfig) : sol qui éclate (dalles, fissures, débris, poussière),
-- ondes de choc, filaments de vent autour du torse. Tout est local et se range tout seul.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Choreo = require(ReplicatedStorage.Config.Choreo)
local DashConfig = require(ReplicatedStorage.Config.DashConfig)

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

local function dust(ground: Vector3)
	local cfg = DashConfig.Dust
	local part = ghost("DashDust", Vector3.new(cfg.Ring, 0.2, cfg.Ring))
	part.Transparency = 1
	part.CFrame = CFrame.new(ground + Vector3.new(0, 0.4, 0))
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = DashConfig.Textures.Dust
	emitter.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
	emitter.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	emitter.Color = ColorSequence.new(Color3.fromHex(cfg.Color))
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(cfg.Lifetime[1], cfg.Lifetime[2])
	emitter.Speed = NumberRange.new(cfg.Speed[1], cfg.Speed[2])
	emitter.Drag = cfg.Drag
	emitter.Size = NumberSequence.new(cfg.Size[1], cfg.Size[2])
	emitter.Rotation = NumberRange.new(-25, 25)
	emitter.Transparency = NumberSequence.new(cfg.Transparency)
	emitter.LightInfluence = 0.6
	-- En couronne, au ras du sol
	emitter.Shape = Enum.ParticleEmitterShape.Cylinder
	emitter.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Parent = part
	part.Parent = Workspace
	emitter:Emit(cfg.Count)
	Debris:AddItem(part, cfg.Lifetime[2] + 0.2)
end

-- Le sol éclate sous le perso. `ground` : le sol, au milieu de ses appuis
function DashFx.shatter(ground: Vector3, character: Model)
	local cfg = DashConfig.Crater
	local folder = Instance.new("Folder")
	folder.Name = "DashCrater"
	folder.Parent = Workspace
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, folder }

	-- Fissures peintes
	local paint = ghost("Cracks", Vector3.new(cfg.CrackSize, 0.05, cfg.CrackSize))
	paint.CFrame = CFrame.new(ground + Vector3.new(0, 0.04, 0)) * CFrame.Angles(0, between({ 0, math.pi * 2 }), 0)
	local decals = picture(paint, { Enum.NormalId.Top }, DashConfig.Textures.Cracks, cfg.CrackColor, 0)
	paint.Parent = folder

	local gone = cfg.StaySeconds + cfg.SinkSeconds
	local turn = rng:NextNumber() * math.pi * 2
	for index = 1, cfg.Slabs do
		local angle = turn + (index + rng:NextNumber(-0.25, 0.25)) / cfg.Slabs * math.pi * 2
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local spot = ground + out * cfg.Radius * rng:NextNumber(0.85, 1.15)
		local hit = Workspace:Raycast(spot + Vector3.yAxis * 2, -Vector3.yAxis * (2 + STEP), params)
		if not hit then
			continue -- au-dessus du vide (bord du canyon)
		end
		local width, depth = between(cfg.Width), between(cfg.Depth)
		local soil = ghost("Slab", Vector3.new(width, cfg.Thickness, depth))
		soil.Color = Color3.fromHex(cfg.Soil[rng:NextInteger(1, #cfg.Soil)])
		soil.CastShadow = true
		local top = ghost("SlabTop", Vector3.new(width + 0.06, cfg.TopThickness, depth + 0.06))
		top.Color = hit.Instance.Color
		-- Le bord extérieur se lève, comme un pétale
		local placed = CFrame.lookAt(hit.Position, hit.Position + out)
			* CFrame.new(0, between(cfg.Rise), 0)
			* CFrame.Angles(math.rad(between(cfg.Tilt)), rng:NextNumber(-0.3, 0.3), rng:NextNumber(-0.2, 0.2))
			* CFrame.new(0, -cfg.Thickness / 2, 0)
		local lid = CFrame.new(0, (cfg.Thickness + cfg.TopThickness) / 2, 0)
		local below = CFrame.new(0, -cfg.Thickness - 1, 0)
		for part, offset in { [soil] = CFrame.identity, [top] = lid } do
			part.CFrame = below * placed * offset
			part.Parent = folder
			tween(part, cfg.RiseSeconds, { CFrame = placed * offset }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			task.delay(cfg.StaySeconds, function()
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
	task.delay(cfg.StaySeconds, function()
		for _, decal in decals do
			tween(decal, cfg.SinkSeconds, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end)
	Debris:AddItem(folder, gone + 0.1)

	-- Éclats de terre et de sol qui giclent
	local bits = cfg.Debris
	local under = Workspace:Raycast(ground + Vector3.yAxis * 2, -Vector3.yAxis * (2 + STEP), params)
	for index = 1, bits.Count do
		local bit = ghost("Bit", Vector3.one * between(bits.Size))
		bit.Anchored = false
		bit.Color = if under and index % 3 == 0
			then under.Instance.Color
			else Color3.fromHex(cfg.Soil[rng:NextInteger(1, #cfg.Soil)])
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
	dust(ground)
end

-- Ondes de choc : au sol, et dans l'axe du départ (`dir`, unitaire)
function DashFx.shockwave(ground: Vector3, body: Vector3, dir: Vector3)
	local cfg = DashConfig.Shockwave
	local function wave(
		at: CFrame,
		ring: { From: number, To: number, Seconds: number },
		faces: { Enum.NormalId },
		flat: boolean
	)
		local function size(d: number): Vector3
			return if flat then Vector3.new(d, 0.05, d) else Vector3.new(d, d, 0.05)
		end
		local part = ghost("DashWave", size(ring.From))
		part.CFrame = at
		local decals = picture(part, faces, DashConfig.Textures.Ring, cfg.Color, cfg.Transparency)
		part.Parent = Workspace
		tween(part, ring.Seconds, { Size = size(ring.To) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		for _, decal in decals do
			tween(decal, ring.Seconds, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
		Debris:AddItem(part, ring.Seconds + 0.1)
	end
	wave(
		CFrame.new(ground + Vector3.yAxis * 0.5) * CFrame.Angles(0, rng:NextNumber() * 6, 0),
		cfg.Ground,
		{ Enum.NormalId.Top, Enum.NormalId.Bottom },
		true
	)
	local at = body + dir * cfg.Air.Ahead
	wave(
		CFrame.lookAt(at, at + dir) * CFrame.Angles(0, 0, rng:NextNumber() * 6),
		cfg.Air,
		{ Enum.NormalId.Front, Enum.NormalId.Back },
		false
	)
end

-- Cône de vent : des filaments tendus du nez vers l'arrière, qui tournent autour de l'axe du vol
function DashFx.wind(): Wind
	local cfg = DashConfig.Wind
	local part = ghost("DashWind", Vector3.one * 0.2)
	part.Transparency = 1
	local beams: { Beam } = {}
	for index = 1, cfg.Streaks do
		local angle = (index + rng:NextNumber(-0.3, 0.3)) / cfg.Streaks * math.pi * 2
		local out = Vector3.new(math.cos(angle), math.sin(angle), 0)
		local nose = Instance.new("Attachment")
		nose.Position = out * cfg.NoseRadius - Vector3.zAxis * cfg.Nose
		nose.Axis = out
		nose.Parent = part
		local tail = Instance.new("Attachment")
		tail.Position = out * cfg.TailRadius * rng:NextNumber(0.75, 1.1)
			+ Vector3.zAxis * (cfg.Length * rng:NextNumber(0.6, 1) - cfg.Nose)
		tail.Axis = Vector3.zAxis
		tail.Parent = part
		local beam = Instance.new("Beam")
		beam.Attachment0 = nose
		beam.Attachment1 = tail
		beam.CurveSize0 = cfg.TailRadius * cfg.Curve
		beam.CurveSize1 = cfg.Length * cfg.Curve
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

	local spin = 0
	local last: Vector3? = nil
	local shown, from, goal = 1, 1, cfg.Transparency -- transparence des filaments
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
