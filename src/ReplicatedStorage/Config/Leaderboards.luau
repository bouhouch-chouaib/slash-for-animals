--!strict
-- Classements du lobby (doc 02 §14) : ce que chaque panneau classe, et le rythme des mises à jour. Les panneaux sont
-- construits par WorldBuilder/HubBoards dans l'ordre de cette liste, de gauche à droite.

export type Board = {
	Id: string,
	Store: string, -- OrderedDataStore du classement mondial. Changer ce nom repart d'un classement vide
	Title: string, -- clés de Strings
	Detail: string,
	Format: "Money" | "Range" | "OneIn",
	Fill: string, -- couleur du bandeau (Theme.Gloss)
	Value: string, -- couleur des nombres
	Glow: string, -- rayons derrière le premier
}

local Leaderboards = {}

Leaderboards.Shown = 10 -- places affichées : 3 sur le podium, puis la liste
Leaderboards.Podium = 3
Leaderboards.Ranked = 100 -- places lues dans le classement mondial ; plus loin, un joueur voit « 100+ »
Leaderboards.Refresh = 120 -- enregistrement des joueurs présents et relecture du classement mondial (s)
Leaderboards.Live = 10 -- les joueurs présents, eux, sont reclassés toutes les … (s)
Leaderboards.Folder = "Leaderboards" -- dossier de ReplicatedStorage : un attribut JSON par panneau

Leaderboards.List = {
	{
		Id = "Cash",
		Store = "Leaderboard_Cash_v1",
		Title = "World.TopCash",
		Detail = "Board.Cash",
		Format = "Money",
		Fill = "#2BD94A",
		Value = "#3BE36B",
		Glow = "#3BE36B",
	},
	{
		Id = "Range",
		Store = "Leaderboard_Range_v1",
		Title = "World.TopRange",
		Detail = "Board.Range",
		Format = "Range",
		Fill = "#FF4D6D",
		Value = "#FF9FB6",
		Glow = "#FF4D6D",
	},
	{
		Id = "Catch",
		Store = "Leaderboard_Catch_v1",
		Title = "World.TopCatch",
		Detail = "Board.Catch",
		Format = "OneIn",
		Fill = "#8A3FFC",
		Value = "#E6CCFF",
		Glow = "#A24BFF",
	},
} :: { Board }

return Leaderboards
