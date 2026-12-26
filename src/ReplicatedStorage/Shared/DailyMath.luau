--!strict
-- Calculs des récompenses du jour (Config/Daily) : quel jour de la série, déjà prise ou non. Module pur, partagé :
-- le serveur décide avec son heure, le client s'en sert seulement pour l'affichage.

export type State = {
	Day: number, -- jour UTC de la dernière récompense prise (0 : jamais)
	Streak: number, -- jours de suite, celui-là compris
}
export type View = {
	Ready: boolean, -- une récompense attend
	Streak: number, -- série, récompense d'aujourd'hui comprise (prise ou pas encore)
	Slot: number, -- case d'aujourd'hui, de 1 au nombre de jours
}

local DailyMath = {}

-- Où en est le joueur le jour `today` ? `days` : jours d'un tour ; `missed` : jours ratés pardonnés
function DailyMath.view(state: State, today: number, days: number, missed: number): View
	local streak = math.max(state.Streak, 1)
	-- `<` : l'horloge d'un autre serveur était un peu en avance. Jamais deux fois le même jour.
	local taken = state.Day > 0 and today <= state.Day
	if not taken then
		local kept = state.Day > 0 and today - state.Day <= 1 + missed
		streak = if kept then state.Streak + 1 else 1
	end
	return { Ready = not taken, Streak = streak, Slot = (streak - 1) % days + 1 }
end

-- Heure où éclot l'œuf posé à `now` : au prochain changement de jour, et jamais avant `least` secondes (Config/BaseEgg)
function DailyMath.eggReadyAt(now: number, daySeconds: number, least: number): number
	return math.max((math.floor(now / daySeconds) + 1) * daySeconds, now + least)
end

-- Une case du calendrier : « done » (prise), « today » (à prendre), « tomorrow » (la prochaine) ou « later »
function DailyMath.card(view: View, index: number): string
	if index < view.Slot then
		return "done"
	elseif index == view.Slot then
		return if view.Ready then "today" else "done"
	end
	return if not view.Ready and index == view.Slot + 1 then "tomorrow" else "later"
end

return DailyMath
