--!strict
-- Décor du hub en blocs (doc 03 §5) : buissons et rochers au pied des falaises, touffes d'herbe. Aucun
-- arbre sur le tour des falaises ; les nuages sont ceux du ciel. Rien sur la pelouse centrale
-- qui gêne le jeu (doc 03 §6, règle 7) : seulement des touffes sans collision.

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

-- Touffe de 3 brins, avec parfois une ou deux fleurs
local function clump(ctx: any, parent: Instance, cf: CFrame, flowers: number)
	local G, Kit, props, rng = ctx.Geometry, ctx.Kit, ctx.Biomes.Props, ctx.Rng
	local biome = ctx.Biomes.ById.Hub
	local list = {
		{ 0, 0, 0, 0.35, 1, 0.35, Kit.shade(biome.Grass, 0.18) },
		{ 0.4, 0, 0.2, 0.3, 0.7, 0.3, Kit.shade(biome.Grass, -0.16) },
		{ -0.35, 0, -0.15, 0.3, 0.55, 0.3, Kit.shade(biome.Grass, 0.08) },
	}
	local petals = { props.Blossom, props.Energy, props.WarmWhite }
	for k = 1, flowers do
		local fx, fz = (k - 1.5) * 1.3 + rng:NextNumber(-0.2, 0.2), 0.7 + rng:NextNumber(-0.3, 0.3)
		local height = 0.8 + rng:NextNumber(0, 0.5)
		local petal = petals[rng:NextInteger(1, #petals)]
		table.insert(list, { fx, 0, fz, 0.2, height, 0.2, props.Leaf })
		table.insert(list, { fx, height, fz, 0.7, 0.45, 0.7, petal })
		table.insert(list, { fx, height + 0.45, fz, 0.3, 0.2, 0.3, Kit.shade(props.Energy, -0.1) })
	end
	Kit.blocks(G, parent, cf, list, Kit.DECOR)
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

	-- Pelouse centrale : quelques touffes seules, loin du point d'apparition et de la bande
	local tufts = G.folder(hub, "LawnTufts")
	local placed, tries = 0, 0
	local dummyFront = cfg.PlotFrontZ - cfg.DummySpot.Clear
	while placed < decor.LawnTufts and tries < decor.LawnTufts * 20 do
		tries += 1
		local x = rng:NextNumber(-hw + 8, hw - 8)
		local z = rng:NextNumber(cfg.LaunchStrip.Depth + 6, dummyFront - 2)
		local nearSpawn = math.abs(x - cfg.Spawn.X) < cfg.Spawn.Size and math.abs(z - cfg.Spawn.Z) < cfg.Spawn.Size
		if not nearSpawn then
			placed += 1
			clump(ctx, tufts, turned(x, F, z), 0)
		end
	end
end

return HubProps
