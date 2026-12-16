--!strict
-- Cubes arrachés au mannequin par les coups (Config/Choreo.Slash.Chunks) : ils giclent, tournent, retombent
-- et rebondissent une fois sur le sol. Réserve de pièces fixes réutilisées, bougées toutes ensemble
-- (BulkMoveTo) : rien à créer ni à simuler pour le moteur en pleine série. Local.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Choreo = require(ReplicatedStorage.Config.Choreo)

type Chunk = {
	Part: Part,
	At: Vector3,
	Velocity: Vector3,
	Turn: CFrame,
	Spin: Vector3,
	Size: number,
	Age: number,
	Life: number,
	Floor: number,
	Bounced: boolean,
}

local AWAY = CFrame.new(0, -500, 0) -- hors de vue, en réserve
local BOUNCE = 0.35 -- part de la vitesse gardée au rebond

local Chunks = {}

local idle: { Part } = {}
local live: { Chunk } = {}
local made = 0
local folder: Folder? = nil
local connection: RBXScriptConnection? = nil

local function between(pair: { number }): number
	return pair[1] + math.random() * (pair[2] - pair[1])
end

local function take(): Part?
	local part = table.remove(idle)
	if part then
		return part
	end
	if made >= Choreo.Slash.Chunks.Pool then
		return nil
	end
	local home = folder
	if not home or not home.Parent then
		local created = Instance.new("Folder")
		created.Name = "TrainChunks"
		created.Parent = Workspace
		folder = created
		home = created
	end
	local cube = Instance.new("Part")
	cube.Name = "Chunk"
	cube.Material = Enum.Material.SmoothPlastic
	cube.Anchored = true
	cube.CanCollide = false
	cube.CanQuery = false
	cube.CanTouch = false
	cube.CastShadow = false
	cube.CFrame = AWAY
	cube.Parent = home
	made += 1
	return cube
end

local function update(dt: number)
	dt = math.min(dt, 0.05)
	local cfg = Choreo.Slash.Chunks
	local parts: { BasePart } = {}
	local frames: { CFrame } = {}
	for index = #live, 1, -1 do
		local chunk = live[index]
		chunk.Age += dt
		if chunk.Age >= chunk.Life then
			table.remove(live, index)
			table.insert(idle, chunk.Part)
			table.insert(parts, chunk.Part)
			table.insert(frames, AWAY)
			continue
		end
		chunk.Velocity -= Vector3.new(0, cfg.Gravity * dt, 0)
		chunk.At += chunk.Velocity * dt
		local low = chunk.Floor + chunk.Size / 2
		if chunk.At.Y < low then
			chunk.At = Vector3.new(chunk.At.X, low, chunk.At.Z)
			local v = chunk.Velocity
			chunk.Velocity = if chunk.Bounced
				then Vector3.zero
				else Vector3.new(v.X * BOUNCE, -v.Y * BOUNCE, v.Z * BOUNCE)
			chunk.Spin *= BOUNCE
			chunk.Bounced = true
		end
		chunk.Turn *= CFrame.Angles(chunk.Spin.X * dt, chunk.Spin.Y * dt, chunk.Spin.Z * dt)
		-- Il rapetisse sur la fin au lieu de devenir transparent
		local left = 1 - chunk.Age / chunk.Life
		if left < 0.35 then
			chunk.Part.Size = Vector3.one * math.max(chunk.Size * left / 0.35, 0.05)
		end
		table.insert(parts, chunk.Part)
		table.insert(frames, CFrame.new(chunk.At) * chunk.Turn)
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	if #live == 0 and connection then
		connection:Disconnect()
		connection = nil
	end
end

-- `way` : direction (horizontale) où ils partent surtout ; zéro : en couronne. `floor` : hauteur du sol
function Chunks.burst(at: Vector3, way: Vector3, count: number, colors: { Color3 }, floor: number)
	local cfg = Choreo.Slash.Chunks
	local main = Vector3.new(way.X, 0, way.Z)
	local aimed = main.Magnitude > 1e-3
	local start = math.random() * math.pi * 2
	for index = 1, count do
		local part = take()
		if not part then
			return
		end
		local angle = start + (index - 1) / count * math.pi * 2
		local around = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local out = if aimed then (main.Unit * 1.3 + around * 0.7).Unit else around
		local size = between(cfg.Size)
		part.Size = Vector3.one * size
		part.Color = colors[(index - 1) % #colors + 1]
		table.insert(live, {
			Part = part,
			At = at + around * 0.4,
			Velocity = out * between(cfg.Speed) + Vector3.new(0, between(cfg.Up), 0),
			Turn = CFrame.Angles(math.random() * 6, math.random() * 6, 0),
			Spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 40,
			Size = size,
			Age = 0,
			Life = between(cfg.Seconds),
			Floor = floor,
			Bounced = false,
		})
	end
	if not connection then
		connection = RunService.RenderStepped:Connect(update)
	end
end

return Chunks
