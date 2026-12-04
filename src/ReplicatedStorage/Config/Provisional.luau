--!strict
-- Modèles PROVISOIRES en blocs, en attendant les modèles voxel (étapes 9 et 9 bis).
-- Chaque modèle est une liste de blocs { Name, Size, Offset, Color } ; Offset = centre du bloc
-- par rapport au pied du modèle (Y vers le haut, -Z = face avant). Le 1er bloc porte les autres.
-- Couleurs : palette du doc 03 uniquement.

export type Block = { Name: string, Size: { number }, Offset: { number }, Color: string }

local Provisional = {}

-- Mannequins : même hauteur que le personnage, silhouette lisible de loin (doc 03 §5)
Provisional.Dummies = {
	StrawBale = {
		{ Name = "Body", Size = { 3.2, 2.2, 3.2 }, Offset = { 0, 1.1, 0 }, Color = "#F2C14E" },
		{ Name = "Strap", Size = { 3.4, 0.4, 3.4 }, Offset = { 0, 1.1, 0 }, Color = "#8A5A3C" },
		{ Name = "Middle", Size = { 2.6, 1.6, 2.6 }, Offset = { 0, 3, 0 }, Color = "#E6B03E" },
		{ Name = "Top", Size = { 1.8, 1.2, 1.8 }, Offset = { 0, 4.4, 0 }, Color = "#F2C14E" },
	},
	WoodenDummy = {
		{ Name = "Body", Size = { 1.1, 3.6, 1.1 }, Offset = { 0, 2.3, 0 }, Color = "#C98A4B" },
		{ Name = "Base", Size = { 2.6, 0.5, 2.6 }, Offset = { 0, 0.25, 0 }, Color = "#8A5A3C" },
		{ Name = "Arms", Size = { 3.8, 0.8, 0.8 }, Offset = { 0, 3.2, 0 }, Color = "#C98A4B" },
		{ Name = "Head", Size = { 1.5, 1.4, 1.5 }, Offset = { 0, 4.3, 0 }, Color = "#C98A4B" },
		{ Name = "EyeL", Size = { 0.3, 0.3, 0.1 }, Offset = { -0.35, 4.4, -0.78 }, Color = "#0B0E1A" },
		{ Name = "EyeR", Size = { 0.3, 0.3, 0.1 }, Offset = { 0.35, 4.4, -0.78 }, Color = "#0B0E1A" },
	},
	BambooPost = {
		{ Name = "Body", Size = { 0.9, 4.6, 0.9 }, Offset = { 0, 2.7, 0 }, Color = "#3FA34D" },
		{ Name = "Base", Size = { 2.4, 0.4, 2.4 }, Offset = { 0, 0.2, 0 }, Color = "#C9CED6" },
		{ Name = "Node1", Size = { 1.1, 0.25, 1.1 }, Offset = { 0, 1.6, 0 }, Color = "#2F6B4F" },
		{ Name = "Node2", Size = { 1.1, 0.25, 1.1 }, Offset = { 0, 2.9, 0 }, Color = "#2F6B4F" },
		{ Name = "Node3", Size = { 1.1, 0.25, 1.1 }, Offset = { 0, 4.2, 0 }, Color = "#2F6B4F" },
		{ Name = "LeafL", Size = { 1.4, 0.3, 0.6 }, Offset = { -1, 4.5, 0 }, Color = "#5E9E3A" },
		{ Name = "LeafR", Size = { 1.4, 0.3, 0.6 }, Offset = { 1, 3.3, 0 }, Color = "#5E9E3A" },
	},
	StoneGolem = {
		{ Name = "Body", Size = { 3, 2.2, 2 }, Offset = { 0, 2.6, 0 }, Color = "#C9CED6" },
		{ Name = "LegL", Size = { 1.1, 1.5, 1.4 }, Offset = { -0.8, 0.75, 0 }, Color = "#9AA3AF" },
		{ Name = "LegR", Size = { 1.1, 1.5, 1.4 }, Offset = { 0.8, 0.75, 0 }, Color = "#9AA3AF" },
		{ Name = "ArmL", Size = { 1, 2.4, 1.2 }, Offset = { -2, 2.3, 0 }, Color = "#9AA3AF" },
		{ Name = "ArmR", Size = { 1, 2.4, 1.2 }, Offset = { 2, 2.3, 0 }, Color = "#9AA3AF" },
		{ Name = "Head", Size = { 1.6, 1.3, 1.5 }, Offset = { 0, 4.35, 0 }, Color = "#C9CED6" },
		{ Name = "EyeL", Size = { 0.35, 0.3, 0.1 }, Offset = { -0.4, 4.4, -0.78 }, Color = "#FFD23F" },
		{ Name = "EyeR", Size = { 0.35, 0.3, 0.1 }, Offset = { 0.4, 4.4, -0.78 }, Color = "#FFD23F" },
	},
} :: { [string]: { Block } }

-- Couleur des débris selon la matière du mannequin (Config/Dummies.Debris)
Provisional.DebrisColor = {
	Straw = "#F2C14E",
	Wood = "#C98A4B",
	Bamboo = "#3FA34D",
	Stone = "#C9CED6",
	Metal = "#D8DEE9",
	Crystal = "#9FD3F5",
	Bronze = "#C9783A",
	Magma = "#FF6A2B",
} :: { [string]: string }
Provisional.DebrisSize = { Min = 0.25, Max = 0.45 }

-- Animal posé sur le plot : gabarit en blocs pour 1 stud de haut, multiplié par Height puis par
-- l'échelle de la taille (Rolls.Sizes.Scale). « Main » = couleur de rareté ou teinte de mutation.
Provisional.Animal = {
	-- Hauteur d'un animal de taille Normal selon son rang (0 à 7) : les rares sont plus imposants
	RankHeight = { 2, 2.2, 2.4, 2.8, 3.2, 3.6, 4.2, 5 },
	Blocks = {
		{ Name = "Body", Size = { 0.7, 0.45, 0.9 }, Offset = { 0, 0.42, 0.1 }, Color = "Main" },
		{ Name = "Head", Size = { 0.6, 0.5, 0.5 }, Offset = { 0, 0.75, -0.42 }, Color = "Main" },
		{ Name = "LegFL", Size = { 0.2, 0.2, 0.2 }, Offset = { -0.22, 0.1, -0.2 }, Color = "Dark" },
		{ Name = "LegFR", Size = { 0.2, 0.2, 0.2 }, Offset = { 0.22, 0.1, -0.2 }, Color = "Dark" },
		{ Name = "LegBL", Size = { 0.2, 0.2, 0.2 }, Offset = { -0.22, 0.1, 0.4 }, Color = "Dark" },
		{ Name = "LegBR", Size = { 0.2, 0.2, 0.2 }, Offset = { 0.22, 0.1, 0.4 }, Color = "Dark" },
		{ Name = "EyeL", Size = { 0.12, 0.12, 0.04 }, Offset = { -0.15, 0.82, -0.68 }, Color = "#0B0E1A" },
		{ Name = "EyeR", Size = { 0.12, 0.12, 0.04 }, Offset = { 0.15, 0.82, -0.68 }, Color = "#0B0E1A" },
	},
	DarkenLegs = 0.25, -- « Dark » = couleur principale assombrie
	-- Teinte du modèle selon la mutation (doc 03 §2) ; None = couleur de rareté
	MutationTint = { Silver = "#D8DEE9", Gold = "#FFD23F", Ruby = "#FF2E63" } :: { [string]: string },
	-- Arc-en-ciel : une teinte par bloc
	RainbowTints = { "#FF3B4E", "#FF6A2B", "#FFD23F", "#4CE05A", "#2E9BFF", "#A24BFF" },
	IdleBob = { Height = 0.06, Seconds = 2 }, -- respiration (Idle, 2 s)
}

-- Œuf de la capture (doc 07 §C2) : gabarit pour 1 stud de haut. « Main » = couleur de l'animal
-- provisoire (sa rareté) ; « Light » et « Dark » en sont des nuances ; « Band » = Dark, ou doré
-- pour les raretés de Cinematic.Egg.GoldBand. La face avant (-Z) est tournée vers la caméra.
Provisional.Egg = {
	Blocks = {
		{ Name = "Body", Size = { 0.62, 0.34, 0.62 }, Offset = { 0, 0.42, 0 }, Color = "Main" },
		{ Name = "Low", Size = { 0.52, 0.16, 0.52 }, Offset = { 0, 0.17, 0 }, Color = "Main" },
		{ Name = "Base", Size = { 0.36, 0.1, 0.36 }, Offset = { 0, 0.05, 0 }, Color = "Dark" },
		{ Name = "Band", Size = { 0.66, 0.1, 0.66 }, Offset = { 0, 0.47, 0 }, Color = "Band" },
		{ Name = "High", Size = { 0.52, 0.2, 0.52 }, Offset = { 0, 0.69, 0 }, Color = "Main" },
		{ Name = "Top", Size = { 0.38, 0.14, 0.38 }, Offset = { 0, 0.86, 0 }, Color = "Light" },
		{ Name = "Tip", Size = { 0.22, 0.08, 0.22 }, Offset = { 0, 0.96, 0 }, Color = "Light" },
	},
	Lighten = 0.4,
	Darken = 0.22,
	BandColor = "#FFC21A",
	-- Fissures lumineuses, une par tremblement, sur la face avant ; Angle en degrés
	CrackColor = "#FFF8EC",
	Cracks = {
		{ Size = { 0.04, 0.2, 0.03 }, Offset = { -0.1, 0.36, -0.32 }, Angle = 28 },
		{ Size = { 0.04, 0.22, 0.03 }, Offset = { 0.08, 0.4, -0.32 }, Angle = -32 },
		{ Size = { 0.04, 0.2, 0.03 }, Offset = { -0.02, 0.5, -0.34 }, Angle = 12 },
	},
	HatchCrack = { Size = { 0.05, 0.92, 0.03 }, Offset = { 0, 0.5, -0.35 }, Angle = 0 }, -- fissure verticale finale
}

-- Rocher du REBOND (doc 02 §5), posé au point de chute
Provisional.Rock = {
	{ Name = "Base", Size = { 3.6, 2, 3 }, Offset = { 0, 1, 0 }, Color = "#9AA3AF" },
	{ Name = "Top", Size = { 2.4, 1.4, 2.2 }, Offset = { 0.3, 2.6, 0.1 }, Color = "#C9CED6" },
	{ Name = "Chip", Size = { 1.4, 1, 1.4 }, Offset = { -1.9, 0.5, 0.8 }, Color = "#C9CED6" },
} :: { Block }

-- Lame en main pendant l'entraînement (Couteau de poche : acier, doc 07 §3 bis)
Provisional.Blade = {
	Blocks = {
		{ Name = "Handle", Size = { 0.25, 0.6, 0.25 }, Offset = { 0, 0, 0 }, Color = "#8A5A3C" },
		{ Name = "Guard", Size = { 0.6, 0.12, 0.3 }, Offset = { 0, 0.36, 0 }, Color = "#4A4E60" },
		{ Name = "Edge", Size = { 0.3, 1.5, 0.12 }, Offset = { 0, 1.17, 0 }, Color = "#C9CED6" },
	},
	TrailBase = 0.45, -- hauteur du bas et du haut de la traînée le long de la lame
	TrailTip = 1.9,
	TrailColor = "#FFF8EC",
	-- Couleurs de la lame pour l'attaque : arc de slash, nom de la technique, rayons (doc 07 §3 bis)
	Colors = { "#FFF8EC", "#C9CED6" },
	TrailBoostColor = "#8A3FFC", -- pendant le x2
	TrailSeconds = 0.18,
}

-- Lames de la V0 en blocs, pour les aperçus (Blade Shop, hotbar, popup de déblocage), en attendant
-- les modèles voxel de l'étape 9 bis. Couleurs : doc 07 §3 bis. Offset = centre du bloc depuis le
-- milieu du manche ; « Colors » = couleurs de la lame pour l'aperçu de sa technique.
Provisional.Blades = {
	PocketKnife = {
		Colors = { "#FFF8EC", "#C9CED6" },
		Blocks = {
			{ Name = "Handle", Size = { 0.25, 0.6, 0.25 }, Offset = { 0, 0, 0 }, Color = "#8A5A3C" },
			{ Name = "Guard", Size = { 0.6, 0.12, 0.3 }, Offset = { 0, 0.36, 0 }, Color = "#4A4E60" },
			{ Name = "Edge", Size = { 0.3, 1.5, 0.12 }, Offset = { 0, 1.17, 0 }, Color = "#C9CED6" },
		},
	},
	HunterKnife = {
		Colors = { "#FFF8EC", "#8A5A3C" },
		Blocks = {
			{ Name = "Handle", Size = { 0.28, 0.7, 0.28 }, Offset = { 0, 0, 0 }, Color = "#8A5A3C" },
			{ Name = "Pommel", Size = { 0.36, 0.14, 0.36 }, Offset = { 0, -0.42, 0 }, Color = "#4A4E60" },
			{ Name = "Guard", Size = { 0.78, 0.14, 0.32 }, Offset = { 0, 0.42, 0 }, Color = "#4A4E60" },
			{ Name = "Edge", Size = { 0.42, 1.5, 0.12 }, Offset = { 0, 1.24, 0 }, Color = "#C9CED6" },
			{ Name = "Tip", Size = { 0.26, 0.4, 0.12 }, Offset = { 0.08, 2.19, 0 }, Color = "#C9CED6" },
			{ Name = "Spine", Size = { 0.12, 0.5, 0.14 }, Offset = { -0.2, 0.85, 0 }, Color = "#9AA3AF" },
		},
	},
	BushMachete = {
		Colors = { "#FFF8EC", "#3FA34D" },
		Blocks = {
			{ Name = "Handle", Size = { 0.3, 0.75, 0.3 }, Offset = { 0, 0, 0 }, Color = "#3FA34D" },
			{ Name = "Pommel", Size = { 0.38, 0.14, 0.38 }, Offset = { 0, -0.44, 0 }, Color = "#2F6B4F" },
			{ Name = "Edge", Size = { 0.5, 1.6, 0.12 }, Offset = { 0, 1.17, 0 }, Color = "#C9CED6" },
			{ Name = "Belly", Size = { 0.72, 1, 0.12 }, Offset = { 0.11, 2.3, 0 }, Color = "#C9CED6" },
			{ Name = "Tip", Size = { 0.45, 0.35, 0.12 }, Offset = { 0.24, 2.97, 0 }, Color = "#C9CED6" },
			{ Name = "Spine", Size = { 0.1, 2.4, 0.14 }, Offset = { -0.2, 1.6, 0 }, Color = "#9AA3AF" },
		},
	},
	DojoBokken = {
		Colors = { "#C98A4B", "#8A5A3C" },
		Blocks = {
			{ Name = "Handle", Size = { 0.28, 0.9, 0.28 }, Offset = { 0, 0, 0 }, Color = "#8A5A3C" },
			{ Name = "Collar", Size = { 0.38, 0.12, 0.38 }, Offset = { 0, 0.5, 0 }, Color = "#0B0E1A" },
			{ Name = "Blade", Size = { 0.26, 2.4, 0.2 }, Offset = { 0, 1.76, 0 }, Color = "#C98A4B" },
			{ Name = "Tip", Size = { 0.2, 0.3, 0.18 }, Offset = { 0.03, 3.1, 0 }, Color = "#C98A4B" },
		},
	},
	SilverWakizashi = {
		Colors = { "#E8EEF5", "#2E9BFF" },
		Blocks = {
			{ Name = "Handle", Size = { 0.26, 0.85, 0.26 }, Offset = { 0, 0, 0 }, Color = "#2E9BFF" },
			{ Name = "WrapA", Size = { 0.3, 0.1, 0.3 }, Offset = { 0, 0.2, 0 }, Color = "#0B0E1A" },
			{ Name = "WrapB", Size = { 0.3, 0.1, 0.3 }, Offset = { 0, -0.2, 0 }, Color = "#0B0E1A" },
			{ Name = "Pommel", Size = { 0.32, 0.12, 0.32 }, Offset = { 0, -0.48, 0 }, Color = "#FFD23F" },
			{ Name = "Guard", Size = { 0.62, 0.1, 0.62 }, Offset = { 0, 0.48, 0 }, Color = "#FFD23F" },
			{ Name = "Edge", Size = { 0.24, 2.3, 0.1 }, Offset = { 0, 1.68, 0 }, Color = "#E8EEF5" },
			{ Name = "Tip", Size = { 0.16, 0.3, 0.1 }, Offset = { 0.04, 2.98, 0 }, Color = "#E8EEF5" },
			{ Name = "Temper", Size = { 0.06, 2.2, 0.12 }, Offset = { -0.08, 1.65, 0 }, Color = "#2E9BFF" },
		},
	},
	EmberFang = {
		Colors = { "#FF3B1F", "#FF6A2B", "#FFD23F" },
		Blocks = {
			{ Name = "Handle", Size = { 0.28, 0.95, 0.28 }, Offset = { 0, 0, 0 }, Color = "#0B0E1A" },
			{ Name = "WrapA", Size = { 0.32, 0.12, 0.32 }, Offset = { 0, 0.22, 0 }, Color = "#FF3B1F" },
			{ Name = "WrapB", Size = { 0.32, 0.12, 0.32 }, Offset = { 0, -0.22, 0 }, Color = "#FF3B1F" },
			{ Name = "Guard", Size = { 0.8, 0.14, 0.5 }, Offset = { 0, 0.55, 0 }, Color = "#FFD23F" },
			{ Name = "Core", Size = { 0.3, 2.7, 0.12 }, Offset = { 0, 1.97, 0 }, Color = "#FF3B1F" },
			{ Name = "Edge", Size = { 0.14, 2.7, 0.14 }, Offset = { 0.2, 1.97, 0 }, Color = "#FF6A2B" },
			{ Name = "Fang", Size = { 0.24, 0.4, 0.12 }, Offset = { 0.07, 3.5, 0 }, Color = "#FFD23F" },
			{ Name = "FlameA", Size = { 0.2, 0.35, 0.16 }, Offset = { -0.25, 1.4, 0 }, Color = "#FF6A2B" },
			{ Name = "FlameB", Size = { 0.18, 0.3, 0.16 }, Offset = { -0.24, 2.3, 0 }, Color = "#FFD23F" },
		},
	},
} :: { [string]: { Colors: { string }, Blocks: { Block } } }

return Provisional
