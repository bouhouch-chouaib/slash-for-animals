--!strict
-- Couleurs et éclairage de chaque biome (doc 03 §3, §5). Clé = Id de zone (Config/Zones) ou "Hub".
-- Uniquement des couleurs de la palette du doc 03 : en ajouter une ici exige de l'ajouter d'abord au doc.

export type LightingPreset = {
	ClockTime: number,
	Brightness: number,
	Ambient: string,
	OutdoorAmbient: string,
	ColorShiftTop: string,
	Atmosphere: { Density: number, Haze: number, Color: string },
	Bloom: { Intensity: number, Size: number, Threshold: number },
	ColorCorrection: { Saturation: number, Contrast: number, TintColor: string },
}

export type Biome = {
	Ground: { string }, -- 2 tons de bande (A, B)
	Wall: string, -- murs / falaises
	Grass: string, -- rebord d'herbe en haut des murs
	CaveTrim: string, -- contour clair des grottes
	Lighting: LightingPreset,
}

local Biomes = {}

-- Réglages communs à tous les biomes (doc 03 §3)
Biomes.Common = {
	GlobalShadows = true,
	EnvironmentDiffuseScale = 1,
	EnvironmentSpecularScale = 0.6,
	SunRays = { Intensity = 0.08, Spread = 0.7 },
	DepthOfField = { FarIntensity = 0.6, FocusDistance = 5 }, -- désactivé en jeu, activé derrière les menus
	TweenSeconds = 1.5, -- transition d'éclairage en entrant dans un biome
}

-- Couleurs des éléments construits du hub et des arches (doc 03 §2, §3, §5)
Biomes.Props = {
	Wood = "#C98A4B",
	Ink = "#0B0E1A",
	WarmWhite = "#FFF8EC",
	Slash = "#FF6A2B", -- accent signature : bande de lancement, auvent du Blade Shop
	Energy = "#FFD23F", -- accent secondaire : liseré de la bande, cadres des classements, coffre
	SellRed = "#FF3B4E", -- auvent du stand de vente
	Stone = "#C9CED6", -- dalles du socle de mannequin
}

Biomes.ById = {
	Hub = {
		Ground = { "#5BE14A", "#4FCF3F" },
		Wall = "#8A5A3C",
		Grass = "#5BE14A",
		CaveTrim = "#FFF8EC",
		Lighting = {
			ClockTime = 13,
			Brightness = 3,
			Ambient = "#5A6170",
			OutdoorAmbient = "#9AA6B8",
			ColorShiftTop = "#FFF2D6",
			Atmosphere = { Density = 0.25, Haze = 1, Color = "#C8E4FF" },
			Bloom = { Intensity = 0.6, Size = 24, Threshold = 1.6 },
			ColorCorrection = { Saturation = 0.25, Contrast = 0.08, TintColor = "#FFFFFF" },
		},
	},
	Meadow = {
		Ground = { "#6BEA4F", "#5DD944" },
		Wall = "#8A5A3C",
		Grass = "#6BEA4F",
		CaveTrim = "#FFF8EC",
		Lighting = {
			ClockTime = 12,
			Brightness = 3,
			Ambient = "#5A6170",
			OutdoorAmbient = "#9AA6B8",
			ColorShiftTop = "#FFF2D6",
			Atmosphere = { Density = 0.25, Haze = 1, Color = "#C8E4FF" },
			Bloom = { Intensity = 0.6, Size = 24, Threshold = 1.6 },
			ColorCorrection = { Saturation = 0.28, Contrast = 0.08, TintColor = "#FFFFFF" },
		},
	},
	Savanna = {
		Ground = { "#F2C14E", "#E6B03E" },
		Wall = "#C9783A",
		Grass = "#F2C14E",
		CaveTrim = "#F7D98B",
		Lighting = {
			ClockTime = 16.5,
			Brightness = 2.8,
			Ambient = "#6B5A4A",
			OutdoorAmbient = "#B89A7A",
			ColorShiftTop = "#FFD9A0",
			Atmosphere = { Density = 0.3, Haze = 1.5, Color = "#FFD9A8" },
			Bloom = { Intensity = 0.7, Size = 28, Threshold = 1.5 },
			ColorCorrection = { Saturation = 0.3, Contrast = 0.1, TintColor = "#FFF1DD" },
		},
	},
	Jungle = {
		Ground = { "#3FBF4A", "#33AA3E" },
		Wall = "#4E6B4A",
		Grass = "#3FBF4A",
		CaveTrim = "#6BEA4F",
		Lighting = {
			ClockTime = 14,
			Brightness = 2.4,
			Ambient = "#3E5A44",
			OutdoorAmbient = "#7FA58A",
			ColorShiftTop = "#E6FFD9",
			Atmosphere = { Density = 0.4, Haze = 2, Color = "#BFE8C2" },
			Bloom = { Intensity = 0.6, Size = 24, Threshold = 1.6 },
			ColorCorrection = { Saturation = 0.3, Contrast = 0.12, TintColor = "#F0FFF2" },
		},
	},
	Desert = {
		Ground = { "#F7D98B", "#EBC976" },
		Wall = "#D98C4A",
		Grass = "#F7D98B",
		CaveTrim = "#FFF8EC",
		Lighting = {
			ClockTime = 13,
			Brightness = 3.4,
			Ambient = "#7A6A50",
			OutdoorAmbient = "#CDB48C",
			ColorShiftTop = "#FFF0C8",
			Atmosphere = { Density = 0.2, Haze = 2.5, Color = "#FFE9C2" },
			Bloom = { Intensity = 0.8, Size = 30, Threshold = 1.4 },
			ColorCorrection = { Saturation = 0.2, Contrast = 0.1, TintColor = "#FFF6E6" },
		},
	},
	Tundra = {
		Ground = { "#EAF4FF", "#D6E8FA" },
		Wall = "#9FD3F5",
		Grass = "#EAF4FF",
		CaveTrim = "#FFF8EC",
		Lighting = {
			ClockTime = 10,
			Brightness = 2.6,
			Ambient = "#5A6A80",
			OutdoorAmbient = "#AFC4E0",
			ColorShiftTop = "#E8F3FF",
			Atmosphere = { Density = 0.35, Haze = 2, Color = "#DDEEFF" },
			Bloom = { Intensity = 0.7, Size = 28, Threshold = 1.5 },
			ColorCorrection = { Saturation = 0.15, Contrast = 0.06, TintColor = "#F2F8FF" },
		},
	},
} :: { [string]: Biome }

return Biomes
