--!strict
-- Test du mode Sniper (étape 5) : point de vue, saut sous les arches, places des 7 animaux
-- (dans le couloir, dans leur biome, visibles pendant tout le ralenti), animal courant garanti,
-- visée et aimant. Module pur, dépendances injectées, lancé en ligne de commande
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
local SETS = 3000

function SniperTest.run(deps: Deps): { passed: number, failed: number }
	local SniperMath, LaneMath, RollMath, WorldLayout = deps.SniperMath, deps.LaneMath, deps.RollMath, deps.WorldLayout
	local Launch, Zones, Animals, Rolls, World = deps.Launch, deps.Zones, deps.Animals, deps.Rolls, deps.World
	local dash, tiers = deps.DashConfig, deps.DashTiers
	local rng, log = deps.rng, deps.log
	local sniper, show = Launch.Sniper, Launch.SniperShow
	local focus, scatter = sniper.Focus, sniper.Scatter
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
	check(sniper.SlowMoDuration == 7, "ralenti de 7 s réelles")
	check(sniper.TimeScale == 0.2, "monde à 20 % de sa vitesse")
	check(sniper.AnimalCount == 7, "7 animaux")
	check(sniper.AimAssistPx == 80 and sniper.PcHitboxScale == 1.5, "aimant 80 px, zone de clic x1,5")
	check(scatter.MinRadius == 8 and scatter.MaxRadius == 36, "animaux à 8–36 studs du point d'arrivée")

	-- 2. Sauts sur tout le couloir, depuis toute la bande de lancement
	local hub, lane = World.Hub, World.Lane
	local halfLane = lane.Width / 2
	local strip = hub.LaunchStrip
	local lateralMax = halfLane * sniper.LateralSpread
	local laneLength = WorldLayout.laneLength(Zones.Layout.ZoneLength, Launch.Lane.ShowZones)
	local fullLength = WorldLayout.laneLength(Zones.Layout.ZoneLength, last)
	local far = Launch.Lane.FarSeconds
	local jumps, tight, outside, stacked = 0, 0, 0, 0
	local nearest, farthest = math.huge, 0
	local hidden, covered = 0, 0
	local function drawPrey(zoneIndex: number, progress: number): { any }
		local species = Animals.forZone(Zones.List[zoneIndex].Id)
		local ids, probs =
			RollMath.laneProbabilities(species, Rolls.RankOneIn, progress, Rolls.DoorPairs, Rolls.PastDoorWeight)
		local set = {}
		for index = 1, sniper.AnimalCount do
			set[index] = Animals.ById[ids[RollMath.pick(probs, rng)]]
		end
		return set
	end
	for zoneIndex = 1, last do
		local d0, d1 = WorldLayout.zoneSpan(zoneIndex, Zones.Layout.ZoneLength)
		local bounds = {
			minX = -halfLane + scatter.WallMargin,
			maxX = halfLane - scatter.WallMargin,
			minZ = -(d1 - scatter.ZoneMargin),
			maxZ = -(d0 + scatter.ZoneMargin),
		}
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
						for step = 1, 20 do
							local p = SniperMath.launch(
								start,
								view.from,
								step / 20 * flight,
								flight,
								dash.Timing.Launch,
								tiers.get(tiers.forDistance(distance, laneLength)).Force
							)
							forward = forward and p.z <= previousZ + 1e-6
							low = low or p.y < start.y - 1e-6
							high = math.max(high, p.y + show.ChaseCamera.Height)
							previousZ = p.z
						end
						check(forward and not low, `saut vers l'avant et vers le haut ({where})`)
						check(high < lane.ArchHeight, `caméra du saut sous les arches ({where})`)

						-- Les 7 animaux, à leur vraie taille
						local bodies = {}
						for index, animal in drawPrey(zoneIndex, progress) do
							bodies[index] = { Radius = animal.Height * animal.Long / 2, Height = animal.Height }
						end
						local places =
							SniperMath.scatter(landing, view, sniper.AnimalCount, scatter, focus, bounds, rng, bodies)
						check(#places == sniper.AnimalCount, `7 places ({where})`)
						local inside, visible = true, true
						for i, place in places do
							local top = { x = place.x, y = bodies[i].Height, z = place.z }
							for _, eye in { view.from, view.to } do
								local _, head = SniperMath.project(top, eye, view.look, focus.Fov, 1)
								if head > 1 then
									hidden += 1
								end
							end
							inside = inside
								and place.x >= bounds.minX
								and place.x <= bounds.maxX
								and place.z >= bounds.minZ
								and place.z <= bounds.maxZ
							-- Visible sur l'écran le plus étroit, donc aussi sur les plus larges
							for _, aspect in { focus.SafeAspect, 16 / 9, 21 / 9 } do
								for _, eye in { view.from, view.to } do
									local sx, sy, depth = SniperMath.project(place, eye, view.look, focus.Fov, aspect)
									visible = visible
										and depth > 0
										and math.abs(sx) <= focus.SafeX + 1e-6
										and sy <= focus.SafeTop + 1e-6
										and sy >= -focus.SafeBottom - 1e-6
									nearest = math.min(nearest, depth)
									farthest = math.max(farthest, depth)
								end
							end
							local dx, dz = place.x - landing.x, place.z - landing.z
							local radius = math.sqrt(dx * dx + dz * dz)
							if radius < scatter.MinRadius - 1e-6 or radius > scatter.MaxRadius + 1e-6 then
								outside += 1
							end
							for j = i + 1, #places do
								local ex, ez = places[j].x - place.x, places[j].z - place.z
								if math.sqrt(ex * ex + ez * ez) < scatter.MinSpacing - 1e-6 then
									tight += 1
								end
								-- Étiquettes : deux animaux ne sont pas l'un sur l'autre à l'écran
								local other = { x = places[j].x, y = bodies[j].Height, z = places[j].z }
								local ax, ay, ad = SniperMath.project(top, view.from, view.look, focus.Fov, 1)
								local bx, by, bd = SniperMath.project(other, view.from, view.look, focus.Fov, 1)
								-- Un corps presque tout entier derrière un autre
								local half = math.tan(math.rad(focus.Fov) / 2)
								local near = math.max(bodies[i].Radius / ad, bodies[j].Radius / bd) / half
								local above = if ad < bd then by - ay else ay - by -- la tête de derrière dépasse de…
								if math.abs(ax - bx) < near * 0.4 and above < scatter.ScreenGapY then
									covered += 1
								end
								if
									math.abs(ax - bx) < scatter.ScreenGapX - 1e-6
									and math.abs(ay - by) < scatter.ScreenGapY - 1e-6
								then
									stacked += 1
								end
							end
						end
						check(inside, `animaux dans le couloir et dans leur biome ({where})`)
						check(visible, `animaux visibles pendant tout le ralenti ({where})`)
					end
				end
			end
		end
	end
	local pairsSeen = jumps * sniper.AnimalCount * (sniper.AnimalCount - 1) / 2
	check(tight <= pairsSeen * 0.002, `animaux presque jamais collés ({tight} paires sur {pairsSeen})`)
	check(stacked <= pairsSeen * 0.002, `étiquettes presque jamais superposées ({stacked} paires sur {pairsSeen})`)
	check(hidden == 0, `têtes toujours dans l'écran ({hidden} coupées)`)
	check(covered == 0, `aucun animal caché derrière un autre ({covered})`)
	check(outside == 0, `animaux toujours dans l'anneau 8–36 ({outside} en dehors)`)
	log(
		string.format(
			"SniperTest : %d sauts, animaux vus de %.0f à %.0f studs, %d paires serrées, %d hors anneau",
			jumps,
			nearest,
			farthest,
			tight,
			outside
		)
	)

	-- 3. Taille à l'écran : même l'animal le plus loin garde une zone de clic correcte en 1080p
	local smallest = SniperMath.screenRadius(1, farthest, focus.Fov, 1080)
	check(smallest * sniper.PcHitboxScale >= 8, string.format("animal lointain : %.1f px par stud", smallest))
	check(
		SniperMath.screenRadius(1, 50, focus.Fov, 1080) > SniperMath.screenRadius(1, 100, focus.Fov, 1080),
		"plus près = plus gros"
	)

	-- 4. Au moins un animal courant (rang ≤ 2) dans chaque groupe de 7
	local replaced = 0
	for zoneIndex = 1, last do
		local zone = Zones.List[zoneIndex]
		local species = Animals.forZone(zone.Id)
		local function chances(maxRank: number?): ({ string }, { number })
			return RollMath.laneProbabilities(
				species,
				Rolls.RankOneIn,
				0.95,
				Rolls.DoorPairs,
				Rolls.PastDoorWeight,
				maxRank
			)
		end
		local ids, probs = chances()
		local lowIds, lowProbs = chances(sniper.GuaranteedMaxRank)
		local missing = 0
		for _ = 1, SETS do
			local natural = false
			local set = SniperMath.drawSet(sniper.AnimalCount, sniper.GuaranteedMaxRank, function(animal: any)
				return animal.Rank
			end, function()
				local animal = Animals.ById[ids[RollMath.pick(probs, rng)]]
				natural = natural or animal.Rank <= sniper.GuaranteedMaxRank
				return animal
			end, function()
				return Animals.ById[lowIds[RollMath.pick(lowProbs, rng)]]
			end, rng)
			if not natural then
				replaced += 1
			end
			local found = false
			for _, animal in set do
				found = found or animal.Rank <= sniper.GuaranteedMaxRank
			end
			if #set ~= sniper.AnimalCount or not found then
				missing += 1
			end
		end
		check(missing == 0, `{zone.Id} : un animal de rang ≤ {sniper.GuaranteedMaxRank} dans chaque groupe`)
	end
	log(
		string.format(
			"SniperTest : %d groupes de 7 tirés, %d ont eu besoin de l'animal garanti",
			SETS * last,
			replaced
		)
	)

	-- Groupe sans aucun animal courant : un seul est remplacé
	local forced = SniperMath.drawSet(7, 2, function(rank: number)
		return rank
	end, function()
		return 6
	end, function()
		return 1
	end, rng)
	local lows = 0
	for _, rank in forced do
		if rank <= 2 then
			lows += 1
		end
	end
	check(#forced == 7 and lows == 1, "garantie : exactement un animal remplacé")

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

	-- 6. Durées : le saut le plus long reste court, le serveur attend le client sans traîner
	local longest = LaneMath.flightTime(fullLength, laneLength, sniper.FlightMin, sniper.FlightMax, fullLength, far)
	check(longest <= 4, string.format("saut le plus long : %.1f s", longest))
	check(sniper.SelectTimeout > sniper.SelectGrace, "le serveur laisse au client le temps de répondre")

	-- 7. Les 4 décollages : de plus en plus longs, tout tient dans l'élan, et tout est fini au ralenti
	local timing = dash.Timing
	check(#tiers.List == 4 and tiers.List[1].From == 0, "4 variantes, la première dès le plus petit saut")
	check(tiers.get("?") == tiers.List[1] and tiers.get(9) == tiers.List[1], "palier inconnu : le premier")
	local reached = {}
	for zoneIndex = 1, last do
		local d0 = WorldLayout.zoneSpan(zoneIndex, Zones.Layout.ZoneLength)
		for _, progress in { 0, 0.25, 0.5, 0.75, 1 } do
			local distance = d0 + Zones.Layout.EdgeMargin + progress * Zones.Layout.UsableLength
			reached[tiers.forDistance(distance, laneLength)] = true
		end
	end
	for index, tier in tiers.List do
		local before = tiers.List[index - 1]
		local name = `décollage {tier.Name}`
		check(reached[index] == true, `{name} : se voit dans les biomes ouverts`)
		check(tiers.forDistance(tier.From * laneLength, laneLength) == index, `{name} : joué dès son seuil`)
		for _, pose in { tier.Launch, tier.Glide } do
			check(dash.Poses[pose] ~= nil, `{name} : pose {pose}`)
		end
		for _, key in tier.Poses do
			check(dash.Poses[key.Pose] ~= nil, `{name} : pose {key.Pose}`)
		end
		check(not before or tier.From > before.From, `{name} : plus loin que le précédent`)
		check(not before or tier.Windup > before.Windup, `{name} : élan plus long que le précédent`)
		local late = 0
		for _, list in { tier.Poses, tier.Cuts, tier.Shakes, tier.Rings, tier.Glints, tier.Sounds } do
			for _, item in list do
				late = math.max(late, item.At)
			end
		end
		check(late <= tier.Windup, `{name} : tout commence dans l'élan`)
		check(timing.ReadyBlend <= tier.Windup - tier.Poses[1].At + 1e-6, `{name} : mise en tension finie à temps`)
		check(timing.Launch + timing.GlideBlend < sniper.FlightMin, `{name} : silhouette de vol avant le ralenti`)
		check(
			tier.Camera.Stay + tier.Camera.Catch < sniper.FlightMin,
			`{name} : la caméra l'a rattrapé avant le ralenti`
		)
	end

	log(`SniperTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return SniperTest
