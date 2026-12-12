--!strict
-- Mannequins d'entraînement (doc 05 §7, doc 02 §11).
-- Un mannequin par plot, amélioré sur place. Coups automatiques, série, bulle x2.
-- Noms affichés : Shared/Strings, clé "Dummy.<Id>".

export type Dummy = {
	Id: string,
	Level: number, -- valeur sauvegardée dans DummyLevel
	Price: number,
	Gain: number, -- Range gagnée par coup, avant série et boosts
	Debris: string, -- matière, pour le son d'impact (dummy_hit_<Debris>)
	V0: boolean,
}

local Dummies = {}

Dummies.List = {
	{ Id = "StrawBale", Level = 1, Price = 1, Gain = 1, Debris = "Straw", V0 = true },
	{ Id = "WoodenDummy", Level = 2, Price = 1_500, Gain = 3, Debris = "Wood", V0 = true },
	{ Id = "BambooPost", Level = 3, Price = 15_000, Gain = 10, Debris = "Bamboo", V0 = true },
	{ Id = "StoneGolem", Level = 4, Price = 250_000, Gain = 25, Debris = "Stone", V0 = true },
	{ Id = "DojoArmor", Level = 5, Price = 4e6, Gain = 60, Debris = "Metal", V0 = false },
	{ Id = "CrystalTotem", Level = 6, Price = 60e6, Gain = 150, Debris = "Crystal", V0 = false },
	{ Id = "BronzeAutomaton", Level = 7, Price = 1e9, Gain = 400, Debris = "Bronze", V0 = false },
	{ Id = "MagmaGolem", Level = 8, Price = 15e9, Gain = 1_000, Debris = "Magma", V0 = false },
	-- Ruines : parties lumineuses (Neon) à partir d'ici
	{ Id = "AncientColossus", Level = 9, Price = 35e9, Gain = 1_400, Debris = "Stone", V0 = false },
	{ Id = "JadeGuardian", Level = 10, Price = 80e9, Gain = 2_000, Debris = "Crystal", V0 = false },
	{ Id = "LivingSarcophagus", Level = 11, Price = 180e9, Gain = 2_800, Debris = "Straw", V0 = false },
	{ Id = "SunIdol", Level = 12, Price = 400e9, Gain = 4_000, Debris = "Bronze", V0 = false },
	-- Pics célestes
	{ Id = "CloudSentinel", Level = 13, Price = 900e9, Gain = 5_600, Debris = "Stone", V0 = false },
	{ Id = "StormGriffin", Level = 14, Price = 2e12, Gain = 8_000, Debris = "Stone", V0 = false },
	{ Id = "ThunderGolem", Level = 15, Price = 4.5e12, Gain = 11_000, Debris = "Crystal", V0 = false },
	{ Id = "SkyTitan", Level = 16, Price = 10e12, Gain = 16_000, Debris = "Metal", V0 = false },
	-- Ombres : aura de particules à partir d'ici
	{ Id = "ShadowWraith", Level = 17, Price = 25e12, Gain = 22_000, Debris = "Crystal", V0 = false },
	{ Id = "Gargoyle", Level = 18, Price = 55e12, Gain = 32_000, Debris = "Stone", V0 = false },
	{ Id = "AbyssDemon", Level = 19, Price = 125e12, Gain = 45_000, Debris = "Magma", V0 = false },
	{ Id = "VoidReaper", Level = 20, Price = 300e12, Gain = 63_000, Debris = "Metal", V0 = false },
	-- Cosmos : pièces animées à partir d'ici
	{ Id = "MeteorGolem", Level = 21, Price = 700e12, Gain = 90_000, Debris = "Magma", V0 = false },
	{ Id = "NebulaTotem", Level = 22, Price = 1.6e15, Gain = 125_000, Debris = "Crystal", V0 = false },
	{ Id = "StarWarden", Level = 23, Price = 3.5e15, Gain = 180_000, Debris = "Metal", V0 = false },
	{ Id = "PlanetColossus", Level = 24, Price = 8e15, Gain = 250_000, Debris = "Stone", V0 = false },
	-- Prestige (la Range est plafonnée au Cosmos)
	{ Id = "BlackHoleIdol", Level = 25, Price = 18e15, Gain = 350_000, Debris = "Crystal", V0 = false },
	{ Id = "InfinityTitan", Level = 26, Price = 40e15, Gain = 500_000, Debris = "Crystal", V0 = false },
} :: { Dummy }

-- Un coup automatique toutes les X secondes, compté par le serveur
Dummies.StrikeInterval = 0.45
Dummies.StrikesPerSet = 3 -- coups de la variante entraînement d'un set d'attaque, joués en boucle

-- Distance d'affichage du prompt « ACHETER » du panneau d'amélioration
Dummies.SignPromptDistance = 8
-- Pendant la séance le joueur est figé au centre du cercle et ne sort qu'avec QUITTER. Filet de
-- sécurité : s'il se retrouve plus loin que ça du centre (téléporté…), la séance s'arrête.
Dummies.StopDistance = 16

-- Cercle en pointillés au sol, devant le plot (World.Hub.DummySpot = son centre) : entrer dedans
-- lance l'entraînement. Le joueur se met en garde au centre, face à la pelouse.
Dummies.Ring = {
	Radius = 4,
	Dashes = 16,
	DashShare = 0.55, -- part du tour couverte par les traits (le reste : les trous)
	Width = 0.45,
	Thickness = 0.1,
	Color = "#FFFFFF",
	-- Marge acceptée par le serveur au-delà du rayon : il voit le joueur avec un temps de retard
	-- (à 24 studs/s, 0,1 s de latence = 2,4 studs)
	EnterTolerance = 3,
	CheckSeconds = 0.1, -- fréquence de vérification côté client
	RetrySeconds = 0.25, -- si le serveur refuse (pas encore dans le cercle de son point de vue)…
	MaxRetries = 8, -- …le client redemande tant qu'il est dedans, jusqu'à ce nombre d'essais
}
-- Au repos, le mannequin attend au bord du cercle, côté pelouse, tout près du joueur. Quand
-- l'entraînement commence, il glisse sur son rail jusqu'à sa place de combat, loin du joueur (les
-- gestes du personnage seront faits pour cette distance), puis les coups partent.
Dummies.RestDistance = 3 -- du centre du cercle au mannequin, au repos
Dummies.StandDistance = 14 -- du centre du cercle au mannequin, pendant l'entraînement

-- Rail façon rail de placard, du bord du cercle à la place de combat : une bande de métal encastrée
-- dans le sol avec une fente sombre au milieu ; le socle glisse dessus, centré sur la fente
Dummies.Rail = {
	Height = 0.04, -- le dessus de la bande dépasse à peine du sol ; le socle est posé dessus
	Sink = 0.3, -- partie enfoncée dans le sol
	Width = 0.9, -- largeur de la bande de métal
	SlotWidth = 0.25, -- largeur de la fente au milieu
	SlotLift = 0.01, -- la fente dépasse d'un rien la bande (pas de scintillement)
	Margin = 0.6, -- le rail dépasse du socle à chaque bout
	Colors = { Metal = "#9DA3B4", Slot = "#2B2D36" },
}

-- Glissade du mannequin sur le rail (spectacle client, mêmes chiffres pour tous les joueurs) :
-- une poussée d'un coup, puis le frottement du socle sur le rail le freine ; il arrive encore
-- lancé, la butée l'arrête en ressort. Son corps, pivot aux pieds, encaisse l'inertie : il part
-- vers l'avant au départ, bascule vers l'arrière au freinage et oscille avant de se redresser.
Dummies.Slide = {
	Friction = 40, -- décélération due au frottement (studs/s²)
	ArriveSpeed = 6, -- vitesse qui lui reste en arrivant à sa place (studs/s)
	StopFrequency = 14, -- ressort de la butée (rad/s)…
	StopDamping = 0.35, -- …et son amortissement (1 = sans rebond)
	SettleSeconds = 0.3, -- marge pour le rebond avant le premier coup
	LeanGain = 0.075, -- bascule du corps par studs/s² d'accélération du socle
	LeanFrequency = 9, -- le corps revient droit en ressort (rad/s)…
	LeanDamping = 0.18, -- …en oscillant un peu
	MaxLeanDegrees = 22,
}

-- Socle sous le mannequin : il change avec le mannequin (couleurs dans Plinths, par Id)
Dummies.Plinth = { Size = 3.6, Height = 0.6, TopHeight = 0.25, Inset = 0.3, Stud = 0.7 }
Dummies.Plinths = {
	StrawBale = { Side = "#B39A62", Top = "#CDB57E", Trim = "#76461C" }, -- caisse de bois clair
	WoodenDummy = { Side = "#8A5A3C", Top = "#B39A62", Trim = "#4E2E14" }, -- planches sombres
	BambooPost = { Side = "#5E9E3A", Top = "#9BCB5A", Trim = "#3F6B26" }, -- lattes de bambou
	StoneGolem = { Side = "#7C7F8C", Top = "#A7A9B4", Trim = "#55586A" }, -- pierre taillée
	DojoArmor = { Side = "#B0302A", Top = "#E0503F", Trim = "#F2C14E" }, -- laque rouge et or
	CrystalTotem = { Side = "#6A35C8", Top = "#A97BFF", Trim = "#E3D3FF" },
	BronzeAutomaton = { Side = "#9A5E2C", Top = "#C88A4A", Trim = "#5E3818" },
	MagmaGolem = { Side = "#3A2A28", Top = "#5A3A32", Trim = "#FF6A2B" },
	AncientColossus = { Side = "#6E7A5E", Top = "#8FA07A", Trim = "#3FE0C8" }, -- ruines moussues, runes turquoise
	JadeGuardian = { Side = "#2F8A5E", Top = "#58B884", Trim = "#E8D7A0" }, -- jade et ivoire
	LivingSarcophagus = { Side = "#8C7650", Top = "#B8A27A", Trim = "#2FB8A8" }, -- pierre sableuse, liseré turquoise
	SunIdol = { Side = "#C0702A", Top = "#F0A040", Trim = "#FFE27A" }, -- terre cuite et soleil
	CloudSentinel = { Side = "#C8D4E8", Top = "#F2F6FF", Trim = "#7FB8FF" }, -- nuage
	StormGriffin = { Side = "#4A5570", Top = "#6E7A98", Trim = "#FFE04A" }, -- ardoise et éclair
	ThunderGolem = { Side = "#2E3A66", Top = "#46558C", Trim = "#7FE8FF" }, -- orage
	SkyTitan = { Side = "#E8E2D0", Top = "#FFFFFF", Trim = "#FFD45A" }, -- marbre et auréole
	ShadowWraith = { Side = "#2A2238", Top = "#3E3252", Trim = "#9A6BFF" }, -- ombre violette
	Gargoyle = { Side = "#4E4E58", Top = "#6A6A76", Trim = "#FF3B3B" }, -- pierre sombre, yeux rouges
	AbyssDemon = { Side = "#3A1A2E", Top = "#56243F", Trim = "#C44BFF" }, -- abîme, flammes violettes
	VoidReaper = { Side = "#14121E", Top = "#24203A", Trim = "#5AF0FF" }, -- vide
	MeteorGolem = { Side = "#3A2A28", Top = "#54362E", Trim = "#FF8A2B" }, -- roche en fusion
	NebulaTotem = { Side = "#2A2060", Top = "#45358F", Trim = "#FF7AD9" }, -- nébuleuse
	StarWarden = { Side = "#1A2450", Top = "#2C3A7A", Trim = "#FFF2A8" }, -- nuit étoilée
	PlanetColossus = { Side = "#3A4A7A", Top = "#5468A8", Trim = "#FFC46A" }, -- planète et anneaux
	BlackHoleIdol = { Side = "#0E0C14", Top = "#1C1826", Trim = "#FF9A3C" }, -- disque d'accrétion
	InfinityTitan = { Side = "#F4F0FF", Top = "#FFFFFF", Trim = "#FF5AC8" }, -- prisme arc-en-ciel
}
-- Tous les mannequins ont la même hauteur, un peu plus grands que le personnage (doc 05 §7)
Dummies.Height = 6
-- Contour sombre autour du mannequin et de son socle, comme dans le jeu de référence (Highlight
-- sans remplissage ; le flash d'impact passe par le même Highlight)
Dummies.Outline = { Color = "#0B0E1A", Transparency = 0 }

-- Aura de particules des mannequins du niveau 17 et plus (doc 05 §7, doc 07 §3) : émetteurs posés
-- par le serveur, après la mise à l'échelle, sur une boîte invisible « AuraShell » soudée à la pièce
-- principale (taille de la pièce × AuraShell : plus large et plus profonde que le corps, pour qu'une
-- partie des particules naisse devant et sur les côtés au lieu d'être cachée dedans).
-- Sur l'herbe vert vif du hub, une fumée très lumineuse (LightEmission haut) devient invisible :
-- garder LightEmission bas pour les volutes, haut seulement pour les étincelles.
-- Texture : clé de AuraTextures, sinon de Config/Choreo.FxTextures. Tailles en studs (pour un
-- mannequin de Height studs), vitesses en studs/s, Rise = accélération vers le haut (studs/s²).
-- Size et Color vont de la naissance à la fin de la particule ; Transparency = opacité la plus forte,
-- atteinte à la fraction FadeIn de la vie, puis elle s'efface. Les particules naissent dans la boîte
-- de la pièce (Surface = false) : celles de devant sortent du corps, une boîte « Surface » ne les
-- fait partir que du dessus.
export type AuraEmitter = {
	Texture: string,
	Color: { string }, -- 1 ou 2 couleurs
	LightEmission: number,
	Rate: number, -- particules par seconde
	Lifetime: { number }, -- min, max (s)
	Size: { number }, -- naissance, fin
	Speed: { number }, -- min, max
	Spread: number, -- degrés autour du haut
	Rise: number,
	Drag: number,
	Spin: number, -- rotation max (degrés/s, dans les deux sens)
	Transparency: number,
	FadeIn: number, -- fraction de la vie (0 à 1)
	Surface: boolean, -- naît sur les faces de la boîte (sinon dans tout son volume)
}

Dummies.AuraShell = { 1.15, 0.9, 1.7 } -- x, y, z

-- Textures dessinées par tools/vfx/dummy_textures.py
Dummies.AuraTextures = {
	Wisp = "rbxassetid://111703567174237", -- volute de fumée (blanc, teinté)
}

Dummies.Auras = {
	-- Volutes violet sombre qui montent de la robe, quelques étincelles violettes
	ShadowWraith = {
		{
			Texture = "Wisp",
			Color = { "#B07CFF", "#3B2266" },
			LightEmission = 0.5,
			Rate = 32,
			Lifetime = { 1, 1.6 },
			Size = { 1.6, 2.8 },
			Speed = { 0.8, 1.6 },
			Spread = 70,
			Rise = 0.8,
			Drag = 1,
			Spin = 40,
			Transparency = 0.1,
			FadeIn = 0.12,
			Surface = false,
		},
		{
			Texture = "Sparkle",
			Color = { "#D9A8FF" },
			LightEmission = 1,
			Rate = 12,
			Lifetime = { 0.9, 1.5 },
			Size = { 0.6, 0.15 },
			Speed = { 0.8, 1.8 },
			Spread = 70,
			Rise = 2.5,
			Drag = 0.5,
			Spin = 90,
			Transparency = 0,
			FadeIn = 0.12,
			Surface = false,
		},
	},
	-- Poussière de pierre qui monte lentement, braises rouges
	Gargoyle = {
		{
			Texture = "Wisp",
			Color = { "#D8D8E4", "#70707C" },
			LightEmission = 0.05,
			Rate = 24,
			Lifetime = { 1.2, 1.8 },
			Size = { 1.4, 2.4 },
			Speed = { 0.5, 1.1 },
			Spread = 70,
			Rise = 0.6,
			Drag = 1,
			Spin = 30,
			Transparency = 0.1,
			FadeIn = 0.12,
			Surface = false,
		},
		{
			Texture = "Sparkle",
			Color = { "#FF5A4A" },
			LightEmission = 1,
			Rate = 10,
			Lifetime = { 0.8, 1.4 },
			Size = { 0.5, 0.12 },
			Speed = { 0.8, 1.8 },
			Spread = 70,
			Rise = 2.5,
			Drag = 0.5,
			Spin = 90,
			Transparency = 0,
			FadeIn = 0.12,
			Surface = false,
		},
	},
	-- Flammes violettes vives qui montent vite, étincelles roses
	AbyssDemon = {
		{
			Texture = "Wisp",
			Color = { "#C04BFF", "#4A1070" },
			LightEmission = 0.1,
			Rate = 34,
			Lifetime = { 1, 1.5 },
			Size = { 1.8, 0.8 },
			Speed = { 1.2, 2.2 },
			Spread = 45,
			Rise = 3,
			Drag = 1,
			Spin = 60,
			Transparency = 0,
			FadeIn = 0.12,
			Surface = false,
		},
		{
			Texture = "Sparkle",
			Color = { "#FF9BE8" },
			LightEmission = 1,
			Rate = 14,
			Lifetime = { 0.7, 1.2 },
			Size = { 0.55, 0.12 },
			Speed = { 1.5, 3 },
			Spread = 60,
			Rise = 4,
			Drag = 0.5,
			Spin = 120,
			Transparency = 0,
			FadeIn = 0.12,
			Surface = false,
		},
	},
	-- Fumée du vide teintée de cyan, éclats cyan
	VoidReaper = {
		{
			Texture = "Wisp",
			Color = { "#3AB8D8", "#141C2C" },
			LightEmission = 0.15,
			Rate = 28,
			Lifetime = { 1.1, 1.7 },
			Size = { 1.6, 2.8 },
			Speed = { 0.8, 1.5 },
			Spread = 70,
			Rise = 0.6,
			Drag = 1,
			Spin = 40,
			Transparency = 0.1,
			FadeIn = 0.12,
			Surface = false,
		},
		{
			Texture = "Sparkle",
			Color = { "#9AF8FF" },
			LightEmission = 1,
			Rate = 12,
			Lifetime = { 0.8, 1.4 },
			Size = { 0.6, 0.15 },
			Speed = { 0.8, 1.8 },
			Spread = 70,
			Rise = 2,
			Drag = 0.5,
			Spin = 90,
			Transparency = 0,
			FadeIn = 0.12,
			Surface = false,
		},
	},
	-- Fumée sombre de roche brûlée, gerbes de braises orange qui montent vite
	MeteorGolem = {
		{
			Texture = "Wisp",
			Color = { "#6A5048", "#2A2020" },
			LightEmission = 0,
			Rate = 20,
			Lifetime = { 1.2, 1.8 },
			Size = { 1.4, 2.6 },
			Speed = { 0.6, 1.2 },
			Spread = 70,
			Rise = 1.2,
			Drag = 1,
			Spin = 30,
			Transparency = 0.15,
			FadeIn = 0.12,
			Surface = false,
		},
		{
			Texture = "Sparkle",
			Color = { "#FFB347" },
			LightEmission = 1,
			Rate = 22,
			Lifetime = { 0.6, 1.1 },
			Size = { 0.55, 0.1 },
			Speed = { 2, 4 },
			Spread = 50,
			Rise = 5,
			Drag = 0.6,
			Spin = 120,
			Transparency = 0,
			FadeIn = 0.12,
			Surface = false,
		},
	},
	-- Volutes de nébuleuse rose et violette, étoiles blanches
	NebulaTotem = {
		{
			Texture = "Wisp",
			Color = { "#FF7AD9", "#5A3FC8" },
			LightEmission = 0.15,
			Rate = 26,
			Lifetime = { 1.2, 1.8 },
			Size = { 1.6, 2.6 },
			Speed = { 0.6, 1.2 },
			Spread = 70,
			Rise = 0.7,
			Drag = 1,
			Spin = 40,
			Transparency = 0.15,
			FadeIn = 0.12,
			Surface = false,
		},
		{
			Texture = "Sparkle",
			Color = { "#FFFFFF" },
			LightEmission = 1,
			Rate = 14,
			Lifetime = { 0.8, 1.4 },
			Size = { 0.5, 0.1 },
			Speed = { 0.6, 1.5 },
			Spread = 80,
			Rise = 1.5,
			Drag = 0.5,
			Spin = 90,
			Transparency = 0,
			FadeIn = 0.12,
			Surface = false,
		},
	},
	-- Brume bleu nuit, pluie d'étoiles pâles
	StarWarden = {
		{
			Texture = "Wisp",
			Color = { "#9AB0FF", "#2C3A7A" },
			LightEmission = 0.15,
			Rate = 22,
			Lifetime = { 1.2, 1.8 },
			Size = { 1.4, 2.4 },
			Speed = { 0.6, 1.2 },
			Spread = 70,
			Rise = 0.6,
			Drag = 1,
			Spin = 30,
			Transparency = 0.2,
			FadeIn = 0.12,
			Surface = false,
		},
		{
			Texture = "Sparkle",
			Color = { "#FFF2A8" },
			LightEmission = 1,
			Rate = 22,
			Lifetime = { 0.9, 1.5 },
			Size = { 0.55, 0.12 },
			Speed = { 0.5, 1.4 },
			Spread = 80,
			Rise = 1,
			Drag = 0.5,
			Spin = 90,
			Transparency = 0,
			FadeIn = 0.12,
			Surface = false,
		},
	},
	-- Poussière bleue de planète, éclats dorés
	PlanetColossus = {
		{
			Texture = "Wisp",
			Color = { "#A8C8FF", "#3A4A7A" },
			LightEmission = 0.1,
			Rate = 22,
			Lifetime = { 1.2, 1.8 },
			Size = { 1.6, 2.6 },
			Speed = { 0.6, 1.2 },
			Spread = 70,
			Rise = 0.8,
			Drag = 1,
			Spin = 30,
			Transparency = 0.2,
			FadeIn = 0.12,
			Surface = false,
		},
		{
			Texture = "Sparkle",
			Color = { "#FFC46A" },
			LightEmission = 1,
			Rate = 14,
			Lifetime = { 0.8, 1.3 },
			Size = { 0.5, 0.12 },
			Speed = { 1, 2 },
			Spread = 70,
			Rise = 2.5,
			Drag = 0.5,
			Spin = 90,
			Transparency = 0,
			FadeIn = 0.12,
			Surface = false,
		},
	},
	-- Fumée noire de vide, étincelles orange du disque
	BlackHoleIdol = {
		{
			Texture = "Wisp",
			Color = { "#3A2A50", "#0A080E" },
			LightEmission = 0,
			Rate = 24,
			Lifetime = { 1.1, 1.7 },
			Size = { 1.6, 2.6 },
			Speed = { 0.6, 1.2 },
			Spread = 70,
			Rise = 0.8,
			Drag = 1,
			Spin = 40,
			Transparency = 0.1,
			FadeIn = 0.12,
			Surface = false,
		},
		{
			Texture = "Sparkle",
			Color = { "#FF9A3C" },
			LightEmission = 1,
			Rate = 18,
			Lifetime = { 0.7, 1.2 },
			Size = { 0.55, 0.1 },
			Speed = { 1.5, 3 },
			Spread = 70,
			Rise = 3,
			Drag = 0.5,
			Spin = 120,
			Transparency = 0,
			FadeIn = 0.12,
			Surface = false,
		},
	},
	-- Volutes roses et violettes, étincelles blanches, roses et cyan : le plus fourni des mannequins
	InfinityTitan = {
		{
			Texture = "Wisp",
			Color = { "#FF7AD9", "#7A5AFF" },
			LightEmission = 0.15,
			Rate = 28,
			Lifetime = { 1.2, 1.8 },
			Size = { 1.6, 2.8 },
			Speed = { 0.6, 1.3 },
			Spread = 70,
			Rise = 0.8,
			Drag = 1,
			Spin = 40,
			Transparency = 0.15,
			FadeIn = 0.12,
			Surface = false,
		},
		{
			Texture = "Sparkle",
			Color = { "#FFFFFF" },
			LightEmission = 1,
			Rate = 16,
			Lifetime = { 0.8, 1.4 },
			Size = { 0.6, 0.12 },
			Speed = { 0.8, 1.8 },
			Spread = 80,
			Rise = 2,
			Drag = 0.5,
			Spin = 90,
			Transparency = 0,
			FadeIn = 0.12,
			Surface = false,
		},
		{
			Texture = "Sparkle",
			Color = { "#FF5AC8" },
			LightEmission = 1,
			Rate = 12,
			Lifetime = { 0.8, 1.4 },
			Size = { 0.5, 0.12 },
			Speed = { 0.8, 1.8 },
			Spread = 80,
			Rise = 2,
			Drag = 0.5,
			Spin = 90,
			Transparency = 0,
			FadeIn = 0.12,
			Surface = false,
		},
		{
			Texture = "Sparkle",
			Color = { "#7AF0FF" },
			LightEmission = 1,
			Rate = 12,
			Lifetime = { 0.8, 1.4 },
			Size = { 0.5, 0.12 },
			Speed = { 0.8, 1.8 },
			Spread = 80,
			Rise = 2,
			Drag = 0.5,
			Spin = 90,
			Transparency = 0,
			FadeIn = 0.12,
			Surface = false,
		},
	},
} :: { [string]: { AuraEmitter } }

-- Pièces animées des mannequins du niveau 21 et plus (doc 05 §7) : un mesh à part du modèle fini
-- (Part = son nom) tourne à Speed degrés/s. Axis « Up » (défaut) : autour de l'axe vertical du
-- mannequin (positif : sens des angles croissants vu de dessus dans Blender) ; « Front » : autour de
-- l'axe avant, par le centre de la pièce (une roue face à nous). Monté par le serveur, tourné par le client.
export type Spinner = { Part: string, Speed: number, Axis: string? }

Dummies.Spinners = {
	MeteorGolem = { { Part = "MeteorGolem_Orbit", Speed = 55 } }, -- quatre boules de feu en orbite
	NebulaTotem = { { Part = "NebulaTotem_Orbit", Speed = 40 } }, -- six cristaux en orbite
	StarWarden = { { Part = "StarWarden_Halo", Speed = 30, Axis = "Front" } }, -- étoile derrière la tête
	PlanetColossus = { { Part = "PlanetColossus_Ring", Speed = 25 } }, -- anneau incliné et ses deux lunes
	BlackHoleIdol = { { Part = "BlackHoleIdol_Disc", Speed = 90 } }, -- disque d'accrétion
	-- Signe infini dans le dos, trois anneaux de cristaux (rouge, jaune, bleu), celui du milieu à rebours
	InfinityTitan = {
		{ Part = "InfinityTitan_Halo", Speed = 35, Axis = "Front" },
		{ Part = "InfinityTitan_Orbita", Speed = 60 },
		{ Part = "InfinityTitan_Orbitb", Speed = -45 },
		{ Part = "InfinityTitan_Orbitc", Speed = 75 },
	},
} :: { [string]: { Spinner } }

-- Série : gains de plus en plus grands tant que l'entraînement continue
Dummies.Streak = {
	Start = 1,
	Step = 0.1, -- ajouté au multiplicateur…
	StepSeconds = 10, -- …toutes les 10 s d'entraînement continu
	Max = 3,
	GoldFrom = 2, -- les « +X » deviennent dorés à partir de cette série
}

-- Bulle x2 à cliquer
Dummies.Bubble = {
	Mult = 2,
	-- Une fois cliquée : les 2 à 3 prochains coups comptent double (tirés par le serveur), pas une durée
	Strikes = { Min = 2, Max = 3 },
	FirstDelay = 7, -- première bulle 7 s après le début de la séance…
	Interval = 7, -- …puis une toutes les 7 s (d'une apparition à la suivante)
	Lifetime = 3, -- temps pour la cliquer
	Grace = 0.3, -- tolérance réseau sur l'expiration (s)
	-- Zone de l'écran où la bulle peut apparaître (0 à 1)
	Area = { MinX = 0.2, MaxX = 0.8, MinY = 0.28, MaxY = 0.62 },
}

-- Spectacle côté client (aucun effet sur les gains)
Dummies.Show = {
	ImpactDelay = 0.14, -- du début du geste à l'impact (s)
	-- Physique du coup : le corps pivote aux pieds et recule, deux ressorts amortis. Chaque coup
	-- ajoute une impulsion (les coups rapprochés s'additionnent), dans le sens où il est poussé : loin
	-- du joueur, et dans le sens de la coupe pour la part Sweep
	Impact = {
		Tilt = { Frequency = 12, Damping = 0.3, Kick = 3.4, MaxDegrees = 28 }, -- rad/s, -, rad/s par coup
		Recoil = { Frequency = 16, Damping = 0.5, Kick = 9, Max = 0.6 }, -- recul du corps (studs/s par coup, studs)
		Sweep = 0.55, -- part de la poussée dans le sens de la coupe (le reste : vers l'arrière)
		BoostScale = 1.25, -- coups du x2 un peu plus forts
		-- Coups des autres joueurs (pas de sens connu) : à tour de rôle, en arrière (x) et sur le côté (z)
		Directions = { { 0.7, -0.7 }, { 0.2, 1 }, { 1, 0 } },
		-- Flash blanc sur tout le mannequin, très court : on voit le coup « porter »
		Flash = { Color = "#FFFFFF", Transparency = 0.25, Seconds = 0.09 },
	},
	BoostTextScale = 1.4, -- « +X » plus gros pendant le x2
	MaxTrailScale = 1.8, -- traînée de la lame plus longue à la série max
}

Dummies.ByLevel = {} :: { [number]: Dummy }
Dummies.ById = {} :: { [string]: Dummy }
for _, dummy in Dummies.List do
	Dummies.ByLevel[dummy.Level] = dummy
	Dummies.ById[dummy.Id] = dummy
end

return Dummies
