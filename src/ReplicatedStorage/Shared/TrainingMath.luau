--!strict
-- Calculs de l'entraînement (doc 02 §11, doc 05 §7). Module pur, sans require.

export type StreakConfig = { Start: number, Step: number, StepSeconds: number, Max: number }
export type SlideConfig = { Friction: number, ArriveSpeed: number, SettleSeconds: number }
export type BubbleConfig = {
	Mult: number,
	Lifetime: number,
	Triple: { After: number, Mult: number, Lifetime: number },
}
export type ZoneLike = { Id: string, RangeRequired: number }

local TrainingMath = {}

-- Arrondi à 1 décimale : les séries (1,05 ; 1,1…) donnent des gains à virgule
function TrainingMath.round1(value: number): number
	return math.floor(value * 10 + 0.5) / 10
end

-- Multiplicateur de série après `elapsed` secondes d'entraînement continu
function TrainingMath.streak(elapsed: number, config: StreakConfig): number
	local steps = math.floor(math.max(elapsed, 0) / config.StepSeconds)
	return math.min(config.Max, math.floor((config.Start + steps * config.Step) * 100 + 0.5) / 100)
end

-- Range gagnée par un coup
function TrainingMath.gain(dummyGain: number, streak: number, boost: number): number
	return TrainingMath.round1(dummyGain * streak * boost)
end

-- Secondes d'entraînement que vaut une prise, selon la jauge `g` (Config/Launch.CatchRange)
function TrainingMath.catchSeconds(
	g: number,
	exceptional: boolean,
	powerMax: number,
	config: { Low: number, High: number, Exceptional: number }
): number
	if exceptional then
		return config.Exceptional
	end
	return config.Low + (config.High - config.Low) * math.clamp(g / powerMax, 0, 1)
end

-- Range de `seconds` secondes d'entraînement en début de série
function TrainingMath.worth(seconds: number, dummyGain: number, interval: number, bonus: number): number
	return math.floor(dummyGain * seconds / interval * bonus + 0.5)
end

-- Multiplicateur et durée de vie de la `serial`-ième bulle de la séance : une x3 après `After` x2
function TrainingMath.bubble(serial: number, config: BubbleConfig): (number, number)
	if serial % (config.Triple.After + 1) == 0 then
		return config.Triple.Mult, config.Triple.Lifetime
	end
	return config.Mult, config.Lifetime
end

-- Quel coup du set jouer (1 à perSet, en boucle)
function TrainingMath.strikeIndex(count: number, perSet: number): number
	return (count - 1) % perSet + 1
end

-- Glissade du mannequin sur son rail : vitesse donnée d'un coup au départ pour que le frottement le
-- laisse arriver à `distance` avec encore `ArriveSpeed` (v² = v_arrivée² + 2·frottement·distance)
function TrainingMath.slideKick(distance: number, config: SlideConfig): number
	return math.sqrt(config.ArriveSpeed ^ 2 + 2 * config.Friction * math.abs(distance))
end

-- Durée de la glissade jusqu'à la butée, plus la marge du rebond
function TrainingMath.slideSeconds(distance: number, config: SlideConfig): number
	local kick = TrainingMath.slideKick(distance, config)
	return (kick - config.ArriveSpeed) / config.Friction + config.SettleSeconds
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

-- Dernier seuil passé, seuil suivant, et le biome suivant, ouvert ou non. Après le dernier biome (nil), les paliers
-- continuent du même pas que les deux derniers : la barre n'est jamais « finie ».
local function bounds(range: number, zones: { ZoneLike }): (number, number, ZoneLike?)
	local nextZone = TrainingMath.nextZone(range, zones, #zones)
	local from, to = 0, 0
	if nextZone then
		to = nextZone.RangeRequired
		for _, zone in zones do
			if zone.RangeRequired <= range then
				from = zone.RangeRequired
			end
		end
	else
		from = zones[#zones].RangeRequired
		local ratio = from / zones[#zones - 1].RangeRequired
		to = from * ratio
		while to <= range do
			from, to = to, to * ratio
		end
	end
	return from, to, nextZone
end

-- Range gagnée depuis le dernier seuil, ce qu'il faut d'un seuil à l'autre, et le biome suivant
function TrainingMath.zoneProgress(range: number, zones: { ZoneLike }): (number, number, ZoneLike?)
	local from, to, nextZone = bounds(range, zones)
	return math.max(TrainingMath.round1(range - from), 0), to - from, nextZone
end

-- Barre de l'entraînement : toute la Range du joueur sur celle du biome suivant. Elle ne repart jamais de zéro : ce qu'il a
-- déjà gagné reste dedans quand il change de biome (demande de Chouaib, 27 déc.)
function TrainingMath.barProgress(range: number, zones: { ZoneLike }): (number, number, ZoneLike?)
	local _, to, nextZone = bounds(range, zones)
	return math.max(TrainingMath.round1(range), 0), to, nextZone
end

-- Dernier repère de `marks` (parts croissantes) franchi entre deux avancements : son rang, ou rien
function TrainingMath.passed(before: number, now: number, marks: { number }): number?
	for index = #marks, 1, -1 do
		if before < marks[index] and now >= marks[index] then
			return index
		end
	end
	return nil
end

return TrainingMath
