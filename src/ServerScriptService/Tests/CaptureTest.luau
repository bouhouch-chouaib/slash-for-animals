--!strict
-- Test de la capture (étape 6) : dés du joueur, chance, tirage mutation/taille, cote, marches de
-- la cote, paliers d'attaque, Lucky Slash, et durées de la cinématique. Module pur, dépendances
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

	local tiers = Launch.AttackTiers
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

	-- 2. Tirage complet : fréquences, cote, marches, palier
	for _, luck in { 1, 8, 150 } do
		local mutationProbs = RollMath.adjust(Rolls.Mutations, luck, Rolls.LuckExponent)
		local sizeProbs = RollMath.adjust(Rolls.Sizes, luck, Rolls.LuckExponent)
		local none, normal = 0, 0
		local coherent, climbing, tierOk = true, true, true
		for _ = 1, CaptureTest.Draws do
			local capture = RollMath.capture("Chick", speciesOneIn, luck, false, Rolls, tiers, rng)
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
			if capture.Tier ~= RollMath.attackTier(capture.OneIn, luck, tiers) then
				tierOk = false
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
		check(tierOk, `L={luck} : palier cohérent avec la cote`)
	end

	-- 3. Seuils des paliers (doc 02 §8)
	local function tier(oneIn: number, luck: number): number
		return RollMath.attackTier(oneIn, luck, tiers)
	end
	check(tier(99.9, 1) == 1 and tier(100, 1) == 2, "palier 2 à partir de 1 sur 100")
	check(tier(999, 1) == 2 and tier(1_000, 1) == 3, "palier 3 à partir de 1 sur 1 000")
	check(tier(9_999, 1) == 3 and tier(10_000, 1) == 4, "palier 4 à partir de 1 sur 10 000")
	check(tier(5, 49) == 1 and tier(5, 50) == 2, "palier 2 à partir de L = 50")
	check(tier(5, 499) == 2 and tier(5, 500) == 3, "palier 3 à partir de L = 500")
	check(tier(5, 1e12) == 3, "le palier 4 ne vient jamais de la chance seule")

	-- 4. Lucky Slash : au moins Or et au moins HUGE, avec ses répartitions
	local lucky = Rolls.LuckySlash
	local seenMutation, seenSize = {} :: { [string]: number }, {} :: { [string]: number }
	for _ = 1, CaptureTest.LuckyDraws do
		local capture = RollMath.capture("Chick", speciesOneIn, 1, true, Rolls, tiers, rng)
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
	local luckyCapture = RollMath.capture("Chick", speciesOneIn, 1, true, Rolls, tiers, rng)
	check(luckyCapture.OneIn >= worst - 1e-6, "Lucky Slash : cote des tables normales")
	check(luckyCapture.Tier >= 2, "Lucky Slash : au moins un combo")

	-- 5. Cinématique : un palier par palier d'attaque, de plus en plus long
	local show = Cinematic.Tiers
	check(#show == #tiers + 1, "une chorégraphie par palier")
	for i = 2, #show do
		check(show[i].Seconds > show[i - 1].Seconds, `palier {i} plus long que le palier {i - 1}`)
	end
	check(
		Cinematic.duration(4, false) - Cinematic.duration(1, false) >= 3,
		"palier 4 nettement plus long que le palier 1"
	)
	for i, t in show do
		local previous = 0
		for _, hit in t.Hits do
			local half = (hit.Seconds or Cinematic.Attack.DashSeconds) / 2
			check(hit.At - half >= previous, `palier {i} : les coups ne se chevauchent pas ({hit.At})`)
			previous = hit.At + half + (hit.Hold or 0)
		end
		check(previous <= t.Seconds, `palier {i} : dernier coup avant la fin du palier`)
		check((t.NameAt ~= nil) == (i >= 3), `palier {i} : nom de technique aux paliers 3 et 4 seulement`)
	end

	-- 6. Rouleaux : tous arrêtés avant le total, et le total avant le geste de lancer
	local reels = Cinematic.Reels
	local most = 0
	for _, blade in deps.Blades.List do
		most = math.max(most, #blade.Dice)
	end
	-- +1 : le jeton « x2 » d'un lancer EXCEPTIONNEL arrive en dernier
	for count = 1, most + 1 do
		local stagger = Cinematic.reelStagger(count)
		check(
			stagger > 0 and reels.StartAt + (count - 1) * stagger + reels.RollSeconds <= reels.TotalAt + 1e-6,
			`{count} rouleaux arrêtés avant le total`
		)
	end
	check(Cinematic.reelStagger(2) == reels.Stagger, "peu de rouleaux : un arrêt toutes les 0,15 s")
	check(reels.TotalAt < reels.DockAt and reels.DockAt < reels.EndAt, "total, puis il remonte, puis l'attaque")
	for diceType in Rolls.DiceFaces do
		check(reels.Colors[diceType] ~= nil, `couleur du rouleau {diceType}`)
	end
	local throw = Launch.Throw
	check(
		throw.WindupSeconds - throw.ThrowSeconds >= reels.TotalAt - 1e-6,
		"Lancer : le total s'affiche avant le geste"
	)
	check(throw.WindupSeconds >= reels.EndAt, "Lancer : la lame part après le tirage")

	-- 7. Sniper : le serveur attend la plus longue cinématique avant de ramener le joueur seul
	local longest = Cinematic.duration(#show, true)
		+ Launch.SniperShow.LockSeconds
		+ Cinematic.Attack.Camera.TweenSeconds
		+ Launch.SniperShow.FadeSeconds
	check(
		Launch.Sniper.ReturnTimeout >= longest + 5,
		string.format(
			"retour forcé (%d s) après la plus longue cinématique (%.1f s)",
			Launch.Sniper.ReturnTimeout,
			longest
		)
	)

	log(
		string.format(
			"CaptureTest : cinématique de %.1f s (palier 1) à %.1f s (palier 4) après les dés",
			Cinematic.duration(1, false),
			Cinematic.duration(4, false)
		)
	)
	log(`CaptureTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return CaptureTest
