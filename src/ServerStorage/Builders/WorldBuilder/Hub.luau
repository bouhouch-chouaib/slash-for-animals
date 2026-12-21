--!strict
-- Hub en blocs (doc 03 §5) : cuvette entourée de falaises coiffées d'herbe, ouverte sur le canyon.
-- Rangée de 6 plots clôturés face au canyon, bande de lancement commune en travers de l'entrée,
-- Blade Shop et stand de vente adossés au mur avant, classements et panneau d'événement sur les côtés.
-- Chaque élément a son module (HubCliffs, HubPlot, HubStands, HubBoards, HubProps, HubHeights).
-- Les noms lus par les services (Plot_i, LaunchStrip/Pad, Center/BladeShop/Zone…) y sont rappelés.

local CollectionService = game:GetService("CollectionService")

local HubBoards = require(script.Parent.HubBoards)
local HubCliffs = require(script.Parent.HubCliffs)
local HubHeights = require(script.Parent.HubHeights)
local HubPlot = require(script.Parent.HubPlot)
local HubProps = require(script.Parent.HubProps)
local HubStands = require(script.Parent.HubStands)
local Kit = require(script.Parent.Kit)

local Hub = {}

-- Bande de lancement : tout le monde lance et saute d'ici. `Pad` est lue par LaunchService et
-- LaunchController ; le reste est peint ou posé dessus, sans collision.
local function launchStrip(hub: Folder, ctx: any)
	local World, G, props = ctx.World, ctx.Geometry, ctx.Biomes.Props
	local cfg = World.Hub
	local stripCfg = cfg.LaunchStrip
	local F, inner = cfg.FloorY, World.Lane.Width / 2
	local top = F + stripCfg.Thickness
	local strip = G.model(hub, "LaunchStrip")
	local pad = G.span(
		strip,
		"Pad",
		Vector3.new(-inner, F, stripCfg.EdgeWidth),
		Vector3.new(inner, top, stripCfg.Depth),
		props.Slash -- pas de Neon ici : il délave l'orange signature vers le jaune
	)
	G.span(
		strip,
		"Edge",
		Vector3.new(-inner, F, 0),
		Vector3.new(inner, top, stripCfg.EdgeWidth),
		props.Energy,
		{ Material = Enum.Material.Neon }
	)
	strip.PrimaryPart = pad

	-- Dalles : une sur deux plus sombre, chevrons blancs pointés vers le canyon, liseré arrière
	local paint = G.folder(strip, "Paint")
	local padDepth = stripCfg.Depth - stripCfg.EdgeWidth
	local tiles = math.max(1, math.round(inner * 2 / padDepth))
	local tileWidth = inner * 2 / tiles
	local midZ = stripCfg.EdgeWidth + padDepth / 2
	local s = stripCfg.ChevronSize
	-- Chaque bloc parcourt la dalle plus sa propre profondeur : les flèches se suivent à intervalle égal
	local rows = World.GroundMarks.March.Rows
	local period = (padDepth + s) / rows
	local chevrons = {}
	local origin = CFrame.new(0, top, 0)
	local list = {
		{ 0, 0, stripCfg.Depth + 0.25, inner * 2, 0.04, 0.5, props.WarmWhite },
	}
	for k = 0, tiles - 1 do
		local x = -inner + (k + 0.5) * tileWidth
		if k % 2 == 1 then
			table.insert(list, { x, 0, midZ, tileWidth, 0.03, padDepth, Kit.shade(props.Slash, stripCfg.TileShade) })
		end
		for row = 1, rows do
			for step = -2, 2 do
				-- pointe du chevron vers -Z (le canyon)
				local z = stripCfg.EdgeWidth + (row - 0.5) * period - 1 + math.abs(step) * s
				table.insert(chevrons, { x + step * s, 0.03, z, s, 0.03, s, props.WarmWhite, "Chevron" })
			end
		end
	end
	Kit.blocks(G, paint, origin, list, Kit.DECOR)
	-- GroundMarksController les fait avancer, du liseré arrière au bord du canyon
	for _, block in Kit.blocks(G, paint, origin, chevrons, Kit.DECOR) do
		block:SetAttribute("From", stripCfg.Depth)
		block:SetAttribute("To", stripCfg.EdgeWidth)
		block:SetAttribute("Depth", s)
		CollectionService:AddTag(block, World.Tags.MarkMarch)
	end
end

function Hub.build(hub: Folder, ctx: any)
	local World, Biomes, G = ctx.World, ctx.Biomes, ctx.Geometry
	local cfg, lane = World.Hub, World.Lane
	local biome = Biomes.ById.Hub
	local F = cfg.FloorY
	local inner = lane.Width / 2
	local hw = cfg.Width / 2
	local outer = World.Plateau.HalfWidth
	local depth = cfg.Depth
	local back = depth + World.Plateau.BackMargin
	local underFloor = F - cfg.GroundThickness
	ctx.Kit = Kit
	ctx.Rng = Random.new(cfg.Decor.Seed)

	-- Sol de la cuvette : dalles en damier, un vert foncé et un vert clair
	local ground = G.folder(hub, "Ground")
	local tile, tones = cfg.LawnTile, cfg.Tones
	local dark, light = Kit.shade(biome.Ground[1], tones.Dark), Kit.shade(biome.Ground[1], tones.Light)
	for i = 0, math.ceil(cfg.Width / tile) - 1 do
		for j = 0, math.ceil(depth / tile) - 1 do
			G.span(
				ground,
				`Tile_{i}_{j}`,
				Vector3.new(-hw + i * tile, underFloor, j * tile),
				Vector3.new(math.min(-hw + (i + 1) * tile, hw), F, math.min((j + 1) * tile, depth)),
				if (i + j) % 2 == 0 then dark else light
			)
		end
	end
	-- Falaise sous la bande de lancement, vue depuis le canyon
	G.span(
		ground,
		"HeadCliff",
		Vector3.new(-inner, 0, 0),
		Vector3.new(inner, underFloor, cfg.FrontWallDepth),
		biome.Wall
	)

	HubCliffs.build(hub, ctx)
	launchStrip(hub, ctx)

	-- Murs invisibles tout autour de la cuvette, du sol du hub jusqu'au ciel : on ne saute pas dans le canyon, et on
	-- ne sort pas par le haut des falaises (ni par les marches du mur avant) pour redescendre dans le couloir.
	-- Ceux des falaises sont noyés dans la roche : ils n'agissent qu'au-dessus. Le saut Sniper et le retour à la
	-- base déplacent le perso ancré : ces murs ne les gênent pas.
	local guards = G.folder(hub, "Guards")
	local up, t = F + cfg.GuardHeight, cfg.GuardThickness
	G.invisible(guards, "RimGuard", Vector3.new(-hw - t, F, -t), Vector3.new(hw + t, up, 0), true)
	G.invisible(guards, "LeftGuard", Vector3.new(-hw - t, F, -t), Vector3.new(-hw, up, depth + t), true)
	G.invisible(guards, "RightGuard", Vector3.new(hw, F, -t), Vector3.new(hw + t, up, depth + t), true)
	G.invisible(guards, "BackGuard", Vector3.new(-hw - t, F, depth), Vector3.new(hw + t, up, depth + t), true)

	local plots = G.folder(hub, "Plots")
	for i = 1, cfg.PlotCount do
		HubPlot.build(plots, i, ctx)
	end

	HubStands.build(G.folder(hub, "Center"), ctx)
	HubBoards.build(G.folder(hub, "Boards"), ctx)
	HubProps.build(hub, ctx)
	HubHeights.build(hub, ctx)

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
