--!strict
-- Events de saison (doc 13) : dates, étapes, et ce qui change dans le jeu pendant ce temps. Tout démarre et s'arrête à
-- l'heure, sans publication : SeasonService lit l'horloge avec Shared/SeasonMath et publie l'état en attributs du
-- Workspace. Avant l'heure, rien ne se voit. Dates en secondes Unix.

-- Height : hauteur voulue ; Solid : { largeur, hauteur, profondeur } d'un bloc invisible qui arrête le joueur
export type Prop = { Name: string, X: number, Z: number, Yaw: number, Height: number, Solid: { number }? }
export type Path = {
	Points: { { number } }, -- X, Z : la courbe passe par eux
	Width: number,
	Step: number, -- longueur d'une dalle
	Height: number,
	Colors: { string }, -- une dalle sur deux
	Curb: { Width: number, Height: number, Colors: { string } },
	-- At : { distance depuis le début du chemin, côté (1 : falaise, -1 : lobby) }. Jamais entre le lobby et le Père Noël
	Lamps: { Name: string, Height: number, Aside: number, At: { { number } } },
}
export type Season = {
	Id: string,
	StartsAt: number,
	Stages: { number }, -- début des étapes 2, 3… : ce qui sort plus tard
	EndsAt: number, -- fin du rendez-vous (le traîneau)…
	ClosesAt: number, -- …et de tout le reste : on finit d'échanger entre les deux
	Look: string, -- décor de fond du lobby (Config/WeatherDecor.ById)
	Music: string, -- musique hors événement (Config/Music.Tracks)
	Props: { Prop }, -- posés dans le lobby (Assets/Christmas)
	Path: Path?, -- chemin de neige tassée, bordé de sucre d'orge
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
		-- À gauche du lobby, de la ligne de lancement au panneau « Events » (doc 13 §4). Le chalet : Config/QuestGiver
		Props = {
			{ Name = "ChristmasTree", X = -78, Z = 17, Yaw = 0, Height = 40, Solid = { 10, 14, 10 } },
			{ Name = "NorthPoleMachine", X = -102, Z = 10, Yaw = 180, Height = 19.75, Solid = { 17, 14, 8 } },
			{ Name = "SellSnow", X = -60, Z = 0, Yaw = 180, Height = 9.65 },
		},
		Path = {
			Points = {
				{ -29, 15 },
				{ -38, 19 },
				{ -50, 21 },
				{ -61, 24 },
				{ -70, 33 },
				{ -80, 37 },
				{ -91, 33 },
				{ -99, 23 },
			},
			Width = 7,
			Step = 3.4,
			Height = 0.22,
			Colors = { "#C9DDF2", "#B4CDEA" },
			Curb = { Width = 0.9, Height = 0.6, Colors = { "#E3263A", "#FFFFFF" } },
			Lamps = {
				Name = "CandyLamp",
				Height = 10.7,
				Aside = 5.6,
				At = { { 3, 1 }, { 23, 1 }, { 43, -1 }, { 60, -1 }, { 68, 1 } },
			},
		},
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
