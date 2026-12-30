--!strict
-- Lancers d'arme sur l'animal, montés en plusieurs plans (doc 02 §8, doc 07 §C1). Le joueur ne va pas au
-- contact : il lance son arme. Le résultat est déjà décidé par le serveur ; rien ici ne le change.
-- Une scène = la suite de ses plans. `Long` : dès le 3ᵉ palier, ou pour une grosse prise (Throws.LongOneIn) ; `Awake` :
-- seulement si la chance tirée est parmi les meilleures de cette lame (Awake.Share).
-- Les lames sans scène gardent l'ancienne attaque (Config/Cinematic.Tiers).
-- Module pur : lu aussi par les tests.

local Impacts = require("./Impacts") -- par chemin : lisible aussi hors de Studio (tests)
local Strikes = require("./Strikes")
local ThrowScenes = require("./ThrowScenes")

export type Vec3 = ThrowScenes.Vec3
export type Shot = ThrowScenes.Shot
export type WindStroke = { Wide: number, Rise: number, Lag: number, Pale: number, Over: number, Clear: number }
export type Flight = ThrowScenes.Flight
export type Finish = ThrowScenes.Finish
export type Scene = ThrowScenes.Scene
export type Element = ThrowScenes.Element

local Throws = {}

-- À l'oreille (Config/SoundCues) : l'explosion grossit avec la rareté de la lame ; HushBefore : vrai silence juste
-- avant elle (s)
Throws.BlastSounds = {
	Common = 1,
	Uncommon = 1,
	Rare = 2,
	Epic = 2,
	Legendary = 3,
	Mythic = 3,
	Exotic = 3,
	Cosmic = 3,
	Divine = 3,
} :: { [string]: number }
Throws.HushBefore = 0.09

-- Lame éveillée : la chance tirée est dans cette part des meilleurs tirages possibles de la lame, ou le lancer
-- était EXCEPTIONNEL. Un simple dé à six faces s'éveille donc sur un 6.
Throws.Awake = {
	Share = 0.2,
	Grow = 1.87, -- la lame devient géante pendant le vol
	Blast = 1.5, -- l'explosion grandit d'autant…
	FarBlast = 1.5, -- …et encore, vue de loin
	-- De loin, une lame sans feu rejoue sa technique en géant, autour d'une colonne de lumière à ses couleurs
	Far = {
		Kinds = { Film = true, Spikes = true, Bolts = true, Winds = true, Orb = true, Eruption = true },
		Grow = 1.9,
		Seconds = 0.7, -- elle se déploie en tant de temps, puis reste
		Column = { Width = 8, Height = 45, Stay = 0.7 }, -- studs, × Grow et l'échelle de l'animal
		Dust = { Count = 26, Ring = 16, Size = { 7, 13 }, Speed = { 12, 30 } },
	},
}

-- Version longue de la scène : à partir de ce palier, ou dès cette cote (« 1 sur N ») dans les premiers biomes
Throws.LongTier = 3
Throws.LongOneIn = 1_000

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
	Aside = 0.24, -- à côté de l'animal : cet écart avec son flanc, en longueurs de lame
	Touch = 0.75, -- au moment du coup, sa pointe s'arrête à cette part de la demi-épaisseur de l'animal
	PlantDepth = 0.33, -- part de sa longueur qui s'enfonce
	PlantLean = 22, -- degrés
	Return = { Height = 7, Turns = 2.5 }, -- retour à la main : hauteur de l'arc, tours
	-- En studs, × l'échelle de l'animal. Hang : elle fait demi-tour en l'air jusque-là après le début du plan
	Cross = { Out = 10, Out2 = 8, OutSeconds = 0.16, Hang = 0.14, PassSeconds = 0.16 },
	Boomerang = { Bow = 9, Orbit = 5, Turns = 2.2, Wave = 1.2, JoinSeconds = 0.14 }, -- Turns : tours par seconde autour de lui
	Bounce = { Height = 13, Turns = 2.4 },
	-- Apex : hauteur d'où elle tombe ; Climb : part du vol passée à monter ; Plant : où elle se plante (part du rayon)
	Drop = { Apex = 34, Climb = 0.5, Plant = 0.34, Lean = 12 },
	Dash = { Out = 9, Share = 0.86, Move = 0.45, Step = 137 }, -- Move : part de chaque passage en mouvement ; Step : degrés
	Soar = { Height = 46, UpSeconds = 0.4, DownSeconds = 0.17 },
	-- Judge : elle attend à Height dans le ciel, se retourne pointe en bas et grandit (Scale : × sa taille en main),
	-- s'élève encore de Windup avant de tomber. Plant, Lean, Depth : comme Drop, une fois au sol
	Judge = {
		Height = 62,
		UpSeconds = 0.7,
		TurnDelay = 0.1,
		TurnSeconds = 0.55,
		Scale = 4.8,
		Windup = 7,
		Power = 2,
		Plant = 0.75,
		Lean = 5,
		Depth = 0.3,
	},
}

-- Judge : arches et rochers effacés autour de l'animal, ils boucheraient ses plans larges (studs)
Throws.Clearing = { Back = 60, Front = 14, Arches = 120 }

-- Poussière soulevée par la lame qui se plante, et par la réception
Throws.Dust = { Count = 10, Ring = 2.5, Size = { 2, 3.5 }, Speed = { 5, 12 } }
Throws.ScorchStay = 2.2 -- la brûlure reste après la scène

Throws.Rush = { Count = 46, EverySeconds = 0.045, Inner = 0.42, Length = { 0.25, 0.6 }, Width = { 2, 7 } }

-- Regard du joueur : l'image se referme en une bande penchée
Throws.Band = { Height = 0.3, Angle = -5, Seconds = 0.12 }

-- Le ciel s'éteint pendant la scène (par-dessus l'éclairage du biome, LightingController:SetMood). Le jour revient
-- d'un coup avec l'œuf. La lumière ambiante est assez claire pour lire les visages sans les lumières posées : en
-- qualité basse, Roblox les coupe. Elle est bleutée, et aucun ciel n'est rouge : les murs de brique viraient au
-- rouge sombre, que Roblox compte comme du sang (28 déc. 2026)
local function night(air: string, bright: number?, ambient: string?): { [string]: { [string]: any } }
	return {
		Lighting = {
			ClockTime = 0,
			Brightness = bright or 0.9,
			Ambient = ambient or "#8E93B8",
			OutdoorAmbient = ambient or "#8E93B8",
			ColorShift_Top = "#000000",
		},
		Atmosphere = { Density = 0.36, Haze = 2.2, Offset = 0, Color = air },
		ColorCorrectionEffect = { Saturation = 0.12, Contrast = 0.1, TintColor = "#FFFFFF" },
	}
end
-- Dès qu'il se pose, dos à l'explosion, la lumière ambiante monte : sinon il n'est qu'une ombre devant elle
Throws.EndLight = { Ambient = "#B6BAD6", Seconds = 0.25 } -- un ciel plus clair a la sienne (End)
-- Le ciel derrière tout : un dégradé, du pied de l'horizon au zénith. Il s'étale sur Height ; au-dessus, la dernière couleur
-- continue jusqu'à Reach, sinon son bord se voit quand la caméra bascule vers le haut
Throws.Sky = { Distance = 420, Height = 900, Foot = -120, Reach = 3000, Width = 3400, Segments = 60 }
-- End : lumière ambiante de la fin, si EndLight assombrirait ce ciel ; Plate : ciel complet (Config/Apex.Skies), quand
-- la caméra regarde aussi d'en haut ; Lamp : part des lumières posées
type Sky = {
	Mood: { [string]: { [string]: any } },
	Colors: { string },
	At: { number },
	End: string?,
	Plate: string?,
	Lamp: number?,
}
Throws.Skies = {
	Party = { -- nuit du Nouvel An : l'horizon doré de la ville, bleu roi au-dessus
		Mood = night("#24388C"),
		Colors = { "#FFD98A", "#6A6AD8", "#1C2C86", "#070B2A" },
		At = { 0.14, 0.22, 0.42, 1 },
	},
	Ember = { -- braise
		Mood = night("#7A5A8C"),
		Colors = { "#FFE29A", "#FFB03D", "#6A4A8C", "#1E1A48" },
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
		Mood = night("#6A4A9C"),
		Colors = { "#FFE1F0", "#C99AF0", "#6A4AB0", "#1C1448" },
		At = { 0.16, 0.25, 0.44, 1 },
	},
	Autumn = { -- soir d'automne (kukri)
		Mood = night("#7A6A9C"),
		Colors = { "#FFE8A8", "#F0B84A", "#7A6AA8", "#2A2A5C" },
		At = { 0.16, 0.25, 0.44, 1 },
	},
	Frost = { -- nuit polaire
		Mood = night("#2E5A78"),
		Colors = { "#E6FAFF", "#7CC8F0", "#24588C", "#081628" },
		At = { 0.15, 0.24, 0.44, 1 },
	},
	Sea = { -- mer
		Mood = night("#0F4468"),
		Colors = { "#8FF0E6", "#2490C8", "#0E3C78", "#050E24" },
		At = { 0.15, 0.24, 0.44, 1 },
	},
	Moon = { -- clair de lune
		Mood = night("#26346A"),
		Colors = { "#C2D2FF", "#5C78D0", "#1E2A66", "#05081C" },
		At = { 0.14, 0.22, 0.42, 1 },
	},
	Forge = { -- fer chaud
		Mood = night("#4A4A6A"),
		Colors = { "#FFE0A8", "#E0A84A", "#5A5478", "#1A1A30" },
		At = { 0.15, 0.23, 0.4, 1 },
	},
	Titan = { -- améthyste et nuit
		Mood = night("#2E1A5E"),
		Colors = { "#C77BFF", "#5A1FA8", "#24104E", "#0A0618" },
		At = { 0.15, 0.24, 0.42, 1 },
	},
	Storm = { -- orage
		Mood = night("#2A2A5E"),
		Colors = { "#A8F6FF", "#3E7CD8", "#2C2468", "#0A0820" },
		At = { 0.14, 0.22, 0.42, 1 },
	},
	Sand = { -- tempête de sable
		Mood = night("#7A6A5A"),
		Colors = { "#FFE9B0", "#E0B050", "#7A6A8C", "#24223C" },
		At = { 0.16, 0.26, 0.46, 1 },
	},
	Lava = {
		Mood = night("#6A4A8C"),
		Colors = { "#FFE9A0", "#FFB52E", "#5A3F8C", "#1A1644" },
		At = { 0.14, 0.22, 0.4, 1 },
	},
	Ghost = { -- spectres
		Mood = night("#1E4A44"),
		Colors = { "#A8FFD0", "#2FA880", "#3A1E78", "#0A0620" },
		At = { 0.14, 0.23, 0.46, 1 },
	},
	FrostFire = { -- le feu en bas, la glace en haut
		Mood = night("#5A5A9C"),
		Colors = { "#FFE08A", "#A89AE8", "#3E6EB8", "#142A5C" },
		At = { 0.14, 0.22, 0.46, 1 },
	},
	Wind = {
		Mood = night("#1E5A58"),
		Colors = { "#E0FFF6", "#5CD0BC", "#1E6A78", "#081C2C" },
		At = { 0.15, 0.25, 0.48, 1 },
	},
	Prism = {
		Mood = night("#4A3A7A"),
		Colors = { "#FFC2EC", "#B07BFF", "#3E5AC8", "#0E0C30" },
		At = { 0.15, 0.25, 0.46, 1 },
	},
	Void = {
		Mood = night("#1E0E3E"),
		Colors = { "#A86BFF", "#4A1AA8", "#170A38", "#020106" },
		At = { 0.13, 0.2, 0.36, 1 },
	},
	Cosmos = {
		Mood = night("#2A2460"),
		Colors = { "#FFE0A0", "#B07BE8", "#34329C", "#06061E" },
		At = { 0.13, 0.21, 0.42, 1 },
	},
	Eclipse = { -- le bord du monde brûle, le ciel est noir
		Mood = night("#4A2A6E"),
		Colors = { "#FFD98A", "#8A5AC8", "#2C1A5E", "#0A0828" },
		At = { 0.12, 0.19, 0.34, 1 },
	},
	Heaven = { -- l'aube du paradis : or à l'horizon, lavande, azur profond au-dessus ; le blanc y reste blanc
		Mood = night("#8C7CB4", 1, "#C4B6CC"),
		End = "#CFC2D4",
		Plate = "Heaven",
		Lamp = 0.4,
		Colors = { "#FFF3C8", "#FFCF78", "#8E7CCB", "#2A3484" },
		At = { 0.15, 0.25, 0.5, 1 },
	},
} :: { [string]: Sky }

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
	Tongues = 14, -- flammes autour du cercle, une grande, une petite
	Overlap = 1.25,
	DrawSeconds = 0.34, -- le feu court le long du cercle, des deux côtés de la lame
	CloseSeconds = 0.4, -- puis il se referme…
	CloseRadius = 0.46, -- …jusqu'à cette part de son rayon…
	CloseHeight = 1.35, -- …en montant d'autant
	Spin = 34, -- degrés par seconde
	Scorch = 2.2, -- largeur du cercle de braise, en rayons
	Light = { Color = "#FFC23D", Brightness = 0.8, Range = 22 },
	Blast = { Width = 34, Share = 0.5 }, -- Share : part de cette largeur que le feu couvre vraiment
	Comet = { Count = 3, Length = 6, Width = 0.42, Nose = 0.4, Light = 1.5 }, -- Nose : la pointe dépasse du feu
}

-- Traits de lame sur l'animal
Throws.Cuts = {
	Draw = 0.06, -- le trait file d'un bout à l'autre…
	Stay = 0.28, -- …puis s'amincit
	Near = 0.4, -- avancé vers la caméra (part de sa longueur) : l'animal ne le cache pas
	Share = 0.72, -- les traits de la technique tiennent dans cette part du plan
	Spread = 0.22, -- écart de chacun au milieu de l'animal (part de sa hauteur)
	LastScale = 1.9, -- ceux de la fin sont plus longs…
	LastSeconds = 0.5, -- …et restent plus longtemps
}

-- Feuilles, pétales, flocons, sable : des formes de Assets/Vfx (`Shape` de la lame, Leaf par défaut)
Throws.Flakes = {
	Size = 1.35, -- studs ; × `Size` de la lame
	Radius = { 0.3, 0.95 }, -- parts du rayon de la scène
	Spin = { 1.1, 1.9 }, -- tours par seconde
	GrowSeconds = 0.4,
	Tight = 0.6, -- le tourbillon se resserre pendant le rappel
	BlastSpeed = { 16, 34 }, -- studs/s, à l'explosion
	Stay = 0.35, -- puis elles rapetissent (s)…
	Leave = 0.4, -- …jusqu'à rien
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

-- Poussière au ras du sol, quand la technique commence
Throws.Puff = { Dust = { Count = 14, Ring = 4, Size = { 3, 5 }, Speed = { 10, 22 } } }

-- Éléments de technique (ThrowScene/Elements ; une lame choisit les siens dans ThrowScenes)
Throws.Elements = {
	-- Pics : ils percent le sol, restent, puis volent en éclats
	Spikes = {
		RiseSeconds = 0.13,
		Over = 1.12,
		Shards = 2,
		ShardSize = 0.5,
		-- Un pic entre la caméra et l'animal s'enfonce. Sink : part de sa hauteur ; Soft : fondu, en hauteurs
		-- d'animal ; Eye : jamais si près de la caméra (studs)
		Sink = 0.88,
		Soft = 0.4,
		Eye = 4,
	},
	Bolts = { Life = 0.17, Segments = 9, Jitter = 0.07, Branches = 2, Core = 0.38, Flare = 1.8 },
	Swarm = {
		Dome = 1.9, -- distance à l'animal, en rayons de la scène
		AppearSeconds = 0.14,
		HitSeconds = 0.1,
		Gap = 0.35, -- elles s'arrêtent autour de lui, jamais dedans : la pointe à cet écart (× l'échelle)
		Rain = { High = 46, Drift = 16, Spread = 1.5, Seconds = 0.24 },
		Trail = { Width = 0.5, Seconds = 0.22 },
	},
	Winds = {
		FadeSeconds = 0.65,
		BlastOut = 1.4, -- l'explosion les élargit (× par seconde)…
		BlastUp = 30, -- …et les emporte vers le ciel (studs/s)
		Climb = 0.45, -- montées par seconde
		Ends = 0.15, -- part de sa course où un vent naît, puis meurt
		-- Les traits d'un ruban. Wide et Rise : en parts de sa largeur ; Lag : retard (s) ; Pale : vers le blanc ;
		-- Over : passe devant les autres ; Clear : transparence
		Strokes = {
			{ Wide = 0.62, Rise = 0, Lag = 0, Pale = 0, Over = 0, Clear = 0.15 },
			{ Wide = 0.2, Rise = 0.04, Lag = 0, Pale = 0.75, Over = 0.3, Clear = 0 },
			{ Wide = 0.13, Rise = 0.62, Lag = 0.05, Pale = 0.35, Over = 0.1, Clear = 0 },
		} :: { WindStroke },
		Knots = { 0, 0.12, 0.35, 0.65, 1 }, -- la courbe, de la tête à la queue…
		Widths = { 0.12, 0.85, 1, 0.6, 0 }, -- …et sa largeur
		Segments = 14,
	},
	Tail = { Seconds = 0.4, Back = 1.5 },
	Rays = { High = 11, Out = 1.25, Transparency = 0.15 },
	Orb = {
		SwallowAt = 0.8,
		CollapseSeconds = 0.14,
		Pulse = 0.04,
		Color = "#4A22B8",
		-- Coups de pinceau qui tournent autour de lui. Size : × son diamètre ; Tilt : degrés ; Turns : par seconde
		Rings = {
			{ Mesh = "Arc3", Size = 1.35, Tilt = 68, Turns = 1.3, Color = "#B07BFF" },
			{ Mesh = "Arc4", Size = 1.6, Tilt = 74, Turns = -0.9, Color = "#F3ECFF" },
			{ Mesh = "Arc3", Size = 1.2, Tilt = 40, Turns = 1.8, Color = "#7A3BFF" },
		},
	},
	Pillar = { InSeconds = 0.09, Stay = 0.3, OutSeconds = 0.5, Core = 0.45 },
	Eruption = { Out = 1.15 },
	Sparks = { Size = 0.28 },
	Flicker = 0.06, -- secondes
	FilmInset = 4, -- pixels
}

Throws.Scenes = ThrowScenes.List

-- Plans joués, avec leur début (s), et la durée totale. `BlastAt` : l'explosion, qui emporte l'animal
export type Timed = { Shot: Shot, At: number, Seconds: number, Hold: number } -- Hold : figé au début
export type Timeline = { Shots: { Timed }, Total: number, BlastAt: number, At: { [string]: number } }

-- Mode Lancer : la lame arrive de loin, le joueur est resté sur la plateforme. Les plans du départ sautent, et les
-- deux plans où il se pose sont remplacés par ceux-ci, sur l'animal
Throws.Afar = {
	Skip = { Eyes = true, Hand = true, Wings = true, Coil = true, Release = true } :: { [string]: boolean },
	Shots = {
		-- La lame s'arrache et repart dans le ciel, l'air se vide
		Catch = {
			Id = "Catch",
			Seconds = 0.5,
			On = "Prey",
			Eye = { { -3, 0.5, -9.6 }, { -2.4, -0.3, -8 } },
			Look = { { 0, 0.7, 0 }, { 0, 0.9, 0 } },
			Fov = { 60, 54 },
			Roll = { 4, -3 },
			Ease = "Out",
		},
		Blast = {
			Id = "Blast",
			Seconds = 0.85,
			On = "Prey",
			Eye = { { -2.4, -0.2, -8.6 }, { -3.6, 1.8, -13 } },
			Look = { { 0, 0.7, 0 }, { 0, 1.2, 0 } },
			Fov = { 54, 66 },
			Roll = { -3, 3 },
			Ease = "Out",
		},
	} :: { [string]: Shot },
	-- Elle repart vers la base : en arrière et en l'air (studs, × l'échelle de l'animal)
	Return = { At = 0.08, Seconds = 0.3, Back = 46, Up = 40 },
}

function Throws.timeline(scene: Scene, tier: number, awake: boolean, afar: boolean?): Timeline
	local long = tier >= Throws.LongTier
	local list: { Timed } = {}
	local at: { [string]: number } = {}
	local t = 0
	for _, own in scene.Shots do
		local shot = if afar then Throws.Afar.Shots[own.Id] or own else own
		if (not shot.Awake or awake) and not (afar and Throws.Afar.Skip[shot.Id]) then
			local seconds = if long then shot.LongSeconds or shot.Seconds else shot.Seconds
			-- L'image d'impact fige le début de son plan
			local hold = 0
			if shot.Id == "Pierce" then
				hold = Strikes.Seconds.Pierce
				seconds += Strikes.PierceMore
			elseif shot.Id == "Blast" or shot.Id == "Quake" then
				hold = if shot.Id == "Blast" then Strikes.Seconds.Blast else Impacts.Seconds.Smite
				seconds += hold
			end
			table.insert(list, { Shot = shot, At = t, Seconds = seconds, Hold = hold })
			at[shot.Id] = t
			t += seconds
		end
	end
	return { Shots = list, Total = t, BlastAt = at.Blast or t, At = at }
end

return Throws
