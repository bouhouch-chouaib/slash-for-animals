--!strict
-- Les diamants de la scène (Config/Diamond) : un nuage d'éclats qui passe d'elle à l'animal puis explose, et les
-- cristaux qui poussent du sol. Pièces Assets/Effects/Diamond, locales, posées à chaque image.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Config.Diamond)

export type Center = { At: Vector3, Size: number } -- Size : hauteur de l'Impératrice
export type Prey = { At: Vector3, Radius: number, Height: number } -- At : ses pieds
export type Cloud = {
	Appear: (self: Cloud, t: number) -> (),
	Converge: (self: Cloud, t: number, till: number) -> (), -- ils quittent l'Impératrice ; `till` : ils touchent l'animal
	Still: (self: Cloud, t: number) -> (),
	Blast: (self: Cloud, t: number) -> (),
	Step: (self: Cloud, t: number, eye: Vector3, queen: Center, prey: Prey) -> (),
	Destroy: (self: Cloud) -> (),
}
export type Ring = { Count: number, Radius: number, Long: { number }, Lean: { number }, At: number }
export type Bed = { Step: (self: Bed, t: number) -> (), Destroy: (self: Bed) -> () }

local Gems = {}

local TAU = math.pi * 2
local FAR_AWAY = CFrame.new(0, -500, 0)

local rng = Random.new()

local function between(pair: { number }): number
	return rng:NextNumber(pair[1], pair[2])
end

local function smooth(a: number): number
	local x = math.clamp(a, 0, 1)
	return x * x * (3 - 2 * x)
end

local function piece(name: string): MeshPart?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local effects = assets and assets:FindFirstChild("Effects")
	local kit = effects and effects:FindFirstChild("Diamond")
	local found = kit and kit:FindFirstChild(name)
	return if found and found:IsA("MeshPart") then found else nil
end
Gems.piece = piece

function Gems.cloud(tall: number): Cloud
	type Shard = {
		Ring: number,
		Share: number,
		High: number,
		Wide: number,
		Tumble: CFrame,
		Spin: number,
		Size: number,
		Velocity: Vector3,
	}
	local cfg = Config.Shards
	local unit = tall / Config.Empress.Tall
	local folder = Instance.new("Folder")
	folder.Name = "DiamondShards"
	local parts: { BasePart } = {}
	local shards: { Shard } = {}
	for index, ring in cfg.Rings do
		for item = 1, ring.Count do
			local source = piece(if item % 4 == 0 then "Brilliant" else "Splinter")
			if not source then
				continue
			end
			local part = source:Clone()
			local size = between(ring.Size) * unit
			part.Size = source.Size * size
			part.CFrame = FAR_AWAY
			part.Parent = folder
			local angle = rng:NextNumber() * TAU
			table.insert(parts, part)
			table.insert(shards, {
				Ring = index,
				Share = (item + rng:NextNumber(-0.3, 0.3)) / ring.Count,
				High = rng:NextNumber(),
				Wide = rng:NextNumber(),
				Tumble = CFrame.Angles(rng:NextNumber(-0.7, 0.7), angle, rng:NextNumber(-0.7, 0.7)),
				Spin = rng:NextNumber(0.4, 1.6),
				Size = size,
				Velocity = Vector3.new(math.cos(angle), 0, math.sin(angle)) * between(cfg.Blast.Speed)
					+ Vector3.yAxis * between(cfg.Blast.Up),
			})
		end
	end
	folder.Parent = Workspace
	local frames = table.create(#parts, FAR_AWAY)
	local last = table.create(#parts, Vector3.zero)
	local appearAt, convergeAt, touchAt, stillAt, blastAt = math.huge, math.huge, math.huge, math.huge, math.huge
	local turned = 0 -- tours faits autour de l'animal
	local before = 0

	local cloud = {} :: Cloud
	function cloud:Appear(t: number)
		appearAt = t
	end
	function cloud:Converge(t: number, till: number)
		convergeAt, touchAt = t, till
	end
	function cloud:Still(t: number)
		stillAt = t
	end
	function cloud:Blast(t: number)
		blastAt = t
	end
	function cloud:Step(t: number, eye: Vector3, queen: Center, prey: Prey)
		local dt = math.clamp(t - before, 0, 0.1)
		before = t
		local rush = if t >= stillAt or t < convergeAt
			then 0
			else math.clamp((t - convergeAt) / math.max(touchAt - convergeAt, 0.01), 0, 1)
		local whirl = cfg.Whirl
		turned += dt * (if t >= stillAt
			then cfg.Still.Turns
			else whirl.Turns[1] + (whirl.Turns[2] - whirl.Turns[1]) * rush * rush)
		for index, shard in shards do
			local ring = cfg.Rings[shard.Ring]
			if t < appearAt then
				continue
			end
			local at: Vector3
			local spin = t * shard.Spin
			if t >= blastAt then
				local u = t - blastAt
				at = last[index] + shard.Velocity * u - Vector3.yAxis * (cfg.Blast.Fall * u * u / 2)
				at = Vector3.new(at.X, math.max(at.Y, prey.At.Y + shard.Size * 0.3), at.Z)
				spin = stillAt * shard.Spin + (if at.Y <= prey.At.Y + shard.Size * 0.31 then 0 else u * cfg.Blast.Spin)
			else
				-- Autour d'elle : des anneaux penchés
				local grow = smooth((t - appearAt) / cfg.AppearSeconds)
				local angle = (shard.Share + t * ring.Turns) * TAU
				local wide = queen.Size * ring.Radius * (0.35 + 0.65 * grow) * (0.9 + 0.2 * shard.Wide)
				local tilt = CFrame.Angles(math.rad(ring.Tilt), 0, math.rad(ring.Tilt * 0.6))
				local around = tilt * Vector3.new(math.cos(angle) * wide, 0, math.sin(angle) * wide)
				at = queen.At + Vector3.yAxis * queen.Size * (ring.Up + 0.1 * (shard.High - 0.5)) + around
				-- Puis autour de l'animal
				local leave = smooth((t - convergeAt - index * cfg.Prey.Each) / cfg.Prey.Seconds)
				if leave > 0 then
					local still = t >= stillAt
					local radius = if still then cfg.Still.Radius else cfg.Prey.Radius
					local far = prey.Radius * (radius[1] + (radius[2] - radius[1]) * shard.Wide)
					if not still then
						far *= 1 - (1 - whirl.Close) * rush ^ 3
					end
					local turn = (shard.Share + turned * (if shard.Ring == 2 and not still then 1.2 else 1)) * TAU
					local high = prey.Height
						* (cfg.Prey.Height[1] + (cfg.Prey.Height[2] - cfg.Prey.Height[1]) * shard.High)
					local own = prey.At
						+ Vector3.new(math.cos(turn) * far, high + shard.Size * 0.5, math.sin(turn) * far)
					at = at:Lerp(own, leave)
				end
				if t >= stillAt then
					spin = stillAt * shard.Spin
				end
				last[index] = at
			end
			-- Jamais un éclat contre l'objectif
			local shown = (at - eye).Magnitude > cfg.Near * unit + shard.Size
			frames[index] = if shown then CFrame.new(at) * shard.Tumble * CFrame.Angles(0, spin, 0) else FAR_AWAY
		end
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	function cloud:Destroy()
		folder:Destroy()
	end
	return cloud
end

-- Des couronnes de cristaux autour de `ground`, qui jaillissent à partir de `from`. `away` : côté laissé libre
-- (unitaire), pour ne rien planter entre la caméra et ce qu'on regarde
function Gems.bed(
	rings: { Ring },
	ground: Vector3,
	reach: number,
	long: number,
	wide: number,
	from: number,
	away: Vector3?
): Bed
	type Crystal = { Part: MeshPart, Base: Vector3, Foot: CFrame, Long: number, At: number, Done: boolean }
	local folder = Instance.new("Model")
	folder.Name = "DiamondCrystals"
	local veil = Instance.new("Highlight")
	veil.DepthMode = Enum.HighlightDepthMode.Occluded
	veil.FillColor = Color3.fromHex(Config.Crystals.Veil.Color)
	veil.FillTransparency = Config.Crystals.Veil.Clear
	veil.OutlineTransparency = 1
	veil.Parent = folder
	local source = piece("Shard")
	local crystals: { Crystal } = {}
	for _, ring in if source then rings else {} do
		local first = rng:NextNumber()
		for index = 1, ring.Count do
			local part = (source :: MeshPart):Clone()
			part.CFrame = FAR_AWAY
			part.Parent = folder
			local angle = (first + (index + rng:NextNumber(-0.3, 0.3)) / ring.Count) * TAU
			local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
			if away and out:Dot(away) > Config.Crystals.Free then
				part:Destroy()
				continue
			end
			local foot = ground + out * ring.Radius * reach * rng:NextNumber(0.88, 1.12)
			local lean = math.rad(between(ring.Lean))
			local way = (Vector3.yAxis * math.cos(lean) + out * math.sin(lean)).Unit
			local side = way:Cross(if math.abs(way.Y) > 0.99 then Vector3.xAxis else out:Cross(Vector3.yAxis)).Unit
			table.insert(crystals, {
				Part = part,
				Base = (source :: MeshPart).Size,
				Foot = CFrame.fromMatrix(foot, side, way) * CFrame.Angles(0, rng:NextNumber() * TAU, 0),
				Long = between(ring.Long) * long,
				At = from + ring.At + rng:NextNumber(0, 0.05),
				Done = false,
			})
		end
	end
	folder.Parent = Workspace
	local bed = {} :: Bed
	function bed:Step(t: number)
		for _, crystal in crystals do
			if crystal.Done or t < crystal.At then
				continue
			end
			local a = math.clamp((t - crystal.At) / Config.Crystals.GrowSeconds, 0, 1)
			local b = a - 1
			local grow = math.max(1 + 2.6 * b * b * b + 1.6 * b * b, 0.02) -- dépasse un peu, puis se pose
			local size = crystal.Long * grow
			crystal.Part.Size = Vector3.new(crystal.Base.X * wide, crystal.Base.Y, crystal.Base.Z * wide) * size
			crystal.Part.CFrame = crystal.Foot * CFrame.new(0, size * crystal.Base.Y * (0.5 - Config.Crystals.Sink), 0)
			crystal.Done = a >= 1
		end
	end
	function bed:Destroy()
		folder:Destroy()
	end
	return bed
end

return Gems
