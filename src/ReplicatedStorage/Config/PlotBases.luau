--!strict
-- Couleurs des bases, niveau par niveau (doc 03 §5). Modèles : Builders/WorldBuilder/PlotBases.
-- Places et prix : Config/Plot.Levels. Chaque niveau se reconnaît de loin : matière, hauteur et portail différents.

local PlotBases = {}

PlotBases.Colors = {
	-- 2 · Ranch : gros bois brun-roux, bottes de paille, lanternes
	Ranch = {
		Post = "#7A3F1D",
		Dark = "#4E2711",
		Rail = "#E0A95A",
		Brace = "#A9602C",
		Stone = "#AEB4BF",
		Hay = "#F2C53D",
		HayDark = "#C98F1E",
		Iron = "#2B2F3A",
		Glow = "#FFD65C",
		Emblem = "#FFF3D6",
	},
	-- 3 · Manoir : remparts de pierre, tours à toit bleu, bannières
	Manor = {
		Stones = { "#A3ABB8", "#8E97A6", "#B7BECA" },
		Base = "#697283",
		Cap = "#C9CFDA",
		Roof = "#2F6FE0",
		RoofDark = "#1F4FB0",
		Banner = "#2F6FE0",
		Gold = "#FFC93C",
		Leaf = "#3DB526",
		LeafDark = "#2A9316",
		Iron = "#2B2F3A",
	},
	-- 4 · Palais : marbre blanc, balustres dorés, dômes, tapis rouge
	Palace = {
		Marble = "#F4F1EA",
		MarbleDark = "#D9D2C4",
		Gold = "#FFC22E",
		GoldDark = "#DB8F12",
		Red = "#E0263C",
		RedDark = "#A8152A",
		Gem = "#3FE0FF",
	},
	-- 5 · Céleste : pierre de nuit, cristaux, portail de lune, étoiles
	Celestial = {
		Night = "#3B3796",
		NightDark = "#28256E",
		Violet = "#6C4BE0",
		Crystals = { "#4FE3FF", "#9B7BFF", "#FF8BE6" },
		Gold = "#FFD65C",
		Star = "#FFF3B0",
	},
}

return PlotBases
