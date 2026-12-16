--!strict
-- Tirages : dés, rangs, mutations, tailles, Lucky Slash (doc 05 §1, §4 ; doc 02 §7).
-- Dans chaque tableau d'issues, la PREMIÈRE entrée est l'issue de base :
-- la chance ne la multiplie pas (p' = p × L^LuckExponent pour les autres, puis renormalisation).

export type Outcome = { Id: string, P: number }
export type Mutation = { Id: string, P: number, Mult: number }
export type DoorPair = { UpTo: number, MinRank: number, MaxRank: number }
export type Size = { Id: string, P: number, Mult: number, Scale: number }

local Rolls = {}

Rolls.LuckExponent = 0.25

-- Faces possibles de chaque type de dé (tirage uniforme entre Min et Max)
Rolls.DiceFaces = {
	Normal = { Min = 1, Max = 6 },
	Gold = { Min = 2, Max = 6 },
	Rainbow = { Min = 3, Max = 6 },
	Void = { Min = 4, Max = 6 },
	Glitch = { Min = 5, Max = 6 },
} :: { [string]: { Min: number, Max: number } }

-- Ordre d'affichage des dés (les plus forts à droite)
Rolls.DiceOrder = { "Normal", "Gold", "Rainbow", "Void", "Glitch" }

Rolls.Mutations = {
	{ Id = "None", P = 0.745, Mult = 1 },
	{ Id = "Silver", P = 0.11, Mult = 1.5 },
	{ Id = "Gold", P = 0.065, Mult = 3 },
	{ Id = "Ruby", P = 0.045, Mult = 5 },
	{ Id = "Rainbow", P = 0.03, Mult = 10 },
	{ Id = "Diamond", P = 0.005, Mult = 25 }, -- la plus rare : elle a sa propre scène (Config/Diamond)
} :: { Mutation }

-- À partir de MASSIVE, ils dépassent largement de leur base : c'est voulu (demande du 14 déc.)
Rolls.Sizes = {
	{ Id = "Normal", P = 0.40, Mult = 1, Scale = 1 },
	{ Id = "Big", P = 0.30, Mult = 2, Scale = 1.25 },
	{ Id = "Large", P = 0.18, Mult = 3, Scale = 1.5 },
	{ Id = "Huge", P = 0.09, Mult = 5, Scale = 1.8 },
	{ Id = "Massive", P = 0.024, Mult = 10, Scale = 3 },
	{ Id = "Gigantic", P = 0.005, Mult = 20, Scale = 5 },
	{ Id = "Colossal", P = 0.001, Mult = 30, Scale = 8 },
} :: { Size }

-- Rangs dans une zone : poids d'apparition « 1 sur N » (index 1 = rang 0) et multiplicateur de revenu
Rolls.RankOneIn = { 2.5, 4.1, 6.1, 10.2, 18.3, 35.6, 81.4, 254 }
Rolls.RankIncomeMult = { 1, 1.5, 2.2, 3.3, 5, 7.5, 11, 17 }

-- Paires de portes d'un biome, de la plus proche à la plus loin (demande du 13 déc., doc 02 §4.3) : chacune a
-- ses animaux, dans l'ordre de l'index. `UpTo` : fin de son secteur, en avancement dans la zone (0 à 1).
-- Un lancer ou un saut ne trouve que les animaux des portes déjà atteintes.
Rolls.DoorPairs = {
	{ UpTo = 0.33, MinRank = 0, MaxRank = 2 },
	{ UpTo = 0.66, MinRank = 3, MaxRank = 5 },
	{ UpTo = 1, MinRank = 6, MaxRank = 7 },
} :: { DoorPair }

-- Les animaux d'une paire déjà dépassée se font plus rares : leur poids × ceci par paire de retard. Assez
-- haut pour qu'un animal plus rare sorte toujours moins souvent qu'un animal moins rare (RollTest).
Rolls.PastDoorWeight = 0.6

-- Mode Sniper : au moins un animal de ce rang ou moins parmi ceux tirés
Rolls.SniperGuaranteeMaxRank = 2

-- Lucky Slash : la prochaine capture est au moins Or et au moins HUGE (ces tables remplacent les normales)
Rolls.LuckySlash = {
	Mutations = {
		{ Id = "Gold", P = 0.30 },
		{ Id = "Ruby", P = 0.30 },
		{ Id = "Rainbow", P = 0.35 },
		{ Id = "Diamond", P = 0.05 },
	} :: { Outcome },
	Sizes = {
		{ Id = "Huge", P = 0.10 },
		{ Id = "Massive", P = 0.45 },
		{ Id = "Gigantic", P = 0.30 },
		{ Id = "Colossal", P = 0.15 },
	} :: { Outcome },
}

Rolls.MutationById = {} :: { [string]: Mutation }
for _, m in Rolls.Mutations do
	Rolls.MutationById[m.Id] = m
end
Rolls.SizeById = {} :: { [string]: Size }
for _, s in Rolls.Sizes do
	Rolls.SizeById[s.Id] = s
end

return Rolls
