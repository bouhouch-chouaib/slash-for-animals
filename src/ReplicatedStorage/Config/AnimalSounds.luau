--!strict
-- Petits bruits des animaux finis (cloches, grelots…), calés sur leurs animations de Config/AnimalAnims.
-- Un repère = { instant de l'animation (secondes), son de Config/SoundCues, hauteur (1 = normale) }.
-- Shared/AnimalRig prévient quand un repère passe, SoundController le joue. Un animal absent d'ici est muet.
-- Ces bruits reviennent sans arrêt dans la base : ils restent très bas, et on ne les entend que de près.

export type Mark = { any }
export type Set = { Walk: { Mark }, Idle: { Mark } }

local AnimalSounds = {}

AnimalSounds.MaxDistance = 50 -- plus loin de la caméra, silence (studs)
AnimalSounds.Gap = 0.12 -- deux animaux ne sonnent jamais en même temps (secondes)

AnimalSounds.ById = {
	-- Bœuf-carillon : un grelot à chaque appui et à chaque coup de sabot ; le clocher sonne quand il secoue la
	-- tête et quand il retombe, puis s'éteint
	ChimeOx = {
		Walk = { { 0.12, "ox_jingle", 1 }, { 0.62, "ox_jingle", 0.94 } },
		Idle = {
			{ 2.85, "ox_jingle", 1 },
			{ 3.45, "ox_jingle", 0.95 },
			{ 4.05, "ox_jingle", 1.04 },
			{ 5.0, "ox_bell", 1.15 },
			{ 5.45, "ox_bell", 0.95 },
			{ 5.9, "ox_bell", 1.05 },
			{ 6.74, "ox_peal", 1 },
			{ 7.75, "ox_bell", 1.05 },
			{ 8.5, "ox_bell", 0.86 },
		},
	},
} :: { [string]: Set }

return AnimalSounds
