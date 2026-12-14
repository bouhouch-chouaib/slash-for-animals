--!strict
-- L'animal chez lui (doc 07 §C2) : à la fin de l'éclosion, un court aperçu de l'animal dans la nature de son
-- biome (poule dans sa prairie, lion dans sa savane…). Petit décor construit chez le joueur, loin au-dessus du
-- couloir, avec les modèles et les couleurs du biome (Config/World.Lane.Props, Config/Biomes). L'éclairage reste
-- celui du biome où il vient d'être capturé. Mesures dans le repère de la scène : l'animal arrive au centre, la
-- caméra est devant lui (+Z), le décor derrière ; en studs, × l'échelle de la scène.

export type Motes = {
	Colors: { string },
	Count: number,
	Size: number,
	Fall: number, -- studs par seconde vers le bas (négatif : elles montent)
	Drift: number, -- et sur le côté
}
export type Place = {
	Near: { string }?, -- plantes proches (défaut : celles du sol du couloir)
	Far: { string }?, -- arbres (défaut : ceux des terrasses du couloir)
	Landmark: string?, -- repère au loin (défaut : celui du couloir) ; "" : aucun
	LandmarkScale: number?,
	LandmarkAt: { number }?, -- { côté, loin }
	Dense: number?, -- nombre d'arbres × …
	Motes: Motes?, -- ce qui flotte dans l'air
}

local Nature = {}

Nature.Folder = "Nature" -- modèles copiés par NatureService sous ReplicatedStorage/Assets
Nature.Height = 1500 -- altitude de la scène : loin de tout volume de biome, la lumière ne change pas
Nature.Seed = 41

-- La scène grandit avec l'animal ; les plantes moins vite : un géant reste un géant à côté des arbres
Nature.Scale = { Height = 6, Power = 1, PropPower = 0.6 }
-- Au-delà de cette taille (studs), la scène entière est une maquette réduite, animal compris : l'image est la même,
-- mais un géant de 100 studs ne demande pas un décor plus grand que ce que Roblox sait dessiner
Nature.MaxReach = 30

Nature.Ground = { Size = 420, Thick = 6, Patches = 16, PatchSize = { 9, 26 }, PatchArea = 75 }
-- Collines en marches, tout autour du fond : elles cachent le bord du sol
Nature.Hills = {
	Count = 11,
	Distance = { 100, 128 },
	Spread = 150,
	Width = { 46, 78 },
	Steps = 3,
	StepHeight = 4.2,
	Shrink = 0.72,
	Depth = 0.5,
}

-- Plantes proches : sur les côtés et derrière, jamais devant l'animal ni dans son chemin
Nature.Near = { Count = 13, Side = { 9, 27 }, Back = { 3, 28 }, Scale = 0.95 }
-- Deux touffes tout devant, dans les coins de l'image
Nature.Front = { Side = 8, Ahead = 2.5, Scale = 0.6 }
Nature.Far = { Count = 16, Side = { -62, 62 }, Back = { 26, 66 }, Gap = 9, Scale = 1.25 }
Nature.Landmark = { At = { 26, 66 }, Scale = 1.15, Clear = 11 } -- Clear : pas d'arbre devant lui
Nature.Jitter = 0.18

-- Il arrive en marchant d'un côté, s'arrête au centre et regarde la caméra
Nature.Walk = {
	From = { -1.5, -0.7 }, -- départ : côté et profondeur, × la taille de l'animal
	Speed = 1.05, -- × sa taille par seconde
	TurnSeconds = 0.45,
	Face = 24, -- il s'arrête tourné d'autant vers la caméra (degrés ; 0 : de face)
}

-- Caméra basse, face à lui, qui avance doucement ; en parts de sa taille (la plus grande de sa hauteur et de
-- LongShare × sa longueur)
Nature.Camera = { Back = 2.35, Side = 0.5, Eye = 0.62, Look = 0.56, LongShare = 0.7, Dolly = 0.86, Seconds = 7 }

Nature.Sway = { Degrees = 2.4, Seconds = 3.2 } -- les plantes bougent dans le vent
Nature.MotesArea = { Side = 20, Up = 14, Back = 24, Ahead = 8 }

Nature.Motes = { Colors = { "#FFF8EC", "#FFD23F" }, Count = 16, Size = 0.16, Fall = -0.35, Drift = 0.9 } :: Motes

Nature.ById = {
	Meadow = {
		Near = { "FlowerPatch", "FlowerPatch", "Bush", "Rock", "Fence" },
		LandmarkAt = { 32, 64 },
		Motes = { Colors = { "#FFF8EC", "#FFB8DA", "#FFD23F" }, Count = 18, Size = 0.2, Fall = 0.5, Drift = 1.2 },
	},
	Savanna = {
		Near = { "TallGrass", "TallGrass", "TallGrass", "DryBush", "SavannaRock", "TermiteMound" },
		Far = { "Acacia" },
		Dense = 0.7,
		LandmarkAt = { -34, 56 },
	},
	Jungle = {
		Near = { "Fern", "Fern", "GiantFlower", "Mushroom", "MossRock" },
		Landmark = "", -- la cascade est faite pour une falaise
		Dense = 1.6,
		Motes = { Colors = { "#4CE05A", "#FFD23F" }, Count = 16, Size = 0.18, Fall = 0.4, Drift = 0.7 },
	},
	Desert = {
		Dense = 0.6,
		Far = { "Cactus", "DesertPalm", "Cactus" },
		LandmarkScale = 1,
		Motes = { Colors = { "#FFE9B8", "#F7D98B" }, Count = 22, Size = 0.13, Fall = 0.15, Drift = 3 },
	},
	Tundra = {
		Near = { "SnowRock", "IceSpikes", "SnowRock" },
		Far = { "SnowPine" },
		Motes = { Colors = { "#FFFFFF" }, Count = 40, Size = 0.2, Fall = 2.2, Drift = 0.8 },
	},
} :: { [string]: Place }

return Nature
