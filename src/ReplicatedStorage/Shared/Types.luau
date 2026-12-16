--!strict
-- Types partagés. Le schéma de sauvegarde suit doc 05 §10.

local QuestMath = require("./QuestMath")

export type AnimalRecord = {
	Id: string, -- Config/Animals
	Mutation: string, -- None, Silver, Gold, Ruby, Rainbow, Diamond
	Size: string, -- Normal, Big, Large, Huge, Massive, Gigantic, Colossal
	Placed: boolean,
	CaughtAt: number, -- os.time()
	OneIn: number, -- cote au moment de la capture
	Zone: string?, -- animal d'événement : biome de la capture, qui fixe son revenu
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
	Quests: QuestMath.State,
	FreeChest: { Steps: { [string]: boolean }, Opened: boolean },
	TutorialStep: number,
	Stats: { Caught: number, BestOneIn: number, TotalEarned: number, Exceptional: number, Rebounds: number },
	Settings: { TargetRange: number, PreferredMode: string, Music: boolean, Sfx: boolean, SmallAnimals: boolean },
}

export type Service = {
	Init: (self: any) -> (),
	Start: (self: any) -> (),
}

return {}
