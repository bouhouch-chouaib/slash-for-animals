--!strict
-- Test des tirages et des calculs de l'étape 1 (doc 08). Module pur : les dépendances sont injectées,
-- pour tourner à l'identique dans Studio (RunTests.server) et en ligne de commande (tests/run-tests.luau, Lune).

local RollTest = {}

RollTest.Draws = 100_000
RollTest.Tolerance = 0.003 -- ±0,3 point entre la fréquence obtenue et la probabilité exacte
RollTest.Lucks = { 1, 8, 150 }

-- Valeurs annoncées dans le doc 05 §4 (arrondies), vérifiées à ±0,5 point / ±0,05
local DOC_VALUES = {
	[1] = { none = 0.745, normal = 0.40, income = 1.0 },
	[8] = { none = 0.635, normal = 0.28, income = 1.3 },
	[150] = { none = 0.455, normal = 0.16, income = 1.8 },
}

export type Deps = {
	RollMath: any,
	LaneMath: any,
	NumberFormat: any,
	Rolls: any,
	Zones: any,
	Animals: any,
	Launch: any,
	rng: () -> number,
	log: (string) -> (),
	stringTables: { [string]: { [string]: string } }?,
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

	-- 3. Cote de la 1re capture du tutoriel : Poussin OR LARGE ≈ 1 sur 214 (doc 02 §15)
	local ids, probs = RollMath.speciesProbabilities(deps.Animals.ByZone.Meadow, Rolls.RankOneIn, 7)
	local pChick = probs[table.find(ids, "Chick") or 0]
	local oneIn = RollMath.oneIn(pChick, Rolls.Mutations[3].P, Rolls.Sizes[3].P)
	log(string.format("Poussin OR LARGE : 1 sur %.1f (doc : 214)", oneIn))
	check(math.abs(oneIn - 214) < 1.5, "cote Poussin OR LARGE")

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
	local tiers = deps.Launch.AttackTiers
	check(RollMath.attackTier(50, 1, tiers) == 1, "palier 1")
	check(RollMath.attackTier(150, 1, tiers) == 2 and RollMath.attackTier(50, 60, tiers) == 2, "palier 2")
	check(RollMath.attackTier(2_000, 1, tiers) == 3 and RollMath.attackTier(50, 600, tiers) == 3, "palier 3")
	check(RollMath.attackTier(20_000, 1, tiers) == 4, "palier 4")
	for _, rarity in { "Exotic", "Ethereal", "Celestial", "Secret", "Divine", "Omega", "Cosmic", "Weather", "Mystery" } do
		check(RollMath.attackTier(50, 1, tiers, rarity) == 5, `palier 5 : {rarity}`)
	end
	check(RollMath.attackTier(20_000, 1, tiers, "Mythic") == 4, "un Mythique reste au palier 4")
	check(RollMath.attackTier(1e12, 1e12, tiers) == 4, "le palier 5 ne vient ni de la cote ni de la chance")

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
		for _, animal in deps.Animals.List do
			check(en[`Animal.{animal.Id}`] ~= nil, `nom anglais de {animal.Id}`)
		end
	end

	log(`RollTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return RollTest
