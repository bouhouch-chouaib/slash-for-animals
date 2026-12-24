--!strict
-- La cinématique du traîneau (doc 13 §3) : il passe toutes les quinze minutes pendant l'event de Noël. Vue par ceux qui
-- sont libres dans le lobby ; les autres n'ont que l'annonce. Sept secondes, en six plans ; la version courte garde les
-- trois derniers. Joué par SleighController, sur l'horloge du séquenceur. Positions en studs dans le monde (le couloir part
-- vers -Z), sauf « dans le repère de l'attelage » : X à sa droite, Y en haut, -Z devant.

local Sleigh = {}

Sleigh.Event = "Sleigh" -- événement de Config/Weather qui l'amène
Sleigh.Folder = "Christmas" -- modèles, sous ReplicatedStorage/Assets

-- L'attelage : mêmes unités de modélisation pour le traîneau, les rennes et leur harnais
Sleigh.Convoy = {
	Height = 13.5, -- traîneau, jusqu'au bout du sucre d'orge
	Deer = { Id = "Reindeer", Height = 9.5, Side = 3.7, Ahead = { 15.5, 24.5, 33.5 } },
	Santa = { Height = 8.4, Seat = { 0, 2.7, 0.2 }, Legs = 82, Arms = 38 }, -- assis : cuisses et bras vers l'avant (degrés)
	Gallop = { PerSecond = 2.7, Lift = 0.7, Pitch = 9 }, -- bonds, en plus de l'animation du renne
	Rein = { Color = "#FFC233", Width = 0.28, Up = 4.6 },
	Lantern = { Color = "#FFC978", Brightness = 1.3, Range = 44 },
	Silhouette = "#0D1330",
	Trail = { Color = { "#FFD25A", "#FF9A2E" }, Seconds = 0.9, Width = 1.5, Side = 2.8, Y = 0.6, Z = 7 },
	Dust = { Texture = "rbxassetid://130549754202306", Rate = 90, Size = 1.1, Life = { 0.6, 1.3 } }, -- Choreo.Sparkle
	Hoof = { Rate = 26, Size = 0.7, Life = { 0.2, 0.5 }, Color = { "#FFFFFF", "#9FE8FF" } },
}

Sleigh.Moon = {
	At = { -60, 330, -900 },
	Size = 150,
	Color = "#F0C878",
	Crater = "#CF9C4C",
	Craters = {
		{ -0.32, 0.3, 0.26 },
		{ 0.28, -0.12, 0.34 },
		{ -0.12, -0.42, 0.2 },
		{ 0.36, 0.42, 0.15 },
		{ -0.5, -0.12, 0.13 },
	}, -- droite, haut, taille (en part du rayon)
	Halo = { { 1.16, 0.86 }, { 1.4, 0.93 } }, -- taille × la lune, transparence
}

-- La nuit : ciel bleu étoilé et lumière de lune. Ciel : « HD Starry Night Skybox » (Creator Store, modèle gratuit
-- 164828287, sans script)
Sleigh.Night = {
	Skybox = {
		Bk = "rbxassetid://164821646",
		Dn = "rbxassetid://164827955",
		Ft = "rbxassetid://164821646",
		Lf = "rbxassetid://164821646",
		Rt = "rbxassetid://164821646",
		Up = "rbxassetid://164822867",
	},
	Light = {
		Lighting = {
			ClockTime = 14,
			Brightness = 1.5,
			Ambient = "#5D6CB0",
			OutdoorAmbient = "#5667AE",
			ColorShift_Top = "#1C2C66",
		},
		Atmosphere = { Density = 0, Haze = 0, Color = "#2A3A78", Offset = 0 },
		BloomEffect = { Intensity = 0.7, Size = 30, Threshold = 1.05 },
		ColorCorrectionEffect = { Saturation = 0.12, Contrast = 0.12, TintColor = "#DCE4FF" },
	},
}

Sleigh.Late = 4 -- le passage a commencé depuis plus longtemps : plus de cinématique (secondes)
Sleigh.Dark = { In = 0.18, Hold = 0.12, Out = 0.6 } -- fondu au noir : le ciel de nuit prend la place du jour
Sleigh.FlashLead = 0.3 -- l'éclair de fin commence avant la dernière image

export type Shot = { Name: string, Seconds: number, Fov: { number }, Short: boolean?, Light: { [string]: any }? }
-- `Light` : retouches de Night.Light.Lighting pendant ce plan
Sleigh.Shots = {
	{ Name = "Hush", Seconds = 1.3, Fov = { 64, 58 } },
	{ Name = "Moon", Seconds = 1.3, Fov = { 15, 12.5 } },
	{
		Name = "Gallop",
		Seconds = 1.7,
		Fov = { 72, 54 },
		Light = { Brightness = 2.4, Ambient = "#A3AEEA", OutdoorAmbient = "#98A6EA" },
	},
	{ Name = "Tree", Seconds = 1.7, Fov = { 72, 68 }, Short = true },
	{
		Name = "Gifts",
		Seconds = 1.5,
		Fov = { 58, 50 },
		Short = true,
		Light = { Brightness = 2.2, Ambient = "#8E9CE0", OutdoorAmbient = "#8494DE" },
	},
	{ Name = "Away", Seconds = 1.5, Fov = { 62, 70 }, Short = true },
} :: { Shot }

-- 1. La nuit tombe : derrière l'épaule du joueur, le regard monte vers la lune
Sleigh.Hush = { Back = 9, Side = 3, Up = 1.6, Rise = 1.5, From = 60, To = 0 } -- From, To : sous la lune (studs)
-- 2. L'attelage devant la lune
Sleigh.MoonShot = { Eye = { 0, 110, 40 }, Distance = 430, Half = 52, Below = 8, Arc = 7 }
-- 3. Au ras des rennes, au-dessus des nuages (repère de l'attelage)
Sleigh.Gallop = {
	Altitude = 760,
	Speed = 95, -- studs par seconde
	Eye = { { 12, 2.4, -46 }, { 14.5, 3.6, -27 }, { 12.5, 9.4, -11 } },
	Look = { { 2, 5.4, -33 }, { 1, 6, -17 }, { 0, 7.6, 0.5 } },
	Turn = 0.52, -- quand le Père Noël se retourne vers nous, en part du plan
	Clouds = {
		Count = 34,
		Width = 170,
		Below = { 14, 46 },
		Size = { 14, 34 },
		Colors = { "#C9D7FF", "#9DB2F0", "#E6EDFF" },
	},
	Flakes = { Count = 170, Width = 60, Height = 34, Size = { 0.18, 0.5 } },
}
-- 4. En contre-plongée, il rase le grand sapin, qui s'allume de bas en haut
Sleigh.Tree = {
	Eye = { 60, 17.4, 50 },
	Look = { { 84, 34, 16 }, { 68, 50, 17 } },
	Path = { { 220, 96, -61 }, { 150, 74, -15 }, { 88, 58, 13 }, { 20, 70, 17 }, { -80, 110, -1 } },
	From = 0.12, -- part du plan où il arrive…
	To = 0.86, -- …et où il a disparu : ensuite, le silence
	Pass = 0.5, -- il est au-dessus de l'étoile
	Lights = { 0.05, 0.46 }, -- du premier étage au dernier
	Shake = { 1.5, 0.45 },
	Gust = 150, -- flocons soulevés
}
-- 5. Le temps ralentit : les cadeaux sortent de la hotte, l'étoile brille, les parachutes claquent
Sleigh.Gifts = {
	At = { 30, 66, 20 },
	Heading = { -0.9, 0.06, -0.42 }, -- même sens que le plan d'avant et que celui d'après
	Drift = 9, -- studs parcourus pendant le plan
	Slow = 0.16, -- vitesse du galop
	Eye = { { -6, -12, 56 }, { -1, -9, 49 } }, -- depuis le traîneau, dans le monde
	Look = { { -3, 13, 0 }, { -1, 15.5, 0 } },
	Moon = 2.7, -- la lune est plus grosse derrière lui
	Out = 0.42, -- fin de l'envol, en part du plan
	Glint = 0.58,
	Chute = 0.68,
	Stagger = 0.025,
	-- modèle, position finale au-dessus de la hotte (droite, haut, vers nous), hauteur
	List = {
		{ "GiftRed", -19, 4, 4, 4.4 },
		{ "GiftGold", -12, 9.5, 7, 4.8 },
		{ "GiftStar", 0, 10, 14, 6.6 },
		{ "GiftRed", 11, 9, 6, 4.4 },
		{ "GiftGold", 20, 5, 8, 4.8 },
		{ "GiftRed", -6.5, 14.5, -5, 4.2 },
		{ "GiftRed", 6.5, 14.8, -4, 4.2 },
	},
}
-- 6. Il plonge dans le couloir ; les cadeaux descendent sur le lobby
Sleigh.Away = {
	Eye = { { 4, 62, 122 }, { 2, 66, 128 } },
	Look = { { 0, 40, -30 }, { 0, 38, -90 } },
	Path = { { 40, 70, 74 }, { 18, 58, 16 }, { 0, 46, -60 }, { 0, 38, -230 }, { 0, 66, -520 }, { 0, 120, -760 } },
	Ease = 1.9,
	Fall = 9, -- studs par seconde
	-- modèle, X, hauteur, Z, taille
	List = {
		{ "GiftRed", -40, 54, 52, 6 },
		{ "GiftStar", -15, 49, 72, 7.5 },
		{ "GiftGold", 22, 57, 58, 6.4 },
		{ "GiftRed", 46, 50, 36, 6 },
		{ "GiftRed", 10, 62, 10, 6 },
		{ "GiftGold", -28, 64, 8, 6.4 },
		{ "GiftRed", -72, 58, 14, 6 },
		{ "GiftRed", 74, 60, 30, 6 },
	},
}
Sleigh.Chute = { Height = 1.75, Up = 0.9 } -- parachute : × la taille du cadeau, et où il s'accroche

-- Sons (Config/SoundCues) : à leur plan, à cette part
Sleigh.Sounds = {
	{ "sleigh_night", "Hush", 0 },
	{ "sleigh_moon", "Moon", 0 },
	{ "sleigh_gallop", "Gallop", 0 },
	{ "sleigh_hoho", "Gallop", 0.45 }, -- il se retourne vers nous
	{ "sleigh_lights", "Tree", 0.03 },
	{ "sleigh_pass", "Tree", 0.42 },
	{ "sleigh_silence", "Tree", 0.88 },
	{ "sleigh_gifts", "Gifts", 0.02 },
	{ "sleigh_glint", "Gifts", 0.57 },
	{ "sleigh_chutes", "Gifts", 0.67 },
	{ "sleigh_away", "Away", 0 },
	{ "sleigh_hoho_away", "Away", 0 },
}

return Sleigh
