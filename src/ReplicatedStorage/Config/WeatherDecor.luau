--!strict
-- Ce que chaque événement météo change à l'image (doc 03 §3, doc 02 §14) : ciel, lumière, sol et arbres du lobby,
-- objets posés, particules, météores, sons. Joué par WeatherController et WeatherScene, chez le client seulement : la
-- place n'est jamais modifiée. Les modèles sont ceux des biomes (ServerStorage/Assets/Props), copiés par WeatherService.
-- Ciels et particules dessinés par tools/vfx/weather_skies.py et weather_particles.py.

export type Asset = { Biome: string, Name: string }
export type Swap = { Biome: string, Name: string, Share: number, Scale: number } -- Share : poids du tirage
export type Item = { Biome: string, Name: string, X: number, Z: number, Yaw: number, Scale: number, Glow: boolean? }
export type Fall = {
	Texture: string,
	Colors: { string },
	Rate: number,
	Size: { number }, -- { min, max } (studs)
	Life: number,
	Speed: { number }, -- vers le bas ; négatif : monte
	Wind: Vector3,
	Glow: number, -- LightEmission
}
export type Look = {
	Skybox: { [string]: string }?, -- nil : le ciel du jour reste
	-- Ambiance posée par-dessus l'éclairage du biome : tout dans le lobby, plus légère dans le couloir
	Light: { Hub: { [string]: any }, Lane: { [string]: any } },
	Flash: string, -- éclair du changement de ciel
	Paint: { Light: string, Dark: string }, -- la verdure du lobby prend ces deux tons
	Trees: { [string]: { Swap } }, -- modèle du lobby → ce qui le remplace (poids ; Name = "" : laissé tel quel)
	Items: { Item },
	Falls: { Fall },
	FallsInHub: boolean?, -- il ne tombe quelque chose que dans le lobby
	Meteors: boolean?,
	Start: string?, -- sons (Config/SoundCues) ; un décor de saison n'en a pas
	Loop: string?,
}

local WeatherDecor = {}

WeatherDecor.Folder = "Weather" -- modèles copiés sous ReplicatedStorage/Assets
WeatherDecor.FlashSeconds = { In = 0.3, Out = 1.1 }
WeatherDecor.LightSeconds = 2
WeatherDecor.Spin = 0.15 -- rotation du ciel (degrés par seconde), plus lente que de jour

-- Le lobby change de couleur en s'éloignant de la bande de lancement
WeatherDecor.Wave = {
	From = vector.create(0, 15, 0),
	Speed = 130, -- studs par seconde
	PerFrame = 160, -- pièces repeintes ou posées au plus par image
}
-- Pièces repeintes : la verdure seulement (teinte et saturation), rangée du ton le plus sombre au plus clair
WeatherDecor.Green = { Hue = { 0.2, 0.45 }, Saturation = 0.4, Value = { 0.45, 0.8 } }
-- Dossiers de Workspace dont la verdure est repeinte
WeatherDecor.Roots = {
	"Hub/Ground",
	"Hub/Cliffs",
	"Hub/GrassTiles",
	"Hub/GrassDrips",
	"Hub/Vines",
	"Hub/LawnTufts",
	"Hub/Heights",
	"Hub/WallFoot",
	"Lane/Zone_01_Meadow",
}
WeatherDecor.TreeRoots = { "Hub/Heights", "Lane/Zone_01_Meadow/Props" } -- dossiers dont les arbres sont échangés

WeatherDecor.FallArea = { Size = vector.create(90, 1, 90), Up = 34, Ahead = 24 } -- autour de la caméra

-- Météores : ils tombent autour de la caméra et éclatent au sol
WeatherDecor.Meteor = {
	Every = { 0.5, 1.6 }, -- secondes entre deux
	Distance = { 45, 230 }, -- de la caméra
	Spread = 80, -- degrés de chaque côté du regard
	Height = 190, -- d'où ils partent, au-dessus du sol
	Slant = vector.create(95, 0, -50), -- ils arrivent de ce côté
	Seconds = { 1.1, 1.6 },
	Size = { 3, 6.5 },
	Rock = "#3B2A55",
	Fire = { "#FFF0C0", "#FF9A3C", "#F2483C" },
	Crater = { Seconds = 5, Width = 2.6, Color = "#2A1838", Hot = "#FF8A3C" },
	Debris = { Count = 7, Speed = { 22, 42 }, Size = 0.28, Seconds = 0.9 },
	Near = 110, -- plus loin, il tombe sans bruit
	Max = 7, -- en même temps
}

WeatherDecor.ById = {
	Snow = {
		Skybox = {
			Ft = "rbxassetid://140232482629567",
			Lf = "rbxassetid://94016542309653",
			Bk = "rbxassetid://103179329069890",
			Rt = "rbxassetid://92826751148126",
			Up = "rbxassetid://91207688114030",
			Dn = "rbxassetid://135885136954484",
		},
		Light = {
			Hub = {
				Lighting = {
					ClockTime = 13.6,
					Brightness = 1.55,
					Ambient = "#8C98AC",
					OutdoorAmbient = "#98A6BC",
					ColorShift_Top = "#101C30",
				},
				Atmosphere = { Density = 0.3, Haze = 1.4, Color = "#DDEBFA", Offset = 0.1 },
				ColorCorrectionEffect = { Saturation = 0.06, Contrast = 0.1, TintColor = "#F4F9FF" },
			},
			Lane = {
				Atmosphere = { Density = 0.3, Haze = 1.4, Color = "#DDEBFA", Offset = 0.1 },
			},
		},
		Flash = "#FFFFFF",
		Paint = { Light = "#D3E1F0", Dark = "#A9C4E2" },
		Trees = {
			RoundTree = { { Biome = "Tundra", Name = "SnowPine", Share = 1, Scale = 1.15 } },
			BlossomTree = { { Biome = "Tundra", Name = "SnowPine", Share = 1, Scale = 1.3 } },
			Bush = {
				{ Biome = "Tundra", Name = "SnowRock", Share = 2, Scale = 0.8 },
				{ Biome = "Tundra", Name = "IceSpikes", Share = 1, Scale = 0.9 },
			},
			FlowerPatch = {
				{ Biome = "Tundra", Name = "SnowRock", Share = 1, Scale = 0.6 },
				{ Biome = "Tundra", Name = "IceSpikes", Share = 1, Scale = 0.7 },
			},
		},
		Items = {
			-- Pelouse centrale : bonshommes de neige et glace, hors des passages
			{ Biome = "Tundra", Name = "Igloo", X = -97, Z = 13, Yaw = 215, Scale = 1.35 },
			{ Biome = "Tundra", Name = "Snowman", X = -80, Z = 20, Yaw = 200, Scale = 1.15 },
			{ Biome = "Tundra", Name = "SnowPine", X = -111, Z = 52, Yaw = 40, Scale = 0.85 },
			{ Biome = "Tundra", Name = "IceSpikes", X = -33, Z = 10, Yaw = 20, Scale = 0.9 },
			{ Biome = "Tundra", Name = "Snowman", X = 28, Z = 14, Yaw = 160, Scale = 1 },
			{ Biome = "Tundra", Name = "IceSpikes", X = 89, Z = 8, Yaw = 100, Scale = 1.1 },
			{ Biome = "Tundra", Name = "SnowPine", X = 104, Z = 9, Yaw = 10, Scale = 0.9 },
			{ Biome = "Tundra", Name = "SnowRock", X = 80, Z = 22, Yaw = 60, Scale = 0.9 },
			-- Derrière les bases
			{ Biome = "Tundra", Name = "FrozenPeak", X = -100, Z = 121, Yaw = 0, Scale = 0.75 },
			{ Biome = "Tundra", Name = "SnowPine", X = -78, Z = 124, Yaw = 70, Scale = 1 },
			{ Biome = "Tundra", Name = "Igloo", X = -42, Z = 118, Yaw = 180, Scale = 1.3 },
			{ Biome = "Tundra", Name = "Snowman", X = -27, Z = 114, Yaw = 170, Scale = 1.1 },
			{ Biome = "Tundra", Name = "IceSpikes", X = 4, Z = 122, Yaw = 0, Scale = 1.4 },
			{ Biome = "Tundra", Name = "SnowPine", X = 34, Z = 123, Yaw = 130, Scale = 1.05 },
			{ Biome = "Tundra", Name = "SnowRock", X = 55, Z = 119, Yaw = 25, Scale = 1.2 },
			{ Biome = "Tundra", Name = "FrozenPeak", X = 99, Z = 120, Yaw = 90, Scale = 0.75 },
		},
		Falls = {
			{
				Texture = "rbxassetid://97424543690451",
				Colors = { "#FFFFFF" },
				Rate = 120,
				Size = { 0.26, 0.46 },
				Life = 7,
				Speed = { 8, 12 },
				Wind = vector.create(5, 0, 2),
				Glow = 0.2,
			},
			{
				Texture = "rbxassetid://74050309462155",
				Colors = { "#FFFFFF", "#DCEBFA" },
				Rate = 260,
				Size = { 0.12, 0.26 },
				Life = 6,
				Speed = { 10, 16 },
				Wind = vector.create(9, 0, 4),
				Glow = 0.2,
			},
		},
		Start = "weather_snow",
		Loop = "weather_snow_wind",
	},
	Meteors = {
		Skybox = {
			Ft = "rbxassetid://99579310783437",
			Lf = "rbxassetid://122316760700433",
			Bk = "rbxassetid://98105992651954",
			Rt = "rbxassetid://99897931760723",
			Up = "rbxassetid://130390985941314",
			Dn = "rbxassetid://70853553981539",
		},
		Light = {
			Hub = {
				Lighting = {
					ClockTime = 17.1,
					GeographicLatitude = 20,
					Brightness = 1.7,
					Ambient = "#7A6490",
					OutdoorAmbient = "#86709E",
					ColorShift_Top = "#5A2408",
				},
				Atmosphere = { Density = 0.26, Haze = 1.2, Color = "#E8785A", Offset = 0.1 },
				BloomEffect = { Intensity = 0.55, Size = 28, Threshold = 1.2 },
				ColorCorrectionEffect = { Saturation = 0.12, Contrast = 0.12, TintColor = "#FFE9DC" },
			},
			Lane = {
				Lighting = { Ambient = "#7E6A90", OutdoorAmbient = "#8A76A0" },
				Atmosphere = { Density = 0.26, Haze = 1.2, Color = "#E8785A", Offset = 0.1 },
				ColorCorrectionEffect = { TintColor = "#FFE3D2" },
			},
		},
		Flash = "#FFB35C",
		Paint = { Light = "#9474C4", Dark = "#5E4793" },
		Trees = {
			RoundTree = {
				{ Biome = "Volcano", Name = "CharredTree", Share = 3, Scale = 1.2 },
				{ Biome = "Cosmos", Name = "AlienPlant", Share = 1, Scale = 2 },
			},
			BlossomTree = {
				{ Biome = "Volcano", Name = "CharredTree", Share = 1, Scale = 1.3 },
				{ Biome = "Cosmos", Name = "AlienPlant", Share = 1, Scale = 2 },
			},
			Bush = {
				{ Biome = "Cosmos", Name = "MoonRock", Share = 2, Scale = 0.75 },
				{ Biome = "Cosmos", Name = "StarShards", Share = 1, Scale = 0.75 },
			},
			FlowerPatch = {
				{ Biome = "Cosmos", Name = "StarShards", Share = 1, Scale = 0.6 },
				{ Biome = "Volcano", Name = "LavaRock", Share = 1, Scale = 0.7 },
			},
		},
		Items = {
			{ Biome = "Cosmos", Name = "Comet", X = -95, Z = 14, Yaw = 30, Scale = 1.5, Glow = true },
			{ Biome = "Volcano", Name = "LavaRock", X = -78, Z = 21, Yaw = 200, Scale = 0.9, Glow = true },
			{ Biome = "Cosmos", Name = "StarShards", X = -111, Z = 52, Yaw = 40, Scale = 1.1 },
			{ Biome = "Volcano", Name = "LavaRock", X = -33, Z = 10, Yaw = 20, Scale = 0.8, Glow = true },
			{ Biome = "Cosmos", Name = "StarShards", X = 28, Z = 14, Yaw = 160, Scale = 0.8 },
			{ Biome = "Cosmos", Name = "Comet", X = 98, Z = 10, Yaw = 250, Scale = 1.3, Glow = true },
			{ Biome = "Volcano", Name = "LavaRock", X = 80, Z = 22, Yaw = 60, Scale = 0.8, Glow = true },
			{ Biome = "Cosmos", Name = "MoonRock", X = -100, Z = 120, Yaw = 0, Scale = 2 },
			{ Biome = "Volcano", Name = "LavaVent", X = -70, Z = 119, Yaw = 70, Scale = 1.2, Glow = true },
			{ Biome = "Cosmos", Name = "Comet", X = -35, Z = 119, Yaw = 140, Scale = 1.7, Glow = true },
			{ Biome = "Cosmos", Name = "StarShards", X = 4, Z = 122, Yaw = 0, Scale = 1.5 },
			{ Biome = "Volcano", Name = "LavaRock", X = 40, Z = 119, Yaw = 130, Scale = 1.5, Glow = true },
			{ Biome = "Cosmos", Name = "MoonRock", X = 98, Z = 120, Yaw = 90, Scale = 2 },
		},
		Falls = {
			{
				Texture = "rbxassetid://94158407839741",
				Colors = { "#FFD68A", "#FF8A3C" },
				Rate = 60,
				Size = { 0.2, 0.45 },
				Life = 7,
				Speed = { 4, 8 },
				Wind = vector.create(6, 0, -3),
				Glow = 1,
			},
		},
		Meteors = true,
		Start = "weather_meteors",
		Loop = "weather_meteors_wind",
	},
} :: { [string]: Look }

-- Noël (Config/Season) : le lobby enneigé pendant tout l'event, sous le ciel de jour et sans brume dans le couloir, pour
-- voir les biomes suivants depuis la ligne. Neige légère, et seulement dans le lobby : elle dure des semaines.
local snow = WeatherDecor.ById.Snow
-- La gauche du lobby est au village de Noël (Config/Season.Props) : ni igloo ni bonhomme de neige à sa place
local items: { Item } = {}
for _, item in snow.Items do
	if not (item.X < -36 and item.Z < 60) then
		table.insert(items, item)
	end
end
WeatherDecor.ById.Christmas = {
	Light = {
		Hub = {
			Lighting = { Ambient = "#8C98AC", OutdoorAmbient = "#A2AFC4" },
			ColorCorrectionEffect = { Saturation = 0.08, Contrast = 0.1, TintColor = "#F6FAFF" },
		},
		Lane = {},
	},
	Flash = "#FFFFFF",
	Paint = snow.Paint,
	Trees = snow.Trees,
	Items = items,
	Falls = {
		{
			Texture = snow.Falls[1].Texture,
			Colors = { "#FFFFFF" },
			Rate = 55,
			Size = { 0.24, 0.44 },
			Life = 8,
			Speed = { 6, 9 },
			Wind = vector.create(3, 0, 1),
			Glow = 0.2,
		},
	},
	FallsInHub = true,
}
-- Le passage du traîneau : la tempête, sur le même décor (Scenery ne le repose pas)
WeatherDecor.ById.Sleigh = table.clone(snow)
WeatherDecor.ById.Sleigh.Items = items

-- Le Nouvel An (Config/Season) : la nuit sur le lobby et le couloir, claire et sans brume, pour que les feux d'artifice et le
-- portail brillent. Les arbres gardent leurs feuilles ; des confettis dorés et bleus tombent dans le lobby.
WeatherDecor.ById.NewYear = {
	Skybox = {
		Bk = "rbxassetid://164821646",
		Dn = "rbxassetid://164827955",
		Ft = "rbxassetid://164821646",
		Lf = "rbxassetid://164821646",
		Rt = "rbxassetid://164821646",
		Up = "rbxassetid://164822867",
	},
	Light = {
		Hub = {
			Lighting = {
				ClockTime = 14,
				Brightness = 1.7,
				Ambient = "#7683C4",
				OutdoorAmbient = "#6E7EC4",
				ColorShift_Top = "#24357A",
			},
			Atmosphere = { Density = 0, Haze = 0, Color = "#2A3A78", Offset = 0 },
			BloomEffect = { Intensity = 0.6, Size = 28, Threshold = 1.05 },
			ColorCorrectionEffect = { Saturation = 0.14, Contrast = 0.1, TintColor = "#E2E8FF" },
		},
		Lane = {
			Lighting = { Ambient = "#8E98CC", OutdoorAmbient = "#8793CC" },
			ColorCorrectionEffect = { TintColor = "#E8ECFF" },
		},
	},
	Flash = "#FFE9A8",
	Paint = { Light = "#4FA392", Dark = "#357A7C" },
	Trees = {},
	Items = {},
	Falls = {
		{
			Texture = "rbxassetid://86412255822970",
			Colors = { "#FFD66B", "#FFC03A" },
			Rate = 16,
			Size = { 0.3, 0.5 },
			Life = 9,
			Speed = { 4, 7 },
			Wind = vector.create(2, 0, 1),
			Glow = 0.6,
		},
		{
			Texture = "rbxassetid://86412255822970",
			Colors = { "#7FDBFF", "#B79CFF" },
			Rate = 12,
			Size = { 0.26, 0.44 },
			Life = 9,
			Speed = { 4, 7 },
			Wind = vector.create(-2, 0, 1),
			Glow = 0.6,
		},
	},
	FallsInHub = true,
}

-- Modèles dont chaque événement a besoin (WeatherService)
function WeatherDecor.models(): { [string]: { Asset } }
	local found = {}
	for event, look in WeatherDecor.ById do
		local list: { Asset } = {}
		local seen: { [string]: boolean } = {}
		local function want(biome: string, name: string)
			if name ~= "" and not seen[name] then
				seen[name] = true
				table.insert(list, { Biome = biome, Name = name })
			end
		end
		for _, swaps in look.Trees do
			for _, swap in swaps do
				want(swap.Biome, swap.Name)
			end
		end
		for _, item in look.Items do
			want(item.Biome, item.Name)
		end
		found[event] = list
	end
	return found
end

return WeatherDecor
