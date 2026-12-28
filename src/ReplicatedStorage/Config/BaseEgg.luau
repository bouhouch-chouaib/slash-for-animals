--!strict
-- L'œuf du jour (doc 02 §14) : posé devant la base du joueur à la fin du tutoriel, puis chaque jour. Il éclot le lendemain :
-- c'est sa raison de revenir. Jours, bonus et choix de l'œuf : Config/Daily ; ce qu'il contient : Config/Quests, Eggs.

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

-- Prêt au changement de jour (minuit UTC, comme les quêtes), mais le tout premier jamais avant tant de secondes : fini
-- juste avant minuit, le tutoriel donnerait un œuf déjà prêt
BaseEgg.LeastSeconds = 6 * 3600

-- Dans le repère de la base (Front : distance à la clôture) : plus avancé que le panneau d'amélioration de la base et à côté
-- de lui, pas devant : ni le panneau, ni le chemin du portillon ne sont gênés (demande de Chouaib, 27 déc.)
BaseEgg.Spot = { X = -15, Front = 12 }
BaseEgg.PromptDistance = 11

-- Silhouette d'œuf dans son aura, avec un « ? » devant. Sa forme et ses couleurs sont celles de l'écran de la flamme
-- (Theme.Daily.Eggs)
BaseEgg.Look = {
	Height = 3.6, -- taille pour laquelle l'aura est réglée
	Mark = { Size = 1.8, Y = 0.5, Ahead = 3 }, -- « ? » : studs, part de la hauteur, avancé vers la caméra
	Light = { Brightness = 0.8, Range = 8 },
}
-- Plus la flamme dure, plus l'œuf est grand et son aura fournie. Claws : nombre de griffes
BaseEgg.Tiers = {
	FlameSpark = { Height = 3.4, Claws = 3 },
	FlameWarm = { Height = 3.6, Claws = 4 },
	FlameHot = { Height = 3.8, Claws = 4 },
	FlameWild = { Height = 4, Claws = 5 },
	FlameGiant = { Height = 4.8, Claws = 5 },
	FlameRainbow = { Height = 4.8, Claws = 6 },
	FlameDiamond = { Height = 4.8, Claws = 6 },
} :: { [string]: { Height: number, Claws: number } }

-- Aura manga autour de l'œuf (BaseEggController/Aura), d'après l'image de Chouaib du 26 déc. 2026. Images de
-- tools/vfx/egg_aura.py. Allégée le 27 déc. à sa demande (elle encombrait) : un seul éclat au sol, moins de griffes, plus
-- petites, ni traits debout ni brume. Tailles en studs, vitesses en radians/s, Clear : transparence
BaseEgg.Aura = {
	Images = {
		Burst = "rbxassetid://94463777236012",
		Claw = "rbxassetid://114917798483617",
		Swirl = "rbxassetid://75881316152568",
	} :: { [string]: string },
	Brightness = 1.3,
	MaxDistance = 200,
	-- Éclats au sol
	Floors = {
		{ Size = 7.5, Height = 0.12, Spin = 0.3, Pulse = 0.05, Beat = 2.1, Clear = 0.25 },
	},
	-- Griffes : elles sortent près de l'œuf (Foot), s'écartent (Bulge) et se referment au-dessus de lui (Tip)
	Claws = {
		Foot = 1.9,
		Tip = 2.1,
		Height = 4.6,
		Bulge = 3.2,
		Width = 0.85,
		Twist = 0.5, -- la pointe tourne autour de l'œuf (radians)
		Drift = 0.7,
		Seconds = 3, -- une vie
		Up = 0.3, -- parts de la vie : dressée, puis début de l'effacement
		Hold = 0.62,
		Segments = 14,
	},
	Rises = {
		-- Quelques tourbillons
		Swirl = {
			Image = "Swirl",
			Colors = { "#FFFFFF", "#FFC4E8" },
			Emission = 0.4,
			Wide = 5,
			Tall = 3.5,
			Inside = true,
			Rate = 1.5,
			Seconds = { 1.6, 2.4 },
			Size = 0.7,
			Rise = 2,
			Clear = 0,
			Spin = 260,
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

-- Texte au-dessus : la flamme et ses jours, puis « ÉCLOT DANS 14:23:10 » (studs). Flame : part de la hauteur
BaseEgg.Sign = { Width = 7.5, Height = 3.7, Above = 3.1, Flame = 0.38, MaxDistance = 90 }

BaseEgg.Calm = 3 -- les messages (flamme allumée, œuf prêt) attendent que l'écran soit libre depuis tant de secondes

return BaseEgg
