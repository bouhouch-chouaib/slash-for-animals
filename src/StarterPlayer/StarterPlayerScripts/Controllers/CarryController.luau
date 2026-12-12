--!strict
-- Port de la lame équipée hors des séquences (Config/Choreo.Carry) : repos et course de sa
-- catégorie à la place de ceux de Roblox. Joués sur son propre perso, ils se voient chez tout le
-- monde (Roblox transmet les animations du perso de chaque joueur). En l'air, la course est figée
-- pieds levés, ce qui garde la lame en place pendant le saut. Coupés dès qu'une séquence prend la
-- caméra (entraînement, lancer, saut, capture) : celles-ci jouent leurs propres animations.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Blades = require(ReplicatedStorage.Config.Blades)
local Choreo = require(ReplicatedStorage.Config.Choreo)
local BladeAssets = require(ReplicatedStorage.Shared.BladeAssets)

local ANIMATOR_WAIT_SECONDS = 10

type Carrying = {
	Character: Model,
	Motion: Choreo.CarryMotion,
	Humanoid: Humanoid,
	Idle: AnimationTrack,
	Run: AnimationTrack,
}

local CarryController = {}

local player = Players.LocalPlayer
local current: Carrying? = nil
local version = 0 -- change à chaque changement de perso ou de lame : un chargement en retard s'annule

local function stop()
	local carrying = current
	current = nil
	if not carrying then
		return
	end
	local fade = Choreo.Carry.Fade
	for _, track in { carrying.Idle, carrying.Run } do
		track:Stop(fade)
		task.delay(fade, function()
			track:Destroy()
		end)
	end
end

local function load(animator: Animator, id: string, priority: Enum.AnimationPriority): AnimationTrack
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	local track = animator:LoadAnimation(animation)
	track.Priority = priority
	track.Looped = true
	return track
end

local function refresh()
	local character = player.Character
	local blade = Blades.ById[tostring(player:GetAttribute("Blade"))]
	local category = blade and blade.Category
	local set = if category then Choreo.Carry.Sets[category] else nil
	-- Les grandes lames de la catégorie ont leur propre port (sur l'épaule plutôt qu'à la main)
	local motion: Choreo.CarryMotion? = set
	if set and set.Big and blade then
		local _, reach = BladeAssets.span(blade.Id)
		if reach and reach >= set.Big.MinReach then
			motion = set.Big
		end
	end
	if current and current.Character == character and current.Motion == motion then
		return
	end
	version += 1
	stop()
	if not character or not motion then
		return
	end
	local mine = version
	local humanoid = character:WaitForChild("Humanoid", ANIMATOR_WAIT_SECONDS)
	local animator = humanoid and humanoid:WaitForChild("Animator", ANIMATOR_WAIT_SECONDS)
	-- Pendant l'attente, le perso ou la lame ont pu changer
	if
		mine ~= version
		or not humanoid
		or not humanoid:IsA("Humanoid")
		or not animator
		or not animator:IsA("Animator")
	then
		return
	end
	current = {
		Character = character,
		Motion = motion,
		Humanoid = humanoid,
		Idle = load(animator, motion.Idle, Enum.AnimationPriority.Idle),
		Run = load(animator, motion.Run, Enum.AnimationPriority.Movement),
	}
end

local function play(track: AnimationTrack, fade: number)
	if not track.IsPlaying then
		track:Play(fade)
	end
end

local function halt(track: AnimationTrack, fade: number)
	if track.IsPlaying then
		track:Stop(fade)
	end
end

local PAUSED_STATES: { [Enum.HumanoidStateType]: boolean } = {
	[Enum.HumanoidStateType.Seated] = true,
	[Enum.HumanoidStateType.Climbing] = true,
	[Enum.HumanoidStateType.Swimming] = true,
	[Enum.HumanoidStateType.Dead] = true,
	[Enum.HumanoidStateType.Physics] = true,
}

local AIR_STATES: { [Enum.HumanoidStateType]: boolean } = {
	[Enum.HumanoidStateType.Freefall] = true,
	[Enum.HumanoidStateType.Jumping] = true,
}

local function step()
	local carrying = current
	if not carrying then
		return
	end
	local cfg = Choreo.Carry
	local camera = Workspace.CurrentCamera
	local humanoid = carrying.Humanoid
	local state = humanoid:GetState()
	local free = (not camera or camera.CameraType == Enum.CameraType.Custom) and humanoid.Health > 0
	if not free or PAUSED_STATES[state] then
		halt(carrying.Idle, cfg.Fade)
		halt(carrying.Run, cfg.Fade)
		return
	end
	local root = humanoid.RootPart
	local velocity = if root then root.AssemblyLinearVelocity else Vector3.zero
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local run = carrying.Run
	if AIR_STATES[state] then
		halt(carrying.Idle, cfg.Fade)
		play(run, cfg.Fade)
		run:AdjustSpeed(0)
		if run.Length > 0 then
			run.TimePosition = carrying.Motion.AirAt * run.Length
		end
	elseif speed > cfg.MinSpeed then
		halt(carrying.Idle, cfg.Fade)
		play(run, cfg.Fade)
		run:AdjustSpeed(math.clamp(speed / carrying.Motion.RunSpeed, cfg.SpeedScale[1], cfg.SpeedScale[2]))
	else
		halt(run, cfg.Fade)
		play(carrying.Idle, cfg.Fade)
	end
end

function CarryController:Start()
	player:GetAttributeChangedSignal("Blade"):Connect(function()
		task.spawn(refresh)
	end)
	player.CharacterAdded:Connect(function()
		task.spawn(refresh)
	end)
	player.CharacterRemoving:Connect(function()
		version += 1
		current = nil
	end)
	task.spawn(refresh)
	RunService.Heartbeat:Connect(step)
end

return CarryController
