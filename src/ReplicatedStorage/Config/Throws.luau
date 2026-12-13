--!strict
-- Lancers d'arme sur l'animal, montés en plusieurs plans (doc 02 §8, doc 07 §C1). Le joueur ne va pas au
-- contact : il lance son arme. Le résultat est déjà décidé par le serveur ; rien ici ne le change.
-- Une scène = la suite de ses plans. `Long` : seulement pour une grosse prise (paliers 3 et 4) ; `Awake` :
-- seulement si la chance tirée est parmi les meilleures de cette lame (Awake.Share).
-- Les lames sans scène gardent l'ancienne attaque (Config/Cinematic.Tiers).
-- Module pur : lu aussi par les tests.

export type Vec3 = { number } -- { vers la droite, en haut, vers l'animal }, vu depuis le joueur
export type Shot = {
	Id: string,
	Seconds: number,
	LongSeconds: number?, -- durée pour une grosse prise
	Awake: boolean?,
	On: string, -- ce que le plan suit : Body, Face, Hand, Blade, Prey
	Eye: { Vec3 }, -- du début à la fin du plan, depuis ce point
	Look: { Vec3 },
	Fov: { number },
	Roll: { number }?, -- degrés
	Orbit: { number }?, -- la caméra tourne autour (degrés)
	Ease: string?, -- "Out" : arrive vite puis se pose ; "In" : s'emballe ; sinon régulier
}
-- Trajet de la lame. Plant : droit dans l'animal, elle se plante derrière lui ; Cross : elle le traverse, fait
-- demi-tour et le retraverse ; Boomerang : à plat, elle tourne autour de lui ; Bounce : elle rebondit dessus
export type Flight = {
	Kind: string,
	Scale: number, -- exagération de manga : elle est plus grande en vol qu'en main
	Power: number, -- elle accélère jusqu'à l'animal
	Turns: number, -- tours par seconde
}
-- Fin de scène : ce qui arrive à l'animal entre l'impact et l'œuf. Tout se combine ; sans Fire, il part en fumée
export type Finish = {
	Fire: boolean?, -- cercle de feu et éruption (RingOfFire)
	Cuts: { Count: number, Length: number, Last: { number } }?, -- traits : tant pendant la technique, puis ces angles
	Flakes: { Count: number, Colors: { string }, Height: number }?, -- feuilles ou pétales en tourbillon
	Shock: boolean?, -- le sol éclate sous lui
	Lift: number, -- il est soulevé (part de sa hauteur)…
	Shiver: number, -- …et tremble (studs)
}
export type Scene = {
	Shots: { Shot },
	Signature: string,
	Colors: { string }, -- clair (traits de vitesse), couleur de la lame, sombre
	Flight: Flight,
	Finish: Finish,
	Poses: { Coil: string, Release: string }, -- Config/ThrowPoses
	Recall: { At: number, Seconds: number }, -- rappel de la lame, après la réception
	Sky: string?, -- Throws.Skies ; sans : la scène se joue de jour
	AwakeSky: string?, -- celui de la lame éveillée
}

local Throws = {}

-- Lame éveillée : la chance tirée est dans cette part des meilleurs tirages possibles de la lame, ou le lancer
-- était EXCEPTIONNEL. Un simple dé à six faces s'éveille donc sur un 6.
Throws.Awake = {
	Share = 0.2,
	Grow = 1.87, -- la lame devient géante pendant le vol
	Blast = 1.5, -- l'explosion grandit d'autant…
	FarBlast = 1.5, -- …et encore, vue de loin
}

Throws.LongTier = 3 -- à partir de ce palier, la scène est en version longue

-- Places, en studs. Tout ce qui entoure l'animal grandit avec lui (Cinematic.scaleFor).
Throws.Stage = {
	Sky = { Back = 36, Height = 18 }, -- d'où le joueur lance…
	Fall = 1.6, -- …en tombant tout doucement (studs/s)
	MaxScale = 1.7, -- un très grand animal n'éloigne pas plus le joueur
	Frame = { Long = 8, Height = 7 }, -- un animal plus long ou plus haut (studs) fait reculer la caméra d'autant
	Circle = 5.6, -- rayon de la scène autour de l'animal, × son échelle…
	Around = 0.62, -- …et au moins cette part de sa longueur
	Land = { Back = 6.5, Side = 1.6 }, -- où il se pose : au-delà du cercle, dos à l'animal
	WallMargin = 3,
}

-- Vol de la lame
Throws.Flight = {
	PlantAhead = 1, -- elle se plante derrière lui, à cette part du rayon du cercle
	PlantDepth = 0.33, -- part de sa longueur qui s'enfonce
	PlantLean = 22, -- degrés
	Return = { Height = 7, Turns = 2.5 }, -- retour à la main : hauteur de l'arc, tours
	-- En studs, × l'échelle de l'animal. Hang : elle fait demi-tour en l'air jusque-là après le début du plan
	Cross = { Out = 10, Out2 = 8, OutSeconds = 0.16, Hang = 0.14, PassSeconds = 0.16 },
	Boomerang = { Bow = 9, Orbit = 5, Turns = 2.2, Wave = 1.2, JoinSeconds = 0.14 }, -- Turns : tours par seconde autour de lui
	Bounce = { Height = 13, Turns = 2.4 },
}

-- Poussière soulevée par la lame qui se plante, et par la réception
Throws.Dust = { Count = 10, Ring = 2.5, Size = { 2, 3.5 }, Speed = { 5, 12 } }
Throws.ScorchStay = 2.2 -- la brûlure reste après la scène

-- Image d'impact : silhouettes sur fond uni, comme une case de manga
Throws.Plate = {
	Dark = 0.06, -- d'abord fond d'encre et silhouettes blanches…
	Light = 0.1, -- …puis l'inverse, avec les lignes
	Distance = 14, -- le fond est à cette distance derrière le sujet (studs)
}

Throws.Rush = { Count = 46, EverySeconds = 0.045, Inner = 0.42, Length = { 0.25, 0.6 }, Width = { 2, 7 } }

-- Regard du joueur : l'image se referme en une bande penchée
Throws.Band = { Height = 0.3, Angle = -5, Seconds = 0.12 }

-- Le ciel s'éteint pendant la scène (par-dessus l'éclairage du biome, LightingController:SetMood). Le jour revient
-- d'un coup avec l'œuf. La lumière ambiante est assez claire pour lire les visages sans les lumières posées : en
-- qualité basse, Roblox les coupe
local function night(air: string): { [string]: { [string]: any } }
	return {
		Lighting = {
			ClockTime = 0,
			Brightness = 0.5,
			Ambient = "#86737F",
			OutdoorAmbient = "#86737F",
			ColorShift_Top = "#000000",
		},
		Atmosphere = { Density = 0.36, Haze = 2.2, Offset = 0, Color = air },
		ColorCorrectionEffect = { Saturation = 0.12, Contrast = 0.1, TintColor = "#FFFFFF" },
	}
end
-- Le ciel derrière tout : un dégradé, du pied de l'horizon au zénith
Throws.Sky = { Distance = 420, Height = 900, Foot = -120 }
Throws.Skies = {
	Ember = { -- braise
		Mood = night("#5A1A2A"),
		Colors = { "#FF6A1C", "#9C1F16", "#3A0E22", "#0D0914" },
		At = { 0.16, 0.24, 0.42, 1 },
	},
	Steel = { -- nuit d'orage, bleu acier
		Mood = night("#1C3158"),
		Colors = { "#8FD0FF", "#2E6BB8", "#142A5C", "#070B1C" },
		At = { 0.15, 0.23, 0.42, 1 },
	},
	Ink = { -- encre : une lame simple s'éveille
		Mood = night("#33234F"),
		Colors = { "#C9A2FF", "#6A3FA8", "#2A1850", "#0B0718" },
		At = { 0.15, 0.23, 0.42, 1 },
	},
	Dusk = { -- soir rose (dojo)
		Mood = night("#5A2446"),
		Colors = { "#FFB08A", "#D9578A", "#54205A", "#140A20" },
		At = { 0.16, 0.25, 0.44, 1 },
	},
} :: { [string]: { Mood: { [string]: { [string]: any } }, Colors: { string }, At: { number } } }

-- Lumières posées pour la caméra, en studs { droite, haut, vers l'animal } : sur le joueur dans le ciel, sur
-- l'animal (× son échelle), puis sur le visage du joueur posé
Throws.Lights = {
	Sky = { At = { 3.5, 1.5, 6 }, Brightness = 1, Range = 16, Color = "#FFE3C4" },
	Prey = { At = { 5, 4, -8 }, Brightness = 0.9, Range = 18, Color = "#FFE3C4" },
	Land = { At = { 2.5, 1.5, -5 }, Brightness = 0.8, Range = 11, Color = "#FFD9B8" },
}

-- Cercle de feu (Croc de Braise)
Throws.RingOfFire = {
	Height = 5.6,
	Panels = 22,
	Periods = 2, -- le dessin fait tant de fois le tour
	Overlap = 1.06,
	DrawSeconds = 0.34, -- le feu court le long du cercle, des deux côtés de la lame
	CloseSeconds = 0.4, -- puis il se referme…
	CloseRadius = 0.46, -- …jusqu'à cette part de son rayon…
	CloseHeight = 1.9, -- …en montant d'autant
	Spin = 34, -- degrés par seconde
	Scorch = 2.55, -- largeur de la brûlure, en rayons
	Light = { Color = "#FF7A2B", Brightness = 1.6, Range = 22 },
	Blast = { Width = 34, Sink = 0.16, Seconds = 1.05, Light = 3.5, Range = 50 },
	-- Planes : le même dessin, croisé autour de l'axe du vol ; Nose : la pointe dépasse du feu d'autant
	Comet = { Length = 9, Width = 0.2, Planes = 2, Nose = -0.3, Light = 1.5 },
}

-- Traits de lame sur l'animal
Throws.Cuts = {
	Draw = 0.06, -- le trait file d'un bout à l'autre…
	Stay = 0.28, -- …puis s'amincit
	Width = 0.1, -- part de sa longueur
	Share = 0.72, -- les traits de la technique tiennent dans cette part du plan
	Spread = 0.22, -- écart de chacun au milieu de l'animal (part de sa hauteur)
	LastScale = 1.9, -- ceux de la fin sont plus longs…
	LastSeconds = 0.5, -- …et restent plus longtemps
}

-- Feuilles et pétales
Throws.Flakes = {
	Size = { 1.5, 0.12, 0.75 }, -- ovale et plate
	Radius = { 0.3, 0.95 }, -- parts du rayon de la scène
	Spin = { 1.1, 1.9 }, -- tours par seconde
	GrowSeconds = 0.4,
	Tight = 0.6, -- le tourbillon se resserre pendant le rappel
	BlastSpeed = { 16, 34 }, -- studs/s, à l'explosion
}

-- Sol qui éclate : onde, fissures, dalles (DashFx)
Throws.Shock = {
	Hit = { -- elle cogne l'animal
		{ On = "Body", From = 2, To = 15, Seconds = 0.34, Delay = 0, Ahead = 0 },
		{ On = "Body", From = 1, To = 9, Seconds = 0.3, Delay = 0.07, Ahead = 1 },
	},
	Waves = {
		{ On = "Ground", From = 3, To = 26, Seconds = 0.5, Delay = 0, Ahead = 0 },
		{ On = "Ground", From = 2, To = 17, Seconds = 0.45, Delay = 0.09, Ahead = 0 },
	},
	Ring = {
		At = 0,
		Radius = 5.4,
		Slabs = 13,
		Width = { 1.6, 2.6 },
		Depth = { 1.6, 2.4 },
		Thickness = 0.8,
		Tilt = { 24, 44 },
		Rise = { 0.5, 1.2 },
	},
	Cracks = { Size = 20, GrowSeconds = 0.14, Glow = 0.7, Pit = 4 },
	Bits = { Count = 18, Size = { 0.2, 0.6 }, Speed = { 24, 50 }, Seconds = 0.9 },
}

-- Fin sans feu : fumée, cubes, onde
Throws.Puff = {
	Cloud = { Count = 24, Ring = 0.8, Size = { 0.55, 0.95 }, Speed = { 3, 9 } }, -- fumée qui l'avale ; Ring et Size × sa hauteur
	Cubes = 12, -- par couleur
	Size = 0.45,
	Waves = { { On = "Ground", From = 3, To = 30, Seconds = 0.5, Delay = 0, Ahead = 0 } },
	Dust = { Count = 14, Ring = 4, Size = { 3, 5 }, Speed = { 10, 22 } },
}

-- Images dessinées par tools/vfx/throw_fire.py, publiées le 13 déc. 2026
Throws.Textures = {
	Wall = { -- 1 colonne x 4 lignes
		"rbxassetid://101101478774392",
		"rbxassetid://84816434644788",
		"rbxassetid://83154257212172",
		"rbxassetid://126472352836105",
	},
	Burst = { -- 2 x 2
		"rbxassetid://138904531146798",
		"rbxassetid://107152811778011",
		"rbxassetid://115286160322268",
		"rbxassetid://122107551937342",
	},
	Comet = "rbxassetid://75948495158641", -- 2 x 4
	Scorch = "rbxassetid://107656229423442",
}
Throws.Sheets = {
	Wall = { Cell = { 1024, 256 }, Columns = 1, Rows = 4, Rate = 16 },
	Burst = { Cell = { 512, 512 }, Columns = 2, Rows = 2, Rate = 17 },
	Comet = { Cell = { 512, 256 }, Columns = 2, Rows = 4, Rate = 16 },
}

-- Scène du katana : dégainé du feu, tir tendu comme une flèche, rappel de la lame
local katana: { Shot } = {
	-- Les yeux, dans une bande : la lame s'éveille
	{
		Id = "Eyes",
		Seconds = 0.75,
		Awake = true,
		On = "Face",
		Eye = { { 0.5, 0.05, 5.4 }, { 0.2, 0.05, 4.6 } },
		Look = { { 0, 0.05, 0 } },
		Fov = { 17, 13 },
	},
	-- La main : le feu court de la garde à la pointe, la caméra le suit
	{
		Id = "Hand",
		Seconds = 0.6,
		On = "Hand",
		Eye = { { 0.5, 0.5, 3.1 }, { -2.2, 0.35, 3.3 } },
		Look = { { -0.2, 0.1, 0 }, { -2.3, 0.2, 0 } },
		Fov = { 44, 40 },
		Roll = { -5, 4 },
		Ease = "Out",
	},
	-- L'élan : il se tord en arrière, vu d'en dessous
	{
		Id = "Coil",
		Seconds = 0.62,
		On = "Body",
		Eye = { { 2, -2.8, 6.6 }, { 1.5, -2.3, 5 } },
		Look = { { 0.5, 0.6, 0 } },
		Fov = { 62, 56 },
		Roll = { -6, -13 },
		Ease = "Out",
	},
	-- Le départ : image figée
	{
		Id = "Release",
		Seconds = 0.36,
		On = "Body",
		Eye = { { 8.8, 0.4, 3.4 }, { 8.5, 0.3, 4 } },
		Look = { { 0, 0, 2.4 } },
		Fov = { 54 },
		Roll = { -8 },
	},
	-- Le vol : la caméra est aspirée derrière la lame
	{
		Id = "Chase",
		Seconds = 0.62,
		LongSeconds = 0.78,
		On = "Blade",
		Eye = { { 3, 2.6, -4.6 }, { 2.3, 1.9, -2.6 } },
		Look = { { -0.3, -0.2, 12 } },
		Fov = { 60, 96 },
		Roll = { 4, -14 },
		Ease = "In",
	},
	-- L'impact : de profil, elle le traverse
	{
		Id = "Pierce",
		Seconds = 0.46,
		On = "Prey",
		Eye = { { 10.5, 0.4, 1.6 }, { 10, 0.2, 2.4 } },
		Look = { { 0, 0.1, 0.8 } },
		Fov = { 48, 44 },
		Roll = { 9, 6 },
	},
	-- La technique : le cercle se dessine, tourne et se referme
	{
		Id = "Mark",
		Seconds = 1,
		LongSeconds = 1.6,
		On = "Prey",
		Eye = { { 2, 0.6, -16 }, { 2, 6.5, -15.5 } },
		Look = { { 0, 1.6, 0 }, { 0, 1.2, 0 } },
		Fov = { 62, 56 },
		Roll = { -6, 0 },
		Orbit = { -28, 46 },
		Ease = "Out",
	},
	-- Il se pose de dos et rappelle sa lame
	{
		Id = "Catch",
		Seconds = 1.05,
		On = "Body",
		Eye = { { 1.9, -1.7, -7.4 }, { 1.5, -1.7, -6.2 } },
		Look = { { 0.1, 1, 0 } },
		Fov = { 52, 47 },
		Ease = "Out",
	},
	-- Tout explose derrière lui
	{
		Id = "Blast",
		Seconds = 0.9,
		On = "Body",
		Eye = { { 1.5, -1.7, -7 }, { 2.2, -1.5, -13 } },
		Look = { { -0.2, 2.6, 0 }, { -0.2, 5.5, 0 } },
		Fov = { 58, 70 },
		Roll = { 0, -4 },
		Ease = "Out",
	},
	-- Vu de très loin, au ras du sol : la colonne dépasse les falaises
	{
		Id = "Far",
		Seconds = 1.05,
		Awake = true,
		On = "Prey",
		Eye = { { 5, -1, -44 }, { 5, -0.5, -52 } },
		Look = { { 0, 13, 0 }, { 0, 16, 0 } },
		Fov = { 60, 64 },
		Roll = { 3 },
	},
}

-- Les plans d'une autre lame : ceux du katana qu'elle garde, avec ses changements
local function take(changes: { [string]: { [string]: any } }): { Shot }
	local list: { Shot } = {}
	for _, base in katana do
		local change = changes[base.Id]
		if change then
			local shot: any = table.clone(base :: any)
			shot.LongSeconds = nil
			for key, value in change do
				shot[key] = value
			end
			table.insert(list, shot)
		end
	end
	return list
end

-- Lames qui ont leur scène. Plus la lame est rare, plus la scène est longue et le décor change
Throws.Scenes = {
	-- Canif : sec et rapide, pointe en avant ; un seul grand trait, l'animal part en fumée
	PocketKnife = {
		Shots = take({
			Eyes = { Seconds = 0.55 },
			Coil = { Seconds = 0.4 },
			Release = { Seconds = 0.3 },
			Chase = { Seconds = 0.34, LongSeconds = 0.5 },
			Pierce = { Seconds = 0.46, LongSeconds = 0.6 },
			Catch = { Seconds = 0.74 },
			Blast = { Seconds = 0.6 },
		}),
		Signature = "WhiteSlash",
		Colors = { "#FFFFFF", "#6FB2FF", "#2E6FC4" },
		Flight = { Kind = "Plant", Scale = 2, Power = 1.2, Turns = 0 },
		Finish = { Cuts = { Count = 0, Length = 9, Last = { -24 } }, Lift = 0, Shiver = 0 },
		Poses = { Coil = "KnifeCoil", Release = "Release" },
		Recall = { At = 0.2, Seconds = 0.26 },
		AwakeSky = "Ink",
	},
	-- Couteau de chasse : il traverse, fait demi-tour et retraverse ; deux traits en croix
	HunterKnife = {
		Shots = take({
			Eyes = { Seconds = 0.55 },
			Coil = { Seconds = 0.42 },
			Release = { Seconds = 0.3 },
			Chase = { Seconds = 0.36, LongSeconds = 0.5 },
			Pierce = { Seconds = 0.42 },
			Mark = {
				Seconds = 0.62,
				LongSeconds = 0.8,
				Eye = { { -6, 1.5, -13 }, { -4.5, 0.6, -11.5 } },
				Look = { { 0.6, 1, 0 }, { 0, 0.3, 0 } },
				Roll = { 8, 3 },
				Orbit = { 0, 14 },
			},
			Catch = { Seconds = 0.8 },
			Blast = { Seconds = 0.65 },
		}),
		Signature = "CrossSlash",
		Colors = { "#FFE7CC", "#E39A63", "#A0522D" },
		Flight = { Kind = "Cross", Scale = 1.9, Power = 1.2, Turns = 0 },
		Finish = { Cuts = { Count = 0, Length = 9, Last = { -38, 38 } }, Lift = 0, Shiver = 0.06 },
		Poses = { Coil = "KnifeCoil", Release = "Release" },
		Recall = { At = 0.22, Seconds = 0.28 },
		AwakeSky = "Ink",
	},
	-- Machette : lancée à plat, elle tourne autour de l'animal et soulève une tempête de feuilles, puis revient
	BushMachete = {
		Shots = take({
			Eyes = { Seconds = 0.6 },
			Coil = { Seconds = 0.5 },
			Release = { Seconds = 0.32 },
			Chase = {
				Seconds = 0.52,
				LongSeconds = 0.66,
				Eye = { { 1.5, 3.4, -6.5 }, { 1, 2.4, -4.6 } },
				Look = { { -0.5, -0.4, 12 } },
			},
			Pierce = { Seconds = 0.38 },
			Mark = { Seconds = 0.85, LongSeconds = 1.4 },
			Catch = { Seconds = 0.92 },
			Blast = { Seconds = 0.75 },
		}),
		Signature = "LeafStorm",
		Colors = { "#E4FFD6", "#12A05C", "#0B5E38" },
		Flight = { Kind = "Boomerang", Scale = 1.5, Power = 1.3, Turns = 4.5 },
		Finish = {
			Flakes = { Count = 90, Colors = { "#2FB35E", "#7BD14A", "#12804A", "#C8DB4E" }, Height = 11 },
			Cuts = { Count = 3, Length = 8, Last = { 6 } },
			Lift = 0.4,
			Shiver = 0.12,
		},
		Poses = { Coil = "SideCoil", Release = "SideRelease" },
		Recall = { At = 0.3, Seconds = 0.32 },
		AwakeSky = "Ink",
	},
	-- Bokken : du bois, il ne coupe pas ; il cogne, rebondit très haut, et l'onde de choc soulève l'animal
	DojoBokken = {
		Shots = take({
			Eyes = { Seconds = 0.65 },
			Coil = { Seconds = 0.56 },
			Release = { Seconds = 0.36 },
			Chase = { Seconds = 0.5, LongSeconds = 0.62 },
			Pierce = { Seconds = 0.42 },
			Mark = {
				Seconds = 0.85,
				LongSeconds = 1.3,
				Eye = { { 4, -0.4, -15 }, { 3, 2.4, -17 } },
				Look = { { 0, 1.4, 0 }, { 0, 2.6, 0 } },
				Orbit = { -12, 16 },
			},
			Catch = { Seconds = 0.95 },
			Blast = { Seconds = 0.8 },
		}),
		Signature = "DojoShockwave",
		Colors = { "#FFE3EE", "#FF8FBE", "#C24D86" },
		Flight = { Kind = "Bounce", Scale = 1.5, Power = 1.5, Turns = 0.6 },
		Finish = {
			Shock = true,
			Flakes = { Count = 76, Colors = { "#FF8FBE", "#FFC1DA", "#FFE3EE", "#F2689F" }, Height = 12 },
			Lift = 0.85,
			Shiver = 0,
		},
		Poses = { Coil = "OverheadCoil", Release = "Release" },
		Recall = { At = 0.3, Seconds = 0.32 },
		AwakeSky = "Dusk",
	},
	-- Wakizashi d'argent : un éclair d'acier. La lame est déjà passée quand les coupes apparaissent, une à une
	SilverWakizashi = {
		Shots = take({
			Eyes = { Seconds = 0.7 },
			Hand = { Seconds = 0.5 },
			Coil = { Seconds = 0.54 },
			Release = { Seconds = 0.36 },
			Chase = { Seconds = 0.34, LongSeconds = 0.46, Fov = { 66, 104 } },
			Pierce = { Seconds = 0.44 },
			Mark = {
				Seconds = 0.95,
				LongSeconds = 1.5,
				Eye = { { 2, 0.4, -13.5 }, { 1.4, 0.4, -11.5 } },
				Look = { { 0, 0.6, 0 }, { 0, 0.4, 0 } },
				Fov = { 56, 50 },
				Orbit = { -10, 8 },
				Ease = "Line",
			},
			Catch = { Seconds = 1 },
			Blast = { Seconds = 0.85 },
		}),
		Signature = "LightningDraw",
		Colors = { "#EAF6FF", "#4FA8FF", "#1F5FC0" },
		Flight = { Kind = "Plant", Scale = 1.6, Power = 1.1, Turns = 0 },
		Finish = { Cuts = { Count = 7, Length = 10, Last = { -32, 12, 58 } }, Lift = 0.1, Shiver = 0.1 },
		Poses = { Coil = "HipCoil", Release = "Release" },
		Recall = { At = 0.32, Seconds = 0.3 },
		Sky = "Steel",
	},
	-- Croc de Braise : flèche de feu, cercle de flammes, éruption
	EmberFang = {
		Shots = katana,
		Signature = "RingOfFire",
		Colors = { "#FFF3B0", "#FF8A1F", "#E3260C" },
		Flight = { Kind = "Plant", Scale = 1.5, Power = 1.5, Turns = 1.5 },
		Finish = { Fire = true, Lift = 0.34, Shiver = 0.12 },
		Poses = { Coil = "Coil", Release = "Release" },
		Recall = { At = 0.34, Seconds = 0.34 },
		Sky = "Ember",
	},
} :: { [string]: Scene }

-- Plans joués, avec leur début (s), et la durée totale. `BlastAt` : l'explosion, qui emporte l'animal
export type Timed = { Shot: Shot, At: number, Seconds: number }
export type Timeline = { Shots: { Timed }, Total: number, BlastAt: number, At: { [string]: number } }

function Throws.timeline(scene: Scene, tier: number, awake: boolean): Timeline
	local long = tier >= Throws.LongTier
	local list: { Timed } = {}
	local at: { [string]: number } = {}
	local t = 0
	for _, shot in scene.Shots do
		if not shot.Awake or awake then
			local seconds = if long then shot.LongSeconds or shot.Seconds else shot.Seconds
			table.insert(list, { Shot = shot, At = t, Seconds = seconds })
			at[shot.Id] = t
			t += seconds
		end
	end
	return { Shots = list, Total = t, BlastAt = at.Blast or t, At = at }
end

return Throws
