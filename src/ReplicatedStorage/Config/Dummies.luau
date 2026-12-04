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
Dummies.StrikesPerSet = 3 -- coups de la variante entraînement d'un set d'attaque, joués en boucle

-- Distance max entre le joueur et son mannequin pour lancer l'entraînement (studs)
Dummies.InteractDistance = 12
-- Distance d'affichage des prompts « S'ENTRAÎNER » (mannequin) et « ACHETER » (panneau)
Dummies.PromptDistance = 10
Dummies.SignPromptDistance = 8
-- Au-delà, la session s'arrête toute seule (le joueur s'est éloigné)
Dummies.StopDistance = 16
-- Le personnage se place à cette distance du mannequin, du côté du portillon, face à lui :
-- son bras d'arme est alors tourné vers la pelouse centrale, où se cale la caméra
Dummies.StandDistance = 4.5
-- Tous les mannequins font la hauteur du personnage (doc 05 §7)
Dummies.Height = 5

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
	Duration = 10, -- durée du x2 une fois cliquée
	MeanInterval = 20, -- apparition en moyenne toutes les 20 s…
	IntervalSpread = 0.5, -- …tirée entre 50 % et 150 % de cette moyenne
	Lifetime = 4, -- temps pour la cliquer
	Grace = 0.3, -- tolérance réseau sur l'expiration (s)
	-- Zone de l'écran où la bulle peut apparaître (0 à 1)
	Area = { MinX = 0.2, MaxX = 0.8, MinY = 0.28, MaxY = 0.62 },
}

-- Spectacle côté client (aucun effet sur les gains)
Dummies.Show = {
	ImpactDelay = 0.14, -- du début du geste à l'impact (s)
	BendDegrees = 16, -- flexion du mannequin sous le coup
	BendSeconds = 0.3, -- retour en ressort
	DebrisCount = 5,
	BoostTextScale = 1.4, -- « +X » plus gros pendant le x2
	MaxTrailScale = 1.8, -- traînée plus épaisse à la série max
	-- Caméra 3/4 : derrière le personnage, décalée sur sa droite (Side > 0), donc sur la pelouse
	-- centrale, jamais dans une falaise. Hauteurs mesurées depuis le centre du personnage.
	Camera = { Back = 6, Side = 8.5, Height = 3.5, LookUp = 1.1, TweenSeconds = 0.5 },
}

Dummies.ByLevel = {} :: { [number]: Dummy }
Dummies.ById = {} :: { [string]: Dummy }
for _, dummy in Dummies.List do
	Dummies.ByLevel[dummy.Level] = dummy
	Dummies.ById[dummy.Id] = dummy
end

return Dummies
