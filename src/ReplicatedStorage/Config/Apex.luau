--!strict
-- Palier 5, réservé aux plus grandes lames et aux animaux d'événement (Launch.ShowTiers ; doc 02 §8, doc 07 §C1) : la lame s'arrête
-- devant l'animal, monte jusque dans l'espace, retombe géante et tranche le monde en deux. La même scène pour toutes
-- les lames, à leurs couleurs (Impacts.Blades), et dans les deux modes. Jouée par CinematicController/ApexScene.
-- Module pur : lu aussi par les tests.

local Impacts = require("./Impacts") -- par chemin : lisible aussi hors de Studio (tests)

export type Vec3 = { number } -- { vers la droite, en haut, vers l'animal }, vu depuis le joueur
export type Shot = {
	Id: string,
	Seconds: number,
	-- Ce que le plan suit : Body, Face, Hand (le joueur), Blade, Prey (l'animal), Space (là où la lame flotte)
	On: string,
	Eye: { Vec3 }, -- du début à la fin du plan
	Look: { Vec3 },
	Fov: { number },
	Roll: { number }?, -- degrés
	Orbit: { number }?, -- degrés
	Ease: string?, -- "Out" : arrive vite puis se pose ; "In" : s'emballe ; sinon régulier
	Room: number?, -- part du recul en plus pour un gros animal, quand le plan ne suit pas l'animal
	Free: boolean?, -- hors du couloir : la caméra va où elle veut
	Sky: { string }, -- un ciel, ou deux : il passe de l'un à l'autre pendant le plan
	Mood: string, -- lumière (Moods)
	MoodTo: string?, -- elle passe à celle-ci pendant le plan
	Stars: { number }?, -- étoiles : 0 (aucune) à 1
	Cut: boolean?, -- le ciel reste fendu en deux
}

local Apex = {}

Apex.Tier = 5

-- Ciels : couleur à chaque hauteur du regard, de -90° (droit vers le bas) à 90° (droit vers le haut)
Apex.Skies = {
	Eyes = { { -30, "#C78BFF" }, { 0, "#8A3FFC" }, { 30, "#1E1250" }, { 90, "#0B0E1A" } },
	Throw = { { -20, "#FFF1A8" }, { 4, "#FFC23D" }, { 18, "#C77BFF" }, { 45, "#5B2BFF" }, { 90, "#0E0C30" } },
	-- Le temps s'arrête : tout vire au turquoise et au violet
	Still = { { -20, "#7DF7E4" }, { 6, "#18E6C8" }, { 22, "#2E8BFF" }, { 48, "#5B2BFF" }, { 90, "#0E0C30" } },
	Coral = { { -90, "#FFE6B8" }, { -10, "#FFCE85" }, { 15, "#D99AF5" }, { 50, "#A05CFF" }, { 90, "#5B2BFF" } },
	Violet = { { -90, "#FF7BD5" }, { -35, "#C05BFF" }, { -5, "#5B2BFF" }, { 25, "#1B1560" }, { 90, "#070617" } },
	-- Le vide, avec un reste de nébuleuse
	Space = {
		{ -90, "#0A0726" },
		{ -48, "#1B1290" },
		{ -24, "#6A22D8" },
		{ -8, "#B04BE0" },
		{ 5, "#7A28D8" },
		{ 24, "#22149A" },
		{ 60, "#0A0726" },
	},
	FireFall = { { -90, "#FFF1A8" }, { -50, "#FFB300" }, { -15, "#FFA02E" }, { 20, "#7A3FE0" }, { 90, "#2B0FA8" } },
	ColdFall = { { -90, "#D4FFF8" }, { -50, "#18E6C8" }, { -15, "#2E6BFF" }, { 20, "#7414E6" }, { 90, "#B04BE0" } },
	-- Sous la lame : l'or perce une nuit violette (le trou de lumière : Below.Hole). Jamais rouge : voir ThrowTest
	Doom = { { -10, "#FFE29A" }, { 6, "#FFB02E" }, { 24, "#8A5AD8" }, { 48, "#3A2A8C" }, { 90, "#14103E" } },
	DoomNear = { { -10, "#FFF1A8" }, { 6, "#FFC23D" }, { 24, "#A060E8" }, { 48, "#5A1FB8" }, { 90, "#2B0FA8" } },
	Frozen = { { -20, "#FFF1A8" }, { 4, "#FFB300" }, { 20, "#B070F0" }, { 50, "#6A2FD8" }, { 90, "#2B0FA8" } },
	-- Ailes du Paradis (Config/Throws, Skies.Heaven) : lumière en bas, or à l'horizon, lavande, azur au zénith
	Heaven = {
		{ -90, "#FFF4D6" },
		{ -14, "#FFE9B8" },
		{ 2, "#FFCF86" },
		{ 14, "#D9A9CF" },
		{ 34, "#7C7FD6" },
		{ 90, "#2A3A9C" },
	},
	-- Derrière l'écran tranché : l'exact contraire
	Opened = { { -20, "#FFFFFF" }, { 4, "#A8FFF1" }, { 20, "#18C8E6" }, { 50, "#1F4BE0" }, { 90, "#1B1560" } },
	-- Le ciel fendu : le soir d'un côté, l'aube glacée de l'autre
	DuskHalf = { { -20, "#FFF1A8" }, { 4, "#FFC23D" }, { 20, "#C77BFF" }, { 50, "#8A3FFC" }, { 90, "#2B0FA8" } },
	DawnHalf = { { -20, "#FFFFFF" }, { 4, "#A8FFF1" }, { 20, "#18C8E6" }, { 50, "#2E6BFF" }, { 90, "#1B1560" } },
	-- Mutation Diamant (Config/Diamond) : nuit de glace, puis l'horizon s'embrase de blanc
	DiamondDusk = { { -20, "#CFEFFF" }, { 4, "#7CC4F0" }, { 20, "#3E7BD0" }, { 48, "#1E3A8C" }, { 90, "#0A1238" } },
	DiamondNight = {
		{ -90, "#0A1440" },
		{ -24, "#4E8FD8" },
		{ 0, "#86CCFF" },
		{ 12, "#3568C8" },
		{ 38, "#16287A" },
		{ 90, "#060B2A" },
	},
	DiamondStill = { { -20, "#D3E2F4" }, { 4, "#9DB4D4" }, { 24, "#46588A" }, { 60, "#161E44" }, { 90, "#080C20" } },
	DiamondBlast = { { -20, "#FFFFFF" }, { 3, "#C9F1FF" }, { 15, "#5AA8FF" }, { 40, "#2A44C0" }, { 90, "#0C1250" } },
} :: { [string]: { { any } } }

-- Le ciel suit l'écran ; Bands : tranches de couleur, de bas en haut
Apex.SkyPlate = { Distance = 900, Margin = 1.35, Width = 5200, Bands = 22 }
Apex.Stars = { Count = 110, Size = { 10, 30 }, Share = 0.92, Colors = { "#FFF8EC", "#D4FFF8", "#FFE2B0", "#FFC2EC" } }
-- Le ciel fendu : pente de la coupe (degrés), écart d'ouverture, lumière qui en sort
Apex.Scar = { Tilt = 14, Width = 60, Core = 22, OpenSeconds = 0.22 }

local function mood(light: { [string]: any }, density: number, air: string, more: { [string]: any }?)
	local color: { [string]: any } = { Saturation = 0.2, Contrast = 0.12, TintColor = "#FFFFFF" }
	for key, value in more or {} do
		color[key] = value
	end
	return {
		Lighting = {
			ClockTime = light.Clock or 0,
			Brightness = light.Sun or 0.6,
			Ambient = light.Ambient,
			OutdoorAmbient = light.Ambient,
			ColorShift_Top = "#000000",
		},
		Atmosphere = { Density = density, Haze = 0, Offset = 0, Color = air },
		ColorCorrectionEffect = color,
	}
end
-- La lumière ambiante suffit toujours à lire les visages : en qualité basse, Roblox coupe les lumières posées
Apex.Moods = {
	Throw = mood({ Ambient = "#A098B8" }, 0.2, "#5A3A8C"),
	Still = mood({ Ambient = "#78A8B8" }, 0.22, "#2A6BB8", { Saturation = 0.1, TintColor = "#D8FFFA" }),
	Rise = mood({ Ambient = "#D8B8D0" }, 0.05, "#FF7BD5"),
	Space = mood({ Clock = 8.2, Sun = 3.2, Ambient = "#4A3A78" }, 0, "#000000"),
	Fall = mood({ Ambient = "#E4D6C4" }, 0, "#FFC23D"),
	Doom = mood({ Ambient = "#A29AC8" }, 0.18, "#5A3FA8", { Contrast = 0.2 }),
	DoomNear = mood({ Ambient = "#DCCDB8" }, 0.12, "#FFC23D", { Contrast = 0.2 }),
	Opened = mood({ Ambient = "#A8D8E8" }, 0.1, "#7DF7E4"),
	End = mood({ Ambient = "#C8B4C8" }, 0.1, "#FF9FD0"),
}

-- Longueur de la lame, en studs, quelle que soit la lame : les plans sont écrits pour elle
Apex.Blade = {
	Throw = 9,
	Space = 26,
	Fall = 15,
	Slim = 0.4, -- au-delà de cette largeur (part de sa longueur), elle est réduite dans l'espace et le tunnel…
	Least = 0.55, -- …jamais en dessous de cette part
	Giant = 120,
	Twin = 0.24, -- écart entre deux lames jumelles, en longueurs
	TwinLean = 24, -- les géantes se croisent (degrés)
	GiantLean = 17,
	GiantBehind = 0.35, -- elle se plante juste derrière l'animal : part de sa longueur
	GiantSink = 0.16, -- part plantée dans le sol
}

-- L'arrêt : la pointe à tant de studs de l'animal ; elle tremble, recule, se dresse, puis part
Apex.Stop = {
	Gap = 4.5, -- bien avant lui : l'arme ne paraît jamais le toucher
	Shiver = 0.05,
	RaiseAt = 0.62,
	Sink = 1.4,
	Float = { Count = 22, Size = { 0.3, 1.1 }, Radius = { 4, 13 }, Height = { 1, 9 } },
}

-- La montée : hauteur atteinte (studs), puis les nuages qu'elle traverse
Apex.Climb = { First = 120, Top = 900, Power = 2.4, Spin = 1.5 }
Apex.Clouds = {
	Count = 24,
	Puffs = 9,
	From = 130,
	To = 860,
	Radius = { 26, 88 },
	Size = { 9, 34 }, -- au bord, au milieu
	Flat = 0.32, -- le dessous est presque plat
	Colors = { "#FFC2A0", "#FF9FB6", "#FF8CC6", "#D69CFF", "#A88BFF", "#7D8BFF" }, -- du bas vers le haut
}

-- L'espace : loin au-dessus du monde (studs). Places : { droite, haut, devant } depuis là où la lame flotte
Apex.Space = {
	High = 4000,
	Planet = { At = { 0, -175, 150 }, Radius = 150 },
	Ocean = "#1E7BFF", -- la mer, en moyenne ; le reste de la Terre : Config/Globe
	Halo = { Color = "#5CD8FF", Size = 2.55 }, -- air autour de la planète, × son rayon
	Sun = {
		From = { 64, -200, 720 },
		To = { 64, -66, 720 },
		Size = 190,
		Glow = 4.4,
		Flare = { 13, 0.42 }, -- largeur et hauteur du trait de lumière, × sa taille
		Colors = { "#FFF8EC", "#FFE14D", "#FFA52E" },
	},
	-- La lame : elle émerge de derrière l'horizon, se retourne, plonge
	Rise = { From = { -10, -60, -30 }, To = { 0, 9, 0 }, Turns = 0.35 },
	TurnAt = 0.3, -- part du plan « Turn » avant qu'elle bascule
	-- Où elle frappe : direction depuis le centre de la planète
	Hit = { 0.16, 0.6, -0.78 },
	Bloom = { Seconds = 0.9, Size = 170, Beam = { Width = 16, Long = 900 } },
	-- L'onde : elle fait le tour du monde en Seconds, une seconde la suit (Late). Edge : largeur du passage (radians) ;
	-- Lift : hauteur où elle soulève les briques (studs) ; Crater : rayon effacé par l'impact (radians)
	Wave = { Seconds = 1.15, Edge = 0.42, Late = 0.28, Lift = 13, Crater = 0.2 },
}

-- Le tunnel de la chute : traits qui filent autour d'elle
Apex.Tunnel = {
	Count = 64,
	Radius = { 11, 46 },
	Long = { 30, 90 },
	Width = { 0.5, 2.6 },
	Span = 260,
	Speed = 620,
	Extra = { "#FFD23F", "#C77BFF", "#18E6C8", "#8A3FFC" },
}

-- Vue du sol : la lame géante tombe de là (hauteur de sa pointe, studs × le recul de la caméra), de plus en plus vite
Apex.Below = {
	From = 38,
	To = 8,
	Power = 1.25,
	Lift = 0.35, -- l'animal est aspiré vers elle (part de sa hauteur)…
	Shiver = 0.14, -- …et tremble (studs)
	Hole = { High = 190, Ahead = 150, Size = 420, Colors = { "#FFA52E", "#FFE14D", "#FFF8EC" } }, -- le ciel s'ouvre au-dessus d'elle
}

-- Décor caché dès l'arrêt : de Back studs derrière l'animal à Front devant lui (× le recul de la caméra) ; les arches
-- entre biomes jusqu'à Arches, pour qu'il se découpe sur le ciel
Apex.Clearing = { Back = 46, Front = 12, Arches = 700 }

-- Entre le sol et l'espace, l'éclair de couleur part un rien avant et reste plein (s) : Roblox affiche le nouveau
-- décor avec une ou deux images de retard
Apex.Jump = { Before = 0.05, Hold = 0.13 }

-- L'écran tranché (ScreenCut) : pente de la coupe (degrés) ; les deux moitiés glissent le long d'elle et s'écartent
Apex.Cut = {
	ShootAt = 0.1, -- après les dessins d'impact, l'image figée est prise
	Angle = -32,
	LineSeconds = 0.1,
	HoldSeconds = 0.13, -- le trait seul, dans le silence
	SlideSeconds = 0.42,
	BlastAt = 0.16, -- l'explosion part quand les moitiés commencent vraiment à s'écarter
	Along = 0.14, -- parts de la largeur de l'écran
	Apart = 0.62,
	Line = 10, -- épaisseur (pixels, à 1080p)
}

-- L'explosion : couronnes de dalles de plus en plus larges, ondes, colonne de lumière
Apex.Blast = {
	Rings = {
		{
			At = 0,
			Radius = 9,
			Slabs = 15,
			Width = { 2.4, 4 },
			Depth = { 2.4, 4 },
			Thickness = 1.3,
			Tilt = { 30, 52 },
			Rise = { 0.6, 1.6 },
		},
		{
			At = 0.1,
			Radius = 17,
			Slabs = 22,
			Width = { 3, 5.4 },
			Depth = { 3, 5.4 },
			Thickness = 1.8,
			Tilt = { 38, 62 },
			Rise = { 0.8, 2.4 },
		},
		{
			At = 0.2,
			Radius = 27,
			Slabs = 26,
			Width = { 4, 7 },
			Depth = { 4, 7 },
			Thickness = 2.2,
			Tilt = { 44, 72 },
			Rise = { 1, 3.4 },
		},
	},
	Waves = {
		{ On = "Ground", From = 5, To = 90, Seconds = 0.7, Delay = 0, Ahead = 0 },
		{ On = "Ground", From = 4, To = 60, Seconds = 0.6, Delay = 0.12, Ahead = 0 },
	},
	Cracks = { Size = 64, GrowSeconds = 0.16, Glow = 1, Pit = 14 },
	Bits = { Count = 46, Size = { 0.6, 2.4 }, Speed = { 50, 120 }, Seconds = 1.5 },
	Dust = { Count = 30, Ring = 22, Size = { 5, 12 }, Speed = { 20, 48 } },
	Pillar = { Width = 26, Height = 320, Stay = 2.6 },
	Bloom = { Size = 105, Seconds = 0.8 }, -- éclat dessiné, × l'échelle de l'animal
}

-- Le joueur se pose dos à l'explosion ; sa lame lui retombe du ciel dans la main
Apex.Back = { CallAt = 0.06, FallAt = 0.22, CaughtAt = 0.62, High = 60, Turns = 3, AgainAt = 0.86 }
-- Mode Lancer : elle s'arrache du cratère et repart vers la base
Apex.Away = { At = 0.42, Seconds = 0.4, Back = 60, Up = 46 }

-- Les plans. En Lancer, la lame arrive de loin : ceux du joueur (Sniper) sautent, « Back » devient « Scar »
Apex.Shots = {
	{
		Id = "Eyes",
		Seconds = 0.7,
		On = "Face",
		Eye = { { 0.5, 0.05, 5.4 }, { 0.2, 0.05, 4.5 } },
		Look = { { 0, 0.05, 0 } },
		Fov = { 17, 12 },
		Sky = { "Eyes" },
		Mood = "Throw",
	},
	-- L'élan : un demi-tour autour de lui, par en dessous
	{
		Id = "Coil",
		Seconds = 0.85,
		On = "Body",
		Eye = { { 6, -3.4, 4.5 }, { -4.6, -2.2, 6 } },
		Look = { { 0.3, 0.6, 0 } },
		Fov = { 74, 54 },
		Roll = { -20, 12 },
		Ease = "Out",
		Sky = { "Eyes", "Throw" },
		Mood = "Throw",
		Stars = { 0.6, 0.6 },
	},
	{
		Id = "Release",
		Seconds = 0.36,
		On = "Body",
		Eye = { { 8.8, 0.4, 3.4 }, { 8.5, 0.3, 4 } },
		Look = { { 0, 0, 2.4 } },
		Fov = { 54 },
		Roll = { -8 },
		Sky = { "Throw" },
		Mood = "Throw",
	},
	{
		Id = "Chase",
		Seconds = 0.5,
		On = "Blade",
		Eye = { { 5, 3.6, -13 }, { 3, 2, -9 } },
		Look = { { 0, -1, 14 } },
		Fov = { 64, 104 },
		Roll = { 8, -16 },
		Ease = "In",
		Sky = { "Throw" },
		Mood = "Throw",
	},
	-- Le temps s'arrête : la caméra tourne autour de la pointe, à un souffle de l'animal
	{
		Id = "Stop",
		Seconds = 1.15,
		On = "Prey",
		Eye = { { 13, 0.5, -5 }, { 10, -1.4, -9 } },
		Look = { { 0, 0.4, -2.5 }, { 0, 1.6, -2.5 } },
		Fov = { 56, 46 },
		Orbit = { -36, 22 },
		Roll = { -9, 5 },
		Ease = "Out",
		Sky = { "Still" },
		Mood = "Still",
		Stars = { 0.5, 1 },
	},
	-- Elle part : vue du sol, le regard bascule tout droit vers le ciel
	{
		Id = "Climb",
		Seconds = 0.5,
		On = "Prey",
		Eye = { { 5, -2.6, -11 }, { 4, -2.8, -10 } },
		Look = { { 0, 1, -2 }, { 0, 60, -3 } },
		Fov = { 70, 96 },
		Roll = { 6, -10 },
		Ease = "Out",
		Sky = { "Still", "Coral" },
		Mood = "Rise",
	},
	-- À travers les nuages : d'abord sous elle, la caméra la double et se retourne vers le monde
	{
		Id = "Soar",
		Seconds = 1.2,
		On = "Blade",
		Eye = { { 5, -17, -8 }, { 8, 17, -11 } },
		Look = { { 0, 6, 0 }, { 0, -3, 0 } },
		Fov = { 92, 74 },
		Roll = { -24, 16 },
		Orbit = { -60, 95 },
		Free = true,
		Sky = { "Coral", "Violet" },
		Mood = "Rise",
		Stars = { 0, 0.7 },
	},
	-- Le silence : une lame minuscule, une planète entière, un soleil qui se lève
	{
		Id = "Space",
		Seconds = 1.25,
		On = "Space",
		Eye = { { -14, 26, -124 }, { -10, 24, -112 } },
		Look = { { 4, -14, 60 } },
		Fov = { 56, 52 },
		Roll = { -7, -3 },
		Ease = "Out",
		Free = true,
		Sky = { "Space" },
		Mood = "Space",
		Stars = { 1, 1 },
	},
	-- De près : elle bascule, pointe vers le monde, et prend feu
	{
		Id = "Turn",
		Seconds = 0.95,
		On = "Space",
		Eye = { { 16, 17, -17 }, { 10, 24, -12 } },
		Look = { { 0, 9, 0 }, { 0, 6, 2 } },
		Fov = { 56, 64 },
		Roll = { 12, -8 },
		Free = true,
		Sky = { "Space" },
		Mood = "Space",
		Stars = { 1, 1 },
	},
	{
		Id = "Dive",
		Seconds = 0.5,
		On = "Blade",
		Eye = { { 7, 7, -34 }, { 3, 4, -21 } },
		Look = { { 0, -1, 20 } },
		Fov = { 62, 108 },
		Roll = { -8, 30 },
		Ease = "In",
		Free = true,
		Sky = { "Space", "ColdFall" },
		Mood = "Space",
		Stars = { 1, 0.4 },
	},
	-- Le tunnel : elle nous fonce dessus, tout tourne
	{
		Id = "Fall",
		Seconds = 0.85,
		On = "Blade",
		Eye = { { 7, -15, -10 }, { 4, -11, -6 } },
		Look = { { 0, 1, 0 } },
		Fov = { 78, 100 },
		Roll = { -35, 70 },
		Orbit = { 0, 120 },
		Free = true,
		Sky = { "ColdFall", "FireFall" },
		Mood = "Fall",
	},
	-- L'ombre : à hauteur de l'animal, le ciel s'ouvre et la pointe sort de la lumière
	{
		Id = "Below",
		Seconds = 1.05,
		On = "Prey",
		Eye = { { 5, -2.4, -13 }, { 3.6, -2.6, -10 } },
		Look = { { 0, 1.2, 0 }, { 0, 3.6, 0 } },
		Fov = { 78, 100 },
		Roll = { 5, -6 },
		Ease = "Out",
		Sky = { "Doom", "DoomNear" },
		Mood = "Doom",
		MoodTo = "DoomNear",
	},
	-- L'impact, puis plus rien ne bouge
	{
		Id = "Hit",
		Seconds = 1.2,
		On = "Prey",
		Eye = { { -10, -1.6, -36 } },
		Look = { { 1, 13, 0 } },
		Fov = { 74 },
		Roll = { -7 },
		Sky = { "Frozen" },
		Mood = "DoomNear",
	},
	-- Derrière l'écran tranché : tout explose, en couleurs contraires
	{
		Id = "Blast",
		Seconds = 1.2,
		On = "Prey",
		Eye = { { 5, 0.2, -27 }, { 7, 3, -38 } },
		Look = { { 0, 7, 0 }, { 0, 12, 0 } },
		Fov = { 66, 82 },
		Roll = { 6, -3 },
		Ease = "Out",
		Sky = { "Opened" },
		Mood = "Opened",
	},
	-- Vu de l'espace : elle éclot sur la planète, et le monde change de couleur
	{
		Id = "Planet",
		Seconds = 1.5,
		On = "Space",
		Eye = { { -40, 32, -150 }, { -52, 44, -186 } },
		Look = { { 0, -96, 80 } },
		Fov = { 60, 62 },
		Roll = { 5, 10 },
		Ease = "Out",
		Free = true,
		Sky = { "Space" },
		Mood = "Space",
		Stars = { 1, 1 },
	},
	{
		Id = "Back",
		Seconds = 1.6,
		On = "Body",
		Room = 0.12,
		Eye = { { -3.4, 0.2, -9 }, { -3.9, 0.7, -11.2 } },
		Look = { { -3, 0.9, 0 }, { -3.4, 1.4, 0 } },
		Fov = { 62, 68 },
		Roll = { -3, 2 },
		Ease = "Out",
		Sky = { "DuskHalf" },
		Mood = "End",
		Cut = true,
	},
} :: { Shot }

Apex.Afar = {
	Skip = { Eyes = true, Coil = true, Release = true } :: { [string]: boolean },
	Shots = {
		Back = {
			Id = "Scar",
			Seconds = 1.45,
			On = "Prey",
			Eye = { { -5, -1, -26 }, { -6, 1.5, -34 } },
			Look = { { 0, 8, 0 }, { 0, 12, 0 } },
			Fov = { 64, 74 },
			Roll = { -4, 3 },
			Ease = "Out",
			Sky = { "DuskHalf" },
			Mood = "End",
			Cut = true,
		},
	} :: { [string]: Shot },
}

-- Plans joués, avec leur début (s). Hold : figé au début (images d'impact)
export type Timed = { Shot: Shot, At: number, Seconds: number, Hold: number }
export type Timeline = { Shots: { Timed }, At: { [string]: number }, Total: number }

function Apex.timeline(afar: boolean): Timeline
	local line: Timeline = { Shots = {}, At = {}, Total = 0 }
	for _, own in Apex.Shots do
		if afar and Apex.Afar.Skip[own.Id] then
			continue
		end
		local shot = if afar then Apex.Afar.Shots[own.Id] or own else own
		table.insert(line.Shots, {
			Shot = shot,
			At = line.Total,
			Seconds = shot.Seconds,
			Hold = if shot.Id == "Hit" then Impacts.Seconds.Apex else 0,
		})
		line.At[shot.Id] = line.Total
		line.Total += shot.Seconds
	end
	return line
end

return Apex
