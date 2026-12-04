--!strict
-- Test de la disposition du hub et du couloir (étape 2). Module pur, dépendances injectées,
-- lancé en ligne de commande (tests/run-tests.luau) et dans Studio (RunTests.server).

local WorldTest = {}

export type Deps = {
	World: any,
	Zones: any,
	Launch: any,
	LaneMath: any,
	WorldLayout: any,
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
	check(hub.PlotFrontZ + hub.PlotSize < hub.Depth, "rangée de plots dans la profondeur du hub")
	local slotReach = (hub.SlotColumns - 1) / 2 * hub.SlotSpacing + hub.SlotSize / 2
	check(slotReach < hub.PlotSize / 2, "emplacements dans la largeur du plot")
	for _, rowZ in hub.SlotRowsLocalZ do
		check(math.abs(rowZ) + hub.SlotSize / 2 < hub.PlotSize / 2, `rangée d'emplacements {rowZ} dans le plot`)
	end
	check(hub.GateWidth / 2 < hub.SignOffsetX, "panneaux hors du portillon")

	-- 2. Stands : adossés au mur avant, hors de l'entrée du canyon, loin des mannequins
	for _, x in { hub.BladeShopX, hub.SellStandX } do
		check(math.abs(x) - hub.StandWidth / 2 > lane.Width / 2, `stand en {x} hors de l'entrée du canyon`)
		check(math.abs(x) + hub.StandWidth / 2 < hub.Width / 2, `stand en {x} dans le hub`)
	end
	local standReach = hub.StandDepth + hub.StandZoneDepth + 2
	local dummyFront = hub.PlotFrontZ - hub.DummySpot.Front - hub.DummySpot.Size / 2
	check(dummyFront - standReach > 15, `pelouse libre entre stands et mannequins ({dummyFront - standReach} studs)`)
	check(hub.LaunchStrip.Depth < hub.Spawn.Z, "apparition derrière la bande de lancement")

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
	local laneLength = Layout.laneLength(zoneLength, last)
	local cap = deps.LaneMath.rangeCap(Zones.List, last)
	local farthest = deps.LaneMath.locate(cap, Zones.List, last, Zones.Layout)
	check(farthest.distance < laneLength, `point le plus loin ({farthest.distance}) avant le fond ({laneLength})`)
	log(string.format("WorldTest : couloir de %d studs, point le plus loin à %d studs", laneLength, farthest.distance))

	-- 4. Vue depuis la bande de lancement jusqu'au fond : la ligne de vue passe sous chaque arche
	local eyeY = hub.FloorY + EYE_HEIGHT
	local eyeD = -hub.LaunchStrip.Depth / 2 -- milieu de la bande de lancement, juste derrière le bord
	local target = laneLength - 1
	for i = 2, last do
		local d0 = Layout.zoneSpan(i, zoneLength)
		local sightY = eyeY * (target - d0) / (target - eyeD)
		check(sightY < lane.ArchHeight, string.format("vue sous l'arche %d (%.1f < %d)", i, sightY, lane.ArchHeight))
	end

	-- 5. Bandes de sol : zones valides, mélange seulement autour des frontières
	local mixed = 0
	for g = 0, math.ceil(laneLength / lane.BandWidth) - 1 do
		local band = Layout.band(g, lane.BandWidth, zoneLength, lane.Transition, last)
		local center = (g + 0.5) * lane.BandWidth
		local home = math.floor(center / zoneLength) + 1
		if band.zoneIndex ~= home then
			mixed += 1
		end
		check(band.zoneIndex >= 1 and band.zoneIndex <= last, `bande {g} : zone valide`)
	end
	local expectedMixed = (last - 1) * (lane.Transition / lane.BandWidth - 1) / 2
	check(mixed > 0 and mixed <= (last - 1) * lane.Transition / lane.BandWidth, `bandes mélangées : {mixed}`)
	log(string.format("WorldTest : %d bandes empruntées au biome voisin (≈ %.0f attendues)", mixed, expectedMixed))

	-- 6. Grottes : loin des arches, décalées d'un mur à l'autre
	local left = Layout.caveOffsets(zoneLength, lane.CaveSpacing, lane.CaveBoundaryClearance, -1)
	local right = Layout.caveOffsets(zoneLength, lane.CaveSpacing, lane.CaveBoundaryClearance, 1)
	for _, list in { left, right } do
		for _, d in list do
			check(
				d >= lane.CaveBoundaryClearance and d <= zoneLength - lane.CaveBoundaryClearance,
				`grotte à {d} loin des arches`
			)
		end
	end
	for _, d in left do
		check(table.find(right, d) == nil, `grottes décalées à {d}`)
	end

	log(`WorldTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return WorldTest
