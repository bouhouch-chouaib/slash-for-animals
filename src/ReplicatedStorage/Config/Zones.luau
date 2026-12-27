--!strict
-- Zones du couloir-canyon (doc 05 §2, conversion Range → position : doc 02 §4.3).
-- Les noms affichés sont dans Shared/Strings (clé "Zone.<Id>").

export type Zone = {
	Id: string,
	Index: number,
	RangeRequired: number, -- seuil T[i] de la zone
	BaseIncome: number, -- revenu d'un animal de rang 0 ($/s)
	Open: boolean, -- on peut y lancer. Toutes ouvertes depuis le 14 déc. ; sans animaux à elle, Animals.forZone en prête
}

local Zones = {}

-- Découpage du couloir en studs
Zones.Layout = {
	-- Raccourci de moitié le 23 déc. (demande de Chouaib : les biomes suivants ne se voyaient pas assez). La place d'un
	-- joueur dans le couloir ne dépend que de sa Range (seuils ci-dessous) : un biome plus court ne se passe pas plus vite
	Head = 0, -- studs de Prairie en plus devant le hub. Aucun : les premières portes sont au bord de la ligne du lobby
	-- (demande de Chouaib). Plus près encore, elles sortiraient de l'écran du joueur sur la bande
	ZoneLength = 104, -- longueur d'une zone : 3 portes par côté (Config/World.Lane.CaveSpacing)
	EdgeMargin = 20, -- jamais collé au début d'une zone (le joueur retombe toujours dans son biome)
	UsableLength = 64, -- partie de la zone où la lame peut tomber
}

-- Seuils calés sur ceux de Snipe For Animals, par position dans la progression (12 déc., doc 09 §4) ;
-- zones 18 à 20 : pas d'équivalent chez eux, on continue en ×5. Zones 2 à 6 abaissées le 23 déc. (demande de Chouaib : un
-- début plus rapide ; un nouveau joueur sur deux partait avant la Savane), puis le 27 déc. : les trois premiers biomes
-- s'enchaînent (la Savane juste après la première amélioration du mannequin, 2 à 4 min chacun), puis chaque biome est un
-- peu plus long que le précédent. Rythme dans doc 05 §12. Ne jamais remonter un
-- seuil publié : un joueur perdrait un biome
Zones.List = {
	{ Id = "Meadow", Index = 1, RangeRequired = 0, BaseIncome = 1, Open = true },
	{ Id = "Savanna", Index = 2, RangeRequired = 50, BaseIncome = 30, Open = true },
	{ Id = "Jungle", Index = 3, RangeRequired = 400, BaseIncome = 900, Open = true },
	{ Id = "Desert", Index = 4, RangeRequired = 2_500, BaseIncome = 27_000, Open = true },
	{ Id = "Tundra", Index = 5, RangeRequired = 14_000, BaseIncome = 810_000, Open = true },
	{ Id = "Swamp", Index = 6, RangeRequired = 65_000, BaseIncome = 24e6, Open = true },
	{ Id = "Reef", Index = 7, RangeRequired = 400_000, BaseIncome = 730e6, Open = true },
	{ Id = "Volcano", Index = 8, RangeRequired = 2.5e6, BaseIncome = 22e9, Open = true },
	{ Id = "AncientRuins", Index = 9, RangeRequired = 10e6, BaseIncome = 650e9, Open = true },
	{ Id = "SkyPeaks", Index = 10, RangeRequired = 40e6, BaseIncome = 20e12, Open = true },
	{ Id = "ShadowRealm", Index = 11, RangeRequired = 200e6, BaseIncome = 590e12, Open = true },
	{ Id = "Cosmos", Index = 12, RangeRequired = 750e6, BaseIncome = 18e15, Open = true },
	{ Id = "Castle", Index = 13, RangeRequired = 3e9, BaseIncome = 540e15, Open = true },
	{ Id = "FeudalJapan", Index = 14, RangeRequired = 15e9, BaseIncome = 16e18, Open = true },
	{ Id = "PirateCove", Index = 15, RangeRequired = 75e9, BaseIncome = 480e18, Open = true },
	{ Id = "CandyKingdom", Index = 16, RangeRequired = 300e9, BaseIncome = 14e21, Open = true },
	{ Id = "DinoValley", Index = 17, RangeRequired = 2e12, BaseIncome = 430e21, Open = true },
	{ Id = "NeonCity", Index = 18, RangeRequired = 10e12, BaseIncome = 13e24, Open = true },
	{ Id = "Inferno", Index = 19, RangeRequired = 50e12, BaseIncome = 390e24, Open = true },
	{ Id = "Paradise", Index = 20, RangeRequired = 250e12, BaseIncome = 12e27, Open = true },
} :: { Zone }

Zones.ById = {} :: { [string]: Zone }
for _, zone in Zones.List do
	Zones.ById[zone.Id] = zone
end

-- Dernière zone jouable : le jeu plafonne la distance à la fin de celle-ci (doc 05 §2)
function Zones.lastPlayableIndex(): number
	local last = 1
	for _, zone in Zones.List do
		if zone.Open then
			last = zone.Index
		end
	end
	return last
end

return Zones
