--!strict
-- Couleurs et éclairage de chaque biome (doc 03 §3, §5). Clé = Id de zone (Config/Zones) ou "Hub".
-- Uniquement des couleurs de la palette du doc 03 : en ajouter une ici exige de l'ajouter d'abord au doc.

export type LightingPreset = {
	ClockTime: number,
	GeographicLatitude: number?, -- 0 par défaut ; plus haut, le soleil vient de +Z et éclaire les façades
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
	Plateau: string?, -- dessus du plateau, s'il n'a pas la couleur du rebord
	CaveTrim: string, -- contour clair des grottes
	Lighting: LightingPreset,
}

local Biomes = {}

-- Réglages communs à tous les biomes (doc 03 §3)
-- Lumière plate comme le jeu de référence (mesuré sur ses captures, doc 03 §3) : pas d'ombres portées,
-- presque pas de lumière venue du ciel ; la couleur rendue reste proche de la couleur posée
Biomes.Common = {
	GlobalShadows = false,
	EnvironmentDiffuseScale = 0.2,
	EnvironmentSpecularScale = 0,
	SunRays = { Intensity = 0.08, Spread = 0.7 },
	DepthOfField = { FarIntensity = 0.6, FocusDistance = 5 }, -- désactivé en jeu, activé derrière les menus
	-- Ciel : « Sunny Day » (Creator Store, modèle gratuit 11025915253, sans script) : bleu profond et petits
	-- nuages blancs dessinés espacés, comme le jeu de référence (bleu mesuré teinte 210-214). Il tourne
	-- lentement autour de la verticale : les nuages défilent.
	Sky = {
		Skybox = {
			Bk = "rbxassetid://11038222884",
			Dn = "rbxassetid://11038224805",
			Ft = "rbxassetid://11038228455",
			Lf = "rbxassetid://11038231279",
			Rt = "rbxassetid://11038233575",
			Up = "rbxassetid://11038259353",
		},
		SunTexture = "rbxassetid://6679618752",
		SunAngularSize = 20,
		SpinDegreesPerSecond = 0.6,
	},
	TweenSeconds = 1.5, -- transition d'éclairage en entrant dans un biome
}

-- Couleurs des éléments construits du hub et des arches (doc 03 §2, §3, §5), calées sur les teintes
-- mesurées dans les captures de référence (bois, troncs, feuillages)
Biomes.Props = {
	Wood = "#B39A62",
	Ink = "#0B0E1A",
	WarmWhite = "#FFF8EC",
	Slash = "#FF6A2B", -- accent signature : bande de lancement, auvent du Blade Shop
	Energy = "#FFD23F", -- accent secondaire : liseré de la bande, cadres des classements, coffre
	SellRed = "#FF3B4E", -- auvent du stand de vente
	Stone = "#C9CED6", -- dalles du socle de mannequin, socles, rochers
	WoodDark = "#76461C", -- poteaux, cadres, troncs
	Metal = "#D8DEE9", -- lames exposées
	DarkMetal = "#2A2D3A", -- enclume, cerclages
	Leaf = "#36D016", -- feuillage des arbres ronds
	LeafDark = "#249E12", -- dessous des feuillages, buissons
	Blossom = "#A8359F", -- arbres en fleurs, fleurs
	Blue = "#2E9BFF", -- lignes des classements
	BlueDark = "#1F6FD1",
	Purple = "#A24BFF",
	Green = "#4CE05A",
	Money = "#3BE36B", -- sacs et pièces du stand de vente
}

Biomes.ById = {
	Hub = {
		Ground = { "#42FF2A", "#36EE20" },
		Wall = "#74534C",
		Grass = "#45E21A",
		CaveTrim = "#FFF8EC",
		Lighting = {
			ClockTime = 12.8,
			GeographicLatitude = 62, -- soleil face aux stands, adossés au mur avant
			Brightness = 2,
			-- Ambiance neutre, soleil blanc, aucun voile : les verts restent francs (mesures, doc 03 §3)
			Ambient = "#808080",
			OutdoorAmbient = "#808080",
			ColorShiftTop = "#FFFFFF",
			Atmosphere = { Density = 0.1, Haze = 0, Color = "#4FA8FF" },
			Bloom = { Intensity = 0.4, Size = 24, Threshold = 1.6 },
			ColorCorrection = { Saturation = 0.15, Contrast = 0.08, TintColor = "#FFFFFF" },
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
	Swamp = {
		Ground = { "#5E7F4A", "#527242" },
		Wall = "#7A6450",
		Grass = "#5E7F4A",
		CaveTrim = "#9DBF6E",
		Lighting = {
			ClockTime = 16.6,
			Brightness = 2.6,
			Ambient = "#66756A",
			OutdoorAmbient = "#A8BCA4",
			ColorShiftTop = "#E0E8C0",
			Atmosphere = { Density = 0.38, Haze = 2.2, Color = "#B8CCA8" },
			Bloom = { Intensity = 0.8, Size = 28, Threshold = 1.4 },
			ColorCorrection = { Saturation = 0.2, Contrast = 0.1, TintColor = "#EEF5E6" },
		},
	},
	Reef = {
		Ground = { "#FFE9B8", "#F2D79A" },
		Wall = "#4A7FA8",
		Grass = "#FFE9B8",
		CaveTrim = "#7FE3FF",
		Lighting = {
			ClockTime = 12,
			Brightness = 2.6,
			Ambient = "#4A6A8A",
			OutdoorAmbient = "#8AB8E0",
			ColorShiftTop = "#C8F0FF",
			Atmosphere = { Density = 0.42, Haze = 2.4, Color = "#7FC8F0" },
			Bloom = { Intensity = 0.8, Size = 28, Threshold = 1.4 },
			ColorCorrection = { Saturation = 0.25, Contrast = 0.08, TintColor = "#E0F4FF" },
		},
	},
	Volcano = {
		Ground = { "#5A5058", "#4A4048" },
		Wall = "#4A4450",
		Grass = "#6A6470",
		CaveTrim = "#FF6A2B",
		Lighting = {
			ClockTime = 15.5,
			Brightness = 2.4,
			Ambient = "#6A4A44",
			OutdoorAmbient = "#B08070",
			ColorShiftTop = "#FFB080",
			Atmosphere = { Density = 0.4, Haze = 2.4, Color = "#C87858" },
			Bloom = { Intensity = 1, Size = 30, Threshold = 1.3 },
			ColorCorrection = { Saturation = 0.25, Contrast = 0.14, TintColor = "#FFE6D6" },
		},
	},
	AncientRuins = {
		Ground = { "#8FB86A", "#7FA85C" },
		Wall = "#C9B48C",
		Grass = "#8FB86A",
		CaveTrim = "#E0CFA8",
		Lighting = {
			ClockTime = 15,
			Brightness = 2.8,
			Ambient = "#6A6A58",
			OutdoorAmbient = "#B0B090",
			ColorShiftTop = "#FFF0C0",
			Atmosphere = { Density = 0.3, Haze = 1.6, Color = "#E0E0B8" },
			Bloom = { Intensity = 0.7, Size = 26, Threshold = 1.5 },
			ColorCorrection = { Saturation = 0.25, Contrast = 0.08, TintColor = "#FFFBEA" },
		},
	},
	SkyPeaks = {
		Ground = { "#EAF4FF", "#DCE8FA" },
		Wall = "#A9B6DC",
		Grass = "#8FE6A0",
		CaveTrim = "#FFD23F",
		Lighting = {
			ClockTime = 10,
			Brightness = 3.2,
			Ambient = "#8A96C0",
			OutdoorAmbient = "#C8D4F0",
			ColorShiftTop = "#FFF0D0",
			Atmosphere = { Density = 0.3, Haze = 1.4, Color = "#D0E0FF" },
			Bloom = { Intensity = 0.8, Size = 26, Threshold = 1.4 },
			ColorCorrection = { Saturation = 0.2, Contrast = 0.05, TintColor = "#F4F8FF" },
		},
	},
	ShadowRealm = {
		Ground = { "#3A2D55", "#33264D" },
		Wall = "#4A3A6A",
		Grass = "#5A4A8E",
		CaveTrim = "#3FE8D0",
		Lighting = {
			ClockTime = 17.5,
			Brightness = 2.2,
			Ambient = "#6A5A90",
			OutdoorAmbient = "#9A88C8",
			ColorShiftTop = "#C8A0FF",
			Atmosphere = { Density = 0.42, Haze = 2.4, Color = "#8A70C0" },
			Bloom = { Intensity = 1.1, Size = 30, Threshold = 1.2 },
			ColorCorrection = { Saturation = 0.25, Contrast = 0.12, TintColor = "#F0E6FF" },
		},
	},
	Cosmos = {
		Ground = { "#C9CED6", "#B8BEC8" },
		Wall = "#2A2F6A",
		Grass = "#8E97A6",
		CaveTrim = "#7FE3FF",
		Lighting = {
			ClockTime = 22,
			Brightness = 2,
			Ambient = "#7078B0",
			OutdoorAmbient = "#A0A8E0",
			ColorShiftTop = "#C0D0FF",
			Atmosphere = { Density = 0.3, Haze = 1.2, Color = "#404890" },
			Bloom = { Intensity = 1.1, Size = 30, Threshold = 1.2 },
			ColorCorrection = { Saturation = 0.2, Contrast = 0.1, TintColor = "#EEF0FF" },
		},
	},
	Castle = {
		Ground = { "#7FD45A", "#70C44E" },
		Wall = "#8A93A6",
		Grass = "#5FB848",
		CaveTrim = "#FFD23F",
		Lighting = {
			ClockTime = 11,
			Brightness = 3,
			Ambient = "#5F6878",
			OutdoorAmbient = "#A0AEC4",
			ColorShiftTop = "#FFF4DC",
			Atmosphere = { Density = 0.26, Haze = 1.2, Color = "#CFE4FF" },
			Bloom = { Intensity = 0.6, Size = 24, Threshold = 1.6 },
			ColorCorrection = { Saturation = 0.26, Contrast = 0.08, TintColor = "#FFFFFF" },
		},
	},
	FeudalJapan = {
		Ground = { "#9FD68A", "#90C87C" },
		Wall = "#6E7F8C",
		Grass = "#7CC850",
		CaveTrim = "#E0452B",
		Lighting = {
			ClockTime = 16.8,
			Brightness = 2.8,
			Ambient = "#7A6470",
			OutdoorAmbient = "#C0A0B0",
			ColorShiftTop = "#FFD0D8",
			Atmosphere = { Density = 0.32, Haze = 1.6, Color = "#FFD6E0" },
			Bloom = { Intensity = 0.8, Size = 28, Threshold = 1.4 },
			ColorCorrection = { Saturation = 0.25, Contrast = 0.08, TintColor = "#FFF2F4" },
		},
	},
	PirateCove = {
		Ground = { "#B98A56", "#A87A48" },
		Wall = "#3E5668",
		Grass = "#3F8F6A",
		CaveTrim = "#FFA23C",
		Lighting = {
			ClockTime = 20,
			Brightness = 2.4,
			Ambient = "#A8A4B0",
			OutdoorAmbient = "#DCD2D0",
			ColorShiftTop = "#FFD9A8",
			Atmosphere = { Density = 0.32, Haze = 1.6, Color = "#2F6A80" },
			Bloom = { Intensity = 1, Size = 30, Threshold = 1.2 },
			ColorCorrection = { Saturation = 0.14, Contrast = 0.06, TintColor = "#FFF8F0" },
		},
	},
	CandyKingdom = {
		Ground = { "#FFB8DA", "#FFA6CF" },
		Wall = "#8A5238",
		Grass = "#FFF0F6",
		CaveTrim = "#7FE8C8",
		Lighting = {
			ClockTime = 13,
			Brightness = 2.6,
			Ambient = "#7A6A78",
			OutdoorAmbient = "#B8A4B4",
			ColorShiftTop = "#FFEAF4",
			Atmosphere = { Density = 0.26, Haze = 1.2, Color = "#FFD9EC" },
			Bloom = { Intensity = 0.6, Size = 24, Threshold = 1.6 },
			ColorCorrection = { Saturation = 0.2, Contrast = 0.06, TintColor = "#FFF8FC" },
		},
	},
	DinoValley = {
		Ground = { "#D9885A", "#CC7C50" },
		Wall = "#8A4A3A",
		Grass = "#9CC44A",
		CaveTrim = "#FFF0D2",
		Lighting = {
			ClockTime = 16.2,
			Brightness = 2.6,
			Ambient = "#7A6656",
			OutdoorAmbient = "#BCA088",
			ColorShiftTop = "#FFD9A0",
			Atmosphere = { Density = 0.34, Haze = 2, Color = "#FFCFA0" },
			Bloom = { Intensity = 0.7, Size = 26, Threshold = 1.5 },
			ColorCorrection = { Saturation = 0.2, Contrast = 0.08, TintColor = "#FFF6EA" },
		},
	},
	NeonCity = {
		Ground = { "#626AA2", "#565E94" },
		Wall = "#434C88",
		Grass = "#2FE6F5",
		Plateau = "#4A528C",
		CaveTrim = "#FF3FB4",
		Lighting = {
			ClockTime = 20.5,
			Brightness = 2.6,
			Ambient = "#C4C0DC",
			OutdoorAmbient = "#F0ECFF",
			ColorShiftTop = "#C8B8FF",
			Atmosphere = { Density = 0.32, Haze = 2, Color = "#8A4AC0" },
			Bloom = { Intensity = 1.2, Size = 34, Threshold = 0.95 },
			ColorCorrection = { Saturation = 0.08, Contrast = 0.03, TintColor = "#FFFAFF" },
		},
	},
	Inferno = {
		Ground = { "#8A5552", "#764648" },
		Wall = "#643443",
		Grass = "#FF7A1E",
		Plateau = "#573039",
		CaveTrim = "#FFD23F",
		Lighting = {
			ClockTime = 19.2,
			Brightness = 2.6,
			Ambient = "#C8B0AC",
			OutdoorAmbient = "#F4E0D8",
			ColorShiftTop = "#FFB080",
			Atmosphere = { Density = 0.42, Haze = 3.4, Color = "#FF1E2E" },
			Bloom = { Intensity = 1.1, Size = 32, Threshold = 1 },
			ColorCorrection = { Saturation = 0.02, Contrast = 0.05, TintColor = "#FFF2EA" },
		},
	},
	Paradise = {
		Ground = { "#FAF6F0", "#EFE8F6" },
		Wall = "#B4AEDC",
		Grass = "#FFCB3A",
		Plateau = "#F6F2FF",
		CaveTrim = "#FFE58A",
		Lighting = {
			ClockTime = 9.2,
			Brightness = 2.3,
			Ambient = "#A49CC0",
			OutdoorAmbient = "#C0BAD6",
			ColorShiftTop = "#FFE2A8",
			Atmosphere = { Density = 0.36, Haze = 2.4, Color = "#FFE6C0" },
			Bloom = { Intensity = 1.3, Size = 40, Threshold = 1.05 },
			ColorCorrection = { Saturation = 0.12, Contrast = 0.04, TintColor = "#FFFBF0" },
		},
	},
} :: { [string]: Biome }

return Biomes
