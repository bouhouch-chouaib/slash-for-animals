--!strict
-- Test du plot et de l'entraînement (étape 3) : revenu, revente, emplacements, série, bulle,
-- chorégraphies d'entraînement (Config/Choreo, ChoreoClips, Shared/ChoreoMath).
-- Module pur, dépendances injectées, lancé en ligne de commande et dans Studio.

local EconomyTest = {}

export type Deps = {
	PlotMath: any,
	TrainingMath: any,
	Animals: any,
	Rolls: any,
	Plot: any,
	Dummies: any,
	Launch: any,
	Zones: any,
	Provisional: any,
	World: any,
	Blades: any,
	Choreo: any,
	ChoreoClips: any,
	ChoreoMath: any,
	TrainingWeapons: any,
	log: (string) -> (),
}

function EconomyTest.run(deps: Deps): { passed: number, failed: number }
	local PlotMath, TrainingMath = deps.PlotMath, deps.TrainingMath
	local Animals, Rolls, Plot, Dummies, Zones = deps.Animals, deps.Rolls, deps.Plot, deps.Dummies, deps.Zones
	local log = deps.log
	local passed, failed = 0, 0

	local function check(ok: boolean, label: string)
		if ok then
			passed += 1
		else
			failed += 1
			log(`  ÉCHEC : {label}`)
		end
	end
	local function near(a: number, b: number): boolean
		return math.abs(a - b) < 1e-6
	end
	local function animal(id: string, mutation: string, size: string, placed: boolean?)
		return { Id = id, Mutation = mutation, Size = size, Placed = placed == true }
	end
	local function income(record): number
		return PlotMath.animalIncome(record, Animals, Rolls)
	end

	-- 1. Revenu et revente (doc 05 §1) : le Poussin OR BIG du tutoriel rapporte 4,5 $/s
	check(near(income(animal("Chick", "None", "Normal")), 1), "Poussin normal : 1 $/s")
	check(near(income(animal("Chick", "Gold", "Big")), 4.5), "Poussin Or Big : 4,5 $/s")
	check(near(income(animal("Fox", "Rainbow", "Huge")), 7.5 * 16 * 3), "Renard Arc-en-ciel Huge : 360 $/s")
	check(income(animal("Dragon", "None", "Normal")) == 0, "espèce inconnue : 0 $/s")
	check(PlotMath.sellPrice(9, Plot.SellSeconds) == 9 * Plot.SellSeconds, "revente = 60 s de revenu")

	-- Niveaux de la base : places et prix montent, le premier est gratuit, les places disent le niveau
	check(Plot.Levels[1].Price == 0 and Plot.StartSlots == Plot.Levels[1].Slots, "la première base est donnée")
	for index, level in Plot.Levels do
		check(
			PlotMath.level(level.Slots, Plot.Levels) == index,
			`base {level.Id} : niveau retrouvé d'après ses places`
		)
		local before = Plot.Levels[index - 1]
		if before then
			check(
				level.Slots > before.Slots and level.Price > before.Price,
				`base {level.Id} : plus grande et plus chère`
			)
		end
	end
	check(PlotMath.level(0, Plot.Levels) == 1, "sauvegarde sans places : première base")
	for _, spot in { { 1e9, -1e9 }, { 0, 0 }, { -3, 5 } } do
		local x, z = PlotMath.clampSpot(spot[1], spot[2], { Half = 20, Back = 30 }, Plot.Place.Margin)
		check(math.abs(x) <= 20 and z >= -20 and z <= 30, "l'endroit demandé est ramené dans la base")
	end
	check(PlotMath.fromYard(0, 29, { Half = 20, Back = 30 }) == 0, "dans la base : à 0 de la clôture")
	check(PlotMath.fromYard(3, 34, { Half = 20, Back = 30 }) == 4, "derrière la base : distance au mur du fond")
	check(PlotMath.sellPrice(1.5, 60) == 90, "revente arrondie au dollar")

	-- 2. Base : seuls les animaux posés rapportent
	local owned = {
		a1 = animal("Chick", "Gold", "Large", true),
		a2 = animal("Bunny", "None", "Normal", true),
		a3 = animal("GladeStag", "None", "Normal"),
	}
	check(near(PlotMath.totalIncome(owned, Animals, Rolls), 6 + 1.5), "revenu du plot = animaux posés")
	check(PlotMath.placedCount(owned) == 2, "2 animaux posés")
	check(PlotMath.hasRoom(owned, 3), "encore de la place pour un 3e")
	check(not PlotMath.hasRoom(owned, 2), "base pleine")

	-- 2 bis. Hors ligne : payé à la seconde, jamais au-delà du plafond ni pour une horloge en retard
	local offline = { Share = 1, MaxSeconds = 3600 }
	check(PlotMath.offlineCash(10.5, 120, offline) == 1260, "2 min d'absence")
	check(PlotMath.offlineCash(10, 1e6, offline) == 36_000, "absence plafonnée")
	check(PlotMath.offlineCash(10, -50, offline) == 0, "horloge en retard : rien")
	check(PlotMath.offlineCash(0, 1e6, offline) == 0, "base vide : rien")
	check(Plot.Offline.Share > 0 and Plot.Offline.MaxSeconds > Plot.Offline.PanelSeconds, "réglages hors ligne")

	-- 3. Équiper le meilleur : les plus rentables sont posés
	local best = PlotMath.best(owned, 2, Animals, Rolls)
	check(best.a3 and best.a1 and not best.a2, "les 2 meilleurs sont choisis")
	local many = {}
	for index = 1, 12 do
		many[`a{index}`] = animal("Chick", "None", if index > 6 then "Big" else "Normal", index <= 8)
	end
	local count, bigCount = 0, 0
	for uid in PlotMath.best(many, 8, Animals, Rolls) do
		count += 1
		if many[uid].Size == "Big" then
			bigCount += 1
		end
	end
	check(count == 8 and bigCount == 6, "8 animaux posés dont les 6 Big")

	-- 4. Série (doc 02 §11) : ×1 au départ, +0,05 par minute, ×2 après 20 min, jamais plus
	local streakCfg = Dummies.Streak
	-- Range d'une prise (Launch.CatchRange) : elle monte avec la jauge, et s'entraîner reste plus rapide
	local catch, power = deps.Launch.CatchRange, deps.Launch.Gauge.PowerMax
	local function worthOf(g: number, exceptional: boolean): number
		return TrainingMath.catchSeconds(g, exceptional, power, catch)
	end
	check(worthOf(0, false) == catch.Low and worthOf(power, false) == catch.High, "prise : bornes de la jauge")
	check(worthOf(5, false) < worthOf(15, false), "prise : mieux avec une meilleure jauge")
	check(worthOf(power + 2, true) == catch.Exceptional and catch.Exceptional > catch.High, "prise : EXCEPTIONNEL")
	check(catch.Exceptional < 25, "prise : moins que l'entraînement pendant le même temps")
	for _, dummy in Dummies.List do
		local gain = TrainingMath.worth(catch.Low, dummy.Gain, Dummies.StrikeInterval, 1)
		check(gain >= 1 and gain == math.floor(gain), `prise : Range entière avec {dummy.Id}`)
	end

	check(TrainingMath.streak(0, streakCfg) == 1, "série ×1 au départ")
	check(TrainingMath.streak(59.9, streakCfg) == 1, "série ×1 avant 1 min")
	check(TrainingMath.streak(60, streakCfg) == 1.05, "série ×1,05 à 1 min")
	check(TrainingMath.streak(10 * 60, streakCfg) == 1.5, "série ×1,5 à 10 min")
	check(TrainingMath.streak(20 * 60 - 1, streakCfg) == 1.95, "série ×1,95 juste avant 20 min")
	check(TrainingMath.streak(20 * 60, streakCfg) == 2, "série ×2 à 20 min")
	check(TrainingMath.streak(1e6, streakCfg) == streakCfg.Max, "série plafonnée")

	-- 5. Gain d'un coup : mannequin × série × bulle ; la bulle double exactement
	check(TrainingMath.gain(1, 1, 1) == 1, "paille, ×1 : +1")
	check(TrainingMath.gain(3, 1.3, 1) == 3.9, "bois, ×1,3 : +3,9")
	for _, dummy in Dummies.List do
		local plain = TrainingMath.gain(dummy.Gain, 1.7, 1)
		local boosted = TrainingMath.gain(dummy.Gain, 1.7, Dummies.Bubble.Mult)
		check(near(boosted, plain * 2), `bulle x2 sur {dummy.Id}`)
		local tripled = TrainingMath.gain(dummy.Gain, 1.7, Dummies.Bubble.Triple.Mult)
		check(math.abs(tripled - dummy.Gain * 1.7 * 3) <= 0.0501, `bulle x3 sur {dummy.Id}`)
	end
	-- Ordre de grandeur du doc 05 §7 : bois, 1 min ≈ 133 coups ≈ 266 de Range
	local total, strikes = 0, 0
	local t = Dummies.StrikeInterval
	while t <= 60 do
		total += TrainingMath.gain(Dummies.ById.WoodenDummy.Gain, TrainingMath.streak(t, streakCfg), 1)
		strikes += 1
		t += Dummies.StrikeInterval
	end
	check(strikes == 133, `133 coups par minute ({strikes})`)
	check(total > 260 and total < 275, `≈ 266 de Range par minute au mannequin de bois ({total})`)
	log(string.format("EconomyTest : mannequin de bois, 1 min = %d coups, +%.0f de Range", strikes, total))

	-- 6. Coups en boucle et bulle
	check(TrainingMath.strikeIndex(1, 3) == 1 and TrainingMath.strikeIndex(3, 3) == 3, "coups 1 à 3")
	check(TrainingMath.strikeIndex(4, 3) == 1, "le 4e coup reprend le 1er")
	local bubble = Dummies.Bubble
	check(bubble.FirstDelay > 0 and bubble.Interval > bubble.Lifetime + bubble.Grace, "bulle : jamais deux à la fois")
	check(
		bubble.Interval > bubble.Lifetime + bubble.Grace + bubble.Strikes.Max * Dummies.StrikeInterval,
		"bulle : les coups d'un bonus sont finis avant la bulle suivante"
	)
	local order: { string } = {}
	for serial = 1, 8 do
		table.insert(order, tostring((TrainingMath.bubble(serial, bubble))))
	end
	check(table.concat(order, " ") == "2 2 2 3 2 2 2 3", "bulle : une x3 après trois x2")
	local _, shortLife = TrainingMath.bubble(4, bubble)
	check(shortLife > 0 and shortLife < bubble.Lifetime, "bulle x3 : reste moins longtemps que la x2")
	check(bubble.Area.MinX < bubble.Area.MaxX and bubble.Area.MinY < bubble.Area.MaxY, "bulle : zone d'écran valide")

	-- 7. Prochain biome
	local last = Zones.lastPlayableIndex()
	check(last == #Zones.List, "tous les biomes sont ouverts")
	check(TrainingMath.nextZone(0, Zones.List, last).Id == "Savanna", "Range 0 : prochain = Savane")
	check(TrainingMath.nextZone(49, Zones.List, last).Id == "Savanna", "Range 49 : prochain = Savane")
	check(TrainingMath.nextZone(50, Zones.List, last).Id == "Jungle", "Range 50 : prochain = Jungle")
	check(TrainingMath.nextZone(400, Zones.List, last).Id == "Desert", "Range 400 : prochain = Désert")
	check(TrainingMath.nextZone(1e30, Zones.List, last) == nil, "tout au bout : plus de biome suivant")

	-- D'un biome au suivant, et jamais fini
	for index, zone in Zones.List do
		local done, needed, nextZone = TrainingMath.zoneProgress(zone.RangeRequired, Zones.List)
		check(done == 0 and needed > 0, `chemin à zéro en arrivant : {zone.Id}`)
		check(nextZone == Zones.List[index + 1], `biome suivant de {zone.Id}`)
	end
	local done, needed = TrainingMath.zoneProgress(200, Zones.List)
	check(done == 150 and needed == 350, "Range 200 : 150 / 350 vers la Jungle")
	-- Barre de l'entraînement : déjà remplie de tout ce qu'il a fait, jamais à zéro après le premier biome, ni pleine
	for index, zone in Zones.List do
		local bar, goal, nextZone = TrainingMath.barProgress(zone.RangeRequired, Zones.List)
		check(bar == zone.RangeRequired and goal > bar, `barre gardée en arrivant : {zone.Id}`)
		check(index == 1 or bar / goal > 0.02, `barre visible en arrivant : {zone.Id} ({bar / goal})`)
		check(nextZone == Zones.List[index + 1], `barre : biome suivant de {zone.Id}`)
	end
	local top = Zones.List[#Zones.List].RangeRequired
	for _, range in { top * 1.5, top * 7, top * 1e6 } do
		local past, step = TrainingMath.zoneProgress(range, Zones.List)
		check(past >= 0 and past < step, "après le dernier biome, le chemin continue")
		local bar, goal = TrainingMath.barProgress(range, Zones.List)
		check(bar == range and goal > range, "après le dernier biome, la barre continue")
	end

	for index, zone in Zones.List do
		check(zone.Index == index, `{zone.Id} : position {index}`)
		if index > 1 then
			check(
				zone.RangeRequired > Zones.List[index - 1].RangeRequired,
				`{zone.Id} : seuil plus haut que le biome précédent`
			)
		end
	end

	-- 8. Config des mannequins : niveaux qui se suivent, prix et gains croissants (les modèles sont
	-- dans la place : ReplicatedStorage/Assets/Dummies)
	for index, dummy in Dummies.List do
		check(dummy.Level == index, `{dummy.Id} : niveau {index}`)
		if index > 1 then
			local previous = Dummies.List[index - 1]
			check(dummy.Price > previous.Price and dummy.Gain > previous.Gain, `{dummy.Id} : plus cher et plus fort`)
		end
	end
	for _, dummy in Dummies.List do
		check(Dummies.Plinths[dummy.Id] ~= nil, `{dummy.Id} : socle`)
		local height = Dummies.heightOf(dummy)
		check(height >= Dummies.Height and height <= 9, `{dummy.Id} : hauteur raisonnable ({height})`)
		check((Dummies.Auras[dummy.Id] ~= nil) == (dummy.Level >= 17), `{dummy.Id} : aura dès le niveau 17`)
		check((Dummies.Spinners[dummy.Id] ~= nil) == (dummy.Level >= 21), `{dummy.Id} : pièces animées dès le 21`)
	end
	-- Rythme (doc 05 §12) : deux mannequins par biome. À la série ×1, bulles cliquées (×1,18), le premier fait 30 % du
	-- chemin et le second le reste : le temps d'entraînement monte de biome en biome, sans trou ni mur
	-- (un peu plus vite jusqu'au Récif : il part de très bas)
	local previousMinutes = 0
	for index = 1, #Zones.List - 1 do
		local zone = Zones.List[index]
		local need = Zones.List[index + 1].RangeRequired - zone.RangeRequired
		local first, second = Dummies.ByLevel[2 * index - 1], Dummies.ByLevel[2 * index]
		local minutes = (0.3 * need / first.Gain + 0.7 * need / second.Gain) * Dummies.StrikeInterval / 1.18 / 60
		check(
			minutes > previousMinutes * 0.95
				and minutes < math.max(previousMinutes * (if index <= 7 then 2.25 else 1.95), 4),
			`{zone.Id} : {string.format("%.1f", minutes)} min d'entraînement`
		)
		previousMinutes = minutes
		-- Les prix suivent le revenu du biome : à partir de la Savane, ils ne deviennent jamais gratuits. Savane et Jungle
		-- vont bien plus vite (23 puis 27 déc. : les trois premiers biomes s'enchaînent)
		if index > 1 then
			local early = if index == 2 then 16 elseif index == 3 then 8.5 else 1
			check(first.Price / zone.BaseIncome > 800 / early, `{first.Id} : prix à la hauteur du revenu`)
			check(second.Price / zone.BaseIncome > 5 * 60 * 20 / early, `{second.Id} : prix à la hauteur du revenu`)
		end
	end
	check(previousMinutes > 100 and previousMinutes < 180, "le dernier biome se mérite")
	for index = 10, #deps.Blades.List do
		local blade = deps.Blades.List[index]
		local zone = Zones.List[math.min(index - 6, #Zones.List)]
		check(blade.Price / zone.BaseIncome > 6_000, `{blade.Id} : prix à la hauteur du revenu ({zone.Id})`)
	end
	local ring = Dummies.Ring
	check(ring.Radius + ring.EnterTolerance < Dummies.StopDistance, "on peut démarrer sans être arrêté aussitôt")
	check(Dummies.RestDistance < Dummies.StandDistance, "le mannequin recule quand la séance commence")
	check(Dummies.RestDistance - Dummies.Plinth.Size / 2 >= 1, "au repos, le socle laisse la place au joueur")
	check(Dummies.RestDistance < ring.Radius, "au repos, le mannequin attend au bord du cercle")
	check(ring.DashShare > 0 and ring.DashShare < 1, "cercle en pointillés")
	check(ring.RetrySeconds >= ring.CheckSeconds and ring.MaxRetries >= 2, "le client redemande s'il est refusé")

	-- Rail et glissade
	local rail, slide = Dummies.Rail, Dummies.Slide
	local spot = deps.World.Hub.DummySpot
	local railEnd = Dummies.StandDistance + Dummies.Plinth.Size / 2 + rail.Margin
	check(spot.Front + railEnd <= spot.Clear, `rail dans la pelouse gardée libre ({spot.Front + railEnd} studs)`)
	check(rail.Width < Dummies.Plinth.Size / 2, "rail fin, caché sous le milieu du socle")
	check(rail.SlotWidth < rail.Width / 2, "fente étroite au milieu de la bande")
	check(rail.Height > 0 and rail.Height < 0.1, "rail à fleur du sol")
	local travel = Dummies.StandDistance - Dummies.RestDistance
	check(travel >= 3 and travel <= 6, `le mannequin recule juste assez ({travel} studs)`)
	check(TrainingMath.slideKick(travel, slide) > slide.ArriveSpeed, "poussée plus forte que l'arrivée")
	check(near(TrainingMath.slideKick(0, slide), slide.ArriveSpeed), "sans distance, juste la vitesse d'arrivée")
	local seconds = TrainingMath.slideSeconds(travel, slide)
	check(seconds > 0.4 and seconds < 1.5, `glissade vive ({string.format("%.2f", seconds)} s)`)
	check(Dummies.FirstStrikeSeconds >= seconds, "premier coup compté une fois le mannequin en place")
	check(
		near(Dummies.FirstStrikeSeconds, 1.36),
		"premier coup au même moment qu'avec le long rail : gains inchangés"
	)
	-- Le rebond dans la butée (au plus v/ω) ne traverse pas le bout du rail
	check(slide.ArriveSpeed / slide.StopFrequency < rail.Margin, "le rebond reste sur le rail")
	check(slide.StopDamping > 0 and slide.StopDamping < 1, "la butée rebondit un peu puis s'arrête")
	check(slide.LeanDamping > 0 and slide.LeanDamping < 1, "le corps oscille puis se redresse")
	check(slide.MaxLeanDegrees > 0 and slide.MaxLeanDegrees < 45, "bascule du corps raisonnable")
	check(Dummies.Show.ImpactDelay < Dummies.StrikeInterval, "impact avant le coup suivant")

	-- Chorégraphies d'entraînement
	local Choreo, ChoreoClips, ChoreoMath = deps.Choreo, deps.ChoreoClips, deps.ChoreoMath
	local categories =
		{ Knife = true, Machete = true, Axe = true, Katana = true, Greatsword = true, Scythe = true, Dual = true }
	for _, blade in deps.Blades.List do
		check(categories[blade.Category] == true, `catégorie connue pour {blade.Id}`)
	end
	-- Port de la lame hors des séquences
	local carry = Choreo.Carry
	for category, set in carry.Sets do
		check(categories[category] == true, `port {category} : catégorie connue`)
		check(string.find(set.Idle, "^rbxassetid://%d+$") ~= nil, `port {category} : repos publié`)
		check(string.find(set.Run, "^rbxassetid://%d+$") ~= nil, `port {category} : course publiée`)
		check(set.RunSpeed > 0, `port {category} : vitesse de course`)
		check(set.AirAt >= 0 and set.AirAt < 1, `port {category} : pose en l'air dans le cycle`)
		local short = set.Short
		if short then
			check(
				short.Length > 0 and short.PerStud >= 0 and short.PerStud < 20,
				`port {category} : pointe selon la taille`
			)
		end
		local big = set.Big
		if big then
			check(big.MinReach > 0, `port {category} : seuil des grandes lames`)
			check(string.find(big.Idle, "^rbxassetid://%d+$") ~= nil, `port {category} : repos des grandes publié`)
			check(string.find(big.Run, "^rbxassetid://%d+$") ~= nil, `port {category} : course des grandes publiée`)
			check(big.RunSpeed > 0 and big.AirAt >= 0 and big.AirAt < 1, `port {category} : course des grandes`)
		end
	end
	check(carry.MinSpeed > 0 and carry.Fade >= 0, "port : seuil de course et fondu")
	check(carry.SpeedScale[1] > 0 and carry.SpeedScale[1] < 1 and carry.SpeedScale[2] > 1, "port : bornes de vitesse")

	for setName, set in Choreo.Sets do
		check(categories[setName] == true, `set {setName} : catégorie connue`)
		local names = { set.Entry, set.Guard }
		for _, phrase in set.Phrases do
			table.insert(names, phrase.Clip)
		end
		for _, name in names do
			local clip = ChoreoClips[name]
			check(clip ~= nil, `set {setName} : clip {name} exporté`)
			if clip then
				local ordered = true
				for i = 2, #clip.Events do
					ordered = ordered and clip.Events[i].Time >= clip.Events[i - 1].Time
				end
				check(ordered, `{name} : repères dans l'ordre`)
				for _, event in clip.Events do
					check(event.Time >= 0 and event.Time <= clip.Length, `{name} : repère {event.Name} dans le clip`)
				end
			end
		end
		check(ChoreoClips[set.Guard] and ChoreoClips[set.Guard].Loop, `set {setName} : la garde boucle`)
		-- Chaque phrase frappe, et les phrases de départ suffisent à varier
		for _, phrase in set.Phrases do
			local clip = ChoreoClips[phrase.Clip]
			local hits, previous, worst = 0, 0, 0
			local heavy = false
			for _, event in clip.Events do
				if ChoreoMath.isHit(event.Name) then
					hits += 1
					worst = math.max(worst, event.Time - previous)
					previous = event.Time
					heavy = event.Name == "Heavy"
				end
			end
			check(hits >= 5, `{phrase.Clip} : au moins cinq impacts ({hits})`)
			check(heavy, `{phrase.Clip} : finit par un grand coup`)
			-- Aucune pause : ni entre deux coups, ni d'une phrase à la suivante
			check(worst <= 0.5, `{phrase.Clip} : pas de temps mort ({string.format("%.2f", worst)} s)`)
			local tail = clip.Length - Choreo.ChainEarly - previous
			check(
				tail >= 0 and tail <= 0.15,
				`{phrase.Clip} : enchaîne tout de suite ({string.format("%.2f", tail)} s)`
			)
		end
		check(#ChoreoMath.available(set.Phrases, 1) >= 2, `set {setName} : au moins 2 phrases à x1`)
		-- L'arme que l'animation suppose existe (le couteau garde la lame provisoire)
		local weapon = deps.TrainingWeapons[setName]
		check(setName == "Knife" or weapon ~= nil, `set {setName} : arme provisoire`)
		if weapon then
			check(#weapon.Blocks > 0 and weapon.Trail[2] > weapon.Trail[1], `arme {setName} : blocs et traînée`)
			check(weapon.Spot[2] > weapon.Spot[1], `arme {setName} : segment qui touche`)
		end
		-- Rangée pendant une phrase : elle est dégainée avant la fin
		for _, phrase in set.Phrases do
			for _, event in ChoreoClips[phrase.Clip].Events do
				if event.Name == "Sheathe" then
					check(
						ChoreoMath.timeUntil(ChoreoClips[phrase.Clip].Events, event.Time, "Draw") ~= nil,
						`{phrase.Clip} : dégainée après le rengainage`
					)
				end
			end
		end
	end
	-- Lancer et lancer en l'air : la lame revient toujours dans la main
	for name, clip in ChoreoClips do
		-- Sans id publié, l'animation ne se verrait que dans Studio
		check(Choreo.AnimationIds[name] ~= nil, `{name} : animation publiée`)
		for _, event in clip.Events do
			if event.Name == "Throw" then
				check(
					ChoreoMath.timeUntil(clip.Events, event.Time, "Stick") ~= nil,
					`{name} : la lame lancée se plante`
				)
			end
			local flies = event.Name == "Throw" or event.Name == "Toss" or event.Name == "Orbit"
			if flies then
				check(ChoreoMath.timeUntil(clip.Events, event.Time, "Catch") ~= nil, `{name} : la lame revient`)
			end
			if event.Name == "Slide" then
				check(ChoreoMath.timeUntil(clip.Events, event.Time, "SlideEnd") ~= nil, `{name} : la glissade finit`)
			end
		end
	end
	local phrases = {
		{ Clip = "A", From = 1 },
		{ Clip = "B", From = 1 },
		{ Clip = "A2", From = 1.5, Replaces = "A" },
		{ Clip = "C", From = 2 },
	}
	local function same(list: { string }, expected: { string }): boolean
		if #list ~= #expected then
			return false
		end
		for i, v in expected do
			if list[i] ~= v then
				return false
			end
		end
		return true
	end
	check(same(ChoreoMath.available(phrases, 1), { "A", "B" }), "x1 : phrases de départ")
	check(same(ChoreoMath.available(phrases, 1.5), { "B", "A2" }), "x1,5 : la longue remplace la courte")
	check(same(ChoreoMath.available(phrases, 2.4), { "B", "A2", "C" }), "x2 : la phrase du palier s'ajoute")
	local noRepeat = true
	for u = 0, 1, 0.05 do
		noRepeat = noRepeat and ChoreoMath.pick({ "A", "B", "C" }, "B", u) ~= "B"
	end
	check(noRepeat, "jamais deux fois la même phrase d'affilée")
	check(ChoreoMath.pick({ "A" }, "A", 0.5) == "A", "une seule phrase : elle se répète")
	check(ChoreoMath.pick({}, nil, 0.5) == nil, "aucune phrase : rien")
	check(ChoreoMath.pick({ "A", "B" }, nil, 1) == "B", "tirage à 1 dans la liste")
	local tiers = Choreo.Power
	for index = 2, #tiers do
		check(tiers[index].From > tiers[index - 1].From, `puissance : palier {index} après le précédent`)
		check(tiers[index].Impact > tiers[index - 1].Impact, `puissance : palier {index} plus fort`)
	end
	check(ChoreoMath.tier(tiers, Dummies.Streak.Start) == 1, "puissance : on part du premier palier")
	check(ChoreoMath.tier(tiers, tiers[2].From) == 2, "puissance : palier atteint pile")
	check(ChoreoMath.tier(tiers, Dummies.Streak.Max) == #tiers, "puissance : le dernier palier s'atteint")
	local events = { { Name = "Hit", Time = 0.5 }, { Name = "Hit", Time = 0.7 }, { Name = "Catch", Time = 0.9 } }
	check(#ChoreoMath.crossed(events, -1, 0.5) == 1, "repère pile sur l'image : lu")
	check(#ChoreoMath.crossed(events, 0.5, 0.69) == 0, "repère déjà lu : pas relu")
	check(#ChoreoMath.crossed(events, 0.5, 2) == 2, "fin du clip : les repères restants")
	check(near(ChoreoMath.timeUntil(events, 0.5, "Catch") :: number, 0.4), "temps jusqu'au rattrapé")
	check(ChoreoMath.timeUntil(events, 0.95, "Catch") == nil, "pas de rattrapé après")
	check(
		Choreo.ChainEarly > 0
			and Choreo.ChainEarly < Choreo.FadeSeconds * 3
			and Choreo.HitStop.Hit < Choreo.HitStop.Heavy
			and Choreo.HitStop.Heavy <= 0.1,
		"phrases enchaînées en fondu, arrêt sur image trop court pour faire une pause"
	)
	for _, mult in { Dummies.Bubble.Mult, Dummies.Bubble.Triple.Mult } do
		check(
			Choreo.BoostLooks[mult] ~= nil and Dummies.Show.BoostTextScale[mult] > 1,
			`bulle x{mult} : couleurs et taille du texte`
		)
	end
	local boostHits = Dummies.Bubble.Strikes
	check(
		boostHits.Min >= 1 and boostHits.Max >= boostHits.Min and Dummies.Bubble.Mult > 1 and Choreo.BoostSpeed > 1,
		"bulle x2 : quelques coups doublés, joueur plus rapide"
	)

	log(`EconomyTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return EconomyTest
