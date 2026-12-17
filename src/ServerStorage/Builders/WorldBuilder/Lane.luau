--!strict
-- Couloir-canyon en greybox (doc 03 §5) : une zone par biome, jusqu'à Config/World.Lane.DecorZones
-- (les zones au-delà de la dernière jouable ne sont que du décor).
-- Sol en bandes, falaise verticale à grottes, terrasses d'herbe qui montent jusqu'au plateau,
-- arches-portails entre les zones, mur du fond.
-- Chaque zone a un volume « Bounds » (attribut BiomeId) lu par LightingController.

local LaneProps = require(script.Parent.LaneProps)

local Lane = {}

function Lane.build(lane: Model, ctx: any)
	local World, Biomes, Zones, Layout, G = ctx.World, ctx.Biomes, ctx.Zones, ctx.Layout, ctx.Geometry
	local L = World.Lane
	local zoneLength = Zones.Layout.ZoneLength
	local last = math.min(math.max(Zones.lastPlayableIndex(), L.DecorZones), #Zones.List)
	local laneLength = Layout.laneLength(zoneLength, last)
	local inner = L.Width / 2
	local outer = World.Plateau.HalfWidth
	local H = L.WallHeight
	local cap = L.GrassCap
	local props = Biomes.Props

	-- Dossiers de zone
	local zoneFolders = {}
	for i = 1, last do
		local zone = Zones.List[i]
		local folder = G.model(lane, string.format("Zone_%02d_%s", i, zone.Id))
		folder.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
		folder:SetAttribute("BiomeId", zone.Id)
		folder:SetAttribute("ZoneIndex", i)
		zoneFolders[i] = folder
	end

	-- Sol : bandes de pelouse tondue sur toute la longueur, mélangées aux frontières
	local floors = {}
	for i = 1, last do
		floors[i] = G.folder(zoneFolders[i], "Floor")
	end
	local bandCount = math.ceil(laneLength / L.BandWidth)
	for g = 0, bandCount - 1 do
		local info = Layout.band(g, L.BandWidth, zoneLength, L.Transition, last)
		local color = Biomes.ById[Zones.List[info.zoneIndex].Id].Ground[info.tone]
		local home = math.clamp(math.floor((g + 0.5) * L.BandWidth / zoneLength) + 1, 1, last)
		G.span(
			floors[home],
			`Band_{g}`,
			Vector3.new(-inner, -L.FloorThickness, -g * L.BandWidth),
			Vector3.new(inner, 0, -(g + 1) * L.BandWidth),
			color
		)
	end

	for i = 1, last do
		local zone = Zones.List[i]
		local biome = Biomes.ById[zone.Id]
		local folder = zoneFolders[i]
		local d0, d1 = Layout.zoneSpan(i, zoneLength)
		-- Les falaises de la 1re zone commencent après le mur avant du hub (construit par Hub)
		local wallStart = if i == 1 then World.Hub.FrontWallDepth else d0

		-- Volume de la zone (éclairage) : couloir + plateau, jusqu'au ciel
		G.bounds(folder, Vector3.new(-outer, 0, -d0), Vector3.new(outer, L.BoundsHeight, -d1), zone.Id)

		local walls = G.folder(folder, "Walls")
		for _, side in { -1, 1 } do
			local tag = if side > 0 then "R" else "L"

			-- Falaise (k = 0) puis terrasses ; la dernière terrasse est le plateau
			for k = 0, L.TerraceCount do
				local top = Layout.terraceTop(k, L.CliffHeight, H, L.TerraceCount)
				local x0 = inner + k * L.TerraceDepth
				local x1 = if k == L.TerraceCount then outer else x0 + L.TerraceDepth
				local name = if k == 0 then `Cliff{tag}` else `Terrace{tag}_{k}`
				G.span(
					walls,
					name,
					Vector3.new(side * x0, 0, -wallStart),
					Vector3.new(side * x1, top - cap, -d1),
					biome.Wall
				)
				-- L'herbe déborde un peu au-dessus de la marche du dessous
				G.span(
					walls,
					name .. "_Grass",
					Vector3.new(side * (x0 - L.GrassOverhang), top - cap, -wallStart),
					Vector3.new(side * x1, top, -d1),
					if k == L.TerraceCount
						then biome.Plateau or biome.Grass
						elseif k == 0 then biome.Grass
						else biome.Ground[k % 2 + 1]
				)
			end

			-- Grottes : ouverture sombre bordée d'une couleur claire du biome
			for index, d in Layout.caveOffsets(zoneLength, L.CaveSpacing, L.CaveBoundaryClearance, L.CaveStagger, side) do
				local z = -(d0 + d)
				local cave = G.model(walls, `Cave{tag}_{index}`)
				local face = side * inner
				G.span(
					cave,
					"Opening",
					Vector3.new(face, 0, z - L.CaveWidth / 2),
					Vector3.new(face - side * 0.4, L.CaveHeight, z + L.CaveWidth / 2),
					props.Ink
				)
				local trimOut = face - side * 0.6
				G.span(
					cave,
					"TrimA",
					Vector3.new(face, 0, z - L.CaveWidth / 2 - L.CaveTrim),
					Vector3.new(trimOut, L.CaveHeight + L.CaveTrim, z - L.CaveWidth / 2),
					biome.CaveTrim
				)
				G.span(
					cave,
					"TrimB",
					Vector3.new(face, 0, z + L.CaveWidth / 2),
					Vector3.new(trimOut, L.CaveHeight + L.CaveTrim, z + L.CaveWidth / 2 + L.CaveTrim),
					biome.CaveTrim
				)
				G.span(
					cave,
					"TrimTop",
					Vector3.new(face, L.CaveHeight, z - L.CaveWidth / 2),
					Vector3.new(trimOut, L.CaveHeight + L.CaveTrim, z + L.CaveWidth / 2),
					biome.CaveTrim
				)
			end
		end

		-- Arche-portail à l'entrée de la zone (sauf la Prairie, qui commence au pied du hub)
		-- au thème du biome où l'on entre ; en blocs de bois si son modèle manque dans la place
		if i > 1 and not LaneProps.arch(folder, ctx, i) then
			local arch = G.model(folder, "Arch")
			local top = L.ArchHeight + L.ArchBeamHeight
			for _, side in { -1, 1 } do
				G.span(
					arch,
					"Pillar",
					Vector3.new(side * (inner - L.ArchPillarWidth), 0, -d0 - L.ArchDepth / 2),
					Vector3.new(side * inner, top, -d0 + L.ArchDepth / 2),
					props.Wood
				)
			end
			local beam = G.span(
				arch,
				"Beam",
				Vector3.new(-inner, L.ArchHeight, -d0 - L.ArchDepth / 2),
				Vector3.new(inner, top, -d0 + L.ArchDepth / 2),
				props.Wood
			)
			G.span(
				arch,
				"Crest",
				Vector3.new(-inner, top, -d0 - L.ArchDepth / 2),
				Vector3.new(inner, top + cap, -d0 + L.ArchDepth / 2),
				biome.Ground[1]
			)
			-- Nom du biome, face à la base (+Z = face Back)
			G.label(
				beam,
				Enum.NormalId.Back,
				`Zone.{zone.Id}`,
				ctx.text(`Zone.{zone.Id}`),
				props,
				ctx.Theme.Fonts.Biome
			)
		end

		LaneProps.build(folder, ctx, i)
	end

	-- Mur du fond, à la fin de la dernière zone construite. Si le dernier biome a un final (le palais du
	-- Paradis), le mur s'ouvre sur la largeur du couloir : le plateau continue de chaque côté du final, et une
	-- barrière invisible garde la fin du couloir là où était le mur.
	local lastFolder = zoneFolders[last]
	local lastBiome = Biomes.ById[Zones.List[last].Id]
	local finale = LaneProps.finale(lastFolder, ctx, last)
	local depth = if finale then L.Props.ById[Zones.List[last].Id].Finale.Depth else L.EndWallDepth
	local top = if finale then lastBiome.Plateau or lastBiome.Grass else lastBiome.Grass
	local spans = if finale then { { -outer, -inner }, { inner, outer } } else { { -outer, outer } }
	for _, x in spans do
		G.span(
			lastFolder,
			"EndWall",
			Vector3.new(x[1], 0, -laneLength),
			Vector3.new(x[2], H - cap, -laneLength - depth),
			lastBiome.Wall
		)
		G.span(
			lastFolder,
			"EndWallGrass",
			Vector3.new(x[1], H - cap, -laneLength),
			Vector3.new(x[2], H, -laneLength - depth),
			top
		)
	end
	if finale then
		G.invisible(
			lastFolder,
			"EndBarrier",
			Vector3.new(-inner, 0, -laneLength),
			Vector3.new(inner, H, -laneLength - L.EndWallDepth),
			true
		)
	end
end

return Lane
