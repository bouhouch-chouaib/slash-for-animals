--!strict
-- Calculs de tirage purs (aucun require) : utilisables côté serveur, côté client et dans les tests Lune.
-- Les tables viennent de Config/Rolls ; le hasard est passé en paramètre (fonction qui renvoie [0, 1[),
-- pour pouvoir fixer la graine dans les tests.

export type Rng = () -> number
export type Weighted = { P: number }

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

-- Plafond de rang selon l'avancement dans la zone (0 à 1)
function RollMath.rankCap(progress: number, caps: { { UpTo: number, MaxRank: number } }): number
	for _, cap in caps do
		if progress < cap.UpTo then
			return cap.MaxRank
		end
	end
	return caps[#caps].MaxRank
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

-- Palier d'attaque (1 à 4) : le plus haut palier dont une des conditions est remplie (doc 02 §8)
function RollMath.attackTier(
	oneIn: number,
	luck: number,
	tiers: { { Tier: number, MinOneIn: number, MinLuck: number } }
): number
	local tier = 1
	for _, t in tiers do
		if oneIn >= t.MinOneIn or luck >= t.MinLuck then
			tier = math.max(tier, t.Tier)
		end
	end
	return tier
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
