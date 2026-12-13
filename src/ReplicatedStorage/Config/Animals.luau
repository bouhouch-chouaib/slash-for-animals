--!strict
-- Animaux de la V0 et du Désert (doc 05 §3). Le Désert (zone 4) reste fermé tant que la V0 n'est pas
-- finie : ses animaux sont là pour l'Index et pour être préparés un par un. Revenu = revenu de base de la zone × multiplicateur du rang,
-- gardé en valeur exacte ici pour pouvoir régler une espèce à la main après les playtests.
-- Les noms affichés sont dans Shared/Strings (clé "Animal.<Id>").

export type Animal = {
	Id: string,
	Zone: string,
	Rank: number, -- 0 = le plus commun, 7 = le plus rare
	Rarity: string, -- Common, Uncommon, Rare, Epic, Legendary, Mythic
	Income: number, -- $/s avant mutation et taille
	-- Hauteur en jeu × ce facteur (1 par défaut) : pour une espèce dont la hauteur compte un accessoire
	-- au-dessus d'elle, comme la branche du Paresseux
	HeightScale: number?,
}

local Animals = {}

Animals.List = {
	-- Prairie
	{ Id = "Chick", Zone = "Meadow", Rank = 0, Rarity = "Common", Income = 1 },
	{ Id = "Bunny", Zone = "Meadow", Rank = 1, Rarity = "Common", Income = 1.5 },
	{ Id = "Frog", Zone = "Meadow", Rank = 2, Rarity = "Common", Income = 2.2 },
	{ Id = "Sheep", Zone = "Meadow", Rank = 3, Rarity = "Uncommon", Income = 3.3 },
	{ Id = "Pig", Zone = "Meadow", Rank = 4, Rarity = "Uncommon", Income = 5 },
	{ Id = "Fox", Zone = "Meadow", Rank = 5, Rarity = "Rare", Income = 7.5 },
	{ Id = "Pony", Zone = "Meadow", Rank = 6, Rarity = "Epic", Income = 11 },
	{ Id = "GladeStag", Zone = "Meadow", Rank = 7, Rarity = "Legendary", Income = 17 },

	-- Savane
	{ Id = "Meerkat", Zone = "Savanna", Rank = 0, Rarity = "Common", Income = 30 },
	{ Id = "Warthog", Zone = "Savanna", Rank = 1, Rarity = "Common", Income = 45 },
	{ Id = "Zebra", Zone = "Savanna", Rank = 2, Rarity = "Uncommon", Income = 66 },
	{ Id = "Ostrich", Zone = "Savanna", Rank = 3, Rarity = "Uncommon", Income = 99 },
	{ Id = "Giraffe", Zone = "Savanna", Rank = 4, Rarity = "Rare", Income = 150 },
	{ Id = "Rhino", Zone = "Savanna", Rank = 5, Rarity = "Rare", Income = 225 },
	{ Id = "Elephant", Zone = "Savanna", Rank = 6, Rarity = "Epic", Income = 330 },
	{ Id = "SolarLion", Zone = "Savanna", Rank = 7, Rarity = "Legendary", Income = 510 },

	-- Jungle
	{ Id = "DartFrog", Zone = "Jungle", Rank = 0, Rarity = "Uncommon", Income = 900 },
	{ Id = "Toucan", Zone = "Jungle", Rank = 1, Rarity = "Uncommon", Income = 1_350 },
	{ Id = "Sloth", Zone = "Jungle", Rank = 2, Rarity = "Rare", Income = 1_980, HeightScale = 1.2 },
	{ Id = "Monkey", Zone = "Jungle", Rank = 3, Rarity = "Rare", Income = 2_970 },
	{ Id = "Tapir", Zone = "Jungle", Rank = 4, Rarity = "Epic", Income = 4_500 },
	{ Id = "NightPanther", Zone = "Jungle", Rank = 5, Rarity = "Epic", Income = 6_750 },
	{ Id = "Tiger", Zone = "Jungle", Rank = 6, Rarity = "Legendary", Income = 9_900 },
	{ Id = "JadeGorilla", Zone = "Jungle", Rank = 7, Rarity = "Mythic", Income = 15_300 },

	-- Désert (hors V0)
	{ Id = "Jerboa", Zone = "Desert", Rank = 0, Rarity = "Uncommon", Income = 27_000 },
	{ Id = "Fennec", Zone = "Desert", Rank = 1, Rarity = "Rare", Income = 40_500 },
	{ Id = "FrilledLizard", Zone = "Desert", Rank = 2, Rarity = "Rare", Income = 59_400 },
	{ Id = "DesertTortoise", Zone = "Desert", Rank = 3, Rarity = "Epic", Income = 89_100 },
	{ Id = "Dromedary", Zone = "Desert", Rank = 4, Rarity = "Epic", Income = 135_000 },
	{ Id = "Rattlesnake", Zone = "Desert", Rank = 5, Rarity = "Legendary", Income = 202_500 },
	{ Id = "MummyCat", Zone = "Desert", Rank = 6, Rarity = "Legendary", Income = 297_000 },
	{ Id = "AmberScorpion", Zone = "Desert", Rank = 7, Rarity = "Mythic", Income = 459_000 },
} :: { Animal }

Animals.ById = {} :: { [string]: Animal }
Animals.ByZone = {} :: { [string]: { Animal } }
for _, animal in Animals.List do
	Animals.ById[animal.Id] = animal
	local list = Animals.ByZone[animal.Zone]
	if not list then
		list = {}
		Animals.ByZone[animal.Zone] = list
	end
	table.insert(list, animal)
end
for _, list in Animals.ByZone do
	table.sort(list, function(a, b)
		return a.Rank < b.Rank
	end)
end

return Animals
