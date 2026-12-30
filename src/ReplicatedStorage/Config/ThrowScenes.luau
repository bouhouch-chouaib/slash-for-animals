--!strict
-- Une scène de lancer par lame : ses plans, son vol, ce qui arrive à l'animal (joués par Config/Throws et
-- CinematicController/ThrowScene). Plus la lame est rare, plus la scène est longue et chargée : commune, un trait
-- ou deux, de jour ; rare, son propre ciel ; épique et plus, elle couvre le couloir ; cosmique, elle monte
-- chercher sa force dans le ciel. Module pur : lu aussi par les tests.

export type Vec3 = { number } -- { vers la droite, en haut, vers l'animal }, vu depuis le joueur
export type Shot = {
	Id: string,
	Seconds: number,
	LongSeconds: number?, -- durée pour une grosse prise
	Awake: boolean?,
	On: string, -- ce que le plan suit : Body, Face, Hand, Blade, Prey, Sky (la lame, en haut, sans tourner avec elle)
	Free: boolean?, -- la caméra peut sortir du couloir : loin au-dessus des falaises
	Eye: { Vec3 }, -- du début à la fin du plan, depuis ce point
	Look: { Vec3 },
	Fov: { number },
	Room: number?, -- part du recul en plus pour un gros animal (0 : aucun)
	Roll: { number }?, -- degrés
	Orbit: { number }?, -- la caméra tourne autour (degrés)
	Ease: string?, -- "Out" : arrive vite puis se pose ; "In" : s'emballe ; sinon régulier
}
-- Trajet de la lame. Plant : droit dans l'animal, elle se plante derrière lui ; Cross : elle le traverse, fait
-- demi-tour et le retraverse ; Boomerang : à plat, elle tourne autour de lui ; Bounce : elle rebondit dessus ;
-- Drop : elle monte hors de vue et lui tombe dessus ; Dash : elle le traverse en zigzag, encore et encore ;
-- Soar : elle le traverse, monte au ciel, et en retombe à la fin de la technique ; Judge : elle le traverse, monte au
-- ciel, y devient géante, pointe en bas, et s'abat (plans Omen, Mark, Judge, Smite, Quake)
export type Flight = {
	Kind: string,
	Scale: number, -- exagération de manga : elle est plus grande en vol qu'en main
	Power: number, -- elle accélère jusqu'à l'animal
	Turns: number, -- tours par seconde (sur elle-même ; Boomerang : à plat)
	Tumble: number?, -- tours par seconde, manche par-dessus tête (haches) ; droite à l'impact
	Passes: number?, -- Dash : passages
}
-- Fin de scène : ce qui arrive à l'animal entre l'impact et l'œuf. Tout se combine ; sans Fire, il part en fumée
export type Finish = {
	Fire: boolean?, -- cercle de feu et éruption (RingOfFire)
	Cuts: { Count: number, Length: number, Last: { number } }?, -- traits : tant pendant la technique, puis ces angles
	Flakes: { Count: number, Colors: { string }, Height: number, Shape: string?, Size: number? }?, -- feuilles ou pétales en tourbillon
	Shock: boolean?, -- le sol éclate sous lui
	Elements: { Element }?, -- la matière de la lame (ThrowScene/Elements)
	Voice: { [string]: any }?, -- sa matière à l'oreille (Config/SoundCues)
	Lift: number, -- il est soulevé (part de sa hauteur)…
	Shiver: number, -- …et tremble (studs)
	Toss: boolean?, -- il est projeté et retombe sonné (Config/Strikes.Toss)
}
-- Un élément de la technique. Kind :
--   Film    un dessin d'aura déjà publié (Config/BladeAuras), en très grand
--   Spikes  pics de glace, de roche ou de cristal qui sortent du sol
--   Bolts   éclairs qui tombent du ciel
--   Swarm   copies de la lame : "Volley" l'encerclent et partent une à une, "Star" partent toutes ensemble,
--           "Rain" tombent du ciel
--   Winds   rubans qui tournent autour de lui ; Tail : autour de la lame, pendant son vol
--   Rays    faisceaux qui convergent sur lui
--   Orb     sphère noire qui l'avale
--   Pillar  colonne de lumière, à l'explosion
--   Sparks  gerbes d'étincelles
--   Tint    l'animal prend la couleur de la technique
--   Eruption flammes qui jaillissent autour, puis sous lui
--   Seraph, Gate, Aegis, Choir, Plumes, Sigil : Ailes du Paradis, réglés dans Config/Heaven
-- `From`, `To` : parts de la technique (0 à 1) ; longueurs en studs, × l'échelle de l'animal
export type Element = { Kind: string, [string]: any }
export type Scene = {
	Shots: { Shot },
	Signature: string,
	Colors: { string }, -- clair (traits de vitesse), couleur de la lame, sombre
	Flight: Flight,
	Finish: Finish,
	Poses: { Coil: string, Release: string, Wings: string? }, -- Config/ThrowPoses
	Recall: { At: number, Seconds: number }, -- rappel de la lame, après la réception
	Sky: string?, -- Throws.Skies ; sans : la scène se joue de jour
	AwakeSky: string?, -- celui de la lame éveillée
}

-- Plans de base : ceux du Croc de Braise. Dégainé du feu, tir tendu comme une flèche, rappel de la lame
local base: { Shot } = {
	-- Les yeux, dans une bande : la lame s'éveille
	{
		Id = "Eyes",
		Seconds = 0.75,
		Awake = true,
		On = "Face",
		Eye = { { 0.5, 0.05, 5.4 }, { 0.2, 0.05, 4.6 } },
		Look = { { 0, 0.05, 0 } },
		Fov = { 17, 13 },
	},
	-- La main : le feu court de la garde à la pointe, la caméra le suit
	{
		Id = "Hand",
		Seconds = 0.6,
		On = "Hand",
		Eye = { { 0.5, 0.5, 3.1 }, { -2.2, 0.35, 3.3 } },
		Look = { { -0.2, 0.1, 0 }, { -2.3, 0.2, 0 } },
		Fov = { 44, 40 },
		Roll = { -5, 4 },
		Ease = "Out",
	},
	-- L'élan : il se tord en arrière, vu d'en dessous
	{
		Id = "Coil",
		Seconds = 0.62,
		On = "Body",
		Eye = { { 2, -2.8, 6.6 }, { 1.5, -2.3, 5 } },
		Look = { { 0.5, 0.6, 0 } },
		Fov = { 62, 56 },
		Roll = { -6, -13 },
		Ease = "Out",
	},
	-- Le départ : image figée
	{
		Id = "Release",
		Seconds = 0.36,
		On = "Body",
		Eye = { { 8.8, 0.4, 3.4 }, { 8.5, 0.3, 4 } },
		Look = { { 0, 0, 2.4 } },
		Fov = { 54 },
		Roll = { -8 },
	},
	-- Le vol : la caméra est aspirée derrière la lame
	{
		Id = "Chase",
		Seconds = 0.62,
		LongSeconds = 0.78,
		On = "Blade",
		Eye = { { 3, 2.6, -4.6 }, { 2.3, 1.9, -2.6 } },
		Look = { { -0.3, -0.2, 12 } },
		Fov = { 60, 96 },
		Roll = { 4, -14 },
		Ease = "In",
	},
	-- L'impact : de profil, elle le traverse
	{
		Id = "Pierce",
		Seconds = 0.46,
		On = "Prey",
		Eye = { { 10.5, 0.4, 1.6 }, { 10, 0.2, 2.4 } },
		Look = { { 0, 0.1, 0.8 } },
		Fov = { 48, 44 },
		Roll = { 9, 6 },
	},
	-- Grandes lames : l'image se renverse vers le ciel, où la technique se prépare
	{
		Id = "Omen",
		Seconds = 0.8,
		On = "Prey",
		Eye = { { 3.4, -1.4, -14 }, { 2.4, -1.5, -12.5 } },
		Look = { { 0, 2, 0 }, { 0, 9, 2 } },
		Fov = { 66, 78 },
		Roll = { 5, -3 },
		Ease = "Out",
	},
	-- La technique : le cercle se dessine, tourne et se referme
	{
		Id = "Mark",
		Seconds = 1,
		LongSeconds = 1.6,
		On = "Prey",
		Eye = { { 2, 0.6, -16 }, { 2, 6.5, -15.5 } },
		Look = { { 0, 1.6, 0 }, { 0, 1.2, 0 } },
		Fov = { 62, 56 },
		Roll = { -6, 0 },
		Orbit = { -28, 46 },
		Ease = "Out",
	},
	-- Les trois derniers plans : caméra à hauteur d'homme ou plus, presque à plat, le joueur en entier d'un côté et
	-- l'animal de l'autre, pour que l'un ne cache pas l'autre (demande de Chouaib)
	-- Il se pose de dos et rappelle sa lame
	{
		Id = "Catch",
		Seconds = 1.05,
		On = "Body",
		Room = 0.3,
		Eye = { { -3.6, 1.2, -10.8 }, { -3.3, 1, -9.8 } },
		Look = { { -1.6, 0.1, 0 } },
		Fov = { 52, 48 },
		Ease = "Out",
	},
	-- Tout explose derrière lui
	{
		Id = "Blast",
		Seconds = 0.9,
		On = "Body",
		Room = 0.5,
		Eye = { { -3.3, 1.2, -9.6 }, { -3.8, 1.7, -11.8 } },
		Look = { { -1.6, 0.4, 0 }, { -1.8, 1.9, 0 } },
		Fov = { 58, 68 },
		Roll = { 0, -2 },
		Ease = "Out",
	},
	-- Vu de loin et d'un peu plus haut : la colonne dépasse les falaises
	{
		Id = "Far",
		Seconds = 1.05,
		Awake = true,
		On = "Prey",
		Eye = { { -4, 3.5, -30 }, { -5, 5.5, -36 } },
		Look = { { 0, 9, 0 }, { 0, 11, 0 } },
		Fov = { 66, 70 },
		Roll = { 2 },
	},
}

-- Les plans d'une lame : ceux de base qu'elle garde, avec ses changements
local function take(changes: { [string]: { [string]: any } }): { Shot }
	local list: { Shot } = {}
	for _, from in base do
		local change = changes[from.Id]
		if change then
			local shot: any = table.clone(from :: any)
			if change.Seconds then
				shot.LongSeconds = nil
			end
			for key, value in change do
				shot[key] = value
			end
			table.insert(list, shot)
		end
	end
	return list
end

-- Ce que se partagent les lames rares et plus : mêmes plans du départ, de plus en plus longs. `size` : 1 pour une
-- rare, jusqu'à 1.3 pour une divine ; `own` : les plans propres à la lame
local function grand(size: number, own: { [string]: { [string]: any } }): { Shot }
	local shared: { [string]: { [string]: any } } = {
		Eyes = { Seconds = 0.6 * size },
		Hand = { Seconds = 0.5 * size },
		Coil = { Seconds = 0.5 * size },
		Release = { Seconds = 0.36 },
		Chase = { Seconds = 0.48 * size, LongSeconds = 0.58 * size },
		Pierce = { Seconds = 0.44 },
		Mark = { Seconds = 0.95 * size, LongSeconds = 1.3 * size },
		Catch = { Seconds = 0.98 },
		Blast = { Seconds = 0.85 },
		Far = {},
	}
	for id, changes in own do
		local shot = shared[id] or {}
		for key, value in changes do
			shot[key] = value
		end
		shared[id] = shot
	end
	return take(shared)
end

-- Les plans d'une scène, avec ceux qui n'existent que pour elle, glissés chacun après celui qu'il suit
local function weave(shots: { Shot }, own: { { After: string, Shot: Shot } }): { Shot }
	for _, item in own do
		for index, shot in shots do
			if shot.Id == item.After then
				table.insert(shots, index + 1, item.Shot)
				break
			end
		end
	end
	return shots
end

-- Vue d'en bas : la lame tombe du ciel, droit sur l'animal (trajets Drop)
local function falling(seconds: number): { [string]: any }
	return {
		Seconds = seconds,
		LongSeconds = seconds * 1.2,
		On = "Prey",
		Eye = { { 4.4, -1.4, -11 }, { 3.6, -1.5, -9.5 } },
		Look = { { 0, 13, 0 }, { 0, 2.5, 0 } },
		Fov = { 76, 64 },
		Roll = { -8, 3 },
		Ease = "In",
	}
end

local Scenes = {}

Scenes.List = {
	-- Canif : sec et rapide, pointe en avant ; un seul grand trait, l'animal part en fumée
	PocketKnife = {
		Shots = take({
			Eyes = { Seconds = 0.55 },
			Coil = { Seconds = 0.4 },
			Release = { Seconds = 0.3 },
			Chase = { Seconds = 0.34, LongSeconds = 0.5 },
			Pierce = { Seconds = 0.46, LongSeconds = 0.6 },
			Catch = { Seconds = 0.74 },
			Blast = { Seconds = 0.6 },
		}),
		Signature = "WhiteSlash",
		Colors = { "#FFFFFF", "#6FB2FF", "#2E6FC4" },
		Flight = { Kind = "Plant", Scale = 2, Power = 1.2, Turns = 0 },
		Finish = { Cuts = { Count = 0, Length = 9, Last = { -24 } }, Lift = 0, Shiver = 0, Toss = true },
		Poses = { Coil = "KnifeCoil", Release = "Release" },
		Recall = { At = 0.2, Seconds = 0.26 },
		AwakeSky = "Ink",
	},
	-- Couteau de chasse : il traverse, fait demi-tour et retraverse ; deux traits en croix
	HunterKnife = {
		Shots = take({
			Eyes = { Seconds = 0.55 },
			Coil = { Seconds = 0.42 },
			Release = { Seconds = 0.3 },
			Chase = { Seconds = 0.36, LongSeconds = 0.5 },
			Pierce = { Seconds = 0.42 },
			Mark = {
				Seconds = 0.62,
				LongSeconds = 0.8,
				Eye = { { -6, 1.5, -13 }, { -4.5, 0.6, -11.5 } },
				Look = { { 0.6, 1, 0 }, { 0, 0.3, 0 } },
				Roll = { 8, 3 },
				Orbit = { 0, 14 },
			},
			Catch = { Seconds = 0.8 },
			Blast = { Seconds = 0.65 },
		}),
		Signature = "CrossSlash",
		Colors = { "#FFF0D0", "#F0B24A", "#2A8F8A" },
		Flight = { Kind = "Cross", Scale = 1.9, Power = 1.2, Turns = 0 },
		Finish = { Cuts = { Count = 0, Length = 9, Last = { -38, 38 } }, Lift = 0, Shiver = 0.06 },
		Poses = { Coil = "KnifeCoil", Release = "Release" },
		Recall = { At = 0.22, Seconds = 0.28 },
		AwakeSky = "Ink",
	},
	-- Machette : lancée à plat, elle tourne autour de l'animal et soulève une tempête de feuilles, puis revient
	BushMachete = {
		Shots = take({
			Eyes = { Seconds = 0.6 },
			Coil = { Seconds = 0.5 },
			Release = { Seconds = 0.32 },
			Chase = {
				Seconds = 0.52,
				LongSeconds = 0.66,
				Eye = { { 1.5, 3.4, -6.5 }, { 1, 2.4, -4.6 } },
				Look = { { -0.5, -0.4, 12 } },
			},
			Pierce = { Seconds = 0.38 },
			Mark = { Seconds = 0.85, LongSeconds = 1.4 },
			Catch = { Seconds = 0.92 },
			Blast = { Seconds = 0.75 },
		}),
		Signature = "LeafStorm",
		Colors = { "#E4FFD6", "#12A05C", "#0B5E38" },
		Flight = { Kind = "Boomerang", Scale = 1.5, Power = 1.3, Turns = 4.5 },
		Finish = {
			Flakes = { Count = 90, Colors = { "#2FB35E", "#7BD14A", "#12804A", "#C8DB4E" }, Height = 11 },
			Cuts = { Count = 3, Length = 8, Last = { 6 } },
			Lift = 0.4,
			Shiver = 0.12,
		},
		Poses = { Coil = "SideCoil", Release = "SideRelease" },
		Recall = { At = 0.3, Seconds = 0.32 },
		AwakeSky = "Ink",
	},
	-- Bokken : du bois, il ne coupe pas ; il cogne, rebondit très haut, et l'onde de choc soulève l'animal
	DojoBokken = {
		Shots = take({
			Eyes = { Seconds = 0.65 },
			Coil = { Seconds = 0.56 },
			Release = { Seconds = 0.36 },
			Chase = { Seconds = 0.5, LongSeconds = 0.62 },
			Pierce = { Seconds = 0.42 },
			Mark = {
				Seconds = 0.85,
				LongSeconds = 1.3,
				Eye = { { 4, -0.4, -15 }, { 3, 2.4, -17 } },
				Look = { { 0, 1.4, 0 }, { 0, 2.6, 0 } },
				Orbit = { -12, 16 },
			},
			Catch = { Seconds = 0.95 },
			Blast = { Seconds = 0.8 },
		}),
		Signature = "DojoShockwave",
		Colors = { "#FFF1F7", "#FFB6D5", "#A24BE8" },
		Flight = { Kind = "Bounce", Scale = 1.5, Power = 1.5, Turns = 0.6 },
		Finish = {
			Shock = true,
			Flakes = { Count = 60, Colors = { "#FFD0E4", "#FFE3EE", "#FFFFFF", "#E8C8FF" }, Height = 12 },
			Lift = 0.85,
			Shiver = 0,
		},
		Poses = { Coil = "OverheadCoil", Release = "Release" },
		Recall = { At = 0.3, Seconds = 0.32 },
		AwakeSky = "Dusk",
	},
	-- Wakizashi d'argent : un éclair d'acier. La lame est déjà passée quand les coupes apparaissent, une à une
	SilverWakizashi = {
		Shots = take({
			Eyes = { Seconds = 0.7 },
			Hand = { Seconds = 0.5 },
			Coil = { Seconds = 0.54 },
			Release = { Seconds = 0.36 },
			Chase = { Seconds = 0.34, LongSeconds = 0.46, Fov = { 66, 104 } },
			Pierce = { Seconds = 0.44 },
			Mark = {
				Seconds = 0.95,
				LongSeconds = 1.5,
				Eye = { { 2, 0.4, -13.5 }, { 1.4, 0.4, -11.5 } },
				Look = { { 0, 0.6, 0 }, { 0, 0.4, 0 } },
				Fov = { 56, 50 },
				Orbit = { -10, 8 },
				Ease = "Line",
			},
			Catch = { Seconds = 1 },
			Blast = { Seconds = 0.85 },
		}),
		Signature = "LightningDraw",
		Colors = { "#EAF6FF", "#4FA8FF", "#1F5FC0" },
		Flight = { Kind = "Plant", Scale = 1.6, Power = 1.1, Turns = 0 },
		Finish = { Cuts = { Count = 7, Length = 10, Last = { -32, 12, 58 } }, Lift = 0.1, Shiver = 0.1 },
		Poses = { Coil = "HipCoil", Release = "Release" },
		Recall = { At = 0.32, Seconds = 0.3 },
		Sky = "Steel",
	},
	-- Croc de Braise : flèche de feu, cercle de flammes, éruption
	EmberFang = {
		Shots = take({
			Eyes = {},
			Hand = {},
			Coil = {},
			Release = {},
			Chase = {},
			Pierce = {},
			Mark = {},
			Catch = {},
			Blast = {},
			Far = {},
		}),
		Signature = "RingOfFire",
		Colors = { "#FFF3B0", "#FFB02E", "#FF9A1C" },
		Flight = { Kind = "Plant", Scale = 1.5, Power = 1.5, Turns = 1.5 },
		Finish = { Fire = true, Lift = 0.34, Shiver = 0.12 },
		Poses = { Coil = "Coil", Release = "Release" },
		Recall = { At = 0.34, Seconds = 0.34 },
		Sky = "Ember",
	},

	-- COMMUN, PEU COMMUN : de jour, sauf éveillée
	-- Hachette : elle tourne manche par-dessus tête et fend l'animal de haut en bas, comme une bûche
	LumberHatchet = {
		Shots = take({
			Eyes = { Seconds = 0.55 },
			Coil = { Seconds = 0.46 },
			Release = { Seconds = 0.32 },
			Chase = { Seconds = 0.46, LongSeconds = 0.6 },
			Pierce = { Seconds = 0.44 },
			Mark = {
				Seconds = 0.62,
				LongSeconds = 0.9,
				Eye = { { 3, -1, -12 }, { 2.4, 0.4, -11 } },
				Look = { { 0, 1.4, 0 }, { 0, 0.6, 0 } },
				Orbit = { -10, 12 },
			},
			Catch = { Seconds = 0.84 },
			Blast = { Seconds = 0.68 },
		}),
		Signature = "TimberChop",
		Colors = { "#FFF0D0", "#FFB02E", "#8A6A3E" },
		Flight = { Kind = "Plant", Scale = 2, Power = 1.2, Turns = 0, Tumble = 3.2 },
		Finish = {
			Flakes = { Count = 54, Colors = { "#E8C08A", "#D0A060", "#F6DDB0", "#B08850" }, Height = 6 },
			Cuts = { Count = 1, Length = 10, Last = { -84 } },
			Elements = {
				{
					Kind = "Spikes",
					Count = 9,
					Radius = { 0.5, 0.95 },
					Height = { 1.4, 2.8 },
					Width = 0.6,
					Lean = 38,
					Colors = { "#D0A060", "#B08850", "#EBCB94" },
					From = 0.1,
				},
			},
			Voice = { Mark = "wood_mark", Blast = "wood_blast" },
			Lift = 0.2,
			Shiver = 0.06,
		},
		Poses = { Coil = "OverheadCoil", Release = "Release" },
		Recall = { At = 0.24, Seconds = 0.3 },
		AwakeSky = "Ink",
	},
	-- Kunaï : il disparaît dans son ombre ; huit autres sortent de l'encre, tout autour, et partent un à un
	ShadowKunai = {
		Shots = take({
			Eyes = { Seconds = 0.6 },
			Coil = { Seconds = 0.46 },
			Release = { Seconds = 0.32 },
			Chase = { Seconds = 0.38, LongSeconds = 0.5 },
			Pierce = { Seconds = 0.44 },
			Mark = {
				Seconds = 1,
				LongSeconds = 1.35,
				Eye = { { 2, 1, -15 }, { 1.5, 4, -14 } },
				Look = { { 0, 1.4, 0 }, { 0, 0.8, 0 } },
				Orbit = { -24, 30 },
			},
			Catch = { Seconds = 0.9 },
			Blast = { Seconds = 0.72 },
		}),
		Signature = "ShadowStep",
		Colors = { "#E3CCFF", "#8A3FFC", "#2B1163" },
		Flight = { Kind = "Plant", Scale = 2.1, Power = 1.15, Turns = 0 },
		Finish = {
			Cuts = { Count = 0, Length = 9, Last = { -52, 8, 64 } },
			Elements = {
				{ Kind = "Tint", Colors = { "#B9A6FF" }, Fill = 0.85 },
				{
					Kind = "Winds",
					Count = 5,
					Radius = { 1.05, 0.55 },
					Height = 5,
					Turns = 0.9,
					Width = 1.1,
					Seconds = 0.5,
					Colors = { "#3B1A86", "#8A3FFC", "#1B0B4A" },
				},
				{ Kind = "Swarm", Mode = "Volley", Count = 8, Scale = 2, From = 0.08, To = 0.95 },
			},
			Voice = { Mark = "shadow_mark", Blast = "shadow_blast" },
			Lift = 0,
			Shiver = 0.1,
		},
		Poses = { Coil = "KnifeCoil", Release = "Release" },
		Recall = { At = 0.26, Seconds = 0.28 },
		AwakeSky = "Ink",
	},
	-- Kukri : elle rase le sol autour de l'animal, la roche se lève derrière elle, le vent d'automne s'y engouffre
	RidgeKukri = {
		Shots = take({
			Eyes = { Seconds = 0.6 },
			Coil = { Seconds = 0.5 },
			Release = { Seconds = 0.32 },
			Chase = {
				Seconds = 0.5,
				LongSeconds = 0.62,
				Eye = { { 1.5, 3.4, -6.5 }, { 1, 2.4, -4.6 } },
				Look = { { -0.5, -0.4, 12 } },
			},
			Pierce = { Seconds = 0.4 },
			Mark = { Seconds = 0.95, LongSeconds = 1.4 },
			Catch = { Seconds = 0.92 },
			Blast = { Seconds = 0.75 },
		}),
		Signature = "RidgeRend",
		Colors = { "#FFF0C9", "#FFB52E", "#7E8C2A" },
		Flight = { Kind = "Boomerang", Scale = 1.7, Power = 1.3, Turns = 4.5 },
		Finish = {
			Flakes = { Count = 60, Colors = { "#FFC23D", "#F2D36B", "#A8B84A", "#E0A030" }, Height = 10 },
			Cuts = { Count = 2, Length = 8, Last = { -18 } },
			Elements = {
				{
					Kind = "Spikes",
					Count = 13,
					Radius = { 0.9, 1.15 },
					Height = { 4, 7 },
					Width = 1.7,
					Lean = -20,
					Colors = { "#A09A8E", "#B8B0A0", "#86807A" },
					From = 0.12,
					Sweep = 0.5,
				},
			},
			Voice = { Mark = "stone_mark", Blast = "stone_blast" },
			Lift = 0.35,
			Shiver = 0.1,
		},
		Poses = { Coil = "SideCoil", Release = "SideRelease" },
		Recall = { At = 0.3, Seconds = 0.32 },
		AwakeSky = "Autumn",
	},

	-- RARE : la matière de la lame, sous son propre ciel
	-- Hache du Nord : là où elle passe, tout gèle ; la glace prend l'animal, puis éclate
	NorthAxe = {
		Shots = grand(1, {
			Mark = {
				Eye = { { 3, -0.6, -15 }, { 2, 3, -14 } },
				Look = { { 0, 1.6, 0 }, { 0, 1.4, 0 } },
				Orbit = { -22, 26 },
			},
		}),
		Signature = "Avalanche",
		Colors = { "#FFFFFF", "#7CC4FF", "#2F6FB8" },
		Flight = { Kind = "Plant", Scale = 1.7, Power = 1.35, Turns = 0, Tumble = 2.6 },
		Finish = {
			Flakes = {
				Count = 50,
				Colors = { "#FFFFFF", "#E3F4FF", "#BFE3FF" },
				Height = 13,
				Shape = "Twinkle",
				Size = 0.8,
			},
			Elements = {
				{ Kind = "Tint", Colors = { "#A9DCFF" }, Fill = 0.3 },
				{ Kind = "Film", Blade = "NorthAxe", Width = 24, Up = 4, Near = -4, From = 0, To = 0.75 },
				{
					Kind = "Spikes",
					Count = 16,
					Radius = { 0.75, 1.15 },
					Height = { 5, 9 },
					Width = 1.6,
					Lean = 26,
					Ice = true,
					Colors = { "#BFE8FF", "#8CCBFF", "#E6F7FF" },
					From = 0.05,
					Sweep = 0.4,
				},
				{
					Kind = "Spikes",
					Count = 7,
					Radius = { 0.22, 0.34 },
					Height = { 6, 10 },
					Width = 1.5,
					Lean = -16,
					Ice = true,
					Colors = { "#D6F1FF", "#9AD4FF" },
					From = 0.55,
					Sweep = 0.2,
				},
			},
			Voice = { Mark = "ice_mark", Blast = "ice_blast" },
			Lift = 0,
			Shiver = 0.16,
		},
		Poses = { Coil = "OverheadCoil", Release = "Release" },
		Recall = { At = 0.32, Seconds = 0.32 },
		Sky = "Frost",
	},
	-- Lame des Marées : la mer se lève en anneau autour de lui, se referme et jaillit
	TideEdge = {
		Shots = grand(1, { Mark = { LongSeconds = 1.45 } }),
		Signature = "GreatWave",
		Colors = { "#E6F6FF", "#2E9BFF", "#0F4FB0" },
		Flight = { Kind = "Plant", Scale = 1.6, Power = 1.35, Turns = 0.8 },
		Finish = {
			Flakes = {
				Count = 40,
				Colors = { "#FFFFFF", "#CFEBFF", "#7CC8FF" },
				Height = 9,
				Shape = "Twinkle",
				Size = 0.8,
			},
			Elements = {
				{
					Kind = "Tail",
					Count = 3,
					Radius = 0.9,
					Width = 1,
					Turns = 1.6,
					Colors = { "#2E9BFF", "#BFE6FF", "#1463D8" },
				},
				{
					Kind = "Winds",
					Count = 9,
					Radius = { 1.05, 0.8 },
					Height = 7,
					Turns = 0.85,
					Width = 2.6,
					Seconds = 0.62,
					Colors = { "#2E9BFF", "#1463D8", "#8FD3FF" },
				},
				{
					Kind = "Film",
					Blade = "TideEdge",
					Width = 22,
					Angle = -90,
					Up = 6,
					From = 0.45,
					To = 1.2,
					Grow = 0.3,
				},
				{ Kind = "Pillar", Width = 13, Height = 34, Colors = { "#58B4FF", "#E6F6FF" } },
			},
			Voice = { Mark = "wave_mark", Blast = "wave_blast" },
			Lift = 0.7,
			Shiver = 0.1,
		},
		Poses = { Coil = "Coil", Release = "Release" },
		Recall = { At = 0.32, Seconds = 0.32 },
		Sky = "Sea",
	},
	-- Serpe Lunaire : pendant qu'elle tourne autour de lui, la lune descend du ciel et s'abat
	LunarSickle = {
		Shots = grand(1, {
			Omen = { Seconds = 0.62 },
			Mark = { Seconds = 0.85, LongSeconds = 1.15 },
		}),
		Signature = "Moonfall",
		Colors = { "#F2F7FF", "#A9C8FF", "#3A62C8" },
		Flight = { Kind = "Boomerang", Scale = 1.7, Power = 1.3, Turns = 3.4 },
		Finish = {
			Cuts = { Count = 3, Length = 9, Last = { -30, 24 } },
			Elements = {
				{
					Kind = "Film",
					Blade = "LunarSickle",
					Width = 34,
					Up = 19,
					UpTo = 4,
					Near = -8,
					From = 0,
					To = 1.6,
					Grow = 0.35,
				},
				{
					Kind = "Winds",
					Count = 4,
					Radius = { 1, 0.7 },
					Height = 6,
					Turns = 1.1,
					Width = 0.7,
					Seconds = 0.5,
					Colors = { "#A9C8FF", "#F2F7FF", "#4C7DF0" },
				},
				{ Kind = "Pillar", Width = 10, Height = 60, Colors = { "#A9C8FF", "#FFFFFF" } },
			},
			Voice = { Mark = "moon_mark", Blast = "moon_blast" },
			Lift = 0.5,
			Shiver = 0.1,
		},
		Poses = { Coil = "SideCoil", Release = "SideRelease" },
		Recall = { At = 0.32, Seconds = 0.34 },
		Sky = "Moon",
	},
	-- Fendoir de Fer : il monte hors de vue et retombe de tout son poids ; le sol s'ouvre, les étincelles giclent
	IronCleaver = {
		Shots = grand(1, {
			Chase = falling(0.56),
			Mark = {
				Eye = { { 4, -1, -16 }, { 3, 1.5, -17 } },
				Look = { { 0, 2, 0 }, { 0, 2, 0 } },
				Orbit = { -14, 18 },
			},
		}),
		Signature = "IronQuake",
		Colors = { "#FFF0D0", "#FFB02E", "#5E7A94" },
		Flight = { Kind = "Drop", Scale = 1.9, Power = 1.2, Turns = 0 },
		Finish = {
			Shock = true,
			Elements = {
				{
					Kind = "Spikes",
					Count = 14,
					Radius = { 0.95, 1.3 },
					Height = { 3.5, 6.5 },
					Width = 2,
					Lean = 34,
					Colors = { "#4B4650", "#5F5A66", "#38343E" },
					From = 0,
					Sweep = 0.12,
				},
				{ Kind = "Sparks", Count = 26, Colors = { "#FFF0B0", "#FFC23D" }, Times = 3 },
			},
			Voice = { Mark = "iron_mark", Blast = "iron_blast" },
			Lift = 0.5,
			Shiver = 0.05,
		},
		Poses = { Coil = "OverheadCoil", Release = "Release" },
		Recall = { At = 0.36, Seconds = 0.36 },
		Sky = "Forge",
	},

	-- ÉPIQUE : elle change le couloir
	-- Couperet du Titan : géant, il fend la terre ; la faille court et des crocs de roche violette en sortent
	TitanCleaver = {
		Shots = grand(1.05, {
			Chase = falling(0.62),
			Mark = {
				Eye = { { -7, 1, -19 }, { 5, 4.5, -19 } },
				Look = { { 0, 1.6, -2 }, { 0, 2.4, 0 } },
				Orbit = { -8, 14 },
				Fov = { 66, 60 },
			},
		}),
		Signature = "EarthSplitter",
		Colors = { "#EAD6FF", "#9B3DFF", "#3E1280" },
		Flight = { Kind = "Drop", Scale = 2.5, Power = 1.2, Turns = 0 },
		Finish = {
			Shock = true,
			Elements = {
				{ Kind = "Tail", Count = 3, Radius = 0.9, Width = 0.9, Turns = 1.4, Colors = { "#9B3DFF", "#5A1FB0" } },
				{
					Kind = "Spikes",
					Line = { -1.5, 2.4 },
					Count = 20,
					Radius = { 0.25, 0.5 },
					Height = { 5, 12 },
					Width = 2.4,
					Lean = 24,
					Colors = { "#332A44", "#453A5E", "#241E33", "#5A32A0" },
					From = 0,
					Sweep = 0.45,
				},
				{
					Kind = "Winds",
					Count = 5,
					Radius = { 1, 0.5 },
					Height = 9,
					Turns = 0.6,
					Width = 1.2,
					Seconds = 0.5,
					Colors = { "#9B3DFF", "#D0A8FF", "#5A1FB0" },
				},
				{ Kind = "Pillar", Width = 18, Height = 80, Colors = { "#9B3DFF", "#E3CCFF" } },
			},
			Voice = { Mark = "stone_mark", Blast = "stone_blast" },
			Lift = 0.8,
			Shiver = 0.12,
		},
		Poses = { Coil = "OverheadCoil", Release = "Release" },
		Recall = { At = 0.36, Seconds = 0.36 },
		Sky = "Titan",
	},
	-- Rail du Tonnerre : plus vite que l'œil, elle le traverse en zigzag ; la foudre suit, coup après coup
	ThunderRail = {
		Shots = grand(1.05, {
			Chase = { Seconds = 0.34, LongSeconds = 0.42, Fov = { 70, 112 } },
			Mark = {
				Seconds = 1.15,
				LongSeconds = 1.5,
				Eye = { { 2, -0.6, -17 }, { 1.4, 0.4, -16 } },
				Look = { { 0, 3, 0 }, { 0, 2.6, 0 } },
				Fov = { 66, 60 },
				Orbit = { -12, 16 },
			},
		}),
		Signature = "ThunderRush",
		Colors = { "#F2FFFF", "#5BE8FF", "#1270C8" },
		Flight = { Kind = "Dash", Scale = 1.6, Power = 1, Turns = 0, Passes = 6 },
		Finish = {
			Cuts = { Count = 6, Length = 11, Last = { -40, 30 } },
			Elements = {
				{ Kind = "Tint", Colors = { "#BFF6FF", "#FFE14D" }, Fill = 0.35, Flicker = true },
				{ Kind = "Tail", Count = 2, Radius = 0.5, Width = 0.5, Turns = 3, Colors = { "#5BE8FF", "#FFE14D" } },
				{
					Kind = "Bolts",
					Count = 7,
					Width = 1,
					Height = 46,
					Spread = 1.1,
					Colors = { "#5BE8FF", "#FFE14D" },
					Last = 4,
				},
			},
			Voice = { Mark = "bolt_mark", Blast = "bolt_blast" },
			Lift = 0.45,
			Shiver = 0.3,
		},
		Poses = { Coil = "HipCoil", Release = "Release" },
		Recall = { At = 0.32, Seconds = 0.24 },
		Sky = "Storm",
	},
	-- Bipenne du Colosse : une toupie géante ; le sable se lève en tornade et emporte l'animal
	ColossusAxe = {
		Shots = grand(1.05, {
			Chase = {
				Eye = { { 1.5, 3.4, -7 }, { 1, 2.6, -5 } },
				Look = { { -0.5, -0.4, 12 } },
			},
			Mark = {
				Seconds = 1.1,
				LongSeconds = 1.5,
				Eye = { { 3, -0.8, -19 }, { 2, 3, -20 } },
				Look = { { 0, 2.4, 0 }, { 0, 4, 0 } },
			},
		}),
		Signature = "ColossalSpin",
		Colors = { "#FFF0CF", "#FFB02E", "#2A9D8F" },
		Flight = { Kind = "Boomerang", Scale = 2.4, Power = 1.35, Turns = 3 },
		Finish = {
			Shock = true,
			Flakes = {
				Count = 34,
				Colors = { "#F0DDB4", "#E3C68E", "#FFF1D2" },
				Height = 15,
				Shape = "Puff",
				Size = 1.1,
			},
			Elements = {
				{
					Kind = "Winds",
					Count = 16,
					Radius = { 0.45, 1.45 },
					Height = 16,
					Turns = 1.25,
					Width = 1.9,
					Seconds = 0.55,
					Colors = { "#E8C88E", "#C79A5B", "#F3DDB0", "#A87B43" },
				},
			},
			Voice = { Mark = "stone_mark", Blast = "iron_blast" },
			Lift = 1.5,
			Shiver = 0.15,
		},
		Poses = { Coil = "SideCoil", Release = "SideRelease" },
		Recall = { At = 0.36, Seconds = 0.36 },
		Sky = "Sand",
	},
	-- Tranche-Volcan : plantée, elle réveille la lave ; ça jaillit tout autour, puis sous lui
	VolcanoSplitter = {
		Shots = grand(1.05, {
			Mark = {
				Seconds = 1.1,
				LongSeconds = 1.5,
				Eye = { { 3, -0.8, -18 }, { 2, 4, -18 } },
				Look = { { 0, 2, 0 }, { 0, 2, 0 } },
			},
		}),
		Signature = "Eruption",
		Colors = { "#FFF3B0", "#FFB02E", "#6A4AB0" },
		Flight = { Kind = "Plant", Scale = 2, Power = 1.4, Turns = 0.8 },
		Finish = {
			Shock = true,
			Elements = {
				{
					Kind = "Spikes",
					Count = 15,
					Radius = { 0.9, 1.25 },
					Height = { 4, 8 },
					Width = 2.2,
					Lean = -18,
					Colors = { "#3A3654", "#4A4468", "#2E2A48", "#FFB02E" },
					From = 0,
					Sweep = 0.35,
				},
				{ Kind = "Eruption", Count = 5, Small = 12, Big = 36 },
			},
			Voice = { Mark = "magma_mark", Blast = "magma_blast" },
			Lift = 0.5,
			Shiver = 0.2,
		},
		Poses = { Coil = "OverheadCoil", Release = "Release" },
		Recall = { At = 0.36, Seconds = 0.34 },
		Sky = "Lava",
	},

	-- LÉGENDAIRE : elle n'est plus seule
	-- Faux Spectrale : elle fauche en rond, les âmes sortent du sol et emportent l'animal
	SpectralScythe = {
		Shots = grand(1.1, {
			Omen = { Seconds = 0.6, Look = { { 0, 1, 0 }, { 0, 6, 2 } } },
			Mark = { Seconds = 1, LongSeconds = 1.35 },
		}),
		Signature = "Harvest",
		Colors = { "#D9FFE8", "#7CFFB2", "#5A1FB0" },
		Flight = { Kind = "Boomerang", Scale = 2, Power = 1.3, Turns = 2.6 },
		Finish = {
			Cuts = { Count = 4, Length = 11, Last = { -12, 14 } },
			Elements = {
				{ Kind = "Tint", Colors = { "#5CF5A0" }, Fill = 0.45 },
				{
					Kind = "Film",
					Blade = "SpectralScythe",
					Width = 24,
					Up = 5,
					Near = -5,
					From = 0,
					To = 1.1,
					Grow = 0.35,
				},
				{
					Kind = "Film",
					Blade = "SpectralScythe",
					Width = 15,
					Side = 8,
					Up = 4,
					Near = 1,
					Mirror = true,
					From = 0.3,
					To = 1.1,
					Grow = 0.3,
				},
				{
					Kind = "Winds",
					Count = 8,
					Radius = { 1.15, 0.6 },
					Height = 13,
					Turns = 0.75,
					Width = 1,
					Seconds = 0.8,
					Heads = 1.5,
					Colors = { "#7CFFB2", "#A24BFF" },
				},
				{ Kind = "Pillar", Width = 15, Height = 80, Colors = { "#7CFFB2", "#A24BFF" } },
			},
			Voice = { Mark = "soul_mark", Blast = "moon_blast" },
			Lift = 1.1,
			Shiver = 0.12,
		},
		Poses = { Coil = "SideCoil", Release = "SideRelease" },
		Recall = { At = 0.36, Seconds = 0.36 },
		Sky = "Ghost",
	},
	-- Jumelles Givre-Braise : les deux lames se croisent en lui ; un cercle de feu, une couronne de glace, et tout saute
	FrostEmberTwins = {
		Shots = grand(1.1, {
			Mark = {
				Seconds = 1.25,
				LongSeconds = 1.6,
				Eye = { { 1, 1.5, -17 }, { 1, 6, -16 } },
			},
		}),
		Signature = "ElementalCross",
		Colors = { "#FFF6E0", "#FFB02E", "#5CB8F5" },
		Flight = { Kind = "Cross", Scale = 1.9, Power = 1.3, Turns = 1.2 },
		Finish = {
			Fire = true,
			Cuts = { Count = 0, Length = 12, Last = { -42, 42 } },
			Elements = {
				{
					Kind = "Spikes",
					Count = 12,
					Radius = { 0.42, 0.62 },
					Height = { 4.5, 8 },
					Width = 1.4,
					Lean = 22,
					Ice = true,
					Colors = { "#BFE8FF", "#8CCBFF", "#E6F7FF" },
					From = 0.35,
					Sweep = 0.3,
				},
				{
					Kind = "Winds",
					Count = 6,
					Radius = { 0.95, 0.6 },
					Height = 8,
					Turns = 0.95,
					Width = 1.1,
					Seconds = 0.5,
					Colors = { "#8FD8FF", "#FF8A2B" },
				},
			},
			Voice = { Mark = "ice_mark", Blast = "ice_blast" },
			Lift = 0.5,
			Shiver = 0.14,
		},
		Poses = { Coil = "DualCoil", Release = "DualRelease" },
		Recall = { At = 0.34, Seconds = 0.34 },
		Sky = "FrostFire",
	},
	-- Crocs du Vent : ils tournent face à face, le cyclone se forme et arrache l'animal au sol
	WindFangs = {
		Shots = grand(1.1, {
			Chase = {
				Eye = { { 1.2, 3, -7 }, { 0.8, 2.2, -5 } },
				Look = { { 0, -0.4, 12 } },
			},
			Mark = {
				Seconds = 1.25,
				LongSeconds = 1.65,
				Eye = { { 3, -1, -18 }, { 2, 2, -20 } },
				Look = { { 0, 3, 0 }, { 0, 5.5, 0 } },
				Orbit = { -40, 50 },
			},
		}),
		Signature = "Cyclone",
		Colors = { "#F2FFFB", "#7DF0D0", "#1E8A78" },
		Flight = { Kind = "Boomerang", Scale = 1.9, Power = 1.2, Turns = 5 },
		Finish = {
			Flakes = { Count = 70, Colors = { "#7BD14A", "#2FB35E", "#C8DB4E", "#E9FFF7" }, Height = 17 },
			Elements = {
				{ Kind = "Film", Blade = "WindFangs", Width = 24, Up = 6, Near = 1, From = 0.1, To = 1.1, Grow = 0.4 },
				{
					Kind = "Winds",
					Count = 12,
					Radius = { 0.45, 1.5 },
					Height = 18,
					Turns = 1.5,
					Width = 1.2,
					Seconds = 0.45,
					Colors = { "#F2FFFB", "#7DF0D0", "#2FB894" },
				},
				{ Kind = "Pillar", Width = 14, Height = 70, Colors = { "#A8FFE6", "#FFFFFF" } },
			},
			Voice = { Mark = "wind_mark", Blast = "wind_blast" },
			Lift = 2.4,
			Shiver = 0.25,
		},
		Poses = { Coil = "DualCoil", Release = "DualRelease" },
		Recall = { At = 0.34, Seconds = 0.34 },
		Sky = "Wind",
	},

	-- MYTHIQUE : elle change les règles
	-- Lame Prisme : la lumière se décompose en sept lames ; leurs faisceaux convergent, il éclate en couleurs
	PrismBlade = {
		Shots = grand(1.15, {
			Omen = { Seconds = 0.7, Look = { { 0, 1.5, 0 }, { 0, 5, 0 } } },
			Mark = { Seconds = 1.05, LongSeconds = 1.4, Eye = { { 2, -0.4, -18 }, { 1, 5, -18 } } },
		}),
		Signature = "Refraction",
		Colors = { "#FFFFFF", "#FF8AD8", "#6A5BFF" },
		Flight = { Kind = "Plant", Scale = 1.9, Power = 1.2, Turns = 0.5 },
		Finish = {
			Elements = {
				{ Kind = "Tint", Colors = { "#4FD8FF", "#FFE14D", "#5CF5A0", "#9B7BFF" }, Fill = 0.45 },
				{
					Kind = "Tail",
					Count = 5,
					Radius = 0.9,
					Width = 0.5,
					Turns = 1.8,
					Colors = { "#FF8AD8", "#FFB02E", "#5CF58A", "#4FD8FF", "#9B7BFF" },
				},
				{
					Kind = "Swarm",
					Mode = "Star",
					Count = 7,
					Scale = 2,
					From = 0.02,
					To = 0.94,
					Colors = { "#FF8AD8", "#FF9A2E", "#FFE14D", "#5CF58A", "#4FD8FF", "#5B7BFF", "#C05BFF" },
				},
				{
					Kind = "Rays",
					Count = 7,
					From = 0.4,
					To = 1.35,
					Width = { 0.5, 2 },
					Colors = { "#FF8AD8", "#FF9A2E", "#FFE14D", "#5CF58A", "#4FD8FF", "#5B7BFF", "#C05BFF" },
				},
				{
					Kind = "Spikes",
					Count = 10,
					Radius = { 0.6, 0.85 },
					Height = { 3, 6 },
					Width = 1.2,
					Lean = 30,
					Ice = true,
					Colors = { "#FFC2EC", "#C9D6FF", "#BFF6FF", "#FFF3C2" },
					From = 0.3,
					Sweep = 0.4,
				},
				{ Kind = "Pillar", Width = 20, Height = 110, Colors = { "#FF9AE0", "#FFFFFF" } },
			},
			Voice = { Mark = "crystal_mark", Blast = "crystal_blast" },
			Lift = 1,
			Shiver = 0.08,
		},
		Poses = { Coil = "Coil", Release = "Release" },
		Recall = { At = 0.36, Seconds = 0.34 },
		Sky = "Prism",
	},
	-- Déchireuse du Néant : un trou noir s'ouvre dans la plaie, aspire tout, avale l'animal, puis s'effondre
	VoidRender = {
		Shots = grand(1.15, {
			Mark = {
				Seconds = 1.45,
				LongSeconds = 1.9,
				Eye = { { 3, 0.4, -20 }, { 1.6, 2.4, -17 } },
				Look = { { 0, 2, 0 }, { 0, 1.8, 0 } },
				Orbit = { -30, 40 },
				Roll = { -10, 8 },
			},
		}),
		Signature = "Breach",
		Colors = { "#E7CCFF", "#8A3FFC", "#0B0E1A" },
		Flight = { Kind = "Plant", Scale = 2, Power = 1.3, Turns = 0.4 },
		Finish = {
			Elements = {
				{ Kind = "Tint", Colors = { "#B9A6FF" }, Fill = 0.85 },
				{
					Kind = "Tail",
					Count = 4,
					Radius = 1.1,
					Width = 0.9,
					Turns = 1.2,
					Colors = { "#8A3FFC", "#1B0B4A", "#C89BFF" },
				},
				{
					Kind = "Film",
					Blade = "VoidRender",
					Width = 30,
					Up = 1,
					Near = -7,
					From = 0.1,
					To = 1.5,
					Grow = 0.5,
				},
				{
					Kind = "Winds",
					Count = 12,
					Radius = { 1.5, 1.5 },
					Height = 9,
					Turns = 0.8,
					Width = 1.1,
					Seconds = 0.5,
					Inward = 0.8,
					Colors = { "#6A22E0", "#8A3FFC", "#3B1A86" },
				},
				{ Kind = "Orb", Size = 7.5, From = 0.12, Rim = "#B07BFF" },
				{ Kind = "Pillar", Width = 18, Height = 110, Colors = { "#8A3FFC", "#E7CCFF" } },
			},
			Voice = { Mark = "void_mark", Blast = "void_blast" },
			Lift = 0.6,
			Shiver = 0.2,
		},
		Poses = { Coil = "OverheadCoil", Release = "Release" },
		Recall = { At = 0.38, Seconds = 0.36 },
		Sky = "Void",
	},

	-- COSMIQUE : elle monte chercher sa force dans le ciel, puis retombe
	-- Forgée-des-Étoiles : le ciel s'ouvre, les étoiles tombent une à une, et elle la dernière
	Starforged = {
		Shots = grand(1.15, {
			Omen = { Seconds = 0.85, Look = { { 0, 2, 0 }, { 0, 15, 4 } } },
			Mark = {
				Seconds = 1.25,
				LongSeconds = 1.65,
				Eye = { { 5, 0, -21 }, { 3, 5, -21 } },
				Look = { { 0, 4, 0 }, { 0, 3, 0 } },
				Fov = { 70, 62 },
			},
		}),
		Signature = "MeteorRain",
		Colors = { "#FFF6D0", "#8C9BFF", "#2A1F8A" },
		Flight = { Kind = "Soar", Scale = 2, Power = 1.3, Turns = 0.6 },
		Finish = {
			Shock = true,
			Elements = {
				{
					Kind = "Tail",
					Count = 4,
					Radius = 1.1,
					Width = 0.8,
					Turns = 1.4,
					Colors = { "#FFC21A", "#6F8CFF", "#C05BFF" },
				},
				{ -- une galaxie tourne au-dessus de lui ; les étoiles en tombent
					Kind = "Winds",
					Up = 24,
					Count = 14,
					Radius = { 2.4, 2.4 },
					Height = 3,
					Turns = 0.35,
					Width = 2.4,
					Seconds = 0.7,
					Inward = 1.1,
					Heads = 1.6,
					Colors = { "#8A3FFC", "#4F6BFF", "#C05BFF", "#FFC94D" },
				},
				{ Kind = "Swarm", Mode = "Rain", Count = 11, Scale = 1.9, From = 0.36, To = 0.97 },
				{
					Kind = "Winds",
					Count = 7,
					Radius = { 1.1, 0.7 },
					Height = 12,
					Turns = 0.7,
					Width = 0.8,
					Seconds = 0.8,
					Heads = 1.1,
					Colors = { "#FFC21A", "#8C9BFF", "#C05BFF" },
				},
				{ Kind = "Pillar", Width = 24, Height = 150, Colors = { "#FFC94D", "#8C9BFF" } },
			},
			Voice = { Mark = "star_mark", Blast = "star_blast" },
			Lift = 0.5,
			Shiver = 0.2,
		},
		Poses = { Coil = "Coil", Release = "Release" },
		Recall = { At = 0.4, Seconds = 0.36 },
		Sky = "Cosmos",
	},
	-- Hache d'Éclipse : elle monte couvrir le soleil ; la couronne s'embrase, puis la hache s'abat
	EclipseAxe = {
		Shots = grand(1.15, {
			Omen = { Seconds = 1, Look = { { 0, 3, 0 }, { 0, 16, 4 } }, Fov = { 66, 74 } },
			Mark = {
				Seconds = 1.1,
				LongSeconds = 1.45,
				Eye = { { 4, -1, -19 }, { 3, 0.5, -20 } },
				Look = { { 0, 7, 0 }, { 0, 4.5, 0 } },
				Fov = { 72, 66 },
				Orbit = { -14, 14 },
			},
		}),
		Signature = "TotalEclipse",
		Colors = { "#FFF1C9", "#FFB23D", "#4A1F9E" },
		Flight = { Kind = "Soar", Scale = 2.3, Power = 1.3, Turns = 0, Tumble = 1.6 },
		Finish = {
			Shock = true,
			Elements = {
				{ Kind = "Tint", Colors = { "#B9A6FF" }, Fill = 0.7 },
				{
					Kind = "Tail",
					Count = 3,
					Radius = 1.2,
					Width = 1,
					Turns = 1.3,
					Colors = { "#FFB23D", "#8A2BFF", "#FF8A1F" },
				},
				{
					Kind = "Film",
					Blade = "EclipseAxe",
					Width = 34,
					Up = 24,
					Near = -12,
					From = 0,
					To = 1.8,
					Grow = 0.4,
				},
				{
					Kind = "Rays",
					Count = 6,
					From = 0.45,
					To = 1,
					Width = { 1.6, 2.6 },
					High = 24,
					Colors = { "#FFB23D", "#8A2BFF", "#FFD23F" },
				},
				{
					Kind = "Winds",
					Count = 8,
					Radius = { 1.3, 0.7 },
					Height = 14,
					Turns = 0.7,
					Width = 1.2,
					Seconds = 0.6,
					Colors = { "#FFB23D", "#5A1FB0", "#FF8A1F" },
				},
				{ Kind = "Pillar", Width = 26, Height = 150, Colors = { "#FFB23D", "#B46BFF" } },
			},
			Voice = { Mark = "void_mark", Blast = "star_blast" },
			Lift = 0.9,
			Shiver = 0.2,
		},
		Poses = { Coil = "OverheadCoil", Release = "Release" },
		Recall = { At = 0.4, Seconds = 0.36 },
		Sky = "Eclipse",
	},

	-- DIVIN : le paradis
	-- Ailes du Paradis, « Jugement céleste » : ses ailes s'ouvrent, il lance ; la lame monte au ciel, qui s'ouvre, y
	-- devient géante avec ses propres ailes, et s'abat. Les réglages de ses effets sont dans Config/Heaven
	ElderWyrmFang = {
		Shots = weave(
			grand(1.2, {
				Eyes = { Awake = false },
				Coil = { Seconds = 0.58, Eye = { { 2.4, -3, 8.4 }, { 1.8, -2.5, 6.6 } }, Look = { { 0.2, 0.8, 0 } } },
				Chase = { Seconds = 0.66, LongSeconds = 0.8, Fov = { 58, 92 } },
				-- Elle file tout droit vers le ciel, qui s'ouvre
				Omen = {
					Seconds = 0.95,
					Eye = { { 3.4, -1.4, -15 }, { 1.6, -1.6, -12 } },
					Look = { { 0, 2, 0 }, { 0, 16, 5 } },
					Fov = { 64, 82 },
				},
				-- Devant la porte du ciel : elle se retourne, grandit, et ses ailes se déploient
				Mark = {
					Seconds = 1.5,
					LongSeconds = 1.85,
					On = "Sky",
					Free = true,
					Eye = { { 10, -25, -33 }, { -4, -15, -37 } },
					Look = { { 0, 2, 0 }, { 0, -7, 0 } },
					Fov = { 72, 64 },
					Roll = { -8, 2 },
					Orbit = { -24, 14 },
				},
				Catch = { Seconds = 1.05 },
				Blast = { Seconds = 1 },
				Far = {
					Awake = false,
					Seconds = 1.25,
					Eye = { { -5, 3.5, -40 }, { -6, 6, -48 } },
					Look = { { 0, 14, 0 } },
				},
			}),
			{
				{
					After = "Hand",
					-- Ses ailes s'ouvrent derrière lui, la caméra recule devant leur envergure
					Shot = {
						Id = "Wings",
						Seconds = 1.2,
						On = "Body",
						Eye = { { 1.4, -1.6, 6 }, { -0.4, -1.6, 12.5 } },
						Look = { { 0, 1.2, 0 }, { 0, 2.4, 0 } },
						Fov = { 50, 64 },
						Roll = { 7, 0 },
						Ease = "Out",
					},
				},
				{
					After = "Mark",
					-- Par-dessus sa garde : tout en bas, l'animal, minuscule dans la lumière
					Shot = {
						Id = "Judge",
						Seconds = 0.8,
						On = "Sky",
						Free = true,
						Eye = { { 13, 20, -19 }, { 9, 17, -15 } },
						Look = { { 0, -40, 6 } },
						Fov = { 62, 74 },
						Roll = { -10, 6 },
						Ease = "Out",
					},
				},
				{
					After = "Judge",
					-- La chute, accroché à elle
					Shot = {
						Id = "Smite",
						Seconds = 0.46,
						On = "Sky",
						Free = true,
						Eye = { { 9, 17, -15 }, { 6, 22, -13 } },
						Look = { { 0, -40, 6 } },
						Fov = { 76, 112 },
						Roll = { 6, -8 },
						Ease = "In",
					},
				},
				{
					After = "Smite",
					-- Plantée derrière l'animal, ses ailes claquent : un plan large, très bas
					Shot = {
						Id = "Quake",
						Seconds = 0.95,
						On = "Prey",
						Eye = { { 7, -0.4, -17 }, { 5, 1, -23 } },
						Look = { { 0, 6.5, 4 }, { 0, 8, 4 } },
						Fov = { 68, 74 },
						Roll = { 6, -2 },
						Ease = "Out",
					},
				},
			}
		),
		Signature = "HeavenlyJudgment",
		Colors = { "#FFFFFF", "#FFD75A", "#F09A12" },
		Flight = { Kind = "Judge", Scale = 1.8, Power = 1.4, Turns = 0.35 },
		Finish = {
			Shock = true,
			Elements = {
				{ Kind = "Seraph" },
				{ Kind = "Gate" },
				{ Kind = "Aegis" },
				{ Kind = "Choir" },
				{ Kind = "Plumes" },
				{ Kind = "Sigil" },
				{ Kind = "Tint", Colors = { "#FFF0B8" }, Fill = 0.55 },
				{
					Kind = "Tail",
					Count = 6,
					Radius = 1.6,
					Width = 1.3,
					Turns = 1.3,
					Colors = { "#FFD75A", "#FFFFFF", "#FFB31F" },
				},
				{
					Kind = "Winds",
					Count = 8,
					Radius = { 1.35, 0.8 },
					Height = 17,
					Turns = 0.9,
					Width = 1.2,
					Seconds = 0.6,
					Colors = { "#FFD75A", "#FFFFFF", "#FFEFB0" },
				},
				{ Kind = "Pillar", Width = 30, Height = 180, Colors = { "#FFD75A", "#FFFFFF" } },
			},
			Voice = {
				Wings = "heaven_wings",
				Mark = "heaven_gate",
				Aegis = "heaven_mark",
				Judge = "heaven_judge",
				Fall = "heaven_fall",
				Smite = "heaven_smite",
				Blast = "heaven_blast",
			},
			Lift = 1.2,
			Shiver = 0.15,
		},
		Poses = { Coil = "OverheadCoil", Release = "Release", Wings = "Ascend" },
		Recall = { At = 0.4, Seconds = 0.36 },
		Sky = "Heaven",
	},

	-- NOUVEL AN : l'épée Bouquet Final. Elle traverse l'animal, monte dans le ciel comme une fusée ; des fusées partent
	-- autour de lui, tout se tait quand elle retombe, puis le bouquet final éclate et remplit la nuit
	GrandFinale = {
		Shots = grand(1.2, {
			Eyes = { Awake = false },
			Chase = { Seconds = 0.6, LongSeconds = 0.74, Fov = { 58, 94 } },
			Omen = {
				Seconds = 0.95,
				Eye = { { 3.4, -1.4, -15 }, { 2, -1.6, -12.5 } },
				Look = { { 0, 2, 0 }, { 0, 17, 5 } },
				Fov = { 66, 82 },
			},
			Mark = {
				Seconds = 1.45,
				LongSeconds = 1.8,
				Eye = { { 5, -0.5, -25 }, { 3, 2, -27 } },
				Look = { { 0, 9, 0 }, { 0, 6, 0 } },
				Fov = { 74, 66 },
				Orbit = { -20, 20 },
			},
			Blast = { Seconds = 1.1, Look = { { -1.6, 1.4, 0 }, { -1.8, 4.2, 0 } }, Fov = { 60, 74 } },
			Far = {
				Awake = false,
				Seconds = 1.3,
				Eye = { { -5, 3, -44 }, { -6, 5, -54 } },
				Look = { { 0, 19, 0 }, { 0, 22, 0 } },
				Fov = { 72, 78 },
			},
		}),
		Signature = "GrandFinale",
		Colors = { "#FFF3D2", "#FFC94D", "#1B2A7A" },
		Flight = { Kind = "Soar", Scale = 1.8, Power = 1.4, Turns = 0.8 },
		Finish = {
			Shock = true,
			Elements = {
				{ Kind = "Bouquet" },
				{
					Kind = "Tail",
					Count = 4,
					Radius = 1.3,
					Width = 0.9,
					Turns = 1.6,
					Colors = { "#FFC94D", "#60D6FF", "#B884FF", "#6EF0B0" },
				},
				{
					Kind = "Winds",
					Count = 8,
					Radius = { 1.3, 0.7 },
					Height = 13,
					Turns = 1,
					Width = 0.8,
					Seconds = 0.6,
					Heads = 1.1,
					Colors = { "#FFC94D", "#60D6FF", "#B884FF", "#6EF0B0" },
				},
				{ Kind = "Pillar", Width = 18, Height = 150, Colors = { "#FFC94D", "#60D6FF" } },
			},
			Voice = { Pass = "sword_fuse", Soar = "sword_whistle", Mark = "sword_sky", Blast = "sword_finale" },
			Lift = 0.9,
			Shiver = 0.2,
		},
		Poses = { Coil = "OverheadCoil", Release = "Release" },
		Recall = { At = 0.4, Seconds = 0.36 },
		Sky = "Party",
	},
} :: { [string]: Scene }

return Scenes
