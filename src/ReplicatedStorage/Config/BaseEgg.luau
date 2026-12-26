--!strict
-- L'œuf du lendemain (doc 02 §14 bis) : posé devant la base du joueur à la fin du tutoriel, il éclot le lendemain. Un seul par
-- joueur : c'est sa raison de revenir. Ce qu'il contient : Config/Quests, Eggs.Tomorrow.

-- Une couche de l'aura qui monte dans un cylindre autour de l'œuf (BaseEgg.Aura.Rises)
export type Rise = {
	Image: string, -- BaseEgg.Aura.Images, sinon BladeAuras.Textures
	Colors: { string }, -- de la naissance à la fin
	Emission: number,
	Wide: number, -- diamètre et hauteur du cylindre de départ (studs)
	Tall: number,
	Inside: boolean?, -- naît dans tout le cylindre, pas seulement sur son bord
	Rate: number,
	Seconds: { number },
	Size: number,
	Rise: number, -- accélération vers le haut (studs/s²)
	Clear: number, -- transparence au plus fort
	Stretch: number?, -- étirée en hauteur
	Spin: number?, -- degrés par seconde ; sans lui, la couche reste debout
	Grid: number?, -- planche 2 x 2 : images par seconde
}

local BaseEgg = {}

BaseEgg.Reward = { Egg = "Tomorrow" } -- Config/Quests, Reward

-- Prêt au changement de jour (minuit UTC, comme les quêtes), mais jamais avant tant de secondes : fini juste avant minuit,
-- le tutoriel donnerait un œuf déjà prêt
BaseEgg.LeastSeconds = 6 * 3600

-- Dans le repère de la base (Front : distance à la clôture) : devant le portillon, juste à gauche du chemin. Plus à
-- gauche, le panneau de la base le cache au joueur qui arrive
BaseEgg.Spot = { X = -5.5, Front = 9 }
BaseEgg.ClaimDistance = 40 -- le serveur le refuse de plus loin (studs)
BaseEgg.PromptDistance = 11

-- Coquille mystère : la forme d'un œuf fini (Assets/Eggs), presque noire dans son aura, avec un « ? » devant
BaseEgg.Look = {
	Model = "WobblyJelly",
	Height = 4.6,
	Body = "#3B1652",
	Mark = { Size = 2.3, Y = 0.5, Ahead = 4.6 }, -- « ? » : studs, part de la hauteur, avancé vers la caméra
	Light = { Color = "#FF3B62", Brightness = 1.1, Range = 12 },
}

-- Aura manga autour de l'œuf (BaseEggController/Aura), d'après l'image de Chouaib du 26 déc. 2026. Images de
-- tools/vfx/egg_aura.py. Tailles en studs, vitesses en radians/s, Clear : transparence
BaseEgg.Aura = {
	Images = {
		Burst = "rbxassetid://94463777236012",
		Claw = "rbxassetid://114917798483617",
		Streaks = "rbxassetid://96417117034530",
		Swirl = "rbxassetid://75881316152568",
	} :: { [string]: string },
	Brightness = 1.3,
	MaxDistance = 200,
	-- Éclats au sol : deux fois le même dessin, en sens contraires
	Floors = {
		{ Size = 15, Height = 0.12, Spin = 0.22, Pulse = 0.04, Beat = 2.1, Clear = 0.12 },
		{ Size = 9.5, Height = 0.2, Spin = -0.5, Pulse = 0.09, Beat = 3.4, Clear = 0.25 },
	},
	-- Griffes : elles sortent près de l'œuf (Foot), s'écartent (Bulge) et se referment au-dessus de lui (Tip)
	Claws = {
		Count = 7,
		Foot = 3,
		Tip = 3.6,
		Height = 7.6,
		Bulge = 5.5,
		Width = 1.35,
		Twist = 0.5, -- la pointe tourne autour de l'œuf (radians)
		Drift = 0.7,
		Seconds = 2.6, -- une vie
		Up = 0.3, -- parts de la vie : dressée, puis début de l'effacement
		Hold = 0.62,
		Segments = 18,
	},
	Rises = {
		-- Traits de pinceau debout
		Violet = {
			Image = "Streaks",
			Colors = { "#B25CFF", "#7A35E8" },
			Emission = 0,
			Wide = 12.5,
			Tall = 5,
			Rate = 15,
			Seconds = { 0.7, 1.2 },
			Size = 5.6,
			Rise = 7,
			Clear = 0.1,
			Stretch = 0.5,
			Grid = 1,
		},
		Lilac = {
			Image = "Streaks",
			Colors = { "#FFE9FF", "#FF9AD0" },
			Emission = 0.2,
			Wide = 11.5,
			Tall = 5,
			Rate = 15,
			Seconds = { 0.6, 1.1 },
			Size = 5.2,
			Rise = 8,
			Clear = 0.05,
			Stretch = 0.5,
			Grid = 1,
		},
		-- Brume rouge
		Haze = {
			Image = "Glow",
			Colors = { "#FF2A4A", "#D01050" },
			Emission = 0,
			Wide = 12,
			Tall = 4,
			Rate = 9,
			Seconds = { 1.2, 1.9 },
			Size = 5.5,
			Rise = 2,
			Clear = 0.82,
		},
		-- Tourbillons et poussière de lumière
		Swirl = {
			Image = "Swirl",
			Colors = { "#FFFFFF", "#FFC4E8" },
			Emission = 0.4,
			Wide = 8,
			Tall = 5,
			Inside = true,
			Rate = 3.5,
			Seconds = { 1.6, 2.4 },
			Size = 0.95,
			Rise = 2.6,
			Clear = 0,
			Spin = 260,
		},
		Dust = {
			Image = "Glow",
			Colors = { "#FFFFFF", "#FF7AAE" },
			Emission = 0.4,
			Wide = 9,
			Tall = 4,
			Inside = true,
			Rate = 16,
			Seconds = { 1.2, 2.2 },
			Size = 0.42,
			Rise = 3,
			Clear = 0,
		},
	} :: { [string]: Rise },
	Ready = { Speed = 1.9, Grow = 1.2, Rate = 2 }, -- prêt : plus vite, plus grand, plus dense
}

-- Il remue de temps en temps ; prêt à éclore, il s'agite sans arrêt
BaseEgg.Shake = {
	Every = 4.5, -- secondes entre deux secousses
	Seconds = 0.7,
	Degrees = 7,
	Speed = 24,
	Ready = { Degrees = 9, Speed = 11, Hop = 0.55 },
}
BaseEgg.Appear = { Seconds = 0.6, Dust = 14, Cube = 0.6, Color = "#F4EBD8" }

-- Texte au-dessus : « ÉCLOT DANS 14:23:10 » (studs)
BaseEgg.Sign = { Width = 11, Height = 3.6, Above = 3.6, MaxDistance = 130 }

BaseEgg.Calm = 3 -- le message attend que l'écran soit libre depuis tant de secondes

return BaseEgg
