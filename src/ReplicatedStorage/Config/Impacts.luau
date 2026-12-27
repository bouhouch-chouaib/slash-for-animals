--!strict
-- Images d'impact des lancers (doc 07 §C1) : quelques dessins d'encre très différents, tenus une ou deux
-- images de film chacun, comme dans un anime. Chaque lame a sa palette (Blades) et son style (Styles) ;
-- rien ici ne touche au résultat de la prise. Dessins : tools/vfx/impact_textures.py, blancs, teintés ici.

-- « Disc » est un rond plein, « Half » recouvre la moitié de l'image (angle : pente de la coupe)
export type Layer = {
	Art: string,
	Color: string, -- clé de la palette
	Size: number, -- × la largeur de l'écran
	Rot: number,
	Front: boolean?, -- devant les silhouettes
	Grow: number?, -- grossit d'autant pendant la pose
	Turn: number?, -- tourne d'autant (degrés)
}
export type Drawing = {
	Hold: number, -- part de la durée du moment
	Back: string, -- fond
	Body: string, -- corps en silhouette
	Edge: string?, -- son liseré (par défaut : Body)
	Blade: string?, -- la lame (par défaut : B)
	Zoom: number?, -- champ de la caméra × …
	Roll: number?, -- degrés
	Real: string?, -- pas de silhouette : la vraie image, en deux tons (encre et cette couleur)
	Echo: { { X: number, Y: number, Color: string } }?, -- doubles décalés du corps (× sa hauteur)
	Layers: { Layer },
}
export type Palette = { [string]: string }

local Impacts = {}

Impacts.Textures = {
	Burst = "rbxassetid://77402321716711",
	Focus = "rbxassetid://79038436957296",
	Splash = "rbxassetid://124144905118360",
	Stroke = "rbxassetid://112053358449062",
	Crescent = "rbxassetid://97701908874399",
	Cracks = "rbxassetid://96272519394149",
	Shards = "rbxassetid://113134869567480",
	Flames = "rbxassetid://76284707084541",
	Bolts = "rbxassetid://116164093331236",
	Dots = "rbxassetid://116886068355680",
	Vortex = "rbxassetid://79398489876155",
	Petals = "rbxassetid://102217538212787",
	Scratch = "rbxassetid://85764911020441",
	Wings = "rbxassetid://110010966439548", -- tools/vfx/heaven_scene.py
} :: { [string]: string }

local function art(name: string, color: string, size: number, rot: number, more: { [string]: any }?): Layer
	local extra: { [string]: any } = more or {}
	return {
		Art = name,
		Color = color,
		Size = size,
		Rot = rot,
		Front = extra.Front,
		Grow = extra.Grow,
		Turn = extra.Turn,
	}
end

-- Durée de chaque moment (s). Le monde est figé derrière
Impacts.Seconds = {
	Loose = 0.16, -- la lame quitte la main
	Pierce = 0.36, -- elle frappe l'animal
	Blast = 0.24, -- l'explosion, juste avant de la voir
	Smite = 0.42, -- la lame géante s'abat du ciel (Ailes du Paradis) ; les autres styles y rejouent Pierce
	Apex = 0.62, -- palier 5 : la lame géante tombe sur l'animal (Config/Apex)
} :: { [string]: number }

Impacts.PlateHold = 0.055 -- chaque dessin de l'impact du total (rouleaux de chance)
Impacts.PierceMore = 0.2 -- le plan de l'impact dure d'autant plus longtemps que dans Config/ThrowScenes
Impacts.ReadyBefore = 0.12 -- les dessins sont prêts, presque invisibles, d'autant en avance

-- Alternances clair/sombre permises dans un moment (photosensibilité : jamais plus de trois éclairs par
-- seconde) ; avec « Réduire les animations » dans Roblox, un seul dessin reste
Impacts.MaxFlips = 3

-- Deux tons (Drawing.Real)
Impacts.Duotone = { Contrast = 0.9, Brightness = 0.3 }

-- Le départ : la vraie image en deux tons, puis la silhouette devant son trait
local function loose(main: Layer, extra: Layer): { Drawing }
	return {
		{ Hold = 0.4, Back = "A", Body = "Ink", Real = "A", Zoom = 0.94, Layers = { extra } },
		{
			Hold = 0.6,
			Back = "A",
			Body = "Ink",
			Edge = "Paper",
			Blade = "Paper",
			Layers = { art("Focus", "Ink", 1.7, 0), main },
		},
	}
end

-- L'explosion : une étincelle dans le noir, puis le motif de la lame envahit tout
local function blast(hero: string, under: string?): { Drawing }
	return {
		{
			Hold = 0.25,
			Back = "Ink",
			Body = "Ink",
			Edge = "Paper",
			Zoom = 0.93,
			Layers = { art(hero, "B", 0.5, 10), art(hero, "Paper", 0.32, 10) },
		},
		{
			Hold = 0.35,
			Back = "Paper",
			Body = "Ink",
			Layers = {
				art(under or "Focus", "B", 1.7, 20),
				art(hero, "Ink", 1.34, 40, { Grow = 0.15 }),
				art(hero, "A", 1.2, 40, { Grow = 0.15 }),
				art(hero, "Paper", 0.66, 60),
			},
		},
		{
			Hold = 0.4,
			Back = "A",
			Body = "Ink",
			Edge = "Paper",
			Zoom = 1.06,
			Layers = {
				art("Focus", "Ink", 1.7, 45),
				art(hero, "B", 1.75, 100, { Grow = 0.25 }),
				art(hero, "Paper", 1.1, 100, { Grow = 0.25 }),
			},
		},
	}
end

-- L'impact de chaque style, puis ses deux autres moments
Impacts.Styles = {
	-- Encre de Chine : un coup de pinceau, une éclaboussure, un soleil
	Brush = {
		Loose = loose(art("Stroke", "Paper", 1.9, -8), art("Scratch", "Paper", 1.5, 18, { Front = true })),
		Pierce = {
			{
				Hold = 0.18,
				Back = "Ink",
				Body = "B",
				Edge = "Paper",
				Blade = "Paper",
				Zoom = 0.92,
				Layers = { art("Stroke", "A", 2.3, -10), art("Stroke", "Paper", 1.9, -10) },
			},
			{
				Hold = 0.22,
				Back = "Paper",
				Body = "Paper",
				Edge = "Ink",
				Layers = { art("Splash", "Ink", 1.5, 0), art("Splash", "A", 1.1, 70) },
			},
			{
				Hold = 0.25,
				Back = "A",
				Body = "Ink",
				Edge = "Paper",
				Blade = "Paper",
				Roll = 5,
				Layers = { art("Focus", "Ink", 1.7, 0), art("Stroke", "Paper", 2, 24) },
			},
			{
				Hold = 0.35,
				Back = "Paper",
				Body = "Ink",
				Blade = "A",
				Layers = {
					art("Splash", "Ink", 1.5, 30, { Grow = 0.1 }),
					art("Disc", "B", 0.5, 0),
					art("Scratch", "Paper", 1.5, 12),
				},
			},
		},
		Blast = blast("Splash", "Focus"),
	},
	-- Deux coups en croix
	Cross = {
		Loose = loose(art("Stroke", "Paper", 1.9, -8), art("Scratch", "Paper", 1.5, 18, { Front = true })),
		Pierce = {
			{
				Hold = 0.2,
				Back = "A",
				Body = "Ink",
				Blade = "Paper",
				Zoom = 0.92,
				Layers = { art("Stroke", "Paper", 2.2, 36) },
			},
			{
				Hold = 0.22,
				Back = "Ink",
				Body = "A",
				Edge = "Paper",
				Layers = { art("Stroke", "B", 2.2, 36), art("Stroke", "Paper", 2.2, -36) },
			},
			{
				Hold = 0.23,
				Back = "Paper",
				Body = "Ink",
				Layers = { art("Burst", "Ink", 1.2, 10), art("Burst", "A", 1.1, 10), art("Burst", "B", 0.8, 40) },
			},
			{
				Hold = 0.35,
				Back = "B",
				Body = "Ink",
				Blade = "Paper",
				Layers = {
					art("Focus", "Ink", 1.7, 30),
					art("Stroke", "Paper", 2.3, 36, { Grow = 0.1 }),
					art("Stroke", "Paper", 2.3, -36, { Grow = 0.1 }),
				},
			},
		},
		Blast = blast("Burst", "Scratch"),
	},
	-- Feuilles et vent
	Leaf = {
		Loose = loose(art("Vortex", "Paper", 1.6, 0), art("Petals", "Paper", 1.4, 0, { Front = true })),
		Pierce = {
			{
				Hold = 0.2,
				Back = "A",
				Body = "Ink",
				Blade = "Paper",
				Zoom = 0.92,
				Layers = { art("Vortex", "Paper", 1.7, 0, { Turn = 14 }) },
			},
			{
				Hold = 0.23,
				Back = "Paper",
				Body = "A",
				Edge = "Ink",
				Layers = {
					art("Crescent", "B", 1.5, 30),
					art("Petals", "A", 1.4, 0),
					art("Petals", "Ink", 1.9, 50, { Front = true }),
				},
			},
			{
				Hold = 0.22,
				Back = "Ink",
				Body = "Paper",
				Roll = -5,
				Layers = { art("Vortex", "A", 1.9, 60, { Turn = 14 }), art("Petals", "B", 1.5, 90) },
			},
			{
				Hold = 0.35,
				Back = "B",
				Body = "Ink",
				Blade = "Paper",
				Layers = {
					art("Focus", "Paper", 1.7, 0),
					art("Petals", "Ink", 1.5, 120, { Grow = 0.2 }),
					art("Petals", "A", 2, 200, { Front = true, Grow = 0.2 }),
				},
			},
		},
		Blast = blast("Vortex", "Petals"),
	},
	-- Estampe : grand soleil et pétales de cerisier
	Sakura = {
		Loose = loose(art("Disc", "Paper", 0.5, 0), art("Petals", "Paper", 1.4, 0, { Front = true })),
		Pierce = {
			{
				Hold = 0.2,
				Back = "Paper",
				Body = "Ink",
				Zoom = 0.92,
				Layers = { art("Disc", "B", 0.56, 0), art("Scratch", "A", 1.5, 14) },
			},
			{
				Hold = 0.22,
				Back = "Ink",
				Body = "Paper",
				Blade = "A",
				Layers = {
					art("Stroke", "B", 2.2, -8),
					art("Petals", "A", 1.3, 0),
					art("Petals", "Paper", 1.8, 70, { Front = true }),
				},
			},
			{
				Hold = 0.23,
				Back = "A",
				Body = "Ink",
				Roll = 5,
				Layers = { art("Disc", "Paper", 0.64, 0), art("Petals", "B", 1.5, 140, { Grow = 0.15 }) },
			},
			{
				Hold = 0.35,
				Back = "Paper",
				Body = "Ink",
				Blade = "B",
				Layers = {
					art("Splash", "B", 1.5, 0),
					art("Splash", "A", 1.2, 40),
					art("Petals", "B", 1.9, 200, { Front = true, Grow = 0.2 }),
				},
			},
		},
		Blast = blast("Petals", "Splash"),
	},
	Fire = {
		Loose = loose(art("Flames", "Paper", 1.1, 0), art("Scratch", "B", 1.5, 18, { Front = true })),
		Pierce = {
			{
				Hold = 0.2,
				Back = "Ink",
				Body = "Paper",
				Blade = "A",
				Zoom = 0.92,
				Layers = { art("Flames", "B", 1.15, 0), art("Flames", "A", 0.9, 12) },
			},
			{
				Hold = 0.22,
				Back = "A",
				Body = "Ink",
				Blade = "Paper",
				Layers = { art("Focus", "B", 1.7, 0), art("Flames", "Paper", 1.25, 40) },
			},
			{
				Hold = 0.23,
				Back = "Paper",
				Body = "Ink",
				Roll = 5,
				Layers = {
					art("Flames", "Ink", 2.05, 80),
					art("Flames", "B", 1.95, 80),
					art("Flames", "A", 1.45, 100),
					art("Flames", "Paper", 0.85, 60),
				},
			},
			{
				Hold = 0.35,
				Back = "B",
				Body = "Ink",
				Edge = "Paper",
				Blade = "Paper",
				Layers = {
					art("Focus", "Ink", 1.7, 45),
					art("Flames", "A", 1.6, 130, { Grow = 0.25 }),
					art("Flames", "Paper", 1.05, 140, { Grow = 0.25 }),
				},
			},
		},
		Blast = blast("Flames"),
	},
	-- Le choc : tout se fend et vole en éclats
	Crush = {
		Loose = loose(art("Burst", "Paper", 1.2, 0), art("Scratch", "Paper", 1.5, 18, { Front = true })),
		Pierce = {
			{
				Hold = 0.2,
				Back = "Paper",
				Body = "A",
				Edge = "Ink",
				Zoom = 0.9,
				Layers = { art("Cracks", "Ink", 1.5, 0) },
			},
			{
				Hold = 0.22,
				Back = "Ink",
				Body = "Ink",
				Edge = "Paper",
				Blade = "Paper",
				Roll = -6,
				Layers = {
					art("Burst", "A", 1.5, 0),
					art("Burst", "Paper", 1.1, 20),
					art("Shards", "Paper", 1.5, 0, { Front = true }),
				},
			},
			{
				Hold = 0.23,
				Back = "A",
				Body = "Paper",
				Edge = "Ink",
				Blade = "Ink",
				Roll = 5,
				Layers = { art("Cracks", "Ink", 1.8, 40), art("Shards", "B", 1.5, 60, { Grow = 0.2 }) },
			},
			{
				Hold = 0.35,
				Back = "B",
				Body = "Ink",
				Blade = "A",
				Layers = {
					art("Focus", "Ink", 1.7, 0),
					art("Burst", "Ink", 1.16, 60),
					art("Burst", "Paper", 1.05, 60),
					art("Shards", "Ink", 1.7, 130, { Front = true, Grow = 0.3 }),
				},
			},
		},
		Blast = blast("Burst", "Cracks"),
	},
	Bolt = {
		Loose = loose(art("Bolts", "Paper", 1.5, 0), art("Focus", "B", 1.55, 0, { Front = true })),
		Pierce = {
			{
				Hold = 0.2,
				Back = "Ink",
				Body = "A",
				Blade = "Paper",
				Zoom = 0.92,
				Layers = { art("Bolts", "B", 1.34, 0), art("Bolts", "Paper", 1.3, 0) },
			},
			{
				Hold = 0.22,
				Back = "B",
				Body = "Ink",
				Layers = { art("Burst", "Paper", 1.3, 0), art("Bolts", "Ink", 1.6, 40) },
			},
			{
				Hold = 0.23,
				Back = "A",
				Body = "Ink",
				Edge = "Paper",
				Blade = "Paper",
				Roll = 5,
				Layers = {
					art("Burst", "Ink", 1.26, 30),
					art("Burst", "Paper", 1.15, 30),
					art("Bolts", "B", 2, 90),
				},
			},
			{
				Hold = 0.35,
				Back = "Ink",
				Body = "Ink",
				Edge = "Paper",
				Blade = "B",
				Layers = {
					art("Focus", "A", 1.7, 0),
					art("Bolts", "B", 1.74, 150),
					art("Bolts", "Paper", 1.7, 150),
					art("Burst", "A", 0.7, 0),
				},
			},
		},
		Blast = blast("Bolts", "Burst"),
	},
	Ice = {
		Loose = loose(art("Shards", "Paper", 1.2, 0), art("Focus", "Paper", 1.55, 0, { Front = true })),
		Pierce = {
			{
				Hold = 0.2,
				Back = "A",
				Body = "Paper",
				Edge = "Ink",
				Blade = "Ink",
				Zoom = 0.92,
				Layers = { art("Cracks", "Paper", 1.6, 0) },
			},
			{
				Hold = 0.22,
				Back = "Paper",
				Body = "B",
				Edge = "Ink",
				Layers = { art("Shards", "A", 1.5, 0), art("Shards", "B", 1.1, 50) },
			},
			{
				Hold = 0.23,
				Back = "B",
				Body = "Ink",
				Edge = "Paper",
				Blade = "Paper",
				Roll = -5,
				Layers = { art("Burst", "A", 1.3, 0), art("Burst", "Paper", 0.95, 20), art("Cracks", "Paper", 2, 70) },
			},
			{
				Hold = 0.35,
				Back = "Paper",
				Body = "Paper",
				Edge = "Ink",
				Layers = {
					art("Burst", "Ink", 1.36, 40),
					art("Burst", "A", 1.26, 40),
					art("Cracks", "Ink", 1.7, 10),
					art("Shards", "B", 1.8, 110, { Front = true, Grow = 0.25 }),
				},
			},
		},
		Blast = blast("Shards", "Cracks"),
	},
	-- Ombre : la proie se dédouble dans des hachures
	Shadow = {
		Loose = loose(art("Scratch", "Paper", 1.5, 0), art("Focus", "Ink", 1.55, 0, { Front = true })),
		Pierce = {
			{
				Hold = 0.2,
				Back = "A",
				Body = "Ink",
				Zoom = 0.92,
				Echo = { { X = -0.35, Y = 0, Color = "B" }, { X = -0.7, Y = 0, Color = "Paper" } },
				Layers = { art("Scratch", "Ink", 1.6, 0) },
			},
			{
				Hold = 0.22,
				Back = "Ink",
				Body = "Ink",
				Edge = "Paper",
				Blade = "Paper",
				Layers = {
					art("Splash", "A", 1.5, 0),
					art("Splash", "B", 1.1, 60),
					art("Scratch", "Paper", 1.7, 64, { Front = true }),
				},
			},
			{
				Hold = 0.23,
				Back = "B",
				Body = "Paper",
				Roll = 6,
				Echo = { { X = 0.35, Y = 0.05, Color = "A" }, { X = 0.7, Y = 0.1, Color = "Ink" } },
				Layers = { art("Vortex", "Ink", 1.9, 0, { Turn = -14 }) },
			},
			{
				Hold = 0.35,
				Back = "Paper",
				Body = "Paper",
				Edge = "Ink",
				Layers = {
					art("Splash", "Ink", 1.9, 100),
					art("Splash", "A", 1.1, 20),
					art("Scratch", "Ink", 1.8, 0, { Front = true }),
				},
			},
		},
		Blast = blast("Splash", "Vortex"),
	},
	Moon = {
		Loose = loose(art("Crescent", "Paper", 1.5, -40), art("Scratch", "Paper", 1.5, 18, { Front = true })),
		Pierce = {
			{
				Hold = 0.2,
				Back = "Ink",
				Body = "Ink",
				Edge = "A",
				Blade = "B",
				Zoom = 0.92,
				Layers = { art("Disc", "A", 0.6, 0), art("Disc", "Paper", 0.52, 0) },
			},
			{
				Hold = 0.22,
				Back = "A",
				Body = "Ink",
				Edge = "Paper",
				Layers = { art("Crescent", "Paper", 1.7, -30), art("Crescent", "Ink", 1.7, 150) },
			},
			{
				Hold = 0.23,
				Back = "Paper",
				Body = "Ink",
				Blade = "Paper",
				Roll = -5,
				Layers = {
					art("Disc", "B", 0.66, 0),
					art("Focus", "A", 1.7, 0),
					art("Crescent", "Ink", 1.5, 60, { Front = true }),
				},
			},
			{
				Hold = 0.35,
				Back = "B",
				Body = "Paper",
				Edge = "Ink",
				Layers = {
					art("Focus", "Ink", 1.7, 30),
					art("Disc", "Ink", 0.5, 0),
					art("Crescent", "Paper", 1.9, 200, { Grow = 0.15 }),
					art("Crescent", "Paper", 1.5, 20, { Grow = 0.15 }),
				},
			},
		},
		Blast = blast("Crescent", "Focus"),
	},
	Wave = {
		Loose = loose(art("Crescent", "Paper", 1.6, 20), art("Focus", "Paper", 1.55, 0, { Front = true })),
		Pierce = {
			{
				Hold = 0.2,
				Back = "A",
				Body = "Ink",
				Blade = "Paper",
				Zoom = 0.92,
				Layers = {
					art("Crescent", "B", 1.9, 16),
					art("Crescent", "Paper", 1.6, 24),
					art("Splash", "Paper", 0.8, 0),
				},
			},
			{
				Hold = 0.22,
				Back = "Paper",
				Body = "Paper",
				Edge = "Ink",
				Layers = { art("Vortex", "A", 1.7, 0, { Turn = 14 }), art("Splash", "B", 1.1, 50) },
			},
			{
				Hold = 0.23,
				Back = "B",
				Body = "Ink",
				Blade = "Paper",
				Roll = 5,
				Layers = { art("Splash", "A", 1.95, 90), art("Splash", "Paper", 1.45, 90) },
			},
			{
				Hold = 0.35,
				Back = "Paper",
				Body = "Ink",
				Layers = {
					art("Focus", "A", 1.7, 0),
					art("Crescent", "Ink", 1.86, 190),
					art("Crescent", "B", 1.8, 190),
					art("Splash", "A", 1.15, 160, { Grow = 0.2 }),
				},
			},
		},
		Blast = blast("Splash", "Vortex"),
	},
	-- Le vide avale la case
	Void = {
		Loose = loose(art("Vortex", "Paper", 1.6, 0), art("Focus", "Paper", 1.55, 0, { Front = true })),
		Pierce = {
			{
				Hold = 0.2,
				Back = "A",
				Body = "Paper",
				Blade = "B",
				Zoom = 0.9,
				Layers = { art("Vortex", "Ink", 1.9, 0, { Turn = 18 }), art("Disc", "Ink", 0.36, 0) },
			},
			{
				Hold = 0.22,
				Back = "Ink",
				Body = "Ink",
				Edge = "Paper",
				Blade = "Paper",
				Layers = {
					art("Vortex", "A", 1.7, 50, { Turn = 18 }),
					art("Vortex", "B", 1.3, 110, { Turn = 18 }),
					art("Disc", "Paper", 0.28, 0),
				},
			},
			{
				Hold = 0.23,
				Back = "Paper",
				Body = "A",
				Edge = "Paper",
				Roll = 7,
				Layers = {
					art("Cracks", "Ink", 1.9, 0),
					art("Disc", "Ink", 0.58, 0),
					art("Shards", "Ink", 1.6, 40, { Front = true }),
				},
			},
			{
				Hold = 0.35,
				Back = "B",
				Body = "Ink",
				Edge = "Paper",
				Blade = "Paper",
				Layers = {
					art("Vortex", "Ink", 2.1, 160, { Turn = 24 }),
					art("Disc", "Ink", 0.52, 0),
					art("Disc", "Paper", 0.46, 0),
					art("Cracks", "Ink", 1.6, 80, { Front = true }),
				},
			},
		},
		Blast = blast("Vortex", "Cracks"),
	},
	-- Pop art : trames de points et couleurs qui crient
	Pop = {
		Loose = loose(art("Burst", "C", 1.3, 0), art("Dots", "B", 2, 0, { Front = true })),
		Pierce = {
			{
				Hold = 0.2,
				Back = "B",
				Body = "Ink",
				Blade = "A",
				Zoom = 0.92,
				Layers = { art("Dots", "A", 2, 0), art("Burst", "Ink", 1.3, 0), art("Burst", "Paper", 1.2, 0) },
			},
			{
				Hold = 0.22,
				Back = "C",
				Body = "Paper",
				Edge = "Ink",
				Echo = { { X = -0.16, Y = 0.05, Color = "A" }, { X = 0.16, Y = -0.05, Color = "B" } },
				Layers = {
					art("Dots", "Paper", 2, 15),
					art("Burst", "Ink", 1.5, 30),
					art("Burst", "B", 1.4, 30),
					art("Burst", "A", 0.95, 50),
				},
			},
			{
				Hold = 0.23,
				Back = "A",
				Body = "Ink",
				Blade = "B",
				Roll = 6,
				Echo = { { X = -0.22, Y = 0, Color = "C" }, { X = 0.22, Y = 0, Color = "B" } },
				Layers = { art("Focus", "B", 1.7, 0), art("Dots", "C", 2, 30) },
			},
			{
				Hold = 0.35,
				Back = "Paper",
				Body = "Ink",
				Layers = {
					art("Dots", "B", 2, 45),
					art("Burst", "Ink", 1.66, 70, { Grow = 0.15 }),
					art("Burst", "C", 1.56, 70, { Grow = 0.15 }),
					art("Burst", "A", 1.15, 90, { Grow = 0.15 }),
					art("Burst", "B", 0.75, 60, { Grow = 0.15 }),
					art("Shards", "Ink", 1.8, 0, { Front = true }),
				},
			},
		},
		Blast = blast("Burst", "Dots"),
	},
	-- Feu contre glace : la case coupée en deux
	Twin = {
		Loose = loose(art("Burst", "Paper", 1.2, 0), art("Shards", "B", 1.6, 0, { Front = true })),
		Pierce = {
			{
				Hold = 0.2,
				Back = "A",
				Body = "Ink",
				Blade = "Paper",
				Zoom = 0.92,
				Layers = { art("Half", "B", 1, 68), art("Burst", "Paper", 0.9, 0) },
			},
			{
				Hold = 0.22,
				Back = "Paper",
				Body = "Ink",
				Layers = { art("Flames", "A", 1.8, 30), art("Half", "B", 1, 68), art("Shards", "Paper", 1.7, 0) },
			},
			{
				Hold = 0.23,
				Back = "Ink",
				Body = "Paper",
				Roll = 6,
				Layers = {
					art("Flames", "A", 1.45, 80),
					art("Shards", "B", 1.6, 60, { Front = true }),
					art("Flames", "Ink", 0.8, 0),
				},
			},
			{
				Hold = 0.35,
				Back = "B",
				Body = "Ink",
				Edge = "Paper",
				Blade = "Paper",
				Layers = {
					art("Half", "A", 1, 248),
					art("Focus", "Ink", 1.7, 0),
					art("Cracks", "Paper", 1.9, 40),
					art("Burst", "Paper", 0.85, 30),
				},
			},
		},
		Blast = blast("Flames", "Shards"),
	},
	-- Le paradis : des ailes de lumière derrière la silhouette, rayons de gloire, soleil blanc, plumes
	Heaven = {
		Loose = {
			{
				Hold = 0.4,
				Back = "A",
				Body = "Ink",
				Real = "A",
				Zoom = 0.94,
				Layers = { art("Petals", "Paper", 1.5, 0, { Front = true }) },
			},
			{
				Hold = 0.6,
				Back = "A",
				Body = "Ink",
				Edge = "Paper",
				Blade = "Paper",
				Layers = {
					art("Focus", "Ink", 1.7, 0),
					art("Disc", "B", 0.42, 0),
					art("Wings", "Paper", 1.05, 0, { Grow = 0.15 }),
				},
			},
		},
		Pierce = {
			{
				Hold = 0.2,
				Back = "A",
				Body = "Paper",
				Edge = "Ink",
				Blade = "Paper",
				Zoom = 0.9,
				Layers = { art("Focus", "Paper", 1.9, 0, { Turn = 8 }), art("Disc", "Paper", 0.5, 0) },
			},
			{
				Hold = 0.22,
				Back = "Paper",
				Body = "Ink",
				Layers = {
					art("Focus", "B", 1.9, 20, { Turn = 8 }),
					art("Burst", "Ink", 1.5, 30),
					art("Burst", "A", 1.38, 30),
				},
			},
			{
				Hold = 0.23,
				Back = "Ink",
				Body = "Ink",
				Edge = "Paper",
				Blade = "Paper",
				Roll = -6,
				Layers = {
					art("Focus", "A", 1.8, 40, { Turn = 8 }),
					art("Petals", "Paper", 1.6, 60, { Turn = 12 }),
					art("Disc", "Paper", 0.5, 0),
				},
			},
			{
				Hold = 0.35,
				Back = "Paper",
				Body = "Ink",
				Blade = "A",
				Layers = {
					art("Focus", "A", 1.7, 0),
					art("Burst", "Ink", 1.9, 45, { Grow = 0.2 }),
					art("Burst", "A", 1.78, 45, { Grow = 0.2 }),
					art("Disc", "Paper", 0.5, 0),
					art("Petals", "B", 1.8, 0, { Front = true }),
				},
			},
		},
		-- Le jugement : le soleil, l'ange, puis tout devient lumière
		Smite = {
			{
				Hold = 0.16,
				Back = "Ink",
				Body = "Ink",
				Edge = "A",
				Blade = "Paper",
				Zoom = 0.88,
				Layers = { art("Focus", "A", 1.9, 0), art("Disc", "Paper", 0.3, 0, { Grow = 0.8 }) },
			},
			{
				Hold = 0.26,
				Back = "A",
				Body = "Ink",
				Edge = "Paper",
				Blade = "Ink",
				Roll = 5,
				Layers = {
					art("Focus", "Paper", 1.9, 24, { Turn = 10 }),
					art("Disc", "B", 0.62, 0),
					art("Wings", "Paper", 1.3, 0, { Grow = 0.2 }),
				},
			},
			{
				Hold = 0.24,
				Back = "B",
				Body = "Paper",
				Edge = "Ink",
				Blade = "Ink",
				Roll = -5,
				Layers = {
					art("Burst", "Ink", 1.62, 20),
					art("Burst", "Paper", 1.5, 20, { Grow = 0.2 }),
					art("Cracks", "A", 1.9, 40),
					art("Petals", "Paper", 1.8, 80, { Front = true, Turn = 14 }),
				},
			},
			{
				Hold = 0.34,
				Back = "Paper",
				Body = "Ink",
				Blade = "A",
				Zoom = 1.06,
				Layers = {
					art("Focus", "A", 1.8, 50, { Turn = 8 }),
					art("Wings", "Ink", 1.92, 0, { Grow = 0.25 }),
					art("Wings", "A", 1.84, 0, { Grow = 0.25 }),
					art("Disc", "Paper", 0.46, 0, { Grow = 0.5 }),
				},
			},
		},
		Blast = {
			{
				Hold = 0.25,
				Back = "Ink",
				Body = "Ink",
				Edge = "Paper",
				Zoom = 0.93,
				Layers = { art("Disc", "A", 0.3, 0, { Grow = 0.5 }), art("Burst", "Paper", 0.5, 10) },
			},
			{
				Hold = 0.35,
				Back = "Paper",
				Body = "Ink",
				Layers = {
					art("Focus", "B", 1.7, 20),
					art("Wings", "Ink", 1.5, 0, { Grow = 0.15 }),
					art("Wings", "A", 1.42, 0, { Grow = 0.15 }),
					art("Burst", "Paper", 0.66, 60),
				},
			},
			{
				Hold = 0.4,
				Back = "A",
				Body = "Ink",
				Edge = "Paper",
				Zoom = 1.06,
				Layers = {
					art("Focus", "Paper", 1.7, 45),
					art("Burst", "B", 1.6, 100, { Grow = 0.25 }),
					art("Wings", "Paper", 1.8, 0, { Grow = 0.3 }),
					art("Petals", "Paper", 1.8, 40, { Front = true, Grow = 0.2 }),
				},
			},
		},
	},
} :: { [string]: { [string]: { Drawing } } }

-- Palette de chaque lame. Ink : l'encre, jamais tout à fait noire ; Paper : le papier, jamais tout à fait
-- blanc ; A : la couleur de la lame ; B : celle qui la contredit ; C : une troisième, pour le pop.
-- Jamais de rouge (Tests/ThrowTest) : au moment du coup, Roblox le compte comme du sang (doc 03 §4)
Impacts.Blades = {
	PocketKnife = { Style = "Brush", Ink = "#12204A", Paper = "#FFF3DC", A = "#3E8BFF", B = "#FFB02E" },
	HunterKnife = { Style = "Cross", Ink = "#2B1220", Paper = "#FFF0D6", A = "#FF8A3D", B = "#1FA7A0" },
	LumberHatchet = { Style = "Crush", Ink = "#2A1810", Paper = "#FFEBD0", A = "#FF7A1F", B = "#FFD23F" },
	BushMachete = { Style = "Leaf", Ink = "#06281E", Paper = "#F4FFD9", A = "#16B866", B = "#FF7A3D" },
	DojoBokken = { Style = "Sakura", Ink = "#2A1038", Paper = "#FFF1E6", A = "#FF8FBE", B = "#A24BE8" },
	ShadowKunai = { Style = "Shadow", Ink = "#12072E", Paper = "#EBDCFF", A = "#8A3FFC", B = "#FF3D8B" },
	RidgeKukri = { Style = "Leaf", Ink = "#2E120C", Paper = "#FFF0C9", A = "#FF8A1F", B = "#5E8C2A" },
	SilverWakizashi = { Style = "Bolt", Ink = "#0B1B3E", Paper = "#F1FAFF", A = "#4FA8FF", B = "#FFD84A" },
	EmberFang = { Style = "Fire", Ink = "#2A1207", Paper = "#FFF2A8", A = "#FFA51F", B = "#F2600C" },
	NorthAxe = { Style = "Ice", Ink = "#0B2450", Paper = "#F0FBFF", A = "#6FD0FF", B = "#2F5FE0" },
	TideEdge = { Style = "Wave", Ink = "#06204C", Paper = "#EAFBFF", A = "#2E9BFF", B = "#12D6C0" },
	LunarSickle = { Style = "Moon", Ink = "#0E1440", Paper = "#FFF6D0", A = "#8FA8FF", B = "#6A35D8" },
	IronCleaver = { Style = "Crush", Ink = "#221A22", Paper = "#FFE9C8", A = "#FF7A2B", B = "#5E7A94" },
	TitanCleaver = { Style = "Crush", Ink = "#12082A", Paper = "#F0E3FF", A = "#9B3DFF", B = "#FFB02E" },
	ThunderRail = { Style = "Bolt", Ink = "#140F3C", Paper = "#F4FFFF", A = "#35D6FF", B = "#FFE14D" },
	ColossusAxe = { Style = "Crush", Ink = "#2E1A10", Paper = "#FFF4D6", A = "#FFB02E", B = "#2A9D8F" },
	VolcanoSplitter = { Style = "Fire", Ink = "#1C0A1E", Paper = "#FFEFA0", A = "#FF6A1F", B = "#FFB31A" },
	SpectralScythe = { Style = "Moon", Ink = "#170A3C", Paper = "#E6FFEF", A = "#5CF5A0", B = "#8A3FFC" },
	FrostEmberTwins = { Style = "Twin", Ink = "#1A1038", Paper = "#FFF8E6", A = "#FF6A2B", B = "#3FB6FF" },
	WindFangs = { Style = "Leaf", Ink = "#063A3C", Paper = "#F2FFFB", A = "#3FE0B8", B = "#FFD23F" },
	PrismBlade = { Style = "Pop", Ink = "#1E1250", Paper = "#FFFDF2", A = "#FF4FB0", B = "#FFE14D", C = "#35C8FF" },
	VoidRender = { Style = "Void", Ink = "#0A0420", Paper = "#F0DCFF", A = "#7A2BFF", B = "#FF38C8" },
	Starforged = { Style = "Pop", Ink = "#120B3E", Paper = "#FFF6E0", A = "#8A4BFF", B = "#FFB52E", C = "#FF5C8A" },
	EclipseAxe = { Style = "Void", Ink = "#1A0616", Paper = "#FFEBC2", A = "#FF8A1F", B = "#7A2BFF" },
	ElderWyrmFang = { Style = "Heaven", Ink = "#4A2A0C", Paper = "#FFFCEE", A = "#FFC93A", B = "#B9A8F0" },
} :: { [string]: { [string]: string } }

-- Palier 5 : cinq dessins de plus en plus chargés, sur le motif de la lame. Les fonds vont du sombre au clair : un
-- éclair par couleur, pas plus
local function apex(hero: string): { Drawing }
	return {
		{
			Hold = 0.14,
			Back = "Ink",
			Body = "Ink",
			Edge = "Paper",
			Blade = "Paper",
			Zoom = 0.86,
			Layers = { art("Focus", "B", 1.9, 0), art("Disc", "Ink", 0.62, 0), art(hero, "A", 0.4, 0, { Grow = 0.5 }) },
		},
		{
			Hold = 0.18,
			Back = "A",
			Body = "Ink",
			Edge = "Paper",
			Blade = "Paper",
			Roll = 8,
			Layers = {
				art("Focus", "Ink", 1.7, 30),
				art(hero, "Ink", 1.5, 20, { Grow = 0.2 }),
				art(hero, "B", 1.34, 20, { Grow = 0.2 }),
				art("Scratch", "Paper", 1.7, 64, { Front = true }),
			},
		},
		{
			Hold = 0.2,
			Back = "B",
			Body = "Paper",
			Edge = "Ink",
			Blade = "Ink",
			Roll = -9,
			Zoom = 1.08,
			Layers = {
				art("Half", "A", 1, 58),
				art("Cracks", "Ink", 2.1, 15),
				art("Shards", "Paper", 1.7, 40, { Front = true, Grow = 0.2 }),
			},
		},
		{
			Hold = 0.2,
			Back = "Paper",
			Body = "Ink",
			Blade = "A",
			Roll = 4,
			Layers = {
				art("Focus", "A", 1.8, 12),
				art(hero, "Ink", 1.9, 80, { Grow = 0.2 }),
				art(hero, "B", 1.72, 80, { Grow = 0.2 }),
				art(hero, "Paper", 1, 110, { Grow = 0.3 }),
			},
		},
		{
			Hold = 0.28,
			Back = "Paper",
			Body = "Ink",
			Blade = "Ink",
			Zoom = 0.94,
			Layers = {
				art("Half", "A", 1, 238),
				art("Cracks", "Ink", 2.2, 70),
				art("Burst", "B", 1.3, 10, { Grow = 0.25 }),
				art("Burst", "Paper", 0.95, 30, { Grow = 0.25 }),
			},
		},
	}
end

-- Motif d'une lame : le dessin qui envahit son explosion
function Impacts.hero(bladeId: string): string
	local blade = Impacts.Blades[bladeId] or Impacts.Blades.PocketKnife
	return Impacts.Styles[blade.Style].Blast[2].Layers[2].Art
end

-- Les dessins et la palette d'une lame pour ce moment
function Impacts.of(bladeId: string, moment: string): ({ Drawing }, Palette)
	local blade = Impacts.Blades[bladeId] or Impacts.Blades.PocketKnife
	if moment == "Apex" then
		return apex(Impacts.hero(bladeId)), blade
	end
	local style = Impacts.Styles[blade.Style]
	return style[moment] or style.Pierce, blade
end

-- Éclosion de l'œuf : un éclat aux couleurs de la mutation, ou de la rareté. `hexes` : une ou plusieurs couleurs
local HATCH = blast("Burst", "Focus")
function Impacts.hatch(hexes: { string }): ({ Drawing }, Palette)
	return HATCH, { Ink = "#0B0E1A", Paper = "#FFF8EC", A = hexes[math.min(2, #hexes)], B = hexes[1] } :: Palette
end

-- Dessins utilisés par une lame (à charger avant la scène)
function Impacts.images(bladeId: string): { string }
	local seen: { [string]: boolean } = {}
	local list: { string } = {}
	for moment in Impacts.Seconds do
		for _, drawing in Impacts.of(bladeId, moment) do
			for _, layer in drawing.Layers do
				local image = Impacts.Textures[layer.Art]
				if image and not seen[image] then
					seen[image] = true
					table.insert(list, image)
				end
			end
		end
	end
	return list
end

-- Luminance d'une couleur, de 0 à 1 (sert à compter les éclairs)
function Impacts.luminance(hex: string): number
	local function part(from: number): number
		return (tonumber(string.sub(hex, from, from + 1), 16) :: number) / 255
	end
	return 0.2126 * part(2) ^ 2.2 + 0.7152 * part(4) ^ 2.2 + 0.0722 * part(6) ^ 2.2
end

return Impacts
