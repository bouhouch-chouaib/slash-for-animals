--!strict
-- Décollage du mode Sniper (Config/DashConfig, doc 07 §B2) : mise en tension, accroupi, sol qui éclate,
-- départ explosif, silhouette de vol. SniperController le joue pour le joueur et tient la caméra ; ici on
-- joue aussi celui des autres joueurs, annoncé par le serveur (Remote « SniperDash »). Rien ici ne compte
-- pour le résultat : le saut est validé par le serveur (LaunchService).

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local DashConfig = require(ReplicatedStorage.Config.DashConfig)
local Launch = require(ReplicatedStorage.Config.Launch)
local Net = require(ReplicatedStorage.Shared.Net)
local SniperMath = require(ReplicatedStorage.Shared.SniperMath)
local CameraShake = require(script.Parent.CameraShake)
local HeldBladeController = require(script.Parent.HeldBladeController)
local SoundController = require(script.Parent.SoundController)
local BodyFx = require(script.Parent.TrainingController.BodyFx)
local DashCamera = require(script.DashCamera)
local DashFx = require(script.DashFx)
local DashPose = require(script.DashPose)

local RETURN_STEP = 8 -- un déplacement de plus de studs que ça : le serveur l'a ramené à son plot
local SETTLE = 0.5 -- s, le temps que sa position se stabilise une fois rendue au serveur

export type Handle = {
	Launch: (self: Handle, dir: Vector3) -> (), -- il part : `dir`, direction de la poussée (unitaire)
	Step: (self: Handle, position: Vector3, velocity: Vector3, dt: number) -> (), -- à chaque image du vol
	Destroy: (self: Handle) -> (),
}

local DashController = {}
DashController.Camera = DashCamera

local localPlayer = Players.LocalPlayer

-- Direction de la poussée pour un saut de `start` à `apex`
function DashController.direction(start: Vector3, apex: Vector3): Vector3
	local flat = Vector3.new(apex.X - start.X, 0, apex.Z - start.Z)
	local ahead = if flat.Magnitude > 0.01 then flat.Unit else -Vector3.zAxis
	return (ahead * DashConfig.Force.Forward + Vector3.yAxis * DashConfig.Force.Up).Unit
end

-- Position du joueur `t` secondes après le départ
function DashController.position(start: Vector3, apex: Vector3, t: number, flightTime: number): Vector3
	local p = SniperMath.launch(
		{ x = start.X, y = start.Y, z = start.Z },
		{ x = apex.X, y = apex.Y, z = apex.Z },
		t,
		flightTime,
		DashConfig.Timing.Launch,
		DashConfig.Force
	)
	return Vector3.new(p.x, p.y, p.z)
end

-- Commence l'élan, qui dure `windup` secondes. `mine` : son propre saut (secousses de caméra)
function DashController.begin(
	character: Model,
	root: BasePart,
	humanoid: Humanoid,
	windup: number,
	mine: boolean
): Handle
	local timing = DashConfig.Timing
	local ground = root.Position - Vector3.yAxis * (humanoid.HipHeight + root.Size.Y / 2)
	local pose = DashPose.start(character, root, humanoid) -- nil en R6 : seulement les effets
	local wind: DashFx.Wind? = nil
	local alive = true

	local function at(seconds: number, run: () -> ())
		task.delay(math.max(seconds, 0), function()
			if alive and character.Parent then
				run()
			end
		end)
	end
	at(windup - timing.Crouch - timing.Hold, function()
		if pose then
			pose:To("Crouch", timing.Crouch, DashPose.quintOut)
		end
	end)
	at(windup - timing.Ignite, function()
		DashFx.shatter(ground, character)
		SoundController:Play("train_ground", root)
		if mine then
			local shake = DashConfig.Camera.Shake
			CameraShake.shake(shake.Amplitude, shake.Seconds, shake.Frequency)
		end
	end)

	local handle = {} :: Handle
	function handle:Launch(dir: Vector3)
		if not alive then
			return
		end
		if pose then
			pose:To("Launch", timing.LaunchBlend, DashPose.expoOut)
		end
		DashFx.shockwave(ground, root.Position, dir)
		wind = DashFx.wind()
		BodyFx.trail(character, function()
			return 1
		end, { MaxStep = math.huge, Lifetime = DashConfig.Trail.Lifetime })
		SoundController:Play("train_dash", root)
		SoundController:Play("jump_charge_release", root)
		if mine then
			local shake = DashConfig.Camera.LaunchShake
			CameraShake.shake(shake.Amplitude, shake.Seconds, shake.Frequency)
		end
		at(timing.Launch, function()
			if pose then
				pose:To("Glide", timing.GlideBlend)
			end
			if wind then
				wind:Fade(DashConfig.Wind.GlideTransparency, timing.GlideBlend)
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
		if wind then
			wind:Destroy()
			wind = nil
		end
		BodyFx.clear(character)
	end
	return handle
end

local function setHidden(character: Model, hidden: boolean)
	for _, item in character:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("Decal") then
			(item :: any).LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end

-- Joue le décollage d'un autre perso : on le voit partir, puis il disparaît au loin jusqu'à son retour au
-- plot. Attend la fin. `setGone` : appelé quand il disparaît, puis quand il revient (lame dans son dos)
function DashController.show(
	character: Model,
	apex: Vector3,
	windup: number,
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
	local facing = CFrame.lookAt(Vector3.zero, if flat.Magnitude > 0.01 then flat.Unit else -Vector3.zAxis)
	local handle = DashController.begin(character, root, humanoid, windup, false)
	task.wait(windup)
	-- Sur cet écran seulement : c'est nous qui le déplaçons
	root.Anchored = true
	handle:Launch(DashController.direction(start, apex))
	local startedAt = os.clock()
	while root.Parent do
		local dt = RunService.RenderStepped:Wait()
		local t = os.clock() - startedAt
		local position = DashController.position(start, apex, t, flightTime)
		root.CFrame = CFrame.new(position) * facing
		handle:Step(position, DashController.position(start, apex, t + 0.02, flightTime) - position, dt)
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
	local deadline = os.clock() + Launch.Sniper.SlowMoDuration + Launch.Sniper.ReturnTimeout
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
	local windup, flightTime = tonumber(payload.windup), tonumber(payload.flightTime)
	if typeof(player) ~= "Instance" or not player:IsA("Player") or player == localPlayer then
		return
	end
	local character = player.Character
	if character and typeof(apex) == "Vector3" and windup and flightTime then
		DashController.show(character, apex, windup, flightTime, function(gone: boolean)
			HeldBladeController:SetShown(player, not gone)
		end)
	end
end

function DashController:Start()
	Net.event("SniperDash").OnClientEvent:Connect(onDash)
	-- Les images sont prêtes au premier saut
	task.spawn(function()
		local images: { any } = {}
		for _, id in DashConfig.Textures do
			table.insert(images, id)
		end
		ContentProvider:PreloadAsync(images)
	end)
end

return DashController
