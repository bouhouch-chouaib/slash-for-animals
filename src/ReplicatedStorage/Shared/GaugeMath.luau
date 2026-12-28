--!strict
-- Curseur de la jauge 0–25 (doc 02 §4.2). Module pur, sans require : le serveur s'en sert pour
-- calculer la valeur à l'heure du clic, le client pour afficher le même mouvement.
-- La barre est parcourue à vitesse constante de 0 à 20 (partie large), puis plus vite de 20 à 25
-- (zone EXCEPTIONNELLE, étroite), et le curseur revient par le même chemin.

export type Config = {
	Max: number,
	PowerMax: number,
	SweepTime: number,
	ExceptionalWidth: number,
	ExceptionalSpeed: number,
}

local GaugeMath = {}

-- Durée de la partie 0 → 20, de la partie 20 → 25, et d'un aller simple
function GaugeMath.timings(cfg: Config): (number, number, number)
	local normal = cfg.SweepTime * (1 - cfg.ExceptionalWidth)
	local exceptional = cfg.SweepTime * cfg.ExceptionalWidth / cfg.ExceptionalSpeed
	return normal, exceptional, normal + exceptional
end

-- Position du curseur sur la barre (0 = gauche, 1 = droite) après `elapsed` secondes
function GaugeMath.positionAt(elapsed: number, cfg: Config): number
	local normal, exceptional, oneWay = GaugeMath.timings(cfg)
	local t = math.max(elapsed, 0) % (2 * oneWay)
	if t > oneWay then
		t = 2 * oneWay - t -- retour
	end
	local wide = 1 - cfg.ExceptionalWidth
	if t <= normal then
		return t / normal * wide
	end
	return wide + (t - normal) / exceptional * cfg.ExceptionalWidth
end

-- Valeur de jauge (0 à Max) pour une position sur la barre
function GaugeMath.valueAt(position: number, cfg: Config): number
	local wide = 1 - cfg.ExceptionalWidth
	local x = math.clamp(position, 0, 1)
	if x <= wide then
		return x / wide * cfg.PowerMax
	end
	return cfg.PowerMax + (x - wide) / cfg.ExceptionalWidth * (cfg.Max - cfg.PowerMax)
end

-- Position sur la barre pour une valeur de jauge (graduations)
function GaugeMath.positionOf(value: number, cfg: Config): number
	local wide = 1 - cfg.ExceptionalWidth
	local v = math.clamp(value, 0, cfg.Max)
	if v <= cfg.PowerMax then
		return v / cfg.PowerMax * wide
	end
	return wide + (v - cfg.PowerMax) / (cfg.Max - cfg.PowerMax) * cfg.ExceptionalWidth
end

-- Valeur lue après `elapsed` secondes
function GaugeMath.read(elapsed: number, cfg: Config): number
	return GaugeMath.valueAt(GaugeMath.positionAt(elapsed, cfg), cfg)
end

-- Heure de l'appui retenue par le serveur : celle de l'image que le joueur avait sous les yeux (`shownAt`, heure serveur,
-- envoyée par son client), pour qu'il obtienne la valeur qu'il a vue. Absente, dans le futur ou trop vieille, on garde
-- l'estimation : l'heure de réception moins le trajet (`travel`)
function GaugeMath.pressTime(
	shownAt: any,
	now: number,
	travel: number,
	cfg: { MaxPressAge: number, ClockSlack: number }
): number
	-- NaN échoue aux deux comparaisons
	if type(shownAt) == "number" and shownAt >= now - cfg.MaxPressAge and shownAt <= now + cfg.ClockSlack then
		return shownAt
	end
	return now - travel
end

function GaugeMath.isExceptional(value: number, cfg: Config): boolean
	return value > cfg.PowerMax
end

-- Palier du spectacle (1 à cfg.Count, Config/Launch.ShowTiers) : celui de la lame (`order`, de 1 à 25), un de moins si la
-- jauge est faible, un de plus si elle est EXCEPTIONNELLE
function GaugeMath.showTier(
	value: number,
	order: number,
	cfg: { Blades: number, Weak: number, Count: number },
	gauge: Config
): number
	local tier = math.ceil(order / cfg.Blades)
	if GaugeMath.isExceptional(value, gauge) then
		tier += 1
	elseif value < cfg.Weak then
		tier -= 1
	end
	return math.clamp(tier, 1, cfg.Count)
end

-- Part du temps passée dans la zone EXCEPTIONNELLE (chance de la toucher en cliquant au hasard)
function GaugeMath.exceptionalShare(cfg: Config): number
	local _, exceptional, oneWay = GaugeMath.timings(cfg)
	return exceptional / oneWay
end

return GaugeMath
