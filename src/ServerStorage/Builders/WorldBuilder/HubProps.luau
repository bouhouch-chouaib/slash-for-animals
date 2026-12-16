--!strict
-- Décor du hub en blocs (doc 03 §5) : buissons et rochers au pied des falaises, touffes d'herbe que le
-- vent fait pencher. Les arbres des hauteurs sont dans HubHeights. Rien sur la pelouse centrale qui gêne
-- le jeu (doc 03 §6, règle 7) : seulement des touffes sans collision.

local CollectionService = game:GetService("CollectionService")

local HubProps = {}

local function bush(ctx: any, parent: Instance, cf: CFrame, scale: number, flowered: boolean)
	local G, Kit, props, rng = ctx.Geometry, ctx.Kit, ctx.Biomes.Props, ctx.Rng
	local leaf = Kit.vary(props.LeafDark, rng, 0.08)
	local list = {
		{ 0, 0, 0, 3.4, 1.7, 3, leaf },
		{ 0.4, 1.7, -0.2, 2.2, 1, 2, Kit.shade(props.Leaf, 0.05) },
		{ -1.9, 0, 0.9, 1.6, 1.1, 1.6, Kit.shade(props.Leaf, -0.05) },
	}
	if flowered then
		for _, p in { { 1, 1.75, -1.3 }, { -0.9, 1.72, -1.2 }, { 1.4, 1.2, 1.3 }, { -0.2, 2.72, 0.2 } } do
			table.insert(list, { p[1], p[2], p[3], 0.5, 0.35, 0.5, props.Blossom })
		end
	end
	Kit.blocks(G, parent, cf, list, Kit.DECOR, scale)
end

local function rock(ctx: any, parent: Instance, cf: CFrame, scale: number)
	local G, Kit, props, rng = ctx.Geometry, ctx.Kit, ctx.Biomes.Props, ctx.Rng
	local stone = Kit.vary(Kit.shade(props.Stone, -0.14), rng, 0.06)
	Kit.blocks(G, parent, cf, {
		{ 0, 0, 0, 2.8, 1.5, 2.3, stone },
		{ 0.5, 1.5, 0.2, 1.6, 0.8, 1.4, Kit.shade(props.Stone, -0.02) },
		{ -1.5, 0, 0.9, 1.3, 0.8, 1.2, Kit.shade(stone, -0.1) },
	}, Kit.SOFT, scale)
end

-- Brins trop fins pour porter des tenons : lisses, ils gardent leur vert
local SMOOTH = {
	Material = Enum.Material.SmoothPlastic,
	CanCollide = false,
	CanQuery = false,
	CanTouch = false,
	CastShadow = false,
}

-- Touffe d'herbe : quelques brins de tailles et de verts différents, ouverts vers l'extérieur. Chaque
-- brin penche autour de son pied (WindController).
local function tuft(ctx: any, parent: Instance, at: Vector3, rng: Random)
	local G = ctx.Geometry
	local look = ctx.World.Hub.Decor.Tuft
	local blades = rng:NextInteger(look.Blades[1], look.Blades[2])
	local turn = rng:NextNumber(0, math.pi * 2)
	for k = 1, blades do
		-- Le premier brin est au milieu, le plus haut ; les autres autour
		local middle = k == 1
		local height = look.Height[2] * (if middle then rng:NextNumber(0.75, 1) else rng:NextNumber(0.4, 0.75))
		height = math.max(height, look.Height[1])
		local foot = CFrame.new(at)
			* CFrame.Angles(0, turn + k * math.pi * 2 / math.max(blades - 1, 1), 0)
			* CFrame.new(0, 0, if middle then 0 else -look.Spread * rng:NextNumber(0.6, 1))
			* CFrame.Angles(if middle then 0 else -math.rad(look.Lean), 0, 0)
		local blade = G.box(
			parent,
			"Blade",
			Vector3.new(look.Width, height, look.Width),
			foot * CFrame.new(0, height / 2 - 0.05, 0),
			look.Colors[(k - 1) % #look.Colors + 1],
			SMOOTH
		)
		blade:SetAttribute("Sway", look.Sway)
		blade:SetAttribute("SwayFoot", height / 2)
		CollectionService:AddTag(blade, ctx.World.Tags.DecorSway)
	end
end

function HubProps.build(hub: Folder, ctx: any)
	local G, rng = ctx.Geometry, ctx.Rng
	local cfg, decor = ctx.World.Hub, ctx.World.Hub.Decor
	local F, hw = cfg.FloorY, cfg.Width / 2

	local function turned(x: number, y: number, z: number): CFrame
		return CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(90 * rng:NextInteger(0, 3)), 0)
	end

	-- Au pied des falaises : buissons et rochers, hors des stands, des panneaux et des plots. Rien derrière
	-- les plots : le fond de la cuvette n'est que de l'herbe
	local foot = G.folder(hub, "WallFoot")
	local frontFree = { cfg.Width / 2 - 4, math.abs(cfg.BladeShopX) + cfg.StandWidth / 2 + 9 } -- |x| libre au mur avant
	local spots = {}
	for _, side in { -1, 1 } do
		for _ = 1, 4 do
			table.insert(
				spots,
				Vector3.new(side * rng:NextNumber(frontFree[2], frontFree[1]), F, rng:NextNumber(2.5, 5))
			)
		end
		table.insert(spots, Vector3.new(side * (hw - 3.5), F, cfg.PlotFrontZ - 4))
		table.insert(spots, Vector3.new(side * (hw - 3), F, 3))
	end
	local bushes, rocks = decor.Bushes, decor.Rocks
	for index, p in spots do
		if index % 3 == 0 and rocks > 0 then
			rocks -= 1
			rock(ctx, foot, turned(p.X, p.Y, p.Z), rng:NextNumber(0.8, 1.4))
		elseif bushes > 0 then
			bushes -= 1
			bush(ctx, foot, turned(p.X, p.Y, p.Z), rng:NextNumber(0.9, 1.3), index % 2 == 0)
		end
	end

	HubProps.tufts(hub, ctx)
end

-- Touffes d'herbe : sur la pelouse centrale, loin du point d'apparition, de la bande et des zones des
-- stands, et derrière les plots. Tirage à part : leur nombre ne change pas le reste du décor.
function HubProps.tufts(hub: Instance, ctx: any)
	local cfg, decor = ctx.World.Hub, ctx.World.Hub.Decor
	local hw = cfg.Width / 2
	local rng = Random.new(decor.Seed + 1)
	local folder = ctx.Geometry.folder(hub, "LawnTufts")
	local standReach = cfg.StandDepth + cfg.StandZoneDepth + 3
	local function taken(x: number, z: number): boolean
		if math.abs(x - cfg.Spawn.X) < cfg.Spawn.Size and math.abs(z - cfg.Spawn.Z) < cfg.Spawn.Size then
			return true
		end
		local quests = cfg.Quests
		if math.abs(x - quests.X) < quests.Label.Width / 2 and z < quests.Z + quests.Chest.Ahead + 5 then
			return true
		end
		return z < standReach
			and (
				math.abs(x - cfg.BladeShopX) < cfg.StandWidth
				or math.abs(x - cfg.SellStandX) < cfg.StandWidth
				or math.abs(x - cfg.FreeChest.X) < cfg.FreeChest.Width
			)
	end
	local function scatter(count: number, z0: number, z1: number)
		local placed, tries = 0, 0
		while placed < count and tries < count * 20 do
			tries += 1
			local x, z = rng:NextNumber(-hw + 6, hw - 6), rng:NextNumber(z0, z1)
			if not taken(x, z) then
				placed += 1
				tuft(ctx, folder, Vector3.new(x, cfg.FloorY, z), rng)
			end
		end
	end
	scatter(decor.LawnTufts, cfg.LaunchStrip.Depth + 3, cfg.PlotFrontZ - cfg.DummySpot.Clear - 2)
	scatter(decor.BackTufts, cfg.PlotFrontZ + cfg.PlotSize + 4, cfg.Depth - 3)
end

return HubProps
