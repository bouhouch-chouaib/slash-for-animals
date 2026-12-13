--!strict
-- Zones du couloir-canyon (doc 05 §2, conversion Range → position : doc 02 §4.3).
-- Les noms affichés sont dans Shared/Strings (clé "Zone.<Id>").

export type Zone = {
	Id: string,
	Index: number,
	RangeRequired: number, -- seuil T[i] de la zone
	BaseIncome: number, -- revenu d'un animal de rang 0 ($/s)
	V0: boolean, -- zone jouable dans la vertical slice
}

local Zones = {}

-- Découpage du couloir en studs
Zones.Layout = {
	ZoneLength = 200, -- longueur d'une zone : 3 grottes par côté (Config/World.Lane.CaveSpacing)
	EdgeMargin = 40, -- jamais collé au début d'une zone (les 7 animaux du Sniper doivent tenir autour)
	UsableLength = 120, -- partie de la zone où la lame peut tomber
}

-- Seuils calés sur ceux de Snipe For Animals, par position dans la progression (12 déc., doc 09 §4) ;
-- zones 18 à 20 : pas d'équivalent chez eux, on continue en ×5
Zones.List = {
	{ Id = "Meadow", Index = 1, RangeRequired = 0, BaseIncome = 1, V0 = true },
	{ Id = "Savanna", Index = 2, RangeRequired = 750, BaseIncome = 30, V0 = true },
	{ Id = "Jungle", Index = 3, RangeRequired = 3_000, BaseIncome = 900, V0 = true },
	{ Id = "Desert", Index = 4, RangeRequired = 15_000, BaseIncome = 27_000, V0 = false },
	{ Id = "Tundra", Index = 5, RangeRequired = 50_000, BaseIncome = 810_000, V0 = false },
	{ Id = "Swamp", Index = 6, RangeRequired = 200_000, BaseIncome = 24e6, V0 = false },
	{ Id = "Reef", Index = 7, RangeRequired = 750_000, BaseIncome = 730e6, V0 = false },
	{ Id = "Volcano", Index = 8, RangeRequired = 2.5e6, BaseIncome = 22e9, V0 = false },
	{ Id = "AncientRuins", Index = 9, RangeRequired = 10e6, BaseIncome = 650e9, V0 = false },
	{ Id = "SkyPeaks", Index = 10, RangeRequired = 40e6, BaseIncome = 20e12, V0 = false },
	{ Id = "ShadowRealm", Index = 11, RangeRequired = 200e6, BaseIncome = 590e12, V0 = false },
	{ Id = "Cosmos", Index = 12, RangeRequired = 750e6, BaseIncome = 18e15, V0 = false },
	{ Id = "Castle", Index = 13, RangeRequired = 3e9, BaseIncome = 540e15, V0 = false },
	{ Id = "FeudalJapan", Index = 14, RangeRequired = 15e9, BaseIncome = 16e18, V0 = false },
	{ Id = "PirateCove", Index = 15, RangeRequired = 75e9, BaseIncome = 480e18, V0 = false },
	{ Id = "CandyKingdom", Index = 16, RangeRequired = 300e9, BaseIncome = 14e21, V0 = false },
	{ Id = "DinoValley", Index = 17, RangeRequired = 2e12, BaseIncome = 430e21, V0 = false },
	{ Id = "NeonCity", Index = 18, RangeRequired = 10e12, BaseIncome = 13e24, V0 = false },
	{ Id = "Inferno", Index = 19, RangeRequired = 50e12, BaseIncome = 390e24, V0 = false },
	{ Id = "Paradise", Index = 20, RangeRequired = 250e12, BaseIncome = 12e27, V0 = false },
} :: { Zone }

Zones.ById = {} :: { [string]: Zone }
for _, zone in Zones.List do
	Zones.ById[zone.Id] = zone
end

-- Dernière zone jouable : le jeu plafonne la distance à la fin de celle-ci (doc 05 §2)
function Zones.lastPlayableIndex(): number
	local last = 1
	for _, zone in Zones.List do
		if zone.V0 then
			last = zone.Index
		end
	end
	return last
end

return Zones
