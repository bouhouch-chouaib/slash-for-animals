--!strict
-- Mannequins d'entraînement (doc 05 §7, doc 02 §11).
-- Un mannequin par plot, amélioré sur place. Coups automatiques, série, bulle x2.
-- Noms affichés : Shared/Strings, clé "Dummy.<Id>".

export type Dummy = {
	Id: string,
	Level: number, -- valeur sauvegardée dans DummyLevel
	Price: number,
	Gain: number, -- Range gagnée par coup, avant série et boosts
	Debris: string, -- matière des débris et du son d'impact (dummy_hit_<Debris>)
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
} :: { Dummy }

-- Un coup automatique toutes les X secondes, compté par le serveur
Dummies.StrikeInterval = 0.45

-- Distance max entre le joueur et son mannequin pour s'entraîner (studs)
Dummies.InteractDistance = 12

-- Série : gains de plus en plus grands tant que l'entraînement continue
Dummies.Streak = {
	Start = 1,
	Step = 0.1, -- ajouté au multiplicateur…
	StepSeconds = 10, -- …toutes les 10 s d'entraînement continu
	Max = 3,
}

-- Bulle x2 à cliquer
Dummies.Bubble = {
	Mult = 2,
	Duration = 10, -- durée du x2 une fois cliquée
	MeanInterval = 20, -- apparition en moyenne toutes les 20 s
	Lifetime = 4, -- temps pour la cliquer
}

Dummies.ByLevel = {} :: { [number]: Dummy }
Dummies.ById = {} :: { [string]: Dummy }
for _, dummy in Dummies.List do
	Dummies.ByLevel[dummy.Level] = dummy
	Dummies.ById[dummy.Id] = dummy
end

return Dummies
