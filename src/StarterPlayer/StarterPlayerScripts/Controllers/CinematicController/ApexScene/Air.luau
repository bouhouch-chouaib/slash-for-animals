--!strict
-- L'air du palier 5 (Config/Apex) : les nuages que la lame traverse en montant, et le tunnel de traits de sa chute.
-- Tout est local.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Apex = require(ReplicatedStorage.Config.Apex)
local Bloom = require(script.Parent.Bloom)

export type Tunnel = {
	Step: (self: Tunnel, clock: number, center: Vector3, on: boolean) -> (),
	Destroy: (self: Tunnel) -> (),
}

local Air = {}

local UP = Vector3.yAxis
local WHITE = Color3.fromHex("#FFF8EC")

-- Une spirale de nuages autour de l'axe `foot` → ciel, de plus en plus violets
function Air.clouds(foot: Vector3): Folder
	local cfg = Apex.Clouds
	local rng = Random.new(12)
	local folder = Instance.new("Folder")
	folder.Name = "ApexClouds"
	for index = 1, cfg.Count do
		local share = (index - 0.5) / cfg.Count
		local angle = index * 2.4
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local far = cfg.Radius[1] + (cfg.Radius[2] - cfg.Radius[1]) * ((index * 0.618) % 1)
		local at = foot + out * far + UP * (cfg.From + (cfg.To - cfg.From) * share)
		local tone = share * (#cfg.Colors - 1) + 1
		local low = math.floor(tone)
		local color = Color3.fromHex(cfg.Colors[low])
			:Lerp(Color3.fromHex(cfg.Colors[math.min(low + 1, #cfg.Colors)]), tone - low)
		local along = out:Cross(UP)
		for puff = 1, cfg.Puffs do
			local part = Bloom.ghost("Puff", at)
			part.Shape = Enum.PartType.Ball
			part.Transparency = 0
			part.Material = Enum.Material.SmoothPlastic
			-- Un gros dôme au milieu, des boules de plus en plus petites autour, toutes posées sur le même dessous
			local place = (puff - 1) / (cfg.Puffs - 1)
			local turn = puff * 2.4
			local size = (cfg.Size[2] + (cfg.Size[1] - cfg.Size[2]) * place) * rng:NextNumber(0.85, 1.15)
			part.Size = Vector3.one * size
			part.Position = at
				+ (along * math.cos(turn) * 1.5 + out * math.sin(turn)) * cfg.Size[2] * 0.62 * math.sqrt(place)
				+ UP * size * cfg.Flat
			part.Color = color:Lerp(WHITE, rng:NextNumber(0, 0.45))
			part.Parent = folder
		end
	end
	folder.Parent = Workspace
	return folder
end

-- Des traits qui filent vers le haut autour de la lame qui tombe
function Air.tunnel(colors: { string }): Tunnel
	local cfg = Apex.Tunnel
	local rng = Random.new(3)
	local part = Bloom.ghost("ApexTunnel", Vector3.zero)
	part.CFrame = CFrame.identity
	type Streak = {
		Low: Attachment,
		High: Attachment,
		Beam: Beam,
		Out: Vector3,
		Long: number,
		Phase: number,
		Fast: number,
	}
	local streaks: { Streak } = {}
	local all = table.clone(colors)
	table.move(cfg.Extra, 1, #cfg.Extra, #all + 1, all)
	for index = 1, cfg.Count do
		local low, high = Instance.new("Attachment"), Instance.new("Attachment")
		low.Parent, high.Parent = part, part
		local near = ((index * 0.618) % 1) ^ 0.7
		local angle = index * 2.4
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = low, high
		beam.FaceCamera = true
		beam.LightInfluence = 0
		beam.LightEmission = 0.2
		beam.Segments = 2
		local width = (cfg.Width[1] + (cfg.Width[2] - cfg.Width[1]) * rng:NextNumber()) * (0.5 + near)
		beam.Width0, beam.Width1 = width, width * 0.4
		beam.Color = ColorSequence.new(Color3.fromHex(all[(index - 1) % #all + 1]))
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 0.05),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.Enabled = false
		beam.Parent = part
		streaks[index] = {
			Low = low,
			High = high,
			Beam = beam,
			Out = Vector3.new(math.cos(angle), 0, math.sin(angle))
				* (cfg.Radius[1] + (cfg.Radius[2] - cfg.Radius[1]) * near),
			Long = cfg.Long[1] + (cfg.Long[2] - cfg.Long[1]) * rng:NextNumber(),
			Phase = rng:NextNumber(),
			Fast = rng:NextNumber(0.7, 1.4),
		}
	end
	part.Parent = Workspace
	local shown = false
	local tunnel = {} :: Tunnel
	function tunnel:Step(clock: number, center: Vector3, on: boolean)
		if on ~= shown then
			shown = on
			for _, streak in streaks do
				streak.Beam.Enabled = on
			end
		end
		if not on then
			return
		end
		part.Position = center
		for _, streak in streaks do
			local high = ((streak.Phase + clock * cfg.Speed * streak.Fast / cfg.Span) % 1 - 0.5) * cfg.Span
			streak.Low.Position = streak.Out + UP * (high - streak.Long / 2)
			streak.High.Position = streak.Out + UP * (high + streak.Long / 2)
		end
	end
	function tunnel:Destroy()
		part:Destroy()
	end
	return tunnel
end

return Air
