--!strict
-- Quête de Noël (doc 13 §5), chez le Père Noël : trouver les six animaux des cadeaux (Config/Gifts.Animals). À chaque
-- animal différent, une récompense, prise une seule fois et dans l'ordre (SeasonQuestService).

export type Step = {
	Candy: number?,
	LuckySlash: number?,
	Berry: string?, -- Config/Berries
	Trail: string?, -- Config/Trails.Seasonal : TrailService la donne à celui qui a pris cette récompense
}

local SeasonQuest = {}

SeasonQuest.Steps = {
	{ Candy = 10 },
	{ LuckySlash = 1 },
	{ Candy = 20 },
	{ Berry = "Rainbow" },
	{ Candy = 40 },
	{ Trail = "Christmas" },
} :: { Step }

return SeasonQuest
