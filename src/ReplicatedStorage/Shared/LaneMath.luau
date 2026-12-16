--!strict
-- Range effective → zone et position dans le couloir (doc 02 §4.2 et §4.3). Module pur, sans require.

export type ZoneLike = { RangeRequired: number }
export type Layout = { ZoneLength: number, EdgeMargin: number, UsableLength: number }
export type Placement = { zoneIndex: number, progress: number, distance: number }

local LaneMath = {}

-- Seuil de la zone suivante. Pour la dernière zone jouable : T[i+1] = T[i] × (T[i] / T[i-1])
local function upperThreshold(zones: { ZoneLike }, i: number, lastIndex: number): number
	if i < lastIndex then
		return zones[i + 1].RangeRequired
	end
	if i == 1 then
		-- Seule la Prairie est jouable : on prend quand même le seuil suivant s'il existe
		return if zones[2] then zones[2].RangeRequired else 1
	end
	local t = zones[i].RangeRequired
	return t * (t / zones[i - 1].RangeRequired)
end

-- Avancement (0 à 1) d'une Range dans la zone `i` : linéaire en Prairie (T[1] = 0), puis logarithmique
local function progressIn(range: number, zones: { ZoneLike }, i: number, lastIndex: number): number
	local lower, upper = zones[i].RangeRequired, upperThreshold(zones, i, lastIndex)
	local progress
	if i == 1 then
		progress = range / upper
	else
		progress = math.log(range / lower) / math.log(upper / lower)
	end
	return math.clamp(progress, 0, 1)
end

-- L'inverse : Range qui tombe à `progress` de la zone `i`
local function rangeIn(progress: number, zones: { ZoneLike }, i: number, lastIndex: number): number
	local lower, upper = zones[i].RangeRequired, upperThreshold(zones, i, lastIndex)
	return if i == 1 then upper * progress else lower * (upper / lower) ^ progress
end

-- Point à `progress` (0 à 1) du biome `i`, et la Range qui y mène (ticket, appât)
function LaneMath.placeIn(
	i: number,
	progress: number,
	zones: { ZoneLike },
	lastIndex: number,
	layout: Layout
): (Placement, number)
	local alpha = math.clamp(progress, 0, 1)
	local distance = layout.ZoneLength * (i - 1) + layout.EdgeMargin + alpha * layout.UsableLength
	return { zoneIndex = i, progress = alpha, distance = distance }, rangeIn(alpha, zones, i, lastIndex)
end

-- Range maximale utile : fin de la dernière zone jouable (aucun bonus ne la dépasse)
function LaneMath.rangeCap(zones: { ZoneLike }, lastIndex: number): number
	return upperThreshold(zones, lastIndex, lastIndex)
end

-- Dernier biome débloqué par la Range du joueur (jamais au-delà du dernier biome jouable)
function LaneMath.unlockedIndex(range: number, zones: { ZoneLike }, lastIndex: number): number
	local unlocked = 1
	for index = 1, lastIndex do
		if zones[index].RangeRequired <= range then
			unlocked = index
		end
	end
	return unlocked
end

-- Plafond de la Range effective pour ce joueur : fin de son dernier biome débloqué.
-- Ni l'EXCEPTIONNEL ni le REBOND ne le dépassent (doc 02 §4.2).
function LaneMath.unlockedCap(range: number, zones: { ZoneLike }, lastIndex: number): number
	return upperThreshold(zones, LaneMath.unlockedIndex(range, zones, lastIndex), lastIndex)
end

-- Palier du spectacle (1 à `count`) dans ce biome : un palier de plus tous les `biomes` biomes (Launch.ShowTiers)
function LaneMath.showTier(zoneIndex: number, biomes: number, count: number): number
	return math.clamp(math.ceil(zoneIndex / biomes), 1, count)
end

-- Durée du vol selon la distance : `minSeconds` au pied de la base, `maxSeconds` à `showLength` studs, puis
-- jusqu'à `farSeconds` de plus au fond du couloir (`laneLength`)
function LaneMath.flightTime(
	distance: number,
	showLength: number,
	minSeconds: number,
	maxSeconds: number,
	laneLength: number?,
	farSeconds: number?
): number
	local alpha = math.clamp(distance / math.max(showLength, 1), 0, 1)
	local seconds = minSeconds + (maxSeconds - minSeconds) * alpha
	if laneLength and farSeconds and laneLength > showLength then
		seconds += farSeconds * math.clamp((distance - showLength) / (laneLength - showLength), 0, 1)
	end
	return seconds
end

-- Range effective après jauge, distance visée et bonus EXCEPTIONNEL, plafonnée
function LaneMath.effectiveRange(
	range: number,
	gauge: number,
	powerMax: number,
	exceptionalMult: number,
	targetFraction: number,
	cap: number
): number
	local base = math.max(range, 0) * math.clamp(targetFraction, 0, 1)
	local effective
	if gauge > powerMax then
		effective = base * exceptionalMult
	else
		effective = base * math.clamp(gauge, 0, powerMax) / powerMax
	end
	return math.min(effective, cap)
end

-- Là où l'on tombe à pleine puissance, sans bonus : le mur de la Range est posé juste après (Config/Launch.Wall)
function LaneMath.fullPower(
	range: number,
	targetFraction: number,
	zones: { ZoneLike },
	lastIndex: number,
	layout: Layout
): Placement
	local unlocked = LaneMath.unlockedIndex(range, zones, lastIndex)
	local effective =
		LaneMath.effectiveRange(range, 1, 1, 1, targetFraction, LaneMath.unlockedCap(range, zones, lastIndex))
	return LaneMath.locate(effective, zones, lastIndex, layout, unlocked)
end

-- Zone, avancement (0 à 1) et distance en studs pour une Range effective.
-- `maxIndex` : dernier biome débloqué du joueur. Une Range effective égale au plafond tombe alors
-- au bout de ce biome, pas au début du suivant.
function LaneMath.locate(
	effectiveRange: number,
	zones: { ZoneLike },
	lastIndex: number,
	layout: Layout,
	maxIndex: number?
): Placement
	local j = math.max(effectiveRange, 0)
	local i = 1
	for index = 1, math.min(maxIndex or lastIndex, lastIndex) do
		if zones[index].RangeRequired <= j then
			i = index
		end
	end

	local progress = progressIn(j, zones, i, lastIndex)
	local distance = layout.ZoneLength * (i - 1) + layout.EdgeMargin + progress * layout.UsableLength
	return { zoneIndex = i, progress = progress, distance = distance }
end

----------------------------------------------------------------------------------------------------
-- Réglage « Distance visée » (doc 02 §4.2). `target` : la Range que le joueur veut utiliser, 0 = toute sa
-- Range (MAX). C'est une Range et non une part de la sienne : il reste sur son biome quand il s'entraîne.
-- La barre du réglage a un segment de même largeur par biome débloqué ; elle finit à la Range du joueur.

-- Part de sa Range à utiliser pour atteindre `target`
function LaneMath.targetFraction(range: number, target: number): number
	if target <= 0 or range <= 0 then
		return 1
	end
	return math.clamp(target / range, 0, 1)
end

-- Place de `target` sur la barre (0 à 1), et le biome visé
function LaneMath.aimPosition(target: number, range: number, zones: { ZoneLike }, lastIndex: number): (number, number)
	local unlocked = LaneMath.unlockedIndex(range, zones, lastIndex)
	if target <= 0 or target >= range then
		return 1, unlocked
	end
	local i = LaneMath.unlockedIndex(target, zones, unlocked)
	local progress = progressIn(target, zones, i, lastIndex)
	if i == unlocked then
		local reach = progressIn(range, zones, i, lastIndex)
		progress = if reach > 0 then math.min(progress / reach, 1) else 1
	end
	return (i - 1 + progress) / unlocked, i
end

-- Range visée pour un point de la barre : `steps` crans par biome, au milieu de chaque cran (jamais sur
-- la frontière entre deux biomes). Le tout dernier cran donne MAX.
function LaneMath.aimTarget(
	position: number,
	range: number,
	zones: { ZoneLike },
	lastIndex: number,
	steps: number
): number
	local unlocked = LaneMath.unlockedIndex(range, zones, lastIndex)
	local x = math.clamp(position, 0, 1) * unlocked
	local i = math.min(math.floor(x) + 1, unlocked)
	local step = math.min(math.floor((x - (i - 1)) * steps), steps - 1)
	if i == unlocked and step == steps - 1 then
		return 0
	end
	local progress = (step + 0.5) / steps
	if i == unlocked then
		progress *= progressIn(range, zones, i, lastIndex)
	end
	return rangeIn(progress, zones, i, lastIndex)
end

-- Range visée en choisissant directement le biome `i` : à `progress` de sa longueur, ou MAX pour le dernier débloqué
function LaneMath.aimZone(i: number, range: number, zones: { ZoneLike }, lastIndex: number, progress: number): number
	if i >= LaneMath.unlockedIndex(range, zones, lastIndex) then
		return 0
	end
	return rangeIn(progress, zones, math.max(i, 1), lastIndex)
end

return LaneMath
