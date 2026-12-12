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
	Atmosphere: { Density: number, Haze: number, Color: string, Offset: number? }, -- Offset 0 par défaut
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
-- Ombres portées douces, sur une ambiance claire et neutre (validé le 12 déc.) : les objets sont posés au
-- sol, les faces à l'ombre restent lisibles et la couleur rendue reste proche de la couleur posée
Biomes.Common = {
	GlobalShadows = true,
	ShadowSoftness = 0.25,
	EnvironmentDiffuseScale = 0.2,
	EnvironmentSpecularScale = 0.1,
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
	Leaf = "#33981E", -- feuillage des arbres ronds
	LeafDark = "#237317", -- dessous des feuillages, buissons
	Blossom = "#A8359F", -- arbres en fleurs, fleurs
	Blue = "#2E9BFF", -- lignes des classements
	BlueDark = "#1F6FD1",
	Purple = "#A24BFF",
	Green = "#4CE05A",
	Money = "#3BE36B", -- sacs et pièces du stand de vente
}

Biomes.ById = {
	Hub = {
		Ground = { "#3EBA2E", "#35AE26" },
		Wall = "#89625A",
		Grass = "#3EA522",
		CaveTrim = "#FFF8EC",
		Lighting = {
			ClockTime = 12.7,
			GeographicLatitude = 52, -- soleil face aux stands, adossés au mur avant
			Brightness = 2.5,
			-- Ambiance claire et neutre : les murs à l'ombre gardent leur brun. Le vert de l'herbe se règle par
			-- sa couleur de base, pas ici : au maximum, il sature et les plots disparaissent (doc 03 §3)
			Ambient = "#8E8A86",
			OutdoorAmbient = "#969492",
			ColorShiftTop = "#33230A",
			Atmosphere = { Density = 0.2, Haze = 0.4, Color = "#BFDFFF", Offset = 0.25 },
			Bloom = { Intensity = 0.35, Size = 24, Threshold = 1.5 },
			ColorCorrection = { Saturation = 0.08, Contrast = 0.08, TintColor = "#FFFDF8" },
		},
	},
	Meadow = {
		Ground = { "#6BEA4F", "#5DD944" },
		Wall = "#8A5A3C",
		Grass = "#6BEA4F",
		CaveTrim = "#FFF8EC",
		Lighting = {
			ClockTime = 12.6,
			GeographicLatitude = 42,
			Brightness = 2.4,
			Ambient = "#778090",
			OutdoorAmbient = "#9AA6B8",
			ColorShiftTop = "#33302B",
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
			ClockTime = 12.6,
			GeographicLatitude = 42,
			Brightness = 2.3,
			Ambient = "#8E7760",
			OutdoorAmbient = "#B89A7A",
			ColorShiftTop = "#332B20",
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
			ClockTime = 12.6,
			GeographicLatitude = 42,
			Brightness = 2.4,
			Ambient = "#5B7C64",
			OutdoorAmbient = "#7FA58A",
			ColorShiftTop = "#2E332B",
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
			ClockTime = 12.6,
			GeographicLatitude = 42,
			Brightness = 1.7,
			Ambient = "#9F8B6B",
			OutdoorAmbient = "#CDB48C",
			ColorShiftTop = "#333028",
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
			ClockTime = 12.6,
			GeographicLatitude = 42,
			Brightness = 1.35,
			Ambient = "#8093AB",
			OutdoorAmbient = "#AFC4E0",
			ColorShiftTop = "#2E3133",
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
			ClockTime = 12.6,
			GeographicLatitude = 42,
			Brightness = 2.4,
			Ambient = "#849584",
			OutdoorAmbient = "#A8BCA4",
			ColorShiftTop = "#2D2E26",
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
			ClockTime = 12.6,
			GeographicLatitude = 42,
			Brightness = 2.3,
			Ambient = "#678DB1",
			OutdoorAmbient = "#8AB8E0",
			ColorShiftTop = "#283033",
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
			ClockTime = 12.6,
			GeographicLatitude = 42,
			Brightness = 2.1,
			Ambient = "#8A8A71",
			OutdoorAmbient = "#B0B090",
			ColorShiftTop = "#333026",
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
			ClockTime = 12.6,
			GeographicLatitude = 42,
			Brightness = 1,
			Ambient = "#8F99B8",
			OutdoorAmbient = "#ACB6CE",
			ColorShiftTop = "#33302A",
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
			ClockTime = 12.6,
			GeographicLatitude = 42,
			Brightness = 2.6,
			Ambient = "#806FA9",
			OutdoorAmbient = "#9A88C8",
			ColorShiftTop = "#282033",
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
			ClockTime = 12.6,
			GeographicLatitude = 42,
			Brightness = 2.2,
			Ambient = "#7C889A",
			OutdoorAmbient = "#A0AEC4",
			ColorShiftTop = "#33312C",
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
			ClockTime = 12.6,
			GeographicLatitude = 42,
			Brightness = 2.1,
			Ambient = "#9A7F8D",
			OutdoorAmbient = "#C0A0B0",
			ColorShiftTop = "#735E61",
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
			ClockTime = 12.6,
			GeographicLatitude = 42,
			Brightness = 1.9,
			Ambient = "#968493",
			OutdoorAmbient = "#B8A4B4",
			ColorShiftTop = "#332F31",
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
			ClockTime = 12.6,
			GeographicLatitude = 42,
			Brightness = 2.3,
			Ambient = "#98806D",
			OutdoorAmbient = "#BCA088",
			ColorShiftTop = "#332B20",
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
		Ground = { "#6E3A3E", "#5C2C34" },
		Wall = "#4E2230",
		Grass = "#FF7A1E",
		Plateau = "#45222C",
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
			ClockTime = 12.6,
			GeographicLatitude = 42,
			Brightness = 1.1,
			Ambient = "#9C96B2",
			OutdoorAmbient = "#A9A4BC",
			ColorShiftTop = "#332D22",
			Atmosphere = { Density = 0.36, Haze = 2.4, Color = "#FFE6C0" },
			Bloom = { Intensity = 1.3, Size = 40, Threshold = 1.05 },
			ColorCorrection = { Saturation = 0.12, Contrast = 0.04, TintColor = "#FFFBF0" },
		},
	},
} :: { [string]: Biome }

return Biomes
