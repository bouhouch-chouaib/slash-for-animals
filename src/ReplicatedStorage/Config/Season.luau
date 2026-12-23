--!strict
-- Events de saison (doc 13) : dates, étapes, et ce qui change dans le jeu pendant ce temps. Tout démarre et s'arrête à
-- l'heure, sans publication : SeasonService lit l'horloge avec Shared/SeasonMath et publie l'état en attributs du
-- Workspace. Avant l'heure, rien ne se voit. Dates en secondes Unix.

export type Season = {
	Id: string,
	StartsAt: number,
	Stages: { number }, -- début des étapes 2, 3… : ce qui sort plus tard
	EndsAt: number, -- fin du rendez-vous (le traîneau)…
	ClosesAt: number, -- …et de tout le reste : on finit d'échanger entre les deux
	Look: string, -- décor de fond du lobby (Config/WeatherDecor.ById)
	Music: string, -- musique hors événement (Config/Music.Tracks)
	Props: { { Name: string, X: number, Z: number, Yaw: number, Height: number } }, -- posés dans le lobby (Assets/Christmas)
	-- Calendrier de la météo à la place du normal (Shared/WeatherMath). Offset : l'événement commence avec le cycle
	Weather: { Cycle: number, Active: number, Offset: number, List: { string } },
}

local Season = {}

Season.List = {
	{
		Id = "Christmas",
		StartsAt = 1_798_131_600, -- 24 déc. 2026, 18 h à Paris
		Stages = { 1_798_304_400 }, -- 26 déc. 2026, 18 h : les deux derniers animaux, la machine
		EndsAt = 1_799_625_600, -- 11 janv. 2027, 1 h
		ClosesAt = 1_799_798_400, -- 13 janv. 2027, 1 h
		Look = "Christmas",
		Music = "Snow",
		Props = { { Name = "ChristmasTree", X = -78, Z = 17, Yaw = 0, Height = 40 } },
		Weather = { Cycle = 900, Active = 180, Offset = 180, List = { "Sleigh" } },
	},
} :: { Season }

-- Secours : clé de configuration en ligne (Creator Hub > Configs), « on », « off » ou « auto », sans republier
Season.Switch = "SeasonMode"

Season.ById = {} :: { [string]: Season }
for _, season in Season.List do
	Season.ById[season.Id] = season
end

return Season
