--!strict
-- Baies de chance (demande d'Alexandre du 17 déc. 2026, doc 02 §7, doc 05 §9) : achetées dans la boutique, gardées
-- dans un stock, mangées sur la bande de lancement. Une baie double les chances d'UNE issue pour la prochaine
-- capture : Or, Arc-en-ciel ou Diamant pour la mutation, Massive pour la taille. Au plus une baie de mutation et
-- une baie de taille à la fois. Elle est consommée par la capture suivante (comme le Lucky Slash), et le joueur
-- brille d'un éclat qui change de couleur tant qu'elle est active : tout le serveur le voit.
-- Prix : Config/Products (BerryGold1, BerryGold3…).

export type Berry = {
	Id: string,
	Kind: string, -- "Mutation" ou "Size" : un seul emplacement par sorte
	Target: string, -- issue de Config/Rolls dont les chances sont multipliées
	Skin: { string }, -- teintes de ses effets et de son nom (la première : la couleur principale)
	Slices: { string }, -- couleur de chaque tranche de la baie, de haut en bas
	Flash: { string }, -- couleurs de l'éclat du joueur, qui défilent
}

local Berries = {}

Berries.Mult = 2 -- chances de l'issue visée multipliées par…, puis le tableau est renormalisé

-- Emplacements, dans l'ordre d'affichage
Berries.Kinds = { "Mutation", "Size" }

-- Ordre de la boutique et du panneau de la bande
Berries.List = {
	{
		Id = "Gold",
		Kind = "Mutation",
		Target = "Gold",
		Skin = { "#FFAA00", "#FFE066", "#B87400" },
		Slices = { "#FFF6B8", "#FFE566", "#FFD21F", "#FFB800", "#F09A00", "#C97A00" },
		Flash = { "#FFF1A8", "#FFC21A", "#FF9E1A", "#FFE066" },
	},
	{
		Id = "Rainbow",
		Kind = "Mutation",
		Target = "Rainbow",
		Skin = { "#FF3B4E", "#FFD23F", "#4CE05A", "#2E9BFF", "#A24BFF" },
		Slices = { "#FF3B4E", "#FFD23F", "#4CE05A", "#2E9BFF", "#A24BFF", "#FF3B4E" },
		Flash = { "#FF3B4E", "#FF6A2B", "#FFD23F", "#4CE05A", "#2E9BFF", "#A24BFF" },
	},
	{
		Id = "Diamond",
		Kind = "Mutation",
		Target = "Diamond",
		Skin = { "#8FE4FF", "#FFFFFF", "#3FA8E8" },
		Slices = { "#FFFFFF", "#D2F6FF", "#98E9FF", "#5CCBFF", "#2F9BFF", "#1F62D6" },
		Flash = { "#FFFFFF", "#A8ECFF", "#5CC8FF", "#E6FAFF" },
	},
	{
		Id = "Massive",
		Kind = "Size",
		Target = "Massive",
		Skin = { "#FF6A2B", "#FFB07A", "#C8401A" },
		Slices = { "#FFB070", "#FF8A3C", "#FF6A2B", "#F0431F", "#C92A1A", "#8E1A18" },
		Flash = { "#FF6A2B", "#FFB000", "#FF3B4E", "#FFD23F" },
	},
} :: { Berry }

-- Baie en 3D (Shared/BerryModel) : des tranches empilées, deux feuilles et une tige. Toutes comme l'arc-en-ciel, chacune
-- en dégradé de sa couleur, sans reflet (demande d'Alexandre du 2 janv. 2027)
Berries.Model = {
	Size = 0.9,
	Step = 0.35, -- chaque tranche dépasse un peu de la boule, en part de son épaisseur : on voit les marches
	Leaf = "#4CC85A",
	LeafDark = "#2F9A42",
	Stem = "#6B4A2A",
}

-- La baie mangée (BerryController), en secondes depuis l'appui. Tout le serveur voit la scène. Elle tient en 2 s,
-- demi-tours compris (demande d'Alexandre du 17 déc.) : Done + Turn.Seconds ≤ 2.
Berries.Eat = {
	Appear = 0.12, -- la baie surgit dans la main gauche
	Lift = 0.18, -- la main monte à la bouche
	Bites = { 0.32, 0.5, 0.68 }, -- trois bouchées : la baie rétrécit d'un tiers à chaque fois
	Gulp = 0.85, -- elle est avalée : éclair, onde, étoiles, nom de la baie au-dessus de la tête
	Power = 0.3, -- bras levés en V
	Done = 1.6, -- le perso reprend sa pose
	Label = { Seconds = 1.6, Rise = 3.5, TextSize = 38 }, -- « GOLD BERRY! » au-dessus de la tête
	Ring = { Size = 14, Seconds = 0.5 }, -- onde au sol
	Burst = 26, -- étoiles jetées à l'avalement
	Crumbs = 6, -- miettes à chaque bouchée
	-- Le joueur qui mange se tourne vers sa caméra (de dos, on ne verrait rien), un peu de biais (degrés)
	Turn = { Seconds = 0.18, Aside = 25 },
}

-- Gestes de la scène (rotation de chaque articulation en degrés, comme LaunchController/PrepPose) : la main gauche
-- porte la baie à la bouche, puis les bras se lèvent en V quand elle est avalée. Réglés sur capture le 17 déc.
Berries.Poses = {
	Lift = {
		LeftShoulder = { 58, 0, 64 },
		LeftElbow = { 102, 0, 0 },
		Neck = { -4, 0, 0 },
	},
	Bite = { -- petit coup de tête vers la baie, à chaque bouchée
		LeftShoulder = { 62, 0, 70 },
		LeftElbow = { 108, 0, 0 },
		Neck = { -12, 0, 0 },
	},
	Power = { -- bras levés en V, tête haute
		LeftShoulder = { 150, 0, -35 },
		LeftElbow = { 10, 0, 0 },
		RightShoulder = { 150, 0, 35 },
		RightElbow = { 10, 0, 0 },
		Waist = { -6, 0, 0 },
		Neck = { 16, 0, 0 },
	},
}

Berries.Sounds = { Appear = "egg_pop", Bite = "egg_pop", Gulp = "rank_up" } -- Config/SoundCues

-- Images (blanches, teintées) : étincelle à quatre branches, halo, onde
Berries.Textures = {
	Sparkle = "rbxassetid://130549754202306",
	Glow = "rbxassetid://118302110181074",
	Ring = "rbxassetid://94642582551134",
}

-- Éclat du joueur tant qu'une baie est active (inspiré des bonus d'invincibilité des jeux de plateforme : les
-- couleurs défilent vite, des étoiles tournent autour de lui)
Berries.Aura = {
	Step = 0.08, -- une couleur toutes les…
	Fill = 0.55, -- transparence du voile de couleur sur le perso
	Outline = 0, -- contour plein
	Light = { Range = 10, Brightness = 2.2 },
	Stars = { Rate = 9, Lifetime = 0.9, Size = 0.55, Speed = 2.5 },
}

Berries.ById = {} :: { [string]: Berry }
for _, berry in Berries.List do
	Berries.ById[berry.Id] = berry
end

return Berries
