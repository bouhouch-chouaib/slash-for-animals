--!strict
-- Stands du hub (doc 03 §5), adossés au mur avant : Blade Shop (auvent orange et blanc, lames
-- exposées, enclume), stand de vente (auvent rouge et blanc, sacs et pièces, marchand) et coffre.
-- Les noms BladeShop, SellStand, Counter, Zone, NpcSpot, FreeChest sont lus par UIController et
-- par les étapes suivantes : ne pas les renommer sans eux.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HubStands = {}

local SELLER_ROOT = 3 -- rig R6 : hauteur du centre du HumanoidRootPart au-dessus des pieds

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

-- Copie d'un modèle articulé (Kitsu, coffre) : seule sa racine est ancrée, ses pièces tiennent par leurs Motor6D et
-- c'est le client qui les anime
local function puppet(parent: Instance, name: string, asset: Model, cf: CFrame, scale: number)
	local model = asset:Clone()
	model.Name = name
	model:ScaleTo(scale)
	model:PivotTo(cf)
	model.Parent = parent
end

-- Nom flottant au-dessus d'un point du sol ; `top` : dessus de ce qu'il surmonte
local function label(parent: Instance, textKey: string, cf: CFrame, top: number, look: any, color: string, ctx: any)
	local G, props = ctx.Geometry, ctx.Biomes.Props
	local at = cf * CFrame.new(0, top + look.Gap + look.Height / 2, 0)
	local sign = G.box(parent, "Sign", Vector3.new(look.Width, look.Height, 0.2), at, color, GHOST)
	G.floatingLabel(sign, textKey, ctx.text(textKey), props, color, ctx.Theme.Fonts.Shop)
end

-- Kitsu, le gardien des quêtes du jour (doc 02 §14), devant son panneau d'affichage
local function questGiver(center: Instance, ctx: any)
	local G, props, cfg = ctx.Geometry, ctx.Biomes.Props, ctx.World.Hub
	local spot, board = cfg.Quests, cfg.Quests.Board
	local model = G.model(center, "QuestGiver")
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local function ground(x: number, z: number, yaw: number): CFrame
		local at = Vector3.new(x, cfg.FloorY, z)
		return CFrame.lookAt(at, at + Vector3.zAxis) * CFrame.Angles(0, math.rad(yaw), 0)
	end
	local feet, wall = ground(spot.X, spot.Z, spot.Yaw), ground(board.X, board.Z, 0)
	-- Ce qui arrête le joueur : un bloc invisible pour lui, un pour le panneau
	local stand = Vector3.new(spot.Height * 0.4, spot.Height, spot.Height * 0.3)
	local body = G.box(model, "Spot", stand, feet * CFrame.new(0, stand.Y / 2, 0), props.Wood)
	body.Transparency = 1
	body.CastShadow = false
	model.PrimaryPart = body
	local size = Vector3.new(board.Width, board.Height, board.Depth)
	local back = G.box(model, "Wall", size, wall * CFrame.new(0, size.Y / 2, 0), props.Wood)
	back.Transparency = 1
	back.CastShadow = false

	local top = board.Height
	local panel = finished(ctx, "QuestBoard")
	if panel then
		place(model, panel, wall, board.Scale).Name = "Board"
		top = panel:GetExtentsSize().Y * board.Scale
	end
	label(model, "World.Quests", wall, top, spot.Label, props.Purple, ctx)
	local kitsu = finished(ctx, "Kitsu")
	if kitsu then
		puppet(model, "Kitsu", kitsu, feet, spot.Height / (tonumber(kitsu:GetAttribute("Height")) or spot.Height))
	end
	CollectionService:AddTag(model, ctx.World.Tags.QuestGiver)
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

-- Vendeur : le perso de base de Roblox (rig R6 classique, couleurs dans Config/World.Hub.Seller), à la
-- taille d'un joueur. `feet` = sous ses pieds, -Z local = son regard. Seul son HumanoidRootPart est ancré :
-- DecorController l'anime au repos (tag DecorIdle).
local function seller(parent: Instance, feet: CFrame, ctx: any)
	local look = ctx.World.Hub.Seller
	local description = Instance.new("HumanoidDescription")
	local skin, shirt, legs = Color3.fromHex(look.Skin), Color3.fromHex(look.Shirt), Color3.fromHex(look.Legs)
	description.HeadColor = skin
	description.LeftArmColor = skin
	description.RightArmColor = skin
	description.TorsoColor = shirt
	description.LeftLegColor = legs
	description.RightLegColor = legs
	local model = Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R6)
	model.Name = "Seller"
	for _, item in model:GetDescendants() do
		if item:IsA("LuaSourceContainer") or item:IsA("Sound") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored = item.Name == "HumanoidRootPart"
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.EvaluateStateMachine = false
	model:SetAttribute("IdleAnimation", look.Idle)
	CollectionService:AddTag(model, ctx.World.Tags.DecorIdle)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	root.CFrame = feet * CFrame.new(0, SELLER_ROOT, 0)
	-- Petite lampe devant lui : l'ombre de l'auvent éteignait ses couleurs
	local spot = Instance.new("Attachment")
	spot.Name = "Lamp"
	spot.Position = Vector3.new(0, 1.2, -2.4)
	spot.Parent = root
	local lamp = Instance.new("PointLight")
	lamp.Brightness = look.Light
	lamp.Range = 6
	lamp.Shadows = false
	lamp.Parent = spot
	model.Parent = parent
end

-- Pan de toile que le vent fait bouger (WindController). `from`, `to` : 0 au mur, 1 au bord avant ;
-- `hang` : bord qui pend à l'avant et se balance.
local function cloth(ctx: any, part: BasePart, from: number, to: number, hang: boolean?)
	part:SetAttribute("WindFrom", from)
	part:SetAttribute("WindTo", to)
	part:SetAttribute("WindHang", hang == true)
	CollectionService:AddTag(part, ctx.World.Tags.DecorCloth)
end

-- Toile du Blade Shop : des pans en pente sur les poutres du modèle fini, en bandes `color` et
-- blanches, et un bord droit qui pend à l'avant
local function awningCloth(parent: Instance, cf: CFrame, color: string, ctx: any)
	local G, Kit = ctx.Geometry, ctx.Kit
	local cfg = ctx.World.Hub.BladeAwning
	local folder = G.folder(parent, "Awning")
	local back, front = Vector3.new(0, cfg.Back.Y, cfg.Back.Z), Vector3.new(0, cfg.Front.Y, cfg.Front.Z)
	local slope = math.atan2(back.Y - front.Y, back.Z - front.Z)
	local length = (back - front).Magnitude / cfg.Segments + cfg.Overlap
	local width = cfg.Width / cfg.Stripes
	local lip = cfg.Lip
	for i = 1, cfg.Stripes do
		local x = -cfg.Width / 2 + (i - 0.5) * width
		local tone = if i % 2 == 1 then color else ctx.Biomes.Props.WarmWhite
		for segment = 1, cfg.Segments do
			local middle = back:Lerp(front, (segment - 0.5) / cfg.Segments)
			local lying = cf * CFrame.new(x, middle.Y, middle.Z) * CFrame.Angles(-slope, 0, 0)
			local size = Vector3.new(width, cfg.Thickness, length)
			local part = G.box(folder, "Cloth", size, lying * CFrame.new(0, cfg.Thickness / 2, 0), tone, Kit.SOFT)
			cloth(ctx, part, (segment - 1) / cfg.Segments, segment / cfg.Segments)
		end
		local y = front.Y + cfg.Thickness - 0.1 - lip.Height / 2
		local size = Vector3.new(width, lip.Height, lip.Depth)
		cloth(ctx, G.box(folder, "Lip", size, cf * CFrame.new(x, y, front.Z), tone, Kit.SOFT), 1, 1, true)
	end
end

-- Stand complet, dos au mur avant. Rend le modèle et son repère (-Z local = vers le hub).
local function stand(
	parent: Instance,
	name: string,
	x: number,
	awning: string,
	textKey: string,
	scale: number, -- échelle donnée ensuite au stand : son nom garde la même hauteur partout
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
		awningCloth(model, cf, awning, ctx)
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
		local panels = {}
		local bite = 0.2 -- chaque pan mord sur celui du dessous : pas de jour quand la toile ondule
		for j = 1, stripes do
			local sx = -(W + 2) / 2 + (j - 0.5) * stripeWidth
			local tone = if j % 2 == 1 then awning else props.WarmWhite
			for step = 0, 2 do
				table.insert(panels, {
					sx,
					Hs + 0.9 - step * 0.6 - bite,
					bz - (step + 0.5) * stepDepth,
					stripeWidth,
					0.6 + bite,
					stepDepth + 0.1,
					tone,
				})
			end
			local drop = if j % 2 == 1 then 1.3 else 0.8
			table.insert(panels, { sx, Hs - 0.3 - drop, bz - reach + 0.2, stripeWidth, drop + bite, 0.4, tone })
		end
		-- Par bande : les trois gradins, puis le lambrequin
		for index, part in Kit.blocks(G, roof, cf, panels, Kit.SOFT) do
			local step = (index - 1) % 4
			if step == 3 then
				cloth(ctx, part, 1, 1, true)
			else
				cloth(ctx, part, step / 3, (step + 1) / 3)
			end
		end

		-- Pas d'enseigne : le nom flotte au-dessus de la toile (dessus du gradin du fond : Hs + 1.5)
		local height = hub.StandLabel.Height / scale
		local y = Hs + 1.5 + hub.StandLabel.Gap / scale + height / 2
		sign = G.box(model, "Sign", Vector3.new(W, height, 0.2), cf * CFrame.new(0, y, fz + 0.5), awning, GHOST)
	end
	G.floatingLabel(sign, textKey, ctx.text(textKey), props, awning, ctx.Theme.Fonts.Shop)

	-- Zone d'interaction au sol devant le comptoir, bordée d'un liseré lumineux
	local zoneDepth = hub.StandZoneDepth
	local zoneZ = fz - zoneDepth / 2 - 1
	local fill = G.box(
		model,
		"Zone",
		Vector3.new(W - 4, 0.2, zoneDepth),
		cf * CFrame.new(0, 0.1, zoneZ),
		props.WarmWhite,
		{ Transparency = 0.82, CanCollide = false, CastShadow = false }
	)
	CollectionService:AddTag(fill, ctx.World.Tags.MarkFill)
	-- Les côtés s'arrêtent contre les barres : superposés, les coins feraient tache pendant le fondu
	local frame = Kit.blocks(G, decor, cf, {
		{ 0, 0.02, zoneZ - zoneDepth / 2, W - 3.6, 0.22, 0.4, props.WarmWhite },
		{ 0, 0.02, zoneZ + zoneDepth / 2, W - 3.6, 0.22, 0.4, props.WarmWhite },
		{ -(W - 4) / 2, 0.02, zoneZ, 0.4, 0.22, zoneDepth - 0.4, props.WarmWhite },
		{ (W - 4) / 2, 0.02, zoneZ, 0.4, 0.22, zoneDepth - 0.4, props.WarmWhite },
	}, Kit.NEON)
	-- GroundMarksController fait respirer le cadre : chaque côté s'écarte vers l'extérieur
	for index, outward in { -Vector3.zAxis, Vector3.zAxis, -Vector3.xAxis, Vector3.xAxis } do
		frame[index]:SetAttribute("Outward", outward)
		CollectionService:AddTag(frame[index], ctx.World.Tags.MarkFrame)
	end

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
		1,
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

	-- Stand de vente : sacs, piles de pièces et caisses, caisse enregistreuse, vendeur
	local sellStand, sellCf = stand(
		center,
		"SellStand",
		cfg.SellStandX,
		props.SellRed,
		"World.Sell",
		cfg.SellStandScale,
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
	-- Rien au milieu de l'étagère du haut : la tête du vendeur est devant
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
	-- Marchepied du vendeur, derrière le comptoir
	table.insert(goods, { 0, 0.4, 0.2, 2.6, 0.8, 2, props.WoodDark })
	Kit.blocks(G, sellDecor, sellCf, goods, Kit.DECOR)
	-- Place du PNJ Vente (repère)
	local counter = sellStand.PrimaryPart :: BasePart
	G.box(sellStand, "NpcSpot", Vector3.new(2, 5, 2), counter.CFrame * CFrame.new(0, 0.5, 2.5), props.WarmWhite, GHOST)
	-- Petite boutique : tout le stand est réduit d'un coup, au ras du mur avant, sauf le vendeur
	local foot = sellCf * CFrame.new(0, 0, bz)
	counter.PivotOffset = counter.CFrame:ToObjectSpace(foot)
	sellStand:ScaleTo(cfg.SellStandScale)
	seller(sellStand, foot * CFrame.new(Vector3.new(0, 1.2, 0.2 - bz) * cfg.SellStandScale), ctx)

	questGiver(center, ctx)

	-- Coffre gratuit (doc 02 §12), entre le Blade Shop et la bande de lancement : ouvert côté client (ChestController)
	local chestCfg = cfg.FreeChest
	local chestPosition = Vector3.new(chestCfg.X, cfg.FloorY, chestCfg.Z)
	-- -Z local = vers le hub, tourné de Yaw degrés
	local chestCf = CFrame.lookAt(chestPosition, chestPosition + Vector3.zAxis)
		* CFrame.Angles(0, math.rad(chestCfg.Yaw), 0)
	local chest = G.model(center, "FreeChest")
	chest.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	-- Le socle garde la collision, invisible ; le modèle fini fait le coffre
	local size = Vector3.new(chestCfg.Width, chestCfg.Height * 0.8, chestCfg.Depth)
	local base = G.box(chest, "Base", size, chestCf * CFrame.new(0, size.Y / 2, 0), props.Wood)
	base.Transparency = 1
	base.CastShadow = false
	chest.PrimaryPart = base
	local chests = ReplicatedStorage.Assets:FindFirstChild("Chests")
	local chestAsset = chests and chests:FindFirstChild("Free")
	if chestAsset and chestAsset:IsA("Model") then
		puppet(chest, "Chest", chestAsset, chestCf, chestCfg.Scale)
	else
		warn("[HubStands] ReplicatedStorage/Assets/Chests/Free absent : coffre gratuit invisible")
	end
	label(chest, "World.FreeChest", chestCf, chestCfg.Height, chestCfg.Label, props.Energy, ctx)
	CollectionService:AddTag(chest, ctx.World.Tags.FreeChest)
end

return HubStands
