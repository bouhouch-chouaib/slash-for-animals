--!strict
-- Les cinq bases (doc 03 §5), une par niveau de Config/Plot.Levels : enclos, ranch, manoir, palais, céleste.
-- Construites en blocs à tenons comme le reste du hub, par le constructeur (niveau 1) et en jeu par
-- PlotService/BaseModel quand un joueur améliore la sienne. Même façade et même entrée pour toutes ; chaque niveau va plus
-- loin vers l'arrière (Config/Plot.Levels.Depth). Entrée ouverte vers le ciel, sans arche ni portique au-dessus du passage (demande du 14 déc.).
-- Repère d'un côté de la clôture : X le long du mur, -Z vers l'extérieur, Y = 0 au sol, origine au milieu.

local PlotBases = {}

type Side = { Frame: CFrame, Length: number, Front: boolean }
type Ctx = {
	Geometry: any,
	Kit: any,
	World: any,
	Colors: any,
	Props: any,
	Levels: { { Depth: number } },
	Back: number?, -- du centre de la première base au mur du fond (posé par build)
}

local SMOOTH = {
	Material = Enum.Material.SmoothPlastic,
	CanCollide = false,
	CanQuery = false,
	CanTouch = false,
}

-- Les cinq pans de mur (le portillon coupe l'avant en deux)
local function sides(cfg: any, back: number): { Side }
	local half, gate = cfg.PlotSize / 2, cfg.GateWidth / 2
	local wing = half - gate
	local long, middle = half + back, (back - half) / 2
	local function side(x: number, z: number, out: Vector3, length: number, front: boolean): Side
		local at = Vector3.new(x, 0, z)
		return { Frame = CFrame.lookAt(at, at + out), Length = length, Front = front }
	end
	return {
		side(gate + wing / 2, -half, -Vector3.zAxis, wing, true),
		side(-gate - wing / 2, -half, -Vector3.zAxis, wing, true),
		side(half, middle, Vector3.xAxis, long, false),
		side(-half, middle, -Vector3.xAxis, long, false),
		side(0, back, Vector3.zAxis, half * 2, false),
	}
end

local function corners(cfg: any, back: number): { CFrame }
	local half = cfg.PlotSize / 2
	local list = {}
	for _, x in { -1, 1 } do
		for _, z in { -half, back } do
			table.insert(list, CFrame.new(x * half, 0, z))
		end
	end
	return list
end

-- Milieux des travées d'un pan, poteaux entre elles (sans les bouts), largeur d'une travée
local function bays(length: number, spacing: number): ({ number }, { number }, number)
	local count = math.max(1, math.round(length / spacing))
	local width = length / count
	local middles, posts = {}, {}
	for k = 1, count do
		table.insert(middles, -length / 2 + (k - 0.5) * width)
		if k < count then
			table.insert(posts, -length / 2 + k * width)
		end
	end
	return middles, posts, width
end

-- Patte du jeu, en relief sur une plaque : repère au centre, tournée vers -Z
local function paw(ctx: Ctx, parent: Instance, cf: CFrame, k: number, color: string)
	ctx.Kit.blocks(ctx.Geometry, parent, cf, {
		{ 0, -0.75, 0, 1.5, 0.95, 0.3, color },
		{ 0, 0.05, 0, 0.9, 0.3, 0.3, color },
		{ -0.95, -0.1, 0, 0.45, 0.65, 0.3, color },
		{ 0.95, -0.1, 0, 0.45, 0.65, 0.3, color },
		{ -0.36, 0.5, 0, 0.45, 0.7, 0.3, color },
		{ 0.36, 0.5, 0, 0.45, 0.7, 0.3, color },
	}, ctx.Kit.DECOR, k)
end

local function ball(ctx: Ctx, parent: Instance, at: CFrame, size: number, color: string)
	local props = table.clone(SMOOTH) :: any
	props.Shape = Enum.PartType.Ball
	ctx.Geometry.box(parent, "Ball", Vector3.one * size, at, color, props)
end

local function lamp(part: BasePart, color: string, range: number, brightness: number)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex(color)
	light.Range = range
	light.Brightness = brightness
	light.Shadows = false
	light.Parent = part
end

-- Modèle qui tourne sur lui-même autour de la verticale (DecorController tourne autour du Z du pivot)
local function spinner(ctx: Ctx, parent: Instance, at: CFrame, speed: number): Model
	local model = ctx.Geometry.model(parent, "Floating")
	model.WorldPivot = at * CFrame.Angles(math.pi / 2, 0, 0)
	model:SetAttribute("SpinSpeed", speed)
	model:AddTag(ctx.World.Tags.DecorSpin)
	return model
end

----------------------------------------------------------------------------------------------------
-- 1 · Enclos : bois clair tout simple

local function pen(ctx: Ctx, parent: Instance, cf: CFrame, _rng: Random)
	local G, Kit, props, cfg = ctx.Geometry, ctx.Kit, ctx.Props, ctx.World.Hub
	local h = cfg.FenceHeight
	local rail, cap, knob = Kit.shade(props.Wood, 0.2), props.WoodDark, Kit.shade(props.WoodDark, 0.15)
	local solid, caps = {}, {}
	local function post(x: number, z: number, big: boolean)
		if big then
			table.insert(solid, { x, 0, z, 1.6, h + 0.8, 1.6, props.Wood, "Post" })
			table.insert(caps, { x, h + 0.8, z, 2, 0.5, 2, cap })
			table.insert(caps, { x, h + 1.3, z, 0.9, 0.7, 0.9, knob })
		else
			table.insert(solid, { x, 0, z, 1.2, h, 1.2, props.Wood, "Post" })
			table.insert(caps, { x, h, z, 1.6, 0.45, 1.6, cap })
		end
	end
	for _, side in sides(cfg, ctx.Back :: number) do
		local _, posts = bays(side.Length, cfg.FencePostSpacing)
		local rails = {}
		for _, y in cfg.FenceRailHeights do
			table.insert(rails, { 0, y - 0.25, 0, side.Length, 0.5, 0.45, rail, "Rail" })
		end
		Kit.blocks(G, parent, cf * side.Frame, rails)
		for _, x in posts do
			local at = side.Frame * Vector3.new(x, 0, 0)
			post(at.X, at.Z, false)
		end
	end
	for _, corner in corners(cfg, ctx.Back :: number) do
		post(corner.X, corner.Z, true)
	end
	for _, x in { -1, 1 } do
		post(x * cfg.GateWidth / 2, -cfg.PlotSize / 2, true)
	end
	Kit.blocks(G, parent, cf, solid)
	Kit.blocks(G, parent, cf, caps, Kit.SOFT)
end

----------------------------------------------------------------------------------------------------
-- 2 · Ranch : croisillons, lanternes, paille

local function ranch(ctx: Ctx, parent: Instance, cf: CFrame, _rng: Random)
	local G, Kit, cfg, c = ctx.Geometry, ctx.Kit, ctx.World.Hub, ctx.Colors.Ranch

	local function post(at: CFrame, lantern: boolean)
		Kit.blocks(G, parent, at, {
			{ 0, 0, 0, 2, 0.8, 2, c.Stone, "Foot" },
			{ 0, 0.8, 0, 1.4, 4, 1.4, c.Post, "Post" },
		})
		Kit.blocks(G, parent, at, {
			{ 0, 4.8, 0, 2, 0.45, 2, c.Dark },
			{ 0, 5.25, 0, 1.2, 0.4, 1.2, c.Post },
		}, Kit.SOFT)
		if lantern then
			local parts = Kit.blocks(G, parent, at, {
				{ 0, 5.65, 0, 1.1, 0.2, 1.1, c.Iron },
				{ 0, 5.85, 0, 0.8, 0.95, 0.8, c.Glow },
				{ 0, 6.8, 0, 1.2, 0.3, 1.2, c.Iron },
				{ 0, 7.1, 0, 0.5, 0.3, 0.5, c.Iron },
			}, Kit.DECOR)
			lamp(parts[2], c.Glow, 12, 0.8)
		end
	end

	for _, side in sides(cfg, ctx.Back :: number) do
		local frame = cf * side.Frame
		local middles, posts, width = bays(side.Length, 7)
		Kit.blocks(G, parent, frame, {
			{ 0, 1, 0, side.Length, 0.55, 0.6, c.Rail, "Rail" },
			{ 0, 3.6, 0, side.Length, 0.6, 0.7, c.Rail, "Rail" },
		})
		local long = math.sqrt((width - 1.4) ^ 2 + 2.05 ^ 2)
		local lean = math.atan2(2.05, width - 1.4)
		for _, x in middles do
			for _, sign in { -1, 1 } do
				G.box(
					parent,
					"Brace",
					Vector3.new(long, 0.45, 0.3),
					frame * CFrame.new(x, 2.58, sign * 0.12) * CFrame.Angles(0, 0, sign * lean),
					c.Brace,
					Kit.SOFT
				)
			end
		end
		for k, x in posts do
			post(frame * CFrame.new(x, 0, 0), not side.Front and k % 2 == 0)
		end
	end
	for _, corner in corners(cfg, ctx.Back :: number) do
		post(cf * corner, true)
	end

	-- Bottes de paille empilées dans les angles du fond
	local half, back = cfg.PlotSize / 2, ctx.Back :: number
	for _, x in { -1, 1 } do
		local at = cf * CFrame.new(x * (half - 3.3), 0, back - 2.5)
		for _, bale in { Vector3.new(0, 0, 0), Vector3.new(-x * 0.5, 2, 0.1), Vector3.new(-x * 4.1, 0, 0.2) } do
			Kit.blocks(G, parent, at * CFrame.new(bale), {
				{ 0, 0, 0, 3.8, 2, 2.4, c.Hay, "Hay" },
				{ -1, -0.03, 0, 0.35, 2.06, 2.5, c.HayDark },
				{ 1, -0.03, 0, 0.35, 2.06, 2.5, c.HayDark },
			}, Kit.SOFT)
		end
	end

	-- Entrée : un poteau à lanterne de chaque côté
	for _, x in { -1, 1 } do
		post(cf * CFrame.new(x * (cfg.GateWidth / 2 + 0.2), 0, -half), true)
	end
end

----------------------------------------------------------------------------------------------------
-- 3 · Manoir : remparts crénelés, tours à toit bleu, bannières, lierre

local function manor(ctx: Ctx, parent: Instance, cf: CFrame, rng: Random)
	local G, Kit, cfg, c = ctx.Geometry, ctx.Kit, ctx.World.Hub, ctx.Colors.Manor

	-- Assises de pierres décalées d'un rang à l'autre
	local function masonry(frame: CFrame, length: number, rows: number, y0: number, depth: number)
		local list = {}
		for row = 1, rows do
			local x = -length / 2
			local size = if row % 2 == 0 then 1.5 else 3
			while x < length / 2 - 0.05 do
				size = math.min(size, length / 2 - x)
				if length / 2 - x - size < 0.8 then
					size = length / 2 - x
				end
				table.insert(list, {
					x + size / 2,
					y0 + (row - 1) * 0.9,
					0,
					size - 0.08,
					0.86,
					depth + rng:NextNumber(-0.12, 0.12),
					c.Stones[rng:NextInteger(1, #c.Stones)],
					"Stone",
				})
				x += size
				size = 3
			end
		end
		Kit.blocks(G, parent, frame, list)
	end

	local function banner(frame: CFrame, top: number, width: number, height: number)
		Kit.blocks(G, parent, frame, {
			{ 0, top, -0.1, width + 0.8, 0.3, 0.3, c.Gold },
			{ 0, top - height, 0, width, height, 0.2, c.Banner },
			{ -width / 4, top - height - 0.6, 0, width / 2, 0.6, 0.2, c.Banner },
			{ width / 4, top - height - 0.3, 0, width / 2, 0.3, 0.2, c.Banner },
		}, Kit.DECOR)
		paw(ctx, parent, frame * CFrame.new(0, top - height / 2, -0.12), width / 3, c.Gold)
	end

	-- Tour carrée : socle, pierres, corniche crénelée, toit en pointe et fanion
	local function tower(at: CFrame, size: number, rows: number, roof: boolean)
		local top = 0.8 + rows * 0.9
		Kit.blocks(G, parent, at, { { 0, 0, 0, size + 0.7, 0.8, size + 0.7, c.Base, "Foot" } })
		masonry(at, size, rows, 0.8, size)
		Kit.blocks(G, parent, at, { { 0, top, 0, size + 0.8, 0.6, size + 0.8, c.Cap } }, Kit.SOFT)
		local merlons = {}
		for _, x in { -1, 0, 1 } do
			for _, z in { -1, 0, 1 } do
				if x ~= 0 or z ~= 0 then
					local edge = size / 2 + 0.05
					table.insert(merlons, { x * edge, top + 0.6, z * edge, 0.8, 0.9, 0.8, c.Cap })
				end
			end
		end
		Kit.blocks(G, parent, at, merlons, Kit.SOFT)
		if roof then
			local y, width = top + 0.6, size - 0.4
			for k = 1, 5 do
				local color = if k % 2 == 1 then c.Roof else c.RoofDark
				Kit.blocks(G, parent, at, { { 0, y, 0, width, 0.95, width, color, "Roof" } }, Kit.SOFT)
				y += 0.95
				width *= 0.72
			end
			Kit.blocks(G, parent, at, {
				{ 0, y, 0, 0.3, 2.4, 0.3, c.Gold },
				{ 0.85, y + 1.2, 0, 1.4, 1, 0.15, c.Banner },
			}, Kit.DECOR)
		end
	end

	for _, side in sides(cfg, ctx.Back :: number) do
		local frame = cf * side.Frame
		Kit.blocks(G, parent, frame, { { 0, 0, 0, side.Length, 0.8, 1.9, c.Base, "Base" } })
		masonry(frame, side.Length, 3, 0.8, 1.4)
		Kit.blocks(G, parent, frame, { { 0, 3.5, 0, side.Length, 0.4, 1.9, c.Cap, "Cap" } }, Kit.SOFT)
		local merlons = {}
		local middles, posts = bays(side.Length, 2.6)
		for _, x in middles do
			table.insert(merlons, { x, 3.9, 0, 1.35, 1, 1.3, c.Stones[3] })
		end
		Kit.blocks(G, parent, frame, merlons, Kit.SOFT)
		-- Lierre qui grimpe par endroits, côté extérieur et côté base
		for _, x in posts do
			if rng:NextNumber() < 0.3 then
				local leaves = {}
				for _ = 1, 5 do
					local size = rng:NextNumber(0.5, 0.95)
					table.insert(leaves, {
						x + rng:NextNumber(-0.9, 0.9),
						rng:NextNumber(0.6, 3),
						if rng:NextNumber() < 0.5 then 0.85 else -0.85,
						size,
						size,
						0.35,
						if rng:NextNumber() < 0.5 then c.Leaf else c.LeafDark,
					})
				end
				Kit.blocks(G, parent, frame, leaves, Kit.DECOR)
			end
		end
		-- Contreforts à bannière, tournés vers l'intérieur de la base : le joueur les voit
		if not side.Front then
			for _, x in { -side.Length / 4, side.Length / 4 } do
				local at = frame * CFrame.new(x, 0, 0)
				Kit.blocks(G, parent, at, {
					{ 0, 0, 0, 2.8, 6.2, 2, c.Stones[2], "Pillar" },
					{ 0, 6.2, 0, 3.3, 0.5, 2.4, c.Cap },
				})
				banner(at * CFrame.new(0, 0, 1.15) * CFrame.Angles(0, math.pi, 0), 5.6, 1.9, 3.2)
			end
		end
	end
	for _, corner in corners(cfg, ctx.Back :: number) do
		tower(cf * corner, 3.6, 7, true)
	end

	-- Entrée : une tour basse à bannière de chaque côté
	local half, gate = cfg.PlotSize / 2, cfg.GateWidth / 2
	local front = cf * CFrame.new(0, 0, -half)
	for _, x in { -1, 1 } do
		tower(front * CFrame.new(x * (gate + 1.5), 0, 0), 3, 9, false)
		banner(front * CFrame.new(x * (gate + 1.5), 0, -1.72), 7.6, 1.9, 3.6)
	end

	-- Allée pavée qui entre dans la base
	local path = {}
	for row = 0, 5 do
		for col = -2, 2 do
			local tone = c.Stones[rng:NextInteger(1, #c.Stones)]
			table.insert(path, { col * 1.9, 0, -half + 1.2 + row * 1.9, 1.8, 0.12, 1.8, tone, "Path" })
		end
	end
	Kit.blocks(G, parent, cf, path, Kit.DECOR)
end

----------------------------------------------------------------------------------------------------
-- 4 · Palais : marbre, balustres dorés, dômes, tapis rouge, couronne

local function palace(ctx: Ctx, parent: Instance, cf: CFrame, _rng: Random)
	local G, Kit, cfg, c = ctx.Geometry, ctx.Kit, ctx.World.Hub, ctx.Colors.Palace

	local function column(at: CFrame, size: number, height: number)
		Kit.blocks(G, parent, at, {
			{ 0, 0, 0, size + 0.8, 0.9, size + 0.8, c.MarbleDark, "Foot" },
			{ 0, 0.9, 0, size + 0.35, 0.4, size + 0.35, c.Gold },
			{ 0, 1.3, 0, size, height - 2.5, size, c.Marble, "Column" },
			{ 0, height - 1.2, 0, size + 0.35, 0.4, size + 0.35, c.Gold },
			{ 0, height - 0.8, 0, size + 0.9, 0.8, size + 0.9, c.Marble },
		})
	end

	for _, side in sides(cfg, ctx.Back :: number) do
		local frame = cf * side.Frame
		Kit.blocks(G, parent, frame, {
			{ 0, 0, 0, side.Length, 1, 1.7, c.MarbleDark, "Plinth" },
			{ 0, 1, 0, side.Length, 0.25, 1.4, c.Gold },
			{ 0, 3.45, 0, side.Length, 0.6, 1.5, c.Marble, "Rail" },
			{ 0, 4.05, 0, side.Length, 0.2, 1, c.Gold },
		})
		-- Balustres dorés, renflés au milieu
		local balusters = {}
		for _, x in (bays(side.Length, 1.7)) do
			table.insert(balusters, { x, 1.25, 0, 0.45, 2.2, 0.45, c.Gold })
			table.insert(balusters, { x, 1.75, 0, 0.85, 0.9, 0.85, c.GoldDark })
		end
		Kit.blocks(G, parent, frame, balusters, Kit.SOFT)
		local _, posts = bays(side.Length, 9.5)
		for _, x in posts do
			local at = frame * CFrame.new(x, 0, 0)
			column(at, 1.7, 5.4)
			ball(ctx, parent, at * CFrame.new(0, 6.2, 0), 1.7, c.Gold)
			-- Drap rouge à patte dorée, vers l'intérieur
			local cloth = at * CFrame.new(0, 0, 1.05) * CFrame.Angles(0, math.pi, 0)
			Kit.blocks(G, parent, cloth, {
				{ 0, 1.5, 0, 1.4, 2.6, 0.2, c.Red },
				{ 0, 1.2, 0, 0.7, 0.3, 0.2, c.Red },
			}, Kit.DECOR)
			paw(ctx, parent, cloth * CFrame.new(0, 2.9, -0.12), 0.45, c.Gold)
		end
	end

	-- Tourelles à dôme doré aux quatre angles
	for _, corner in corners(cfg, ctx.Back :: number) do
		local at = cf * corner
		column(at, 3, 8.6)
		Kit.blocks(G, parent, at, {
			{ 0, 8.6, 0, 3.4, 0.5, 3.4, c.Gold },
			{ 0, 9.1, 0, 2.8, 0.8, 2.8, c.Red },
		}, Kit.SOFT)
		ball(ctx, parent, at * CFrame.new(0, 10.6, 0), 3.6, c.Gold)
		Kit.blocks(G, parent, at, {
			{ 0, 12.2, 0, 0.8, 0.5, 0.8, c.GoldDark },
			{ 0, 12.7, 0, 0.3, 1.6, 0.3, c.Gold },
		}, Kit.DECOR)
		ball(ctx, parent, at * CFrame.new(0, 14.5, 0), 0.7, c.Gem)
	end

	-- Entrée : deux colonnes de chaque côté, la plus haute au bord du passage, coiffées d'une boule dorée
	local half, gate = cfg.PlotSize / 2, cfg.GateWidth / 2
	local front = cf * CFrame.new(0, 0, -half)
	for _, x in { -1, 1 } do
		column(front * CFrame.new(x * (gate + 0.9), 0, -0.2), 1.9, 8.6)
		ball(ctx, parent, front * CFrame.new(x * (gate + 0.9), 9.7, -0.2), 2.2, c.Gold)
		column(front * CFrame.new(x * (gate + 3.6), 0, -0.2), 1.5, 6.4)
		ball(ctx, parent, front * CFrame.new(x * (gate + 3.6), 7.2, -0.2), 1.6, c.Gold)
	end

	-- Tapis rouge et bordure de dalles
	local floor = {
		{ 0, 0, -half + 5.4, 5.4, 0.14, 13.6, c.Red, "Carpet" },
		{ -2.95, 0, -half + 5.4, 0.5, 0.18, 13.6, c.Gold },
		{ 2.95, 0, -half + 5.4, 0.5, 0.18, 13.6, c.Gold },
		{ 0, 0, -half + 12.3, 6.4, 0.18, 0.5, c.Gold },
	}
	local edge, back = half - 2, ctx.Back :: number
	for k = -8, 8 do
		local along = k * edge * 2 / 17
		local size = edge * 2 / 17 - 0.06
		local tone = if k % 2 == 0 then c.Marble else c.Gold
		table.insert(floor, { along, 0, back - 2, size, 0.1, 1.9, tone, "Tile" })
	end
	local rows = 2 * math.round((half + back - 4) / (edge * 2 / 17) / 2) + 1 -- impair : même teinte aux deux bouts
	local step = (half + back - 4) / rows
	for k = 0, rows - 1 do
		local z = -half + 2 + (k + 0.5) * step
		local tone = if k % 2 == 0 then c.Marble else c.Gold
		table.insert(floor, { edge, 0, z, 1.9, 0.1, step - 0.06, tone, "Tile" })
		table.insert(floor, { -edge, 0, z, 1.9, 0.1, step - 0.06, tone, "Tile" })
	end
	Kit.blocks(G, parent, cf, floor, Kit.DECOR)
end

----------------------------------------------------------------------------------------------------
-- 5 · Céleste : pierre de nuit, cristaux, obélisques

local function celestial(ctx: Ctx, parent: Instance, cf: CFrame, rng: Random)
	local G, Kit, cfg, c = ctx.Geometry, ctx.Kit, ctx.World.Hub, ctx.Colors.Celestial

	-- Cristal : un fût penché et sa pointe plus claire
	local function crystal(at: CFrame, width: number, height: number, color: string)
		G.box(parent, "Crystal", Vector3.new(width, height, width), at * CFrame.new(0, height / 2, 0), color, SMOOTH)
		G.box(
			parent,
			"Crystal",
			Vector3.new(width * 0.6, width * 0.8, width * 0.6),
			at * CFrame.new(0, height + width * 0.35, 0),
			Kit.shade(color, 0.45),
			SMOOTH
		)
	end

	-- Étoile à huit pointes, face à -Z : deux carrés croisés et un cœur clair
	local function star(at: CFrame, k: number)
		Kit.blocks(G, parent, at, { { 0, -0.95, 0, 1.9, 1.9, 0.5, c.Gold } }, SMOOTH, k)
		Kit.blocks(G, parent, at * CFrame.Angles(0, 0, math.rad(45)), {
			{ 0, -0.95, 0, 1.9, 1.9, 0.56, c.Gold },
			{ 0, -0.5, 0, 1, 1, 0.8, c.Star },
		}, SMOOTH, k)
	end

	for _, side in sides(cfg, ctx.Back :: number) do
		local frame = cf * side.Frame
		Kit.blocks(G, parent, frame, {
			{ 0, 0, 0, side.Length, 0.8, 1.9, c.NightDark, "Base" },
			{ 0, 0.8, 0, side.Length, 1.3, 1.5, c.Night, "Wall" },
			{ 0, 2.1, 0, side.Length, 0.3, 1.8, c.Gold },
			{ 0, 1.2, 0, side.Length, 0.4, 1.62, c.Violet },
		})
		-- Cristaux plantés sur le mur, en bouquets
		for k, x in (bays(side.Length, 2.4)) do
			local tall = k % 2 == 0
			local height = if tall then rng:NextNumber(2.4, 3.6) else rng:NextNumber(1, 1.7)
			local lean = CFrame.Angles(
				math.rad(rng:NextNumber(-9, 9)),
				math.rad(45 + rng:NextNumber(-15, 15)),
				math.rad(rng:NextNumber(-13, 13))
			)
			crystal(
				frame * CFrame.new(x + rng:NextNumber(-0.3, 0.3), 2.3, rng:NextNumber(-0.2, 0.2)) * lean,
				if tall then 1.05 else 0.8,
				height,
				c.Crystals[(k % #c.Crystals) + 1]
			)
		end
		-- Piliers de nuit, étoile dorée vers l'intérieur
		local _, posts = bays(side.Length, 9.5)
		for _, x in posts do
			local at = frame * CFrame.new(x, 0, 0)
			Kit.blocks(G, parent, at, {
				{ 0, 0, 0, 2.4, 4.8, 2, c.Night, "Pillar" },
				{ 0, 4.8, 0, 2.8, 0.4, 2.4, c.Gold },
				{ 0, 5.2, 0, 1.8, 0.6, 1.6, c.Violet },
			})
			star(at * CFrame.new(0, 3, 1.15) * CFrame.Angles(0, math.pi, 0), 0.6)
		end
	end

	-- Obélisques aux angles, un grand cristal flotte et tourne au-dessus
	for index, corner in corners(cfg, ctx.Back :: number) do
		local at = cf * corner
		Kit.blocks(G, parent, at, {
			{ 0, 0, 0, 4.4, 1, 4.4, c.NightDark, "Foot" },
			{ 0, 1, 0, 3.4, 4, 3.4, c.Night, "Obelisk" },
			{ 0, 5, 0, 3.8, 0.4, 3.8, c.Gold },
			{ 0, 5.4, 0, 2.7, 3, 2.7, c.Night, "Obelisk" },
			{ 0, 8.4, 0, 3.1, 0.4, 3.1, c.Gold },
			{ 0, 8.8, 0, 1.9, 0.7, 1.9, c.Violet },
		})
		local color = c.Crystals[(index % #c.Crystals) + 1]
		local heart = at * CFrame.new(0, 12, 0)
		local float = spinner(ctx, parent, heart, 40)
		lamp(G.box(float, "Crystal", Vector3.new(1.9, 2.6, 1.9), heart, color, SMOOTH), color, 16, 1)
		for _, sign in { -1, 1 } do
			local near, tip = heart * CFrame.new(0, sign * 1.7, 0), heart * CFrame.new(0, sign * 2.45, 0)
			G.box(float, "Crystal", Vector3.new(1.2, 0.9, 1.2), near, Kit.shade(color, 0.25), SMOOTH)
			G.box(float, "Crystal", Vector3.new(0.6, 0.7, 0.6), tip, Kit.shade(color, 0.5), SMOOTH)
			G.box(float, "Shard", Vector3.one * 0.6, heart * CFrame.new(sign * 2.3, sign * 0.5, 0), c.Gold, SMOOTH)
		end
	end

	-- Entrée : de chaque côté, une borne de nuit à étoile dorée et son bouquet de cristaux
	local half, gate = cfg.PlotSize / 2, cfg.GateWidth / 2
	local front = cf * CFrame.new(0, 0, -half)
	for _, x in { -1, 1 } do
		local at = front * CFrame.new(x * (gate + 1.6), 0, 0)
		Kit.blocks(G, parent, at, {
			{ 0, 0, 0, 3.8, 1.3, 3.2, c.NightDark, "Foot" },
			{ 0, 1.3, 0, 3.2, 0.35, 2.8, c.Gold },
			{ 0, 1.65, 0, 2.4, 4.4, 2, c.Night, "Pillar" },
			{ 0, 6.05, 0, 2.8, 0.4, 2.4, c.Gold },
			{ 0, 6.45, 0, 1.8, 0.6, 1.6, c.Violet },
		})
		star(at * CFrame.new(0, 4, -1.15), 0.8)
		crystal(at * CFrame.new(0, 7.05, 0) * CFrame.Angles(0, math.rad(45), 0), 1.1, 1.5, c.Crystals[1])
		for k = 1, 3 do
			local lean = CFrame.Angles(0, 0, math.rad(-x * (10 + k * 9))) * CFrame.Angles(0, math.rad(45), 0)
			crystal(
				front * CFrame.new(x * (gate + 2.4 + k * 0.65), 1.4, -0.5 + k * 0.35) * lean,
				1,
				4.6 - k,
				c.Crystals[k]
			)
		end
	end

	-- Allée d'étoiles
	local path = {}
	for row = 0, 6 do
		local z = -half + 1 + row * 1.9
		for col = -2, 2 do
			local tone = if (row + col) % 2 == 0 then c.Night else c.NightDark
			table.insert(path, { col * 1.9, 0, z, 1.84, 0.12, 1.84, tone, "Path" })
		end
		if row % 2 == 1 then
			table.insert(path, { 0, 0.05, z, 0.8, 0.14, 0.8, c.Star })
			table.insert(path, { -3.8, 0.05, z, 0.5, 0.14, 0.5, c.Gold })
			table.insert(path, { 3.8, 0.05, z, 0.5, 0.14, 0.5, c.Gold })
		end
	end
	Kit.blocks(G, parent, cf, path, Kit.DECOR)
end

----------------------------------------------------------------------------------------------------

local BUILDERS = { pen, ranch, manor, palace, celestial }
PlotBases.Count = #BUILDERS

-- Construit la base de ce niveau dans un nouveau modèle « Base » (sans parent : l'appelant le range)
function PlotBases.build(level: number, cf: CFrame, ctx: Ctx): Model
	local index = math.clamp(level, 1, #BUILDERS)
	local model = Instance.new("Model")
	model.Name = "Base"
	model:SetAttribute("Level", index)
	ctx = table.clone(ctx)
	ctx.Back = ctx.Levels[index].Depth - ctx.World.Hub.PlotSize / 2
	BUILDERS[index](ctx, model, cf, Random.new(index * 7919))
	return model
end

return PlotBases
