--!strict
-- Données d'un nouveau joueur (doc 05 §10). ProfileStore:Reconcile() ajoute les clés manquantes
-- aux anciens profils, donc ajouter une clé ici suffit pour la créer chez tout le monde.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Blades = require(ReplicatedStorage.Config.Blades)
local Daily = require(ReplicatedStorage.Config.Daily)
local Plot = require(ReplicatedStorage.Config.Plot)
local Types = require(ReplicatedStorage.Shared.Types)

local template: Types.PlayerData = {
	Cash = Plot.StartCash,
	Range = 0,
	TotalRangeTrained = 0,
	BladeOwned = { Blades.StartBlade },
	BladeEquipped = Blades.StartBlade,
	ExtraDice = { Gold = 0, Rainbow = 0, Void = 0, Glitch = 0 },
	DummyLevel = 0,
	PlotSlots = Plot.StartSlots,
	Animals = {},
	NextAnimalUid = 1,
	Index = {},
	TrailsUnlocked = {},
	TrailEquipped = "",
	LuckySlash = 0,
	Pity = { Mutation = 0, Size = 0, Species = 0 }, -- malchance en cours (Config/Rolls.Pity)
	-- Baies de chance (Config/Berries) : stock, et celles mangées qui attendent la prochaine capture ("" : aucune)
	Berries = { Gold = 0, Rainbow = 0, Diamond = 0, Massive = 0 },
	BerryActive = { Mutation = "", Size = "" },
	Season = { Id = "", Candy = 0, Found = {}, Claimed = 0, Pass = 0, Taken = {} }, -- event de saison (GiftService)
	-- Quêtes du jour : Day = 0, jamais tirées (QuestService les tire à l'arrivée)
	Quests = { Day = 0, Finished = 0, Claimed = { false, false, false, false }, List = {}, Last = {}, Swaps = 0 },
	-- Flamme du jour : Day = 0, jamais allumée (DailyService). Son œuf n'est jamais prêt avant BaseEgg.ReadyAt
	-- Freeze : plein dès le départ, anciens joueurs compris
	Daily = { Day = 0, Streak = 0, Best = 0, Freeze = Daily.FreezeDays },
	BaseEgg = { ReadyAt = 0 },
	Boss = { Day = 0, Big = 0, Wins = 0, Given = {} }, -- boss du Nouvel An (BossService) ; Given : ses animaux garantis déjà donnés
	NewYear = { Counts = {}, Claimed = 0 }, -- résolutions 2027 (NewYearQuestService)
	FreeChest = { Steps = { Like = false, Invite = false }, Opened = false },
	Reminders = {}, -- récompenses du panneau de rappel déjà prises (ReminderService)
	TutorialStep = 1,
	Onboarding = 0,
	-- Revenu hors ligne (OfflineService). SeenAt : dernière présence ; le reste : gain pas encore encaissé
	Offline = { SeenAt = 0, Cash = 0, Seconds = 0, Capped = false },
	-- Achats Robux (MonetizationService), voir Types.PlayerData
	Receipts = {},
	Intents = {},
	Credits = {},
	Passes = {},
	RangeBoost = 0,
	Ticket = 0,
	TicketZones = {},
	Lure = { Id = "", Zone = "" },
	Starter = { Since = 0, Bought = false },
	Stats = { Caught = 0, BestOneIn = 0, TotalEarned = 0, Exceptional = 0, Rebounds = 0 },
	-- TargetRange : Range visée (curseur « Distance visée »), 0 = toute sa Range
	Settings = { TargetRange = 0, PreferredMode = "Throw", Music = true, Sfx = true, SmallAnimals = false },
}

return template
