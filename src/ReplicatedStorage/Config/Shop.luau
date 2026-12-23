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
	Also: string?, -- second bouton d'achat sur la même carte (lot x3 d'une baie ou d'un œuf de mutation)
}

export type Section = {
	Id: string,
	-- "Egg" (œuf vedette et ses animaux), "Mutation" (une carte par œuf de mutation), "Banner" (une carte pleine largeur), "Pass" (cartes larges), "Pack"
	-- (petites cartes) ou "Berry" (une carte par baie : l'offre x1, et son lot `Also` à côté)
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
		-- Œufs de mutation : les animaux du meilleur biome du joueur (Theme.Shop.MutationEgg)
		Id = "MutationEggs",
		Kind = "Mutation",
		Columns = 1, -- une ligne entière par œuf
		Color = "#5B2BD6",
		Icon = "Egg",
		Offers = {
			{ Id = "RainbowEgg1", Also = "RainbowEgg3" },
			{ Id = "DiamondEgg1", Also = "DiamondEgg3", Color = "#1F74E6" },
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
		-- Baies de chance (17 déc.) : à la place des dés. Une carte par baie, avec x1 et x3
		Id = "Berries",
		Kind = "Berry",
		Columns = 4,
		Color = "#4CC85A",
		Icon = "BerryGold",
		Offers = {
			{ Id = "BerryGold1", Also = "BerryGold3", Color = "#FFB300", Icon = "BerryGold" },
			{ Id = "BerryRainbow1", Also = "BerryRainbow3", Color = "#A24BFF", Icon = "BerryRainbow" },
			{ Id = "BerryDiamond1", Also = "BerryDiamond3", Color = "#2F9BFF", Icon = "BerryDiamond" },
			{ Id = "BerryMassive1", Also = "BerryMassive3", Color = "#FF6A2B", Icon = "BerryMassive" },
		},
	},
} :: { Section }

return Shop
