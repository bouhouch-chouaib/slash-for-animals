--!strict
-- Test du mode Sniper : point de vue, saut sous les arches, mur de la Range (toujours devant le joueur et jamais
-- au-delà du dernier biome débloqué), portes visibles et à portée, visée et aimant. Les passages : TrafficTest. Module pur, dépendances injectées, lancé en ligne de commande
-- (tests/run-tests.luau) et dans Studio (RunTests.server).

local SniperTest = {}

export type Deps = {
	SniperMath: any,
	LaneMath: any,
	RollMath: any,
	WorldLayout: any,
	Launch: any,
	Zones: any,
	Animals: any,
	Rolls: any,
	World: any,
	DashConfig: any,
	DashTiers: any,
	rng: () -> number,
	log: (string) -> (),
}

-- Centre du personnage au-dessus du sol du hub (personnage de 5 studs)
local ROOT_HEIGHT = 3

function SniperTest.run(deps: Deps): { passed: number, failed: number }
	local SniperMath, LaneMath, WorldLayout = deps.SniperMath, deps.LaneMath, deps.WorldLayout
	local Launch, Zones, World = deps.Launch, deps.Zones, deps.World
	local dash, tiers = deps.DashConfig, deps.DashTiers
	local log = deps.log
	local sniper, show = Launch.Sniper, Launch.SniperShow
	local focus = sniper.Focus
	local last = Zones.lastPlayableIndex()
	local passed, failed = 0, 0

	local function check(ok: boolean, label: string)
		if ok then
			passed += 1
		else
			failed += 1
			log(`  ÉCHEC : {label}`)
		end
	end

	-- 1. Chiffres du doc 05
	check(sniper.FocusSeconds == 7, "le point de vue avance pendant 7 s")
	check(sniper.AimIdleSeconds >= 60, "une visée oubliée est annulée, pas avant une minute")
	check(sniper.AimAssistPx == 80 and sniper.PcHitboxScale == 1.5, "aimant 80 px, zone de clic x1,5")

	-- 2. Sauts sur tout le couloir, depuis toute la bande de lancement
	local hub, lane = World.Hub, World.Lane
	local halfLane = lane.Width / 2
	local strip = hub.LaunchStrip
	local lateralMax = halfLane * sniper.LateralSpread
	local laneLength = WorldLayout.laneLength(Zones.Layout, Launch.Lane.ShowZones)
	local fullLength = WorldLayout.laneLength(Zones.Layout, last)
	local far = Launch.Lane.FarSeconds
	local jumps, farthest = 0, 0
	for zoneIndex = 1, last do
		local d0 = Zones.Layout.Head + Zones.Layout.ZoneLength * (zoneIndex - 1)
		for _, progress in { 0, 0.25, 0.5, 0.75, 1 } do
			local distance = d0 + Zones.Layout.EdgeMargin + progress * Zones.Layout.UsableLength
			for _, lateral in { -lateralMax, 0, lateralMax } do
				for _, startX in { -halfLane + 2, 0, halfLane - 2 } do
					for _, startZ in { strip.EdgeWidth + 0.5, strip.Depth - 0.5 } do
						jumps += 1
						local where = `zone {zoneIndex}, avancement {progress}, x {lateral}, départ {startX};{startZ}`
						local start = { x = startX, y = hub.FloorY + ROOT_HEIGHT, z = startZ }
						local landing = { x = lateral, y = 0, z = -distance }
						local view = SniperMath.focus(start, landing, focus)

						-- Point de vue : dans le couloir, au-dessus du sol, sous les arches
						check(
							math.abs(view.from.x) < halfLane and math.abs(view.to.x) < halfLane,
							`point de vue dans le couloir ({where})`
						)
						check(view.from.y == focus.Height and view.to.y > 0, `hauteur du point de vue ({where})`)

						-- Saut : toujours vers l'avant, jamais plus bas que le départ, caméra sous les arches
						local previousZ = start.z
						local forward, low, high = true, false, 0
						local flight = LaneMath.flightTime(
							distance,
							laneLength,
							sniper.FlightMin,
							sniper.FlightMax,
							fullLength,
							far
						)
						-- La lame et la jauge choisissent le décollage : les 4 servent à toutes les distances
						for _, tier in tiers.List do
							previousZ = start.z
							for step = 1, 20 do
								local p = SniperMath.launch(
									start,
									view.from,
									step / 20 * flight,
									flight,
									dash.Timing.Launch,
									tier.Force
								)
								forward = forward and p.z <= previousZ + 1e-6
								low = low or p.y < start.y - 1e-6
								high = math.max(high, p.y + show.ChaseCamera.Height)
								previousZ = p.z
							end
						end
						check(forward and not low, `saut vers l'avant et vers le haut ({where})`)
						check(high < lane.ArchHeight, `caméra du saut sous les arches ({where})`)

						-- Au moins une paire de portes entière entre le joueur et le mur, visible du début à la fin
						-- sur l'écran le plus étroit
						local open = 0
						for _, offset in WorldLayout.doors(zoneIndex, Zones.Layout, lane, 1) do
							local door = { x = 0, y = 0, z = -offset }
							local seen = -door.z + 4 <= distance + Launch.Wall.Ahead
							for _, eye in { view.from, view.to } do
								local sx, sy, depth = SniperMath.project(door, eye, view.look, focus.Fov, 4 / 3)
								seen = seen and depth > 0 and math.abs(sx) < 0.9 and math.abs(sy) < 0.95
								farthest = if seen then math.max(farthest, depth) else farthest
							end
							open += if seen then 1 else 0
						end
						check(open >= 1, `une paire de portes visible et à portée ({where})`)
					end
				end
			end
		end
	end
	log(string.format("SniperTest : %d sauts, portes à portée vues jusqu'à %.0f studs", jumps, farthest))

	-- 3. Taille à l'écran : même l'animal le plus loin garde une zone de clic correcte en 1080p
	local smallest = SniperMath.screenRadius(1, farthest, focus.Fov, 1080)
	check(smallest * sniper.PcHitboxScale >= 8, string.format("animal lointain : %.1f px par stud", smallest))
	check(
		SniperMath.screenRadius(1, 50, focus.Fov, 1080) > SniperMath.screenRadius(1, 100, focus.Fov, 1080),
		"plus près = plus gros"
	)

	-- 4. Mur de la Range : à pleine puissance, toujours un peu après le point d'arrivée et dans un biome débloqué
	for zoneIndex = 1, last do
		local from = Zones.List[zoneIndex].RangeRequired
		local cap = LaneMath.unlockedCap(from, Zones.List, last)
		for _, share in { 0, 0.3, 0.7, 0.999 } do
			local range = from + (cap - from) * share
			local full = LaneMath.fullPower(range, 1, Zones.List, last, Zones.Layout)
			local wall = full.distance + Launch.Wall.Ahead
			check(
				wall < WorldLayout.laneLength(Zones.Layout, zoneIndex),
				`zone {zoneIndex} : le mur reste dans le biome débloqué`
			)
			check(full.zoneIndex == zoneIndex, `zone {zoneIndex} : le mur est dans le dernier biome débloqué`)
			for _, gauge in { 1, 10, 20 } do
				local effective = LaneMath.effectiveRange(range, gauge, 20, 1.15, 1, cap)
				local spot = LaneMath.locate(effective, Zones.List, last, Zones.Layout, zoneIndex)
				check(spot.distance < wall, `zone {zoneIndex}, jauge {gauge} : on tombe avant le mur`)
			end
		end
	end

	-- 5. Visée : zone de clic sur PC, aimant sur mobile et manette
	local targets = {
		{ x = 500, y = 400, radius = 30 },
		{ x = 620, y = 400, radius = 30 },
		{ x = 900, y = 700, radius = 12 },
	}
	check(SniperMath.pick(505, 410, targets, 0) == 1, "PC : clic dans la zone d'un animal")
	check(SniperMath.pick(560, 400, targets, 0) == nil, "PC : clic entre deux animaux, rien")
	check(SniperMath.pick(900, 720, targets, 0) == nil, "PC : clic à côté d'un petit animal, rien")
	check(
		SniperMath.pick(900, 760, targets, sniper.AimAssistPx) == 3,
		"mobile : toucher à 60 px, l'aimant prend l'animal"
	)
	check(SniperMath.pick(900, 800, targets, sniper.AimAssistPx) == nil, "mobile : toucher à 100 px, rien")
	check(SniperMath.pick(570, 400, targets, sniper.AimAssistPx) == 2, "mobile : entre deux animaux, le plus proche")
	check(SniperMath.pick(100, 100, {}, sniper.AimAssistPx) == nil, "aucune cible")

	-- Visée au doigt : le viseur glisse, se colle, suit son animal et n'en change que si on le bouge
	local finger = sniper.Finger
	local function step(aim: any, list: any): number?
		return SniperMath.fingerStep(aim, list, sniper.AimAssistPx, finger.Keep, finger.Switch, 1000, 800)
	end
	local herd = { { x = 500, y = 400, radius = 30 }, { x = 640, y = 400, radius = 30 } }
	local aim = SniperMath.fingerAim(470, 400)
	check(step(aim, herd) == 1, "doigt : collé au plus proche dès le départ")
	herd[1].x += 90
	check(step(aim, herd) == 1 and aim.x == 560, "doigt : le viseur suit l'animal qui marche")
	herd[2].x = 562
	check(step(aim, herd) == 1, "doigt : un autre animal qui passe dessous ne prend pas sa place")
	herd[2].x = 700
	step(aim, herd)
	SniperMath.fingerDrag(aim, 110, 0, 1000, 800)
	check(step(aim, herd) == 2, "doigt : glisser change d'animal")
	SniperMath.fingerDrag(aim, 0, 300, 1000, 800)
	check(step(aim, herd) == nil, "doigt : loin de tout, plus rien de visé")
	SniperMath.fingerHold(aim, 1, herd[1])
	check(step(aim, herd) == 1, "doigt : toucher un animal y amène le viseur")
	herd[1].x, herd[1].y = math.huge, math.huge
	check(step(aim, herd) == nil and aim.x < 1000, "doigt : l'animal rentré dans sa porte est lâché")
	SniperMath.fingerDrag(aim, -9e4, 9e4, 1000, 800)
	check(aim.x == 0 and aim.y == 800, "doigt : le viseur ne sort pas de l'écran")

	-- 5 bis. Barre de recul : jusqu'au premier biome, jamais avant l'entrée du couloir, et une demande du client ne la
	-- dépasse pas
	local rewind = sniper.Rewind
	for zoneIndex = 1, last do
		local eye = WorldLayout.zoneSpan(zoneIndex, Zones.Layout) + Zones.Layout.ZoneLength / 2
		local room = SniperMath.rewindRoom(eye, rewind)
		check(math.abs(eye - room - rewind.MinEye) < 1e-6, `zone {zoneIndex} : le recul va jusqu'à l'entrée`)
	end
	check(SniperMath.rewindRoom(1, rewind) == 0, "collé à l'entrée : pas de recul")
	check(SniperMath.rewindBy(150, 400) == 150, "recul demandé dans la limite")
	check(SniperMath.rewindBy(9e9, 400) == 400 and SniperMath.rewindBy(-50, 400) == 0, "recul demandé hors limite")
	check(SniperMath.rewindBy(0 / 0, 400) == 0 and SniperMath.rewindBy("150", 400) == 0, "recul demandé invalide")

	-- 6. Durées : le saut le plus long reste court, le serveur attend le client sans traîner
	local longest = LaneMath.flightTime(fullLength, laneLength, sniper.FlightMin, sniper.FlightMax, fullLength, far)
	check(longest <= 4, string.format("saut le plus long : %.1f s", longest))
	check(sniper.SelectTimeout > sniper.SelectGrace, "le serveur laisse au client le temps de répondre")

	-- 7. Les 4 décollages : de plus en plus longs, tout tient dans l'élan, et tout est fini à la visée
	local timing = dash.Timing
	check(#tiers.List == 4, "4 variantes, la première dès le plus petit saut")
	check(tiers.get("?") == tiers.List[1] and tiers.get(9) == tiers.List[1], "palier inconnu : le premier")
	for index, tier in tiers.List do
		local before = tiers.List[index - 1]
		local name = `décollage {tier.Name}`
		check(tiers.forTier(index) == index, `{name} : joué à son palier`)
		for _, pose in { tier.Launch, tier.Glide } do
			check(dash.Poses[pose] ~= nil, `{name} : pose {pose}`)
		end
		for _, key in tier.Poses do
			check(dash.Poses[key.Pose] ~= nil, `{name} : pose {key.Pose}`)
		end
		check(not before or tier.Windup > before.Windup, `{name} : élan plus long que le précédent`)
		local late = 0
		for _, list in { tier.Poses, tier.Cuts, tier.Shakes, tier.Rings, tier.Glints, tier.Sounds } do
			for _, item in list do
				late = math.max(late, item.At)
			end
		end
		check(late <= tier.Windup, `{name} : tout commence dans l'élan`)
		check(timing.ReadyBlend <= tier.Windup - tier.Poses[1].At + 1e-6, `{name} : mise en tension finie à temps`)
		check(timing.Launch + timing.GlideBlend < sniper.FlightMin, `{name} : silhouette de vol avant la visée`)
		check(
			tier.Camera.Stay + tier.Camera.Catch < sniper.FlightMin,
			`{name} : la caméra l'a rattrapé avant la visée`
		)
	end

	log(`SniperTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return SniperTest
