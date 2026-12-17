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
	Skin: { string }, -- teintes de la baie (la première : la couleur principale)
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
		Skin = { "#FFC21A", "#FFE58A", "#C98A00" },
		Flash = { "#FFF1A8", "#FFC21A", "#FF9E1A", "#FFE066" },
	},
	{
		Id = "Rainbow",
		Kind = "Mutation",
		Target = "Rainbow",
		Skin = { "#FF3B4E", "#FFD23F", "#4CE05A", "#2E9BFF", "#A24BFF" },
		Flash = { "#FF3B4E", "#FF6A2B", "#FFD23F", "#4CE05A", "#2E9BFF", "#A24BFF" },
	},
	{
		Id = "Diamond",
		Kind = "Mutation",
		Target = "Diamond",
		Skin = { "#8FE4FF", "#FFFFFF", "#3FA8E8" },
		Flash = { "#FFFFFF", "#A8ECFF", "#5CC8FF", "#E6FAFF" },
	},
	{
		Id = "Massive",
		Kind = "Size",
		Target = "Massive",
		Skin = { "#FF6A2B", "#FFB07A", "#C8401A" },
		Flash = { "#FF6A2B", "#FFB000", "#FF3B4E", "#FFD23F" },
	},
} :: { Berry }

-- Baie dans la main (Shared/BerryModel) : taille en studs, tige et feuille
Berries.Model = {
	Size = 0.9,
	Squash = 0.9, -- hauteur / largeur
	Leaf = "#4CC85A",
	LeafDark = "#2F9A42",
	Stem = "#6B4A2A",
	Seeds = 6, -- petits grains clairs sur la peau
}

-- La baie mangée (BerryController), en secondes depuis l'appui. Tout le serveur voit la scène.
Berries.Eat = {
	Appear = 0.22, -- la baie surgit dans la main gauche
	Lift = 0.28, -- la main monte à la bouche
	Bites = { 0.55, 0.8, 1.05 }, -- trois bouchées : la baie rétrécit d'un tiers à chaque fois
	Gulp = 1.3, -- elle est avalée : éclair, onde, étoiles, nom de la baie au-dessus de la tête
	Power = 0.45, -- bras écartés, poitrine en avant
	Done = 2.1, -- le perso reprend sa pose
	Label = { Seconds = 1.6, Rise = 3.5, TextSize = 38 }, -- « GOLD BERRY! » au-dessus de la tête
	Ring = { Size = 14, Seconds = 0.5 }, -- onde au sol
	Burst = 26, -- étoiles jetées à l'avalement
	Crumbs = 6, -- miettes à chaque bouchée
}

-- Gestes de la scène (rotation de chaque articulation en degrés, comme LaunchController/PrepPose) : la main gauche
-- porte la baie à la bouche, puis les bras s'ouvrent quand elle est avalée. À régler sur capture.
Berries.Poses = {
	Lift = {
		LeftShoulder = { 78, 0, -38 },
		LeftElbow = { 112, 0, 0 },
		Neck = { -6, -10, 0 },
	},
	Bite = { -- petit coup de tête vers la baie, à chaque bouchée
		LeftShoulder = { 82, 0, -40 },
		LeftElbow = { 118, 0, 0 },
		Neck = { 14, -14, 0 },
	},
	Power = {
		LeftShoulder = { 40, 0, -70 },
		LeftElbow = { 10, 0, 0 },
		RightShoulder = { 40, 0, 70 },
		RightElbow = { 10, 0, 0 },
		Waist = { -10, 0, 0 },
		Neck = { -18, 0, 0 },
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
