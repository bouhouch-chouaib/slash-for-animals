--!strict
-- Le ciel d'orage de l'arène (doc 14 §6), chez ce joueur seulement : sa lumière, des anneaux de nuages qui tournent, la foudre
-- au loin. `Destroy` rend au lobby son ciel et sa lumière. Réglages : Config/BossScene.Storm.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Boss = require(ReplicatedStorage.Config.Boss)
local BossScene = require(ReplicatedStorage.Config.BossScene)
local BossArc = require(ReplicatedStorage.Shared.BossArc)
local LightingController = require(script.Parent.Parent.LightingController)
local SoundController = require(script.Parent.Parent.SoundController)

export type Storm = {
	Step: (self: Storm, now: number) -> (),
	Open: (self: Storm, at: number) -> (), -- à cette heure, les nuages s'écartent et la foudre se tait
	Destroy: (self: Storm) -> (),
}

local cfg = BossScene.Storm
local CLOUD = "Arena__Cloud" -- la pièce du décor qui sert de modèle

local Storm = {}

local function between(rng: Random, range: { number }): number
	return rng:NextNumber(range[1], range[2])
end

-- Ce que LightingController ne règle pas ; rend la fonction qui remet tout comme avant
local function extras(): () -> ()
	local before: { { Item: any, Prop: string, Value: any } } = {}
	for class, props in cfg.Extra do
		local item: any = if class == "Lighting" then Lighting else Lighting:FindFirstChildOfClass(class :: any)
		for prop, value in if item then props else {} do
			table.insert(before, { Item = item, Prop = prop, Value = item[prop] })
			item[prop] = if type(value) == "string" then Color3.fromHex(value) else value
		end
	end
	return function()
		for _, entry in before do
			entry.Item[entry.Prop] = entry.Value
		end
	end
end

function Storm.new(origin: CFrame): Storm
	local rng = Random.new()
	LightingController:SetMood(cfg.Mood, 0)
	local restore = extras()
	local day = Lighting:FindFirstChildOfClass("Sky")
	if day then
		day.Parent = nil
	end
	local night = Instance.new("Sky")
	night.Name = "StormSky"
	night.CelestialBodiesShown = false
	night.StarCount = cfg.Stars
	night.Parent = Lighting

	local holder = Instance.new("Part")
	holder.Name = "BossStorm"
	holder.Anchored, holder.CanCollide, holder.CanTouch, holder.CanQuery = true, false, false, false
	holder.Transparency, holder.Size, holder.CFrame = 1, Vector3.one, origin
	holder.Parent = Workspace

	local arena = Workspace:FindFirstChild("BossArena")
	local source = arena and arena:FindFirstChild(CLOUD, true)
	local parts: { BasePart } = {}
	local rings: { { Ring: BossScene.Clouds, Turn: number, Dark: Color3?, Lit: Color3? } } = {}
	for _, ring in cfg.Clouds do
		for index = 1, ring.Count do
			if not source or not source:IsA("MeshPart") then
				break
			end
			local cloud = source:Clone()
			cloud.CastShadow = false
			cloud.Size = source.Size * ring.Size
			if ring.Color then
				cloud.TextureID = ""
				cloud.Color = Color3.fromHex(ring.Color)
			end
			cloud.Parent = holder
			table.insert(parts, cloud)
			table.insert(rings, {
				Ring = ring,
				Turn = ring.Turn + (index - 1) * 360 / ring.Count,
				Dark = if ring.Color then Color3.fromHex(ring.Color) else nil,
				Lit = if ring.Lit then Color3.fromHex(ring.Lit) else nil,
			})
		end
	end
	local places = table.create(#parts)

	local arc = BossArc.new(holder, "Strike", rng:NextNumber(0, 50))
	local from, to = Vector3.zero, Vector3.zero
	local strikeAt = 0
	local struck = true -- l'éclair en cours a déjà son tonnerre
	local shone, gone = -1, 0
	local opensAt = math.huge

	local storm = {} :: Storm
	function storm:Open(at: number)
		opensAt = at
	end

	function storm:Step(now: number)
		local far = cfg.Far
		local open = math.clamp((now - opensAt) / cfg.Open.Seconds, 0, 1)
		open = open * open * (3 - 2 * open)
		if strikeAt == 0 or now > strikeAt + far.Seconds then
			strikeAt = now + between(rng, far.Every)
			local angle = math.rad(rng:NextNumber(-far.Spread, far.Spread))
			local reach = between(rng, far.Reach)
			from = Vector3.new(math.sin(angle) * reach, far.Top, -math.cos(angle) * reach)
			to = Vector3.new(
				from.X + rng:NextNumber(-far.Lean, far.Lean),
				far.Foot,
				from.Z + rng:NextNumber(-far.Lean, far.Lean)
			)
			struck = false
		end
		-- Un éclat, une reprise plus faible, puis plus rien
		local share = (now - strikeAt) / far.Seconds
		if share >= 0 and not struck then
			struck = true
			if open == 0 then
				SoundController:Play(Boss.Sounds.Thunder)
			end
		end
		local power = if share < 0 or open > 0 then 0 elseif share < 0.4 then 1 - share else math.max(0, 0.9 - share)
		arc:set(from, to, now % 1000, power * far.Power)
		for index, item in rings do
			local ring = item.Ring
			local away = if ring.Spin == 0 then 0 else open
			places[index] = origin
				* CFrame.Angles(0, math.rad(item.Turn + ring.Spin * (now % 3600)), 0)
				* CFrame.new(0, ring.High + cfg.Open.Rise * away, -ring.Back * (1 + cfg.Open.Away * away))
				* CFrame.Angles(math.rad(ring.Tip), 0, 0)
			if power ~= shone and item.Dark and item.Lit then
				parts[index].Color = item.Dark:Lerp(item.Lit, power)
			end
			if open ~= gone then
				parts[index].Transparency = away
			end
		end
		shone, gone = power, open
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end

	function storm:Destroy()
		holder:Destroy()
		night:Destroy()
		if day then
			day.Parent = Lighting
		end
		restore()
		LightingController:SetMood(nil, 0)
	end
	return storm
end

return Storm
