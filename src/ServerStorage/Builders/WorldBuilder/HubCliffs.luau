--!strict
-- Falaises de la cuvette du hub (doc 03 §5) : un bloc plein par mur, habillé de blocs de terre en
-- damier foncé / clair, un sur deux en relief, coiffé d'herbe qui déborde en dents irrégulières,
-- d'où pendent quelques lianes. Le mur avant descend en marches vers l'entrée du canyon ; l'herbe de
-- ses marches basses est un damier de carreaux à fleur. Aucune pièce n'en chevauche une autre : les
-- dents d'herbe s'arrêtent aux angles rentrants et couvrent les angles saillants.

local HubCliffs = {}

type Face = {
	top: number, -- haut de l'herbe
	bottom: number, -- pied du mur (sol du hub, marche du dessous, fond du canyon)
	floor: ((Vector3) -> number)?, -- hauteur sous laquelle ni dent ni liane ne descend (panneaux, stands)
	blocks: boolean, -- blocs de terre en damier sur la face
	-- Portion de la face (en studs depuis `a`) qui porte des dents : moins que la face à un angle
	-- rentrant (la face voisine le couvre), plus qu'elle à un angle saillant
	dripFrom: number?,
	dripTo: number?,
}

function HubCliffs.build(hub: Folder, ctx: any)
	local World, G, Kit, Layout, rng = ctx.World, ctx.Geometry, ctx.Kit, ctx.Layout, ctx.Rng
	local cfg, lane = World.Hub, World.Lane
	local biome = ctx.Biomes.ById.Hub
	local leaf = ctx.Biomes.Props.Leaf
	local H, F, cap = lane.WallHeight, cfg.FloorY, lane.GrassCap
	local inner, hw, outer = lane.Width / 2, cfg.Width / 2, World.Plateau.HalfWidth
	local depth = cfg.Depth
	local back = depth + World.Plateau.BackMargin
	local underFloor = F - cfg.GroundThickness
	local frontDepth = cfg.FrontWallDepth
	local tones = cfg.Tones
	local grassDark, grassLight = Kit.shade(biome.Grass, tones.Dark), Kit.shade(biome.Grass, tones.Light)

	-- Les murs pleins, jusqu'au plateau
	local cliffs = G.folder(hub, "Cliffs")
	local function cliff(name: string, a: Vector3, b: Vector3)
		G.span(cliffs, name, a, Vector3.new(b.X, b.Y - cap, b.Z), biome.Wall)
		G.span(cliffs, name .. "_Grass", Vector3.new(a.X, b.Y - cap, a.Z), b, biome.Grass)
	end
	cliff("Left", Vector3.new(-outer, underFloor, 0), Vector3.new(-hw, H, depth))
	cliff("Right", Vector3.new(hw, underFloor, 0), Vector3.new(outer, H, depth))
	cliff("Back", Vector3.new(-outer, underFloor, depth), Vector3.new(outer, H, back))

	-- Mur avant, de part et d'autre de l'entrée du canyon (depuis le fond du canyon) : une falaise puis
	-- des marches qui montent jusqu'au plateau ; la dernière marche est le plateau, d'herbe pleine
	local tiles = G.folder(hub, "GrassTiles")
	local tile = cfg.StepTile
	local steps = {}
	for k = 0, lane.TerraceCount do
		local top = Layout.terraceTop(k, lane.CliffHeight, H, lane.TerraceCount)
		local x0 = inner + k * lane.TerraceDepth
		local x1 = if k == lane.TerraceCount then outer else x0 + lane.TerraceDepth
		local below = if k == 0 then 0 else steps[k].top
		table.insert(steps, { x0 = x0, x1 = math.min(x1, hw), top = top, bottom = below })
		for _, side in { -1, 1 } do
			local name = `Front{if side > 0 then "Right" else "Left"}_{k}`
			if k == lane.TerraceCount then
				cliff(name, Vector3.new(side * x0, 0, -frontDepth), Vector3.new(side * x1, top, 0))
				continue
			end
			G.span(
				cliffs,
				name,
				Vector3.new(side * x0, 0, -frontDepth),
				Vector3.new(side * x1, top - cap, 0),
				biome.Wall
			)
			for i = 0, math.round((x1 - x0) / tile) - 1 do
				for j = 0, math.round(frontDepth / tile) - 1 do
					G.box(
						tiles,
						"Tile",
						Vector3.new(tile, cap, tile),
						CFrame.new(side * (x0 + (i + 0.5) * tile), top - cap / 2, -(j + 0.5) * tile),
						if (i + j) % 2 == 0 then grassDark else grassLight
					)
				end
			end
		end
	end

	-- Habillage d'une face (type Face) : `a` → `b` au pied du mur, `normal` vers l'extérieur de la face
	local blocks = G.folder(hub, "CliffBlocks")
	local grass = G.folder(hub, "GrassDrips")
	local vinesFolder = G.folder(hub, "Vines")
	local fc, vines, tip = cfg.Facade, cfg.Vines, cfg.DripTip
	local wallDark, wallLight = Kit.shade(biome.Wall, tones.Dark), Kit.shade(biome.Wall, tones.Light)
	local stemColor, leafColor = Kit.shade(leaf, tones.Dark), Kit.shade(leaf, tones.Light)
	local rowHeight = (H - cap - F) / fc.Rows
	local previousDrop = 0

	local function vine(foot: Vector3, dir: Vector3, normal: Vector3, hang: number, lowest: number, along: number)
		local segments = math.min(
			rng:NextInteger(vines.Segments[1], vines.Segments[2]),
			math.floor((hang - lowest) / vines.SegmentHeight)
		)
		if segments < 2 then
			return
		end
		local function size(across: number, height: number, deep: number): Vector3
			return if math.abs(dir.X) > 0.5
				then Vector3.new(across, height, deep)
				else Vector3.new(deep, height, across)
		end
		local model = G.model(vinesFolder, "Vine")
		local stem = foot + dir * along + normal * vines.Depth
		for s = 0, segments - 1 do
			local sway = if s % 2 == 0 then 0 else vines.Sway * (if rng:NextNumber() < 0.5 then -1 else 1)
			local q = stem + dir * sway
			local y = hang - (s + 0.5) * vines.SegmentHeight
			G.box(
				model,
				"Stem",
				size(vines.Width, vines.SegmentHeight + 0.05, vines.Width),
				CFrame.new(q.X, y, q.Z),
				stemColor,
				Kit.DECOR
			)
			if s > 0 and rng:NextNumber() < vines.LeafChance then
				local sideways = (vines.Width + vines.LeafSize) / 2 - 0.1
				local l = q + dir * (if s % 2 == 0 then sideways else -sideways)
				G.box(
					model,
					"Leaf",
					size(vines.LeafSize, vines.LeafSize * 0.7, vines.Width * 0.8),
					CFrame.new(l.X, y, l.Z),
					leafColor,
					Kit.DECOR
				)
			end
		end
		-- Bout de la liane : une feuille un peu plus grosse
		G.box(
			model,
			"Tip",
			size(vines.LeafSize, vines.LeafSize, vines.Width * 0.8),
			CFrame.new(stem.X, hang - segments * vines.SegmentHeight - vines.LeafSize / 2 + 0.2, stem.Z),
			leafColor,
			Kit.DECOR
		)
	end

	local function face(a: Vector3, b: Vector3, normal: Vector3, opts: Face)
		local length = (b - a).Magnitude
		local dir = (b - a).Unit
		local alongX = math.abs(dir.X) > 0.5
		local top, bottom = opts.top, opts.bottom
		local y0, y1 = bottom, top - cap
		local rows = math.max(1, math.round((y1 - y0) / rowHeight))
		local blockHeight = (y1 - y0) / rows
		local columns = math.max(1, math.round(length / math.min(blockHeight, rowHeight)))
		local width = length / columns
		local function size(across: number, height: number, deep: number): Vector3
			return if alongX then Vector3.new(across, height, deep) else Vector3.new(deep, height, across)
		end
		-- Dents à la mesure du mur : courtes sur les marches basses du mur avant (chaque hauteur une
		-- seule fois : avec deux fois la même, « jamais deux dents égales » tournerait sans fin)
		local drops = {}
		for _, d in cfg.DripHeights do
			if d <= (top - bottom) * cfg.DripMaxShare and not table.find(drops, d) then
				table.insert(drops, d)
			end
		end
		if #drops == 0 then
			drops = { math.min(table.unpack(cfg.DripHeights)) }
		end
		local dripFrom, dripTo = opts.dripFrom or 0, opts.dripTo or length
		for c = 0, columns - 1 do
			local foot = a + dir * ((c + 0.5) * width)
			for r = 0, if opts.blocks then rows - 1 else -1 do
				-- Un bloc par case : foncé et en relief, ou clair et à fleur du mur
				local checker = (r + c) % 2 == 1
				local relief = if checker then fc.Relief else fc.Flat
				if rng:NextNumber() < fc.BumpChance then
					relief += fc.Bump
				end
				local p = foot + normal * (relief / 2)
				G.box(
					blocks,
					"Block",
					size(width, blockHeight, relief),
					CFrame.new(p.X, y0 + (r + 0.5) * blockHeight, p.Z),
					if checker then wallDark else wallLight,
					Kit.DECOR
				)
			end
			-- Herbe : un bloc par colonne, du plateau jusqu'au bas de sa dent (jamais deux dents égales
			-- côte à côte), jamais sous `floor` ; la dernière colonne va jusqu'à `dripTo`
			local lo = math.max(c * width, dripFrom)
			local hi = math.min(if c == columns - 1 then math.max(length, dripTo) else (c + 1) * width, dripTo)
			if hi - lo < cfg.DripDepth / 2 then
				continue
			end
			local span = hi - lo
			local center = a + dir * ((lo + hi) / 2)
			local lowest = if opts.floor then math.max(bottom, opts.floor(foot)) else bottom
			local allowed = {}
			for _, d in drops do
				if top - cap - d >= lowest then
					table.insert(allowed, d)
				end
			end
			if #allowed == 0 then
				continue
			end
			local drop = allowed[rng:NextInteger(1, #allowed)]
			while drop == previousDrop and #allowed > 1 do
				drop = allowed[rng:NextInteger(1, #allowed)]
			end
			previousDrop = drop
			local color = if c % 2 == 0 then grassLight else grassDark
			local p = center + normal * (cfg.DripDepth / 2)
			local hang = top - cap - drop
			G.box(
				grass,
				"Drip",
				size(span, cap + drop, cfg.DripDepth),
				CFrame.new(p.X, top - (cap + drop) / 2, p.Z),
				color,
				Kit.DECOR
			)
			-- Pointe irrégulière sous la dent : plus étroite, décalée au hasard, parfois en deux crans
			local tipSide = 0
			if rng:NextNumber() < tip.Chance then
				local tipWidth = span * rng:NextNumber(tip.Share[1], tip.Share[2])
				local tipHeight = tip.Heights[rng:NextInteger(1, #tip.Heights)]
				if hang - tipHeight >= lowest then
					tipSide = rng:NextNumber(-1, 1) * (span - tipWidth) / 2
					local t = p + dir * tipSide
					G.box(
						grass,
						"DripTip",
						size(tipWidth, tipHeight + 0.05, cfg.DripDepth * 0.85),
						CFrame.new(t.X, hang - tipHeight / 2 + 0.05, t.Z),
						color,
						Kit.DECOR
					)
					local last = tipWidth * tip.Share[1]
					if rng:NextNumber() < tip.SecondChance and hang - tipHeight - tip.Heights[1] >= lowest then
						G.box(
							grass,
							"DripTip",
							size(last, tip.Heights[1] + 0.05, cfg.DripDepth * 0.7),
							CFrame.new(t.X, hang - tipHeight - tip.Heights[1] / 2 + 0.05, t.Z),
							color,
							Kit.DECOR
						)
					end
				end
			end
			-- Liane : une colonne sur ~3, de l'autre côté de la pointe ; elle s'arrête au-dessus du sol
			if rng:NextNumber() < vines.Chance then
				local along = (if tipSide > 0 then -0.3 else 0.3) * span * rng:NextNumber(0.3, 1)
				vine(center, dir, normal, hang, math.max(lowest, bottom + vines.FloorGap), along)
			end
		end
	end

	-- Murs latéraux : dents et lianes s'arrêtent au-dessus des panneaux
	local lb, eb = cfg.Leaderboards, cfg.EventBoard
	local margin = vines.BoardMargin
	local function above(z0: number, z1: number, boardTop: number): (Vector3) -> number
		return function(foot: Vector3): number
			return if foot.Z > z0 - margin and foot.Z < z1 + margin then boardTop + margin else F
		end
	end
	local boardsRight = above(
		lb.FirstZ - lb.Width / 2,
		lb.FirstZ + (lb.Count - 1) * lb.Spacing + lb.Width / 2,
		F + lb.Bottom + lb.Height
	)
	local boardLeft = above(eb.Z - eb.Width / 2, eb.Z + eb.Width / 2, F + eb.Bottom + eb.Height)
	face(Vector3.new(-hw, 0, 0), Vector3.new(-hw, 0, depth), Vector3.xAxis, {
		top = H,
		bottom = F,
		floor = boardLeft,
		blocks = true,
		dripFrom = cfg.DripDepth,
		dripTo = depth - cfg.DripDepth,
	})
	face(Vector3.new(hw, 0, 0), Vector3.new(hw, 0, depth), -Vector3.xAxis, {
		top = H,
		bottom = F,
		floor = boardsRight,
		blocks = true,
		dripFrom = cfg.DripDepth,
		dripTo = depth - cfg.DripDepth,
	})
	face(Vector3.new(-hw, 0, depth), Vector3.new(hw, 0, depth), -Vector3.zAxis, { top = H, bottom = F, blocks = true })

	-- Mur avant, marche par marche : dents et lianes s'arrêtent au-dessus des stands
	local clear = cfg.StandClear
	local reach = cfg.StandWidth / 2 + clear.Margin
	local function aboveStands(foot: Vector3): number
		if math.abs(foot.X - cfg.BladeShopX) < reach then
			return F + clear.BladeShop
		elseif math.abs(foot.X - cfg.SellStandX) < reach then
			return F + clear.SellStand
		end
		return F
	end
	for _, step in steps do
		for _, side in { -1, 1 } do
			face(
				Vector3.new(side * step.x0, 0, 0),
				Vector3.new(side * step.x1, 0, 0),
				Vector3.zAxis,
				{ top = step.top, bottom = F, floor = aboveStands, blocks = true }
			)
			-- Flanc de la marche, tourné vers le canyon (la falaise pour la première) : ses dents
			-- couvrent aussi l'angle avec la face avant
			face(
				Vector3.new(side * step.x0, 0, -frontDepth),
				Vector3.new(side * step.x0, 0, 0),
				Vector3.new(-side, 0, 0),
				{ top = step.top, bottom = step.bottom, blocks = true, dripTo = frontDepth + cfg.DripDepth }
			)
		end
	end
end

return HubCliffs
