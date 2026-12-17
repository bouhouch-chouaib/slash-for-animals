--!strict
-- Décollage du mode Sniper (doc 07 §B2) : 4 variantes selon la lame et la jauge (Config/DashTiers), lame en main.
-- Poses (DashPose), sol et vent (DashFx), lumières (DashLights), plans (DashCamera). SniperController le joue pour le joueur et tient la caméra ; ici on
-- joue aussi celui des autres joueurs, annoncé par le serveur (Remote « SniperDash »). Rien ici ne compte
-- pour le résultat : le saut est validé par le serveur (LaunchService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BladeAuras = require(ReplicatedStorage.Config.BladeAuras)
local DashConfig = require(ReplicatedStorage.Config.DashConfig)
local DashTiers = require(ReplicatedStorage.Config.DashTiers)
local Launch = require(ReplicatedStorage.Config.Launch)
local Loading = require(ReplicatedStorage.Config.Loading)
local Net = require(ReplicatedStorage.Shared.Net)
local Preloader = require(ReplicatedStorage.Shared.Preloader)
local SniperMath = require(ReplicatedStorage.Shared.SniperMath)
local CameraShake = require(script.Parent.CameraShake)
local HeldBladeController = require(script.Parent.HeldBladeController)
local TrailController = require(script.Parent.TrailController)
local SoundController = require(script.Parent.SoundController)
local BodyFx = require(script.Parent.TrainingController.BodyFx)
local DashCamera = require(script.DashCamera)
local DashFx = require(script.DashFx)
local DashLights = require(script.DashLights)
local DashPose = require(script.DashPose)

local RETURN_STEP = 8 -- un déplacement de plus de studs que ça : le serveur l'a ramené à son plot
local SETTLE = 0.5 -- s, le temps que sa position se stabilise une fois rendue au serveur

export type Handle = {
	Anchor: DashCamera.Anchor, -- ce que suivent les plans de caméra
	Launch: (self: Handle, dir: Vector3) -> (), -- il part : `dir`, direction de la poussée (unitaire)
	Release: (self: Handle, dir: Vector3) -> (), -- même chose au sol, mais lui reste là (mode Lancer)
	To: (self: Handle, pose: string, seconds: number) -> (), -- change de pose
	Step: (self: Handle, position: Vector3, velocity: Vector3, dt: number) -> (), -- à chaque image du vol
	Destroy: (self: Handle) -> (),
}

-- Ce que tient le perso et ses poses, quand ce n'est pas la lame du hub et le décollage (mode Lancer)
export type Gear = {
	BladeId: string,
	Root: BasePart, -- lame le long de +Y…
	Tip: number, -- …pointe à tant de studs
	Offset: CFrame, -- la prise dans la main
	Dual: boolean,
	Poses: { [string]: DashConfig.Pose },
}

local DashController = {}
DashController.Camera = DashCamera

local localPlayer = Players.LocalPlayer

local function setHidden(character: Model, hidden: boolean)
	for _, item in character:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("Decal") then
			(item :: any).LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end

-- Direction de la poussée pour un saut de `start` à `apex`
function DashController.direction(tier: DashTiers.Tier, start: Vector3, apex: Vector3): Vector3
	local flat = Vector3.new(apex.X - start.X, 0, apex.Z - start.Z)
	local ahead = if flat.Magnitude > 0.01 then flat.Unit else -Vector3.zAxis
	return (ahead * tier.Force.Forward + Vector3.yAxis * tier.Force.Up).Unit
end

-- Position du joueur `t` secondes après le départ
function DashController.position(
	tier: DashTiers.Tier,
	start: Vector3,
	apex: Vector3,
	t: number,
	flightTime: number
): Vector3
	local p = SniperMath.launch(
		{ x = start.X, y = start.Y, z = start.Z },
		{ x = apex.X, y = apex.Y, z = apex.Z },
		t,
		flightTime,
		DashConfig.Timing.Launch,
		tier.Force
	)
	return Vector3.new(p.x, p.y, p.z)
end

-- Commence l'élan, qui dure `tier.Windup` secondes ; `ahead` : vers le couloir (horizontal, unitaire).
-- `mine` : son propre saut (secousses de caméra, image noir et blanc, lame gardée en main)
function DashController.begin(
	character: Model,
	root: BasePart,
	humanoid: Humanoid,
	tier: DashTiers.Tier,
	ahead: Vector3,
	mine: boolean,
	gear: Gear?
): Handle
	local timing = DashConfig.Timing
	local center = root.Position
	local ground = center - Vector3.yAxis * (humanoid.HipHeight + root.Size.Y / 2)
	if mine and not gear then
		HeldBladeController:Hold(true)
	end
	local grip = gear or HeldBladeController:Grip(character) -- nil sans lame : mêmes poses, poings serrés
	local edge = grip and BladeAuras.Edges[grip.BladeId]
	local tint = Color3.fromHex(if edge then edge.Colors[1] else DashConfig.DefaultTint)
	local blade, tip = if grip then grip.Root else nil, if grip then grip.Tip else 0
	local hand, head = character:FindFirstChild("RightHand"), character:FindFirstChild("Head")
	local torso = character:FindFirstChild("UpperTorso")
	local pose = DashPose.start(character, root, humanoid, grip, if gear then gear.Poses else nil) -- nil en R6 : seulement les effets
	local lights = DashLights.new(character, root, tier, tint, blade, tip)
	local wind: DashFx.Wind? = nil
	local release: ((dir: Vector3?) -> ())? = nil -- lâche les éclats suspendus
	local blurred = false
	local alive = true

	local function after(seconds: number, run: () -> ())
		task.delay(math.max(seconds, 0), function()
			if alive and character.Parent then
				run()
			end
		end)
	end
	-- `left` : secondes avant le décollage
	local function at(left: number, run: () -> ())
		after(tier.Windup - left, run)
	end

	for _, key in tier.Poses do
		at(key.At, function()
			if pose then
				pose:To(key.Pose, key.Seconds, DashPose.quintOut)
			end
		end)
	end
	local tremble = tier.Tremble
	if tremble then
		at(tremble.From, function()
			if pose then
				pose:Tremble(tremble.Degrees, tremble.From)
			end
		end)
	end
	local side = DashCamera.side(tier, ahead)
	for _, ring in tier.Rings do
		at(ring.At, function()
			DashFx.ring(ground, ring, ring.At + tier.Stay, side, character)
		end)
	end
	local cracks, bits, dust, float = tier.Cracks, tier.Bits, tier.Dust, tier.Float
	at(cracks.At, function()
		DashFx.cracks(ground, ahead, cracks, cracks.At + tier.Stay, tint, character)
	end)
	at(bits.At, function()
		DashFx.bits(ground, bits, character)
	end)
	at(dust.At, function()
		DashFx.dust(ground, dust)
	end)
	if float then
		at(float.At, function()
			release = DashFx.float(ground, float, side)
		end)
	end
	for _, glint in tier.Glints do
		at(glint.At, function()
			lights:Glint(glint)
		end)
	end
	local arcs, light, impact = tier.Arcs, tier.Light, tier.Impact
	if arcs then
		at(arcs.At, function()
			lights:Arcs(arcs.Count)
		end)
	end
	if light then
		at(light.At, function()
			lights:Charge(light.At)
		end)
	end
	if impact and mine then
		at(impact.At, function()
			DashLights.impact(impact, tint)
		end)
	end
	for _, sound in tier.Sounds do
		at(sound.At, function()
			-- Le saut d'un autre joueur s'entend d'où il est, sans couvrir le nôtre
			SoundController:Play(sound.Name, if mine then nil else root, sound.Speed, sound.At)
		end)
	end
	if mine then
		for _, shake in tier.Shakes do
			at(shake.At, function()
				CameraShake.shake(shake.Amplitude, shake.Seconds, shake.Frequency)
			end)
		end
	end

	local handle = {} :: Handle
	handle.Anchor = function(on: string, along: number): Vector3
		if on == "Face" and head and head:IsA("BasePart") then
			return head.Position
		elseif on == "Blade" and blade and blade.Parent then
			return blade.CFrame * Vector3.new(0, tip * along, 0)
		elseif on == "Blade" and hand and hand:IsA("BasePart") then
			return hand.Position
		elseif on == "Feet" then
			return ground
		elseif on == "Torso" and torso and torso:IsA("BasePart") then
			return torso.Position
		end
		return center
	end
	function handle:To(name: string, seconds: number)
		if pose and alive then
			pose:To(name, seconds, DashPose.quintOut)
		end
	end
	function handle:Release(dir: Vector3)
		if not alive then
			return
		end
		if pose then
			pose:To(tier.Launch, timing.LaunchBlend, DashPose.expoOut)
		end
		if release then
			release(dir)
			release = nil
		end
		DashFx.waves(tier.Waves, ground, root.Position, dir)
		if tier.Pillar then
			DashLights.pillar(ground, tier.Pillar, tint)
		end
		lights:Launch()
	end
	function handle:Launch(dir: Vector3)
		if not alive then
			return
		end
		handle:Release(dir)
		wind = DashFx.wind(tier)
		BodyFx.trail(character, function()
			return 1
		end, {
			MaxStep = math.huge,
			Lifetime = tier.Trail.Lifetime,
			Color = Color3.new(1, 1, 1):Lerp(tint, tier.Trail.Tint),
		})
		if tier.Blur > 0 then
			-- Il disparaît d'un coup : seuls restent la lame et les traînées
			blurred = true
			setHidden(character, true)
			after(tier.Blur, function()
				blurred = false
				setHidden(character, false)
			end)
		end
		after(timing.Launch, function()
			if pose then
				pose:To(tier.Glide, timing.GlideBlend)
			end
			if wind then
				wind:Fade(tier.Wind.GlideTransparency, timing.GlideBlend)
			end
		end)
	end
	function handle:Step(position: Vector3, velocity: Vector3, dt: number)
		if wind then
			wind:Update(position, velocity, dt)
		end
	end
	function handle:Destroy()
		if not alive then
			return
		end
		alive = false
		if pose then
			pose:Destroy()
		end
		lights:Destroy()
		if release then
			release(nil)
		end
		if wind then
			wind:Destroy()
			wind = nil
		end
		BodyFx.clear(character)
		if blurred and character.Parent then
			setHidden(character, false)
		end
		if mine and not gear then
			HeldBladeController:Hold(false)
		end
	end
	return handle
end

-- Joue le décollage d'un autre perso : on le voit partir, puis il disparaît au loin jusqu'à son retour au
-- plot. Attend la fin. `setGone` : appelé quand il disparaît, puis quand il revient (lame dans son dos)
function DashController.show(
	character: Model,
	tier: DashTiers.Tier,
	apex: Vector3,
	flightTime: number,
	setGone: ((gone: boolean) -> ())?
)
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local camera = Workspace.CurrentCamera
	if not (root and root:IsA("BasePart") and humanoid and camera) then
		return
	end
	-- Trop loin, ou pendant sa propre séquence (caméra prise) : rien
	if
		camera.CameraType == Enum.CameraType.Scriptable
		or (camera.CFrame.Position - root.Position).Magnitude > DashConfig.ViewDistance
	then
		return
	end

	local home = root.CFrame
	local start = home.Position
	local flat = Vector3.new(apex.X - start.X, 0, apex.Z - start.Z)
	local ahead = if flat.Magnitude > 0.01 then flat.Unit else -Vector3.zAxis
	local facing = CFrame.lookAt(Vector3.zero, ahead)
	local handle = DashController.begin(character, root, humanoid, tier, ahead, false)
	task.wait(tier.Windup)
	-- Sur cet écran seulement : c'est nous qui le déplaçons
	root.Anchored = true
	handle:Launch(DashController.direction(tier, start, apex))
	local startedAt = os.clock()
	while root.Parent do
		local dt = RunService.RenderStepped:Wait()
		local t = os.clock() - startedAt
		local position = DashController.position(tier, start, apex, t, flightTime)
		root.CFrame = CFrame.new(position) * facing
		handle:Step(position, DashController.position(tier, start, apex, t + 0.02, flightTime) - position, dt)
		if t >= flightTime then
			break
		end
	end
	handle:Destroy()
	if not root.Parent then
		return
	end

	-- Caché, il reprend la place que le serveur lui connaît ; il réapparaît quand le serveur le déplace
	setHidden(character, true)
	if setGone then
		setGone(true)
	end
	root.CFrame = home
	root.Anchored = false
	task.wait(SETTLE)
	local from = root.Position
	local deadline = os.clock() + Launch.Sniper.AimIdleSeconds + Launch.Sniper.ReturnTimeout
	while root.Parent and os.clock() < deadline and (root.Position - from).Magnitude < RETURN_STEP do
		task.wait(0.1)
	end
	setHidden(character, false)
	if setGone then
		setGone(false)
	end
end

local function onDash(payload: any)
	if type(payload) ~= "table" then
		return
	end
	local player, apex = payload.player, payload.apex
	local flightTime = tonumber(payload.flightTime)
	if typeof(player) ~= "Instance" or not player:IsA("Player") or player == localPlayer then
		return
	end
	local character = player.Character
	if character and typeof(apex) == "Vector3" and flightTime then
		DashController.show(character, DashTiers.get(payload.tier), apex, flightTime, function(gone: boolean)
			HeldBladeController:SetShown(player, not gone)
			TrailController:SetShown(player, not gone)
		end)
	end
end

function DashController:Start()
	Net.event("SniperDash").OnClientEvent:Connect(onDash)
	-- Les images sont prêtes au premier saut
	local images: { any } = {}
	for _, id in DashConfig.Textures do
		table.insert(images, id)
	end
	Preloader.add(Loading.Order.Scenes, images)
end

return DashController
