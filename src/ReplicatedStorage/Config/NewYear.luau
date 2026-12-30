--!strict
-- Quêtes 2027 (doc 14 §11), chez Kitsu pendant le Nouvel An (Config/Season « NewYear ») : huit quêtes ouvertes toutes
-- en même temps, et quatre récompenses selon combien sont tenues. Comptées par NewYearQuestService, règles pures dans
-- Shared/NewYearMath. Les Ids sont dans les sauvegardes : ne plus les changer après la sortie.

export type Quest = {
	Id: string, -- texte : Strings « NewYear.Quest.<Id> »
	Goal: number,
	-- Son image : un animal (Mutation : la sienne ; Storm : électrisé par le Titan), un modèle d'Assets/NewYear, ou l'icône
	Icon: string,
	Animal: string?,
	Mutation: string?,
	Storm: boolean?,
	Model: string?,
	Family: number, -- couleur (Theme.NewYear.Cards) : 1 le boss, 2 l'adresse, 3 l'entraînement
}
export type Step = {
	Done: number, -- résolutions tenues
	LuckySlash: number?,
	Pet: string?, -- un animal de 2027 qu'il n'a pas : « Any », au hasard ; « Rarest », le plus rare
	Blade: string?, -- Config/Blades.Event
	Chest: string, -- le coffre qui tombe (Assets/Chests)
}

local NewYear = {}

NewYear.Season = "NewYear"

NewYear.Quests = {
	-- Contre le Titan de Minuit
	{ Id = "Free", Goal = 20, Icon = "Animals", Animal = "PolarBear", Storm = true, Family = 1 }, -- monstres redevenus des animaux, par toute l'équipe
	{ Id = "Dance", Goal = 25, Icon = "ModeThrow", Model = "TitanHand", Family = 1 }, -- ses attaques esquivées
	{ Id = "Heart", Goal = 30, Icon = "Range", Model = "TitanHeart", Family = 1 }, -- coups pendant sa surchauffe
	{ Id = "Win", Goal = 2, Icon = "Egg", Model = "TitanHead", Family = 1 }, -- victoires, score d'œuf atteint
	-- Partout ailleurs
	{ Id = "Twelve", Goal = 12, Icon = "Index", Animal = "Fox", Family = 2 }, -- les douze coups : captures
	{ Id = "Exact", Goal = 5, Icon = "GaugeStar", Family = 2 }, -- pile à minuit : jauges exceptionnelles
	{ Id = "Confetti", Goal = 4, Icon = "GoldDice", Animal = "GladeStag", Mutation = "Rainbow", Family = 2 }, -- captures avec une mutation
	{ Id = "Bubbles", Goal = 20, Icon = "Tap", Family = 3 }, -- bulles x2 éclatées
} :: { Quest }

NewYear.ById = {} :: { [string]: Quest }
for _, quest in NewYear.Quests do
	NewYear.ById[quest.Id] = quest
end

NewYear.Steps = {
	{ Done = 2, LuckySlash = 3, Chest = "Silver" },
	{ Done = 4, Pet = "Any", Chest = "Gold" },
	{ Done = 6, Blade = "GrandFinale", Chest = "Dragon" },
	{ Done = 8, Pet = "Rarest", Chest = "Dragon" },
} :: { Step }

-- L'œuf des animaux (Config/Quests.Eggs). S'il les a déjà tous : le même œuf, avec un des six tiré comme au boss
NewYear.PetEgg = "YearGold"
NewYear.AllEgg = "YearMidnight"
NewYear.Shown = { "DawnRooster", "DiscoPanda", "RocketPorcupine" } -- sur la carte de cette récompense, le deuxième devant

-- Le panneau, à la place de celui des quêtes du jour ; Sign : hauteur du nom flottant
NewYear.Board = {
	Model = "NewYearBoard",
	X = -43,
	Z = 3.6,
	Yaw = 180,
	Height = 11.88,
	Sign = 13.6,
	SignColor = "#FFD45E",
}
-- Le chapeau de fête de Kitsu : posé entre ses oreilles, depuis le milieu de sa tête (parts de sa hauteur)
NewYear.Hat = { Model = "NewYearHat", Height = 2, Up = 0.1, Back = 0, Tilt = 8 }

NewYear.CheckSeconds = 1 -- avancement envoyé au client au plus une fois par seconde

return NewYear
