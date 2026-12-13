--!strict
-- Boutique Robux (doc 05 §9, doc 04 §4.2) : offres et prix affichés, dans l'ordre du menu.
-- VENTE FERMÉE : aucun produit n'existe encore côté Roblox. Avant de passer `Open` à true, il faut
-- créer les produits, mettre leurs ids ici et écrire MonetizationService (ProcessReceipt), sinon un
-- joueur paierait sans rien recevoir.

local Shop = {}

Shop.Open = false

export type Offer = {
	Id: string,
	Robux: number,
	Count: number?, -- Lucky Slash : nombre dans le lot
	Minutes: number?, -- argent : minutes du revenu actuel
	Share: number?, -- Range : part du seuil du prochain biome
	Color: string?, -- fond de la carte (défaut : celui de la section)
	Icon: string?, -- défaut : celle de la section
	Tint: { string }?, -- dégradé posé sur l'icône
	IconScale: number?, -- les gros lots ont une plus grosse icône
	Tag: string?, -- clé Strings d'un autocollant (« BEST VALUE! »)
}

export type Section = {
	Id: string,
	Kind: string, -- "Banner" (une carte pleine largeur), "Pass" (cartes larges) ou "Pack" (petites cartes)
	Columns: number,
	Color: string,
	Icon: string,
	Offers: { Offer },
}

Shop.CashMinimum = 50_000 -- un lot d'argent ne donne jamais moins

Shop.Sections = {
	{
		Id = "LuckySlash",
		Kind = "Banner",
		Columns = 1,
		Color = "#8A3FFC",
		Icon = "Clover",
		Offers = {
			{ Id = "LuckySlash1", Robux = 15, Count = 1 },
			{ Id = "LuckySlash3", Robux = 39, Count = 3 },
			{ Id = "LuckySlash10", Robux = 119, Count = 10 },
		},
	},
	{
		Id = "Passes",
		Kind = "Pass",
		Columns = 2,
		Color = "#FFC21A",
		Icon = "GoldCash",
		Offers = {
			{ Id = "PassCash", Robux = 99 },
			{ Id = "PassRange", Robux = 149, Color = "#2F9BFF", Icon = "GoldRange" },
		},
	},
	{
		Id = "Cash",
		Kind = "Pack",
		Columns = 4,
		Color = "#2F9BFF",
		Icon = "Cash",
		Offers = {
			{ Id = "CashS", Robux = 24, Minutes = 10, IconScale = 0.7 },
			{ Id = "CashM", Robux = 59, Minutes = 50, IconScale = 0.82 },
			{ Id = "CashL", Robux = 79, Minutes = 120, IconScale = 0.92, Tag = "Shop.GoodValue" },
			{ Id = "CashXL", Robux = 199, Minutes = 400, Color = "#FFC21A", Icon = "GoldCash", Tag = "Shop.BestValue" },
		},
	},
	{
		Id = "Range",
		Kind = "Pack",
		Columns = 3,
		Color = "#2F9BFF",
		Icon = "Range",
		Offers = {
			{ Id = "RangeS", Robux = 39, Share = 0.2, IconScale = 0.75 },
			{ Id = "RangeM", Robux = 99, Share = 0.5, IconScale = 0.88 },
			{ Id = "RangeL", Robux = 179, Share = 1, Color = "#FFC21A", Icon = "GoldRange", Tag = "Shop.BestValue" },
		},
	},
	{
		Id = "Dice",
		Kind = "Pack",
		Columns = 4,
		Color = "#8A3FFC",
		Icon = "Dice",
		Offers = {
			{ Id = "DiceGold", Robux = 29, Color = "#FF6A2B", Icon = "GoldDice" },
			{
				Id = "DiceRainbow",
				Robux = 69,
				Color = "#2F9BFF",
				Tint = { "#FF3B4E", "#FFD23F", "#4CE05A", "#2E9BFF", "#A24BFF" },
			},
			{ Id = "DiceVoid", Robux = 299, Tint = { "#C17DFF", "#5B2BFF" } },
			{ Id = "DiceGlitch", Robux = 499, Color = "#FF2E7A", Tint = { "#7FE3FF", "#FF7BD5" } },
		},
	},
} :: { Section }

return Shop
