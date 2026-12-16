--!strict
-- Test de la jauge et du mode Lancer (étape 4) : curseur, Range → biome, EXCEPTIONNEL, REBOND,
-- tirage de l'espèce sur 200 lancers. Module pur, dépendances injectées, lancé en ligne de
-- commande (tests/run-tests.luau) et dans Studio (RunTests.server).

local LaunchTest = {}

export type Deps = {
	GaugeMath: any,
	LaneMath: any,
	RollMath: any,
	WorldLayout: any,
	Launch: any,
	Zones: any,
	Animals: any,
	Rolls: any,
	World: any,
	LancerTiers: any,
	LancerPoses: any,
	Impacts: any,
	rng: () -> number,
	log: (string) -> (),
}

-- Hauteur de la main du personnage au-dessus du sol du hub (personnage de 5 studs)
local HAND_HEIGHT = 4

function LaunchTest.run(deps: Deps): { passed: number, failed: number }
	local GaugeMath, LaneMath, RollMath = deps.GaugeMath, deps.LaneMath, deps.RollMath
	local Launch, Zones, Animals, Rolls, World = deps.Launch, deps.Zones, deps.Animals, deps.Rolls, deps.World
	local rng, log = deps.rng, deps.log
	local gauge, throw = Launch.Gauge, Launch.Throw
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
	local function near(a: number, b: number, tolerance: number?): boolean
		return math.abs(a - b) < (tolerance or 1e-6)
	end

	-- Un lancer complet, comme LaunchService : jauge → Range effective → point de chute
	local function land(range: number, g: number, rebound: boolean?)
		local unlocked = LaneMath.unlockedIndex(range, Zones.List, last)
		local cap = LaneMath.unlockedCap(range, Zones.List, last)
		local effective = LaneMath.effectiveRange(range, g, gauge.PowerMax, Launch.Exceptional.DistanceMult, 1, cap)
		if rebound then
			effective = math.min(effective * Launch.Rebound.DistanceMult, cap)
		end
		return LaneMath.locate(effective, Zones.List, last, Zones.Layout, unlocked), unlocked
	end

	-- 1. Curseur : aller-retour, zone EXCEPTIONNELLE étroite et rapide
	local normal, exceptional, oneWay = GaugeMath.timings(gauge)
	check(near(GaugeMath.read(0, gauge), 0), "curseur à 0 au départ")
	check(near(GaugeMath.read(normal, gauge), gauge.PowerMax), "curseur à 20 à la fin de la partie large")
	check(near(GaugeMath.read(oneWay, gauge), gauge.Max), "curseur à 25 au bout de l'aller")
	check(near(GaugeMath.read(2 * oneWay, gauge), 0), "curseur revenu à 0 après l'aller-retour")
	check(near(GaugeMath.read(oneWay + 0.2, gauge), GaugeMath.read(oneWay - 0.2, gauge)), "retour par le même chemin")
	check(near(GaugeMath.read(5 * oneWay + 0.3, gauge), GaugeMath.read(oneWay - 0.3, gauge)), "mouvement périodique")
	check(near(GaugeMath.read(-1, gauge), 0), "clic avant le départ : 0")
	local wideSpeed = (1 - gauge.ExceptionalWidth) / normal
	local narrowSpeed = gauge.ExceptionalWidth / exceptional
	check(near(narrowSpeed / wideSpeed, gauge.ExceptionalSpeed), "curseur 1,6 fois plus rapide dans la zone dorée")
	local share = GaugeMath.exceptionalShare(gauge)
	check(share > 0.03 and share < 0.12, string.format("EXCEPTIONNEL dur à attraper (%.1f %% du temps)", share * 100))
	check(not GaugeMath.isExceptional(gauge.PowerMax, gauge), "20 pile n'est pas EXCEPTIONNEL")
	check(GaugeMath.isExceptional(gauge.PowerMax + 0.01, gauge), "au-dessus de 20 : EXCEPTIONNEL")
	local previous = -1
	for _, tick in gauge.Ticks do
		local x = GaugeMath.positionOf(tick, gauge)
		check(x > previous and near(GaugeMath.valueAt(x, gauge), tick), `graduation {tick} bien placée`)
		previous = x
	end
	check(
		near(GaugeMath.positionOf(gauge.PowerMax, gauge), 1 - gauge.ExceptionalWidth),
		"zone dorée = 12 % de la barre"
	)
	log(
		string.format(
			"LaunchTest : aller simple %.2f s, zone EXCEPTIONNELLE %.0f ms par passage (%.1f %% du temps)",
			oneWay,
			exceptional * 1000,
			share * 100
		)
	)

	-- 2. Range → biome à pleine puissance (critère de fin de l'étape 4)
	check(land(0, 20).zoneIndex == 1, "Range 0 : Prairie")
	check(land(900, 20).zoneIndex == 2, "Range 900 : Savane")
	check(land(3500, 20).zoneIndex == 3, "Range 3 500 : Jungle")
	check(near(land(0, 20).distance, Zones.Layout.EdgeMargin), "Range 0 : au début de la Prairie")

	-- 3. Une jauge à 10 va deux fois moins loin dans la zone qu'une jauge à 20
	local full, half = land(400, 20), land(400, 10)
	check(full.zoneIndex == 1 and half.zoneIndex == 1, "Range 400 : jauges 10 et 20 en Prairie")
	check(near(half.progress, full.progress / 2), "jauge à 10 : moitié de l'avancement")
	check(land(400, 0).progress == 0, "jauge à 0 : au pied de la zone")

	-- 4. EXCEPTIONNEL : plus loin, jamais au-delà du dernier biome débloqué
	for _, range in { 0, 50, 300, 720, 749, 750, 900, 2900, 2999, 3000, 3500, 15_000, 1e9, 300e12, 1e30 } do
		local normalThrow, unlocked = land(range, 20)
		local best = land(range, 22)
		local bounced = land(range, 22, true)
		check(best.distance >= normalThrow.distance, `Range {range} : l'EXCEPTIONNEL ne va jamais moins loin`)
		check(bounced.distance >= best.distance, `Range {range} : le REBOND ne va jamais moins loin`)
		check(best.zoneIndex <= unlocked, `Range {range} : EXCEPTIONNEL dans un biome débloqué`)
		check(bounced.zoneIndex <= unlocked, `Range {range} : REBOND dans un biome débloqué`)
		local zoneEnd = Zones.Layout.ZoneLength * (unlocked - 1) + Zones.Layout.EdgeMargin + Zones.Layout.UsableLength
		check(bounced.distance <= zoneEnd + 1e-6, `Range {range} : jamais après la fin du biome débloqué`)
	end
	check(land(300, 22).distance > land(300, 20).distance, "Range 300 : l'EXCEPTIONNEL va plus loin")
	check(
		land(720, 22).zoneIndex == 1 and near(land(720, 22).progress, 1),
		"Range 720 : plafonné au bout de la Prairie"
	)
	check(land(300, 20, true).distance > land(300, 20).distance, "Range 300 : le REBOND va plus loin")

	-- 4 bis. Distance visée : chaque biome débloqué se vise d'un appui, et on y reste
	local aimCfg = Launch.TargetRange
	local biomes = Zones.List
	for _, range in { 0, 1, 749, 750, 3500, 60_000, 1e9, 250e12, 1e30 } do
		local unlocked = LaneMath.unlockedIndex(range, biomes, last)
		for i = 1, unlocked do
			local target = LaneMath.aimZone(i, range, biomes, last, aimCfg.BiomeAim)
			local position, zone = LaneMath.aimPosition(target, range, biomes, last)
			check(zone == i, `Range {range}, biome {i} visé : le curseur y est`)
			check(position >= (i - 1) / unlocked and position <= i / unlocked, `Range {range}, biome {i} : bon segment`)
			local fraction = LaneMath.targetFraction(range, target)
			local boosted = range * fraction * Launch.Exceptional.DistanceMult * Launch.Rebound.DistanceMult
			check(
				i == unlocked or LaneMath.unlockedIndex(boosted, biomes, last) == i,
				`Range {range}, biome {i} : EXCEPTIONNEL et REBOND n'en font pas sortir`
			)
		end
		local before = -1
		for k = 0, unlocked * aimCfg.StepsPerBiome - 1 do
			local at = (k + 0.5) / (unlocked * aimCfg.StepsPerBiome)
			local target = LaneMath.aimTarget(at, range, biomes, last, aimCfg.StepsPerBiome)
			local position, zone = LaneMath.aimPosition(target, range, biomes, last)
			check(
				target >= 0 and target <= math.max(range, 0) * (1 + 1e-9),
				`Range {range}, cran {k} : jamais plus que sa Range`
			)
			check(zone == math.floor(at * unlocked) + 1, `Range {range}, cran {k} : biome sous le doigt`)
			check(position >= before - 1e-9, `Range {range}, cran {k} : la barre avance`)
			before = position
		end
		check(
			LaneMath.aimTarget(1, range, biomes, last, aimCfg.StepsPerBiome) == 0,
			`Range {range} : bout de la barre = MAX`
		)
		check(LaneMath.targetFraction(range, 0) == 1, `Range {range} : MAX = toute la Range`)
	end
	local jungle = LaneMath.aimZone(3, 60_000, biomes, last, aimCfg.BiomeAim)
	local _, later = LaneMath.aimPosition(jungle, 5e6, biomes, last)
	check(later == 3, "Jungle visée : on y reste quand la Range monte")

	-- 5. Durée du vol et délais comptés par le serveur
	local laneLength = deps.WorldLayout.laneLength(Zones.Layout.ZoneLength, Launch.Lane.ShowZones)
	check(
		near(LaneMath.flightTime(0, laneLength, throw.FlightMin, throw.FlightMax), throw.FlightMin),
		"vol le plus court"
	)
	check(
		near(LaneMath.flightTime(laneLength, laneLength, throw.FlightMin, throw.FlightMax), throw.FlightMax),
		"vol le plus long"
	)
	check(
		throw.ResolveGrace < throw.WindupSeconds + throw.FlightMin,
		"un lancer ne peut pas être conclu tout de suite"
	)
	check(Launch.Show.ResultSeconds < throw.WindupSeconds, "la valeur de jauge s'affiche pendant l'élan")
	check(Launch.Rebound.Window > 0 and Launch.Rebound.Chance > 0 and Launch.Rebound.Chance < 1, "REBOND réglé")
	check(throw.LateralSpread > 0 and throw.LateralSpread < 1, "la lame tombe dans le couloir")
	-- La lame passe sous la poutre des arches (la caméra y est bornée par LancerTiers.Camera)
	local tiers = deps.LancerTiers
	local top = World.Hub.FloorY + HAND_HEIGHT + Launch.Show.Arc.Max
	check(
		top < World.Lane.ArchHeight - tiers.Camera.UnderArch,
		string.format("lame sous les arches (%.1f < %d)", top, World.Lane.ArchHeight)
	)

	-- 5 bis. Les 4 lancers : de plus en plus longs et chargés, et tout tient dans le geste, puis dans le vol
	check(#tiers.List == 4 and tiers.List[1].From == 0, "4 lancers, le premier dès le plus petit")
	check(tiers.get("?") == tiers.List[1] and tiers.get(9) == tiers.List[1], "lancer inconnu : le premier")
	local reached = {}
	for zoneIndex = 1, last do
		local d0 = deps.WorldLayout.zoneSpan(zoneIndex, Zones.Layout.ZoneLength)
		for _, progress in { 0, 0.25, 0.5, 0.75, 1 } do
			local distance = d0 + Zones.Layout.EdgeMargin + progress * Zones.Layout.UsableLength
			reached[tiers.forDistance(distance, laneLength)] = true
		end
	end
	for name, pose in deps.LancerPoses do
		for key in deps.LancerPoses.Stance do
			check(pose[key] ~= nil, `pose {name} : {key}`)
		end
	end
	for index, tier in tiers.List do
		local before = tiers.List[index - 1]
		local name, stage, flight = `lancer {tier.Name}`, tier.Stage, tier.Flight
		check(reached[index] == true, `{name} : se voit dans les biomes ouverts`)
		check(tiers.forDistance(tier.From * laneLength, laneLength) == index, `{name} : joué dès son seuil`)
		for _, pose in { tier.Hold, stage.Launch, tier.Land or tier.Hold } do
			check(deps.LancerPoses[pose] ~= nil, `{name} : pose {pose}`)
		end
		for _, key in stage.Poses do
			check(deps.LancerPoses[key.Pose] ~= nil, `{name} : pose {key.Pose}`)
		end
		local late = 0
		for _, list in { stage.Poses, stage.Cuts, stage.Shakes, stage.Rings, stage.Glints, stage.Sounds } do
			for _, item in list do
				late = math.max(late, item.At)
			end
		end
		for _, item in { stage.Cracks, stage.Bits, stage.Dust, stage.Float, stage.Arcs, stage.Light } do
			late = math.max(late, item.At)
		end
		check(late <= stage.Windup, `{name} : tout commence dans le geste`)
		if before then
			check(tier.From > before.From, `{name} : plus loin que le précédent`)
			check(stage.Windup > before.Stage.Windup, `{name} : geste plus long que le précédent`)
			check(flight.More >= before.Flight.More, `{name} : vol au moins aussi long`)
			check(#stage.Cuts > #before.Stage.Cuts, `{name} : plus de plans du geste`)
			check(#flight.Shots > #before.Flight.Shots, `{name} : plus de plans du vol`)
			check(flight.Scale > before.Flight.Scale, `{name} : lame plus grande`)
		end
		check(flight.Freeze == 0 or flight.Freeze == deps.Impacts.Seconds.Loose, `{name} : image d'impact entière`)
		-- Au lancer le plus court de ce palier, chaque plan se lit encore
		local shortest = LaneMath.flightTime(tier.From * laneLength, laneLength, throw.FlightMin, throw.FlightMax)
			+ flight.More
			- flight.Freeze
		check(flight.Shots[1].At == 0, `{name} : le vol commence par un plan`)
		for i, shot in flight.Shots do
			local from = math.max(shot.At ^ (1 / flight.Power) * shortest, flight.Stay)
			local to = (if flight.Shots[i + 1] then flight.Shots[i + 1].At else 1) ^ (1 / flight.Power) * shortest
			check(to - from >= 0.25, string.format("%s : plan %d du vol, %.2f s", name, i, to - from))
			check(shot.On == "Blade" or shot.Meet ~= nil, `{name} : plan {i}, où elle attend`)
		end
		check(throw.ResolveLead < shortest, `{name} : le résultat arrive pendant le vol`)
	end

	-- 6. Tirage de l'espèce : jamais au-dessus du plafond de rang, les rares sortent rarement
	local function draw(zoneIndex: number, progress: number): number
		local zone = Zones.List[zoneIndex]
		local maxRank = Rolls.DoorPairs[RollMath.doorPair(progress, Rolls.DoorPairs)].MaxRank
		local ids, probs = RollMath.laneProbabilities(
			Animals.forZone(zone.Id),
			Rolls.RankOneIn,
			progress,
			Rolls.DoorPairs,
			Rolls.PastDoorWeight
		)
		local rank = Animals.ById[ids[RollMath.pick(probs, rng)]].Rank
		check(rank <= maxRank, `rang {rank} sous le plafond {maxRank}`)
		return rank
	end
	local _, _, period = GaugeMath.timings(gauge)
	local function campaign(range: number, throws: number): { number }
		local byRank = table.create(8, 0)
		for _ = 1, throws do
			-- Le joueur clique à un moment quelconque de l'aller-retour
			local g = GaugeMath.read(rng() * 2 * period, gauge)
			local spot = land(range, g)
			local rank = draw(spot.zoneIndex, spot.progress)
			byRank[rank + 1] += 1
		end
		return byRank
	end
	local counts = campaign(480, 200)
	local common = counts[1] + counts[2] + counts[3]
	local rare = counts[6] + counts[7] + counts[8]
	check(common >= 140, `200 lancers : au moins 70 % de rangs 0 à 2 ({common})`)
	check(rare <= 16, `200 lancers : au plus 8 % de rangs 5 à 7 ({rare})`)
	check(counts[8] <= 3, `200 lancers : rang 7 exceptionnel ({counts[8]})`)
	log(string.format("LaunchTest : 200 lancers à Range 480 → rangs 0 à 7 : %s", table.concat(counts, " / ")))

	log(`LaunchTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return LaunchTest
