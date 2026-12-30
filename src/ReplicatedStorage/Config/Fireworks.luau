--!strict
-- Feux d'artifice du Nouvel An (doc 14 §1 et §12), tirés par Controllers/Fireworks : au-dessus du portail quand il s'ouvre, en
-- grand à minuit, et au bout des lancers de l'épée Bouquet Final. Images : celles de Config/BossFx (Textures).
-- Une fusée : une mèche qui monte, un éclat, une boule d'étoiles, puis des points qui crépitent là où elles s'éteignent.
-- Doc 03 : ni rouge, ni rose vif, aucune forme liquide.

local Fireworks = {}

export type Kind = { Tint: Color3, Core: Color3, Star: string }
Fireworks.Kinds = {
	Gold = { Tint = Color3.fromRGB(255, 190, 70), Core = Color3.fromRGB(255, 240, 200), Star = "Willow" },
	Cyan = { Tint = Color3.fromRGB(96, 214, 255), Core = Color3.fromRGB(226, 250, 255), Star = "Peony" },
	Violet = { Tint = Color3.fromRGB(184, 132, 255), Core = Color3.fromRGB(240, 228, 255), Star = "Peony" },
	Mint = { Tint = Color3.fromRGB(110, 240, 176), Core = Color3.fromRGB(226, 255, 240), Star = "Peony" },
} :: { [string]: Kind }
Fireworks.Order = { "Gold", "Cyan", "Violet", "Mint" }

-- Recettes de particules, comme celles de Config/BossFx.Emitters ; tailles pour une échelle de 1
Fireworks.Recipes = {
	-- Traîne de la fusée
	Tail = {
		Texture = "Spark",
		Size = { { 0, 1.1 }, { 1, 0 } },
		Life = { 0.35, 0.7 },
		Speed = { 1, 5 },
		Spread = 180,
		Drag = 1,
		Fall = 18,
		Along = true,
		Bright = 3,
	},
	-- L'éclat au centre
	Flash = {
		Texture = "Contact",
		Size = { { 0, 4 }, { 0.3, 24 }, { 1, 0 } },
		Life = { 0.22, 0.3 },
		Speed = { 0, 0 },
		Spread = 0,
		Bright = 3,
	},
	-- Boule d'étoiles bien ronde : toutes partent à la même vitesse
	Peony = {
		Texture = "Spark",
		Size = { { 0, 2 }, { 0.6, 1.5 }, { 1, 0 } },
		Squash = 2,
		Life = { 1, 1.5 },
		Speed = { 44, 48 },
		Spread = 180,
		Drag = 2.4,
		Fall = 9,
		Along = true,
		Bright = 2.2,
	},
	-- Saule : retombe longtemps
	Willow = {
		Texture = "Spark",
		Size = { { 0, 1.8 }, { 0.5, 1.4 }, { 1, 0 } },
		Squash = 2.4,
		Life = { 1.5, 2.3 },
		Speed = { 38, 46 },
		Spread = 180,
		Drag = 2.1,
		Fall = 16,
		Along = true,
		Bright = 2.2,
	},
	-- Points qui crépitent, dans toute la boule
	Crackle = {
		Texture = "Contact",
		Size = { { 0, 0 }, { 0.4, 2.6 }, { 1, 0 } },
		Life = { 0.12, 0.26 },
		Speed = { 0, 2 },
		Spread = 180,
		Bright = 3,
	},
	-- Gerbe du sol : fontaine d'étincelles
	Fountain = {
		Texture = "Spark",
		Size = { { 0, 0.8 }, { 0.7, 0.5 }, { 1, 0 } },
		Squash = 2.2,
		Life = { 0.6, 1.1 },
		Speed = { 26, 38 },
		Spread = 13,
		Drag = 0.6,
		Fall = 42,
		Along = true,
		Bright = 2.6,
	},
} :: { [string]: any }

Fireworks.Burst = {
	Stars = 64,
	Inner = 20, -- petite boule claire à l'intérieur
	InnerScale = 0.5,
	Crackle = { Count = 34, After = 0.55, Seconds = 0.7, Radius = 15 },
	Light = { Range = 46, Bright = 3, Seconds = 0.7 },
	Keep = 3.4, -- secondes avant de retirer la fusée
	TailRate = 46,
}
Fireworks.MaxDistance = 420 -- plus loin de la caméra, rien n'est tiré (studs)

-- Un départ : { seconde, côté, hauteur, profondeur, couleur, échelle }, dans le repère du portail (devant = -Z)
export type Shot = { any }
Fireworks.Rise = 0.75

-- Quand le portail s'ouvre
Fireworks.Opening = {
	{ 0, -13, 38, 4, "Gold", 1 },
	{ 0.15, 13, 40, 4, "Cyan", 1 },
	{ 0.9, 0, 52, 6, "Violet", 1.3 },
	{ 1.7, -20, 46, 8, "Mint", 0.9 },
	{ 1.95, 20, 44, 8, "Gold", 0.9 },
	{ 3, 0, 48, 6, "Gold", 1.5 },
} :: { Shot }

-- Tant qu'il est ouvert, une fusée de temps en temps
Fireworks.Between = { Every = { 5, 8 }, Side = 20, High = { 40, 54 }, Deep = 8, Scale = { 0.7, 1.1 } }

-- L'épée Bouquet Final (Config/Blades.Event) ---------------------------------------------------------
-- En main : de temps en temps, un tout petit feu d'artifice part de sa pointe
Fireworks.Held = {
	GrandFinale = { Every = { 3.5, 7 }, Up = { 2, 4.5 }, Side = 2.5, Scale = { 0.1, 0.16 }, Rise = 0.4, Range = 90 },
} :: { [string]: { [string]: any } }
-- Pendant son lancer (ThrowScene/Elements, « Bouquet »). Longueurs × l'échelle de l'animal ; l'explosion finale : même
-- écriture que Opening, devant = vers le joueur
Fireworks.Throw = {
	Tail = { Rate = 90, Scale = 0.8 }, -- derrière la lame
	Glitter = { Rate = 60, Scale = 0.5 },
	-- Des fusées partent tout autour de lui pendant la technique ; puis plus rien, le temps d'un silence
	Rockets = {
		Count = 11,
		From = 0.02,
		To = 0.72,
		Out = { 1.3, 2.6 },
		High = { 15, 34 },
		Rise = 0.42,
		Scale = { 0.45, 0.8 },
	},
	Bouquet = {
		{ 0, 0, 9, 0, "Gold", 1.5 },
		{ 0, 0, 9, 0, "Cyan", 0.9 },
		{ 0.16, -20, 26, 10, "Violet", 1.1 },
		{ 0.22, 20, 28, 10, "Mint", 1.1 },
		{ 0.4, 0, 42, 14, "Gold", 1.7 },
		{ 0.58, -32, 40, 18, "Cyan", 1.2 },
		{ 0.66, 32, 38, 18, "Violet", 1.2 },
		{ 0.95, -12, 56, 20, "Gold", 1.5 },
		{ 1.05, 14, 54, 20, "Mint", 1.3 },
	} :: { Shot },
}
-- Quand elle sort du coffre de Kitsu. From, To : hauteur de la prise ; Spin : degrés par seconde ensuite. Camera : elle
-- plonge au ras du sol, pour voir l'épée monter dans le ciel et les fusées éclater derrière (Shots, dans le repère du coffre)
Fireworks.Reveal = {
	Scale = 1.7,
	Seconds = 1,
	From = 0,
	To = 6.1,
	Turns = 2,
	Spin = 40,
	Bob = 0.22,
	BobSpeed = 2.1,
	Shots = {
		{ 0, -17, 27, 26, "Gold", 0.8 },
		{ 0.12, 17, 28, 26, "Cyan", 0.8 },
		{ 0.55, 0, 36, 30, "Violet", 1 },
		{ 1, -27, 32, 30, "Mint", 0.8 },
		{ 1.2, 27, 31, 30, "Gold", 0.8 },
		{ 1.9, -10, 38, 32, "Gold", 1.1 },
		{ 2.1, 12, 37, 32, "Cyan", 1 },
		{ 3.2, 0, 34, 30, "Gold", 1.2 },
	} :: { Shot },
	Camera = { Eye = Vector3.new(-3.4, 1.7, -15.5), Look = 9.4, Fov = 62, Seconds = 0.9, Drift = 0.35 },
	Title = { At = 0.55, Y = 0.73, Size = 74, Text = 27 }, -- son nom, quand elle arrive en haut
}

-- Minuit pile, le 1er janvier : le grand spectacle, au-dessus de tout le lobby
Fireworks.Midnight = {
	At = 1798758000, -- 1er janv. 2027, 0 h à Paris
	Late = 60, -- arrivé moins de tant de secondes après, on le voit quand même
	Seconds = 34,
	Every = { 0.18, 0.42 },
	Area = { X = { -95, 95 }, Y = { 62, 104 }, Z = { -60, 10 } }, -- dans le lobby, devant les bases
	Scale = { 1.4, 2.4 },
	Final = { Count = 16, Seconds = 1.6 }, -- le bouquet final
	-- L'année, écrite en éclats dorés : même forme que Config/BossFx.Fireworks.Year
	Year = {
		At = Vector3.new(0, 77, -46), -- depuis le sol du lobby
		Step = 7.6,
		Gap = 10.4,
		Middle = 10.4,
		Size = 5.3,
		Open = 0.6,
		Hold = 14,
		Fade = 1.2,
	},
}

return Fireworks
