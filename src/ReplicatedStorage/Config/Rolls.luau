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

-- Rééquilibrage du 17 déc. (demande de Chouaib) : à toute chance, un animal énorme (MASSIVE) sort plus souvent qu'un
-- Rubis, GIGANTIC plus qu'un Arc-en-ciel, COLOSSAL plus qu'un Diamant (RollTest) ; et ce qui est plus rare paie plus.
Rolls.Mutations = {
	{ Id = "None", P = 0.75, Mult = 1 },
	{ Id = "Silver", P = 0.17, Mult = 1.5 },
	{ Id = "Gold", P = 0.0602, Mult = 3 },
	{ Id = "Ruby", P = 0.014, Mult = 8 },
	{ Id = "Rainbow", P = 0.005, Mult = 16 },
	{ Id = "Diamond", P = 0.0008, Mult = 50 }, -- la plus rare : elle a sa propre scène (Config/Diamond)
} :: { Mutation }

-- « Sucre d'orge » (machine du pôle Nord, Config/CandyMachine) : s'ajoute à la mutation et à la taille, une fois par animal
Rolls.CandyMult = 3

-- À partir de MASSIVE, ils dépassent largement de leur base : c'est voulu (demande du 14 déc.)
Rolls.Sizes = {
	{ Id = "Normal", P = 0.42, Mult = 1, Scale = 1 },
	{ Id = "Big", P = 0.28, Mult = 1.5, Scale = 1.25 },
	{ Id = "Large", P = 0.168, Mult = 2, Scale = 1.5 },
	{ Id = "Huge", P = 0.085, Mult = 3, Scale = 1.8 },
	{ Id = "Massive", P = 0.033, Mult = 6, Scale = 3 },
	{ Id = "Gigantic", P = 0.012, Mult = 12, Scale = 5 },
	{ Id = "Colossal", P = 0.002, Mult = 25, Scale = 8 },
} :: { Size }

-- Rangs dans une zone : poids d'apparition « 1 sur N » (index 1 = rang 0) et multiplicateur de revenu
-- Le dernier de chaque biome est de loin le plus dur à trouver, pour que sa prise soit un événement (16 déc.)
Rolls.RankOneIn = { 2.5, 4.1, 6.1, 10.2, 18.3, 35.6, 81.4, 600 }
Rolls.RankIncomeMult = { 1, 1.5, 2.2, 3.3, 5, 7.5, 11, 17 }

-- Paires de portes d'un biome, de la plus proche à la plus loin (demande du 16 déc., doc 02 §4.3) : tous les
-- animaux du biome y passent, sauf les deux plus rares à la première et les deux plus communs à la dernière.
-- `UpTo` : fin de son secteur, en avancement dans la zone (0 à 1). Un lancer trouve les animaux de
-- la paire où il arrive.
Rolls.DoorPairs = {
	{ UpTo = 0.33, MinRank = 0, MaxRank = 5 },
	{ UpTo = 0.66, MinRank = 0, MaxRank = 7 },
	{ UpTo = 1, MinRank = 2, MaxRank = 7 },
} :: { DoorPair }

-- Lucky Slash : la prochaine capture est au moins Or et au moins HUGE (ces tables remplacent les normales)
Rolls.LuckySlash = {
	Mutations = {
		{ Id = "Gold", P = 0.36 },
		{ Id = "Ruby", P = 0.32 },
		{ Id = "Rainbow", P = 0.27 },
		{ Id = "Diamond", P = 0.05 },
	} :: { Outcome },
	Sizes = {
		{ Id = "Huge", P = 0.10 },
		{ Id = "Massive", P = 0.45 },
		{ Id = "Gigantic", P = 0.30 },
		{ Id = "Colossal", P = 0.15 },
	} :: { Outcome },
}

-- Fin des longues séries de malchance (demande de Chouaib, 23 déc. ; calcul : RollMath.pity). La chance de départ ne
-- change pas. Chaque prise sans rien de rare ajoute sa propre chance à la « malchance » du joueur, gardée en
-- sauvegarde. Passé `Patience`, la chance monte de `Step` × ce qui dépasse, jusqu'à ce que ça tombe ; puis tout repart
-- de zéro. Pour une chance de 5 % : 15 prises normales, puis +3 points à chaque prise. La même règle va à toutes les
-- raretés et à toutes les lames : une chance deux fois plus petite patiente deux fois plus longtemps.
Rolls.Pity = {
	Patience = 0.75,
	Step = 0.6,
	-- Ce qui compte comme rare : n'importe laquelle de ces mutations, de ces tailles
	Mutation = { "Ruby", "Rainbow", "Diamond" },
	Size = { "Gigantic", "Colossal" },
	-- Rang de l'animal rare du biome. En Lancer seulement : en Sniper, le joueur choisit parmi ceux qu'il voit
	Rank = 7,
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
