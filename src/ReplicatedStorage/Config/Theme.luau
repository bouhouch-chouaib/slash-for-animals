--!strict
-- Fondations de l'UI (doc 04 §1, §2, §6 ; palette doc 03 §2). Lu par UIKit et les contrôleurs.
-- Uniquement des couleurs de la palette du doc 03 : en ajouter une ici exige de l'ajouter d'abord au doc.

local Theme = {}

Theme.Colors = {
	Ink = "#0B0E1A", -- contours, fonds sombres
	WarmWhite = "#FFF8EC", -- textes
	Slash = "#FF6A2B", -- accent signature
	Energy = "#FFD23F", -- accent secondaire, gains dorés
	Cash = "#3BE36B",
	Range = "#FF4D6D",
	PanelBody = "#161B2E",
	Bubble = "#8A3FFC", -- bulle x2, popups de déblocage
	Close = "#FF3B4E",
}

-- Variantes de bouton (doc 04 §2) : fond et couleur du texte
Theme.Buttons = {
	buy = { Fill = "#2BD94A", Text = "#FFF8EC" },
	locked = { Fill = "#FF4040", Text = "#FFF8EC" },
	equipped = { Fill = "#2F9BFF", Text = "#FFF8EC" },
	equip = { Fill = "#F2F4F8", Text = "#0B0E1A" },
	primary = { Fill = "#FF6A2B", Text = "#FFF8EC" },
	danger = { Fill = "#FF3B4E", Text = "#FFF8EC" },
	idle = { Fill = "#4A4E60", Text = "#FFF8EC" }, -- tuile non choisie (gris encre)
} :: { [string]: { Fill: string, Text: string } }

-- Couleurs de rareté (doc 03 §2)
Theme.Rarity = {
	Common = "#C9CED6",
	Uncommon = "#4CE05A",
	Rare = "#2E9BFF",
	Epic = "#A24BFF",
	Legendary = "#FFC21A",
	Mythic = "#FF3B4E",
	Secret = "#2A2D3A",
	Divine = "#FF7BD5",
	Cosmic = "#5B2BFF",
} :: { [string]: string }

-- Fond des cartes selon la rareté (doc 03 §2) : dégradé haut → bas
Theme.RarityCard = {
	Common = { "#E6E9EE", "#9AA3AF" },
	Uncommon = { "#7CF07F", "#25A83A" },
	Rare = { "#64B8FF", "#1F6FD1" },
	Epic = { "#C17DFF", "#7024D6" },
	Legendary = { "#FFDB5C", "#E89A00" },
	Mythic = { "#FF6B78", "#C8142A" },
	Secret = { "#4A4E60", "#16181F" },
	Divine = { "#FFA6E3", "#D9409F" },
	Cosmic = { "#8D6BFF", "#2B0FA8" },
} :: { [string]: { string } }

-- Bandeau de titre de chaque menu (doc 04 §4) et tuiles du HUD (doc 04 §3)
Theme.Headers = {
	BladeShop = "#FF6A2B",
	Index = "#2E8BFF",
	Animals = "#FFC21A",
	Sell = "#FF3B4E",
	Settings = "#4A4E60",
	Unlock = "#8A3FFC",
} :: { [string]: string }

-- Petits dés de DiceRow (doc 04 §2) ; l'arc-en-ciel défile sur les 6 teintes de Theme.Mutation.Rainbow
Theme.Dice = {
	Normal = "#FFF8EC",
	Gold = "#FFD23F",
	Rainbow = "#FF7BD5",
	Void = "#A24BFF",
	Glitch = "#5B2BFF",
} :: { [string]: string }

-- Teinte du nom selon la mutation (doc 03 §2) ; Rainbow : les 6 teintes en dégradé
Theme.Mutation = {
	None = { "#FFF8EC" },
	Silver = { "#D8DEE9" },
	Gold = { "#FFF1A8", "#FFB300" },
	Ruby = { "#FF9AAE", "#E0103F" },
	Rainbow = { "#FF3B4E", "#FF6A2B", "#FFD23F", "#4CE05A", "#2E9BFF", "#A24BFF" },
} :: { [string]: { string } }

-- Couleur du texte de taille (doc 04 §5)
Theme.Size = {
	Normal = "#FFF8EC",
	Big = "#4CE05A",
	Large = "#2E9BFF",
	Huge = "#A24BFF",
	Massive = "#FF6A2B",
	Gigantic = "#FF3B4E",
	Colossal = "#FF7BD5",
} :: { [string]: string }

Theme.Fonts = {
	Body = Enum.Font.FredokaOne,
	Title = Enum.Font.LuckiestGuy, -- très gros titres seulement
}

-- Mise à l'échelle : maquette en 1920×1080
Theme.Design = { Width = 1920, Height = 1080, MinScale = 0.55, MaxScale = 1.25 }

-- Jauge de précision (doc 04 §5) : dégradé de la partie 0 → 20, zone EXCEPTIONNELLE dorée
Theme.Gauge = { Low = "#FF3B4E", Mid = "#FF6A2B", High = "#3BE36B", Exceptional = "#FFD23F" }

Theme.Corner = { Panel = 12, Button = 10, Tile = 14, Bar = 8 }
Theme.Button = { Height = 56, Lip = 4, LipDarken = 0.35, GradientTop = 0.12, GradientBottom = 0.08, TextSize = 30 }

-- Panel (doc 04 §2) : bandeau rayé, bouton fermer, flou du jeu derrière
Theme.Panel = {
	Header = 64,
	TitleSize = 40,
	Close = 52,
	Stripes = 4, -- bandes diagonales sur le bandeau…
	StripeOpacity = 0.08, -- …à 8 % d'opacité
	StripeAngle = 25,
	Blur = 12,
	OpenScale = 0.85,
	Margin = 24, -- place autour de la fenêtre pour ses contours et son pop
	PhoneMargin = 8, -- téléphone : la fenêtre remplit l'écran, à cette marge près (pixels réels)
}

-- Card (doc 04 §2)
Theme.Card = {
	NameSize = 26,
	RaritySize = 18,
	HoverScale = 1.04,
	HoverRotation = 2,
	Dice = 18,
	Spot = 0.86, -- halo clair derrière un aperçu 3D (part du cadre)
	SpotTransparency = 0.55,
}

-- HUD (doc 04 §3) : tuiles carrées à lèvre 3D qui flottent, pastille « ! », hotbar, engrenage
Theme.Hud = {
	Tile = 110,
	TileMobile = 90, -- taille réelle des tuiles sur téléphone
	MobileHeight = 600, -- écran tactile moins haut que ça = téléphone
	Gap = 14,
	Edge = 24, -- marge avec le bord de l'écran
	FloatPixels = 3,
	FloatSeconds = 2,
	Badge = 34,
	Slot = 84,
	Gear = 44,
}

-- UnlockPopup (doc 04 §2)
Theme.Unlock = { Seconds = 8, Width = 430, PhoneScale = 0.8, TopGap = 6 }

-- Épaisseur du contour de texte selon la taille de police
Theme.Stroke = {
	{ UpTo = 24, Thickness = 2 },
	{ UpTo = 48, Thickness = 3 },
	{ UpTo = math.huge, Thickness = 4 },
}

-- Durées (doc 04 §6)
Theme.Motion = {
	Open = 0.2,
	Close = 0.12,
	Hover = 0.12,
	Click = 0.15,
	Pulse = 0.18,
	HoverScale = 1.05,
	ClickScale = 0.95,
	PulseScale = 1.15,
	FloatSeconds = 0.8,
	FloatPixels = 60,
	ToastIn = 0.25,
	ToastStay = 3,
	ToastMax = 3,
	ShakePixels = 8, -- refus : le bouton tremble
	ShakeSeconds = 0.25,
}

return Theme
