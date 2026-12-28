--!strict
-- Vol de la vraie lame en mode Lancer (Config/LancerTiers, Flight) : elle quitte la main, traverse le couloir en
-- plusieurs plans, avec sa traînée, ses anneaux et le sol qui se soulève derrière elle. ThrowController donne le
-- temps et les points ; ici on place la lame, la caméra et les effets. Local, rangé par Destroy.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BladeAuras = require(ReplicatedStorage.Config.BladeAuras)
local Choreo = require(ReplicatedStorage.Config.Choreo)
local LancerTiers = require(ReplicatedStorage.Config.LancerTiers)
local Launch = require(ReplicatedStorage.Config.Launch)
local Throws = require(ReplicatedStorage.Config.Throws)
local World = require(ReplicatedStorage.Config.World)
local Zones = require(ReplicatedStorage.Config.Zones)
local BladeAssets = require(ReplicatedStorage.Shared.BladeAssets)
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)
local CameraShake = require(script.Parent.Parent.CameraShake)
local DashFx = require(script.Parent.Parent.DashController.DashFx)
local HeldBlade = require(script.Parent.Parent.TrainingController.Blade)
local BladeAuraFx = require(script.Parent.BladeAuraFx)
local Manga = require(script.Parent.Parent.CinematicController.ThrowScene.Manga)

local UP = Vector3.yAxis
local WHITE = Color3.new(1, 1, 1)
local RUMBLE_RATE = 18
local FOV_BACK = 4 -- le coup de champ d'un biome retombe à cette vitesse (par seconde)
local WAKE_ABOVE = 4 -- elle ne soulève rien plus haut que ça au-dessus du couloir (studs)
local CROSS_AHEAD = 10 -- l'onde d'un biome s'ouvre un peu devant la lame (studs)
local PAIR_GAP = 1.6 -- écart entre deux lames jumelles en vol (studs, × leur taille)

export type Params = {
	Camera: Camera,
	Gui: Instance,
	Character: Model,
	Held: HeldBlade.Handle,
	BladeId: string,
	Tint: Color3,
	Tier: LancerTiers.Tier,
	OnZone: (index: number) -> (), -- elle entre dans ce biome
}
export type BladeFlight = {
	Charge: (self: BladeFlight, seconds: number) -> (), -- le geste commence : l'aura s'allume autour de la lame en main
	-- La lame quitte la main : trajet jusqu'à `goal` ; `lane` : hauteur du sol du canyon
	Throw: (self: BladeFlight, goal: Vector3, lane: number) -> (),
	Unleash: (self: BladeFlight) -> (), -- l'image d'impact est finie : elle s'arrache
	Creep: (self: BladeFlight, u: number) -> (), -- pendant l'image d'impact : à peine devant la main (u : 0 à 1)
	-- Le long du trajet (u : 0 à 1) ; `leaving` : elle s'arrache, la caméra reste à l'appelant (0 à 1), sinon ses plans
	Fly: (self: BladeFlight, u: number, dt: number, leaving: number?) -> (),
	-- Hors trajet (rocher, attente) : vue de derrière, au ralenti si `timeScale` < 1
	Place: (self: BladeFlight, position: Vector3, dt: number, timeScale: number) -> (),
	Position: (self: BladeFlight) -> Vector3,
	Land: (self: BladeFlight) -> (), -- plus de traînée ni d'effets : la suite prend la lame
	Destroy: (self: BladeFlight) -> (),
}

local BladeFlight = {}

local function smooth(a: number): number
	local x = math.clamp(a, 0, 1)
	return x * x * (3 - 2 * x)
end

local function ease(name: string?, a: number): number
	if name == "Out" then
		return 1 - (1 - a) ^ 3
	elseif name == "In" then
		return a ^ 2.2
	end
	return a
end

local function along(list: { number }, u: number): number
	local last = list[#list]
	return list[1] + (last - list[1]) * u
end

local function alongVec(list: { LancerTiers.Vec3 }, u: number): Vector3
	local a, b = list[1], list[#list]
	return Vector3.new(a[1], a[2], a[3]):Lerp(Vector3.new(b[1], b[2], b[3]), u)
end

local TRAIL_LENGTH = 26 -- studs

function BladeFlight.new(p: Params): BladeFlight
	local camera, held = p.Camera, p.Held
	local cfg = p.Tier.Flight
	local scene = Throws.Scenes[p.BladeId]
	local kind = if scene then scene.Flight else nil
	local manga = Manga.new(camera, p.Gui)
	local long = (held:TipPosition() - held:GripCFrame().Position).Magnitude
	local pair = held:IsPair()
	local halfLane = World.Lane.Width / 2 - LancerTiers.Camera.WallMargin
	local ceiling = World.Lane.ArchHeight - LancerTiers.Camera.UnderArch

	local from, goal, lane = held:GripCFrame().Position, Vector3.zero, 0
	local position, way = from, -Vector3.zAxis
	local scale = 1
	local clock = 0 -- temps de la lame (ralenti compris)
	local zone = 1
	local kick = 0 -- coup de champ en cours
	local ringLeft, wakeLeft, wakes = 0, 0, 0
	local flying, done = false, false

	-- Traînée et lumière : sur un point qui suit la lame, pas sur elle (elle peut tourner sur elle-même)
	local carrier = Instance.new("Part")
	carrier.Name = "LancerWake"
	carrier.Size = Vector3.one * 0.2
	carrier.Transparency = 1
	carrier.Anchored = true
	carrier.CanCollide = false
	carrier.CanQuery = false
	carrier.CanTouch = false
	carrier.CastShadow = false
	local trails: { Trail } = {}
	local function trail(width: number, color: Color3, transparency: number, front: number)
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = UP * width / 2, UP * -width / 2
		a.Parent, b.Parent = carrier, carrier
		local item = Instance.new("Trail")
		item.Attachment0, item.Attachment1 = a, b
		item.FaceCamera = true
		item.Lifetime = cfg.Trail.Seconds
		item.MaxLength = TRAIL_LENGTH
		item.Color = ColorSequence.new(color)
		item.Transparency = NumberSequence.new(transparency, 1)
		item.WidthScale = NumberSequence.new(1, 0.1)
		item.LightEmission = 0.5
		item.LightInfluence = 0
		item.Texture = Choreo.FxTextures.DashGlow
		item.TextureMode = Enum.TextureMode.Stretch
		item.Enabled = false
		item.Parent = carrier
		table.insert(trails, item)
		item.Brightness = 1 + front
	end
	trail(cfg.Trail.Width, p.Tint, 0.05, 0.4)
	if cfg.Trail.Core > 0 then
		trail(cfg.Trail.Width * 0.45, p.Tint:Lerp(WHITE, cfg.Trail.Core), 0.1, 1)
	end
	if cfg.Light then
		local light = Instance.new("PointLight")
		light.Color = p.Tint
		light.Brightness = cfg.Light.Brightness
		light.Range = cfg.Light.Range
		light.Shadows = false
		light.Parent = carrier
	end
	-- Les anneaux qui volent avec elle : ceux du décollage, sans les filaments
	local cone: DashFx.Wind? = nil
	local function makeCone()
		if #cfg.Cone > 0 and not cone then
			local look = table.clone(p.Tier.Stage)
			look.Cone = cfg.Cone
			cone = DashFx.wind(look)
		end
	end
	-- L'aura : sur la lame en main, puis en vol ; une par lame jumelle
	local thrown = false
	local auras: { BladeAuraFx.Aura } = {}
	for index = 1, if pair then 2 else 1 do
		local which = if index == 1 then 1 else -1
		local edge = if index == 2 then BladeAuras.Edges[BladeAssets.leftId(p.BladeId)] else nil -- feu et glace
		table.insert(
			auras,
			BladeAuraFx.new(if edge then Color3.fromHex(edge.Colors[1]) else p.Tint, cfg.Aura, function()
				if not thrown then
					local grip = held:HandCFrame(index == 2)
					return grip.Position + grip.UpVector * long / 2, grip.UpVector, long * LancerTiers.Aura.HandSize
				end
				local side = if math.abs(way.Y) > 0.98 then Vector3.xAxis else UP
				local beside = if pair then way:Cross(side).Unit * which * PAIR_GAP * scale else Vector3.zero
				return position + beside, way, long * scale
			end)
		)
	end
	local function dropEffects()
		for _, aura in auras do
			aura:Destroy()
		end
		for _, item in trails do
			item.Enabled = false
			item:Clear() -- sinon elle barre l'écran quand la caméra passe à l'animal
		end
		if cone then
			cone:Destroy()
			cone = nil
		end
		manga:Rush(0, WHITE)
	end

	-- Le point du trajet à cette part
	local function at(u: number): Vector3
		local path = cfg.Path
		local flat = from:Lerp(goal, u)
		if path.Kind == "Skim" then
			local low = lane + path.Low
			local y = if u < path.Down
				then from.Y + (low - from.Y) * smooth(u / path.Down)
				elseif u > path.Up then low + (goal.Y - low) * smooth((u - path.Up) / (1 - path.Up))
				else low
			-- Elle serpente entre les falaises, et revient dans l'axe pour l'arrivée
			local weave = math.sin(u * math.pi * 3) * math.sin(u * math.pi) * path.Weave
			return Vector3.new(math.clamp(flat.X + weave, -halfLane, halfLane), y, flat.Z)
		end
		local arc = Launch.Show.Arc
		local share = math.clamp((from - goal).Magnitude / (Zones.Layout.ZoneLength * Launch.Lane.ShowZones), 0, 1)
		return flat + UP * 4 * (arc.Min + (arc.Max - arc.Min) * share) * u * (1 - u)
	end

	-- La lame, pointe devant, à la façon de cette arme : droite, en vrille, à plat ou manche par-dessus tête
	local function poseAt(which: number): CFrame
		local side = if math.abs(way.Y) > 0.98 then Vector3.xAxis else UP
		local right = way:Cross(side).Unit
		local middle = position + (if pair then right * which * PAIR_GAP * scale else Vector3.zero)
		local reach = long * scale
		if kind and kind.Kind == "Boomerang" then
			return CFrame.new(middle)
				* CFrame.Angles(0, -clock * kind.Turns * math.pi * 2, 0)
				* CFrame.Angles(-math.pi / 2, 0, 0)
				* CFrame.Angles(0, math.pi / 2, 0)
				* CFrame.new(0, -reach / 2, 0)
		end
		local frame = CFrame.lookAlong(middle, way, side) * CFrame.Angles(-math.pi / 2, 0, 0)
		if kind and kind.Tumble then
			frame = CFrame.new(middle)
				* CFrame.fromAxisAngle(right, -clock * kind.Tumble * math.pi * 2)
				* frame.Rotation
		end
		local turns = if kind then kind.Turns else 0
		return frame * CFrame.Angles(0, clock * turns * math.pi * 2 * which, 0) * CFrame.new(0, -reach / 2, 0)
	end

	-- Le sol du canyon sous elle, s'il est assez près
	local function groundBelow(reach: number): Vector3?
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { p.Character }
		local hit = Workspace:Raycast(position, -UP * reach, params)
		return if hit then hit.Position else nil
	end

	-- Déplace la lame et joue ce qu'elle laisse derrière elle
	local function move(to: Vector3, dt: number, timeScale: number)
		local step = to - position
		clock += dt * timeScale
		if step.Magnitude > 0.02 then
			way = step.Unit
		end
		position = to
		carrier.CFrame = CFrame.lookAlong(to, way, if math.abs(way.Y) > 0.98 then Vector3.xAxis else UP)
		if cone then
			cone:Update(to, way * 50, dt)
		end
		if not flying or done then
			return
		end
		local moved = step.Magnitude
		local rings, wake = cfg.Rings, cfg.Wake
		if rings then
			ringLeft -= moved
			if ringLeft <= 0 then
				ringLeft = rings.Every
				DashFx.waves({
					{ On = "Air", From = rings.From, To = rings.To, Seconds = rings.Seconds, Delay = 0, Ahead = 0 },
				}, to, to, way)
			end
		end
		if wake then
			wakeLeft -= moved
			if wakeLeft <= 0 then
				wakeLeft = wake.Every
				local ground = groundBelow(wake.Reach)
				-- Le sol du canyon seulement : sur la plateforme, la poussière irait dans la caméra
				if ground and ground.Y < lane + WAKE_ABOVE then
					wakes += 1
					DashFx.dust(ground, wake.Dust)
					if wake.Bits and wakes % 2 == 0 then
						DashFx.bits(ground, wake.Bits, p.Character)
					end
				end
			end
		end
		local index = WorldLayout.zoneAt(-to.Z, Zones.Layout, #Zones.List)
		if index > zone then
			zone = index
			local cross = cfg.Cross
			DashFx.waves({
				{ On = "Air", From = 4, To = cross.Size, Seconds = cross.Seconds, Delay = 0, Ahead = CROSS_AHEAD },
			}, to, to, way)
			CameraShake.shake(cross.Shake, 0.35)
			kick = cross.Fov
			p.OnZone(index)
		end
	end

	-- Pose la caméra : jamais dans une falaise, une arche ou le sol
	local function film(eye: Vector3, look: Vector3, roll: number, fov: number, dt: number)
		local limits = LancerTiers.Camera
		local high = math.clamp(eye.Y, lane + limits.AboveGround, ceiling)
		eye = Vector3.new(
			math.clamp(eye.X, -halfLane, halfLane),
			high,
			WorldLayout.offHub(high, eye.Z, World.Hub.FloorY, limits.WallMargin)
		)
		kick *= math.exp(-FOV_BACK * dt)
		local beat = os.clock() * RUMBLE_RATE
		local rumble = CFrame.new(math.noise(beat, 1.3) * 2 * cfg.Rumble, math.noise(beat, 7.9) * 2 * cfg.Rumble, 0)
		camera.CFrame = CFrame.lookAt(eye, look) * CFrame.Angles(0, 0, math.rad(roll)) * rumble * CameraShake.offset()
		camera.FieldOfView = math.min(fov + kick, 118)
		manga:Step()
	end

	-- Repère des plans : le sens du couloir, à plat, pour que la caméra ne pique pas avec la lame
	local function around(v: Vector3): Vector3
		local flat = Vector3.new(goal.X - from.X, 0, goal.Z - from.Z)
		local ahead = if flat.Magnitude > 0.1 then flat.Unit else -Vector3.zAxis
		return ahead:Cross(UP) * v.X + UP * v.Y + ahead * v.Z
	end

	local flight = {} :: BladeFlight
	function flight:Charge(seconds: number)
		local wait = seconds * LancerTiers.Aura.LightAt
		task.delay(wait, function()
			if not done and not thrown then
				for _, aura in auras do
					aura:Light(seconds - wait)
				end
			end
		end)
	end
	function flight:Throw(target: Vector3, floor: number)
		goal, lane = target, floor
		from = held:HandCFrame().Position
		position = from
		way = around(Vector3.zAxis)
		carrier.CFrame = CFrame.lookAlong(from, way)
		carrier.Parent = Workspace
		thrown = true
		for _, aura in auras do
			aura:SetShown(cfg.Freeze == 0) -- pas sur l'image d'impact
		end
		held:SetSwinging(false)
		held:Fly(
			function()
				return poseAt(1)
			end,
			999,
			function()
				return poseAt(-1)
			end
		)
	end
	function flight:Unleash()
		flying = true
		for _, aura in auras do
			aura:SetShown(true)
			aura:Burst()
		end
		for _, item in trails do
			item.Enabled = true
		end
		makeCone()
		ringLeft = 0
	end
	function flight:Creep(u: number)
		position = from + way * LancerTiers.Creep * u
	end
	function flight:Fly(u: number, dt: number, leaving: number?)
		local first = from + way * (if cfg.Freeze > 0 then LancerTiers.Creep else 0)
		move(first:Lerp(at(u), smooth(u * 40)), dt, 1)
		-- Elle grandit en s'arrachant, jamais par petits bouts : changer sa taille coûte cher
		local size = if leaving and leaving < 0.5 then 1 + (cfg.Scale - 1) * 0.4 else cfg.Scale
		if scale ~= size then
			scale = size
			held:SetScale(scale)
		end
		if leaving then
			return
		end
		local index = 1
		for i, shot in cfg.Shots do
			if u >= shot.At then
				index = i
			end
		end
		local shot = cfg.Shots[index]
		local after = cfg.Shots[index + 1]
		local s = ease(shot.Ease, math.clamp((u - shot.At) / ((if after then after.At else 1) - shot.At), 0, 1))
		local out = alongVec(shot.Eye, s)
		if shot.Orbit then
			out = CFrame.Angles(0, math.rad(along(shot.Orbit, s)), 0) * out
		end
		local waits = shot.On == "Path"
		local anchor = if waits then at(shot.Meet or u) else position
		if not waits then
			local limits = LancerTiers.Camera
			out *= math.clamp(long * cfg.Scale / limits.BladeLong, limits.Room[1], limits.Room[2])
		end
		manga:Rush(if waits then 0 else cfg.Rush * math.clamp(u * 8, 0.3, 1), WHITE:Lerp(p.Tint, 0.35))
		film(
			anchor + around(out),
			position + around(alongVec(shot.Look, s)),
			if shot.Roll then along(shot.Roll, s) else 0,
			along(shot.Fov, s),
			dt
		)
	end
	function flight:Place(to: Vector3, dt: number, timeScale: number)
		move(to, dt, timeScale)
		local shot = cfg.Shots[#cfg.Shots]
		manga:Rush(0, WHITE)
		local eye = camera.CFrame.Position:Lerp(to + around(alongVec(shot.Eye, 0.6)), 1 - math.exp(-6 * dt))
		local fov = camera.FieldOfView + (70 - camera.FieldOfView) * (1 - math.exp(-6 * dt))
		film(eye, to + around(Vector3.new(0, 0, 4)), 0, fov, dt)
	end
	function flight:Position(): Vector3
		return position
	end
	function flight:Land()
		if not done then
			done = true
			dropEffects()
			manga:Destroy()
			carrier.Anchored = true
			Debris:AddItem(carrier, cfg.Trail.Seconds + 0.1) -- la traînée finit de s'effacer
		end
	end
	function flight:Destroy()
		flight:Land()
		if scale ~= 1 then
			scale = 1
			held:SetScale(1)
		end
	end
	return flight
end

return BladeFlight
