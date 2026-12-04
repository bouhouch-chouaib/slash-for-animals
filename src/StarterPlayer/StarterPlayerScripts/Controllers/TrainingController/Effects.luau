--!strict
-- Réaction du mannequin à un coup (VFX DummyHit, doc 07 §3) : il plie dans le sens du coup puis
-- revient en ressort, et des débris en petits cubes de sa matière sautent. Pop à l'amélioration.
-- Les cubes sont réutilisés (doc 06 §5).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Dummies = require(ReplicatedStorage.Config.Dummies)
local Provisional = require(ReplicatedStorage.Config.Provisional)

-- Sens de la flexion pour chaque coup du set : vers l'arrière (x) et sur le côté (z)
local BEND_DIRECTIONS = { { 0.7, -0.7 }, { 0.2, 1 }, { 1, 0 } }
local DEBRIS_SECONDS = 0.55
local DEBRIS_GRAVITY = 60
local POP_SECONDS = 0.3

type Bend = { Motor: Motor6D, StartedAt: number, X: number, Z: number }
type Cube = { Part: Part, Velocity: Vector3, BornAt: number, Size: number }

local Effects = {}

local bends: { [Model]: Bend } = {}
local cubes: { Cube } = {}
local pool: { Part } = {}
local connection: RBXScriptConnection? = nil

local function update(dt: number)
	local now = os.clock()
	local show = Dummies.Show

	for model, bend in bends do
		local u = (now - bend.StartedAt) / show.BendSeconds
		if u > 1.6 or not bend.Motor.Parent then
			if bend.Motor.Parent then
				bend.Motor.C0 = CFrame.identity
			end
			bends[model] = nil
		else
			-- Oscillation amortie : plie d'un coup, repasse un peu de l'autre côté, se stabilise
			local angle = math.rad(show.BendDegrees) * math.exp(-4 * u) * math.cos(2 * math.pi * u)
			bend.Motor.C0 = CFrame.Angles(angle * bend.X, 0, angle * bend.Z)
		end
	end

	for index = #cubes, 1, -1 do
		local cube = cubes[index]
		local age = now - cube.BornAt
		if age >= DEBRIS_SECONDS then
			cube.Part.Parent = nil
			table.insert(pool, cube.Part)
			table.remove(cubes, index)
		else
			cube.Velocity -= Vector3.new(0, DEBRIS_GRAVITY * dt, 0)
			cube.Part.CFrame = (cube.Part.CFrame + cube.Velocity * dt) * CFrame.Angles(dt * 9, dt * 7, 0)
			cube.Part.Size = Vector3.one * cube.Size * (1 - age / DEBRIS_SECONDS)
		end
	end

	if next(bends) == nil and #cubes == 0 and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function ensureRunning()
	if not connection then
		connection = RunService.RenderStepped:Connect(update)
	end
end

local function bendMotor(model: Model): Motor6D?
	local root = model.PrimaryPart
	local motor = root and root:FindFirstChild("Bend")
	return if motor and motor:IsA("Motor6D") then motor else nil
end

function Effects.bend(model: Model, strikeIndex: number)
	local motor = bendMotor(model)
	if not motor then
		return
	end
	local direction = BEND_DIRECTIONS[(strikeIndex - 1) % #BEND_DIRECTIONS + 1]
	bends[model] = { Motor = motor, StartedAt = os.clock(), X = direction[1], Z = direction[2] }
	ensureRunning()
end

-- Petits cubes qui sautent du mannequin, du côté d'où vient le coup
function Effects.debris(model: Model, count: number, colorHex: string?)
	local root = model.PrimaryPart
	if not root then
		return
	end
	local debris = tostring(model:GetAttribute("Debris"))
	local color = Color3.fromHex(colorHex or Provisional.DebrisColor[debris] or Provisional.DebrisColor.Straw)
	local height = tonumber(model:GetAttribute("Height")) or Dummies.Height
	local origin = root.CFrame * CFrame.new(0, height * 0.6, -1)
	local range = Provisional.DebrisSize
	local now = os.clock()

	for _ = 1, count do
		local part = table.remove(pool)
		if not part then
			local created = Instance.new("Part")
			created.Name = "Debris"
			created.Anchored = true
			created.CanCollide = false
			created.CanQuery = false
			created.CanTouch = false
			created.CastShadow = false
			created.Material = Enum.Material.SmoothPlastic
			part = created
		end
		local cube = part :: Part
		local size = range.Min + math.random() * (range.Max - range.Min)
		cube.Color = color
		cube.Size = Vector3.one * size
		cube.CFrame = origin * CFrame.new((math.random() - 0.5) * 1.5, (math.random() - 0.5) * 1.5, 0)
		cube.Parent = workspace
		local velocity = origin:VectorToWorldSpace(
			Vector3.new((math.random() - 0.5) * 16, 8 + math.random() * 10, -3 - math.random() * 7)
		)
		table.insert(cubes, { Part = cube, Velocity = velocity, BornAt = now, Size = size })
	end
	ensureRunning()
end

function Effects.hit(model: Model, strikeIndex: number)
	Effects.bend(model, strikeIndex)
	Effects.debris(model, Dummies.Show.DebrisCount)
end

-- Nouveau mannequin : il surgit en grossissant, dans un nuage de débris clairs
function Effects.pop(model: Model)
	local scale = Instance.new("NumberValue")
	scale.Value = 0.3
	local changed = scale.Changed:Connect(function(value)
		if model.Parent then
			model:ScaleTo(value)
		end
	end)
	model:ScaleTo(scale.Value)
	local tween = TweenService:Create(
		scale,
		TweenInfo.new(POP_SECONDS, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Value = 1 }
	)
	tween.Completed:Once(function()
		changed:Disconnect()
		scale:Destroy()
		if model.Parent then
			model:ScaleTo(1)
		end
	end)
	tween:Play()
	Effects.debris(model, Dummies.Show.DebrisCount * 3, Provisional.DebrisColor.Stone)
end

return Effects
