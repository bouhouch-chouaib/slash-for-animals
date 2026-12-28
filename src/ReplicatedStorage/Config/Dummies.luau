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
	Height: number?, -- hauteur en studs ; absente : Dummies.Height
}

local Dummies = {}

-- Rééquilibrage du 17 déc. (demande de Chouaib : 20 min de jeu menaient au Royaume d'ombre) : deux mannequins par biome.
-- Les niveaux 2n-1 et 2n mènent du biome n au suivant, en 2 à 4 min pour les trois premiers et 3 h pour le dernier. Les prix
-- suivent le revenu des biomes, donc l'argent ne dispense jamais de s'entraîner, ni l'inverse. Tout se règle avec
-- tools/balance/simulate.luau (doc 05 §12). Niveaux 2 à 8 moins chers et un peu plus forts depuis le 23 déc. (début plus
-- rapide), et encore 2 à 8 le 27 déc. (les trois premiers biomes s'enchaînent ; 13 et 14 plus forts, pour que
-- le Récif ne fasse pas un mur).
Dummies.List = {
	{ Id = "StrawBale", Level = 1, Price = 1, Gain = 1, Debris = "Straw" },
	{ Id = "WoodenDummy", Level = 2, Price = 100, Gain = 2, Debris = "Wood" },
	{ Id = "BambooPost", Level = 3, Price = 2_000, Gain = 5, Debris = "Bamboo" },
	{ Id = "StoneGolem", Level = 4, Price = 12_000, Gain = 9, Debris = "Stone" },
	{ Id = "DojoArmor", Level = 5, Price = 90_000, Gain = 14, Debris = "Metal" },
	{ Id = "CrystalTotem", Level = 6, Price = 700_000, Gain = 20, Debris = "Crystal" },
	{ Id = "BronzeAutomaton", Level = 7, Price = 22e6, Gain = 26, Debris = "Bronze" },
	{ Id = "MagmaGolem", Level = 8, Price = 200e6, Gain = 37, Debris = "Magma" },
	-- Ruines : parties lumineuses (Neon) à partir d'ici
	{ Id = "AncientColossus", Level = 9, Price = 3e9, Gain = 50, Debris = "Stone" },
	{ Id = "JadeGuardian", Level = 10, Price = 20e9, Gain = 100, Debris = "Crystal" },
	{ Id = "LivingSarcophagus", Level = 11, Price = 120e9, Gain = 150, Debris = "Straw" },
	{ Id = "SunIdol", Level = 12, Price = 800e9, Gain = 300, Debris = "Bronze" },
	-- Pics célestes
	{ Id = "CloudSentinel", Level = 13, Price = 5e12, Gain = 450, Debris = "Stone" },
	{ Id = "StormGriffin", Level = 14, Price = 35e12, Gain = 900, Debris = "Stone" },
	{ Id = "ThunderGolem", Level = 15, Price = 250e12, Gain = 1_200, Debris = "Crystal" },
	{ Id = "SkyTitan", Level = 16, Price = 1.5e15, Gain = 2_500, Debris = "Metal" },
	-- Ombres : aura de particules à partir d'ici
	{ Id = "ShadowWraith", Level = 17, Price = 10e15, Gain = 4_000, Debris = "Crystal" },
	{ Id = "Gargoyle", Level = 18, Price = 60e15, Gain = 8_000, Debris = "Stone" },
	{ Id = "AbyssDemon", Level = 19, Price = 400e15, Gain = 20_000, Debris = "Magma" },
	{ Id = "VoidReaper", Level = 20, Price = 2.5e18, Gain = 35_000, Debris = "Metal" },
	-- Cosmos : pièces animées à partir d'ici
	{ Id = "MeteorGolem", Level = 21, Price = 15e18, Gain = 50_000, Debris = "Magma" },
	{ Id = "NebulaTotem", Level = 22, Price = 100e18, Gain = 100_000, Debris = "Crystal" },
	{ Id = "StarWarden", Level = 23, Price = 600e18, Gain = 200_000, Debris = "Metal" },
	{ Id = "PlanetColossus", Level = 24, Price = 4e21, Gain = 350_000, Debris = "Stone" },
	{ Id = "BlackHoleIdol", Level = 25, Price = 25e21, Gain = 800_000, Debris = "Crystal" },
	{ Id = "InfinityTitan", Level = 26, Price = 200e21, Gain = 1.5e6, Debris = "Crystal" },
	-- Repaire des pirates
	{ Id = "KrakenLord", Level = 27, Price = 1e24, Gain = 3.5e6, Debris = "Straw", Height = 7.5 },
	{ Id = "GhostHelmsman", Level = 28, Price = 7e24, Gain = 7e6, Debris = "Wood", Height = 8.2 },
	-- Royaume des bonbons
	{ Id = "CakeColossus", Level = 29, Price = 40e24, Gain = 12e6, Debris = "Straw", Height = 7.6 },
	{ Id = "SundaeQueen", Level = 30, Price = 250e24, Gain = 25e6, Debris = "Crystal", Height = 8.2 },
	-- Vallée des dinosaures
	{ Id = "FossilTyrant", Level = 31, Price = 1.5e27, Gain = 80e6, Debris = "Bamboo", Height = 7.8 },
	{ Id = "HornedTitan", Level = 32, Price = 10e27, Gain = 150e6, Debris = "Stone", Height = 8.5 },
	-- Ville néon
	{ Id = "NeonOni", Level = 33, Price = 60e27, Gain = 300e6, Debris = "Metal", Height = 8.2 },
	{ Id = "HoloHydra", Level = 34, Price = 400e27, Gain = 600e6, Debris = "Crystal", Height = 8.5 },
	-- Enfer
	{ Id = "EmberPhoenix", Level = 35, Price = 2e30, Gain = 1.5e9, Debris = "Magma", Height = 8.5 },
	{ Id = "InfernalKing", Level = 36, Price = 15e30, Gain = 3e9, Debris = "Metal", Height = 9 },
	-- Paradis
	{ Id = "SolarLion", Level = 37, Price = 80e30, Gain = 6e9, Debris = "Stone", Height = 8.5 },
	{ Id = "WorldMaker", Level = 38, Price = 600e30, Gain = 12e9, Debris = "Crystal", Height = 9 },
} :: { Dummy }

-- Un coup automatique toutes les X secondes, compté par le serveur
Dummies.StrikeInterval = 0.45
Dummies.StrikesPerSet = 3 -- coups de la variante entraînement d'un set d'attaque, joués en boucle

-- Distance d'affichage du prompt « ACHETER » du panneau d'amélioration
Dummies.SignPromptDistance = 8
-- Le prix du panneau se clique aussi (souris, doigt), de plus loin que la touche E (studs, depuis le panneau)
Dummies.SignClickDistance = 40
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
-- l'entraînement commence, il glisse sur son rail jusqu'à sa place de combat : juste de quoi laisser le
-- joueur tourner autour de lui. Les animations sont faites pour cette distance (tools/anim/common.py,
-- DUMMY_Y) : la changer demande de les refaire.
Dummies.RestDistance = 3 -- du centre du cercle au mannequin, au repos
Dummies.StandDistance = 7 -- du centre du cercle au mannequin, pendant l'entraînement
-- Du début de la séance au premier coup compté par le serveur (s). Indépendant du rail : le raccourcir ne
-- change aucun gain
Dummies.FirstStrikeSeconds = 1.36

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

-- Socle sous le mannequin : il change avec le mannequin (couleurs dans Plinths, par Id). Les cubes arrachés par les
-- coups ont ces couleurs : jamais de rouge (Tests/ThrowTest), Roblox le compte comme du sang (doc 03 §4)
Dummies.Plinth = { Size = 3.6, Height = 0.6, TopHeight = 0.25, Inset = 0.3, Stud = 0.7 }
Dummies.Plinths = {
	StrawBale = { Side = "#B39A62", Top = "#CDB57E", Trim = "#76461C" }, -- caisse de bois clair
	WoodenDummy = { Side = "#8A5A3C", Top = "#B39A62", Trim = "#4E2E14" }, -- planches sombres
	BambooPost = { Side = "#5E9E3A", Top = "#9BCB5A", Trim = "#3F6B26" }, -- lattes de bambou
	StoneGolem = { Side = "#7C7F8C", Top = "#A7A9B4", Trim = "#55586A" }, -- pierre taillée
	DojoArmor = { Side = "#22305E", Top = "#3A4E8C", Trim = "#F2C14E" }, -- laque bleu nuit et or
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
	Gargoyle = { Side = "#4E4E58", Top = "#6A6A76", Trim = "#FF9A2E" }, -- pierre sombre, braises
	AbyssDemon = { Side = "#3A1A2E", Top = "#56243F", Trim = "#C44BFF" }, -- abîme, flammes violettes
	VoidReaper = { Side = "#14121E", Top = "#24203A", Trim = "#5AF0FF" }, -- vide
	MeteorGolem = { Side = "#3A2A28", Top = "#54362E", Trim = "#FF8A2B" }, -- roche en fusion
	NebulaTotem = { Side = "#2A2060", Top = "#45358F", Trim = "#FF7AD9" }, -- nébuleuse
	StarWarden = { Side = "#1A2450", Top = "#2C3A7A", Trim = "#FFF2A8" }, -- nuit étoilée
	PlanetColossus = { Side = "#3A4A7A", Top = "#5468A8", Trim = "#FFC46A" }, -- planète et anneaux
	BlackHoleIdol = { Side = "#0E0C14", Top = "#1C1826", Trim = "#FF9A3C" }, -- disque d'accrétion
	InfinityTitan = { Side = "#F4F0FF", Top = "#FFFFFF", Trim = "#FF5AC8" }, -- prisme arc-en-ciel
	KrakenLord = { Side = "#1F4E5E", Top = "#2E7C88", Trim = "#F7BC3E" }, -- fond marin et or englouti
	GhostHelmsman = { Side = "#4E3020", Top = "#7A4B2C", Trim = "#2BFFB0" }, -- pont d'épave, lueur spectrale
	CakeColossus = { Side = "#6B3A24", Top = "#FFB3D9", Trim = "#FFF3DC" }, -- chocolat et glaçage
	SundaeQueen = { Side = "#C98A4A", Top = "#FFF3DC", Trim = "#FF4FA8" }, -- gaufrette et chantilly
	FossilTyrant = { Side = "#5E4634", Top = "#85674A", Trim = "#FF9A1F" }, -- terre de fouille et ambre
	HornedTitan = { Side = "#2E5E36", Top = "#4E8A48", Trim = "#2FE8D0" }, -- jungle et runes
	NeonOni = { Side = "#1A1430", Top = "#33285E", Trim = "#FF2FB4" }, -- asphalte et néon rose
	HoloHydra = { Side = "#232A52", Top = "#3E4A86", Trim = "#1FE0FF" }, -- acier bleuté et hologramme
	EmberPhoenix = { Side = "#352C3E", Top = "#51465A", Trim = "#FF6A0A" }, -- fer noir et braises
	InfernalKing = { Side = "#2E2438", Top = "#4E3E58", Trim = "#FFBC33" }, -- roche brûlée et or
	SolarLion = { Side = "#D6CEEE", Top = "#FFFFFF", Trim = "#FFC22E" }, -- marbre et or
	WorldMaker = { Side = "#1C2464", Top = "#2E3A92", Trim = "#FFD84A" }, -- nuit étoilée
}
-- Hauteur des mannequins 1 à 26, un peu plus grands que le personnage (doc 05 §7). Les 27 à 38 ont la
-- leur (champ Height, 7,5 à 9) : leurs ornements dépassent beaucoup du corps
Dummies.Height = 6
-- Ceux qui ont leur propre hauteur ont des bras, ailes ou tentacules plus larges que le socle : seul un
-- pilier invisible de ce côté (studs), au milieu, arrête les joueurs
Dummies.CoreSize = 2.6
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

-- Réglages communs des auras des mannequins 27 à 38 : volutes, étincelles
local function wisps(from: string, to: string, emission: number, rate: number, rise: number?): AuraEmitter
	return {
		Texture = "Wisp",
		Color = { from, to },
		LightEmission = emission,
		Rate = rate,
		Lifetime = { 1.2, 1.9 },
		Size = { 1.8, 3 },
		Speed = { 0.7, 1.5 },
		Spread = 70,
		Rise = rise or 0.8,
		Drag = 1,
		Spin = 40,
		Transparency = 0.15,
		FadeIn = 0.12,
		Surface = false,
	}
end

local function sparks(color: string, rate: number, rise: number?): AuraEmitter
	return {
		Texture = "Sparkle",
		Color = { color },
		LightEmission = 1,
		Rate = rate,
		Lifetime = { 0.9, 1.6 },
		Size = { 0.7, 0.12 },
		Speed = { 0.9, 2.2 },
		Spread = 75,
		Rise = rise or 2,
		Drag = 0.5,
		Spin = 100,
		Transparency = 0,
		FadeIn = 0.12,
		Surface = false,
	}
end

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
	-- Poussière de pierre qui monte lentement, braises dorées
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
			Color = { "#FFC23D" },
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
	-- Embruns turquoise, éclats d'or
	KrakenLord = { wisps("#7FE8F0", "#17606E", 0.1, 22), sparks("#FFD45A", 14) },
	-- Brume verte de navire fantôme
	GhostHelmsman = { wisps("#5AFFC0", "#123E3A", 0.15, 30), sparks("#B0FFE0", 14) },
	-- Nuage de sucre, vermicelles roses et menthe
	CakeColossus = { wisps("#FFD9EC", "#FF8AC8", 0.05, 18), sparks("#FF7AC0", 14), sparks("#8AF0D0", 12) },
	SundaeQueen = { wisps("#FFF3F8", "#FFA8D4", 0.05, 18), sparks("#FFFFFF", 16), sparks("#FF5AB0", 14) },
	-- Poussière de fouille, éclats d'ambre
	FossilTyrant = { wisps("#E8D2A8", "#8A6A48", 0, 24, 0.5), sparks("#FFA62B", 20) },
	-- Cendres du volcan, braises et runes
	HornedTitan = { wisps("#8A7A70", "#3A322E", 0, 18, 1.2), sparks("#FF8A2B", 18, 4), sparks("#4DFFE0", 10) },
	-- Néons qui crépitent
	NeonOni = { wisps("#FF5AC8", "#2A1460", 0.15, 20), sparks("#FF5AD0", 16, 3), sparks("#5AF0FF", 16, 3) },
	HoloHydra = { wisps("#4AD8FF", "#1C2460", 0.15, 20), sparks("#7AF4FF", 20), sparks("#B4FF5A", 10) },
	-- Feu : volutes orange qui montent vite, gerbes de braises
	EmberPhoenix = { wisps("#FFB02E", "#8A5A2A", 0.15, 30, 3), sparks("#FFD24A", 26, 5), sparks("#FF9A2E", 18, 5) },
	InfernalKing = { wisps("#FF9A2E", "#3A2A4A", 0.1, 32, 3), sparks("#FFB02B", 26, 5), sparks("#FFE14D", 16, 4) },
	-- Lumière dorée, plumes de nuage
	SolarLion = { wisps("#FFF2C8", "#FFC85A", 0.2, 20), sparks("#FFE27A", 26), sparks("#FFFFFF", 16) },
	-- Le dernier : nuit étoilée, or et ciel
	WorldMaker = {
		wisps("#7A8CFF", "#1C2464", 0.15, 26),
		sparks("#FFE27A", 22),
		sparks("#7AE8FF", 18),
		sparks("#FFFFFF", 14),
	},
} :: { [string]: { AuraEmitter } }

-- Pièces animées des mannequins du niveau 21 et plus (doc 05 §7) : un mesh à part du modèle fini
-- (Part = son nom) tourne à Speed degrés/s. Axis « Up » (défaut) : autour de l'axe vertical du
-- mannequin (positif : sens des angles croissants vu de dessus dans Blender) ; « Front » : autour de
-- l'axe avant, par le centre de la pièce (une roue face à nous). Monté par le serveur, tourné par le client.
-- Les meshes nommés « <Part>_… » (les lueurs du même groupe) sont soudés à Part et tournent avec elle.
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
	-- Pièces d'or, vague à rebours
	KrakenLord = {
		{ Part = "KrakenLord_Spa", Speed = 35 },
		{ Part = "KrakenLord_Spb", Speed = -50 },
	},
	-- Barre du navire
	GhostHelmsman = {
		{ Part = "GhostHelmsman_Spa", Speed = 40, Axis = "Front" },
	},
	-- Macarons
	CakeColossus = {
		{ Part = "CakeColossus_Spa", Speed = 45 },
	},
	-- Sucette géante
	SundaeQueen = {
		{ Part = "SundaeQueen_Spa", Speed = 60, Axis = "Front" },
	},
	-- Éclats d'ambre, pierres à rebours
	FossilTyrant = {
		{ Part = "FossilTyrant_Spa", Speed = 45 },
		{ Part = "FossilTyrant_Spb", Speed = -25 },
	},
	-- Tablettes gravées
	HornedTitan = {
		{ Part = "HornedTitan_Spa", Speed = 40 },
	},
	-- Roue de tambours
	NeonOni = {
		{ Part = "NeonOni_Spa", Speed = 45, Axis = "Front" },
	},
	-- Anneaux holographiques
	HoloHydra = {
		{ Part = "HoloHydra_Spa", Speed = 60 },
		{ Part = "HoloHydra_Spb", Speed = -45 },
	},
	-- Cercle de flammes, braises à rebours
	EmberPhoenix = {
		{ Part = "EmberPhoenix_Spa", Speed = 80 },
		{ Part = "EmberPhoenix_Spb", Speed = -40 },
	},
	-- Roue d'épées, chaînes
	InfernalKing = {
		{ Part = "InfernalKing_Spa", Speed = 35, Axis = "Front" },
		{ Part = "InfernalKing_Spb", Speed = -45 },
	},
	-- Soleil, étoiles
	SolarLion = {
		{ Part = "SolarLion_Spa", Speed = 25, Axis = "Front" },
		{ Part = "SolarLion_Spb", Speed = 45 },
	},
	-- Les 20 biomes sur deux anneaux d'îles, astrolabe
	WorldMaker = {
		{ Part = "WorldMaker_Spa", Speed = 22 },
		{ Part = "WorldMaker_Spb", Speed = -18 },
		{ Part = "WorldMaker_Spc", Speed = 15, Axis = "Front" },
	},
} :: { [string]: { Spinner } }

-- Série : gains de plus en plus grands tant que l'entraînement continue
Dummies.Streak = {
	Start = 1,
	Step = 0.05, -- ajouté au multiplicateur…
	StepSeconds = 60, -- …toutes les minutes d'entraînement continu : x2 au bout de 20 min (demande du 17 déc.)
	Max = 2,
	GoldFrom = 1.1, -- les « +X » deviennent dorés à partir de cette série
}

-- Bulle à cliquer : x2, et une x3 de temps en temps
Dummies.Bubble = {
	Mult = 2,
	-- Une fois cliquée : les 2 à 3 prochains coups comptent double (tirés par le serveur), pas une durée
	Strikes = { Min = 2, Max = 3 },
	FirstDelay = 7, -- première bulle 7 s après le début de la séance…
	Interval = 7, -- …puis une toutes les 7 s (d'une apparition à la suivante)
	Lifetime = 3, -- temps pour la cliquer
	-- La x3 remplace la bulle qui suit trois x2 (une sur quatre), et part deux fois plus vite
	Triple = { After = 3, Mult = 3, Lifetime = 1.5 },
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
		BoostScale = 1.25, -- coups du x2 et du x3 un peu plus forts
		LightScale = 0.6, -- coups en rafale : ils s'additionnent…
		HeavyScale = 1.7, -- …la finition l'envoie valser
		-- Coups des autres joueurs (pas de sens connu) : à tour de rôle, en arrière (x) et sur le côté (z)
		Directions = { { 0.7, -0.7 }, { 0.2, 1 }, { 1, 0 } },
		-- Flash blanc sur tout le mannequin, très court : on voit le coup « porter »
		Flash = { Color = "#FFFFFF", Transparency = 0.4, Seconds = 0.09 }, -- seulement sur les finitions : en rafale il clignoterait
	},
	BoostTextScale = { [2] = 1.4, [3] = 1.7 } :: { [number]: number }, -- « +X » plus gros pendant le x2, le x3
}

-- Hauteur d'un mannequin en studs
function Dummies.heightOf(dummy: Dummy): number
	return dummy.Height or Dummies.Height
end

Dummies.ByLevel = {} :: { [number]: Dummy }
Dummies.ById = {} :: { [string]: Dummy }
for _, dummy in Dummies.List do
	Dummies.ByLevel[dummy.Level] = dummy
	Dummies.ById[dummy.Id] = dummy
end

return Dummies
