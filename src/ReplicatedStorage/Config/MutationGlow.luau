--!strict
-- Vie des animaux mutés (doc 03 §2) : une lumière tourne autour d'eux et fait briller leurs briques comme
-- du métal poli, des étincelles en étoile sautent de leur corps, et de temps en temps un grand éclat.
-- Tailles en parts de la hauteur de l'animal. Joué par UI/MutationShine chez chaque joueur.

-- Image qui coule sur le corps, sous un calque qui garde les yeux, les bandes et le relief (Assets/RainbowSkins/<Id>,
-- fait par tools/stud/rainbow-skins.lua). Sans calque : la texture de la mutation `Base` et, si `Veil` est donné,
-- l'image en transparence par-dessus
export type Flow = {
	Image: string, -- dégradé ou motif qui boucle
	Tile: number, -- hauteur d'un motif complet, en hauteurs d'animal
	Seconds: number, -- temps pour qu'il avance d'un tour
	Base: string?,
	Veil: number?, -- transparence
	Tint: string?, -- couleur donnée à l'image
	Cycle: boolean?, -- sa couleur défile comme celle des lumières
}
-- Éclats de diamant qui tournent autour de lui (Assets/Effects/Diamond). Tailles et distances : parts de sa hauteur
export type Shards = {
	Count: number,
	Size: { number },
	Gap: number,
	Height: { number },
	TurnSeconds: number,
	Bob: number,
}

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
	Flow: Flow?,
	Shards: Shards?,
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
		Flow = { Image = "rbxassetid://138586552144845", Tile = 1, Seconds = 2 },
	},
	-- Taillé dans le diamant : des facettes glissent lentement sur lui, des éclats tournent autour
	Diamond = {
		Colors = { "#BFE9FF", "#FFFFFF", "#D9CCFF", "#A8F0FF" },
		CycleSeconds = 3,
		Lights = 2,
		Brightness = 4,
		TurnSeconds = 3.2,
		Reflect = 0.22,
		Sparkles = 26,
		FlashEvery = 0.45,
		Spark = { "#FFFFFF", "#A8ECFF", "#E3D6FF" },
		Flow = { Image = "rbxassetid://94561171063868", Tile = 0.8, Seconds = 14, Base = "Silver", Veil = 0.4 },
		Shards = { Count = 7, Size = { 0.09, 0.17 }, Gap = 0.16, Height = { 0.2, 1.05 }, TurnSeconds = 7, Bob = 0.06 },
	},
} :: { [string]: Glow }

-- « Sucre d'orge » (machine du pôle Nord) : des rayures qui coulent, par-dessus la mutation de l'animal. Il garde ses
-- lumières et ses éclats, et le blanc des rayures prend sa couleur (Tints)
MutationGlow.Candy = {
	Colors = { "#FFFFFF", "#FF5A6A" },
	CycleSeconds = 2.6,
	Lights = 1,
	Brightness = 2.4,
	TurnSeconds = 3,
	Reflect = 0.06,
	Sparkles = 10,
	FlashEvery = 1.4,
	Spark = { "#FFFFFF", "#FFB3BC" },
	Flow = { Image = "rbxassetid://86799068500512", Tile = 0.42, Seconds = 3.4, Veil = 0.18 },
} :: Glow
MutationGlow.CandyTints = {
	Silver = "#C9D6E8",
	Gold = "#FFD25A",
	Ruby = "#FF93A6",
	Diamond = "#A9E6FF",
} :: { [string]: string }

-- L'éclat d'un animal selon sa mutation, sucre d'orge ou non ; nil : aucun
local candied: { [string]: Glow } = {}
function MutationGlow.of(mutation: string?, candy: boolean?): Glow?
	local own = if mutation then MutationGlow.ById[mutation] else nil
	if not candy then
		return own
	end
	local id = mutation or "None"
	local made = candied[id]
	if not made then
		made = table.clone(own or MutationGlow.Candy)
		local flow = table.clone(MutationGlow.Candy.Flow :: Flow)
		flow.Tint = MutationGlow.CandyTints[id]
		flow.Cycle = id == "Rainbow"
		made.Flow = flow
		candied[id] = made
	end
	return made
end

-- Chemin de la lumière : près du corps, elle monte et descend en tournant
MutationGlow.Orbit = { Gap = 0.2, Height = 0.72, Bob = 0.3, Range = 0.85, MaxRange = 60 }
-- La lumière d'un grand animal porte plus loin et brûlerait ses couleurs : au-delà de From studs, sa force baisse
MutationGlow.Soften = { From = 4, Power = 0.7 }

-- Étincelles : petites étoiles semées à la surface du corps
MutationGlow.Sparkle = { Size = 0.18, Life = { 0.5, 1 }, Rise = 0.18, Spin = 120, Brightness = 4 }
-- Grand éclat : une étoile qui s'ouvre et se referme
MutationGlow.Flash = { Size = 0.9, Life = 0.55, Spin = 60, Brightness = 5 }

MutationGlow.SkinSize = 1.012 -- le calque (Flow), à peine plus grand que la pièce

-- Seuls les plus proches de la caméra sont éclairés ; les autres gardent leurs étincelles
MutationGlow.MaxLit = 8
MutationGlow.LightDistance = 110
MutationGlow.SparkDistance = 180 -- plus loin : plus rien (s'ajoute à sa hauteur)
MutationGlow.SortEvery = 0.4 -- secondes entre deux choix des plus proches

return MutationGlow
