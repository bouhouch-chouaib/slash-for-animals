--!strict
-- GÉNÉRÉ par tools/anim/export_clips.py depuis tools/anim/common.py (WEAPONS) : ne pas modifier
-- à la main. Armes PROVISOIRES tenues pendant les chorégraphies d'entraînement (doc 07 §1 E), en
-- attendant les modèles voxel de l'étape 9 bis. Repère du modèle : Y = le long de la lame, Z = dos
-- de la lame (tranchant côté -Z), origine = point de prise de la main droite.
-- Gap : écart des deux mains (prise à deux mains, posée par l'animation) ; Spot : segment qui
-- touche (Y début, Y fin, Z) ; Trail : bas et haut de la traînée ; Pair : une lame par main ;
-- Scabbard : fourreau sur le bas du torse (ScabbardAt : position, inclinaison en degrés).

export type Block = { Name: string, Size: { number }, Offset: { number }, Color: string }
export type Weapon = {
	Blocks: { Block },
	Spot: { number },
	Trail: { number },
	Gap: number?,
	Pair: boolean?,
	Scabbard: { Block }?,
	ScabbardAt: { Position: { number }, Pitch: number }?,
}

local TrainingWeapons: { [string]: Weapon } = {
	Machete = {
		Blocks = {
			{
				Name = "Handle",
				Size = { 0.22, 1.2, 0.3 },
				Offset = { 0, 0, 0 },
				Color = "#5A3A28",
			},
			{
				Name = "Guard",
				Size = { 0.3, 0.14, 0.5 },
				Offset = { 0, 0.67, 0 },
				Color = "#3A3E4E",
			},
			{
				Name = "Blade",
				Size = { 0.1, 2, 0.48 },
				Offset = { 0, 1.74, 0 },
				Color = "#C9CED6",
			},
			{
				Name = "Tip",
				Size = { 0.1, 0.6, 0.62 },
				Offset = { 0, 3.04, -0.07 },
				Color = "#C9CED6",
			},
		},
		Spot = { 1.2, 3.2, 0 },
		Trail = { 1, 3.3 },
	},
	Axe = {
		Blocks = {
			{
				Name = "Haft",
				Size = { 0.24, 2.7, 0.28 },
				Offset = { 0, 0.55, 0 },
				Color = "#7A5236",
			},
			{
				Name = "Head",
				Size = { 0.26, 0.55, 0.5 },
				Offset = { 0, 1.6, 0.05 },
				Color = "#3A3E4E",
			},
			{
				Name = "Bit",
				Size = { 0.12, 1, 0.75 },
				Offset = { 0, 1.6, -0.55 },
				Color = "#C9CED6",
			},
			{
				Name = "Spike",
				Size = { 0.16, 0.25, 0.4 },
				Offset = { 0, 1.6, 0.45 },
				Color = "#3A3E4E",
			},
		},
		Spot = { 1.2, 2.1, -0.6 },
		Trail = { 1.1, 2.1 },
	},
	Katana = {
		Blocks = {
			{
				Name = "Handle",
				Size = { 0.24, 1.9, 0.3 },
				Offset = { 0, -0.35, 0 },
				Color = "#2B2238",
			},
			{
				Name = "Guard",
				Size = { 0.5, 0.1, 0.55 },
				Offset = { 0, 0.66, 0 },
				Color = "#B88A2E",
			},
			{
				Name = "Blade",
				Size = { 0.08, 2, 0.3 },
				Offset = { 0, 1.71, 0 },
				Color = "#DDE2EA",
			},
			{
				Name = "Point",
				Size = { 0.08, 1.8, 0.26 },
				Offset = { 0, 3.6, 0.05 },
				Color = "#DDE2EA",
			},
		},
		Gap = 0.85,
		Spot = { 1.4, 4.4, 0 },
		Trail = { 1, 4.5 },
		Scabbard = {
			{
				Name = "Saya",
				Size = { 0.3, 3.6, 0.38 },
				Offset = { 0, 0, 0 },
				Color = "#2B2238",
			},
			{
				Name = "Mouth",
				Size = { 0.36, 0.2, 0.44 },
				Offset = { 0, 1.75, 0 },
				Color = "#B88A2E",
			},
		},
		ScabbardAt = {
			Position = { -1, -0.7, 0.95 },
			Pitch = -70,
		},
	},
	Greatsword = {
		Blocks = {
			{
				Name = "Handle",
				Size = { 0.3, 2, 0.34 },
				Offset = { 0, -0.4, 0 },
				Color = "#3A2A20",
			},
			{
				Name = "Guard",
				Size = { 0.4, 0.35, 1.9 },
				Offset = { 0, 0.78, 0 },
				Color = "#3A3E4E",
			},
			{
				Name = "Blade",
				Size = { 0.22, 4, 1.1 },
				Offset = { 0, 2.95, 0 },
				Color = "#B8BEC8",
			},
			{
				Name = "Tip",
				Size = { 0.2, 0.5, 0.6 },
				Offset = { 0, 5.2, 0 },
				Color = "#B8BEC8",
			},
		},
		Gap = 0.95,
		Spot = { 1.6, 5.3, 0 },
		Trail = { 1.2, 5.4 },
	},
	Scythe = {
		Blocks = {
			{
				Name = "Shaft",
				Size = { 0.22, 5.4, 0.22 },
				Offset = { 0, 0.4, 0 },
				Color = "#4A3A5E",
			},
			{
				Name = "Collar",
				Size = { 0.32, 0.35, 0.4 },
				Offset = { 0, 2.95, 0 },
				Color = "#3A3E4E",
			},
			{
				Name = "Blade",
				Size = { 0.1, 0.55, 1.7 },
				Offset = { 0, 3, -1 },
				Color = "#C9CED6",
			},
			{
				Name = "Curve",
				Size = { 0.1, 0.45, 1.1 },
				Offset = { 0, 2.75, -2.2 },
				Color = "#C9CED6",
			},
			{
				Name = "Point",
				Size = { 0.1, 0.4, 0.6 },
				Offset = { 0, 2.45, -2.85 },
				Color = "#C9CED6",
			},
		},
		Gap = 1.3,
		Spot = { 2.5, 3.1, -1.8 },
		Trail = { 2.6, 3.2 },
	},
	Dual = {
		Blocks = {
			{
				Name = "Handle",
				Size = { 0.2, 1.1, 0.26 },
				Offset = { 0, 0, 0 },
				Color = "#3A2A20",
			},
			{
				Name = "Guard",
				Size = { 0.36, 0.1, 0.5 },
				Offset = { 0, 0.6, 0 },
				Color = "#B88A2E",
			},
			{
				Name = "Blade",
				Size = { 0.08, 2.1, 0.34 },
				Offset = { 0, 1.7, 0 },
				Color = "#DDE2EA",
			},
		},
		Pair = true,
		Spot = { 0.9, 2.7, 0 },
		Trail = { 0.9, 2.75 },
	},
}

return TrainingWeapons
