--!strict
-- Quel event de saison à cette heure (doc 13). Module pur, sans require : Config/Season.List est passée en argument.
-- Le seul endroit qui compare des dates d'event.

type Season = {
	Id: string,
	StartsAt: number,
	Stages: { number },
	EndsAt: number,
	ClosesAt: number,
}
type Prop = { Name: string, X: number, Z: number, Yaw: number, Height: number, Solid: { number }? }
export type Moment = {
	Id: string, -- « » : aucun event
	Stage: number, -- étape en cours (1 dès le début ; 0 sans event)
	NextStageAt: number, -- début de l'étape suivante (0 : c'est la dernière)
	Running: boolean, -- le rendez-vous (traîneau) tourne encore
	EndsAt: number,
	ClosesAt: number,
}

local SeasonMath = {}

local NONE: Moment = { Id = "", Stage = 0, NextStageAt = 0, Running = false, EndsAt = 0, ClosesAt = 0 }

function SeasonMath.at(now: number, list: { Season }): Moment
	for _, season in list do
		if now >= season.StartsAt and now < season.ClosesAt then
			local stage, nextAt = 1, 0
			for index, at in season.Stages do
				if now >= at then
					stage = index + 1
				else
					nextAt = at
					break
				end
			end
			return {
				Id = season.Id,
				Stage = stage,
				NextStageAt = nextAt,
				Running = now < season.EndsAt,
				EndsAt = season.EndsAt,
				ClosesAt = season.ClosesAt,
			}
		end
	end
	return NONE
end

-- Un event en cours ou encore à venir : ses modèles se chargent d'avance, le premier passage ouvre l'event
function SeasonMath.expected(now: number, list: { Season }): boolean
	for _, season in list do
		if now < season.ClosesAt then
			return true
		end
	end
	return false
end

-- Un objet posé dans le lobby par l'event, d'après son nom
function SeasonMath.prop(season: { Props: { Prop } }?, name: string): Prop?
	for _, prop in if season then season.Props else {} do
		if prop.Name == name then
			return prop
		end
	end
	return nil
end

-- L'état voulu par « on » (essai, secours), quelle que soit la date. `stage` nil : la dernière étape
function SeasonMath.forced(season: Season, stage: number?): Moment
	local last = #season.Stages + 1
	return {
		Id = season.Id,
		Stage = math.clamp(math.floor(stage or last), 1, last),
		NextStageAt = 0,
		Running = true,
		EndsAt = season.EndsAt,
		ClosesAt = season.ClosesAt,
	}
end

return SeasonMath
