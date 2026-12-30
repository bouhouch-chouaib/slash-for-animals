--!strict
-- Events de saison (doc 13) : dates, étapes, et ce qui change dans le jeu pendant ce temps. Tout démarre et s'arrête à
-- l'heure, sans publication : SeasonService lit l'horloge avec Shared/SeasonMath et publie l'état en attributs du
-- Workspace. Avant l'heure, rien ne se voit. Dates en secondes Unix.

-- Height : hauteur voulue ; Solid : { largeur, hauteur, profondeur } d'un bloc invisible qui arrête le joueur
export type Prop = { Name: string, X: number, Z: number, Yaw: number, Height: number, Solid: { number }? }
-- Un stand de la place déplacé pendant l'event (dans Hub/Center), par le serveur ; Clear : les rochers du pied du mur
-- (Hub/WallFoot) à moins de cette distance de sa nouvelle place sont rangés
export type Move = { Name: string, X: number, Clear: number }
export type Path = {
	Points: { { number } }, -- X, Z : la courbe passe par eux
	Width: number,
	Step: number, -- longueur d'une dalle
	Height: number,
	Colors: { string }, -- une dalle sur deux
	Curb: { Width: number, Height: number, Colors: { string } },
	-- At : { distance depuis le début du chemin, côté (1 : falaise, -1 : lobby) }. Jamais entre le lobby et le Père Noël ou la machine
	Lamps: { Name: string, Height: number, Aside: number, At: { { number } } }?,
}
export type Season = {
	Id: string,
	StartsAt: number,
	Stages: { number }, -- début des étapes 2, 3… : ce qui sort plus tard
	EndsAt: number, -- fin du rendez-vous (le traîneau)…
	ClosesAt: number, -- …et de tout le reste : on finit d'échanger entre les deux
	Look: string, -- décor de fond du lobby (Config/WeatherDecor.ById)
	Music: string, -- musique hors événement (Config/Music.Tracks)
	Folder: string, -- ses modèles, sous ReplicatedStorage/Assets
	Props: { Prop }, -- posés dans le lobby
	Moves: { Move },
	Path: Path?, -- chemin de neige tassée, bordé de sucre d'orge
	-- Calendrier de la météo à la place du normal (Shared/WeatherMath). Offset : l'événement commence avec le cycle.
	-- nil : la météo de tous les jours continue
	Weather: { Cycle: number, Active: number, Offset: number, List: { string } }?,
}

local Season = {}

-- Quand deux saisons se recouvrent, celle qui a commencé en dernier prend la place de l'autre, qui revient ensuite
-- (Shared/SeasonMath.at). /season on et la clé en ligne forcent la première de la liste
Season.List = {
	{
		Id = "Christmas",
		StartsAt = 1_798_131_600, -- 24 déc. 2026, 18 h à Paris
		Stages = { 1_798_304_400 }, -- 26 déc. 2026, 18 h : les deux derniers animaux, la machine
		EndsAt = 1_799_625_600, -- 11 janv. 2027, 1 h
		ClosesAt = 1_799_798_400, -- 13 janv. 2027, 1 h
		Look = "Christmas",
		Music = "Snow",
		Folder = "Christmas",
		-- À gauche de la ligne de lancement : le Père Noël (Config/QuestGiver), la machine tournée vers la ligne, la vente
		-- décalée. À droite, après le Blade Shop : le grand sapin (doc 13 §4 ; la cinématique le rase : Sleigh.Tree)
		Props = {
			{ Name = "ChristmasTree", X = 88, Z = 16, Yaw = 0, Height = 40, Solid = { 10, 14, 10 } },
			{ Name = "NorthPoleMachine", X = -66, Z = 10, Yaw = 200, Height = 19.75, Solid = { 17, 14, 8 } },
			{ Name = "SellSnow", X = -86, Z = 0, Yaw = 180, Height = 9.65 },
		},
		Moves = { { Name = "SellStand", X = -86, Clear = 14 } },
		Path = {
			Points = {
				{ -29, 15 },
				{ -38, 19 },
				{ -50, 23 },
				{ -62, 27 },
				{ -74, 26 },
				{ -84, 18 },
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
				At = { { 3, 1 }, { 48, 1 }, { 57, -1 } },
			},
		},
		Weather = { Cycle = 900, Active = 180, Offset = 180, List = { "Sleigh" } },
	},
	-- Le Nouvel An met Noël en pause (doc 14 §1) : le portail du boss (Config/Boss.Portal) prend la place de la machine du
	-- pôle Nord, Kitsu revient avec les résolutions 2027 (Config/NewYear). Noël reprend à la fin, là où il en était
	{
		Id = "NewYear",
		StartsAt = 1_798_743_600, -- 31 déc. 2026, 20 h à Paris
		Stages = {},
		EndsAt = 1_798_887_600, -- 2 janv. 2027, midi
		ClosesAt = 1_798_887_600,
		Look = "NewYear",
		Music = "NewYear",
		Folder = "NewYear",
		Props = {},
		Moves = { { Name = "SellStand", X = -86, Clear = 14 } },
	},
} :: { Season }

-- Secours : clé de configuration en ligne (Creator Hub > Configs), « on », « off » ou « auto », sans republier
Season.Switch = "SeasonMode"

Season.ById = {} :: { [string]: Season }
for _, season in Season.List do
	Season.ById[season.Id] = season
end

return Season
