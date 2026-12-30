--!strict
-- Feux d'artifice (Config/Fireworks), chez le joueur seulement : fusées, gerbes au sol, et le grand spectacle de minuit.
-- Appelé par le portail du boss (BossController/Portal) et par l'épée Bouquet Final (HeldBladeController, ThrowScene).

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local BossFxConfig = require(ReplicatedStorage.Config.BossFx)
local Config = require(ReplicatedStorage.Config.Fireworks)
local World = require(ReplicatedStorage.Config.World)
local BossFx = require(ReplicatedStorage.Shared.BossFx)
local SoundController = require(script.Parent.SoundController)

local Fireworks = {}

local random = Random.new()

local function between(range: { number }): number
	return random:NextNumber(range[1], range[2])
end

function Fireworks.anyKind(): string
	return Config.Order[random:NextInteger(1, #Config.Order)]
end

local function point(at: Vector3, size: number): Part
	local part = Instance.new("Part")
	part.Name = "Firework"
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.one * size
	part.Position = at
	part.Parent = Workspace
	return part
end

local function spray(name: string, parent: Instance, scale: number, tint: Color3): ParticleEmitter
	local e = BossFx.emitter(Config.Recipes[name], parent, scale)
	e.Name = name
	e.Color = ColorSequence.new(tint)
	return e
end

local function far(at: Vector3): boolean
	local camera = Workspace.CurrentCamera
	return not camera or (camera.CFrame.Position - at).Magnitude > Config.MaxDistance
end

-- La boule d'étoiles, à cet endroit. `quiet` : le son est joué par la scène elle-même
function Fireworks.burst(at: Vector3, kindId: string, scale: number, quiet: boolean?)
	if far(at) then
		return
	end
	local cfg = Config.Burst
	local kind = Config.Kinds[kindId] or Config.Kinds.Gold
	local part = point(at, cfg.Crackle.Radius * 2 * scale)
	local core = Instance.new("Attachment")
	core.Parent = part
	spray("Flash", core, scale, kind.Core):Emit(1)
	spray(kind.Star, core, scale, kind.Tint):Emit(cfg.Stars)
	spray("Peony", core, scale * cfg.InnerScale, kind.Core):Emit(cfg.Inner)
	local crackle = spray("Crackle", part, scale, kind.Core)
	crackle.Shape = Enum.ParticleEmitterShape.Sphere
	crackle.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	crackle.Rate = cfg.Crackle.Count / cfg.Crackle.Seconds
	task.delay(cfg.Crackle.After, function()
		crackle.Enabled = true
		task.wait(cfg.Crackle.Seconds)
		crackle.Enabled = false
	end)
	local light = Instance.new("PointLight")
	light.Color, light.Shadows = kind.Tint, false
	light.Range, light.Brightness = math.min(cfg.Light.Range * scale, 60), cfg.Light.Bright
	light.Parent = core
	TweenService:Create(light, TweenInfo.new(cfg.Light.Seconds), { Brightness = 0 }):Play()
	if not quiet then
		SoundController:Play("firework_burst", part, 1.12 - 0.12 * math.min(scale, 2))
	end
	Debris:AddItem(part, cfg.Keep)
end

-- Une fusée : monte de `from` à `to`, puis éclate
function Fireworks.rocket(from: Vector3, to: Vector3, kindId: string, scale: number, quiet: boolean?, rise: number?)
	if far(to) then
		return
	end
	local kind = Config.Kinds[kindId] or Config.Kinds.Gold
	local seconds = rise or Config.Rise
	local part = point(from, 1)
	local core = Instance.new("Attachment")
	core.Parent = part
	local tail = spray("Tail", core, scale, kind.Tint)
	tail.Rate = Config.Burst.TailRate
	tail.Enabled = true
	if not quiet then
		SoundController:Play("firework_launch", part)
	end
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(part, info, { Position = to }):Play()
	task.delay(seconds, function()
		tail.Enabled = false
		Fireworks.burst(to, kindId, scale, quiet)
	end)
	Debris:AddItem(part, seconds + 1)
end

-- La traîne d'une fusée et ses points qui crépitent, à poser sur ce qui vole (l'épée lancée)
function Fireworks.trail(parent: Instance, kindId: string, look: any, scale: number): { ParticleEmitter }
	local kind = Config.Kinds[kindId] or Config.Kinds.Gold
	local tail = spray("Tail", parent, scale * look.Tail.Scale, kind.Tint)
	tail.Rate = look.Tail.Rate
	local glitter = spray("Crackle", parent, scale * look.Glitter.Scale, kind.Core)
	glitter.Rate = look.Glitter.Rate
	return { tail, glitter }
end

-- Une fontaine d'étincelles, sous `parent` : rend de quoi l'allumer
function Fireworks.fountain(parent: Instance, scale: number, kindId: string): ParticleEmitter
	return spray("Fountain", parent, scale, (Config.Kinds[kindId] or Config.Kinds.Gold).Tint)
end

-- Une suite de fusées (Config/Fireworks.Opening) dans le repère `ground` ; s'arrête dès que `alive` dit non
function Fireworks.salvo(ground: CFrame, shots: { Config.Shot }, alive: () -> boolean)
	for _, shot in shots do
		task.delay(shot[1], function()
			if alive() then
				local to = (ground * CFrame.new(shot[2], shot[3], shot[4])).Position
				local from = (ground * CFrame.new(shot[2] * 0.7, 2, shot[4])).Position
				Fireworks.rocket(from, to, shot[5], shot[6])
			end
		end)
	end
end

-- L'année, écrite dans le ciel
local function year()
	local cfg = Config.Midnight.Year
	local holder = point(cfg.At * Vector3.new(1, 0, 1) + Vector3.yAxis * World.Hub.FloorY, 1)
	holder.CFrame = CFrame.new(holder.Position) -- vue des bases, le regard vers -Z
	local shape = BossFxConfig.Fireworks.Year
	local step = BossFx.fireworks(holder, random, {
		Scale = 1,
		Rise = 1,
		Low = 0,
		Count = 0,
		Bouquets = {},
		Year = {
			Digits = shape.Digits,
			Shapes = shape.Shapes,
			Centre = Vector3.yAxis * cfg.At.Y,
			Step = cfg.Step,
			Gap = cfg.Gap,
			Middle = cfg.Middle,
			Size = cfg.Size,
			Time = 0,
			Open = cfg.Open,
			Hold = cfg.Hold,
			Fade = cfg.Fade,
		},
	})
	local start = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local since = os.clock() - start
		if since > cfg.Open + cfg.Hold + cfg.Fade then
			connection:Disconnect()
			holder:Destroy()
			return
		end
		step(since)
	end)
end

-- Minuit. `free` : il est dans le lobby, sans scène à l'écran
function Fireworks.midnight(free: () -> boolean)
	local cfg = Config.Midnight
	local floor = World.Hub.FloorY
	local function one()
		local area = cfg.Area
		local to = Vector3.new(between(area.X), floor + between(area.Y), between(area.Z))
		Fireworks.rocket(Vector3.new(to.X * 0.9, floor + 6, to.Z), to, Fireworks.anyKind(), between(cfg.Scale))
	end
	if free() then
		SoundController:Play("midnight_bells")
		year()
	end
	local finish = os.clock() + cfg.Seconds
	while os.clock() < finish do
		if free() then
			one()
		end
		task.wait(between(cfg.Every))
	end
	for _ = 1, cfg.Final.Count do
		if free() then
			one()
		end
		task.wait(cfg.Final.Seconds / cfg.Final.Count)
	end
end

return Fireworks
