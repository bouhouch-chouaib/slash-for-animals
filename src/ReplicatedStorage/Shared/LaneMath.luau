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

	local lower = zones[i].RangeRequired
	local upper = upperThreshold(zones, i, lastIndex)
	local progress
	if i == 1 then
		progress = j / upper -- linéaire, car T[1] = 0
	else
		progress = math.log(j / lower) / math.log(upper / lower)
	end
	progress = math.clamp(progress, 0, 1)

	local distance = layout.ZoneLength * (i - 1) + layout.EdgeMargin + progress * layout.UsableLength
	return { zoneIndex = i, progress = progress, distance = distance }
end

return LaneMath
