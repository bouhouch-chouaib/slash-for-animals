--!strict
-- Test de la capture (étapes 6 et 7) : dés du joueur, chance, tirage mutation/taille, cote, marches
-- de la cote, paliers d'attaque, Lucky Slash, durées de la cinématique et rythme de la suite
-- commune (mutation, œuf, crans de taille, révélation). Module pur, dépendances
-- injectées (Studio : RunTests.server ; ligne de commande : tests/run-tests.luau).

local CaptureTest = {}

CaptureTest.Draws = 30_000
CaptureTest.LuckyDraws = 20_000
CaptureTest.Tolerance = 0.01 -- ±1 point entre fréquence et probabilité

export type Deps = {
	RollMath: any,
	Rolls: any,
	Launch: any,
	Blades: any,
	DashTiers: any,
	LancerTiers: any,
	SniperFocus: any,
	Cinematic: any,
	rng: () -> number,
	log: (string) -> (),
}

function CaptureTest.run(deps: Deps): { passed: number, failed: number }
	local RollMath, Rolls, Launch, Cinematic = deps.RollMath, deps.Rolls, deps.Launch, deps.Cinematic
	local log, rng = deps.log, deps.rng
	local passed, failed = 0, 0

	local function check(ok: boolean, label: string)
		if ok then
			passed += 1
		else
			failed += 1
			log(`  ÉCHEC : {label}`)
		end
	end

	local speciesOneIn = 2.5

	-- 1. Dés du joueur : ceux de la lame + les dés bonus, dans l'ordre d'affichage
	local list = RollMath.diceList({ "Gold", "Normal" }, { Gold = 1, Glitch = 2, Void = 0 }, Rolls.DiceOrder)
	check(table.concat(list, ",") == "Normal,Gold,Gold,Glitch,Glitch", "dés de la lame + dés bonus, rangés")
	for _, blade in deps.Blades.List do
		local dice = RollMath.diceList(blade.Dice, nil, Rolls.DiceOrder)
		check(#dice == #blade.Dice and #dice >= 1, `lame {blade.Id} : {#dice} dé(s)`)
		for _, diceType in dice do
			check(Rolls.DiceFaces[diceType] ~= nil, `lame {blade.Id} : dé {diceType} connu`)
		end
	end
	check(RollMath.luck(12, false, Launch.Exceptional.LuckMult) == 12, "chance sans EXCEPTIONNEL")
	check(
		RollMath.luck(12, true, Launch.Exceptional.LuckMult) == 12 * Launch.Exceptional.LuckMult,
		"chance EXCEPTIONNELLE"
	)

	-- 2. Tirage complet : fréquences, cote, marches
	for _, luck in { 1, 8, 150 } do
		local mutationProbs = RollMath.adjust(Rolls.Mutations, luck, Rolls.LuckExponent)
		local sizeProbs = RollMath.adjust(Rolls.Sizes, luck, Rolls.LuckExponent)
		local none, normal = 0, 0
		local coherent, climbing = true, true
		for _ = 1, CaptureTest.Draws do
			local capture = RollMath.capture("Chick", speciesOneIn, luck, false, Rolls, rng)
			if capture.Mutation == Rolls.Mutations[1].Id then
				none += 1
			end
			if capture.Size == Rolls.Sizes[1].Id then
				normal += 1
			end
			local m, s = 0, 0
			for i, mutation in Rolls.Mutations do
				if mutation.Id == capture.Mutation then
					m = i
				end
			end
			for i, size in Rolls.Sizes do
				if size.Id == capture.Size then
					s = i
				end
			end
			local expected = speciesOneIn / (mutationProbs[m] * sizeProbs[s])
			if math.abs(capture.OneIn - expected) > expected * 1e-9 then
				coherent = false
			end
			-- Marches : espèce d'abord, cote qui ne redescend jamais, dernière marche = cote finale
			local steps = capture.Steps
			if steps[1].Kind ~= "Species" or steps[1].OneIn ~= speciesOneIn then
				climbing = false
			end
			for i = 2, #steps do
				if steps[i].OneIn < steps[i - 1].OneIn then
					climbing = false
				end
			end
			if steps[#steps].OneIn ~= capture.OneIn or steps[#steps].Id ~= capture.Size then
				climbing = false
			end
			-- Une marche de mutation seulement s'il y en a une ; un cran par taille gagnée
			local mutationSteps, sizeSteps = 0, 0
			for _, step in steps do
				if step.Kind == "Mutation" then
					mutationSteps += 1
				elseif step.Kind == "Size" then
					sizeSteps += 1
				end
			end
			if mutationSteps ~= (if m > 1 then 1 else 0) or sizeSteps ~= math.max(s - 1, 1) then
				climbing = false
			end
		end
		check(
			math.abs(none / CaptureTest.Draws - mutationProbs[1]) <= CaptureTest.Tolerance,
			`L={luck} : fréquence « aucune mutation »`
		)
		check(
			math.abs(normal / CaptureTest.Draws - sizeProbs[1]) <= CaptureTest.Tolerance,
			`L={luck} : fréquence « taille Normal »`
		)
		check(coherent, `L={luck} : cote = 1 / (pEspèce × pMutation × pTaille)`)
		check(climbing, `L={luck} : marches de la cote`)
	end

	-- 3. Lucky Slash : au moins Or et au moins HUGE, avec ses répartitions
	local lucky = Rolls.LuckySlash
	local seenMutation, seenSize = {} :: { [string]: number }, {} :: { [string]: number }
	for _ = 1, CaptureTest.LuckyDraws do
		local capture = RollMath.capture("Chick", speciesOneIn, 1, true, Rolls, rng)
		seenMutation[capture.Mutation] = (seenMutation[capture.Mutation] or 0) + 1
		seenSize[capture.Size] = (seenSize[capture.Size] or 0) + 1
	end
	local function matches(seen: { [string]: number }, outcomes: { { Id: string, P: number } }, name: string)
		local total = 0
		for _, outcome in outcomes do
			local frequency = (seen[outcome.Id] or 0) / CaptureTest.LuckyDraws
			total += seen[outcome.Id] or 0
			check(
				math.abs(frequency - outcome.P) <= CaptureTest.Tolerance * 1.5,
				`Lucky Slash {name} {outcome.Id} : {string.format("%.1f", frequency * 100)} %`
			)
		end
		check(total == CaptureTest.LuckyDraws, `Lucky Slash {name} : rien en dehors de sa table`)
	end
	matches(seenMutation, lucky.Mutations, "mutation")
	matches(seenSize, lucky.Sizes, "taille")
	-- La cote d'une prise Lucky Slash reste celle des tables normales
	local worst = speciesOneIn / (Rolls.MutationById.Gold.P * Rolls.SizeById.Huge.P)
	local luckyCapture = RollMath.capture("Chick", speciesOneIn, 1, true, Rolls, rng)
	check(luckyCapture.OneIn >= worst - 1e-6, "Lucky Slash : cote des tables normales")

	-- 4. Cinématique : un palier par palier d'attaque, de plus en plus long
	local show = Cinematic.Tiers
	check(#show == Launch.ShowTiers.Count, "une chorégraphie par palier")
	for i = 2, #show do
		check(show[i].Seconds > show[i - 1].Seconds, `palier {i} plus long que le palier {i - 1}`)
	end
	check(Cinematic.duration(4, 0) - Cinematic.duration(1, 0) >= 3, "palier 4 nettement plus long que le palier 1")
	for i, t in show do
		local previous = 0
		for _, hit in t.Hits do
			local half = (hit.Seconds or Cinematic.Attack.DashSeconds) / 2
			check(hit.At - half >= previous, `palier {i} : les coups ne se chevauchent pas ({hit.At})`)
			previous = hit.At + half + (hit.Hold or 0)
		end
		check(previous <= t.Seconds, `palier {i} : dernier coup avant la fin du palier`)
	end

	-- 5. Rouleaux : chaque chiffre multiplie le total l'un après l'autre, puis le total a le temps d'être lu
	local reels = Cinematic.Reels
	local most = 0
	for _, blade in deps.Blades.List do
		most = math.max(most, #blade.Dice)
	end
	local throw = Launch.Throw
	for _, quick in { false, true } do
		local before = 0
		for count = 1, most do
			for _, exceptional in { false, true } do
				local label = `{count} rouleaux{if exceptional then " et x2" else ""}{if quick then ", Lancer" else ""}`
				local times = Cinematic.reels(count, exceptional, quick)
				check(#times.StopAt == count, `{label} : un arrêt par rouleau`)
				check(
					#times.HitAt == count + (if exceptional then 1 else 0),
					`{label} : une multiplication par chiffre`
				)
				check(
					times.DropAt < times.SpinAt and times.SpinAt < times.StopAt[1],
					`{label} : elle tombe puis tourne`
				)
				for index = 2, #times.HitAt do
					check(
						times.HitAt[index] - times.HitAt[index - 1] >= 0.2,
						`{label} : multiplication {index} assez loin de la précédente pour se lire`
					)
				end
				check(
					times.TotalAt > times.HitAt[#times.HitAt] + reels.Hit.Count,
					`{label} : total après la dernière`
				)
				check(times.LeaveAt - times.TotalAt >= 0.5, `{label} : le total se lit`)
				check(times.EndAt > times.LeaveAt, `{label} : puis il s'en va`)
				if not exceptional then
					check(times.EndAt >= before, `{label} : jamais plus court avec plus de dés`)
					before = times.EndAt
				end
			end
		end
	end
	for diceType in Rolls.DiceFaces do
		check(reels.Colors[diceType] ~= nil, `couleur du rouleau {diceType}`)
	end
	check(reels.Stages[1].At == 1, "le total a une couleur dès x1")

	-- 7. Suite commune (doc 07 §C2) : mort, fumée, œuf, un cran de taille par craquement, faux espoir, trois derniers
	-- craquements, silence, explosion, animal dans la nature avec sa mutation, fiche
	local egg, reveal = Cinematic.Egg, Cinematic.Reveal
	local maxSteps = #Rolls.Sizes - 1
	check(#egg.ShakeAngles >= maxSteps, "un angle de tremblement pour chaque cran possible")
	for i = 2, #egg.ShakeAngles do
		check(egg.ShakeAngles[i] > egg.ShakeAngles[i - 1], `craquement {i} plus fort que le précédent`)
	end
	check(egg.Delay < Cinematic.Smoke.Seconds, "l'œuf apparaît pendant la fumée")
	for _, mutated in { false, true } do
		for steps = 0, maxSteps do
			local o = Cinematic.outcome(mutated, steps)
			local label = `mutation {mutated}, {steps} cran(s)`
			check((o.MutationAt ~= nil) == mutated, `{label} : la mutation n'est montrée que s'il y en a une`)
			check(#o.CrackAt == steps, `{label} : un craquement par cran`)
			check(#o.TenseAt == steps + 1, `{label} : il gonfle avant chaque cran, et une fois pour rien`)
			local cracks = steps + #o.LastAt
			local dropped = 0
			for index = 1, cracks do
				local from, to = Cinematic.shards(index, steps)
				check(from == dropped + 1 and to >= from, `{label} : au moins un éclat au craquement {index}`)
				dropped = to
			end
			check(dropped == egg.Shards.Count, `{label} : toute la coquille tombe`)
			local levels = {}
			for index = 1, cracks do
				levels[index] = Cinematic.crackLevel(index, cracks)
				check(index == 1 or levels[index] >= levels[index - 1], `{label} : les fissures ne reculent pas`)
			end
			check(levels[#levels] == egg.CrackLevels, `{label} : la dernière fissure arrive au dernier craquement`)
			local order = { o.LandAt, o.PoofAt, o.EggAt }
			for index, at in o.TenseAt do
				table.insert(order, at)
				table.insert(order, o.CrackAt[index] or o.FalseAt)
			end
			for _, at in { o.LastAt[1], o.LastAt[2], o.LastAt[3], o.HushAt, o.ImpactAt, o.HatchAt, o.AnimalAt } do
				table.insert(order, at)
			end
			if o.MutationAt then
				table.insert(order, o.MutationAt)
			end
			table.insert(order, o.RevealAt)
			table.insert(order, o.ContinueAt)
			local sorted = true
			for i = 2, #order do
				sorted = sorted and order[i] > order[i - 1]
			end
			check(sorted, `{label} : les moments se suivent`)
			check(o.EggAt + egg.PopSeconds <= o.TenseAt[1], `{label} : l'œuf est posé avant de gonfler`)
			check(
				o.LastAt[2] - o.LastAt[1] > o.LastAt[3] - o.LastAt[2],
				`{label} : les derniers craquements s'accélèrent`
			)
			-- Jamais plus de MaxQuiet sans événement, de la première image à « CLIQUE POUR CONTINUER »
			for level = 1, #show do
				for _, dice in { 0, 1, most } do
					local events = Cinematic.events(level, dice, mutated, steps)
					local gap = 0
					for i = 2, #events do
						gap = math.max(gap, events[i] - events[i - 1])
					end
					check(
						gap <= Cinematic.MaxQuiet + 1e-6,
						string.format(
							"%s, palier %d, dés %s : %.2f s sans événement",
							label,
							level,
							tostring(dice),
							gap
						)
					)
					check(
						math.abs(events[#events] - Cinematic.duration(level, dice, mutated, steps)) < 1e-6,
						`{label}, palier {level} : le dernier événement est « CLIQUE POUR CONTINUER »`
					)
				end
			end
		end
	end
	for index, seconds in egg.StepSeconds do
		check(
			egg.ShakeSeconds <= seconds - egg.Tense.Seconds,
			`cran {index} : le tremblement finit avant qu'il regonfle`
		)
		check(egg.SizePop.Seconds <= seconds, `cran {index} : un « BIG! » s'efface avant le suivant`)
		check(egg.CountSeconds <= seconds, `cran {index} : la cote a fini de défiler avant le suivant`)
	end
	-- L'œuf à l'écran, de la fumée à l'explosion : environ 5 s pour une prise commune, 8 s pour une grosse
	local function onScreen(steps: number): number
		local o = Cinematic.outcome(false, steps)
		return o.HatchAt - o.EggAt
	end
	check(onScreen(0) >= 2.5 and onScreen(0) <= 5.5, string.format("œuf sans cran : %.1f s", onScreen(0)))
	check(onScreen(3) >= 6 and onScreen(3) <= 9, string.format("œuf à trois crans : %.1f s", onScreen(3)))
	check(reveal.ContinueAt < reveal.AutoSeconds, "« CLIQUE POUR CONTINUER » s'affiche avant la suite automatique")

	-- Toute première capture (Cinematic.First) : mêmes moments sans le faux espoir, dans l'ordre, et plus courte
	do
		local f, usual = Cinematic.outcome(true, 1, true), Cinematic.outcome(true, 1)
		check(f.FalseAt == nil and #f.TenseAt == 1, "première capture : pas de faux espoir")
		local order = { f.EggAt + egg.PopSeconds, f.TenseAt[1], f.CrackAt[1], f.LastAt[1], f.LastAt[2], f.LastAt[3] }
		for _, at in { f.HushAt, f.ImpactAt, f.HatchAt, f.AnimalAt, f.MutationAt :: number, f.RevealAt } do
			table.insert(order, at)
		end
		for i = 2, #order do
			check(order[i] >= order[i - 1] - 1e-6, `première capture : moment {i} après le précédent`)
		end
		check(usual.RevealAt - f.RevealAt >= 2, "première capture : au moins 2 s de moins jusqu'à la fiche")
		check(#Cinematic.First.Egg.LastGaps == #egg.LastGaps, "première capture : autant de derniers craquements")
		check(Cinematic.First.StaySeconds > reveal.ContinueAt, "première capture : la fiche a le temps de s'écrire")
	end

	-- Durées annoncées (doc 07 §C2, doc 08 étape 7), après l'arrêt de la jauge
	local sniper = Launch.Sniper
	local lancer = deps.LancerTiers.List
	local commonThrow = throw.WindupSeconds
		+ lancer[1].Stage.Windup
		+ throw.FlightMin
		+ Cinematic.duration(1, 0, false, 0)
	check(
		commonThrow >= 8.5 and commonThrow <= 11.5,
		string.format("Lancer, prise commune : environ 10 s après la jauge (%.1f s)", commonThrow)
	)
	-- Grosse prise en Sniper : palier 4, mutation, 4 crans de taille ; la visée n'a plus de limite (17 déc.) : on compte
	-- qu'il choisit en 3,5 s (la moitié des 7 s d'avant)
	local aimSeconds = 3.5
	local rareSniper = deps.DashTiers.List[#deps.DashTiers.List].Windup
		+ (sniper.FlightMin + sniper.FlightMax) / 2
		+ deps.SniperFocus.Enter.Seconds
		+ aimSeconds
		+ deps.SniperFocus.Lock.Seconds
		+ Cinematic.duration(4, 4, true, 4)
	check(
		rareSniper >= 22 and rareSniper <= 30,
		string.format("Sniper, grosse prise : moins de 30 s après la jauge (%.1f s)", rareSniper)
	)

	-- 8. Sniper : le serveur attend la plus longue cinématique avant de ramener le joueur seul (la visée, elle,
	-- n'est plus comptée : le délai ReturnTimeout ne court qu'après le choix)
	local apex = deps.Apex.timeline(false).Total - Cinematic.shatterAt(#show) -- la scène du palier 5
	local longest = Cinematic.duration(#show, most, true, maxSteps)
		+ apex
		+ (Cinematic.reels(most, true, false).EndAt - Cinematic.reels(most, false, false).EndAt)
		+ (reveal.AutoSeconds - reveal.ContinueAt)
		+ deps.SniperFocus.Lock.Seconds
		+ Launch.Return.FadeSeconds
	check(
		Launch.Sniper.ReturnTimeout >= longest + 3,
		string.format(
			"retour forcé (%d s) après la plus longue cinématique (%.1f s)",
			Launch.Sniper.ReturnTimeout,
			longest
		)
	)

	log(
		string.format(
			"CaptureTest : %.1f s (prise commune) à %.1f s (palier 4, mutation, %d crans) de l'impact à « CONTINUER » ; Lancer commun %.1f s et grosse prise Sniper %.1f s après la jauge",
			Cinematic.duration(1, 0, false, 0),
			Cinematic.duration(4, 0, true, maxSteps),
			maxSteps,
			commonThrow,
			rareSniper
		)
	)
	for _, rarity in
		{
			"Epic",
			"Legendary",
			"Mythic",
			"Exotic",
			"Ethereal",
			"Celestial",
			"Secret",
			"Divine",
			"Omega",
			"Cosmic",
			"Supreme",
			"Weather",
			"Mystery",
			"Exclusive",
		}
	do
		check(deps.SniperFocus.Prey.Pillar.From[rarity] == true, `{rarity} : colonne de lumière dans la visée`)
	end

	log(`CaptureTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return CaptureTest
