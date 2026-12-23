--!strict
-- Test des tirages et des calculs de l'étape 1 (doc 08). Module pur : les dépendances sont injectées,
-- pour tourner à l'identique dans Studio (RunTests.server) et en ligne de commande (tests/run-tests.luau, Lune).

local RollTest = {}

RollTest.Draws = 100_000
RollTest.Tolerance = 0.003 -- ±0,3 point entre la fréquence obtenue et la probabilité exacte
RollTest.Lucks = { 1, 8, 150 }

-- Valeurs annoncées dans le doc 05 §4 (arrondies), vérifiées à ±0,5 point / ±0,05
local DOC_VALUES = {
	[1] = { none = 0.75, normal = 0.42, income = 1.0 },
	[8] = { none = 0.64, normal = 0.30, income = 1.23 },
	[150] = { none = 0.46, normal = 0.17, income = 1.6 },
}

export type Deps = {
	RollMath: any,
	LaneMath: any,
	GaugeMath: any,
	NumberFormat: any,
	Rolls: any,
	Zones: any,
	Animals: any,
	Launch: any,
	ClipMath: any?,
	rng: () -> number,
	log: (string) -> (),
	stringTables: { [string]: { [string]: string } }?,
	languageOf: ((string?) -> string)?,
}

export type Result = { passed: number, failed: number }

local function pct(x: number): string
	return string.format("%6.2f %%", x * 100)
end

function RollTest.run(deps: Deps): Result
	local RollMath, Rolls = deps.RollMath, deps.Rolls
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

	-- 1. Fréquences obtenues vs probabilités exactes, pour la mutation et la taille
	local function drawTable(name: string, outcomes: { any }, luck: number): { number }
		local exact = RollMath.adjust(outcomes, luck, Rolls.LuckExponent)
		local counts = table.create(#outcomes, 0) :: { number }
		for _ = 1, RollTest.Draws do
			local i = RollMath.pick(exact, deps.rng)
			counts[i] += 1
		end
		log(`{name} · L = {luck} · {RollTest.Draws} tirages`)
		log("  Issue        attendu    obtenu     écart")
		for i, outcome in outcomes do
			local got = counts[i] / RollTest.Draws
			local diff = got - exact[i]
			local ok = math.abs(diff) <= RollTest.Tolerance
			log(
				string.format(
					"  %-10s %s  %s  %+6.2f %s",
					outcome.Id,
					pct(exact[i]),
					pct(got),
					diff * 100,
					if ok then "OK" else "HORS TOLÉRANCE"
				)
			)
			check(ok, `{name} L={luck} {outcome.Id}`)
		end
		return exact
	end

	local baseMut = RollMath.adjust(Rolls.Mutations, 1, Rolls.LuckExponent)
	local baseSize = RollMath.adjust(Rolls.Sizes, 1, Rolls.LuckExponent)
	local baseIncome = RollMath.expectedMult(Rolls.Mutations, baseMut) * RollMath.expectedMult(Rolls.Sizes, baseSize)

	for _, luck in RollTest.Lucks do
		local mut = drawTable("Mutation", Rolls.Mutations, luck)
		local size = drawTable("Taille", Rolls.Sizes, luck)
		local income = RollMath.expectedMult(Rolls.Mutations, mut)
			* RollMath.expectedMult(Rolls.Sizes, size)
			/ baseIncome
		local doc = DOC_VALUES[luck]
		log(
			string.format(
				"  Doc 05 : aucune mutation %s (doc %.1f %%) · Normal %s (doc %d %%) · revenu moyen ×%.2f (doc ×%.1f)",
				pct(mut[1]),
				doc.none * 100,
				pct(size[1]),
				doc.normal * 100,
				income,
				doc.income
			)
		)
		check(math.abs(mut[1] - doc.none) <= 0.005, `doc 05 aucune mutation L={luck}`)
		check(math.abs(size[1] - doc.normal) <= 0.005, `doc 05 taille Normal L={luck}`)
		check(math.abs(income - doc.income) <= 0.05, `doc 05 revenu moyen L={luck}`)
	end

	-- 2. Dés : faces dans les bornes, chance = produit
	for diceType, range in Rolls.DiceFaces do
		local seenMin, seenMax = math.huge, -math.huge
		for _ = 1, 10_000 do
			local faces = RollMath.rollDice({ diceType }, Rolls.DiceFaces, deps.rng)
			seenMin = math.min(seenMin, faces[1])
			seenMax = math.max(seenMax, faces[1])
		end
		check(seenMin == range.Min and seenMax == range.Max, `dé {diceType} : faces {seenMin}–{seenMax}`)
	end
	local faces, luck = RollMath.rollDice({ "Gold", "Gold", "Normal" }, Rolls.DiceFaces, deps.rng)
	check(luck == faces[1] * faces[2] * faces[3], "chance = produit des faces")

	-- 3. Cote d'une prise dorée : Poussin OR LARGE ≈ 1 sur 248
	local ids, probs = RollMath.speciesProbabilities(deps.Animals.ByZone.Meadow, Rolls.RankOneIn, 7)
	local pChick = probs[table.find(ids, "Chick") or 0]
	local oneIn = RollMath.oneIn(pChick, Rolls.Mutations[3].P, Rolls.Sizes[3].P)
	log(string.format("Poussin OR LARGE : 1 sur %.1f (attendu : 248)", oneIn))
	check(math.abs(oneIn - 248) < 1.5, "cote Poussin OR LARGE")

	-- 4. Revenus des animaux = revenu de base de la zone × multiplicateur du rang
	for _, animal in deps.Animals.List do
		local expected = deps.Zones.ById[animal.Zone].BaseIncome * Rolls.RankIncomeMult[animal.Rank + 1]
		check(
			math.abs(animal.Income - expected) < 1e-6 * expected,
			`revenu {animal.Id} ({animal.Income} vs {expected})`
		)
	end

	-- 5. Plafond de rang et paliers d'attaque
	local pairs = Rolls.DoorPairs
	check(RollMath.doorPair(0.1, pairs) == 1, "1re paire de portes")
	check(RollMath.doorPair(0.5, pairs) == 2, "2e paire de portes")
	check(RollMath.doorPair(1, pairs) == 3, "3e paire de portes")
	-- Tous les animaux passent partout, sauf les deux derniers à la première paire et les deux premiers à la
	-- dernière ; partout, plus un animal est rare, moins il sort
	local lastRank = #Rolls.RankOneIn - 1
	for index, pair in pairs do
		local low = if index == #pairs then 2 else 0
		local high = if index == 1 then lastRank - 2 else lastRank
		check(pair.MinRank == low and pair.MaxRank == high, `paire {index} : rangs {low} à {high}`)
	end
	-- Le dernier du biome est à part : l'écart avec l'avant-dernier est le plus grand de tous
	local oneInByRank = Rolls.RankOneIn
	for rank = 2, #oneInByRank - 1 do
		check(
			oneInByRank[rank] / oneInByRank[rank - 1] < oneInByRank[#oneInByRank] / oneInByRank[#oneInByRank - 1],
			`rang {rank - 1} : le dernier du biome garde le plus grand écart`
		)
	end
	for index, pair in pairs do
		local species, chances =
			RollMath.laneProbabilities(deps.Animals.ByZone.Meadow, Rolls.RankOneIn, pair.UpTo - 0.01, pairs)
		check(#chances == pair.MaxRank - pair.MinRank + 1, `paire {index} : tous ses animaux, et eux seuls`)
		for _, id in species do
			check(RollMath.usesDoor(deps.Animals.ById[id].Rank, pair), `paire {index} : {id} y passe`)
		end
		for rank = 2, #chances do
			check(chances[rank] < chances[rank - 1], `paire {index} : l'espèce {rank} sort moins que la précédente`)
		end
		local shown = {}
		for rank, chance in chances do
			shown[rank] = string.format("%.2f %%", chance * 100)
		end
		log(`Portes {index}, rangs {pair.MinRank} à {pair.MaxRank} : {table.concat(shown, " / ")}`)
	end
	-- 5 bis. Paliers du spectacle : la lame donne le palier, la jauge l'ajuste (doc 02 §8)
	local show, gauge = deps.Launch.ShowTiers, deps.Launch.Gauge
	local function tiersAt(value: number): string
		local list = {}
		for order = 1, 25 do
			list[order] = tostring(deps.GaugeMath.showTier(value, order, show, gauge))
		end
		return table.concat(list, "")
	end
	check(tiersAt(17) == "1111122222333334444455555", `paliers, bonne jauge : {tiersAt(17)}`)
	check(tiersAt(show.Weak - 0.1) == "1111111111222223333344444", `paliers, jauge faible : {tiersAt(10)}`)
	check(tiersAt(21) == "2222233333444445555555555", `paliers, EXCEPTIONNEL : {tiersAt(21)}`)
	check(deps.GaugeMath.showTier(gauge.PowerMax, 1, show, gauge) == 1, "20 tout rond n'est pas EXCEPTIONNEL")

	-- 5 ter. Un animal énorme est toujours plus facile à avoir qu'une belle mutation, quelle que soit la chance, et ce
	-- qui est plus rare paie au moins autant (demande de Chouaib du 17 déc.)
	for _, pair in { { "Massive", "Ruby" }, { "Gigantic", "Rainbow" }, { "Colossal", "Diamond" } } do
		local function ruleIn(name: string, sizes: { any }, mutations: { any }, luck_: number)
			local sizeProbs = RollMath.adjust(sizes, luck_, Rolls.LuckExponent)
			local mutationProbs = RollMath.adjust(mutations, luck_, Rolls.LuckExponent)
			local big, rare = 0, 0
			for index, size in sizes do
				big += if size.Id == pair[1] then sizeProbs[index] else 0
			end
			for index, mutation in mutations do
				rare += if mutation.Id == pair[2] then mutationProbs[index] else 0
			end
			check(big > rare, string.format("%s : %s (%.4f) > %s (%.4f)", name, pair[1], big, pair[2], rare))
		end
		for _, luck_ in { 1, 10, 100, 1e4, 1e6, 1e8 } do
			ruleIn(`chance {luck_}`, Rolls.Sizes, Rolls.Mutations, luck_)
		end
		ruleIn("Lucky Slash", Rolls.LuckySlash.Sizes, Rolls.LuckySlash.Mutations, 1)
	end
	local all = {}
	for _, outcomes in { Rolls.Mutations, Rolls.Sizes } do
		for index = 2, #outcomes do
			check(outcomes[index].P < outcomes[index - 1].P, `{outcomes[index].Id} : plus rare que la précédente`)
			table.insert(all, outcomes[index])
		end
	end
	table.sort(all, function(x, y)
		return x.P > y.P
	end)
	for index = 2, #all do
		check(all[index].Mult >= all[index - 1].Mult, `{all[index].Id} : paie au moins autant que {all[index - 1].Id}`)
	end

	-- 6. LaneMath : Range 0 → Prairie, 900 → Savane, 3 000 → Jungle, 1 Md → Cosmos, plafond à la fin du Paradis
	local zones, layout = deps.Zones.List, deps.Zones.Layout
	local last = deps.Zones.lastPlayableIndex()
	local cap = deps.LaneMath.rangeCap(zones, last)
	for _, case in { { 0, "Meadow" }, { 900, "Savanna" }, { 3_000, "Jungle" }, { 1e9, "Cosmos" }, { 1e30, "Paradise" } } do
		local effective = deps.LaneMath.effectiveRange(
			case[1],
			20,
			deps.Launch.Gauge.PowerMax,
			deps.Launch.Exceptional.DistanceMult,
			1,
			cap
		)
		local placement = deps.LaneMath.locate(effective, zones, last, layout)
		log(
			string.format(
				"LaneMath : Range %g → %s, avancement %.2f, %d studs",
				case[1],
				zones[placement.zoneIndex].Id,
				placement.progress,
				placement.distance
			)
		)
		check(zones[placement.zoneIndex].Id == case[2], `LaneMath Range {case[1]}`)
	end
	local half = deps.LaneMath.effectiveRange(400, 10, 20, 1.15, 1, cap)
	check(half == 200, "jauge 10 = moitié de la Range")
	local exceptional = deps.LaneMath.effectiveRange(1e30, 22, 20, 1.15, 1, cap)
	check(exceptional == cap, "EXCEPTIONNEL plafonné à la fin du dernier biome")

	-- 7. NumberFormat
	local NF = deps.NumberFormat
	for _, case in
		{
			{ 1_234, "1.23K" },
			{ 1_350, "1.35K" },
			{ 15_300, "15.3K" },
			{ 999_999, "999K" },
			{ 2.2, "2.2" },
			{ 214, "214" },
			{ 3e15, "3Qa" },
			{ 1.5e6, "1.5M" },
		}
	do
		check(
			NF.abbreviate(case[1]) == case[2],
			`NumberFormat {case[1]} → {NF.abbreviate(case[1])} (attendu {case[2]})`
		)
	end
	for _, case in { { 0, "0" }, { 23.3, "23" }, { 749.9, "749" }, { 439_602.1, "439,602" }, { 1_250_000, "1.25M" } } do
		check(NF.range(case[1]) == case[2], `Range {case[1]} affichée {NF.range(case[1])} (attendu {case[2]})`)
	end
	check(NF.abbreviate(1_234, ",") == "1,23K", "NumberFormat séparateur français")
	check(
		NF.withSeparators(1_350) == "1,350" and NF.withSeparators(15_300_000, " ") == "15 300 000",
		"séparateurs de milliers"
	)

	-- 8. Strings : le français a toutes les clés de l'anglais
	if deps.stringTables then
		local en, fr = deps.stringTables.en, deps.stringTables.fr
		local missing = {}
		for key in en do
			if fr[key] == nil then
				table.insert(missing, key)
			end
		end
		check(#missing == 0, `clés françaises manquantes : {table.concat(missing, ", ")}`)
		if deps.languageOf then
			local cases =
				{ ["fr-fr"] = "fr", ["fr-ca"] = "fr", ["FR"] = "fr", ["en-us"] = "en", ["es-es"] = "en", [""] = "en" }
			for localeId, lang in cases do
				check(deps.languageOf(localeId) == lang, `langue de « {localeId} » : {lang}`)
			end
			check(deps.languageOf(nil) == "en", "langue inconnue : anglais")
		end
		for _, animal in deps.Animals.List do
			check(en[`Animal.{animal.Id}`] ~= nil, `nom anglais de {animal.Id}`)
		end
	end

	-- 9. Commande /clip : mots dans n'importe quel ordre, défauts, espèce qui ne passe pas dans le biome
	if deps.ClipMath then
		local ClipMath, Zones, Animals = deps.ClipMath, deps.Zones, deps.Animals
		local clipDeps = { Animals = Animals, Zones = Zones, Rolls = Rolls, lastZone = last }
		local crowd = Animals.forZone(Zones.List[last].Id)
		local default = ClipMath.resolve({}, clipDeps)
		check(default ~= nil, "/clip sans mots")
		if default then
			check(default.Species == crowd[#crowd].Id, "/clip : la plus rare du dernier biome")
			check(default.Zone == Zones.List[last].Id, "/clip : le dernier biome")
			check(default.Size == Rolls.Sizes[#Rolls.Sizes].Id, "/clip : la plus grande taille")
			check(default.Mutation == Rolls.Mutations[#Rolls.Mutations].Id, "/clip : la plus rare mutation")
		end
		local first = Zones.List[1]
		local own = Animals.ByZone[first.Id]
		local pick = own[#own]
		local mixed = ClipMath.resolve({ "gold", string.lower(pick.Id), "", Rolls.Sizes[2].Id }, clipDeps)
		check(
			mixed ~= nil and mixed.Species == pick.Id and mixed.Mutation == "Gold" and mixed.Size == Rolls.Sizes[2].Id,
			"/clip : mots dans le désordre, casse ignorée"
		)
		local here = ClipMath.resolve({ pick.Id, first.Id }, clipDeps)
		check(here ~= nil and here.Zone == first.Id, "/clip : biome imposé")
		check(ClipMath.resolve({ "pasunmot" }, clipDeps) == nil, "/clip : mot inconnu refusé")
		-- Une espèce d'un autre biome que celui demandé
		local other = Animals.ByZone[Zones.List[2].Id]
		local stranger = other[#other]
		check(ClipMath.resolve({ stranger.Id, first.Id }, clipDeps) == nil, "/clip : espèce absente du biome refusée")
		-- Aucun mot ne doit être à la fois une espèce, un biome, une taille ou une mutation
		local seen: { [string]: string } = {}
		local clash = {}
		for name, source in
			{ Animals = Animals.ById, Zones = Zones.ById, Sizes = Rolls.SizeById, Mutations = Rolls.MutationById }
		do
			for key in source do
				local lower = string.lower(key)
				if seen[lower] and seen[lower] ~= name then
					table.insert(clash, key)
				end
				seen[lower] = name
			end
		end
		check(#clash == 0, `/clip : mots ambigus : {table.concat(clash, ", ")}`)
	end

	-- Malchance (Config/Rolls.Pity). La moitié des joueurs attend autant qu'avant, mais plus personne n'attend sans fin
	local pity = Rolls.Pity
	do
		-- L'exemple de la demande : 5 %, +3 points par essai après 15 essais
		check(math.abs(RollMath.pity(0.05, 0.75, pity) - 0.05) < 1e-9, "malchance : rien avant 15 essais à 5 %")
		check(math.abs(RollMath.pity(0.05, 0.8, pity) - 0.08) < 1e-9, "malchance : puis +3 points par essai")
		check(RollMath.pity(0, 50, pity) == 0, "malchance : l'impossible le reste")
		for _, p in { 0.05, 0.02 } do
			local waits = table.create(20_000, 0) :: { number }
			for run = 1, #waits do
				local debt, tries, hit = 0, 0, false
				while not hit do
					tries += 1
					hit = deps.rng() < RollMath.pity(p, debt, pity)
					debt = RollMath.debtAfter(p, debt, hit)
				end
				waits[run] = tries
			end
			table.sort(waits)
			local middle, late, worst = waits[#waits // 2], waits[#waits * 99 // 100], waits[#waits]
			local before = math.log(0.5) / math.log(1 - p) -- moitié des joueurs, sans la malchance
			log(
				string.format(
					"Malchance %.0f %% : moitié %d essais (avant %.0f), 99 %% en %d (avant %.0f), pire %d",
					p * 100,
					middle,
					before,
					late,
					math.log(0.01) / math.log(1 - p),
					worst
				)
			)
			check(math.abs(middle - before) <= math.max(1, before * 0.05), `malchance {p} : la moitié attend autant`)
			check(worst <= (pity.Patience + 1.25) / p, `malchance {p} : le pire attend {worst} essais`)
		end
	end
	for kind, list in { Mutation = Rolls.Mutations, Size = Rolls.Sizes } do
		local rare = RollMath.marks(list, pity[kind])
		local count = 0
		for _, one in rare do
			count += if one then 1 else 0
		end
		check(count == #pity[kind] and not rare[1], `malchance {kind} : raretés connues, sans la plus commune`)
		for _, chance in RollTest.Lucks do
			local normals = RollMath.adjust(list, chance, Rolls.LuckExponent)
			local same, normal = RollMath.withPity(normals, rare, pity.Patience, pity)
			check(same == normals, `malchance {kind} : chance de départ inchangée`)
			local raised = RollMath.withPity(normals, rare, pity.Patience + 0.1, pity)
			local sum, high = 0, 0
			for index, p in raised do
				sum += p
				high += if rare[index] then p else 0
			end
			check(math.abs(sum - 1) < 1e-9, `malchance {kind} : somme {sum}`)
			check(math.abs(high - normal - pity.Step * 0.1) < 1e-9, `malchance {kind} : chance relevée`)
			check(
				math.abs(raised[#list] / raised[#list - 1] - normals[#list] / normals[#list - 1]) < 1e-9,
				`malchance {kind} : mêmes parts entre raretés`
			)
		end
	end
	do
		-- Sur une vraie prise : au bout de la malchance, c'est sûr ; la cote montrée reste la vraie rareté
		local capture = RollMath.capture("Chick", 2, 8, false, Rolls, deps.rng, nil, { Mutation = 9, Size = 9 })
		check(table.find(pity.Mutation, capture.Mutation) ~= nil, "malchance au bout : mutation rare")
		check(table.find(pity.Size, capture.Size) ~= nil, "malchance au bout : taille rare")
		check(capture.MutationDebt == 0 and capture.SizeDebt == 0, "malchance : tombé, elle repart de zéro")
		local m, s =
			table.find(Rolls.Mutations, Rolls.MutationById[capture.Mutation]),
			table.find(Rolls.Sizes, Rolls.SizeById[capture.Size])
		local real = RollMath.oneIn(
			0.5,
			RollMath.adjust(Rolls.Mutations, 8, Rolls.LuckExponent)[m or 1],
			RollMath.adjust(Rolls.Sizes, 8, Rolls.LuckExponent)[s or 1]
		)
		check(math.abs(capture.OneIn / real - 1) < 1e-9, "malchance : la cote reste la vraie rareté")
		local lucky = RollMath.capture("Chick", 2, 8, true, Rolls, deps.rng, nil, nil)
		check(lucky.MutationDebt == nil and lucky.SizeDebt == nil, "Lucky Slash : ne touche pas à la malchance")
		local top = 0
		for _, animal in deps.Animals.forZone(deps.Zones.List[1].Id) do
			top += if animal.Rank >= pity.Rank then 1 else 0
		end
		check(top == 1, "malchance : un seul animal rare par biome")
	end

	log(`RollTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return RollTest
