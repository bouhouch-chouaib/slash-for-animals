--!strict
-- Calculs de tirage purs (aucun require) : utilisables côté serveur, côté client et dans les tests Lune.
-- Les tables viennent de Config/Rolls ; le hasard est passé en paramètre (fonction qui renvoie [0, 1[),
-- pour pouvoir fixer la graine dans les tests.

export type Rng = () -> number
export type Weighted = { P: number }
export type DoorPair = { UpTo: number, MinRank: number, MaxRank: number }

local RollMath = {}

-- Probabilités ajustées par la chance L (doc 02 §7) :
-- p' = p × L^exponent pour chaque issue sauf la première (issue de base), puis renormalisation de tout le tableau.
function RollMath.adjust(outcomes: { Weighted }, luck: number, exponent: number): { number }
	local factor = math.max(luck, 1) ^ exponent
	local probs = table.create(#outcomes, 0) :: { number }
	local sum = 0
	for i, outcome in outcomes do
		local p = if i == 1 then outcome.P else outcome.P * factor
		probs[i] = p
		sum += p
	end
	for i = 1, #probs do
		probs[i] /= sum
	end
	return probs
end

-- Probabilités brutes d'un tableau d'issues, renormalisées (pour Lucky Slash ou des poids quelconques)
function RollMath.normalize(outcomes: { Weighted }): { number }
	return RollMath.adjust(outcomes, 1, 0)
end

-- Tire un index selon des probabilités qui somment à 1
function RollMath.pick(probs: { number }, rng: Rng): number
	local r = rng()
	local acc = 0
	for i, p in probs do
		acc += p
		if r < acc then
			return i
		end
	end
	return #probs -- garde-fou contre les erreurs d'arrondi
end

-- Lance les dés : renvoie la face de chaque dé et leur produit
function RollMath.rollDice(
	diceTypes: { string },
	faces: { [string]: { Min: number, Max: number } },
	rng: Rng
): ({ number }, number)
	local results = table.create(#diceTypes, 0) :: { number }
	local product = 1
	for i, diceType in diceTypes do
		local range = faces[diceType]
		assert(range, `Type de dé inconnu : {diceType}`)
		local face = range.Min + math.floor(rng() * (range.Max - range.Min + 1))
		face = math.min(face, range.Max)
		results[i] = face
		product *= face
	end
	return results, product
end

-- Part des tirages possibles de ces dés dont le produit vaut au moins `product` (1 : le pire, presque 0 : le
-- meilleur)
function RollMath.diceShare(
	diceTypes: { string },
	faces: { [string]: { Min: number, Max: number } },
	product: number
): number
	local spread: { [number]: number } = { [1] = 1 } -- produit → probabilité
	for _, diceType in diceTypes do
		local range = faces[diceType]
		assert(range, `Type de dé inconnu : {diceType}`)
		local after: { [number]: number } = {}
		for value, p in spread do
			for face = range.Min, range.Max do
				after[value * face] = (after[value * face] or 0) + p / (range.Max - range.Min + 1)
			end
		end
		spread = after
	end
	local share = 0
	for value, p in spread do
		if value >= product then
			share += p
		end
	end
	return share
end

-- Paire de portes du secteur où l'on se trouve, selon l'avancement dans la zone (0 à 1)
function RollMath.doorPair(progress: number, pairs: { DoorPair }): number
	for index, pair in pairs do
		if progress < pair.UpTo then
			return index
		end
	end
	return #pairs
end

-- Cet animal passe-t-il par cette paire de portes ?
function RollMath.usesDoor(rank: number, pair: DoorPair): boolean
	return rank >= pair.MinRank and rank <= pair.MaxRank
end

-- Probabilités des espèces d'une zone à cet avancement : poids 1/N du rang, seulement les animaux qui passent par
-- la paire de portes atteinte. `maxRank` : plafond en plus.
function RollMath.laneProbabilities(
	animals: { { Id: string, Rank: number } },
	rankOneIn: { number },
	progress: number,
	pairs: { DoorPair },
	maxRank: number?
): ({ string }, { number })
	local pair = pairs[RollMath.doorPair(progress, pairs)]
	local ids = {} :: { string }
	local weights = {} :: { Weighted }
	for _, animal in animals do
		if RollMath.usesDoor(animal.Rank, pair) and animal.Rank <= (maxRank or math.huge) then
			table.insert(ids, animal.Id)
			table.insert(weights, { P = 1 / rankOneIn[animal.Rank + 1] })
		end
	end
	return ids, RollMath.normalize(weights)
end

-- Probabilités des espèces d'une zone : poids 1/N du rang, rangs au-dessus du plafond retirés, renormalisé
function RollMath.speciesProbabilities(
	animals: { { Id: string, Rank: number } },
	rankOneIn: { number },
	maxRank: number
): ({ string }, { number })
	local ids = {} :: { string }
	local weights = {} :: { Weighted }
	for _, animal in animals do
		if animal.Rank <= maxRank then
			table.insert(ids, animal.Id)
			table.insert(weights, { P = 1 / rankOneIn[animal.Rank + 1] })
		end
	end
	return ids, RollMath.normalize(weights)
end

-- Cote affichée « 1 sur N » = 1 / (pEspèce × pMutation × pTaille)
function RollMath.oneIn(pSpecies: number, pMutation: number, pSize: number): number
	local p = pSpecies * pMutation * pSize
	if p <= 0 then
		return math.huge
	end
	return 1 / p
end

-- Dés lancés par un joueur : ceux de sa lame plus ses dés bonus, rangés dans l'ordre d'affichage
function RollMath.diceList(bladeDice: { string }, extraDice: { [string]: number }?, order: { string }): { string }
	local counts = {} :: { [string]: number }
	for _, diceType in bladeDice do
		counts[diceType] = (counts[diceType] or 0) + 1
	end
	if extraDice then
		for diceType, count in extraDice do
			if type(count) == "number" and count > 0 then
				counts[diceType] = (counts[diceType] or 0) + math.floor(count)
			end
		end
	end
	local list = {} :: { string }
	for _, diceType in order do
		for _ = 1, counts[diceType] or 0 do
			table.insert(list, diceType)
		end
	end
	return list
end

-- Chance minimale et maximale d'une liste de dés : produit de leurs plus petites et de leurs
-- meilleures faces (étiquette des rouleaux du shop)
function RollMath.luckRange(dice: { string }, faces: { [string]: { Min: number, Max: number } }): (number, number)
	local low, high = 1, 1
	for _, diceType in dice do
		local range = faces[diceType]
		if range then
			low *= range.Min
			high *= range.Max
		end
	end
	return low, high
end

-- Chance L = produit des faces, multiplié par le bonus EXCEPTIONNEL (doc 02 §7)
function RollMath.luck(product: number, exceptional: boolean, exceptionalMult: number): number
	return product * (if exceptional then exceptionalMult else 1)
end

-- Malchance gardée en sauvegarde (Config/Rolls.Pity) : une par sorte de rareté
export type Debts = { Mutation: number, Size: number, Species: number }
export type Pity = { Patience: number, Step: number }

-- Chance d'avoir quelque chose de rare quand on traîne cette malchance : la chance normale, tant qu'elle ne dépasse pas
-- la patience
function RollMath.pity(p: number, debt: number, cfg: Pity): number
	if p <= 0 then
		return p
	end
	return math.min(p + cfg.Step * math.max(debt - cfg.Patience, 0), 1)
end

-- Malchance après un tirage : remise à zéro s'il est tombé, sinon augmentée de la chance qu'il avait
function RollMath.debtAfter(p: number, debt: number, hit: boolean): number
	return if hit then 0 else debt + p
end

-- Porte la chance du groupe `rare` (une case vraie par issue rare) à ce que donne la malchance. Les parts à l'intérieur du
-- groupe, et hors du groupe, ne changent pas. Rend aussi la chance normale du groupe.
function RollMath.withPity(probs: { number }, rare: { boolean }, debt: number, cfg: Pity): ({ number }, number)
	local normal = 0
	for index, p in probs do
		normal += if rare[index] then p else 0
	end
	local raised = RollMath.pity(normal, debt, cfg)
	if raised <= normal or normal >= 1 then
		return probs, normal
	end
	local list = table.create(#probs, 0) :: { number }
	for index, p in probs do
		list[index] = if rare[index] then p * raised / normal else p * (1 - raised) / (1 - normal)
	end
	return list, normal
end

-- Une case vraie par issue dont le nom est dans `names`
function RollMath.marks(outcomes: { { Id: string } }, names: { string }): { boolean }
	local list = table.create(#outcomes, false)
	for index, outcome in outcomes do
		list[index] = table.find(names, outcome.Id) ~= nil
	end
	return list
end

export type Outcome = { Id: string, P: number }
export type CaptureTables = {
	Mutations: { Outcome },
	Sizes: { Outcome },
	LuckExponent: number,
	LuckySlash: { Mutations: { Outcome }, Sizes: { Outcome } },
	Pity: { Patience: number, Step: number, Mutation: { string }, Size: { string } }?,
}
-- Une marche de la cote pendant la révélation : espèce, puis mutation, puis chaque cran de taille
export type CaptureStep = { Kind: string, Id: string, OneIn: number }
export type Capture = {
	Mutation: string,
	Size: string,
	OneIn: number, -- cote finale « 1 sur N »
	Steps: { CaptureStep }, -- la cote monte de marche en marche ; la dernière vaut OneIn
	-- Malchance après ce tirage (nil : tirage imposé, Lucky Slash compris, qui ne la touche pas)
	MutationDebt: number?,
	SizeDebt: number?,
}

local function indexOf(outcomes: { Outcome }, id: string): number
	for i, outcome in outcomes do
		if outcome.Id == id then
			return i
		end
	end
	error(`Issue inconnue : {id}`)
end

-- Baies de chance (Config/Berries) : les issues nommées dans `boost` voient leur chance multipliée, puis tout le
-- tableau est renormalisé. `probs` : chances de `outcomes`, dans le même ordre.
function RollMath.boost(outcomes: { Outcome }, probs: { number }, boost: { [string]: number }?): { number }
	if not boost then
		return probs
	end
	local boosted = table.create(#probs, 0) :: { number }
	local sum = 0
	for i, p in probs do
		local mult = boost[outcomes[i].Id]
		boosted[i] = if mult then p * mult else p
		sum += boosted[i]
	end
	if sum <= 0 then
		return probs
	end
	for i = 1, #boosted do
		boosted[i] /= sum
	end
	return boosted
end

-- Tire une issue : avec les probabilités ajustées par la chance, ou dans la table `forced`
-- (Lucky Slash), puis multipliées par les baies, puis relevées par la malchance (`debt`, issues rares `names`). Renvoie
-- son index dans `outcomes`, les probabilités ajustées de `outcomes`, sans les baies ni la malchance (la cote montrée
-- reste la vraie rareté de l'issue), et la malchance d'après.
local function drawOutcome(
	outcomes: { Outcome },
	forced: { Outcome }?,
	luck: number,
	exponent: number,
	boost: { [string]: number }?,
	rng: Rng,
	debt: number?,
	names: { string }?,
	cfg: Pity?
): (number, { number }, number?)
	local probs = RollMath.adjust(outcomes, luck, exponent)
	if forced then
		local pick = forced[RollMath.pick(RollMath.boost(forced, RollMath.normalize(forced), boost), rng)]
		return indexOf(outcomes, pick.Id), probs
	end
	local chances = RollMath.boost(outcomes, probs, boost)
	if not (debt and names and cfg) then
		return RollMath.pick(chances, rng), probs
	end
	local rare = RollMath.marks(outcomes, names)
	local raised, normal = RollMath.withPity(chances, rare, debt, cfg)
	local index = RollMath.pick(raised, rng)
	return index, probs, RollMath.debtAfter(normal, debt, rare[index])
end

-- Tirage complet d'une capture dont l'espèce est connue (doc 02 §7) : mutation, taille et
-- cote. Avec un Lucky Slash, mutation et taille viennent de ses tables ; la cote
-- reste celle de l'issue obtenue dans les tables normales (ajustées par la chance), pour qu'une
-- prise rare affiche toujours une grosse cote.
function RollMath.capture(
	speciesId: string,
	speciesOneIn: number,
	luck: number,
	luckySlash: boolean,
	tables: CaptureTables,
	rng: Rng,
	boost: { [string]: number }?, -- baies de chance : issue → multiplicateur (mutations et tailles ont des noms à part)
	debts: { Mutation: number, Size: number }? -- malchance du joueur (Config/Rolls.Pity)
): Capture
	local lucky = if luckySlash then tables.LuckySlash else nil
	local exponent = tables.LuckExponent
	local pity = tables.Pity
	local m, mutationProbs, mutationDebt = drawOutcome(
		tables.Mutations,
		if lucky then lucky.Mutations else nil,
		luck,
		exponent,
		boost,
		rng,
		if debts then debts.Mutation else nil,
		if pity then pity.Mutation else nil,
		pity
	)
	local s, sizeProbs, sizeDebt = drawOutcome(
		tables.Sizes,
		if lucky then lucky.Sizes else nil,
		luck,
		exponent,
		boost,
		rng,
		if debts then debts.Size else nil,
		if pity then pity.Size else nil,
		pity
	)

	local pSpecies = 1 / speciesOneIn
	local pMutation = mutationProbs[m]
	local oneIn = RollMath.oneIn(pSpecies, pMutation, sizeProbs[s])

	local steps = { { Kind = "Species", Id = speciesId, OneIn = speciesOneIn } } :: { CaptureStep }
	if m > 1 then
		table.insert(steps, { Kind = "Mutation", Id = tables.Mutations[m].Id, OneIn = speciesOneIn / pMutation })
	end
	-- Crans de taille : à chaque cran, la cote est celle d'avoir « au moins cette taille » ;
	-- au dernier, celle d'avoir exactement la taille obtenue
	for j = math.min(2, s), s do
		local p = sizeProbs[s]
		if j < s then
			p = 0
			for k = j, #sizeProbs do
				p += sizeProbs[k]
			end
		end
		table.insert(steps, {
			Kind = "Size",
			Id = tables.Sizes[j].Id,
			OneIn = if j == s then oneIn else RollMath.oneIn(pSpecies, pMutation, p),
		})
	end

	return {
		Mutation = tables.Mutations[m].Id,
		Size = tables.Sizes[s].Id,
		OneIn = oneIn,
		Steps = steps,
		MutationDebt = mutationDebt,
		SizeDebt = sizeDebt,
	}
end

-- Espérance d'un multiplicateur (revenu moyen) sous des probabilités données
function RollMath.expectedMult(outcomes: { { Mult: number } }, probs: { number }): number
	local e = 0
	for i, outcome in outcomes do
		e += outcome.Mult * probs[i]
	end
	return e
end

return RollMath
