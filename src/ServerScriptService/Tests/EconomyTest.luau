--!strict
-- Test du plot et de l'entraînement (étape 3) : revenu, revente, emplacements, série, bulle.
-- Module pur, dépendances injectées, lancé en ligne de commande et dans Studio.

local EconomyTest = {}

export type Deps = {
	PlotMath: any,
	TrainingMath: any,
	Animals: any,
	Rolls: any,
	Plot: any,
	Dummies: any,
	Zones: any,
	Provisional: any,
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
	local function animal(id: string, mutation: string, size: string, slot: number?)
		return { Id = id, Mutation = mutation, Size = size, Placed = slot ~= nil, Slot = slot }
	end
	local function income(record): number
		return PlotMath.animalIncome(record, Animals, Rolls)
	end

	-- 1. Revenu et revente (doc 05 §1) : le Poussin OR LARGE du tutoriel rapporte 9 $/s
	check(near(income(animal("Chick", "None", "Normal")), 1), "Poussin normal : 1 $/s")
	check(near(income(animal("Chick", "Gold", "Large")), 9), "Poussin Or Large : 9 $/s")
	check(near(income(animal("Fox", "Rainbow", "Huge")), 7.5 * 10 * 5), "Renard Arc-en-ciel Huge : 375 $/s")
	check(income(animal("Dragon", "None", "Normal")) == 0, "espèce inconnue : 0 $/s")
	check(PlotMath.sellPrice(9, Plot.SellSeconds) == 9 * Plot.SellSeconds, "revente = 60 s de revenu")
	check(PlotMath.sellPrice(1.5, 60) == 90, "revente arrondie au dollar")

	-- 2. Emplacements : seuls les animaux posés rapportent
	local owned = {
		a1 = animal("Chick", "Gold", "Large", 1),
		a2 = animal("Bunny", "None", "Normal", 3),
		a3 = animal("GladeStag", "None", "Normal"),
	}
	check(near(PlotMath.totalIncome(owned, Animals, Rolls), 9 + 1.5), "revenu du plot = animaux posés")
	check(PlotMath.placedCount(owned) == 2, "2 animaux posés")
	check(PlotMath.firstFreeSlot(owned, 8) == 2, "1er emplacement libre : 2")
	local full = {}
	for slot = 1, Plot.StartSlots do
		full[`a{slot}`] = animal("Chick", "None", "Normal", slot)
	end
	check(PlotMath.firstFreeSlot(full, Plot.StartSlots) == nil, "plot plein : aucun emplacement")

	-- Emplacement libre le plus proche du joueur (animal porté jusqu'au plot, doc 02 §10)
	local far = { [1] = 30, [2] = 12, [3] = 4, [4] = 4, [5] = 20, [6] = 1 }
	check(PlotMath.nearestFreeSlot({}, 4, far) == 3, "le plus proche ; à égalité, le plus petit numéro")
	check(PlotMath.nearestFreeSlot({}, 6, far) == 6, "le plus proche parmi les emplacements débloqués")
	check(
		PlotMath.nearestFreeSlot(
			{ a1 = { Id = "Chick", Mutation = "None", Size = "Normal", Placed = true, Slot = 3 } },
			4,
			far
		) == 4,
		"un emplacement occupé est ignoré"
	)
	check(PlotMath.nearestFreeSlot(full, Plot.StartSlots, far) == nil, "plot plein : aucun emplacement proche")
	check(PlotMath.nearestFreeSlot({}, 2, {}) == 1, "sans distance connue : le premier libre")

	-- 3. Équiper le meilleur : les plus rentables sont posés, sans doublon d'emplacement
	local best = PlotMath.bestPlacement(owned, 2, Animals, Rolls)
	check(best.a3 ~= nil and best.a1 ~= nil and best.a2 == nil, "les 2 meilleurs sont choisis")
	check(best.a1 == 1, "un animal déjà posé garde son emplacement")
	check(best.a3 == 2, "le nouveau prend le 1er emplacement libre")
	local many = {}
	for index = 1, 12 do
		many[`a{index}`] =
			animal("Chick", "None", if index > 6 then "Big" else "Normal", if index <= 8 then index else nil)
	end
	local chosen = PlotMath.bestPlacement(many, 8, Animals, Rolls)
	local seen, count, bigCount = {}, 0, 0
	for uid, slot in chosen do
		count += 1
		check(slot >= 1 and slot <= 8 and not seen[slot], `emplacement {slot} unique`)
		seen[slot] = true
		if many[uid].Size == "Big" then
			bigCount += 1
		end
	end
	check(count == 8 and bigCount == 6, "8 animaux posés dont les 6 Big")

	-- 4. Série (doc 02 §11) : ×1 au départ, +0,1 toutes les 10 s, ×3 à 3 min 20, jamais plus
	local streakCfg = Dummies.Streak
	check(TrainingMath.streak(0, streakCfg) == 1, "série ×1 au départ")
	check(TrainingMath.streak(9.9, streakCfg) == 1, "série ×1 avant 10 s")
	check(TrainingMath.streak(10, streakCfg) == 1.1, "série ×1,1 à 10 s")
	check(TrainingMath.streak(65, streakCfg) == 1.6, "série ×1,6 à 65 s")
	check(TrainingMath.streak(199, streakCfg) == 2.9, "série ×2,9 à 199 s")
	check(TrainingMath.streak(200, streakCfg) == 3, "série ×3 à 3 min 20")
	check(TrainingMath.streak(10_000, streakCfg) == streakCfg.Max, "série plafonnée")

	-- 5. Gain d'un coup : mannequin × série × bulle ; la bulle double exactement
	check(TrainingMath.gain(1, 1, 1) == 1, "paille, ×1 : +1")
	check(TrainingMath.gain(3, 1.3, 1) == 3.9, "bois, ×1,3 : +3,9")
	for _, dummy in Dummies.List do
		local plain = TrainingMath.gain(dummy.Gain, 1.7, 1)
		local boosted = TrainingMath.gain(dummy.Gain, 1.7, Dummies.Bubble.Mult)
		check(near(boosted, plain * 2), `bulle x2 sur {dummy.Id}`)
	end
	-- Ordre de grandeur du doc 05 §7 : bois, 1 min ≈ 133 coups ≈ 520 de Range
	local total, strikes = 0, 0
	local t = Dummies.StrikeInterval
	while t <= 60 do
		total += TrainingMath.gain(Dummies.ById.WoodenDummy.Gain, TrainingMath.streak(t, streakCfg), 1)
		strikes += 1
		t += Dummies.StrikeInterval
	end
	check(strikes == 133, `133 coups par minute ({strikes})`)
	check(total > 450 and total < 560, `≈ 520 de Range par minute au mannequin de bois ({total})`)
	log(string.format("EconomyTest : mannequin de bois, 1 min = %d coups, +%.0f de Range", strikes, total))

	-- 6. Coups en boucle et bulle
	check(TrainingMath.strikeIndex(1, 3) == 1 and TrainingMath.strikeIndex(3, 3) == 3, "coups 1 à 3")
	check(TrainingMath.strikeIndex(4, 3) == 1, "le 4e coup reprend le 1er")
	local bubble = Dummies.Bubble
	check(near(TrainingMath.bubbleDelay(0.5, bubble), bubble.MeanInterval), "bulle : moyenne au milieu du tirage")
	check(TrainingMath.bubbleDelay(0, bubble) > bubble.Lifetime, "bulle : jamais deux à la fois")
	check(bubble.Area.MinX < bubble.Area.MaxX and bubble.Area.MinY < bubble.Area.MaxY, "bulle : zone d'écran valide")

	-- 7. Prochain biome
	local last = Zones.lastPlayableIndex()
	check(TrainingMath.nextZone(0, Zones.List, last).Id == "Savanna", "Range 0 : prochain = Savane")
	check(TrainingMath.nextZone(500, Zones.List, last).Id == "Jungle", "Range 500 : prochain = Jungle")
	check(TrainingMath.nextZone(2_500, Zones.List, last) == nil, "Range 2 500 : dernier biome atteint")

	-- 8. Config des mannequins : niveaux qui se suivent, prix et gains croissants, modèle provisoire
	for index, dummy in Dummies.List do
		check(dummy.Level == index, `{dummy.Id} : niveau {index}`)
		if index > 1 then
			local previous = Dummies.List[index - 1]
			check(dummy.Price > previous.Price and dummy.Gain > previous.Gain, `{dummy.Id} : plus cher et plus fort`)
		end
		if dummy.V0 then
			local blocks = deps.Provisional.Dummies[dummy.Id]
			check(blocks ~= nil and #blocks > 0, `{dummy.Id} : modèle provisoire`)
			local top = 0
			for _, block in blocks or {} do
				top = math.max(top, block.Offset[2] + block.Size[2] / 2)
			end
			check(math.abs(top - Dummies.Height) <= 0.25, `{dummy.Id} : hauteur du personnage ({top})`)
			check(deps.Provisional.DebrisColor[dummy.Debris] ~= nil, `{dummy.Id} : couleur des débris`)
		end
	end
	check(Dummies.InteractDistance < Dummies.StopDistance, "on peut démarrer sans être arrêté aussitôt")
	check(Dummies.PromptDistance <= Dummies.InteractDistance, "prompt dans la distance acceptée par le serveur")
	check(Dummies.StandDistance < Dummies.StopDistance, "place de garde dans la distance d'entraînement")
	check(Dummies.Show.ImpactDelay < Dummies.StrikeInterval, "impact avant le coup suivant")

	log(`EconomyTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return EconomyTest
