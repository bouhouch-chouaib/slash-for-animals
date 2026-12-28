--!strict
-- Test de la disposition du hub et du couloir (étape 2). Module pur, dépendances injectées,
-- lancé en ligne de commande (tests/run-tests.luau) et dans Studio (RunTests.server).

local WorldTest = {}

export type Deps = {
	World: any,
	Zones: any,
	Dummies: any,
	Plot: any,
	Launch: any,
	LaneMath: any,
	WorldLayout: any,
	Wind: any,
	GroundMarks: any,
	log: (string) -> (),
}

-- Hauteur des yeux du personnage au-dessus du sol (personnage de 5 studs, doc 03 §6)
local EYE_HEIGHT = 5

function WorldTest.run(deps: Deps): { passed: number, failed: number }
	local World, Zones, Layout, log = deps.World, deps.Zones, deps.WorldLayout, deps.log
	local hub, lane = World.Hub, World.Lane
	local passed, failed = 0, 0

	local function check(ok: boolean, label: string)
		if ok then
			passed += 1
		else
			failed += 1
			log(`  ÉCHEC : {label}`)
		end
	end

	-- 1. Plots : une rangée dans la cuvette, sans chevauchement, portillons du côté du canyon
	check(hub.PlotSpacing >= hub.PlotSize, "plots sans chevauchement")
	for i = 1, hub.PlotCount do
		local x = Layout.plotX(i, hub.PlotCount, hub.PlotSpacing)
		check(math.abs(x) + hub.PlotSize / 2 <= hub.Width / 2, `plot {i} dans la largeur du hub`)
	end
	-- Attribués du centre vers les côtés, en alternant gauche et droite
	check(table.concat(Layout.plotOrder(6), ",") == "3,4,2,5,1,6", "ordre des 6 plots, du centre vers les côtés")
	check(table.concat(Layout.plotOrder(5), ",") == "3,2,4,1,5", "ordre avec un nombre impair de plots")
	check(#Layout.plotOrder(hub.PlotCount) == hub.PlotCount, "chaque plot est attribuable")
	local levels = deps.Plot.Levels
	check(levels[1].Depth == hub.PlotSize, "première base carrée")
	for index, level in levels do
		check(index == 1 or level.Depth > levels[index - 1].Depth, `base {index} : plus longue que la précédente`)
		check(hub.PlotFrontZ + level.Depth + 4 < hub.Depth, `base {index} : on passe encore derrière`)
	end
	check(hub.GateWidth / 2 < hub.SignOffsetX, "panneaux hors du portillon")
	check(hub.SignTurnDegrees > 0 and hub.SignTurnDegrees < 45, "panneaux à peine tournés vers le portillon")
	-- Panneaux (pied arrière à 3,3 ; 0,7 du milieu, cadre avant à 3,7 ; 0,9 : HubPlot) devant les piliers des bases,
	-- et sans mordre sur le cercle d'entraînement
	local turn = math.rad(hub.SignTurnDegrees)
	local back = hub.SignGap - 3.3 * math.sin(turn) - 0.7 * math.cos(turn)
	check(back > hub.BaseReach, `panneaux devant les modèles de base ({string.format("%.2f", back)} studs)`)
	local edgeX = hub.SignOffsetX + 3.7 * math.cos(turn) - 0.9 * math.sin(turn)
	local edgeFront = hub.SignGap + 3.7 * math.sin(turn) + 0.9 * math.cos(turn)
	local toRing = math.sqrt((hub.DummySpot.X - edgeX) ^ 2 + (hub.DummySpot.Front - edgeFront) ^ 2)
	check(toRing > deps.Dummies.Ring.Radius, "panneau du mannequin hors du cercle d'entraînement")
	-- Dernière base : on passe entre son coin d'entraînement et l'estrade des classements (Dais, et sa marche de 0,8)
	local lastRing = Layout.plotX(hub.PlotCount, hub.PlotCount, hub.PlotSpacing)
		+ hub.DummySpot.X
		+ deps.Dummies.Ring.Radius
	local dais = hub.Width / 2 - hub.Leaderboards.Dais.Depth - 0.8
	check(dais - lastRing >= 6, `mannequins loin des classements ({dais - lastRing} studs)`)

	-- 2. Stands : adossés au mur avant, hors de l'entrée du canyon, loin des mannequins
	for _, x in { hub.BladeShopX, hub.SellStandX } do
		check(math.abs(x) - hub.StandWidth / 2 > lane.Width / 2, `stand en {x} hors de l'entrée du canyon`)
		check(math.abs(x) + hub.StandWidth / 2 < hub.Width / 2, `stand en {x} dans le hub`)
	end
	check(hub.SellStandScale >= 0.5 and hub.SellStandScale <= 1, "stand de vente réduit, pas minuscule")
	local standReach = hub.StandDepth + hub.StandZoneDepth + 2
	local dummyFront = hub.PlotFrontZ - hub.DummySpot.Clear
	check(dummyFront - standReach > 15, `pelouse libre entre stands et mannequins ({dummyFront - standReach} studs)`)
	check(hub.LaunchStrip.Depth < hub.Spawn.Z, "apparition derrière la bande de lancement")

	-- 2 ter. Décor du hub : reliefs fins (rien ne traverse les panneaux adossés aux murs), pylônes hors
	-- de la bande
	local facade = hub.Facade
	check(facade.Relief + facade.Bump < 1, "relief des falaises plus fin que les cadres des panneaux")
	check(facade.Rows >= 1 and #hub.DripHeights >= 2, "falaises : rangées et dents d'herbe")
	check(facade.Flat > 0 and facade.Flat < facade.Relief, "blocs à fleur plus fins que les reliefs")
	check(hub.Tones.Dark < 0 and hub.Tones.Light > 0, "un ton foncé et un ton clair")
	check(hub.LawnTile > 0 and hub.Width % hub.LawnTile == 0, "dalles du sol entières sur la largeur")
	check(
		math.max(table.unpack(hub.DripHeights)) <= (lane.WallHeight - hub.FloorY) * hub.DripMaxShare,
		"toutes les dents d'herbe sur les grands murs"
	)
	local vines = hub.Vines
	check(vines.Chance >= 0 and vines.Chance <= 1, "lianes : probabilité")
	check(vines.Segments[1] >= 2 and vines.Segments[1] <= vines.Segments[2], "lianes : longueur")
	check(vines.Depth > facade.Relief + facade.Bump, "lianes devant les blocs en relief")
	check(vines.Depth + vines.Width / 2 < hub.DripDepth + 0.5, "lianes sous leur dent d'herbe")
	local tip = hub.DripTip
	check(
		tip.Share[1] > 0 and tip.Share[1] <= tip.Share[2] and tip.Share[2] < 1,
		"pointes plus étroites que leur dent"
	)
	check(
		hub.StepTile > 0 and lane.TerraceDepth % hub.StepTile == 0 and hub.FrontWallDepth % hub.StepTile == 0,
		"carreaux d'herbe entiers sur une marche"
	)
	local clear = hub.StandClear
	check(clear.BladeShop >= 13 and clear.SellStand > hub.StandHeight + 5, "dents et lianes au-dessus des stands")
	local chest = hub.FreeChest
	local yaw = math.rad(math.abs(chest.Yaw))
	local chestHalfX = chest.Width / 2 * math.cos(yaw) + chest.Depth / 2 * math.sin(yaw)
	local chestHalfZ = chest.Depth / 2 * math.cos(yaw) + chest.Width / 2 * math.sin(yaw)
	check(chest.Z - chestHalfZ > 1, "coffre devant le mur avant")
	check(chest.X - chestHalfX > hub.BladeShopX + hub.StandWidth / 2 + 3, "coffre à droite du Blade Shop")
	check(chest.X + chestHalfX < hub.Width / 2 - 2, "coffre dans le lobby")

	-- Kitsu : entre le stand de vente et la bande de lancement
	local quests = hub.Quests
	check(
		lane.Width / 2 + 4 < math.abs(quests.X) and quests.X * chest.X < 0,
		"gardien des quêtes à côté de la bande"
	)
	check(
		math.abs(quests.X) + 6 < math.abs(hub.SellStandX) - hub.StandWidth * hub.SellStandScale / 2,
		"gardien écarté de la Vente"
	)

	-- 2 bis. Niveaux : couloir < hub < haut de la falaise < plateau
	check(hub.FloorY > 0 and hub.FloorY < lane.CliffHeight, "sol du hub entre le couloir et le haut de la falaise")
	check(lane.CaveHeight + lane.CaveTrim < lane.CliffHeight, "grottes dans la falaise")
	local previousTop = lane.CliffHeight
	for k = 1, lane.TerraceCount do
		local top = Layout.terraceTop(k, lane.CliffHeight, lane.WallHeight, lane.TerraceCount)
		check(top > previousTop + lane.GrassCap, `terrasse {k} plus haute que la précédente`)
		previousTop = top
	end
	check(previousTop == lane.WallHeight, "la dernière terrasse est le plateau")
	check(
		lane.Width / 2 + lane.TerraceCount * lane.TerraceDepth < World.Plateau.HalfWidth,
		"terrasses dans la largeur du plateau"
	)

	-- 3. Couloir : la lame tombe toujours avant le mur du fond
	local zoneLength = Zones.Layout.ZoneLength
	local last = Zones.lastPlayableIndex()
	local laneLength = Layout.laneLength(Zones.Layout, last)
	-- Le décor va au moins jusqu'à la dernière zone jouable, et chaque zone construite a ses props
	check(lane.DecorZones >= last, "décor construit jusqu'à la dernière zone jouable")
	check(lane.DecorZones <= #Zones.List, "pas plus de zones de décor que de zones")
	for i = 1, math.min(lane.DecorZones, #Zones.List) do
		check(lane.Props.ById[Zones.List[i].Id] ~= nil, `props définis pour la zone {Zones.List[i].Id}`)
		if i > 1 then
			local entry = lane.Props.ById[Zones.List[i].Id]
			check(entry ~= nil and type(entry.Arch) == "string", `arche définie pour la zone {Zones.List[i].Id}`)
		end
	end
	-- Final et îles du ciel : le final garde la fin du couloir, l'eau tombe vers le bas, les îles sont au-dessus du plateau
	for id, entry in lane.Props.ById do
		if entry.Finale then
			check(entry.Finale.Depth >= lane.EndWallDepth, `final de {id} : plateau au moins aussi profond que le mur`)
			for n, flow in entry.Finale.Flows do
				check(flow.Top > flow.Bottom and flow.Count > 0, `final de {id} : cascade {n} valide`)
				check(
					math.abs(flow.X) + flow.Width / 2 <= lane.Width / 2,
					`final de {id} : cascade {n} dans le couloir`
				)
			end
		end
		for n, landmark in entry.Landmarks or {} do
			check(landmark.Clear > 0 and math.abs(landmark.Side) == 1, `repère {n} de {id} : côté et place valides`)
			check(not entry.Landmark, `{id} : Landmark ou Landmarks, pas les deux`)
		end
		if entry.Sky then
			check(
				entry.Sky.Height[1] > 0 and entry.Sky.Depth[1] > 0,
				`îles de {id} au-dessus du plateau, pas du couloir`
			)
		end
	end
	local cap = deps.LaneMath.rangeCap(Zones.List, last)
	local farthest = deps.LaneMath.locate(cap, Zones.List, last, Zones.Layout)
	check(farthest.distance < laneLength, `point le plus loin ({farthest.distance}) avant le fond ({laneLength})`)
	log(string.format("WorldTest : couloir de %d studs, point le plus loin à %d studs", laneLength, farthest.distance))

	-- 4. Vue depuis la bande de lancement jusqu'au fond : la ligne de vue passe sous chaque arche
	local eyeY = hub.FloorY + EYE_HEIGHT
	local eyeD = -hub.LaunchStrip.Depth / 2 -- milieu de la bande de lancement, juste derrière le bord
	local target = laneLength - 1
	for i = 2, last do
		local d0 = Layout.zoneSpan(i, Zones.Layout)
		local sightY = eyeY * (target - d0) / (target - eyeD)
		check(sightY < lane.ArchHeight, string.format("vue sous l'arche %d (%.1f < %d)", i, sightY, lane.ArchHeight))
	end

	-- 5. Bandes de sol : zones valides, mélange seulement autour des frontières
	local mixed = 0
	for g = 0, math.ceil(laneLength / lane.BandWidth) - 1 do
		local band = Layout.band(g, lane.BandWidth, Zones.Layout, lane.Transition, last)
		local center = (g + 0.5) * lane.BandWidth
		local home = Layout.zoneAt(center, Zones.Layout, last)
		if band.zoneIndex ~= home then
			mixed += 1
		end
		check(band.zoneIndex >= 1 and band.zoneIndex <= last, `bande {g} : zone valide`)
	end
	local expectedMixed = (last - 1) * (lane.Transition / lane.BandWidth - 1) / 2
	check(mixed > 0 and mixed <= (last - 1) * lane.Transition / lane.BandWidth, `bandes mélangées : {mixed}`)
	log(string.format("WorldTest : %d bandes empruntées au biome voisin (≈ %.0f attendues)", mixed, expectedMixed))

	-- 6. Portes : loin des arches, face à face (les animaux traversent de l'une à l'autre)
	check(Layout.offHub(4, 16, 15, 3) == -3, "caméra sous le sol du hub : devant sa falaise")
	check(Layout.offHub(4, -20, 15, 3) == -20, "caméra dans le couloir : libre")
	check(Layout.offHub(18, 16, 15, 3) == 16, "caméra au-dessus du hub : libre")
	local left = Layout.caveOffsets(zoneLength, lane.CaveSpacing, lane.CaveBoundaryClearance, lane.CaveStagger, -1)
	local right = Layout.caveOffsets(zoneLength, lane.CaveSpacing, lane.CaveBoundaryClearance, lane.CaveStagger, 1)
	for _, list in { left, right } do
		for _, d in list do
			check(
				d >= lane.CaveBoundaryClearance and d <= zoneLength - lane.CaveBoundaryClearance,
				`grotte à {d} loin des arches`
			)
		end
	end
	for _, d in left do
		check(table.find(right, d) ~= nil, `porte en face à {d}`)
	end
	-- Centrées : même marge avant la première grotte et après la dernière, les deux murs confondus
	check(#left == #right and #left > 0, "autant de grottes sur chaque mur")
	check(
		math.abs(math.min(left[1], right[1]) - (zoneLength - math.max(left[#left], right[#right]))) < 1e-6,
		"grottes centrées dans la zone"
	)

	-- 7. Vent : toujours entre la brise et la rafale, sans à-coup, et une rafale par tranche
	local Wind, wind = deps.Wind, deps.World.Wind
	local previous = Wind.strength(0, wind)
	local jump, strongest, weakest = 0, 0, 1
	for i = 1, 60 * 120 do
		local strength = Wind.strength(i / 60, wind)
		jump = math.max(jump, math.abs(strength - previous))
		strongest, weakest = math.max(strongest, strength), math.min(weakest, strength)
		previous = strength
	end
	check(weakest >= wind.Calm - 1e-9 and strongest <= 1 + 1e-9, "force du vent entre la brise et la rafale")
	check(strongest > 0.99, "le vent a des rafales")
	check(jump < 0.02, `le vent monte et retombe sans à-coup ({jump})`)
	check(Wind.clothLift(0, 12, 3.4, 1, wind.Cloth) == 0, "la toile reste accrochée au mur")

	-- 8. Marques au sol : les flèches avancent vers le canyon sans jamais déborder de la bande
	local Marks, marks = deps.GroundMarks, World.GroundMarks
	local strip = hub.LaunchStrip
	local size, from, to = strip.ChevronSize, strip.Depth, strip.EdgeWidth
	local inside, forward, whole = true, true, 0
	local before = from
	for i = 0, 600 do
		local z, depth = Marks.march(from, i / 60, from, to, size, marks.March.Speed)
		inside = inside and depth >= 0 and z - depth / 2 >= to - 1e-6 and z + depth / 2 <= from + 1e-6
		forward = forward and (z <= before + 1e-6 or before - to < size) -- ne recule que pour recommencer
		whole = math.max(whole, depth)
		before = z
	end
	check(inside, "flèches coupées aux bords de la bande")
	check(forward, "flèches toujours vers le canyon")
	check(math.abs(whole - size) < 1e-6, "flèches entières au milieu de la bande")
	local rowPeriod = (from - to + size) / marks.March.Rows
	check(rowPeriod > 3 * size, "un trou entre deux flèches qui se suivent")
	check(Marks.breath(0, 4) == 0 and math.abs(Marks.breath(2, 4) - 1) < 1e-9, "respiration de 0 à 1 et retour")
	local ring = deps.Dummies.Ring
	local reach = Marks.dashRadius(marks.Ring.Swell, ring) + ring.Width / 2
	check(toRing > reach, "panneau du mannequin hors du cercle quand il s'élargit")

	log(`WorldTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return WorldTest
