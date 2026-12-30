--!strict
-- Couleurs et durées des coups (doc 07 §C1). Chaque lame a sa palette : A, sa couleur ; B, celle de l'étoile
-- d'impact, claire, qui la contredit ; Paper, un blanc teinté ; Ink, son sombre, qui ne sert jamais au contact.
-- Aucun rouge ni rose vif : Roblox les compte comme du sang (Tests/ThrowTest). Les formes : Config/Strikes.

export type Palette = { [string]: string }

local Impacts = {}

-- Dessins géométriques blancs, teintés à l'usage : l'étoile et les traits du total des rouleaux (ReelShow), les
-- fissures sous un coup d'entraînement (WeaponFx)
Impacts.Textures = {
	Burst = "rbxassetid://77402321716711",
	Focus = "rbxassetid://79038436957296",
	Cracks = "rbxassetid://96272519394149",
} :: { [string]: string }

-- Durée de chaque image d'impact (s). Le monde est figé derrière (Config/Strikes.Hits)
Impacts.Seconds = {
	Loose = 0.16, -- la lame quitte la main
	Blast = 0.24, -- l'œuf, juste avant qu'il explose
	Smite = 0.42, -- la lame géante s'abat du ciel (Ailes du Paradis)
	Apex = 0.62, -- palier 5 : la lame géante tombe sur l'animal (Config/Apex)
} :: { [string]: number }

Impacts.PlateHold = 0.055 -- chaque dessin de l'impact du total (rouleaux de chance)

Impacts.Blades = {
	PocketKnife = { Ink = "#12204A", Paper = "#FFF3DC", A = "#3E8BFF", B = "#FFB02E" },
	HunterKnife = { Ink = "#2B1220", Paper = "#FFF0D6", A = "#FFB03D", B = "#35D8CF" },
	LumberHatchet = { Ink = "#2A1810", Paper = "#FFEBD0", A = "#FF9F2E", B = "#FFD23F" },
	BushMachete = { Ink = "#06281E", Paper = "#F4FFD9", A = "#16B866", B = "#FFD23F" },
	DojoBokken = { Ink = "#2A1038", Paper = "#FFF1E6", A = "#FFA8D0", B = "#B96BFF" },
	ShadowKunai = { Ink = "#12072E", Paper = "#EBDCFF", A = "#8A3FFC", B = "#4FD8FF" },
	RidgeKukri = { Ink = "#2E120C", Paper = "#FFF0C9", A = "#FFA52E", B = "#A6E84A" },
	SilverWakizashi = { Ink = "#0B1B3E", Paper = "#F1FAFF", A = "#4FA8FF", B = "#FFD84A" },
	EmberFang = { Ink = "#2A1207", Paper = "#FFF2A8", A = "#FF9F1C", B = "#FFD23F" },
	NorthAxe = { Ink = "#0B2450", Paper = "#F0FBFF", A = "#6FD0FF", B = "#4F9BFF" },
	TideEdge = { Ink = "#06204C", Paper = "#EAFBFF", A = "#2E9BFF", B = "#12D6C0" },
	LunarSickle = { Ink = "#0E1440", Paper = "#FFF6D0", A = "#8FA8FF", B = "#A07BFF" },
	IronCleaver = { Ink = "#221A22", Paper = "#FFE9C8", A = "#FFA52E", B = "#6FC3FF" },
	TitanCleaver = { Ink = "#12082A", Paper = "#F0E3FF", A = "#9B3DFF", B = "#FFB02E" },
	ThunderRail = { Ink = "#140F3C", Paper = "#F4FFFF", A = "#35D6FF", B = "#FFE14D" },
	ColossusAxe = { Ink = "#2E1A10", Paper = "#FFF4D6", A = "#FFB02E", B = "#3FD8C4" },
	VolcanoSplitter = { Ink = "#1C0A1E", Paper = "#FFEFA0", A = "#FF9F1C", B = "#FFE14D" },
	SpectralScythe = { Ink = "#170A3C", Paper = "#E6FFEF", A = "#5CF5A0", B = "#8A3FFC" },
	FrostEmberTwins = { Ink = "#1A1038", Paper = "#FFF8E6", A = "#FFA52E", B = "#3FB6FF" },
	WindFangs = { Ink = "#063A3C", Paper = "#F2FFFB", A = "#3FE0B8", B = "#FFD23F" },
	PrismBlade = { Ink = "#1E1250", Paper = "#FFFDF2", A = "#C46BFF", B = "#FFE14D", C = "#35C8FF" },
	VoidRender = { Ink = "#0A0420", Paper = "#F0DCFF", A = "#7A2BFF", B = "#5BC8FF" },
	Starforged = { Ink = "#120B3E", Paper = "#FFF6E0", A = "#8A4BFF", B = "#FFB52E", C = "#4FD8FF" },
	EclipseAxe = { Ink = "#1A0616", Paper = "#FFEBC2", A = "#FFA52E", B = "#A866FF" },
	GrandFinale = { Ink = "#0C1650", Paper = "#FFF8E0", A = "#FFC02E", B = "#4FD8FF", C = "#A874FF" },
	ElderWyrmFang = { Ink = "#4A2A0C", Paper = "#FFFCEE", A = "#FFC93A", B = "#B9A8F0" },
} :: { [string]: { [string]: string } }

-- Éclosion de l'œuf : les couleurs de la mutation, ou de la rareté. `hexes` : une ou plusieurs couleurs
function Impacts.hatch(hexes: { string }): Palette
	return { Paper = "#FFF8EC", A = hexes[math.min(2, #hexes)], B = hexes[1] }
end

return Impacts
