--!strict
-- Hub en greybox (doc 03 §5) : cuvette entourée de falaises coiffées d'herbe, ouverte sur le canyon.
-- Rangée de 6 plots clôturés face au canyon, bande de lancement commune en travers de l'entrée,
-- Blade Shop et stand de vente adossés au mur avant, classements et panneau d'événement sur les côtés.
-- Les noms (Plot_i, Slot_k, DummySpot, DummySign, SlotSign, LaunchStrip, Counter, NpcSpot, Zone)
-- sont lus par les services des étapes suivantes : ne pas les renommer sans eux.

local Hub = {}

local GHOST = { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }

-- Stand avec comptoir, auvent rayé, enseigne et zone d'interaction, dos au mur avant (face vers +Z)
local function stand(parent: Instance, name: string, x: number, awning: string, textKey: string, ctx: any): Model
	local G, props = ctx.Geometry, ctx.Biomes.Props
	local hub = ctx.World.Hub
	local W, D, Hs = hub.StandWidth, hub.StandDepth, hub.StandHeight
	local position = Vector3.new(x, hub.FloorY, D / 2 + 0.5)
	local cf = CFrame.lookAt(position, position + Vector3.zAxis) -- -Z local = vers le hub
	local model = G.model(parent, name)

	G.box(model, "Counter", Vector3.new(W, 4, 2), cf * CFrame.new(0, 2, -D / 2 + 1), props.Wood)
	G.box(model, "BackWall", Vector3.new(W, Hs, 1), cf * CFrame.new(0, Hs / 2, D / 2 - 0.5), props.Wood)
	for _, side in { -1, 1 } do
		G.box(
			model,
			"Post",
			Vector3.new(1, Hs, 1),
			cf * CFrame.new(side * (W / 2 - 0.5), Hs / 2, -D / 2 + 0.5),
			props.Wood
		)
	end

	-- Auvent : bandes alternées, inclinées vers l'avant
	local stripes = 7
	for j = 1, stripes do
		local sx = -W / 2 + (j - 0.5) * W / stripes
		G.box(
			model,
			"Awning",
			Vector3.new(W / stripes, 0.4, D + 3),
			cf * CFrame.new(sx, Hs + 0.6, -1.5) * CFrame.Angles(math.rad(-12), 0, 0),
			if j % 2 == 1 then awning else props.WarmWhite
		)
	end

	local sign =
		G.box(model, "Sign", Vector3.new(W * 0.8, 3, 0.5), cf * CFrame.new(0, Hs + 3.4, -D / 2 + 0.5), props.Wood)
	G.label(sign, Enum.NormalId.Front, textKey, ctx.text(textKey), props)

	-- Zone d'interaction au sol devant le comptoir
	G.box(
		model,
		"Zone",
		Vector3.new(W - 4, 0.2, hub.StandZoneDepth),
		cf * CFrame.new(0, 0.1, -D / 2 - hub.StandZoneDepth / 2 - 1),
		props.WarmWhite,
		{ Transparency = 0.6, CanCollide = false, CastShadow = false }
	)

	model.PrimaryPart = model:FindFirstChild("Counter") :: BasePart
	return model
end

-- Clôture en bois autour d'un plot, avec un portillon ouvert au milieu du côté avant (-Z local)
local function fence(plot: Instance, cf: CFrame, ctx: any)
	local G, props, cfg = ctx.Geometry, ctx.Biomes.Props, ctx.World.Hub
	local folder = G.folder(plot, "Fence")
	local half, gate, h = cfg.PlotSize / 2, cfg.GateWidth / 2, cfg.FenceHeight
	-- Tracé : du bord droit du portillon, tour complet, jusqu'au bord gauche du portillon
	local path = {
		Vector3.new(gate, 0, -half),
		Vector3.new(half, 0, -half),
		Vector3.new(half, 0, half),
		Vector3.new(-half, 0, half),
		Vector3.new(-half, 0, -half),
		Vector3.new(-gate, 0, -half),
	}
	for s = 1, #path - 1 do
		local a, b = path[s], path[s + 1]
		local length = (b - a).Magnitude
		local mid = (a + b) / 2
		local alongX = math.abs(b.X - a.X) > math.abs(b.Z - a.Z)
		for _, y in cfg.FenceRailHeights do
			G.box(
				folder,
				"Rail",
				if alongX then Vector3.new(length, 0.5, 0.4) else Vector3.new(0.4, 0.5, length),
				cf * CFrame.new(mid.X, y, mid.Z),
				props.Wood
			)
		end
		local count = math.max(1, math.round(length / cfg.FencePostSpacing))
		for k = if s == 1 then 0 else 1, count do
			local p = a:Lerp(b, k / count)
			G.box(folder, "Post", Vector3.new(0.8, h, 0.8), cf * CFrame.new(p.X, h / 2, p.Z), props.Wood)
		end
	end
end

-- Panneau en bois planté devant la clôture (le texte et le prix arrivent à l'étape 3)
local function signpost(plot: Instance, name: string, cf: CFrame, ctx: any)
	local G, props = ctx.Geometry, ctx.Biomes.Props
	local model = G.model(plot, name)
	for _, side in { -1, 1 } do
		G.box(model, "Post", Vector3.new(0.6, 4.5, 0.6), cf * CFrame.new(side * 2.6, 2.25, 0), props.Wood)
	end
	local board = G.box(model, "Board", Vector3.new(6.4, 3, 0.5), cf * CFrame.new(0, 3.2, -0.5), props.Wood)
	model.PrimaryPart = board
end

function Hub.build(hub: Folder, ctx: any)
	local World, Biomes, Layout, G = ctx.World, ctx.Biomes, ctx.Layout, ctx.Geometry
	local cfg, lane = World.Hub, World.Lane
	local biome = Biomes.ById.Hub
	local props = Biomes.Props
	local H = lane.WallHeight
	local F = cfg.FloorY
	local cap = lane.GrassCap
	local inner = lane.Width / 2
	local hw = cfg.Width / 2
	local outer = World.Plateau.HalfWidth
	local depth = cfg.Depth
	local back = depth + World.Plateau.BackMargin
	local underFloor = F - cfg.GroundThickness

	-- Sol de la cuvette : bandes de pelouse tondue
	local ground = G.folder(hub, "Ground")
	local bands = math.ceil(depth / lane.BandWidth)
	for b = 0, bands - 1 do
		G.span(
			ground,
			`Band_{b}`,
			Vector3.new(-hw, underFloor, b * lane.BandWidth),
			Vector3.new(hw, F, math.min((b + 1) * lane.BandWidth, depth)),
			biome.Ground[b % 2 + 1]
		)
	end
	-- Falaise sous la bande de lancement, vue depuis le canyon
	G.span(
		ground,
		"HeadCliff",
		Vector3.new(-inner, 0, 0),
		Vector3.new(inner, underFloor, cfg.FrontWallDepth),
		biome.Wall
	)

	-- Falaises autour de la cuvette, jusqu'au plateau
	local cliffs = G.folder(hub, "Cliffs")
	local function cliff(name: string, a: Vector3, b: Vector3)
		G.span(cliffs, name, a, Vector3.new(b.X, H - cap, b.Z), biome.Wall)
		G.span(cliffs, name .. "_Grass", Vector3.new(a.X, H - cap, a.Z), b, biome.Grass)
	end
	cliff("Left", Vector3.new(-outer, underFloor, 0), Vector3.new(-hw, H, depth))
	cliff("Right", Vector3.new(hw, underFloor, 0), Vector3.new(outer, H, depth))
	cliff("Back", Vector3.new(-outer, underFloor, depth), Vector3.new(outer, H, back))
	-- Mur avant, de part et d'autre de l'entrée du canyon (descend jusqu'au sol du couloir)
	cliff("FrontLeft", Vector3.new(-outer, 0, -cfg.FrontWallDepth), Vector3.new(-inner, H, 0))
	cliff("FrontRight", Vector3.new(inner, 0, -cfg.FrontWallDepth), Vector3.new(outer, H, 0))

	-- Herbe qui déborde en dents irrégulières en haut des falaises
	local dripFolder = G.folder(hub, "GrassDrips")
	local function drips(a: Vector3, b: Vector3, normal: Vector3)
		local length = (b - a).Magnitude
		local dir = (b - a).Unit
		local alongX = math.abs(dir.X) > 0.5
		local dd = cfg.DripDepth
		local function size(len: number, height: number): Vector3
			return if alongX then Vector3.new(len, height, dd) else Vector3.new(dd, height, len)
		end
		local mid = (a + b) / 2 + normal * dd / 2
		G.box(dripFolder, "Lip", size(length, cap), CFrame.new(mid.X, H - cap / 2, mid.Z), biome.Grass)
		local count = math.max(1, math.floor(length / cfg.DripWidth))
		local width = length / count
		for k = 0, count - 1 do
			local height = cfg.DripHeights[k % #cfg.DripHeights + 1]
			local c = a + dir * (k + 0.5) * width + normal * dd / 2
			G.box(
				dripFolder,
				"Drip",
				size(width, height),
				CFrame.new(c.X, H - cap - height / 2, c.Z),
				biome.Grass,
				{ CanCollide = false }
			)
		end
	end
	drips(Vector3.new(-hw, 0, 0), Vector3.new(-hw, 0, depth), Vector3.xAxis)
	drips(Vector3.new(hw, 0, 0), Vector3.new(hw, 0, depth), -Vector3.xAxis)
	drips(Vector3.new(-hw, 0, depth), Vector3.new(hw, 0, depth), -Vector3.zAxis)
	drips(Vector3.new(-hw, 0, 0), Vector3.new(-inner, 0, 0), Vector3.zAxis)
	drips(Vector3.new(inner, 0, 0), Vector3.new(hw, 0, 0), Vector3.zAxis)

	-- Bande de lancement : tout le monde lance et saute d'ici (étapes 4 et 5)
	local stripCfg = cfg.LaunchStrip
	local strip = G.model(hub, "LaunchStrip")
	local pad = G.span(
		strip,
		"Pad",
		Vector3.new(-inner, F, stripCfg.EdgeWidth),
		Vector3.new(inner, F + stripCfg.Thickness, stripCfg.Depth),
		props.Slash -- pas de Neon ici : il délave l'orange signature vers le jaune
	)
	G.span(
		strip,
		"Edge",
		Vector3.new(-inner, F, 0),
		Vector3.new(inner, F + stripCfg.Thickness, stripCfg.EdgeWidth),
		props.Energy,
		{ Material = Enum.Material.Neon }
	)
	strip.PrimaryPart = pad

	-- Mur invisible au bord du canyon : on ne tombe pas en marchant.
	-- Le saut du mode Sniper (étape 5) devra l'ignorer (groupe de collision).
	local guards = G.folder(hub, "Guards")
	G.invisible(guards, "RimGuard", Vector3.new(-inner, F, -1), Vector3.new(inner, F + cfg.GuardHeight, 0), true)

	-- Plots : une rangée face au canyon
	local plots = G.folder(hub, "Plots")
	local ps = cfg.PlotSize
	local half = ps / 2
	for i = 1, cfg.PlotCount do
		local x = Layout.plotX(i, cfg.PlotCount, cfg.PlotSpacing)
		local cf = CFrame.new(x, F, cfg.PlotFrontZ + half) -- -Z local = portillon, vers le canyon
		local plot = G.model(plots, `Plot_{i}`)
		plot:SetAttribute("PlotIndex", i)

		local floor = G.box(plot, "Floor", Vector3.new(ps, 0.2, ps), cf * CFrame.new(0, 0.1, 0), biome.Ground[1])
		plot.PrimaryPart = floor
		fence(plot, cf, ctx)

		-- Emplacements d'animaux (8 au départ)
		local slots = G.folder(plot, "Slots")
		for r, rowZ in cfg.SlotRowsLocalZ do
			for c = 1, cfg.SlotColumns do
				local k = (r - 1) * cfg.SlotColumns + c
				local sx = (c - (cfg.SlotColumns + 1) / 2) * cfg.SlotSpacing
				local slot = G.box(
					slots,
					`Slot_{k}`,
					Vector3.new(cfg.SlotSize, 0.3, cfg.SlotSize),
					cf * CFrame.new(sx, 0.35, rowZ),
					biome.Ground[2]
				)
				slot:SetAttribute("SlotIndex", k)
			end
		end

		-- Panneaux de part et d'autre du portillon : mannequin et emplacements (étape 3)
		local signZ = -half - cfg.SignGap
		signpost(plot, "DummySign", cf * CFrame.new(-cfg.SignOffsetX, 0, signZ), ctx)
		signpost(plot, "SlotSign", cf * CFrame.new(cfg.SignOffsetX, 0, signZ), ctx)

		-- Socle de dalles du mannequin, devant le plot (mannequin à l'étape 3)
		local spot = cfg.DummySpot
		local spotZ = -half - spot.Front
		local tile = spot.Size / 2 - 0.3
		for _, offset in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
			G.box(
				plot,
				"DummyTile",
				Vector3.new(tile, 0.4, tile),
				cf * CFrame.new(spot.X + offset[1] * spot.Size / 4, 0.2, spotZ + offset[2] * spot.Size / 4),
				props.Stone
			)
		end
		local anchor = G.box(plot, "DummySpot", Vector3.one, cf * CFrame.new(spot.X, 0.9, spotZ), props.Stone, GHOST)
		anchor:SetAttribute("PlotIndex", i)
	end

	-- Stands, de part et d'autre de l'entrée du canyon
	local center = G.folder(hub, "Center")
	stand(center, "BladeShop", cfg.BladeShopX, props.Slash, "World.BladeShop", ctx)
	local sellStand = stand(center, "SellStand", cfg.SellStandX, props.SellRed, "World.Sell", ctx)
	-- Place du PNJ Vente, derrière le comptoir (modèle voxel à l'étape 9, jamais en Parts primitives)
	local counter = sellStand.PrimaryPart :: BasePart
	G.box(sellStand, "NpcSpot", Vector3.new(2, 5, 2), counter.CFrame * CFrame.new(0, 0.5, 2.5), props.WarmWhite, GHOST)

	-- Coffre gratuit, entre le Blade Shop et la bande de lancement (après la V0)
	local chestCfg = cfg.FreeChest
	local chest = G.model(center, "FreeChest")
	local chestCf = CFrame.new(chestCfg.X, F, chestCfg.Z)
	local base = G.box(
		chest,
		"Base",
		Vector3.new(chestCfg.Width, chestCfg.Height * 0.6, chestCfg.Depth),
		chestCf * CFrame.new(0, chestCfg.Height * 0.3, 0),
		props.Wood
	)
	G.box(
		chest,
		"Lid",
		Vector3.new(chestCfg.Width + 0.4, chestCfg.Height * 0.4, chestCfg.Depth + 0.4),
		chestCf * CFrame.new(0, chestCfg.Height * 0.8, 0),
		props.Energy
	)
	chest.PrimaryPart = base

	-- Classements sur le mur droit, panneau d'événement sur le mur gauche (contenu après la V0)
	local boards = G.folder(hub, "Boards")
	local lb = cfg.Leaderboards
	for n = 1, lb.Count do
		local z = lb.FirstZ + (n - 1) * lb.Spacing
		local board = G.model(boards, `Leaderboard_{n}`)
		local y = F + lb.Bottom + lb.Height / 2
		G.box(board, "Frame", Vector3.new(1, lb.Height, lb.Width), CFrame.new(hw - 0.5, y, z), props.Energy)
		board.PrimaryPart =
			G.box(board, "Panel", Vector3.new(0.4, lb.Height - 2, lb.Width - 2), CFrame.new(hw - 1.2, y, z), props.Ink)
	end
	local eb = cfg.EventBoard
	local eventBoard = G.model(boards, "EventBoard")
	local ey = F + eb.Bottom + eb.Height / 2
	G.box(eventBoard, "Frame", Vector3.new(1, eb.Height, eb.Width), CFrame.new(-hw + 0.5, ey, eb.Z), props.Wood)
	eventBoard.PrimaryPart = G.box(
		eventBoard,
		"Panel",
		Vector3.new(0.4, eb.Height - 3, eb.Width - 3),
		CFrame.new(-hw + 1.2, ey, eb.Z),
		props.WarmWhite
	)

	-- Point d'apparition, sur la pelouse centrale
	local spawnCfg = cfg.Spawn
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Size = Vector3.new(spawnCfg.Size, 1, spawnCfg.Size)
	spawn.CFrame = CFrame.new(spawnCfg.X, F + 0.5, spawnCfg.Z) -- face au canyon (-Z)
	spawn.Parent = hub

	-- Volume du hub (éclairage)
	G.bounds(hub, Vector3.new(-outer, 0, 0), Vector3.new(outer, lane.BoundsHeight, back), "Hub")
end

return Hub
