--!strict
-- Images de l'UI (doc 04 §3). Tant qu'un Id est vide, l'icône est dessinée par code (UI/Icons) ;
-- y mettre un « rbxassetid://… » la remplace par l'image, sans toucher au reste.
-- Images : registre Check-UI Clean Roblox (licence MIT), repris par le kit Stud UI Clean Roblox
-- https://github.com/TemporaryLooker22/Stud-UI-Clean-Roblox

local Icons = {}

Icons.Images = {
	Shop = "rbxassetid://118530114512540", -- panier rouge
	BladeShop = "rbxassetid://115124820780410", -- épée (bandeau du Blade Shop)
	Index = "rbxassetid://116366045684496", -- livre bleu
	Animals = "rbxassetid://133801403773046", -- patte brune
	Settings = "rbxassetid://75107759162473", -- engrenage
	Range = "rbxassetid://102422093979712", -- cible
	Cash = "rbxassetid://88694661500877", -- billets
	Tap = "rbxassetid://106117290251569", -- main qui appuie (bulle x2), dessinée par tools/ui/tap_hand.py
	GoldRange = "rbxassetid://100052184065891", -- cible dorée (lots et pass de la boutique)
	GoldCash = "rbxassetid://89267825858001", -- billets dorés
	Robux = "rbxassetid://132619664297815", -- prix en Robux
	Clover = "rbxassetid://83040598127035", -- Lucky Slash
	Dice = "rbxassetid://103321276944691", -- dé blanc, teinté selon le dé vendu
	GoldDice = "rbxassetid://83647098855862",
	Like = "rbxassetid://88166433936088", -- étapes du coffre gratuit, à plat (2D), dessinées par tools/ui/chest_steps.py
	Invite = "rbxassetid://114053130651582",
	Flame = "rbxassetid://82156305353214", -- flamme du jour, dessinée par tools/ui/flame_icon.py
	Egg = "rbxassetid://131514116003652", -- œuf promis par un coffre, même fichier
	-- Coffres de Kitsu et coffre gratuit, fermés puis ouverts (modèles de tools/stud/chests.py), et Kitsu lui-même
	ChestFree = "rbxassetid://125468986018752",
	ChestWood = "rbxassetid://110667169177339",
	ChestSilver = "rbxassetid://81380536897842",
	ChestGold = "rbxassetid://85708210111766",
	ChestDragon = "rbxassetid://123577688159479",
	OpenFree = "rbxassetid://72780471530928",
	OpenWood = "rbxassetid://140128593426621",
	OpenSilver = "rbxassetid://89198955772465",
	OpenGold = "rbxassetid://85937973464809",
	OpenDragon = "rbxassetid://127854569334300",
	Kitsu = "rbxassetid://135502349945811",
	-- Plateforme, dessinées par tools/ui/launch_icons.py (modes : silhouettes blanches, teintées par le code)
	GaugeStar = "rbxassetid://82585420832224",
	GaugeBamboo = "rbxassetid://85515915960237", -- la suite de la jauge : tools/ui/gauge_bamboo.py
	GaugeBlade = "rbxassetid://113990282110903",
	GaugeLeaf = "rbxassetid://122075157398278",
	GaugeCut = "rbxassetid://128996861681981",
	GaugeSlash = "rbxassetid://133230184117392",
	GaugeRays = "rbxassetid://130990485022981",
	ModeThrow = "rbxassetid://134985583776574",
	ModeSniper = "rbxassetid://74766851620268",
	-- Événements météo (Config/Weather)
	WeatherSnow = "rbxassetid://93936725346195",
	WeatherMeteors = "rbxassetid://123095071875568",
	WeatherSleigh = "rbxassetid://99685403856845", -- tools/ui/christmas_icons.py
	Candy = "rbxassetid://85103870571317", -- sucre d'orge, même fichier
	IndexChristmas = "rbxassetid://80752308758514", -- mini-décor de la rangée Noël : tools/ui/biome_dioramas.py
	TrailChristmas = "rbxassetid://130653400216641", -- traînée de Noël : tools/ui/trail_sprites.py
} :: { [string]: string }

-- Planches de l'Index (doc 04 §4.3), dans l'ordre de Config/Zones : mini-décors des biomes et traînées de récompense.
-- Dessinées par tools/ui (biome_dioramas.py puis index_images.py ; trail_sprites.py). Cell : taille d'une case, en pixels de l'image
export type Sheet = { Images: { string }, Columns: number, Rows: number, Cell: Vector2 }

Icons.Sheets = {
	Biomes = {
		Images = { "rbxassetid://97324355941614", "rbxassetid://120504050493194" },
		Columns = 4,
		Rows = 3,
		Cell = Vector2.new(256, 341),
	},
	Trails = {
		Images = { "rbxassetid://131642096227547" },
		Columns = 5,
		Rows = 5,
		Cell = Vector2.new(204, 204),
	},
} :: { [string]: Sheet }

return Icons
