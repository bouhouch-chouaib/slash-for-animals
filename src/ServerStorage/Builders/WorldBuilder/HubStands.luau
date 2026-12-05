--!strict
-- Stands du hub (doc 03 §5), adossés au mur avant : Blade Shop (auvent orange et blanc, lames
-- exposées, enclume), stand de vente (auvent rouge et blanc, sacs et pièces, marchand) et coffre.
-- Les noms BladeShop, SellStand, Counter, Zone, NpcSpot, FreeChest sont lus par UIController et
-- par les étapes suivantes : ne pas les renommer sans eux.

local HubStands = {}

local GHOST = { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }

-- Modèle fini (kit stud) rangé dans ServerStorage/Assets/Props, ou nil : on garde alors les blocs
local function finished(ctx: any, key: string): Model?
	local name = ctx.World.Hub.PropAssets[key]
	local found = if ctx.Props and name then ctx.Props:FindFirstChild(name) else nil
	return if found and found:IsA("Model") then found else nil
end

-- Copie du modèle fini, posée sur le repère `cf` (son pivot est le repère du stand ou du coffre)
local function place(parent: Instance, asset: Model, cf: CFrame, scale: number?): Model
	local mesh = asset:Clone()
	mesh.Name = "Mesh"
	if scale then
		mesh:ScaleTo(scale)
	end
	mesh:PivotTo(cf)
	for _, part in mesh:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
		end
	end
	mesh.Parent = parent
	return mesh
end

-- Lame posée debout sur une étagère, pointe en haut. kind : "sword", "cleaver", "katana", "axe"
local function blade(list: { any }, x: number, y: number, z: number, kind: string, gem: string, ctx: any)
	local props, Kit = ctx.Biomes.Props, ctx.Kit
	local steel = Kit.shade(props.Metal, 0.1)
	if kind == "axe" then
		table.insert(list, { x, y, z, 0.3, 1.9, 0.3, props.WoodDark })
		table.insert(list, { x + 0.45, y + 1.1, z, 1.1, 0.75, 0.22, steel })
		table.insert(list, { x + 0.9, y + 0.95, z, 0.25, 1.05, 0.22, Kit.shade(props.Metal, -0.15) })
		table.insert(list, { x, y + 1.9, z, 0.4, 0.2, 0.4, gem })
		return
	end
	local width = if kind == "cleaver" then 0.9 elseif kind == "katana" then 0.32 else 0.55
	local length = if kind == "katana" then 1.25 else 1.05
	table.insert(list, { x, y, z, 0.3, 0.5, 0.3, props.WoodDark })
	table.insert(list, { x, y + 0.5, z, if kind == "katana" then 0.7 else 1.25, 0.2, 0.42, props.Energy })
	table.insert(list, { x, y + 0.7, z, width, length, 0.2, steel })
	table.insert(list, { x, y + 0.7 + length, z, width * 0.55, 0.25, 0.2, steel })
	table.insert(list, { x, y + 0.52, z - 0.22, 0.3, 0.16, 0.1, gem })
end

-- Caisse en bois cerclée (face avant vers -Z)
local function crate(list: { any }, x: number, y: number, z: number, w: number, h: number, d: number, ctx: any)
	local props, Kit = ctx.Biomes.Props, ctx.Kit
	local dark = Kit.shade(props.WoodDark, -0.05)
	table.insert(list, { x, y, z, w, h, d, props.Wood })
	table.insert(list, { x, y, z - d / 2 - 0.05, w + 0.1, 0.25, 0.1, dark })
	table.insert(list, { x, y + h - 0.25, z - d / 2 - 0.05, w + 0.1, 0.25, 0.1, dark })
	table.insert(list, { x - w / 2 + 0.12, y, z - d / 2 - 0.05, 0.25, h, 0.1, dark })
	table.insert(list, { x + w / 2 - 0.12, y, z - d / 2 - 0.05, 0.25, h, 0.1, dark })
end

-- Sac de pièces fermé par un lien
local function sack(list: { any }, x: number, y: number, z: number, ctx: any)
	local props, Kit = ctx.Biomes.Props, ctx.Kit
	local cloth = Kit.shade(props.WarmWhite, -0.14)
	table.insert(list, { x, y, z, 1.3, 1.15, 1.1, cloth })
	table.insert(list, { x, y + 1.15, z, 0.7, 0.35, 0.6, cloth })
	table.insert(list, { x, y + 1.1, z, 0.9, 0.16, 0.76, props.SellRed })
	table.insert(list, { x, y + 0.35, z - 0.56, 0.5, 0.5, 0.06, props.Energy })
end

-- Pile de pièces
local function coins(list: { any }, x: number, y: number, z: number, count: number, ctx: any)
	local props, Kit = ctx.Biomes.Props, ctx.Kit
	for k = 0, count - 1 do
		local tone = if k % 2 == 0 then props.Energy else Kit.shade(props.Energy, -0.14)
		table.insert(list, { x + (k % 2) * 0.06, y + k * 0.24, z, 0.8, 0.24, 0.8, tone })
	end
end

-- Marchand du stand de vente, en blocs alignés sur une grille de 0,25 stud ; `cf` = sous ses pieds,
-- -Z local = son regard. Sera remplacé par un modèle du pipeline voxel (tools/voxel) avec les créatures.
local function merchant(parent: Instance, cf: CFrame, ctx: any)
	local G, Kit, props = ctx.Geometry, ctx.Kit, ctx.Biomes.Props
	local model = G.model(parent, "Merchant")
	local skin = Kit.shade(props.Wood, 0.3)
	local shirt = props.WarmWhite
	local straw = Kit.shade(props.Energy, 0.12)
	local parts = Kit.blocks(G, model, cf, {
		{ -0.5, 0, 0, 0.9, 1.5, 1, props.DarkMetal }, -- jambes
		{ 0.5, 0, 0, 0.9, 1.5, 1, props.DarkMetal },
		{ 0, 1.5, 0, 2, 2, 1, shirt, "Body" },
		{ 0, 1.6, -0.55, 1.5, 1.6, 0.12, props.SellRed }, -- tablier
		{ 0, 3.2, -0.55, 0.5, 0.3, 0.12, props.SellRed },
		{ -1.3, 1.9, 0, 0.6, 1.6, 0.8, shirt }, -- bras
		{ 1.3, 1.9, 0, 0.6, 1.6, 0.8, shirt },
		{ -1.3, 1.5, 0, 0.6, 0.4, 0.8, skin },
		{ 1.3, 1.5, 0, 0.6, 0.4, 0.8, skin },
		{ 0, 3.5, 0, 2, 2, 2, skin, "Head" },
		{ -0.5, 4.5, -1.02, 0.5, 0.5, 0.06, props.Ink }, -- yeux 2×2 voxels, reflet en haut à gauche
		{ 0.5, 4.5, -1.02, 0.5, 0.5, 0.06, props.Ink },
		{ -0.375, 4.75, -1.05, 0.25, 0.25, 0.04, "#FFFFFF" },
		{ 0.625, 4.75, -1.05, 0.25, 0.25, 0.04, "#FFFFFF" },
		{ 0, 3.95, -1.02, 0.75, 0.25, 0.06, props.Ink }, -- sourire
		{ 0, 5.5, 0, 3.25, 0.25, 3.25, straw }, -- chapeau de paille
		{ 0, 5.75, 0, 2.25, 0.75, 2.25, straw },
		{ 0, 5.75, 0, 2.3, 0.25, 2.3, props.SellRed },
	}, Kit.SOFT)
	model.PrimaryPart = parts[3]
end

-- Stand complet, dos au mur avant. Rend le modèle et son repère (-Z local = vers le hub).
local function stand(
	parent: Instance,
	name: string,
	x: number,
	awning: string,
	textKey: string,
	signShare: number, -- largeur de l'enseigne, en part de la largeur du stand
	shelves: { number }, -- hauteur du dessus de chaque étagère
	asset: Model?, -- modèle fini : remplace la charpente, l'habillage et l'auvent en blocs
	ctx: any
): (Model, CFrame)
	local G, Kit, props = ctx.Geometry, ctx.Kit, ctx.Biomes.Props
	local hub = ctx.World.Hub
	local W, D, Hs = hub.StandWidth, hub.StandDepth, hub.StandHeight
	local position = Vector3.new(x, hub.FloorY, D / 2 + 0.5)
	local cf = CFrame.lookAt(position, position + Vector3.zAxis)
	local fz, bz = -D / 2, D / 2 -- devant, fond
	local wood, dark, light = props.Wood, props.WoodDark, Kit.shade(props.Wood, 0.2)
	local model = G.model(parent, name)

	local counter = G.box(model, "Counter", Vector3.new(W, 4, 2), cf * CFrame.new(0, 2, fz + 1), wood)
	model.PrimaryPart = counter
	local decor = G.folder(model, "Decor")
	local sign: Part
	if asset then
		-- Le comptoir garde sa collision, invisible : le modèle fini a le sien
		counter.Transparency = 1
		local mesh = place(model, asset, cf)
		-- Pas d'enseigne : le nom flotte au-dessus de la toile (repère LabelSpot du modèle)
		local spot = mesh:FindFirstChild("LabelSpot")
		assert(spot and spot:IsA("BasePart"), `{asset.Name} : il manque la pièce LabelSpot (texte flottant)`)
		sign = G.box(model, "Sign", spot.Size, spot.CFrame, awning, GHOST)
		spot:Destroy()
	else
		-- Charpente : plancher, poteaux, joues basses, fond en planches
		local frame = G.folder(model, "Frame")
		local solid = {
			{ 0, 0, 0, W + 2, 0.4, D + 1, Kit.shade(dark, -0.08), "Deck" },
			{ -(W / 2 - 0.5), 0.4, 0, 0.7, 3.4, D - 2.4, wood },
			{ W / 2 - 0.5, 0.4, 0, 0.7, 3.4, D - 2.4, wood },
		}
		for _, sx in { -1, 1 } do
			for _, z in { fz + 0.6, bz - 0.6 } do
				table.insert(solid, { sx * (W / 2 - 0.6), 0, z, 1.2, Hs, 1.2, dark, "Post" })
			end
		end
		local planks = math.floor(W / 2)
		local plankWidth = W / planks
		for j = 1, planks do
			local px = -W / 2 + (j - 0.5) * plankWidth
			table.insert(solid, {
				px,
				0.4,
				bz - 0.5,
				plankWidth,
				Hs - 0.4,
				1,
				Kit.shade(wood, if j % 2 == 0 then -0.1 else -0.02),
				"BackWall",
			})
		end
		Kit.blocks(G, frame, cf, solid)

		-- Habillage : planches du comptoir, plateau, étagères, linteaux, lanternes
		local trim = {
			{ 0, 4, fz + 1, W + 1, 0.5, 3, light },
			{ 0, 0.4, fz - 0.16, W + 0.4, 0.5, 0.3, dark },
			{ 0, Hs - 0.9, fz + 0.6, W, 0.9, 1, dark },
			{ -(W / 2 - 0.6), Hs - 0.9, 0, 1, 0.9, D - 2.4, dark },
			{ W / 2 - 0.6, Hs - 0.9, 0, 1, 0.9, D - 2.4, dark },
		}
		for _, shelfTop in shelves do
			table.insert(trim, { 0, shelfTop - 0.35, bz - 1.5, W - 2.6, 0.35, 1.3, dark, "Shelf" })
		end
		for j = 1, planks do
			local px = -W / 2 + (j - 0.5) * plankWidth
			table.insert(trim, {
				px,
				0.9,
				fz - 0.1,
				plankWidth - 0.2,
				3.1,
				0.2,
				Kit.shade(wood, if j % 2 == 0 then 0.12 else -0.08),
			})
		end
		for _, sx in { -1, 1 } do
			local lx = sx * (W / 2 + 0.6)
			table.insert(trim, { sx * (W / 2 + 0.3), Hs - 1.8, fz + 0.6, 1.5, 0.3, 0.3, props.DarkMetal })
			table.insert(trim, { lx, Hs - 2.1, fz + 0.6, 1.1, 0.3, 1.1, props.DarkMetal })
			table.insert(trim, { lx, Hs - 3.2, fz + 0.6, 0.9, 1.1, 0.9, props.Energy, nil, Kit.NEON })
			table.insert(trim, { lx, Hs - 3.4, fz + 0.6, 1.1, 0.2, 1.1, props.DarkMetal })
		end
		Kit.blocks(G, decor, cf, trim, Kit.DECOR)

		-- Auvent rayé : trois gradins qui descendent vers l'avant, lambrequin en dents
		local roof = G.folder(model, "Awning")
		local stripes = planks
		local stripeWidth = (W + 2) / stripes
		local reach = D + 2.5 -- du fond jusqu'au bord avant de l'auvent
		local stepDepth = reach / 3
		local cloth = {}
		for j = 1, stripes do
			local sx = -(W + 2) / 2 + (j - 0.5) * stripeWidth
			local tone = if j % 2 == 1 then awning else props.WarmWhite
			for step = 0, 2 do
				table.insert(cloth, {
					sx,
					Hs + 0.9 - step * 0.6,
					bz - (step + 0.5) * stepDepth,
					stripeWidth,
					0.6,
					stepDepth + 0.1,
					tone,
				})
			end
			local drop = if j % 2 == 1 then 1.3 else 0.8
			table.insert(cloth, { sx, Hs - 0.3 - drop, bz - reach + 0.2, stripeWidth, drop, 0.4, tone })
		end
		Kit.blocks(G, roof, cf, cloth, Kit.SOFT)

		-- Enseigne encadrée, à la couleur de l'auvent
		local signY = Hs + 3.4
		local signW = W * signShare
		sign = G.box(model, "Sign", Vector3.new(signW, 3, 0.5), cf * CFrame.new(0, signY, fz + 0.5), awning)
		Kit.blocks(G, decor, cf, {
			{ 0, signY + 1.5, fz + 0.5, signW + 1, 0.5, 0.9, dark },
			{ 0, signY - 2, fz + 0.5, signW + 1, 0.5, 0.9, dark },
			{ -(signW / 2 + 0.25), signY - 1.5, fz + 0.5, 0.5, 3, 0.9, dark },
			{ signW / 2 + 0.25, signY - 1.5, fz + 0.5, 0.5, 3, 0.9, dark },
			{ -(signW / 2 - 1.5), Hs + 0.3, fz + 0.5, 0.6, 1.2, 0.6, dark },
			{ signW / 2 - 1.5, Hs + 0.3, fz + 0.5, 0.6, 1.2, 0.6, dark },
		}, Kit.DECOR)
	end
	if asset then
		G.floatingLabel(sign, textKey, ctx.text(textKey), props, awning)
	else
		G.label(sign, Enum.NormalId.Front, textKey, ctx.text(textKey), props)
	end

	-- Zone d'interaction au sol devant le comptoir, bordée d'un liseré lumineux
	local zoneDepth = hub.StandZoneDepth
	local zoneZ = fz - zoneDepth / 2 - 1
	G.box(
		model,
		"Zone",
		Vector3.new(W - 4, 0.2, zoneDepth),
		cf * CFrame.new(0, 0.1, zoneZ),
		props.WarmWhite,
		{ Transparency = 0.82, CanCollide = false, CastShadow = false }
	)
	Kit.blocks(G, decor, cf, {
		{ 0, 0.02, zoneZ - zoneDepth / 2, W - 4, 0.22, 0.4, props.WarmWhite },
		{ 0, 0.02, zoneZ + zoneDepth / 2, W - 4, 0.22, 0.4, props.WarmWhite },
		{ -(W - 4) / 2, 0.02, zoneZ, 0.4, 0.22, zoneDepth + 0.4, props.WarmWhite },
		{ (W - 4) / 2, 0.02, zoneZ, 0.4, 0.22, zoneDepth + 0.4, props.WarmWhite },
	}, Kit.NEON)

	return model, cf
end

function HubStands.build(center: Instance, ctx: any)
	local G, Kit, props = ctx.Geometry, ctx.Kit, ctx.Biomes.Props
	local cfg = ctx.World.Hub
	local W, D = cfg.StandWidth, cfg.StandDepth
	local fz, bz = -D / 2, D / 2
	local shelfLow, shelfHigh = 5.55, 8.15 -- dessus des étagères
	local bladeScale = 1.9 -- les lames exposées se lisent depuis la pelouse
	local shelfZ = bz - 1.5
	local rarity = { props.Stone, props.Green, props.Blue, props.Purple, props.Energy, props.SellRed }

	-- Blade Shop : une lame par rareté sur l'étagère du bas, les grosses pièces au-dessus
	local bladeShop, bladeCf = stand(
		center,
		"BladeShop",
		cfg.BladeShopX,
		props.Slash,
		"World.BladeShop",
		0.8,
		{ shelfLow },
		finished(ctx, "BladeShop"),
		ctx
	)
	if bladeShop:FindFirstChild("Mesh") == nil then
		local bladeDecor = bladeShop:FindFirstChild("Decor") :: Instance
		local wares = {}
		local kinds = { "sword", "katana", "cleaver", "axe", "katana", "sword" }
		for k = 1, #kinds do
			local one = {}
			blade(one, 0, 0, 0, kinds[k], rarity[k], ctx)
			local spot = bladeCf * CFrame.new(-6.5 + (k - 1) * 2.6, shelfLow, shelfZ + 0.3)
			Kit.blocks(G, bladeDecor, spot, one, Kit.DECOR, bladeScale)
		end
		-- Côté opposé au canyon : enclume sur son billot, tonneau de lames
		local out = if cfg.BladeShopX > 0 then -1 else 1
		local ax, az = out * (W / 2 + 3.2), fz + 0.5
		local iron = props.DarkMetal
		for _, b in
			{
				{ ax, 0, az, 2.2, 1.4, 2.2, props.WoodDark },
				{ ax, 1.4, az, 1.6, 0.4, 1, iron },
				{ ax, 1.8, az, 0.9, 0.5, 0.7, iron },
				{ ax, 2.3, az, 2.6, 0.7, 1.1, Kit.shade(iron, 0.12) },
				{ ax - out * 1.6, 2.5, az, 0.7, 0.4, 0.7, Kit.shade(iron, 0.12) },
				{ ax + 0.3, 3, az + 0.1, 0.9, 0.5, 0.5, props.Metal }, -- marteau
				{ ax + 0.3, 3.1, az - 0.6, 0.25, 0.25, 1.1, props.Wood },
			}
		do
			table.insert(wares, b)
		end
		local tx, tz = out * (W / 2 + 2.6), bz - 1.4
		for _, b in
			{
				{ tx, 0, tz, 2.2, 2.8, 2.2, props.Wood },
				{ tx, 0.5, tz, 2.4, 0.3, 2.4, iron },
				{ tx, 2, tz, 2.4, 0.3, 2.4, iron },
			}
		do
			table.insert(wares, b)
		end
		for k, offset in { { -0.5, -0.4 }, { 0.5, 0.1 }, { -0.1, 0.6 } } do
			local hx, hz = tx + offset[1], tz + offset[2]
			table.insert(wares, { hx, 2.8, hz, 0.4, 0.3, 0.16, props.Metal })
			table.insert(wares, { hx, 3.1, hz, 0.9, 0.2, 0.3, props.Energy })
			table.insert(wares, { hx, 3.3, hz, 0.28, 0.6, 0.28, props.WoodDark })
			table.insert(wares, { hx, 3.9, hz, 0.36, 0.2, 0.36, rarity[k + 2] })
		end
		Kit.blocks(G, bladeDecor, bladeCf, wares, Kit.DECOR)
	end

	-- Stand de vente : sacs, piles de pièces et caisses, caisse enregistreuse, marchand
	local sellStand, sellCf = stand(
		center,
		"SellStand",
		cfg.SellStandX,
		props.SellRed,
		"World.Sell",
		0.45,
		{ shelfLow, shelfHigh },
		finished(ctx, "SellStand"),
		ctx
	)
	local sellDecor = sellStand:FindFirstChild("Decor") :: Instance
	local goods = {}
	sack(goods, -6.4, shelfLow, shelfZ, ctx)
	coins(goods, -4.6, shelfLow, shelfZ, 5, ctx)
	coins(goods, -3.6, shelfLow, shelfZ, 3, ctx)
	crate(goods, -1.6, shelfLow, shelfZ, 1.8, 1.5, 1.1, ctx)
	sack(goods, 0.8, shelfLow, shelfZ, ctx)
	coins(goods, 2.6, shelfLow, shelfZ, 4, ctx)
	coins(goods, 3.6, shelfLow, shelfZ, 6, ctx)
	sack(goods, 5.8, shelfLow, shelfZ, ctx)
	crate(goods, -5.6, shelfHigh, shelfZ, 2, 1.4, 1.1, ctx)
	sack(goods, -3, shelfHigh, shelfZ, ctx)
	for k = 0, 2 do -- lingots en pyramide
		table.insert(goods, { -0.4 + k * 1.1, shelfHigh, shelfZ, 1, 0.45, 0.7, props.Energy })
	end
	table.insert(goods, { 0.15, shelfHigh + 0.45, shelfZ, 1, 0.45, 0.7, Kit.shade(props.Energy, 0.15) })
	table.insert(goods, { 1.25, shelfHigh + 0.45, shelfZ, 1, 0.45, 0.7, Kit.shade(props.Energy, -0.1) })
	crate(goods, 4, shelfHigh, shelfZ, 1.6, 1.2, 1.1, ctx)
	coins(goods, 6, shelfHigh, shelfZ, 4, ctx)
	-- Sur le comptoir : caisse, billets, pièces
	for _, b in
		{
			{ -5.5, 4.5, fz + 1, 2.2, 1.1, 1.5, props.DarkMetal },
			{ -5.5, 5.6, fz + 1.2, 1.6, 0.5, 0.9, Kit.shade(props.DarkMetal, 0.15) },
			{ -5.5, 4.75, fz + 0.22, 1.4, 0.4, 0.06, props.Energy },
			{ 4.6, 4.5, fz + 1.1, 1.5, 0.3, 0.9, props.Money },
			{ 4.75, 4.8, fz + 1, 1.5, 0.25, 0.9, Kit.shade(props.Money, -0.14) },
		}
	do
		table.insert(goods, b)
	end
	coins(goods, 6.4, 4.5, fz + 0.9, 4, ctx)
	coins(goods, 7.3, 4.5, fz + 1.3, 2, ctx)
	-- Côté opposé au canyon : caisses empilées et gros sac
	local sellOut = if cfg.SellStandX > 0 then -1 else 1
	local cx = sellOut * (W / 2 + 3)
	crate(goods, cx + sellOut * 0.6, 0, bz - 2.2, 3.4, 3.2, 3, ctx)
	crate(goods, cx + sellOut * 0.9, 3.2, bz - 2.1, 2.2, 2, 2.2, ctx)
	crate(goods, cx - sellOut * 0.6, 0, fz - 0.4, 2.4, 2.2, 2.2, ctx)
	sack(goods, cx + sellOut * 2.6, 0, fz + 0.2, ctx)
	-- Marchepied du marchand, derrière le comptoir
	table.insert(goods, { 0, 0.4, 0.2, 2.6, 0.8, 2, props.WoodDark })
	Kit.blocks(G, sellDecor, sellCf, goods, Kit.DECOR)
	merchant(sellStand, sellCf * CFrame.new(0, 1.2, 0.2), ctx)
	-- Place du PNJ Vente (repère pour le modèle du pipeline voxel qui remplacera le marchand en blocs)
	local counter = sellStand.PrimaryPart :: BasePart
	G.box(sellStand, "NpcSpot", Vector3.new(2, 5, 2), counter.CFrame * CFrame.new(0, 0.5, 2.5), props.WarmWhite, GHOST)

	-- Coffre gratuit, entre le Blade Shop et la bande de lancement (ouverture : après la V0)
	local chestCfg = cfg.FreeChest
	local cw, ch, cd = chestCfg.Width, chestCfg.Height, chestCfg.Depth
	local chestPosition = Vector3.new(chestCfg.X, cfg.FloorY, chestCfg.Z)
	-- -Z local = vers le hub, tourné de Yaw degrés
	local chestCf = CFrame.lookAt(chestPosition, chestPosition + Vector3.zAxis)
		* CFrame.Angles(0, math.rad(chestCfg.Yaw), 0)
	local chest = G.model(center, "FreeChest")
	local bodyHeight = ch * 0.55
	local base = G.box(
		chest,
		"Base",
		Vector3.new(cw, bodyHeight, cd),
		chestCf * CFrame.new(0, 0.4 + bodyHeight / 2, 0),
		props.Wood
	)
	chest.PrimaryPart = base
	local chestAsset = finished(ctx, "FreeChest")
	if chestAsset then
		-- Le socle garde la collision, invisible ; le modèle fini fait le coffre
		base.Transparency = 1
		place(chest, chestAsset, chestCf, chestCfg.Scale)
		return
	end
	local gold, goldDark = props.Energy, Kit.shade(props.Energy, -0.16)
	local lidY = 0.4 + bodyHeight
	local chestBlocks = {
		{ 0, 0, 0, cw + 1.4, 0.4, cd + 1.4, Kit.shade(props.Stone, -0.15) },
		{ 0, lidY, 0, cw + 0.3, 0.7, cd + 0.3, Kit.shade(props.Wood, -0.08), "Lid" },
		{ 0, lidY + 0.7, 0, cw - 0.3, 0.6, cd - 0.4, props.Wood },
		{ 0, lidY + 1.3, 0, cw - 1.2, 0.4, cd - 1.2, Kit.shade(props.Wood, 0.12) },
		{ 0, lidY - 0.1, -cd / 2 - 0.16, cw + 0.5, 0.3, 0.2, goldDark },
		{ 0, lidY - 0.7, -cd / 2 - 0.2, 1, 1.2, 0.3, gold }, -- serrure
		{ 0, lidY - 0.5, -cd / 2 - 0.36, 0.3, 0.5, 0.06, props.Ink },
	}
	for _, sx in { -1, 1 } do
		-- ferrures : bandes sur le corps et le couvercle, cornières aux angles
		table.insert(chestBlocks, { sx * cw * 0.3, 0.4, -cd / 2 - 0.08, 0.6, bodyHeight, 0.16, goldDark })
		table.insert(chestBlocks, { sx * cw * 0.3, lidY, 0, 0.6, 0.76, cd + 0.5, gold })
		table.insert(chestBlocks, { sx * cw * 0.3, lidY + 0.7, 0, 0.6, 0.66, cd - 0.2, gold })
		table.insert(chestBlocks, { sx * cw * 0.3, lidY + 1.3, 0, 0.6, 0.46, cd - 1, gold })
		for _, sz in { -1, 1 } do
			table.insert(chestBlocks, { sx * (cw / 2 - 0.15), 0.4, sz * (cd / 2 - 0.15), 0.5, bodyHeight, 0.5, gold })
		end
	end
	Kit.blocks(G, chest, chestCf, chestBlocks, Kit.SOFT)
end

return HubStands
