--!strict
-- Marques au sol du lobby (Config/World.GroundMarks, calculs dans Shared/GroundMarks), jouées côté client :
-- - MarkMarch : les flèches de la ligne de départ avancent vers le canyon, coupées aux bords de la bande ;
-- - MarkFrame et MarkFill : le cadre blanc des zones des boutiques respire ;
-- - MarkRing : le cercle d'entraînement en pointillés tourne très lentement et respire.
-- Purement visuel : la zone « Zone » d'une boutique et le rayon du cercle ne changent pas.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Dummies = require(ReplicatedStorage.Config.Dummies)
local GroundMarks = require(ReplicatedStorage.Shared.GroundMarks)
local World = require(ReplicatedStorage.Config.World)

local cfg = World.GroundMarks

local GroundMarksController = {}

type Arrow = { rest: Vector3, size: Vector3, from: number, to: number, depth: number }
type Side = { rest: CFrame, size: Vector3, outward: Vector3 }

local arrows: { [Instance]: Arrow } = {}
local sides: { [Instance]: Side } = {}
local fills: { [Instance]: Vector3 } = {}
local rings: { [Instance]: CFrame } = {}
-- Celles qui bougent en ce moment (assez près), refaites toutes les RefreshSeconds
local nearArrows: { BasePart } = {}
local nearSides: { BasePart } = {}
local nearFills: { BasePart } = {}
local nearRings: { Instance } = {}

-- Pièces à bouger cette image
local parts: { BasePart } = {}
local frames: { CFrame } = {}

local function addArrow(instance: Instance)
	local from, to, depth = instance:GetAttribute("From"), instance:GetAttribute("To"), instance:GetAttribute("Depth")
	if
		instance:IsA("BasePart")
		and typeof(from) == "number"
		and typeof(to) == "number"
		and typeof(depth) == "number"
	then
		arrows[instance] = { rest = instance.Position, size = instance.Size, from = from, to = to, depth = depth }
	end
end

local function addSide(instance: Instance)
	local outward = instance:GetAttribute("Outward")
	if instance:IsA("BasePart") and typeof(outward) == "Vector3" then
		sides[instance] = { rest = instance.CFrame, size = instance.Size, outward = outward }
	end
end

local function addFill(instance: Instance)
	if instance:IsA("BasePart") then
		fills[instance] = instance.Position
	end
end

local function addRing(instance: Instance)
	local center = instance:GetAttribute("Center")
	if typeof(center) == "CFrame" then
		rings[instance] = center
	end
end

local function refresh(eye: Vector3)
	local function close(point: Vector3): boolean
		return (point - eye).Magnitude < cfg.Range
	end
	table.clear(nearArrows)
	table.clear(nearSides)
	table.clear(nearFills)
	table.clear(nearRings)
	for part, arrow in arrows do
		if close(arrow.rest) then
			table.insert(nearArrows, part :: BasePart)
		end
	end
	for part, side in sides do
		if close(side.rest.Position) then
			table.insert(nearSides, part :: BasePart)
		end
	end
	for part, position in fills do
		if close(position) then
			table.insert(nearFills, part :: BasePart)
		end
	end
	for model, center in rings do
		if close(center.Position) then
			table.insert(nearRings, model)
		end
	end
end

local function move(part: BasePart, frame: CFrame)
	table.insert(parts, part)
	table.insert(frames, frame)
end

local function update(now: number)
	for _, part in nearArrows do
		local arrow = arrows[part]
		if arrow then
			local z, depth = GroundMarks.march(arrow.rest.Z, now, arrow.from, arrow.to, arrow.depth, cfg.March.Speed)
			-- Coupée au ras du bord ; tout à fait sortie, il n'en reste rien à voir
			local size = Vector3.new(arrow.size.X, arrow.size.Y, math.max(depth, 0.001))
			if part.Size ~= size then
				part.Size = size
			end
			move(part, CFrame.new(arrow.rest.X, arrow.rest.Y, z))
		end
	end

	local look = cfg.Frame
	local breath = GroundMarks.breath(now, look.Seconds)
	local swell = look.Swell * breath
	for _, part in nearSides do
		local side = sides[part]
		if side then
			-- Les côtés s'allongent d'autant qu'ils s'écartent : les coins restent fermés
			local out = side.outward
			part.Size = side.size + Vector3.new(math.abs(out.Z), 0, math.abs(out.X)) * swell * 2
			part.Transparency = look.Fade * breath
			move(part, side.rest * CFrame.new(out * swell))
		end
	end
	for _, part in nearFills do
		part.Transparency = look.Fill[1] + (look.Fill[2] - look.Fill[1]) * breath
	end

	local ring = cfg.Ring
	local turn = now / ring.TurnSeconds * 2 * math.pi
	local ringBreath = GroundMarks.breath(now, ring.Seconds)
	for _, model in nearRings do
		local center = rings[model]
		if not center then
			continue
		end
		for _, dash in model:GetChildren() do
			local index = dash:GetAttribute("Index")
			if dash:IsA("BasePart") and typeof(index) == "number" then
				dash.Transparency = ring.Fade * ringBreath
				move(dash, center * GroundMarks.dashFrame(index, turn, ring.Swell * ringBreath, Dummies.Ring))
			end
		end
	end
end

local function watch(tag: string, add: (Instance) -> (), known: { [Instance]: any })
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(instance)
		-- Étiquette retirée le temps d'un déplacement (SeasonService) : le côté reprend sa taille de départ
		local side = sides[instance]
		if side then
			(instance :: BasePart).Size = side.size
		end
		known[instance] = nil
	end)
	for _, instance in CollectionService:GetTagged(tag) do
		add(instance)
	end
end

function GroundMarksController:Start()
	watch(World.Tags.MarkMarch, addArrow, arrows)
	watch(World.Tags.MarkFrame, addSide, sides)
	watch(World.Tags.MarkFill, addFill, fills)
	watch(World.Tags.MarkRing, addRing, rings)

	local sinceRefresh = math.huge
	RunService.RenderStepped:Connect(function(dt)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		sinceRefresh += dt
		if sinceRefresh >= cfg.RefreshSeconds then
			sinceRefresh = 0
			refresh(camera.CFrame.Position)
		end
		table.clear(parts)
		table.clear(frames)
		update(os.clock())
		if #parts > 0 then
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return GroundMarksController
