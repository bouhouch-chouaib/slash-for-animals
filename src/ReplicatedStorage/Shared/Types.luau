--!strict
-- Types partagés. Le schéma de sauvegarde suit doc 05 §10.

local BossMath = require("./BossMath")
local DailyMath = require("./DailyMath")
local NewYearMath = require("./NewYearMath")
local QuestMath = require("./QuestMath")
local RollMath = require("./RollMath")

export type AnimalRecord = {
	Id: string, -- Config/Animals
	Mutation: string, -- None, Silver, Gold, Ruby, Rainbow, Diamond
	Size: string, -- Normal, Big, Large, Huge, Massive, Gigantic, Colossal
	Placed: boolean,
	CaughtAt: number, -- os.time()
	OneIn: number, -- cote au moment de la capture
	Zone: string?, -- animal d'événement : biome de la capture, qui fixe son revenu
	Candy: boolean?, -- passé dans la machine du pôle Nord (Config/CandyMachine)
}

export type PlayerData = {
	Cash: number,
	Range: number,
	TotalRangeTrained: number,
	BladeOwned: { string },
	BladeEquipped: string,
	ExtraDice: { Gold: number, Rainbow: number, Void: number, Glitch: number },
	DummyLevel: number, -- 0 = pas encore de mannequin
	PlotSlots: number, -- animaux posés au plus
	Animals: { [string]: AnimalRecord }, -- uid → animal
	NextAnimalUid: number,
	Index: { [string]: boolean }, -- espèces déjà capturées
	TrailsUnlocked: { [string]: boolean },
	TrailEquipped: string, -- "" = aucune (ProfileStore ne garde pas les nil)
	LuckySlash: number,
	Pity: RollMath.Debts, -- malchance en cours (Config/Rolls.Pity)
	Berries: { [string]: number }, -- baies de chance en stock (Config/Berries)
	-- Event de saison (GiftService) : Id de l'event, sucres d'orge, animaux trouvés dans les cadeaux, paliers de la quête
	-- déjà réclamés ; Pass et Taken : dernier passage du traîneau et cadeaux déjà pris
	Season: {
		Id: string,
		Candy: number,
		Found: { [string]: boolean },
		Claimed: number,
		Pass: number,
		Taken: { string },
	},
	BerryActive: { Mutation: string, Size: string }, -- baies mangées, pour la prochaine capture ("" : aucune)
	Quests: QuestMath.State,
	Daily: DailyMath.State,
	Boss: BossMath.Save, -- boss du Nouvel An (BossService)
	NewYear: NewYearMath.Save, -- résolutions 2027 (NewYearQuestService)
	BaseEgg: { ReadyAt: number }, -- œuf du jour (DailyService) : jamais prêt avant cette heure (os.time)
	FreeChest: { Steps: { [string]: boolean }, Opened: boolean },
	Reminders: { [string]: boolean }, -- rendez-vous dont la récompense de rappel est prise (SeasonMath.next)
	TutorialStep: number,
	Onboarding: number, -- dernière étape d'accueil mesurée (MetricsService) ; 0 : jamais mesuré
	-- SeenAt : os.time() de la dernière présence (0 : jamais) ; Cash, Seconds, Capped : gain hors ligne à encaisser
	Offline: { SeenAt: number, Cash: number, Seconds: number, Capped: boolean },
	-- Achats Robux (MonetizationService). Receipts : derniers reçus livrés ; Intents : à quoi sert l'achat demandé, le
	-- temps du paiement ; Credits : achats payés qui n'ont pas pu servir, à réutiliser ; Passes : passes reçus en cadeau
	Receipts: { string },
	Intents: { [string]: any },
	Credits: { [string]: number },
	Passes: { [string]: boolean },
	RangeBoost: number, -- x2 Range : secondes de jeu restantes
	Ticket: number, -- tickets du prochain biome pas encore utilisés
	TicketZones: { [string]: boolean }, -- biomes dont le ticket est déjà pris
	Lure: { Id: string, Zone: string }, -- appât : espèce de la prochaine prise ("" : aucun)
	Starter: { Since: number, Bought: boolean }, -- pack de départ : os.time() où il est apparu (0 : pas encore)
	Stats: { Caught: number, BestOneIn: number, TotalEarned: number, Exceptional: number, Rebounds: number },
	Settings: { TargetRange: number, PreferredMode: string, Music: boolean, Sfx: boolean, SmallAnimals: boolean },
}

export type Service = {
	Init: (self: any) -> (),
	Start: (self: any) -> (),
}

return {}
