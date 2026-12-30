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

-- Un rendez-vous à venir : début de l'event (étape 1) ou d'une étape. Key : « Christmas1 », « Christmas2 »…
export type Coming = { Key: string, At: number }

local SeasonMath = {}

local NONE: Moment = { Id = "", Stage = 0, NextStageAt = 0, Running = false, EndsAt = 0, ClosesAt = 0 }

-- Deux saisons qui se recouvrent : la dernière commencée passe devant, l'autre reprend ensuite (Noël et le Nouvel An)
function SeasonMath.at(now: number, list: { Season }): Moment
	local season: Season? = nil
	for _, entry in list do
		if now >= entry.StartsAt and now < entry.ClosesAt and (not season or entry.StartsAt > season.StartsAt) then
			season = entry
		end
	end
	if not season then
		return NONE
	end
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

-- Le prochain rendez-vous à annoncer (Config/Reminder) ; nil : il n'y en a plus
function SeasonMath.next(now: number, list: { Season }): Coming?
	local found: Coming? = nil
	for _, season in list do
		for stage = 1, #season.Stages + 1 do
			local at = if stage == 1 then season.StartsAt else season.Stages[stage - 1]
			if now < at and (not found or at < found.At) then
				found = { Key = season.Id .. stage, At = at }
			end
		end
	end
	return found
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
