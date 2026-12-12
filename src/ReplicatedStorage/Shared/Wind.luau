--!strict
-- Force du vent dans le temps (Config/World.Wind) : une brise constante et une rafale par tranche de
-- temps, à un moment au hasard. Calcul pur : la même heure donne toujours la même force, donc les
-- toiles, les herbes et les feuilles réagissent à la même rafale.

local Wind = {}

-- Rafale à l'instant `t` (secondes) : 0 = aucune, 1 = au plus fort. Elle monte et retombe en douceur.
function Wind.gust(t: number, cfg: any): number
	local slot = math.floor(t / cfg.GustEvery)
	-- Début dans la tranche : fraction « au hasard » tirée du numéro de la tranche
	local roll = (math.sin(slot * 12.9898 + 4.1414) * 43758.5453) % 1
	local start = roll * (cfg.GustEvery - cfg.GustSeconds)
	local progress = (t - slot * cfg.GustEvery - start) / cfg.GustSeconds
	if progress <= 0 or progress >= 1 then
		return 0
	end
	return math.sin(progress * math.pi) ^ 2
end

-- Force du vent à l'instant `t`, de Calm à 1
function Wind.strength(t: number, cfg: any): number
	return cfg.Calm + (1 - cfg.Calm) * Wind.gust(t, cfg)
end

-- Hauteur de la vague d'une toile. `along` : 0 au mur, 1 au bord avant ; `across` : studs le long du
-- mur. Nulle au mur : la toile y est accrochée.
function Wind.clothLift(along: number, across: number, t: number, strength: number, cloth: any): number
	return cloth.Lift * strength * along * math.sin(cloth.Speed * t - cloth.Ripple * along + cloth.Across * across)
end

return Wind
