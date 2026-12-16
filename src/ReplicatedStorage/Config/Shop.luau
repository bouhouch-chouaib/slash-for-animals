--!strict
-- Boutique Robux (doc 04 §4.2) : ce qu'elle montre, dans l'ordre du menu. Prix, effets et identifiants Roblox :
-- Config/Products, par le même Id.

local Shop = {}

export type Offer = {
	Id: string, -- Config/Products
	Color: string?, -- fond de la carte (défaut : celui de la section)
	Icon: string?, -- défaut : celle de la section
	Tint: { string }?, -- dégradé posé sur l'icône
	IconScale: number?, -- les gros lots ont une plus grosse icône
	Tag: string?, -- clé Strings d'un autocollant (« BEST VALUE! »)
}

export type Section = {
	Id: string,
	-- "Egg" (œuf vedette et ses animaux), "Banner" (une carte pleine largeur), "Pass" (cartes larges) ou "Pack"
	-- (petites cartes)
	Kind: string,
	Columns: number,
	Color: string,
	Icon: string,
	Offers: { Offer },
}

Shop.Sections = {
	{
		Id = "BladeEgg",
		Kind = "Egg",
		Columns = 1,
		Color = "#3C4762",
		Icon = "Egg",
		Offers = {
			{ Id = "BladeEgg1" },
			{ Id = "BladeEgg3" },
			{ Id = "BladeEgg10" },
		},
	},
	{
		Id = "LuckySlash",
		Kind = "Banner",
		Columns = 1,
		Color = "#8A3FFC",
		Icon = "Clover",
		Offers = {
			{ Id = "LuckySlash1" },
			{ Id = "LuckySlash3" },
			{ Id = "LuckySlash10" },
		},
	},
	{
		Id = "Passes",
		Kind = "Pass",
		Columns = 2,
		Color = "#FFC21A",
		Icon = "GoldCash",
		Offers = {
			{ Id = "PassCash" },
			{ Id = "PassRange", Color = "#2F9BFF", Icon = "GoldRange" },
		},
	},
	{
		Id = "Cash",
		Kind = "Pack",
		Columns = 4,
		Color = "#2F9BFF",
		Icon = "Cash",
		Offers = {
			{ Id = "CashS", IconScale = 0.7 },
			{ Id = "CashM", IconScale = 0.82 },
			{ Id = "CashL", IconScale = 0.92, Tag = "Shop.GoodValue" },
			{ Id = "CashXL", Color = "#FFC21A", Icon = "GoldCash", Tag = "Shop.BestValue" },
		},
	},
	{
		Id = "Range",
		Kind = "Pack",
		Columns = 3,
		Color = "#2F9BFF",
		Icon = "Range",
		Offers = {
			{ Id = "RangeS", IconScale = 0.75 },
			{ Id = "RangeM", IconScale = 0.88 },
			{ Id = "RangeL", Color = "#FFC21A", Icon = "GoldRange", Tag = "Shop.BestValue" },
		},
	},
	{
		-- Les dés Void et Glitch ne se vendent pas encore : trop peu d'effet pour leur prix
		Id = "Dice",
		Kind = "Pack",
		Columns = 2,
		Color = "#8A3FFC",
		Icon = "Dice",
		Offers = {
			{ Id = "DiceGold", Color = "#FF6A2B", Icon = "GoldDice" },
			{
				Id = "DiceRainbow",
				Color = "#2F9BFF",
				Tint = { "#FF3B4E", "#FFD23F", "#4CE05A", "#2E9BFF", "#A24BFF" },
			},
		},
	},
} :: { Section }

return Shop
