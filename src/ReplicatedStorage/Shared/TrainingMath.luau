--!strict
-- Calculs de l'entraînement (doc 02 §11, doc 05 §7). Module pur, sans require.

export type StreakConfig = { Start: number, Step: number, StepSeconds: number, Max: number }
export type BubbleConfig = { MeanInterval: number, IntervalSpread: number }
export type ZoneLike = { Id: string, RangeRequired: number }

local TrainingMath = {}

-- Arrondi à 1 décimale : les séries (1,1 ; 1,2…) donnent des gains à virgule
function TrainingMath.round1(value: number): number
	return math.floor(value * 10 + 0.5) / 10
end

-- Multiplicateur de série après `elapsed` secondes d'entraînement continu
function TrainingMath.streak(elapsed: number, config: StreakConfig): number
	local steps = math.floor(math.max(elapsed, 0) / config.StepSeconds)
	return math.min(config.Max, TrainingMath.round1(config.Start + steps * config.Step))
end

-- Range gagnée par un coup
function TrainingMath.gain(dummyGain: number, streak: number, boost: number): number
	return TrainingMath.round1(dummyGain * streak * boost)
end

-- Quel coup du set jouer (1 à perSet, en boucle)
function TrainingMath.strikeIndex(count: number, perSet: number): number
	return (count - 1) % perSet + 1
end

-- Délai avant la prochaine bulle, pour un tirage u entre 0 et 1 : moyenne × (1 ± spread)
function TrainingMath.bubbleDelay(u: number, config: BubbleConfig): number
	return config.MeanInterval * (1 + (2 * math.clamp(u, 0, 1) - 1) * config.IntervalSpread)
end

-- Prochain biome à débloquer parmi les zones jouables (nil si le dernier est atteint)
function TrainingMath.nextZone(range: number, zones: { ZoneLike }, lastIndex: number): ZoneLike?
	for index = 1, lastIndex do
		local zone = zones[index]
		if zone.RangeRequired > range then
			return zone
		end
	end
	return nil
end

return TrainingMath
