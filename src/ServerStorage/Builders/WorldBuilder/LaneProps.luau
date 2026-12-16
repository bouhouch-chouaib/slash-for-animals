--!strict
-- Props du couloir (doc 03 §5) : modèles finis au kit stud rangés dans la place
-- (ServerStorage/Assets/Props/<dossier du biome>, faits par tools/stud/*_props.py), posés selon
-- Config/World.Lane.Props. Au sol, ils restent le long des falaises : rien au milieu du couloir ne doit
-- gêner la vue d'un animal (doc 03 §6, règle 7). Les arbres vont sur les terrasses et le plateau, le
-- repère du biome au bord du plateau (moulin de la Prairie, baobab de la Savane) ou contre la falaise
-- (cascade de la Jungle). Le dernier biome peut avoir des îles dans le ciel (`Sky`) et un final au bout
-- du couloir (`Finale`, le palais du Paradis). Sans modèles dans la place, rien n'est posé.

local CollectionService = game:GetService("CollectionService")

local LaneProps = {}

type Weighted = { any } -- { nom du modèle, poids }

local function pick(rng: Random, list: { Weighted }): string
	local total = 0
	for _, entry in list do
		total += entry[2]
	end
	local roll = rng:NextNumber(0, total)
	for _, entry in list do
		roll -= entry[2]
		if roll <= 0 then
			return entry[1]
		end
	end
	return list[#list][1]
end

-- Copie d'un modèle fini, posée sur `cf` (pivot au sol), sans collision
local function place(parent: Instance, asset: Model, cf: CFrame, scale: number): Model
	local copy = asset:Clone()
	if scale ~= 1 then
		copy:ScaleTo(scale)
	end
	copy:PivotTo(cf)
	for _, part in copy:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
		end
	end
	copy.Parent = parent
	return copy
end

local function yaw(degrees: number): CFrame
	return CFrame.Angles(0, math.rad(degrees), 0)
end

-- Eau qui tombe : petits blocs devant une chute, que DecorController fait descendre en boucle.
-- `cf` : pivot du modèle, `baseY` : sa hauteur. `flow.X` décale la nappe sur le côté (0 par défaut).
local function pour(ctx: any, parent: Instance, cf: CFrame, baseY: number, flow: any, rng: Random)
	local G = ctx.Geometry
	local water = G.folder(parent, "Flow")
	for i = 1, flow.Count do
		local size = flow.Size[(i - 1) % #flow.Size + 1]
		local color = ctx.Biomes.Props[flow.Colors[(i - 1) % #flow.Colors + 1]]
		local x = (flow.X or 0) + (rng:NextNumber() - 0.5) * (flow.Width - size[1])
		local y = rng:NextNumber(flow.Bottom, flow.Top)
		local block = G.box(
			water,
			"Drop",
			Vector3.new(size[1], size[2], size[3]),
			cf * CFrame.new(x, y, flow.Out + (i % 3) * 0.05),
			color,
			{ CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
		)
		block.Material = Enum.Material.SmoothPlastic
		block.TopSurface = Enum.SurfaceType.Smooth
		block.FrontSurface = Enum.SurfaceType.Smooth
		block.BackSurface = Enum.SurfaceType.Smooth
		block.LeftSurface = Enum.SurfaceType.Smooth
		block.RightSurface = Enum.SurfaceType.Smooth
		block.BottomSurface = Enum.SurfaceType.Smooth
		block:SetAttribute("FlowTop", baseY + flow.Top)
		block:SetAttribute("FlowBottom", baseY + flow.Bottom)
		block:SetAttribute("FlowSpeed", flow.StudsPerSecond)
		CollectionService:AddTag(block, ctx.World.Tags.DecorFlow)
	end
end

-- Lumière : plaques en Neon devant une porte ou des fenêtres, une lampe sur la première.
-- Positions dans le repère du modèle (x, hauteur, profondeur), multipliées par son échelle.
local function shine(ctx: any, parent: Instance, cf: CFrame, glow: any, scale: number)
	local G = ctx.Geometry
	local lights = G.folder(parent, "Glow")
	for i, plate in glow.Plates do
		local size, at = plate.Size, plate.At
		local part = G.box(
			lights,
			"Light",
			Vector3.new(size[1], size[2], size[3]) * scale,
			cf * CFrame.new(Vector3.new(at[1], at[2], at[3]) * scale),
			glow.Color,
			{ CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
		)
		part.Material = Enum.Material.Neon
		part.FrontSurface = Enum.SurfaceType.Smooth
		part.BackSurface = Enum.SurfaceType.Smooth
		if i == 1 then
			local lamp = Instance.new("PointLight")
			lamp.Range = glow.Lamp.Range
			lamp.Brightness = glow.Lamp.Brightness
			lamp.Color = Color3.fromHex(glow.Color)
			lamp.Parent = part
		end
	end
end

-- Arche-portail modélisée du biome n° `index` (Config/World.Lane.Props.ById[...].Arch), posée à l'entrée
-- de la zone, face au hub, avec le nom du biome sur sa plaque. Renvoie nil s'il n'y a pas de modèle :
-- le couloir construit alors l'arche en blocs.
function LaneProps.arch(folder: Folder, ctx: any, index: number): Model?
	local World, Zones, Layout, G = ctx.World, ctx.Zones, ctx.Layout, ctx.Geometry
	local L = World.Lane
	local zone = Zones.List[index]
	local biome = L.Props.ById[zone.Id]
	local assets = if ctx.Props and biome then ctx.Props:FindFirstChild(biome.Folder) else nil
	local asset = if assets and biome.Arch then assets:FindFirstChild(biome.Arch) else nil
	if not asset or not asset:IsA("Model") then
		return nil
	end
	local d0 = Layout.zoneSpan(index, Zones.Layout.ZoneLength)
	local arch = place(folder, asset, CFrame.new(0, 0, -d0), 1)
	arch.Name = "Arch"

	-- Plaque invisible devant la plaque sombre du modèle : elle porte le nom, face à la base (+Z)
	local sign = L.ArchSign
	local y = L.ArchHeight + L.ArchBeamHeight / 2
	local plate = G.invisible(
		arch,
		"Sign",
		Vector3.new(-sign.Width / 2, y - sign.Height / 2, -d0 + sign.Out - 0.2),
		Vector3.new(sign.Width / 2, y + sign.Height / 2, -d0 + sign.Out),
		false
	)
	G.label(
		plate,
		Enum.NormalId.Back,
		`Zone.{zone.Id}`,
		ctx.text(`Zone.{zone.Id}`),
		ctx.Biomes.Props,
		ctx.Theme.Fonts.Biome
	)
	return arch
end

-- Pose les props de la zone n° `index` dans `folder`. Renvoie le nombre de modèles posés.
function LaneProps.build(folder: Folder, ctx: any, index: number): number
	local World, Zones, Layout, G = ctx.World, ctx.Zones, ctx.Layout, ctx.Geometry
	local L = World.Lane
	local cfg = L.Props
	local zone = Zones.List[index]
	local biome = cfg.ById[zone.Id]
	local assets = if ctx.Props and biome then ctx.Props:FindFirstChild(biome.Folder) else nil
	if not biome or not assets then
		return 0
	end

	local rng = Random.new(cfg.Seed + index)
	local zoneLength = Zones.Layout.ZoneLength
	local d0, d1 = Layout.zoneSpan(index, zoneLength)
	local wallStart = if index == 1 then World.Hub.FrontWallDepth else d0
	local inner = L.Width / 2
	local parent = G.folder(folder, "Props")
	local count = 0

	local function model(name: string): Model?
		local found = assets:FindFirstChild(name)
		return if found and found:IsA("Model") then found else nil
	end
	local function scaleOf(base: number?): number
		return (base or 1) * (1 + rng:NextNumber(-cfg.ScaleJitter, cfg.ScaleJitter))
	end
	-- Distances le long de la zone, espacées de `spacing` avec un peu de hasard
	local function steps(spacing: number, from: number, to: number): { number }
		local list = {}
		local d = from + rng:NextNumber(0, spacing)
		while d < to do
			table.insert(list, d)
			d += spacing * rng:NextNumber(0.7, 1.3)
		end
		return list
	end

	-- Options d'un biome dense (Ville néon). `Facing` : angle fixe au lieu d'un angle au hasard
	-- (0 = face à la base, 90 = face au couloir). `Gap` : écart minimal entre deux props voisins.
	local function turnOf(facing: number?, side: number): number
		return if facing then -side * facing else rng:NextNumber(0, 360)
	end
	type Spot = { X: number, D: number, Radius: number }
	-- Réserve la place du prop dans `spots` ; false s'il chevauche un prop déjà posé
	local function reserve(spots: { Spot }, gap: number?, asset: Model, x: number, d: number, scale: number): boolean
		if not gap then
			return true
		end
		local size = asset:GetExtentsSize()
		local radius = (size.X + size.Z) / 4 * scale
		for _, spot in spots do
			if math.sqrt((spot.X - x) ^ 2 + (spot.D - d) ^ 2) < spot.Radius + radius + gap then
				return false
			end
		end
		table.insert(spots, { X = x, D = d, Radius = radius })
		return true
	end

	-- Un repère (`Landmark`) ou plusieurs (`Landmarks`, l'Enfer)
	local landmarks = biome.Landmarks or (if biome.Landmark then { biome.Landmark } else {})
	-- Place prise par un repère : son côté du plateau, ou toute la pente s'il est contre la falaise
	local function taken(side: number, d: number, plateau: boolean): boolean
		for _, landmark in landmarks do
			if
				side == landmark.Side
				and math.abs(d - d0 - landmark.Distance) < landmark.Clear
				and (plateau or landmark.Anchor == "Cliff")
			then
				return true
			end
		end
		return false
	end
	for _, side in { -1, 1 } do
		-- Au sol, le long de la falaise : jamais devant une grotte
		local caves = Layout.caveOffsets(zoneLength, L.CaveSpacing, L.CaveBoundaryClearance, L.CaveStagger, side)
		local function nearCave(d: number): boolean
			for _, cave in caves do
				if math.abs(d0 + cave - d) < L.CaveWidth / 2 + cfg.CaveClear then
					return true
				end
			end
			return false
		end
		local floor = biome.Floor
		local floorSpots: { Spot } = {}
		for _, d in steps(floor.Spacing, wallStart + cfg.EndClear, d1 - cfg.EndClear) do
			local name = pick(rng, floor.Assets)
			local asset = model(name)
			if asset and not nearCave(d) and not taken(side, d, false) then
				local aligned = table.find(floor.Aligned, name) ~= nil
				local x = inner - cfg.EdgeMargin - (if aligned then 0 else rng:NextNumber(0, cfg.EdgeDepth))
				-- Les modèles alignés (barrières) suivent la falaise ; les autres sont tournés au hasard
				local turn = if aligned then 90 else turnOf(floor.Facing, side)
				local scale = scaleOf(floor.Scale)
				if reserve(floorSpots, floor.Gap, asset, x, d, scale) then
					place(parent, asset, CFrame.new(side * x, 0, -d) * yaw(turn), scale)
					count += 1
				end
			end
		end

		-- Arbres sur les terrasses (une rangée par marche) et sur le bord du plateau
		-- `PlateauAssets` et `PlateauSpacing` : liste et écart propres au plateau (les grands props derrière,
		-- les petits devant, pour que rien ne bouche la vue)
		local trees = biome.Terraces
		local treeSpots: { Spot } = {}
		for k = 1, L.TerraceCount do
			local top = Layout.terraceTop(k, L.CliffHeight, L.WallHeight, L.TerraceCount)
			local x0 = inner + k * L.TerraceDepth
			local plateau = k == L.TerraceCount
			local list = if plateau then trees.PlateauAssets or trees.Assets else trees.Assets
			local spacing = if plateau then trees.PlateauSpacing or trees.Spacing else trees.Spacing
			for _, d in steps(spacing, wallStart + cfg.EndClear, d1 - cfg.EndClear) do
				local asset = model(pick(rng, list))
				local x = if plateau
					then x0 + rng:NextNumber(trees.PlateauDepth[1], trees.PlateauDepth[2])
					else x0 + L.TerraceDepth / 2
				if asset and not taken(side, d, plateau) then
					local turn = turnOf(trees.Facing, side)
					local scale = scaleOf(trees.Scale)
					if reserve(treeSpots, trees.Gap, asset, x, d, scale) then
						place(parent, asset, CFrame.new(side * x, top, -d) * yaw(turn), scale)
						count += 1
					end
				end
			end
		end
	end

	-- Repères du biome, au bord du plateau, tourné vers le couloir et un peu vers la base
	for _, landmark in landmarks do
		local body = model(landmark.Asset)
		if not body then
			continue
		end
		local at, facing
		if landmark.Anchor == "Cliff" then
			-- Au pied de la falaise, face au couloir
			at = Vector3.new(landmark.Side * (inner - landmark.Out), 0, -(d0 + landmark.Distance))
			facing = Vector3.new(-landmark.Side, 0, 0)
		else
			local x = landmark.Side * (inner + L.TerraceCount * L.TerraceDepth + landmark.Inset)
			at = Vector3.new(x, L.WallHeight, -(d0 + landmark.Distance))
			facing = Vector3.new(-landmark.Side, 0, landmark.TowardHub).Unit
		end
		-- L'avant des modèles est +Z (ils sont construits face à -Y dans Blender)
		local cf = CFrame.lookAt(at, at - facing)
		place(parent, body, cf, landmark.Scale)
		count += 1
		local spinner = if landmark.Spinner then model(landmark.Spinner.Asset) else nil
		if landmark.Spinner and spinner then
			local o = landmark.Spinner.Offset
			local copy =
				place(parent, spinner, cf * CFrame.new(Vector3.new(o[1], o[2], o[3]) * landmark.Scale), landmark.Scale)
			-- Tourne côté client autour de son axe avant-arrière (DecorController)
			copy:SetAttribute("SpinSpeed", landmark.Spinner.DegreesPerSecond)
			CollectionService:AddTag(copy, World.Tags.DecorSpin)
			count += 1
		end
		-- Modèles en plus autour du repère (aurore de la Toundra)
		for _, extra in landmark.Extras or {} do
			local asset = model(extra.Asset)
			if asset then
				local o = extra.Offset
				local copy = place(
					parent,
					asset,
					cf * CFrame.new(Vector3.new(o[1], o[2], o[3]) * landmark.Scale),
					landmark.Scale
				)
				if extra.Transparency then
					for _, part in copy:GetDescendants() do
						if part:IsA("BasePart") then
							part.Transparency = extra.Transparency
						end
					end
				end
				count += 1
			end
		end
		-- Eau qui tombe devant la chute du repère
		if landmark.Flow then
			pour(ctx, parent, cf, at.Y, landmark.Flow, rng)
		end
		-- Porte et fenêtres de lumière
		if landmark.Glow then
			shine(ctx, parent, cf, landmark.Glow, landmark.Scale)
		end
	end

	-- Îles dans le ciel, au-dessus du plateau (jamais au-dessus du couloir). Tirage à part : le reste du
	-- décor ne change pas quand on en ajoute.
	local sky = biome.Sky
	if sky then
		local skyRng = Random.new(cfg.Seed + index * 977)
		local edge = inner + L.TerraceCount * L.TerraceDepth
		for _, side in { -1, 1 } do
			for i = 1, sky.PerSide do
				local asset = model(pick(skyRng, sky.Assets))
				local d = d0 + (i - skyRng:NextNumber(0.2, 0.8)) / sky.PerSide * zoneLength
				local x = edge + skyRng:NextNumber(sky.Depth[1], sky.Depth[2])
				local y = L.WallHeight + skyRng:NextNumber(sky.Height[1], sky.Height[2])
				local scale = sky.Scale * (1 + skyRng:NextNumber(-cfg.ScaleJitter, cfg.ScaleJitter))
				if asset then
					local at = Vector3.new(side * x, y, -d)
					local facing = Vector3.new(-side, 0, sky.TowardHub).Unit
					place(parent, asset, CFrame.lookAt(at, at - facing), scale)
					count += 1
				end
			end
		end
	end
	return count
end

-- Final du couloir (`Finale`) : grand modèle posé au bout de la zone n° `index`, face au hub, à la place
-- du milieu du mur du fond. Renvoie nil s'il n'y a pas de final ou pas de modèle dans la place.
function LaneProps.finale(folder: Folder, ctx: any, index: number): Model?
	local Zones, G = ctx.Zones, ctx.Geometry
	local cfg = ctx.World.Lane.Props
	local biome = cfg.ById[Zones.List[index].Id]
	local finale = if biome then biome.Finale else nil
	local assets = if ctx.Props and biome then ctx.Props:FindFirstChild(biome.Folder) else nil
	local asset = if finale and assets then assets:FindFirstChild(finale.Asset) else nil
	if not finale or not asset or not asset:IsA("Model") then
		return nil
	end
	local _, d1 = ctx.Layout.zoneSpan(index, Zones.Layout.ZoneLength)
	local cf = CFrame.new(0, 0, -d1)
	local parent = G.folder(folder, "Props")
	local copy = place(parent, asset, cf, finale.Scale)
	local rng = Random.new(cfg.Seed + index * 7919)
	for _, flow in finale.Flows or {} do
		pour(ctx, parent, cf, 0, flow, rng)
	end
	if finale.Glow then
		shine(ctx, parent, cf, finale.Glow, finale.Scale)
	end
	return copy
end

-- Aussi utilisés par HubHeights (hauteurs du hub)
LaneProps.pick = pick
LaneProps.place = place

return LaneProps
