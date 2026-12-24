--!strict
-- Traînées de récompense de l'Index (doc 02 §13, doc 05 §11) : une par biome, gagnée quand toutes ses espèces sont
-- capturées. Bonus permanent, une fois sur deux en argent ou en Range, de +2 % à +18 %. Noms dans Shared/Strings
-- (clé "Trail.<biome>"), images dans Config/Icons (Sheets.Trails).
-- Le bonus compte dès que la traînée est gagnée (TrailMath) ; l'équiper ne change que l'apparence (Config/TrailLooks).

export type Stat = "Cash" | "Range"
export type Trail = { Zone: string, Stat: Stat, Bonus: number }

local Trails = {}

-- Un biome dont les animaux arrivent par lots ne donne rien tant qu'il n'a pas toutes ses espèces
Trails.SpeciesNeeded = 8

Trails.List = {
	{ Zone = "Meadow", Stat = "Cash", Bonus = 0.02 },
	{ Zone = "Savanna", Stat = "Range", Bonus = 0.02 },
	{ Zone = "Jungle", Stat = "Cash", Bonus = 0.04 },
	{ Zone = "Desert", Stat = "Range", Bonus = 0.04 },
	{ Zone = "Tundra", Stat = "Cash", Bonus = 0.06 },
	{ Zone = "Swamp", Stat = "Range", Bonus = 0.06 },
	{ Zone = "Reef", Stat = "Cash", Bonus = 0.08 },
	{ Zone = "Volcano", Stat = "Range", Bonus = 0.08 },
	{ Zone = "AncientRuins", Stat = "Cash", Bonus = 0.1 },
	{ Zone = "SkyPeaks", Stat = "Range", Bonus = 0.1 },
	{ Zone = "ShadowRealm", Stat = "Cash", Bonus = 0.12 },
	{ Zone = "Cosmos", Stat = "Range", Bonus = 0.12 },
	{ Zone = "Castle", Stat = "Cash", Bonus = 0.14 },
	{ Zone = "FeudalJapan", Stat = "Range", Bonus = 0.14 },
	{ Zone = "PirateCove", Stat = "Cash", Bonus = 0.15 },
	{ Zone = "CandyKingdom", Stat = "Range", Bonus = 0.15 },
	{ Zone = "DinoValley", Stat = "Cash", Bonus = 0.16 },
	{ Zone = "NeonCity", Stat = "Range", Bonus = 0.16 },
	{ Zone = "Inferno", Stat = "Cash", Bonus = 0.18 },
	{ Zone = "Paradise", Stat = "Range", Bonus = 0.18 },
} :: { Trail }

Trails.ByZone = {} :: { [string]: Trail }
for _, trail in Trails.List do
	Trails.ByZone[trail.Zone] = trail
end

-- Traînées d'event (doc 13 §5), données par la quête du Père Noël (Config/SeasonQuest) : gardées pour toujours, sans
-- bonus. Image : "Trail<nom>" dans Config/Icons
Trails.Seasonal = { "Christmas" }

function Trails.exists(id: string): boolean
	return Trails.ByZone[id] ~= nil or table.find(Trails.Seasonal, id) ~= nil
end

return Trails
