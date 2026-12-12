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
	PanelTop = "#262C47", -- corps des fenêtres : dégradé haut → bas
	PanelBottom = "#151A2B",
	Shadow = "#05060C", -- ombre portée des fenêtres
	Track = "#2A3050", -- piste des barres, pastilles de section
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

-- Rouleaux des dés dans les cartes du Blade Shop (UIKit.SlotReels, doc 04 §2). Couleurs : celles des
-- rouleaux de la capture (Config/Cinematic.Reels.Colors)
Theme.ShopReels = {
	Width = 30, -- fenêtre d'un rouleau, au plus…
	RowWidth = 216, -- …les rouleaux rétrécissent pour tenir dans cette largeur
	Height = 36,
	CellHeight = 30, -- hauteur d'une face sur la bande : on voit un bout de ses voisines
	DigitSize = 27,
	Gap = 3,
	Padding = 7, -- bord du boîtier
	Top = 16, -- haut du boîtier, sous l'étiquette « MAX » : elle ne mord pas sur les chiffres
	TagSize = 15,
	Speed = 14, -- faces par seconde à pleine vitesse, à peu près : chaque rouleau fait des tours entiers
	RollSeconds = 0.6, -- le premier rouleau s'arrête après…
	Stagger = 0.11, -- …puis un rouleau tous les…
	SlowSeconds = 0.25, -- freinage avant l'arrêt
	Bounce = 0.15, -- dépassement à l'arrêt (en faces)
	BounceSeconds = 0.12,
	RainbowTurn = 90, -- rotation du dégradé arc-en-ciel (degrés par seconde)
	OpenCascade = 0.08, -- à l'ouverture, chaque carte part un peu après la précédente
}

-- Lame d'une carte du Blade Shop (Preview.bladeProfile) : fixe, de profil, en biais, cernée de noir
Theme.ShopBlade = {
	Tilt = -42, -- inclinaison (degrés) : pointe en haut à droite
	Fill = 0.94, -- part du cadre occupée par la plus grande lame…
	SmallFill = 0.78, -- …et par une toute petite
	Outline = 3.5, -- épaisseur du contour noir (pixels de la maquette)
	OutlineCopies = 12, -- silhouettes noires posées en cercle derrière la lame
}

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

-- Décision du 7 déc. : Luckiest Guy pour les titres (toujours en capitales : ses minuscules sont
-- ratées), Builder Sans ExtraBold pour tout le reste
Theme.Fonts = {
	Body = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold),
	Title = Font.fromEnum(Enum.Font.LuckiestGuy),
	Shop = Font.fromEnum(Enum.Font.FredokaOne), -- « BLADE SHOP » : titre du menu et nom au-dessus du stand
}

-- Images de l'UI (dessinées par tools/ui/ui_textures.py)
Theme.Images = {
	CardBurst = "rbxassetid://137712957990062", -- rayons derrière l'objet d'une carte
}
-- Taille en pixels de ces images (pour en montrer une partie : ImageRectOffset / ImageRectSize)
Theme.ImageSize = { CardBurst = 512 }

-- Contour encre de toutes les surfaces (boutons, tuiles, fenêtres, cartes, barres) : le même partout
Theme.Outline = 4

-- Mise à l'échelle : maquette en 1920×1080
Theme.Design = { Width = 1920, Height = 1080, MinScale = 0.55, MaxScale = 1.25 }

-- Jauge de précision (doc 04 §5) : dégradé de la partie 0 → 20, zone EXCEPTIONNELLE dorée
Theme.Gauge = { Low = "#FF3B4E", Mid = "#FF6A2B", High = "#3BE36B", Exceptional = "#FFD23F" }

Theme.Corner = { Panel = 12, Button = 10, Tile = 14, Bar = 8 }
-- Surface à relief : face en dégradé éclairé par le haut (GradientTop vers le blanc, GradientBottom
-- vers le noir), lèvre dessous tirée vers l'encre (LipInk), donc plus sombre et un peu bleutée
Theme.Button = { Height = 56, Lip = 5, LipInk = 0.5, GradientTop = 0.22, GradientBottom = 0.12, TextSize = 30 }

-- Panel (doc 04 §2) : bandeau en dégradé, bouton fermer, ombre portée, flou du jeu derrière
Theme.Panel = {
	Header = 68,
	TitleSize = 42,
	Close = 50,
	Shadow = 8, -- décalage de l'ombre portée vers le bas
	Section = 34, -- hauteur d'une pastille de section
	SectionSize = 22,
	Blur = 12,
	OpenScale = 0.85,
	Margin = 24, -- place autour de la fenêtre pour ses contours et son pop
	PhoneMargin = 8, -- téléphone : la fenêtre remplit l'écran, à cette marge près (pixels réels)
}

-- Card (doc 04 §2)
Theme.Card = {
	NameSize = 28,
	RaritySize = 18, -- texte de la pastille de rareté
	BurstTransparency = 0.35, -- rayons derrière l'objet
	Lip = 6,
	HoverScale = 1.04,
	HoverRotation = 2,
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

-- Épaisseur du contour de texte selon la taille de police (maquette 1920×1080)
Theme.Stroke = {
	{ UpTo = 22, Thickness = 2.5 },
	{ UpTo = 34, Thickness = 3 },
	{ UpTo = 56, Thickness = 4 },
	{ UpTo = math.huge, Thickness = 5 },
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
