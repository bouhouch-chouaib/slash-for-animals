--!strict
-- Mutation Diamant, la plus rare (Config/Rolls) : sa capture a sa propre scène (doc 07 §C1), quels que soient la lame, le
-- palier et le mode. Le temps gèle, le ciel s'ouvre, l'Impératrice de diamant descend parmi des éclats qui tournent,
-- choisit l'animal, le change en diamant et referme la main. Jouée par CinematicController/DiamondScene.
-- Personnage à nous (doc 03 §4 bis), fait par tools/diamond/empress.py. Module pur : lu aussi par les tests.

local Apex = require("./Apex") -- par chemin : lisible aussi hors de Studio (tests)
local Impacts = require("./Impacts")

type Vec3 = Apex.Vec3 -- { vers la droite, en haut, vers l'animal }, vu depuis le joueur

local Diamond = {}

Diamond.Id = "Diamond"

-- Ce qui attend son tour (l'autre visage, l'animal en diamant) est déjà dessiné, presque invisible : Roblox ne charge une
-- texture à sa pleine finesse que si la pièce est à l'image, et elle apparaîtrait floue
Diamond.Warm = 0.985

-- Peintes par tools/diamond/paint.py, publiées le 16 déc. 2026
Diamond.Textures = {
	Sigil = "rbxassetid://90781617743537",
	Frost = "rbxassetid://110159239740582",
	Glint = "rbxassetid://100739690136678",
	Shaft = "rbxassetid://135659359119256",
	Halo = "rbxassetid://91047182790683",
} :: { [string]: string }

-- Image d'impact : des bleus de glace, jamais sombres
Diamond.Impact = {
	Moment = "Apex",
	Palette = { Paper = "#F2FBFF", A = "#9FE8FF", B = "#5FB4FF", C = "#D8C8FF" } :: { [string]: string },
}

----------------------------------------------------------------------------------------------------
-- Lumières. Les ciels Diamond… sont avec les autres, dans Config/Apex : elle est blanche, ils sont donc nocturnes
-- jusqu'à l'explosion

local function mood(ambient: string, density: number, air: string, saturation: number, tint: string, contrast: number)
	return {
		Lighting = {
			ClockTime = 0,
			Brightness = 0.7,
			Ambient = ambient,
			OutdoorAmbient = ambient,
			ColorShift_Top = "#000000",
		},
		Atmosphere = { Density = density, Haze = 0, Offset = 0, Color = air },
		ColorCorrectionEffect = { Saturation = saturation, Contrast = contrast, TintColor = tint },
	}
end
Diamond.Moods = {
	Freeze = mood("#6E82B0", 0.22, "#4A78C0", -0.35, "#DCEBFF", 0.12),
	Night = mood("#8B97B0", 0.14, "#2C54A8", -0.3, "#DDE9FF", 0.14),
	Still = mood("#808AA2", 0.18, "#6C84B4", -0.7, "#E4EDFF", 0.2),
	Blast = mood("#98A6C0", 0.1, "#6FA8F0", -0.3, "#E8F3FF", 0.16),
}

----------------------------------------------------------------------------------------------------
-- L'Impératrice (Assets/Effects/Diamond/Empress)

-- Sa taille suit l'animal, sans devenir ni petite ni hors cadre (studs)
Diamond.Empress = {
	Tall = 9, -- hauteur du modèle
	Height = { Base = 7, PerAnimal = 0.7, Min = 8.5, Max = 17 },
	Gap = 0.62, -- du devant de l'animal à elle, × sa hauteur
	From = 4.6, -- d'où elle descend, × sa hauteur
	Float = 0.05, -- elle ondule en descendant, × sa hauteur
	Light = { Color = "#BFDFFF", Brightness = 0.45, Range = 1.8 }, -- portée × sa hauteur
	Halo = { Size = 1.35, Up = 0.8, Back = 0.16, Turns = 0.03, Clear = 0.35 }, -- × sa hauteur
	Veil = { Color = "#FFFFFF", Clear = 0.8 }, -- elle reste blanche, même dans la nuit
}

-- Pièces : nom, pièce qui la porte, articulation (studs, X droite, Y haut, regard vers -Z). Vient d'empress.py
Diamond.Rig = {
	{ "Torso", "Root", 0, 4.8, 0 },
	{ "Neck", "Torso", 0, 6.95, 0 },
	{ "Collar", "Torso", 0, 6.6, 0 },
	{ "UpperR", "Torso", 0.76, 6.66, 0.01 },
	{ "ShoulderR", "UpperR", 0.76, 6.66, 0.01 },
	{ "ForeR", "UpperR", 1.08, 5.5, 0.05 },
	{ "SleeveR", "ForeR", 1.112, 5.284, 0.02 },
	{ "HandROpen", "ForeR", 1.24, 4.42, -0.1 },
	{ "HandRPoint", "ForeR", 1.24, 4.42, -0.1 },
	{ "HandRFist", "ForeR", 1.24, 4.42, -0.1 },
	{ "UpperL", "Torso", -0.76, 6.66, 0.01 },
	{ "ShoulderL", "UpperL", -0.76, 6.66, 0.01 },
	{ "ForeL", "UpperL", -1.08, 5.5, 0.05 },
	{ "SleeveL", "ForeL", -1.112, 5.284, 0.02 },
	{ "HandLOpen", "ForeL", -1.24, 4.42, -0.1 },
	{ "LegR", "Torso", 0.27, 4.6, 0 },
	{ "BootR", "LegR", 0.17, 0.75, 0.06 },
	{ "LegL", "Torso", -0.27, 4.6, 0 },
	{ "BootL", "LegL", -0.17, 0.75, 0.06 },
	{ "Under", "Torso", 0, 4.9, 0 },
	{ "Petal1", "Torso", 0.107, 5.12, -0.278 },
	{ "Petal2", "Torso", 0.287, 5.12, -0.19 },
	{ "Petal3", "Torso", 0.376, 5.12, -0.041 },
	{ "Petal4", "Torso", 0.346, 5.12, 0.12 },
	{ "Petal5", "Torso", 0.205, 5.12, 0.244 },
	{ "Petal6", "Torso", 0, 5.12, 0.29 },
	{ "Petal7", "Torso", -0.205, 5.12, 0.244 },
	{ "Petal8", "Torso", -0.346, 5.12, 0.12 },
	{ "Petal9", "Torso", -0.376, 5.12, -0.041 },
	{ "Petal10", "Torso", -0.287, 5.12, -0.19 },
	{ "Petal11", "Torso", -0.107, 5.12, -0.278 },
	{ "Veil1", "Torso", 0.244, 5.2, -0.222 },
	{ "Veil2", "Torso", 0.374, 5.2, -0.05 },
	{ "Veil3", "Torso", 0.329, 5.2, 0.145 },
	{ "Veil4", "Torso", 0.13, 5.2, 0.273 },
	{ "Veil5", "Torso", -0.13, 5.2, 0.273 },
	{ "Veil6", "Torso", -0.329, 5.2, 0.145 },
	{ "Veil7", "Torso", -0.374, 5.2, -0.05 },
	{ "Veil8", "Torso", -0.244, 5.2, -0.222 },
	{ "Veil9", "Torso", 0, 5.2, -0.29 },
	{ "Head", "Torso", 0, 7.3, 0.02 },
	{ "Hair", "Head", 0, 7.48, 0 },
	{ "SideR", "Head", 0.64, 8.15, -0.12 },
	{ "SideL", "Head", -0.64, 8.15, -0.12 },
	{ "Back1", "Head", -0.52, 8.3, 0.5 },
	{ "Back2", "Head", -0.347, 8.3, 0.5 },
	{ "Back3", "Head", -0.173, 8.3, 0.5 },
	{ "Back4", "Head", 0, 8.3, 0.5 },
	{ "Back5", "Head", 0.173, 8.3, 0.5 },
	{ "Back6", "Head", 0.347, 8.3, 0.5 },
	{ "Back7", "Head", 0.52, 8.3, 0.5 },
	{ "Crown", "Head", 0, 7.48, 0 },
} :: { { any } }
-- Versions d'une même pièce : une seule visible à la fois
Diamond.Swaps = {
	Head = { "HeadOpen", "HeadClosed" },
	HandR = { "HandROpen", "HandRPoint", "HandRFist" },
}

export type Pose = {
	Joints: { [string]: { number } }, -- degrés
	Flare: number, -- la robe s'ouvre
	Hair: number, -- les cheveux se soulèvent
	Sway: number, -- ils ondulent
}
Diamond.Poses = {
	-- Dans l'air, bras ouverts, pointes des pieds vers le bas
	Descend = {
		Joints = {
			Torso = { -4, 0, 0 },
			Head = { 10, 0, 0 },
			UpperR = { -8, 0, 42 },
			ForeR = { 22, 0, 8 },
			UpperL = { -8, 0, -42 },
			ForeL = { 22, 0, -8 },
			LegR = { 8, 0, 2 },
			LegL = { -10, 0, -2 },
			BootR = { -42, 0, 0 },
			BootL = { -46, 0, 0 },
		},
		Flare = 26,
		Hair = 46,
		Sway = 9,
	},
	Stand = {
		Joints = {
			Torso = { 0, 0, 0 },
			Head = { 2, 0, 0 },
			UpperR = { 0, 0, 14 },
			ForeR = { 16, 0, 0 },
			UpperL = { 0, 0, -14 },
			ForeL = { 16, 0, 0 },
		},
		Flare = 5,
		Hair = 8,
		Sway = 4,
	},
	-- Le bras se tend vers lui
	Choose = {
		Joints = {
			Torso = { 2, 9, 0 },
			Head = { 2, -9, 0 },
			UpperR = { 78, 0, 6 },
			ForeR = { 6, 0, 0 },
			SleeveR = { -64, 0, 0 }, -- la manche pend
			UpperL = { -6, 0, -22 },
			ForeL = { 20, 0, 0 },
		},
		Flare = 9,
		Hair = 16,
		Sway = 6,
	},
	-- La main se referme
	Close = {
		Joints = {
			Torso = { 4, 14, 0 },
			Head = { 8, -14, 0 },
			UpperR = { 70, 0, 4 },
			ForeR = { 26, 0, 0 },
			SleeveR = { -74, 0, 0 },
			UpperL = { -10, 0, -26 },
			ForeL = { 24, 0, 0 },
		},
		Flare = 7,
		Hair = 10,
		Sway = 2,
	},
	-- Bras ouverts, tête levée : elle s'en va en poussière
	Leave = {
		Joints = {
			Torso = { -6, 0, 0 },
			Head = { -14, 0, 0 },
			UpperR = { -6, 0, 58 },
			ForeR = { 10, 0, 10 },
			UpperL = { -6, 0, -58 },
			ForeL = { 10, 0, -10 },
			LegL = { -8, 0, 0 },
			BootR = { -30, 0, 0 },
			BootL = { -40, 0, 0 },
		},
		Flare = 24,
		Hair = 52,
		Sway = 10,
	},
} :: { [string]: Pose }

----------------------------------------------------------------------------------------------------
-- Ce qui l'entoure

-- Le sceau dans le ciel et ses rais. Au-dessus du sol et largeurs : × sa hauteur
Diamond.Gate = {
	Up = 5.4,
	OpenSeconds = 1,
	Warm = { Size = 8, Ahead = 8 }, -- studs : ses dessins, chargés devant la caméra avant de s'ouvrir
	Sigils = {
		{ Size = 10.5, Up = 0, Turns = 0.03 },
		{ Size = 5.2, Up = -0.5, Turns = -0.07 },
	},
	Center = { Width = 2.6, Clear = 0.35 },
	Shafts = { Count = 8, Radius = 2.4, Foot = 3.4, Width = { 0.5, 1.3 }, Clear = 0.62 },
}

-- Les éclats : d'abord en anneaux autour d'elle, puis autour de l'animal, puis ils fondent sur lui. Rayons et
-- hauteurs × sa hauteur ; Turns : tours par seconde ; Size : studs, × sa hauteur / 9
Diamond.Shards = {
	Rings = {
		{ Count = 12, Radius = 0.52, Up = 0.34, Tilt = 12, Turns = 0.22, Size = { 0.3, 0.6 } },
		{ Count = 18, Radius = 0.8, Up = 0.6, Tilt = -16, Turns = -0.15, Size = { 0.45, 1 } },
		{ Count = 24, Radius = 1.18, Up = 0.48, Tilt = 9, Turns = 0.1, Size = { 0.6, 1.6 } },
	},
	AppearSeconds = 0.8,
	Near = 4.5, -- plus près de la caméra, un éclat boucherait le plan (studs, × sa hauteur / 9)
	Prey = { Radius = { 1.15, 1.7 }, Height = { 0, 1.15 }, Each = 0.012, Seconds = 0.55 }, -- × la demi-longueur, la hauteur de l'animal
	Whirl = { Turns = { 0.5, 2.6 }, Close = 0.25 }, -- ils accélèrent et se resserrent avant de le toucher
	Still = { Radius = { 1.3, 2.4 }, Turns = 0.015 }, -- suspendus
	Blast = { Speed = { 18, 62 }, Up = { 10, 46 }, Fall = 34, Spin = 9 },
}

-- Cristaux qui poussent du sol. Long : studs × sa hauteur / 9 ; At : secondes après le départ
Diamond.Crystals = {
	GrowSeconds = 0.32,
	Sink = 0.14, -- part plantée dans le sol
	Free = 0.86, -- rien ne pousse entre la caméra et elle (cosinus de l'angle laissé libre)
	Wide = 0.55, -- largeur, × le modèle
	-- Où elle se pose
	Touch = {
		{ Count = 9, Radius = 2.6, Long = { 0.8, 1.6 }, Lean = { 18, 38 }, At = 0 },
		{ Count = 14, Radius = 4.6, Long = { 1.2, 2.8 }, Lean = { 24, 48 }, At = 0.12 },
		{ Count = 18, Radius = 7.2, Long = { 1, 3.4 }, Lean = { 28, 56 }, At = 0.26 },
	},
	-- La fleur géante, à la place de l'animal (rayons et longueurs × sa taille)
	Bloom = {
		{ Count = 1, Radius = 0, Long = { 6, 6 }, Lean = { 0, 4 }, At = 0 },
		{ Count = 7, Radius = 0.28, Long = { 3.4, 4.6 }, Lean = { 14, 26 }, At = 0.04 },
		{ Count = 11, Radius = 0.62, Long = { 1.9, 2.9 }, Lean = { 32, 50 }, At = 0.1 },
		{ Count = 15, Radius = 1, Long = { 1.2, 2.2 }, Lean = { 52, 70 }, At = 0.17 },
		{ Count = 20, Radius = 2, Long = { 0.7, 1.7 }, Lean = { 44, 66 }, At = 0.26 },
	},
	BloomWide = 0.8,
	Veil = { Color = "#FFFFFF", Clear = 0.72 },
}

-- Givre au sol : sous l'animal, puis sous elle. Largeurs × le recul de la caméra
Diamond.Frost = { Prey = 44, Queen = 26, Seconds = 1.1, Show = 0.8 }
-- Poussière de diamant dans l'air ; Near : rien à moins de tant de studs de la caméra
Diamond.Snow = { Rate = 70, Box = 46, Size = { 0.12, 0.42 }, Seconds = { 1.6, 3 }, Fall = 2.6, Near = 9 }
-- L'animal se change en diamant, du bas vers le haut
Diamond.Turn = { Seconds = 0.5, Glints = 26 }
-- Le flocon qui passe devant les yeux du joueur (Sniper) : depuis sa tête, vu de la caméra
Diamond.Flake = { From = { 0.35, 1.5, 1.5 }, To = { 0.2, -0.15, 1.5 }, Size = 0.34 }
-- Mode Lancer : la lame en vol gèle à tant de studs de l'animal
Diamond.Stop = { Gap = 4.5, Long = 8, Turns = 2.5, Power = 2 }
-- L'explosion
Diamond.Blast = {
	Pillar = { Width = 20, Height = 300, Stay = 1.3 },
	Burst = { Size = 70, Seconds = 0.7 },
	Waves = {
		{ On = "Ground", From = 4, To = 70, Seconds = 0.7, Delay = 0, Ahead = 0 },
		{ On = "Ground", From = 3, To = 44, Seconds = 0.6, Delay = 0.12, Ahead = 0 },
	},
}
-- Elle se défait en poussière, des pieds à la tête
Diamond.Leave = { At = 0.42, Seconds = 0.75, Glints = 5 }

----------------------------------------------------------------------------------------------------
-- Les plans. On : Head (le joueur), Blade, Prey (l'animal), Queen (son cœur), Face (son visage), Hand (sa main droite),
-- Feet (là où elle se pose), Both (entre elle et lui). Queen, Face, Hand et Feet grandissent avec elle

export type Shot = {
	Id: string,
	Seconds: number,
	On: string,
	Eye: { Vec3 },
	Look: { Vec3 },
	Fov: { number },
	Roll: { number }?,
	Orbit: { number }?,
	Ease: string?,
	Free: boolean?,
	Sky: { string },
	Mood: string,
	MoodSeconds: number?, -- la lumière y passe en tant de secondes
	Stars: number?,
}

Diamond.Shots = {
	-- Sniper : un flocon de diamant passe devant ses yeux
	{
		Id = "Flake",
		Seconds = 1.1,
		On = "Head",
		Eye = { { 1.1, 0.1, 5.2 }, { 0.7, 0, 4.3 } },
		Look = { { 0.1, 0.05, 0 } },
		Fov = { 34, 28 },
		Roll = { -4, 0 },
		Free = true,
		Sky = { "DiamondDusk" },
		Mood = "Freeze",
		MoodSeconds = 0.3,
	},
	-- Lancer : la lame arrive et gèle à un souffle de l'animal
	{
		Id = "Freeze",
		Seconds = 1.1,
		On = "Blade",
		Eye = { { 9, 3, -10 }, { 8, 1.2, -5 } },
		Look = { { 0, 0, 1 } },
		Fov = { 74, 52 },
		Roll = { 8, -4 },
		Ease = "Out",
		Sky = { "DiamondDusk" },
		Mood = "Freeze",
		MoodSeconds = 0.3,
	},
	-- Le givre gagne le sol sous l'animal
	{
		Id = "Frost",
		Seconds = 1,
		On = "Prey",
		Eye = { { 8, 5, -13 }, { 6, 2, -14 } },
		Look = { { 0, -0.5, 0 }, { 0, 1.5, 0 } },
		Fov = { 60, 54 },
		Orbit = { 12, -8 },
		Ease = "Out",
		Sky = { "DiamondDusk", "DiamondNight" },
		Mood = "Night",
		MoodSeconds = 0.8,
	},
	-- Le regard monte : le sceau s'ouvre, une silhouette dans la lumière
	{
		Id = "Gate",
		Seconds = 1.5,
		On = "Feet",
		Eye = { { 4, 1.2, -17 }, { 3, 1, -19 } },
		Look = { { 0, 12, 0 }, { 0, 34, 0 } },
		Fov = { 74, 66 },
		Roll = { 5, -2 },
		Ease = "Out",
		Sky = { "DiamondNight" },
		Mood = "Night",
		Stars = 1,
	},
	-- Elle descend, la caméra tourne autour d'elle
	{
		Id = "Descend",
		Seconds = 2,
		On = "Queen",
		Eye = { { 0, -3.6, 13 }, { 0, 0.6, 11 } },
		Look = { { 0, 0.6, 0 }, { 0, 0.2, 0 } },
		Fov = { 62, 52 },
		Orbit = { -20, 72 },
		Roll = { -7, 3 },
		Free = true,
		Sky = { "DiamondNight" },
		Mood = "Night",
		Stars = 1,
	},
	-- Son visage : elle ouvre les yeux
	{
		Id = "Eyes",
		Seconds = 1.15,
		On = "Face",
		Eye = { { 0.9, -0.25, 5.4 }, { 0.5, -0.1, 4.6 } },
		Look = { { 0, 0.1, 0 } },
		Fov = { 30, 24 },
		Roll = { 3, 0 },
		Free = true,
		Sky = { "DiamondNight" },
		Mood = "Night",
		Stars = 1,
	},
	-- La pointe du pied touche le sol, les cristaux jaillissent
	{
		Id = "Touch",
		Seconds = 1,
		On = "Feet",
		Eye = { { 6, 0.9, 3.6 }, { 8.4, 2, 4.6 } },
		Look = { { 0, 1.2, 0 }, { 0, 3.6, 0 } },
		Fov = { 50, 72 },
		Roll = { -6, 2 },
		Ease = "Out",
		Sky = { "DiamondNight" },
		Mood = "Night",
		Stars = 1,
	},
	-- Elle tend la main : c'est lui
	{
		Id = "Choose",
		Seconds = 1.5,
		On = "Queen",
		Eye = { { 5.6, 0.2, 5.4 }, { 4.6, 0.9, 4.6 } },
		Look = { { 0.4, 0.3, 1 }, { 0.5, 0.9, 1.3 } },
		Fov = { 72, 64 },
		Roll = { 4, -2 },
		Ease = "Out",
		Sky = { "DiamondNight" },
		Mood = "Night",
		Stars = 1,
	},
	-- Les éclats fondent sur l'animal, il se change en diamant
	{
		Id = "Whirl",
		Seconds = 1.6,
		On = "Prey",
		Eye = { { 5, 1.2, -13 }, { 4, 0, -10 } },
		Look = { { 0, 1, 0 } },
		Fov = { 72, 66 },
		Orbit = { 170, 95 },
		Roll = { -9, 4 },
		Sky = { "DiamondNight" },
		Mood = "Night",
		Stars = 1,
	},
	-- Plus rien ne bouge : elle et lui
	{
		Id = "Still",
		Seconds = 1.2,
		On = "Both",
		Eye = { { 17, 0, -1 }, { 15.6, 0.2, -1 } },
		Look = { { 0, 1.2, 0 } },
		Fov = { 58, 55 },
		Sky = { "DiamondNight", "DiamondStill" },
		Mood = "Still",
		MoodSeconds = 0.25,
		Stars = 1,
	},
	-- Sa main se referme
	{
		Id = "Close",
		Seconds = 0.75,
		On = "Hand",
		Eye = { { 2.9, 0.4, 2.6 }, { 2.4, 0.2, 2.2 } },
		Look = { { 0, 0.5, -0.3 }, { 0, 0.35, -0.2 } }, -- sa main et son visage, entre les bandes noires
		Fov = { 58, 50 },
		Roll = { -6, 0 },
		Sky = { "DiamondStill" },
		Mood = "Still",
		Stars = 1,
	},
	{
		Id = "Hit",
		Seconds = 0.62,
		On = "Prey",
		Eye = { { 13, 0.4, -3 } },
		Look = { { 0, 0.5, 0 } },
		Fov = { 58 },
		Roll = { -5 },
		Sky = { "DiamondStill" },
		Mood = "Still",
	},
	-- Il éclate, une fleur de cristal perce le ciel ; elle s'en va en poussière
	{
		Id = "Blast",
		Seconds = 2,
		On = "Both",
		Eye = { { 11, -3, -4 }, { 14, -2, -6 } },
		Look = { { 0, 1.5, 1 }, { 0, 5, 1 } },
		Fov = { 68, 80 },
		Roll = { -5, 2 },
		Ease = "Out",
		Sky = { "DiamondBlast" },
		Mood = "Blast",
		MoodSeconds = 0,
	},
} :: { Shot }
Diamond.Afar = { Skip = { Flake = true }, Only = { Freeze = true } } -- en Lancer, le joueur n'est pas là

Diamond.EyesOpenAt = 0.42 -- part du plan « Eyes »
Diamond.PointAt = 0.22 -- part de « Choose » : le bras se lève
Diamond.ConvergeAt = 0.8 -- part de « Choose » : les éclats la quittent
Diamond.TurnAt = 0.62 -- part de « Whirl » : il devient diamant
Diamond.FistAt = 0.3 -- part de « Close »

export type Timed = { Shot: Shot, At: number, Seconds: number }
export type Timeline = { Shots: { Timed }, At: { [string]: number }, Total: number }

function Diamond.timeline(afar: boolean): Timeline
	local line: Timeline = { Shots = {}, At = {}, Total = 0 }
	for _, shot in Diamond.Shots do
		if if afar then Diamond.Afar.Skip[shot.Id] else Diamond.Afar.Only[shot.Id] then
			continue
		end
		local seconds = if shot.Id == "Hit" then Impacts.Seconds[Diamond.Impact.Moment] else shot.Seconds
		table.insert(line.Shots, { Shot = shot, At = line.Total, Seconds = seconds })
		line.At[shot.Id] = line.Total
		line.Total += seconds
	end
	return line
end

return Diamond
