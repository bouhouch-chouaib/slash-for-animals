--!strict
-- Vie des animaux mutés (doc 03 §2) : une lumière tourne autour d'eux et fait briller leurs briques comme
-- du métal poli, des étincelles en étoile sautent de leur corps, et de temps en temps un grand éclat.
-- Tailles en parts de la hauteur de l'animal. Joué par UI/MutationShine chez chaque joueur.

export type Glow = {
	Colors: { string }, -- une couleur fixe, ou plusieurs qui défilent
	CycleSeconds: number, -- temps pour passer par toutes les couleurs
	Lights: number, -- lumières qui tournent, réparties autour de lui
	Brightness: number,
	TurnSeconds: number, -- un tour
	Reflect: number, -- reflet du ciel sur les briques (0 à 1)
	Sparkles: number, -- étincelles par seconde
	FlashEvery: number, -- secondes entre deux grands éclats
	Spark: { string }, -- couleurs des étincelles
}

local MutationGlow = {}

MutationGlow.ById = {
	Silver = {
		Colors = { "#CFE4FF" },
		CycleSeconds = 1,
		Lights = 2,
		Brightness = 3.4,
		TurnSeconds = 2.8,
		Reflect = 0.2,
		Sparkles = 12,
		FlashEvery = 1.2,
		Spark = { "#FFFFFF", "#BFE0FF" },
	},
	Gold = {
		Colors = { "#FFB030" },
		CycleSeconds = 1,
		Lights = 2,
		Brightness = 8,
		TurnSeconds = 2.6,
		Reflect = 0.15,
		Sparkles = 14,
		FlashEvery = 1,
		Spark = { "#FFF8D0", "#FFD23F" },
	},
	Ruby = {
		Colors = { "#FF2A20" },
		CycleSeconds = 1,
		Lights = 2,
		Brightness = 10,
		TurnSeconds = 2.4,
		Reflect = 0.15,
		Sparkles = 16,
		FlashEvery = 0.8,
		Spark = { "#FFE3E8", "#FF4A6E" },
	},
	Rainbow = {
		Colors = { "#FF2A3A", "#FF8A10", "#FFE020", "#20E040", "#2080FF", "#A030FF" },
		CycleSeconds = 2.4,
		Lights = 2,
		Brightness = 9,
		TurnSeconds = 2.2,
		Reflect = 0.1,
		Sparkles = 22,
		FlashEvery = 0.6,
		Spark = { "#FF5A6A", "#FFD23F", "#6AF07A", "#5AB8FF", "#C07AFF" },
	},
} :: { [string]: Glow }

-- Chemin de la lumière : près du corps, elle monte et descend en tournant
MutationGlow.Orbit = { Gap = 0.2, Height = 0.72, Bob = 0.3, Range = 0.85, MaxRange = 60 }
-- La lumière d'un grand animal porte plus loin et brûlerait ses couleurs : au-delà de From studs, sa force baisse
MutationGlow.Soften = { From = 4, Power = 0.7 }

-- Étincelles : petites étoiles semées à la surface du corps
MutationGlow.Sparkle = { Size = 0.18, Life = { 0.5, 1 }, Rise = 0.18, Spin = 120, Brightness = 4 }
-- Grand éclat : une étoile qui s'ouvre et se referme
MutationGlow.Flash = { Size = 0.9, Life = 0.55, Spin = 60, Brightness = 5 }

-- Arc-en-ciel : un dégradé coule le long du corps, sous un calque qui garde les yeux, les bandes et le relief
-- (Assets/RainbowSkins/<Id>, fait par tools/stud/rainbow-skins.lua). Sans image ou sans calque : couleurs fixes
MutationGlow.Flow = {
	Image = "rbxassetid://138586552144845", -- dégradé vertical qui boucle
	Tile = 1, -- hauteur d'un arc-en-ciel complet, en hauteurs d'animal
	Seconds = 2, -- temps pour qu'il avance d'un tour
	Skin = 1.012, -- le calque, à peine plus grand que la pièce
}

-- Seuls les plus proches de la caméra sont éclairés ; les autres gardent leurs étincelles
MutationGlow.MaxLit = 8
MutationGlow.LightDistance = 110
MutationGlow.SparkDistance = 180 -- plus loin : plus rien (s'ajoute à sa hauteur)
MutationGlow.SortEvery = 0.4 -- secondes entre deux choix des plus proches

return MutationGlow
