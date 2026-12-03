--!strict
-- Plateforme, jauge 0–25, modes Lancer et Sniper, paliers d'attaque (doc 05 §6, doc 02 §4 à §8).

local Launch = {}

Launch.Gauge = {
	Max = 25, -- fin de la jauge
	PowerMax = 20, -- valeur qui donne 100 % de la Range
	SweepTime = 1.2, -- aller simple 0 → 25 hors zone exceptionnelle (s)
	ExceptionalWidth = 0.12, -- part de la largeur de la barre occupée par 20 → 25
	ExceptionalSpeed = 1.6, -- vitesse du curseur dans cette zone (×)
}

Launch.Exceptional = {
	LuckMult = 2, -- multiplie L
	DistanceMult = 1.15, -- multiplie la Range, plafonné au dernier biome débloqué
}

Launch.Rebound = {
	Chance = 0.25, -- probabilité qu'un lancer propose le REBOND
	Window = 1.0, -- temps pour appuyer (s)
	DistanceMult = 1.10, -- distance en plus si réussi, même plafond
}

Launch.Sniper = {
	SlowMoDuration = 7, -- durée réelle du mode concentration (s)
	TimeScale = 0.2, -- vitesse du monde pendant le ralenti
	AnimalCount = 7, -- animaux autour du point d'arrivée
	TimeoutPick = "Uniform", -- sans clic : animal au hasard parmi les présents
	AimAssistPx = 80, -- rayon de l'aimant de visée (mobile, manette), en px à 1080p
	PcHitboxScale = 1.5, -- agrandissement de la zone de clic sur PC
}

-- Paliers d'attaque : le plus haut palier dont une condition est remplie (doc 02 §8)
Launch.AttackTiers = {
	{ Tier = 2, MinOneIn = 100, MinLuck = 50 },
	{ Tier = 3, MinOneIn = 1_000, MinLuck = 500 },
	{ Tier = 4, MinOneIn = 10_000, MinLuck = math.huge }, -- le palier 4 ne vient que de la cote
}

return Launch
