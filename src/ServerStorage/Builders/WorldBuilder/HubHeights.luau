--!strict
-- Nature sur les hauteurs du hub (doc 03 §5, Config/World.Hub.Heights) : tout autour de la cuvette, des
-- petites plantes au bord des falaises, des arbres derrière, puis des collines et de grands arbres qui
-- remplissent le fond. Modèles finis de ServerStorage/Assets/Props ; sans eux, seules les collines sont
-- posées. Rien n'a de collision : le joueur ne monte pas là-haut.

local CollectionService = game:GetService("CollectionService")

local LaneProps = require(script.Parent.LaneProps)

local HubHeights = {}

type Hill = { x0: number, x1: number, z0: number, z1: number, top: number }
type Spot = { x: number, z: number, radius: number }

-- Plante que le vent fait pencher autour de son pied (WindController)
local function sway(ctx: any, model: Model, degrees: number)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part:SetAttribute("Sway", degrees)
			part:SetAttribute("SwayFoot", part.Size.Y / 2)
			CollectionService:AddTag(part, ctx.World.Tags.DecorSway)
		end
	end
end

function HubHeights.build(hub: Instance, ctx: any)
	local World, G, Kit, Layout = ctx.World, ctx.Geometry, ctx.Kit, ctx.Layout
	local cfg, lane = World.Hub, World.Lane
	local heights = cfg.Heights
	local biome = ctx.Biomes.ById.Hub
	local rng = Random.new(heights.Seed)
	local H = lane.WallHeight
	local hw, depth = cfg.Width / 2, cfg.Depth
	local outer, back = World.Plateau.HalfWidth, depth + World.Plateau.BackMargin
	local plateauFrom = lane.Width / 2 + lane.TerraceCount * lane.TerraceDepth -- |x| où commence le plateau
	local root = G.folder(hub, "Heights")

	-- Distance d'un point du plateau au bord de la cuvette ; nil hors du plateau du hub
	local function fromEdge(x: number, z: number): number?
		local side = math.abs(x)
		if side > outer - heights.EdgeClear or z > back - heights.EdgeClear or z < -heights.FrontReach then
			return nil
		end
		if z < 0 and side < hw then
			-- Mur avant : sa bande de plateau seulement, le couloir a ses propres arbres derrière
			return if side > plateauFrom and z > -cfg.FrontWallDepth then -z else nil
		end
		local distance = math.max(side - hw, z - depth)
		return if distance > 0 then distance else nil
	end
	local function randomPoint(): (number, number)
		return rng:NextNumber(-outer, outer), rng:NextNumber(-heights.FrontReach, back)
	end

	-- Collines en marches : terre coiffée d'herbe, comme les falaises
	local hills: { Hill } = {}
	local hillCfg = heights.Hills
	local hillFolder = G.folder(root, "Hills")
	local function hillFits(x: number, z: number, halfX: number, halfZ: number): boolean
		for _, corner in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
			local distance = fromEdge(x + corner[1] * halfX, z + corner[2] * halfZ)
			if not distance or distance < hillCfg.From then
				return false
			end
		end
		local gap = hillCfg.Gap
		for _, other in hills do
			local apartX = x - halfX > other.x1 + gap or x + halfX < other.x0 - gap
			local apartZ = z - halfZ > other.z1 + gap or z + halfZ < other.z0 - gap
			if not apartX and not apartZ then
				return false
			end
		end
		return true
	end
	local function raise(x: number, z: number, halfX: number, halfZ: number, index: number)
		for step = 1, rng:NextInteger(hillCfg.Steps[1], hillCfg.Steps[2]) do
			local inset = (step - 1) * hillCfg.StepInset
			local sizeX, sizeZ = (halfX - inset) * 2, (halfZ - inset) * 2
			if math.min(sizeX, sizeZ) < hillCfg.StepInset then
				return
			end
			local top = H + step * hillCfg.StepHeight
			local tone = if (index + step) % 2 == 0 then cfg.Tones.Dark else cfg.Tones.Light
			local earth = hillCfg.StepHeight - hillCfg.Cap
			G.box(
				hillFolder,
				"Earth",
				Vector3.new(sizeX - 0.8, earth, sizeZ - 0.8),
				CFrame.new(x, top - hillCfg.Cap - earth / 2, z),
				Kit.shade(biome.Wall, tone),
				Kit.DECOR
			)
			G.box(
				hillFolder,
				"Grass",
				Vector3.new(sizeX, hillCfg.Cap, sizeZ),
				CFrame.new(x, top - hillCfg.Cap / 2, z),
				Kit.shade(biome.Grass, tone),
				Kit.DECOR
			)
			table.insert(hills, {
				x0 = x - sizeX / 2,
				x1 = x + sizeX / 2,
				z0 = z - sizeZ / 2,
				z1 = z + sizeZ / 2,
				top = top,
			})
		end
	end
	for index = 1, hillCfg.Count do
		for _ = 1, heights.Tries do
			local x, z = randomPoint()
			local halfX = rng:NextNumber(hillCfg.Width[1], hillCfg.Width[2]) / 2
			local halfZ = rng:NextNumber(hillCfg.Depth[1], hillCfg.Depth[2]) / 2
			if math.abs(x) > hw then
				halfX, halfZ = halfZ, halfX -- sur les côtés, la longueur suit la falaise
			end
			if hillFits(x, z, halfX, halfZ) then
				raise(x, z, halfX, halfZ, index)
				break
			end
		end
	end

	-- Hauteur du sol sous une plante ; nil si son pied est à cheval sur le bord d'une marche
	local function groundAt(x: number, z: number, foot: number): number?
		local top = H
		for _, hill in hills do
			local dx = math.min(x - hill.x0, hill.x1 - x) -- distance aux bords, positive à l'intérieur
			local dz = math.min(z - hill.z0, hill.z1 - z)
			local inside = math.min(dx, dz)
			if math.abs(inside) < foot then
				return nil
			elseif inside > 0 then
				top = math.max(top, hill.top)
			end
		end
		return top
	end

	local assets = if ctx.Props then ctx.Props:FindFirstChild(heights.Folder) else nil
	if not assets then
		return
	end
	local function plant(parent: Instance, degrees: number, name: string, at: Vector3, scale: number)
		local asset = assets:FindFirstChild(name) :: Model
		local turn = CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
		local model = LaneProps.place(parent, asset, CFrame.new(at) * turn, scale)
		if not table.find(heights.Still, name) then
			sway(ctx, model, degrees)
		end
	end
	local function scaleOf(base: number): number
		return base * (1 + rng:NextNumber(-heights.ScaleJitter, heights.ScaleJitter))
	end

	-- Les couches : des tirages au hasard, gardés s'ils ne touchent aucun élément déjà posé
	local spots: { Spot } = {}
	local function isFree(x: number, z: number, radius: number): boolean
		for _, spot in spots do
			if math.sqrt((spot.x - x) ^ 2 + (spot.z - z) ^ 2) < spot.radius + radius then
				return false
			end
		end
		return true
	end
	for _, layer in heights.Layers do
		local folder = G.folder(root, layer.Name)
		for _ = 1, layer.Count do
			local name = LaneProps.pick(rng, layer.Assets)
			local scale = scaleOf(layer.Scale)
			local size = (assets:FindFirstChild(name) :: Model):GetExtentsSize()
			local radius = (size.X + size.Z) / 4 * scale * layer.Share
			for _ = 1, heights.Tries do
				local x, z = randomPoint()
				local distance = fromEdge(x, z)
				if not distance or distance < layer.From + radius or distance > layer.To then
					continue
				end
				local ground = groundAt(x, z, radius * 0.6)
				if ground and isFree(x, z, radius + layer.Gap) then
					table.insert(spots, { x = x, z = z, radius = radius })
					plant(folder, layer.Sway, name, Vector3.new(x, ground, z), scale)
					break
				end
			end
		end
	end

	-- Une plante sur chaque marche du mur avant (la première et la dernière restent nues)
	local steps = heights.Steps
	local stepFolder = G.folder(root, "Steps")
	for k = 1, lane.TerraceCount - 1 do
		for _, side in { -1, 1 } do
			local x = lane.Width / 2 + (k + 0.5) * lane.TerraceDepth
			local top = Layout.terraceTop(k, lane.CliffHeight, H, lane.TerraceCount)
			local at = Vector3.new(side * x, top, -cfg.FrontWallDepth * rng:NextNumber(0.4, 0.65))
			plant(stepFolder, steps.Sway, LaneProps.pick(rng, steps.Assets), at, scaleOf(steps.Scale))
		end
	end
end

return HubHeights
