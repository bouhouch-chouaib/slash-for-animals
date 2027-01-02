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
	Candy = "#FF4F63", -- sucres d'orge de Noël
	CandyFull = "#FFB300", -- leur jauge pleine : la machine du pôle Nord est payable
	PanelBody = "#161B2E",
	PanelTop = "#262C47", -- corps des fenêtres : dégradé haut → bas
	PanelBottom = "#151A2B",
	Shadow = "#05060C", -- ombre portée des fenêtres
	Track = "#2A3050", -- piste des barres, pastilles de section
	Bubble = "#8A3FFC", -- bulle x2, popups de déblocage
	BubbleTriple = "#FF6A2B", -- bulle x3
	Close = "#FF3B4E",
}

-- Verre fumé : transparence des fonds sombres (doc 04 §1), on devine le jeu flouté derrière
Theme.Glass = {
	Panel = 0.35, -- fenêtres des menus
	Card = 0.45, -- cadres et lignes posés sur une fenêtre
	Float = 0.18, -- popup de déblocage, touches, choix du mode : sans flou derrière
}

-- Variantes de bouton (doc 04 §2) : fond et couleur du texte
Theme.Buttons = {
	buy = { Fill = "#2BD94A", Text = "#FFF8EC" },
	locked = { Fill = "#FF4040", Text = "#FFF8EC" },
	equipped = { Fill = "#2F9BFF", Text = "#FFF8EC" },
	equip = { Fill = "#B4BBC8", Text = "#FFF8EC" },
	primary = { Fill = "#FF6A2B", Text = "#FFF8EC" },
	danger = { Fill = "#FF3B4E", Text = "#FFF8EC" },
	idle = { Fill = "#4A4E60", Text = "#FFF8EC" }, -- tuile non choisie (gris encre)
} :: { [string]: { Fill: string, Text: string } }

-- Brillant des boutons (doc 03 §2, doc 04 §1), selon leur couleur de fond : dégradé de la face en trois
-- tons (haut, milieu, bas) et lèvre foncée de la même teinte. Une couleur absente d'ici prend un
-- dégradé calculé (UIKit).
Theme.Gloss = {
	["#2BD94A"] = { Face = { "#D6FF5A", "#5BEA2E", "#1FC83C" }, Lip = "#0B7A1E" },
	["#FF4040"] = { Face = { "#FF6FA0", "#FF3B4E", "#E0142C" }, Lip = "#8A0616" },
	["#FF3B4E"] = { Face = { "#FF6FA0", "#FF3B4E", "#E0142C" }, Lip = "#8A0616" },
	["#2F9BFF"] = { Face = { "#8FE3FC", "#3FA8FF", "#1273EE" }, Lip = "#06417F" },
	["#2E8BFF"] = { Face = { "#8FE3FC", "#3FA8FF", "#1273EE" }, Lip = "#06417F" },
	["#FF6A2B"] = { Face = { "#FFC24D", "#FF8A2B", "#F5560F" }, Lip = "#8F2E00" },
	["#FFC21A"] = { Face = { "#FFF082", "#FFCE32", "#FFA000" }, Lip = "#8F5200" },
	["#8A3FFC"] = { Face = { "#E282FF", "#A63CFF", "#7414E6" }, Lip = "#3F0675" },
	["#FF2E7A"] = { Face = { "#FF8CC6", "#FF2E7A", "#E30F45" }, Lip = "#86062F" },
	["#FF4D6D"] = { Face = { "#FF9FB6", "#FF4D6D", "#E0183F" }, Lip = "#86062F" },
	["#B4BBC8"] = { Face = { "#EEF1F6", "#B4BBC8", "#8E98AA" }, Lip = "#4A5261" },
	["#E08A4A"] = { Face = { "#FFC79A", "#E08A4A", "#B45C22" }, Lip = "#5E2A08" }, -- bronze (3e des classements)
	["#4A4E60"] = { Face = { "#8B92A6", "#5C6276", "#434759" }, Lip = "#23273A" },
} :: { [string]: { Face: { string }, Lip: string } }

-- Couleurs de rareté (doc 03 §2)
Theme.Rarity = {
	Common = "#C9CED6",
	Uncommon = "#4CE05A",
	Rare = "#2E9BFF",
	Epic = "#A24BFF",
	Legendary = "#FFC21A",
	Mythic = "#FF3B4E",
	Exotic = "#18E6C8",
	Ethereal = "#B9C6FF", -- entre ses deux couleurs (RarityDuo), pour les lumières et les particules
	Celestial = "#FFE27A", -- l'or de son soleil, pour les lumières et les particules
	Secret = "#B4BEDC", -- gris de lune, pour les lumières et les particules (son presque noir n'éclaire pas)
	Divine = "#FF7BD5",
	Omega = "#E0358F", -- entre ses deux couleurs (RarityDuo), pour les lumières et les particules
	Cosmic = "#5B2BFF",
	Supreme = "#FFE3A0", -- l'or blanc de sa couronne, pour les lumières et les particules (son rubis sombre éclaire mal)
	-- Hors échelle : les animaux des événements météo, de la glace de la tempête à la braise des météores
	Weather = "#8FE3FF",
	-- Animaux mystère : le blanc de leurs pixels morts, pour les lumières et les particules
	Mystery = "#F2F4FF",
	-- Animaux de la boutique : le métal en fusion des bêtes-lames, pour les lumières et les particules
	Exclusive = "#FF8A2B",
} :: { [string]: string }

-- Fond des cartes selon la rareté (doc 03 §2) : dégradé haut → bas
Theme.RarityCard = {
	Common = { "#E6E9EE", "#9AA3AF" },
	Uncommon = { "#7CF07F", "#25A83A" },
	Rare = { "#64B8FF", "#1F6FD1" },
	Epic = { "#C17DFF", "#7024D6" },
	Legendary = { "#FFDB5C", "#E89A00" },
	Mythic = { "#FF6B78", "#C8142A" },
	Exotic = { "#7DF7E4", "#0A9C8F" },
	Ethereal = { "#FFB8EE", "#5AA8F2" },
	Celestial = { "#FFE07A", "#3FA0E8" },
	Secret = { "#4A4E60", "#16181F" },
	Divine = { "#FFA6E3", "#D9409F" },
	Omega = { "#A53BFF", "#C2183A" },
	Cosmic = { "#8D6BFF", "#2B0FA8" },
	Supreme = { "#FFE7A6", "#6E0A22" },
	Weather = { "#8FE9FF", "#E2552B" },
	Mystery = { "#1F8CA8", "#8E1638" }, -- l'écran décalé : cyan puis rouge
	Exclusive = { "#FFB45E", "#A82C0C" }, -- métal chaud, puis braise
} :: { [string]: { string } }

-- Reflet qui défile sur le nom de certaines raretés (UIKit.shine, doc 03 §2) : une bande blanche de Width (demi-largeur,
-- en part du mot ; tout blanc sur Core de cette demi-largeur) traverse le mot en Seconds, penchée de Rotation degrés,
-- puis repasse après Pause secondes
Theme.RarityShine = {
	Exotic = { Seconds = 0.9, Pause = 1.2, Width = 0.42, Core = 0.45, Rotation = 20 },
	Ethereal = { Seconds = 0.9, Pause = 0.9, Width = 0.42, Core = 0.45, Rotation = 20 },
	Celestial = { Seconds = 0.9, Pause = 0.7, Width = 0.42, Core = 0.45, Rotation = 20 },
	Secret = { Seconds = 0.9, Pause = 0.5, Width = 0.42, Core = 0.45, Rotation = 20 },
	Divine = { Seconds = 0.9, Pause = 0.3, Width = 0.42, Core = 0.45, Rotation = 20 },
	Omega = { Seconds = 0.9, Pause = 0.15, Width = 0.42, Core = 0.45, Rotation = 20 },
	Cosmic = { Seconds = 0.9, Pause = 0.08, Width = 0.42, Core = 0.45, Rotation = 20 },
	Supreme = { Seconds = 0.9, Pause = 0.03, Width = 0.42, Core = 0.45, Rotation = 20 },
	Weather = { Seconds = 0.9, Pause = 0.5, Width = 0.42, Core = 0.45, Rotation = 20 },
	Mystery = { Seconds = 0.35, Pause = 0.6, Width = 0.42, Core = 0.45, Rotation = 20 }, -- plus sec : un saut d'image
	Exclusive = { Seconds = 0.9, Pause = 0.3, Width = 0.42, Core = 0.45, Rotation = 20 },
} :: { [string]: { Seconds: number, Pause: number, Width: number, Core: number, Rotation: number } }

-- Raretés à deux couleurs : le mot va de la première, à gauche, à la seconde, à droite (nacre de l'Éthéré, soleil
-- dans le ciel du Céleste, blanc qui s'éteint du Secret, rose vers or du Divin, violet vers rouge
-- de l'Omega, lavande vers bleu nuit étoilée du Cosmique, or blanc vers noir rubis du Suprême, glace vers braise de la Météo, cyan vers rouge du Mystère, métal blanc vers braise de l'Exclusif)
Theme.RarityDuo = {
	Ethereal = { "#FFA3EA", "#6CC6FF" },
	Celestial = { "#FFD54A", "#4FC3FF" },
	Secret = { "#FFFFFF", "#7C849C" },
	Divine = { "#FF5CC8", "#FFD75A" },
	Omega = { "#A53BFF", "#FF2E4D" },
	Cosmic = { "#C9A8FF", "#4F5BFF" },
	Supreme = { "#FFF4D2", "#A50E34" },
	Weather = { "#6FE3FF", "#FF8A3C" },
	Mystery = { "#35E6FF", "#FF2E57" },
	Exclusive = { "#FFF1B8", "#FF5A1A" },
} :: { [string]: { string } }

-- Bandeau de titre de chaque menu (doc 04 §4) et tuiles du HUD (doc 04 §3)
Theme.Headers = {
	Shop = "#FF2E7A",
	BladeShop = "#FF6A2B",
	Index = "#2E8BFF",
	Animals = "#FFC21A",
	Sell = "#FF3B4E",
	Settings = "#4A4E60",
	Unlock = "#8A3FFC",
	Quests = "#8A3FFC",
	FreeChest = "#2BD94A",
	Daily = "#FF6A2B",
	WelcomeBack = "#8A3FFC",
	Odds = "#2E8BFF",
	Gift = "#2BD94A",
	CandyMachine = "#D9263A",
} :: { [string]: string }

-- Petite machine à sous des cartes du Blade Shop (UIKit.SlotReels, doc 04 §2) : celle de la capture en
-- miniature, dessinée par tools/ui/shop_reels.py. Mesures en pixels de la maquette, depuis le haut de l'image.
-- Couleurs et chiffres des rouleaux : ceux de la capture (Config/Cinematic.Reels)
Theme.ShopReels = {
	Image = "rbxassetid://86701601058334",
	Case = { 0, 0, 858, 420 }, -- rectangles dans l'image : x, y, largeur, hauteur
	Bezel = { 860, 0, 150, 180 },
	Size = { 286, 140 }, -- boîtier, oreilles et écran compris…
	Bottom = 133, -- …dont le bas est là (le reste est vide)
	Bay = { Width = 246, Y = 95 }, -- logement des rouleaux, centré sur Y
	Screen = { Y = 44, Width = 124, X = 13, TextSize = 23, MinText = 14, Icon = 38, IconX = 72 }, -- écran de la chance
	Width = 50, -- un rouleau, au plus…
	RowWidth = 238, -- …les rouleaux rétrécissent pour tenir dans cette largeur
	Height = 54,
	Gap = 2,
	SoloRadius = 9, -- coins du contour noir d'un rouleau montré seul (UIKit.Reel)
	Edge = 3, -- la bande est en retrait de tant sous son cadre d'or
	Digit = 50, -- hauteur d'un chiffre (cerne compris), moins si le rouleau est étroit…
	DigitFill = 1.06, -- …au plus cette part de sa largeur
	Radius = 0.64, -- rouleau bombé : rayon en part de sa hauteur…
	Step = 1, -- …et angle entre deux chiffres
	Blur = { 4, 10 }, -- faces par seconde : chiffres filés, puis très filés
	Lamps = { Size = 7, Gap = 15, Most = 4, Off = "#2B3270", On = "#FFD23F", Rate = 9 }, -- de chaque côté des rouleaux
	Flash = 0.22, -- éclair blanc d'un rouleau qui s'arrête
	Speed = 14, -- faces par seconde à pleine vitesse, à peu près : chaque rouleau fait des tours entiers
	RollSeconds = 0.6, -- le premier rouleau s'arrête après…
	Stagger = 0.13, -- …puis un rouleau tous les…
	SlowSeconds = 0.25, -- freinage avant l'arrêt
	Bounce = 0.15, -- dépassement à l'arrêt (en faces)
	BounceSeconds = 0.12,
	Hold = 1.1, -- la chance la plus haute reste affichée, puis l'écran revient à « x4 – x216 »
	OpenCascade = 0.08, -- à l'ouverture, chaque carte part un peu après la précédente
}

-- Fond d'une carte du Blade Shop selon la rareté : plus vif que Theme.RarityCard, qui sert aux petites tuiles
Theme.BladeCard = {
	Common = { "#B9CBF2", "#7F95C6", "#50638F" },
	Uncommon = { "#A6FF6E", "#3CDB4C", "#0C8F45" },
	Rare = { "#5CE6FF", "#249BFF", "#1546DB" },
	Epic = { "#EE8AFF", "#A437FF", "#5410CF" },
	Legendary = { "#FFF05A", "#FFBE1C", "#FF7412" },
	Mythic = { "#FF9A6B", "#FF3345", "#A80A3C" },
	Exotic = { "#A8FFE4", "#18E6C8", "#067A96" },
	Cosmic = { "#B79BFF", "#5B2BFF", "#1B0A6E" },
	Divine = { "#FFE9B8", "#FF8AD8", "#C42E9C" },
} :: { [string]: { string } }

-- Lame d'une carte du Blade Shop (Preview.bladeProfile) : fixe, de profil, en biais, cernée de noir
Theme.ShopBlade = {
	Tilt = -42, -- inclinaison (degrés) : pointe en haut à droite
	Largest = "EmberFang", -- à partir de sa taille, une lame remplit tout son cadre
	Fill = 0.94, -- part du cadre occupée par une grande lame…
	SmallFill = 0.78, -- …et par une toute petite
	Outline = 3.5, -- épaisseur du contour noir (pixels de la maquette)
	OutlineCopies = 12, -- silhouettes noires posées en cercle derrière la lame
	Halo = { Size = 330, Transparency = 0.28 }, -- lumière douce derrière la lame
	Float = { Pixels = 5, Seconds = 1.7 }, -- la lame monte et descend doucement
	Hover = 1.09, -- au survol de la carte, la lame grossit
	Enter = { From = 0.8, Cascade = 0.045, Cards = 5 }, -- à l'ouverture, les premières cartes surgissent l'une après l'autre
}

-- Teinte du nom selon la mutation (doc 03 §2) ; Rainbow : les 6 teintes en dégradé
Theme.Mutation = {
	None = { "#FFF8EC" },
	Silver = { "#D8DEE9" },
	Gold = { "#FFF1A8", "#FFB300" },
	Ruby = { "#FF9AAE", "#E0103F" },
	Rainbow = { "#FF3B4E", "#FF6A2B", "#FFD23F", "#4CE05A", "#2E9BFF", "#A24BFF" },
	Diamond = { "#FFFFFF", "#A8ECFF", "#5CC8FF" },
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
	Shop = Font.fromEnum(Enum.Font.FredokaOne), -- titres des menus et noms au-dessus des stands
	Button = Font.fromEnum(Enum.Font.FredokaOne), -- boutons, tuiles et compteurs du HUD
	Capture = Font.fromEnum(Enum.Font.FredokaOne), -- toute la capture : visée, rouleaux, œuf, révélation, prise
	Biome = Font.fromEnum(Enum.Font.FredokaOne), -- nom du biome : bandeau pendant un lancer (et arches, si on les remet)
}

-- Images de l'UI (dessinées par tools/ui/ui_textures.py et button_studs.py)
Theme.Images = {
	CardBurst = "rbxassetid://137712957990062", -- rayons derrière l'objet d'une carte
	Studs = "rbxassetid://94333290931430", -- tenons des boutons, posés en mosaïque
	Sparkle = "rbxassetid://130549754202306", -- étincelle à quatre branches (tools/vfx)
}
-- Taille en pixels de ces images (pour en montrer une partie : ImageRectOffset / ImageRectSize)
Theme.ImageSize = { CardBurst = 512 }

-- Barre brillante (UIKit.GlossBar : Range pendant l'entraînement)
Theme.GlossBar = {
	Inset = 4, -- entre la piste et le remplissage
	Lip = 6,
	Shine = { Height = 0.34, Transparency = 0.62 }, -- bande claire en haut du remplissage
	Studs = { 1, 0.45 }, -- transparence des tenons, en haut puis en bas
	Edge = 4, -- trait clair au bout du remplissage
	Text = 0.56, -- taille du texte, en part de la hauteur
}

-- Effets de la barre de Range pendant l'entraînement (TrainingController/RangeBar). Tailles en px de la maquette
Theme.TrainBar = {
	Quarters = { 0.25, 0.5, 0.75 }, -- un éclat à chacun
	QuarterWidth = 3,
	QuarterTransparency = 0.6,
	QuarterPitch = 0.12, -- le son monte d'un quart au suivant
	WarmSeconds = 45, -- la barre est au plus chaud après ce temps de séance
	KickFall = 5, -- l'allumage d'un gain retombe (par seconde)
	Halo = { Spread = { 20, 10 }, Opacity = { 0.45, 0.85 }, Warm = 0.6, Kick = 0.4, Near = 0.5 },
	Tip = { Width = 90, Warm = 0.35, Opacity = 0.85 },
	Gleam = { Width = 46, Tilt = 18, Transparency = 0.45, Seconds = 0.45 },
	Flash = { Quarter = 0.55, Biome = 0.95, Seconds = 0.3 },
	Pulse = { Gain = 1.025, Quarter = 1.07, Biome = 1.16 },
	Burst = { Gain = { 5, 12 }, Quarter = 24, Biome = 60 }, -- petits blocs jetés (Gain : froide, puis chaude)
	Near = { From = 0.85, Beats = 1.6 }, -- biome tout près : à partir de cette part, battements par seconde
	Crumb = {
		Most = 90, -- jamais plus à la fois
		Size = { 9, 18 },
		White = 0.6,
		Side = { -70, 230 }, -- px/s…
		Up = { 90, 330 },
		Gravity = 900, -- …et px/s²
		Spin = 420, -- degrés/s
		Life = { 0.4, 0.75 },
	},
	Confetti = { "#FFD23F", "#2BD94A", "#2F9BFF", "#FF4F8B", "#8A3FFC", "#FF6A2B" },
}
Theme.TrainRoll = 14 -- les nombres de l'entraînement roulent vers leur vraie valeur (par seconde)

-- Bulles x2 et x3 de l'entraînement (TrainingHud, doc 04 §3)
Theme.TrainBubble = {
	Disc = 156,
	Ring = 13, -- anneau du temps restant, collé au disque…
	Rim = 5, -- …et bord encre autour
	Lip = 9, -- épaisseur du bouton, visible dessous
	Hand = 104,
	Text = 68,
}

-- Combat du boss du Nouvel An (BossController) : barre de vie en haut, boutons à droite sur téléphone ; ailleurs, seule la
-- roulade est montrée, en bas au centre, avec sa touche
Theme.Boss = {
	Bar = { Width = 820, Height = 52, Y = 74, Name = 40, Time = 40, Color = "#2F9BFF", Hot = "#FFC21A" },
	Hit = { Disc = 190, Ring = 12, Rim = 5, Lip = 11, Text = 50, TextWidth = 230 },
	Roll = { Disc = 130, Ring = 12, Rim = 4, Lip = 9, Text = 36, TextWidth = 170 },
	-- Place du centre des boutons depuis celui du bouton de saut de Roblox, dont le rayon s'ajoute.
	-- Phone : échelle en plus sur téléphone.
	-- JumpAt : où est ce bouton depuis le coin bas droit, en pixels, tant qu'on ne l'a pas trouvé
	HitAt = { -85, -132 },
	RollAt = { -172, -5 },
	JumpAt = { -60, -55 },
	Phone = 1.25,
	KeyboardY = -120,
	Leave = { Width = 230, Height = 66, X = 20, Y = 130, Phone = 1.1 },
	Call = { Y = 0.27, Size = 92, Seconds = 1.1 },
	Help = { Y = 0.39, Size = 38, Seconds = 7, Phone = 1.25 },
	-- Panneau au-dessus du portail du lobby, en studs. TooLate : une annonce en retard s'oublie ; Stay : elle reste
	Portal = {
		Height = 28.2,
		Width = 21,
		Tall = 7.4,
		MaxDistance = 200,
		Title = "#FFF8EC",
		Closed = "#8FE3FF",
		Open = "#FFD23F",
		Eggs = "#FFF8EC",
		Hint = "#FFD23F", -- ce qu'est un gros œuf, sous leur nombre
		TooLate = 8,
		Stay = 6,
		-- Ce qui bouge sur lui (BossController/Portal)
		Motion = {
			Seconds = 0.9, -- pour s'ouvrir
			Veils = { A = 26, B = -44, C = 70 } :: { [string]: number }, -- degrés par seconde
			Whirl = 420, -- degrés de plus pendant qu'il s'ouvre
			Shake = 1.1, -- degrés : l'aiguille des minutes à chaque seconde
			BeatRise = 0.045, -- les dernières secondes sonnent de plus en plus haut
			Light = { Range = 34, Bright = 2.4 },
			Fountain = { Side = 9.4, High = -2.6, Deep = 1.4, Scale = 0.7, Rate = 46 }, -- depuis la touche, devant lui
		},
	},
	-- Zones au sol avant le coup, puis Strike. WarnFill, plus jaune et presque opaque : l'orange à moitié transparent
	-- vire au rouge sur un sol bleu
	Warn = "#FF6A2B",
	WarnFill = "#FFA62B",
	Overheat = "#FF9A2E",
	Strike = "#EAF6FF",
	Bolt = "#8FE3FF",
	-- Les animaux électrisés de la vague : voile et contour, petits éclairs autour du corps (BossController/Wave)
	Mob = {
		Fill = "#1463FF",
		Outline = "#3FD8FF",
		Arc = "#19F0FF",
		Flash = "#FFFFFF", -- touché
		Veil = 0.85, -- transparence du voile : léger, on reconnaît l'animal à ses couleurs
		Arcs = 3,
		ArcWidth = 0.057, -- part de la taille de l'animal
		ArcRate = 12, -- dessins par seconde
		-- Sa vie, dès le premier coup : parts de la taille de l'animal ; Lift : au-dessus de lui, en studs
		Bar = { Width = 0.64, Height = 0.107, Lift = 1.2 },
	},
	Damage = "#FFF8EC",
	DamageHot = "#FFD23F",
	-- Le score à la fin (BossController/ScoreCard). RowSeconds : entre deux lignes ; CountSeconds : le total monte
	Card = {
		Width = 780,
		Height = 482,
		Y = 0.6,
		-- Sur téléphone : entre l'annonce de l'animal et les boutons POSER et RANGER
		PhoneY = 0.485,
		Phone = 0.77,
		Pad = 32,
		Gap = 14,
		Row = 58,
		Text = 42,
		Total = 84,
		Egg = 166,
		Icon = 132,
		EggName = 48,
		Note = 36,
		Hint = 38,
		RowSeconds = 0.35,
		CountSeconds = 0.8,
		Tiers = { YearBronze = "#E08A4A", YearSilver = "#D8DEE9", YearGold = "#FFB300", YearMidnight = "#8FE3FF" },
	},
}

-- Bouton REBOND ! d'un lancer : même bouton rond, en plus gros (UI/RoundButton)
Theme.ReboundButton = {
	Disc = 210,
	Ring = 16,
	Rim = 5,
	Lip = 11,
	Text = 62,
	TextWidth = 280, -- plus large que le disque : le texte déborde
}

-- Contour encre de toutes les surfaces (boutons, tuiles, fenêtres, cartes, barres) : le même partout
Theme.Outline = 4

-- Mise à l'échelle : maquette en 1920×1080. Échelle = (taille de l'écran / maquette) ^ Power
Theme.Design = {
	Width = 1920,
	Height = 1080,
	Power = 0.75, -- 1 = strictement proportionnel ; moins : les petits écrans gardent des textes lisibles
	MinScale = 0.3,
	MaxScale = 1.25,
	PhoneAction = 1.1, -- téléphone : boutons d'action (plateforme, entraînement) un peu plus gros
	PhoneText = 1.25, -- téléphone : toasts un peu plus gros
	Margin = 30, -- entre un long texte et le bord de l'écran (UIKit.room)
	Cover = 1.4, -- un fond plein écran déborde d'autant : encoches comprises (UIKit.cover)
}

-- Jauge de précision (doc 04 §5) : gros tube vertical arrondi, dégradé de 0 à 20 de bas en haut,
-- zone EXCEPTIONNELLE dorée au sommet, étoile, curseur en pastille blanche
-- Un bambou à trancher : images et proportions de tools/ui/gauge_bamboo.py, pixels de la maquette 1920×1080
Theme.Gauge = {
	X = 0.685, -- centre de la jauge, en part de l'écran
	PhoneX = 0.61, -- téléphone : plus à gauche, la valeur reste à côté du choix du mode
	Y = 0.48,
	Width = 100, -- le tube gradué, de 0 (pied) à 25 (sommet)
	Height = 512,
	Stroke = 6,
	-- Couleur de chaque segment, au-dessus de cette valeur (valeur affichée, feuilles de la coupe)
	Segments = {
		{ Over = 0, Color = "#FF6FA0" },
		{ Over = 5, Color = "#FF8A2B" },
		{ Over = 10, Color = "#D6FF5A" },
		{ Over = 15, Color = "#3BE36B" },
		{ Over = 20, Color = "#FFD23F" },
	},
	Bamboo = {
		Side = 110, -- place autour du tube pour les feuilles…
		Crown = 100, -- …au-dessus…
		Foot = 57, -- …et pour la brique du pied
		Image = Vector2.new(144, 577), -- l'image entière ; le sommet du tube est ImageTop plus bas que son bord
		ImageTop = 8,
		ImagePixels = Vector2.new(216, 865), -- taille du fichier
		Dim = "#5C6276", -- teinte de la partie éteinte, au-dessus de la lame
		Dome = 30, -- arrondi du sommet
		Heat = { Width = 88, Height = 64, Transparency = 0.25 }, -- lueur sous la lame
		Node = { Width = 106, Height = 18, Flash = 0.1, Seconds = 0.25 }, -- éclair d'un nœud au passage
		Shine = { Low = 0.95, High = 0.62, Gold = 0.35, Seconds = 0.5 }, -- pointe dorée qui bat
		Shiver = 3, -- tremblement quand la lame est dans l'or (px)
		Sway = { Speed = 2.2, Degrees = 4, Gold = 3.5 },
		Leaf = Vector2.new(48, 110),
		LeafStem = 0.44, -- du centre de l'image à la tige, en part de sa hauteur
		-- Rameaux, d'un côté puis de l'autre (un bouquet au sommet ferait un ananas). Angle (0 : debout), et pied de la
		-- tige depuis le milieu du sommet
		Leaves = {
			{ Angle = -44, X = -22, Y = 14, Scale = 0.92, Color = "#5BEA2E" },
			{ Angle = -84, X = -28, Y = 20, Scale = 0.74, Color = "#1FC83C" },
			{ Angle = 112, X = 46, Y = 62, Scale = 0.74, Color = "#1FC83C" },
			{ Angle = 78, X = 46, Y = 58, Scale = 0.98, Color = "#5BEA2E" },
			{ Angle = 42, X = 44, Y = 56, Scale = 0.8, Color = "#D6FF5A" },
			{ Angle = 104, X = 46, Y = 286, Scale = 0.6, Color = "#1FC83C" },
			{ Angle = 66, X = 46, Y = 282, Scale = 0.72, Color = "#5BEA2E" },
		} :: { { Angle: number, X: number, Y: number, Scale: number, Color: string } },
	},
	-- Le curseur : un tantō couché, dont l'axe est la valeur ; Ghosts : ses traces, de la plus nette à la plus pâle
	Blade = { X = -22, Width = 200, Height = 52, Ghosts = { 0.6, 0.8 }, GhostSeconds = 0.028 },
	-- L'appui : la lame recule, traverse, un temps d'arrêt, puis le haut glisse et tombe (ou s'envole)
	Cut = {
		Tilt = -15, -- le trait monte vers la droite (degrés)
		ReadyPull = 34,
		ReadySeconds = 0.08,
		StrikeSeconds = 0.11,
		Reach = 250,
		Drop = 62, -- la lame finit plus bas : elle suit le trait
		HoldSeconds = 0.1,
		SlideSeconds = 0.14,
		Slide = Vector2.new(-30, 8), -- le long du trait
		Recoil = 9,
		Fall = { X = -190, Y = 210, Turn = -48, Seconds = 0.5 },
		Fly = { X = -120, Y = -150, Turn = -400, Seconds = 0.65 }, -- EXCEPTIONNEL : la pointe dorée saute en l'air
		FadeSeconds = 0.3,
		Slash = 560,
		SlashThick = 0.13, -- épaisseur, en part de la longueur
		ExceptionalSlash = 1.45,
		Face = Vector2.new(110, 36), -- tranche claire du bambou
		FaceMin = 0.45,
		LitOver = 20,
		Leaves = { Min = 5, Max = 14 }, -- feuilles qui volent, selon la valeur
		LeafSize = Vector2.new(24, 55),
		Stars = 12,
		StarSize = Vector2.new(54, 54),
		Burst = { From = 15, To = 165, Power = 900, Gravity = 1500, Drag = 1.6, Spin = 420, Life = 0.85 },
		Rays = 900,
		RaysSeconds = 0.9,
		RaysSpin = 40,
	},
	Tick = { TextSize = 27, Gap = 22, Boost = 1.35 }, -- graduations à gauche ; elles sautent au passage de la lame
	Value = { TextSize = 50, X = 186, Boost = 1.8 }, -- valeur, à droite du manche
	Prompt = { TextSize = 62, Gap = 22, Width = 900, Beat = 1.06, BeatSeconds = 0.55 },
}

-- Boutique (doc 04 §4.2) : carte de l'œuf vedette, sur fond de rayons dorés
-- Badge « x2,24 » sur l'avatar, au-dessus d'une base (PlotController) : multiplicateur d'argent de son joueur. Vert : ses
-- traînées ; or : il a le pass x2. Places et tailles en parts du panneau
Theme.PlotBadge = {
	X = 0.13,
	Y = 0.85,
	Width = 0.25,
	Height = 0.32,
	Tilt = -5,
	Outline = 2,
	Text = 1.25, -- hauteur du texte, en part du badge : il déborde un peu, exprès
	Green = { "#D6FF5A", "#5BEA2E", "#1FC83C" },
	Gold = { "#FFF082", "#FFCE32", "#FF9A00" },
}

Theme.Shop = {
	-- Barre d'icônes des sections (UIController/ShopTabs), dehors, au bord droit de la fenêtre : des icônes seules, sans
	-- case. Size : côté de la zone à toucher ; Length : hauteur à ne pas dépasser, toutes rétrécissent au-delà (pack de
	-- départ : une de plus). Les autres tailles sont en part de Size
	Tabs = {
		Full = { Size = 88, Gap = 10, Length = 780 },
		Phone = { Size = 68, Gap = 5, Length = 540 },
		Away = 16, -- entre la fenêtre et les icônes
		Scale = { Idle = 0.84, Over = 1, Lit = 1.12, Press = 0.7 },
		Lean = 8, -- degrés : elle penche au survol
		Egg = { Size = 1.42, Y = 0.4, Light = "#FFFFFF" }, -- œuf en 3D : il dépasse de sa place, surtout vers le haut
		Text = 0.34,
		Seconds = 0.2, -- pour s'allumer
		Pop = 0.6, -- le rebond du clic
		Rays = { Color = "#FFC400", Size = 2.2, Seconds = 12 }, -- Seconds : un tour
		Bob = { Share = 0.05, Seconds = 0.9 }, -- elle flotte
		Burst = {
			Count = 9,
			Size = 0.6,
			From = 0.4,
			Reach = 0.95,
			Seconds = 0.6,
			Colors = { "#FFC400", "#FF2E6E", "#FF8A00" },
		},
		Slide = 0.55, -- pour glisser jusqu'à la section
		Line = 0.3, -- une section est « regardée » quand son haut passe cette part de la liste
	},
	Egg = {
		Height = 366,
		Art = 268, -- largeur de la colonne de l'œuf
		Size = 300, -- l'œuf
		Rays = { Color = "#FF6A2B", Transparency = 0.35 },
		Tile = 172, -- hauteur d'une vignette d'animal
		Thumb = 168,
		NameSize = 24,
		ChanceSize = 26,
	},
	-- Rayons derrière chaque animal des œufs (23 déc., demande d'Alexandre). Seconds : un tour ; Glow.Size : en part de la
	-- hauteur de la vignette
	TileRays = {
		Color = "#FFFFFF",
		Transparency = 0.35,
		Seconds = 24,
		Glow = { Size = 1.05, Transparency = 0.3 },
	},
	-- Vie des autres cartes (UIController/ShopFx ; 24 déc., demande d'Alexandre). Sheen : reflet blanc qui traverse la carte
	-- toutes les `Every` s, `Offset` s après la précédente (Width : demi-largeur, Reach : course, en part de la carte)
	Sheen = { Every = 4.5, Seconds = 0.9, Offset = 0.35, Width = 0.13, Reach = 1.1, Rotation = 20, Transparency = 0.35 },
	Jolt = { Every = 3.2, Seconds = 0.9, Speed = 30, Degrees = 6, Grow = 0.1, Offset = 0.4 }, -- les icônes
	-- Badge penché : « +50% BONUS », « POUR TOUJOURS ! » (rouge), « TOP OFFRE ! » (or)
	Badge = {
		Red = { "#FF6FA0", "#FF3B4E", "#E0142C" },
		Gold = { "#FFF082", "#FFCE32", "#FF9A00" },
		Outline = 3,
		Pad = 12,
		Tilt = -5,
		Jolt = { Every = 2.6, Seconds = 0.5, Speed = 34, Degrees = 4, Grow = 0.14, Offset = 0.3 },
	},
	-- Lots d'argent et de Range. Le plus gros scintille (Aura) ; BestX : en part de la largeur
	Pack = {
		Height = 296,
		Title = 46,
		Icon = 140,
		IconY = 128,
		Bonus = 22,
		BonusY = 198,
		Best = 20,
		BestX = 0.34,
		BestY = 78,
		Aura = {
			Halo = { Color = "#FFFFFF", Size = 1.5, Beat = 0.5, Transparency = 0.2 },
			Grains = {
				Motion = "Rise",
				Image = "Sparkle",
				Colors = { "#FFFFFF", "#FFF6B8" },
				Count = 12,
				Seconds = 2.6,
				Size = { 0.2, 0.4 },
				Reach = 0.9,
			},
		},
	},
	-- Pass à vie : l'icône à gauche, le nom, le badge et le prix à droite
	Pass = {
		Full = { Height = 250, Art = 256, Icon = 190, Title = 56, Forever = 24, ForeverY = 112, Buy = 76 },
		Phone = { Height = 210, Art = 182, Icon = 140, Title = 42, Forever = 20, ForeverY = 92, Buy = 64 },
		Looks = {
			PassCash = {
				Flow = {
					Colors = { "#FFA000", "#FFC21A", "#FFE97A", "#FFC21A" },
					Cycles = 2,
					Seconds = 5,
					Rotation = 35,
				},
				Aura = {
					Halo = { Color = "#FFFFFF", Size = 1.6, Beat = 0.5, Transparency = 0.15 },
					Grains = {
						Motion = "Orbit",
						Image = "Sparkle",
						Colors = { "#FFFFFF", "#FFF6B8" },
						Count = 10,
						Seconds = 4,
						Size = { 0.2, 0.38 },
						Reach = 0.56,
					},
				},
			},
			PassRange = {
				Flow = {
					Colors = { "#1273EE", "#2F9BFF", "#8FE3FC", "#2F9BFF" },
					Cycles = 2,
					Seconds = 5,
					Rotation = 35,
				},
				Aura = {
					Halo = { Color = "#FFFFFF", Size = 1.6, Beat = 0.5, Transparency = 0.15 },
					Grains = {
						Motion = "Orbit",
						Image = "Sparkle",
						Colors = { "#FFFFFF", "#D8F1FF" },
						Count = 10,
						Seconds = 4,
						Size = { 0.2, 0.38 },
						Reach = 0.56,
					},
				},
			},
		},
	},
	-- Pack de départ, aux mesures d'une carte d'œuf de mutation (Full, Phone). Chest : le coffre, en part de l'œuf ; Icon :
	-- en part de la hauteur de la vignette ; Reel : un rouleau de la machine à sous à la place (UIKit.Reel). Shake : vibration toutes les `Every` s, décalée de `Offset` d'une image à l'autre
	Starter = {
		Color = "#FF6A2B",
		Chest = 1.04,
		Icon = 0.68,
		Shake = { Every = 1.8, Seconds = 0.9, Speed = 42, Degrees = 6, Grow = 0.09, Offset = 0.35 },
		Rewards = {
			{ Id = "LuckySlash", Icon = "Clover", Colors = { "#B97BFF", "#6A2BD9" } },
			{ Id = "Dice", Reel = "Gold", Colors = { "#FF8A9B", "#D91E4A" } },
			{ Id = "Boost", Icon = "GoldRange", Colors = { "#6FC4FF", "#1F74E6" } },
		},
	},
	EggRock = { Every = 2.4, Seconds = 0.8, Speed = 24, Degrees = 9 }, -- il remue, puis se calme
	-- Carte d'un œuf de mutation (et mesures du pack de départ), sur toute la largeur : l'œuf dans son aura à gauche ; à droite le nom, le biome et ODDS,
	-- les quatre animaux possibles côte à côte, puis x1 et x3. `Flow` : le fond coule (UI/FlowBack), `Aura` : UI/EggAura
	MutationEgg = {
		Full = {
			Height = 416,
			Art = 340, -- largeur de la colonne de l'œuf
			Egg = 300,
			Title = 50,
			Info = 26,
			InfoY = 64,
			Top = 106, -- haut des vignettes
			Tile = 200, -- leur hauteur
			Thumb = 184,
			NameSize = 25,
			ChanceSize = 30,
			Buy = 72,
		},
		-- Téléphone : la fenêtre est moins large, mais tout y est montré plus gros
		Phone = {
			Height = 338,
			Art = 270,
			Egg = 240,
			Title = 40,
			Info = 22,
			InfoY = 52,
			Top = 86,
			Tile = 160,
			Thumb = 146,
			NameSize = 21,
			ChanceSize = 25,
			Buy = 60,
		},
		Looks = {
			Rainbow = {
				Flow = {
					Colors = { "#FF3B4E", "#FF8A2B", "#FFD23F", "#4CE05A", "#2E9BFF", "#A24BFF" },
					Cycles = 3, -- 20 couleurs au plus (UI/FlowBack)
					Seconds = 4.5,
					Rotation = 45,
				},
				Aura = {
					Halo = { Color = "#FFFFFF", Size = 1.7, Beat = 0.6, Transparency = 0.1 },
					Grains = {
						Motion = "Orbit",
						Image = "Sparkle",
						Colors = { "#FFFFFF", "#FFF6B8", "#FFFFFF", "#D8F1FF" }, -- clairs : le fond a déjà toutes les couleurs
						Count = 20,
						Seconds = 3.6,
						Size = { 0.24, 0.46 },
						Reach = 0.5,
					},
				},
			},
			Diamond = {
				Flow = {
					Colors = { "#1B57D6", "#1F74E6", "#2C98FA", "#7FDCFF", "#2C98FA", "#1F74E6" },
					Cycles = 3,
					Seconds = 6,
					Rotation = 45,
				},
				Aura = {
					Halo = { Color = "#FFFFFF", Size = 1.7, Beat = 0.5, Transparency = 0.1 },
					Grains = {
						Motion = "Rise",
						Image = "Sparkle",
						Colors = { "#FFFFFF", "#D2F6FF", "#98E9FF" },
						Count = 20,
						Seconds = 2.4,
						Size = { 0.24, 0.5 },
						Reach = 0.9,
					},
				},
			},
		},
	},
	-- Carte d'une baie de chance : nom, effet, baie en 3D sur ses rayons, ODDS, puis x1 et x3
	Berry = {
		Height = 404,
		Title = 28,
		Effect = 21,
		Art = 132, -- la baie
		ArtY = 150, -- son centre
		Rays = 0.55, -- transparence des rayons derrière
		Bob = { Pixels = 6, Seconds = 1.2 }, -- elle flotte
		Odds = 40,
		Buy = 54,
	},
}

-- Choix du mode sur la plateforme (doc 04 §5) : deux lignes, une pastille bleue sous celle choisie
Theme.ModeSwitch = {
	X = 0.985, -- bord droit, en part de l'écran
	Y = 0.44,
	Width = 310,
	Row = 64,
	Pad = 8,
	Radius = 30,
	Pill = { "#C6EBFF", "#7CC4FF", "#3F9DFF" },
	Icon = 44,
	TextSize = 30,
	Idle = "#B4BBC8", -- icône et texte de la ligne non choisie
	SlideSeconds = 0.18,
	PhoneFactor = 1.25,
	-- Ticket du prochain biome : au-dessus du choix. Sous RETOUR, il couvrait la fin de « CLIQUE POUR LANCER ! »
	Ticket = { Height = 132, Y = 0.28, PhoneY = 0.22 },
	Leave = { Width = 220, Height = 56, Y = 0.63 }, -- bouton RETOUR, dessous
}

-- Baies de chance sur la plateforme (doc 04 §5) : au bord gauche, une ligne par baie (baie, nom, effet, nombre, MANGER),
-- et EN ACHETER dessous, qui ramène au hub et ouvre la boutique sur les baies
Theme.BerryPanel = {
	X = 0.015, -- bord gauche, en part de l'écran
	Y = 0.5,
	PhoneY = 0.445, -- plus haut : son bas reste au-dessus de la Range et de l'argent
	Width = 400,
	Pad = 12,
	Title = 26,
	Row = 74, -- une baie
	Thumb = 66,
	Name = 24,
	Effect = 18,
	Count = 26,
	Button = { Width = 108, Height = 46 },
	Footer = 54, -- EN ACHETER
	Glow = 3, -- contour d'une baie active, à sa couleur
	Dim = 0.55, -- baie qu'il n'a pas : grisée
	PhoneFactor = 1.04,
	-- Fond arc-en-ciel dont les couleurs descendent en diagonale (demande d'Alexandre du 17 déc.)
	Rainbow = {
		Colors = { "#FF3B4E", "#FF8A2B", "#FFD23F", "#4CE05A", "#2E9BFF", "#A24BFF" },
		Cycles = 3, -- arcs-en-ciel dans le dégradé, deux fois plus grand que le panneau (au plus 3 : Roblox limite un
		-- dégradé à 20 couleurs)
		Seconds = 2.4, -- un arc-en-ciel passe en…
		Rotation = 45,
		Row = 0.12, -- transparence des lignes posées dessus (assez sombres pour lire)
	},
}

Theme.Corner = { Panel = 12, Button = 8, Tile = 10, Bar = 8 }
-- Surface à relief : face en dégradé éclairé par le haut (Theme.Gloss, sinon GradientTop vers le blanc
-- et GradientBottom vers le noir), lèvre foncée dessous (LipShade vers le noir)
Theme.Button = {
	Height = 56,
	Lip = 7,
	LipShade = 0.5,
	GradientTop = 0.22,
	GradientBottom = 0.12,
	TextSize = 30,
	TextStroke = 0.13, -- contour du texte, en part de sa taille…
	TextDrop = 0.08, -- …et son épaisseur vers le bas (texte en relief)
	-- Décor de la face : liseré clair, reflets de verre (bandes {début, fin, transparence} en biais),
	-- tenons qui apparaissent vers le bas à droite
	Line = { Inset = 2, Thickness = 2, Transparency = { 0.2, 0.75 } },
	Streaks = {
		Rotation = 60,
		Bands = { { 0.3, 0.37, 0.76 }, { 0.39, 0.41, 0.8 }, { 0.6, 0.7, 0.82 } },
	},
	Studs = { Tile = 30, MinRows = 2, Rotation = 50, Transparency = { { 0, 1 }, { 0.35, 0.85 }, { 1, 0.15 } } },
}

-- Panel (doc 04 §2) : bandeau en dégradé, bouton fermer, ombre portée, flou du jeu derrière
Theme.Panel = {
	Radius = 12,
	Header = 68,
	TitleSize = 42,
	Close = 50,
	Icon = { Size = 104, X = 50, Y = 26, Rotation = -6, TitleX = 112 }, -- icône qui déborde du bandeau
	Shadow = 8, -- décalage de l'ombre portée vers le bas
	Section = 34, -- hauteur d'une pastille de section
	SectionSize = 22,
	Blur = 12,
	OpenScale = 0.78,
	-- L'ouverture : la fenêtre monte (ou vient du bord, si elle y est collée) en grossissant, son contenu la suit, et son
	-- icône saute. Distances en pixels de la maquette
	Show = {
		Seconds = 0.3,
		Rise = 60,
		Side = 140,
		Body = 26,
		Icon = { Wait = 0.1, Seconds = 0.45, Scale = 0.35, Turn = 40 },
	},
	Margin = 24, -- place autour de la fenêtre pour ses contours et son pop
	Fill = 0.95, -- ordinateur : part de l'écran à ne pas dépasser (petite fenêtre de jeu)
	PhoneFill = 0.82, -- téléphone : part de l'écran que la fenêtre peut prendre…
	PhoneBoost = 1.45, -- …sans dépasser tant de fois l'échelle du reste de l'UI
}

-- Fenêtre latérale haute (Mes animaux, doc 04 §4.4) : ce qui change par rapport à Theme.Panel
Theme.TallPanel = {
	Radius = 24,
	Header = 100,
	TitleSize = 62,
	Close = 60,
	TitleX = 30, -- sans icône : le titre part du bord gauche, en minuscules, en relief
}

-- Mes animaux, sur ordinateur : toute la fenêtre réduite d'autant, pour laisser voir la base à côté
Theme.AnimalsPanelScale = 0.85

-- Ligne d'un animal (UIController/AnimalRow, doc 04 §4.4) : carte sombre à bord blanc, vignette brillante à la
-- couleur de la rareté, textes en Fredoka One. Full : Mes animaux ; Compact : téléphone et Vente
Theme.AnimalRow = {
	Radius = 18,
	Edge = 5, -- bord blanc
	Back = { "#262C47", "#0B0E1A" },
	Gap = 14, -- entre la vignette, les textes et les boutons
	ButtonRadius = 14,
	MinName = 20, -- un nom trop long rétrécit jusque-là
	Full = { Height = 160, Thumb = 128, Name = 38, Size = 23, Income = 31, Button = 57, ButtonText = 38 },
	Compact = {
		Height = 112,
		Thumb = 88,
		Name = 30,
		Size = 19,
		Income = 24,
		Button = 62,
		ButtonText = 32,
	},
	Fill = 1, -- part de la vignette que remplit l'animal…
	Outline = 2, -- …son contour noir (px)…
	OutlineCopies = 6, -- …fait de tant de silhouettes décalées
	-- Étincelles de la vignette : place (en part), taille (en part) et transparence
	Sparkles = {
		{ 0.14, 0.16, 0.36, 0 },
		{ 0.86, 0.2, 0.22, 0 },
		{ 0.13, 0.82, 0.2, 0.1 },
		{ 0.87, 0.8, 0.3, 0 },
	},
	Cane = 0.42, -- sucre d'orge au coin de la vignette d'un animal passé dans la machine, en part d'elle
	Section = 28, -- titre d'une partie de la liste
	PhoneConfirm = 50, -- téléphone : OUI / NON un peu moins hauts, la question tient au-dessus
	-- Grand bouton du bas (ÉQUIPER LES MEILLEURS, TOUT VENDRE) ; Gap : écart avec la liste
	Big = { Height = 92, Radius = 20, TextSize = 56, PhoneHeight = 60, PhoneText = 36, Gap = 14 },
	-- Valeur du sac, en haut de la Vente
	Value = { Height = 112, Icon = 76, Caption = 23, Amount = 46 },
	PhoneValue = { Height = 64, Icon = 44, Caption = 22, Amount = 32 },
}

-- Cadre sombre dans une fenêtre (UIKit.Well)
Theme.Well = {
	Radius = 16,
	Back = { "#262C47", "#0B0E1A" },
	Line = 3, -- liseré intérieur
	LineColor = "#4A4E60",
	Streaks = 0.3, -- force des reflets, par rapport aux boutons
}

-- Index (doc 04 §4.3) : mesures de l'écran, ordinateur puis téléphone. Right : colonne de droite ; Biome : largeur de
-- la carte d'un biome ; Tile : tuile d'un animal, lèvre comprise ; Bar, Total : hauteur des barres
export type IndexLook = {
	Size: Vector2,
	Gap: number,
	Right: number,
	Biome: number,
	BiomeText: number,
	Tile: Vector2,
	TileGap: number,
	TileText: number,
	RarityText: number,
	Animal: number, -- côté du cadre de l'animal
	Bar: number,
	Trail: number, -- traînée au bout de la barre
	Total: number,
	Book: number,
	Sheet: number, -- hauteur de la fiche de l'animal ; la récompense prend le reste
	Stage: number, -- hauteur de l'image de la fiche
	Name: number,
	Rarity: number,
	Income: number,
	RewardIcon: number,
	RewardName: number,
	Bonus: number,
	Button: number,
	Badge: { Size: number, X: number, Y: number, Rotation: number, TitleX: number, Gap: number? }, -- livre du bandeau
}
Theme.Index = {
	Columns = 4,
	Pad = 12, -- marge dans les cadres
	RowGap = 16,
	MinText = 14, -- un nom trop long rétrécit jusque-là
	Studs = 0.6, -- transparence ajoutée aux tenons des tuiles et des cartes
	BuildPerFrame = 2, -- aperçus d'animaux montés par image, pour ne pas figer le jeu
	Full = {
		Size = Vector2.new(1300, 800),
		Gap = 16,
		Right = 330,
		Biome = 196,
		BiomeText = 36,
		Tile = Vector2.new(158, 164),
		TileGap = 12,
		TileText = 27,
		RarityText = 25,
		Animal = 124,
		Bar = 46,
		Trail = 72,
		Total = 60,
		Book = 100,
		Sheet = 330,
		Stage = 176,
		Name = 42,
		Rarity = 29,
		Income = 26,
		RewardIcon = 148,
		RewardName = 34,
		Bonus = 38,
		Button = 84,
		Badge = { Size = 146, X = 72, Y = 48, Rotation = -6, TitleX = 156 },
	} :: IndexLook,
	Phone = {
		Size = Vector2.new(1200, 600),
		Gap = 14,
		Right = 290,
		Biome = 170,
		BiomeText = 31,
		Tile = Vector2.new(155, 146),
		TileGap = 10,
		TileText = 26,
		RarityText = 25,
		Animal = 108,
		Bar = 40,
		Trail = 60,
		Total = 46,
		Book = 78,
		Sheet = 244,
		Stage = 112,
		Name = 34,
		Rarity = 25,
		Income = 23,
		RewardIcon = 112,
		RewardName = 28,
		Bonus = 31,
		Button = 66,
		Badge = { Size = 104, X = 0, Y = 28, Rotation = -6, TitleX = 0, Gap = 34 },
	} :: IndexLook,
}

-- Carte de la rangée Noël (UIController/SleighCard). Tailles en px de la maquette ; places en parts de la carte
Theme.SleighCard = {
	Seed = 24,
	Scene = { Tall = 341 / 256, Y = 0.52 }, -- mini-décor, dans une case de la taille des autres biomes
	Moon = {
		X = 0.74,
		Y = 0.27,
		Size = 46,
		Color = "#FFE9B0",
		Crater = "#EBC98A",
		Halo = { { 1.9, 0.92 }, { 1.4, 0.84 } },
	},
	Stars = { Count = 11, Size = { 8, 16 }, Low = 0.42, Color = "#FFFFFF", Pace = 2.2 },
	Snow = { Count = 18, Size = { 3, 6 }, Speed = { 18, 42 }, Drift = 7 },
	Dust = { Count = 26, Rate = 28, Size = 7, Seconds = 0.8, Fall = 26 }, -- Size en studs, à l'échelle du traîneau
	Light = { Ambient = "#AEB8E6", Sun = "#FFF4DC", From = { 0.5, -1, -0.9 } },
	Fov = 20,
	Rows = 2, -- paires de rennes
	Length = 42, -- longueur de l'attelage avec elles (studs)
	-- Path : trois points { x, y, part de la largeur qu'occupe l'attelage }. Il sort entièrement de la carte à chaque bout
	Passes = {
		{
			Seconds = 3,
			Rest = 0.3,
			Front = false,
			Path = { { 1.8, 0.34, 0.7 }, { 0.6, 0.2, 0.72 }, { -0.7, 0.25, 0.75 } },
		},
		{
			Seconds = 2.8,
			Rest = 1.1,
			Front = true,
			Path = { { -1.4, 0.26, 1.0 }, { 0.4, 0.5, 1.15 }, { 1.7, 0.2, 1.3 } },
		},
	},
}

-- Carte d'un biome dans l'Index (doc 03 §3) : dégradé haut → bas, plus vif que son sol
Theme.BiomeCard = {
	Weather = { "#8FE9FF", "#E2552B" }, -- animaux des événements météo
	Mystery = { "#3B3A50", "#0D0C14" }, -- animaux mystère : le noir de leur œuf
	Exclusive = { "#5A6784", "#2A1418" }, -- animaux de la boutique : l'acier de leur œuf, fendu de rouge
	Christmas = { "#1E2C82", "#86A9F5" }, -- animaux des cadeaux du traîneau : la nuit de Noël (SleighCard)
	NewYear = { "#4A4FD0", "#141A52" }, -- animal du boss du Nouvel An : le ciel de son arène
	Meadow = { "#9BF56A", "#2FA81E" },
	Savanna = { "#FFE07A", "#E08A1E" },
	Jungle = { "#5FD86A", "#1B7A3A" },
	Desert = { "#FFEBA8", "#E39A4A" },
	Tundra = { "#E9F8FF", "#6FB4EE" },
	Swamp = { "#B4CF6A", "#5A7A2E" },
	Reef = { "#7DEBE6", "#1F7FB8" },
	Volcano = { "#FF9A4A", "#8E1E1E" },
	AncientRuins = { "#E8DCA6", "#8F7A42" },
	SkyPeaks = { "#D6F0FF", "#7C9CE6" },
	ShadowRealm = { "#9A6BE0", "#32205E" },
	Cosmos = { "#7C86F0", "#1E1F66" },
	Castle = { "#A9C4E8", "#4A6296" },
	FeudalJapan = { "#FFC9DE", "#E0628E" },
	PirateCove = { "#5FA8B8", "#1E4658" },
	CandyKingdom = { "#FFC6E6", "#F062A8" },
	DinoValley = { "#F2A66A", "#9E4A2A" },
	NeonCity = { "#8A6BFF", "#E0309A" },
	Inferno = { "#FF6A4A", "#7A1020" },
	Paradise = { "#FFF3C8", "#F0B94A" },
} :: { [string]: { string } }

-- Nom d'un animal dans ces lignes : dégradé haut → bas de sa rareté, clair en haut (lisible sur fond sombre)
Theme.RarityName = {
	Common = { "#FFFFFF", "#C9CED6" },
	Uncommon = { "#C9FFC4", "#4CE05A" },
	Rare = { "#BDE4FF", "#2E9BFF" },
	Epic = { "#E6CCFF", "#A24BFF" },
	Legendary = { "#FFF3B8", "#FFC21A" },
	Mythic = { "#FFC2C8", "#FF3B4E" },
	Exotic = { "#D4FFF8", "#18E6C8" },
	Ethereal = { "#FFD0F5", "#86DBFF" },
	Celestial = { "#FFF1B8", "#8FDBFF" },
	Secret = { "#FFFFFF", "#7C849C" },
	Divine = { "#FFE3F6", "#FF7BD5" },
	Omega = { "#E7C2FF", "#FF5A78" },
	Cosmic = { "#DCD0FF", "#8D6BFF" },
	Supreme = { "#FFF6DC", "#FF4A6E" },
	Weather = { "#BDF2FF", "#FFA066" },
	Mystery = { "#D2F9FF", "#FF6E8C" },
	Exclusive = { "#FFF1B8", "#FF7A1F" },
} :: { [string]: { string } }

-- Card (doc 04 §2)
Theme.Card = {
	NameSize = 34,
	NameMin = 22, -- un nom trop long rétrécit jusque-là
	RaritySize = 23,
	BurstTransparency = 0.66, -- rayons derrière l'objet
	Studs = 0.45, -- tenons du fond, plus discrets que sur un bouton
	Lip = 7,
	LipInk = 0.55, -- lèvre : bas du dégradé de la carte, tiré vers l'encre
	HoverScale = 1.03,
	HoverRotation = 2,
	Spot = 0.86, -- halo clair derrière un aperçu 3D (part du cadre)
	SpotTransparency = 0.55,
}

-- HUD (doc 04 §3) : tuiles carrées à lèvre 3D, pastille « ! », hotbar, engrenage
Theme.Hud = {
	Tile = 124,
	Icon = 0.84, -- part de la tuile : l'icône déborde un peu derrière le nom
	IconY = 0.42, -- centre de l'icône
	IconHover = { Scale = 1.12, Rotation = -8 }, -- au survol, l'icône grossit et penche
	LabelSize = 29,
	MobileHeight = 600, -- écran tactile moins haut que ça = téléphone
	Gap = 14,
	Edge = 12, -- marge avec le bord de l'écran, dans la maquette
	-- Téléphone à encoche : part de la bande réservée sur les côtés qu'on reprend. Les tuiles, à mi-hauteur,
	-- s'arrêtent à l'encoche ; la Range et l'argent, dans le coin, vont plus loin.
	NotchTiles = 0.2,
	NotchStats = 0.7,
	Badge = 34,
	Slot = 84,
	Gear = 68, -- Paramètres, à droite de la Range
	Stat = { Row = 82, Icon = 76, Text = 70, Gap = 6 }, -- Range et argent
	-- Jauge des sucres d'orge, jusqu'au prix de la machine ; Glow et Beat : lueur qui bat quand elle est pleine
	Candy = { Width = 220, Height = 62, Glow = 0.78, Beat = 0.7 },
	Boost = { Width = 280, TextSize = 54 }, -- compte à rebours du x2 Range : les chiffres seuls, sans cadre
	Luck = { Width = 460, TextSize = 44 }, -- chance offerte à tout le serveur (/luck), à droite de l'argent
}

-- Événements météo (doc 04 §3) : compte à rebours en bas à droite, titre plein écran au début, affiche du lobby
Theme.Weather = {
	Timer = { Width = 420, Height = 96, Icon = 92, Time = 60, Name = 26, Calm = 30, CalmIcon = 54, Hurry = 15 },
	TimerPhoneY = 0.02, -- sur téléphone, le bouton de saut est en bas à droite : le compteur monte en haut
	Banner = { Y = 0.27, Icon = 190, Over = 38, Title = 104, Detail = 40, Seconds = 4.2, Band = 250 },
	Guest = { Size = 118, Stay = 6 }, -- annonce : l'animal dans son médaillon, et combien de temps elle reste
	-- Affiche du lobby (30 × 12,6 studs) : à gauche l'événement et son temps, à droite une carte par animal
	Board = {
		PixelsPerStud = 44,
		MaxDistance = 300,
		Pad = 30,
		Title = 88,
		TitleY = 96,
		Chip = { Height = 54, Text = 34, Pad = 22 },
		Clock = { Y = 212, Height = 206, Icon = 190, When = 40, Time = 92, Zoom = 1.5 },
		Bar = { Y = 448, Height = 60 },
		-- En attente : bleu nuit, cartes assombries ; Near : « ça commence bientôt » dans les dernières secondes
		Waiting = { Main = "#46558F", Dark = "#10162E", Shade = 0.45, Near = 60 },
		Card = {
			Width = 296,
			Gap = 26,
			Animal = 284,
			Top = 44,
			Base = 128,
			Name = 46,
			Rarity = 40,
			Float = { Pixels = 10, Seconds = 1.8 },
		},
	},
}

-- Panneau de rappel du prochain event (ReminderController, Config/Reminder)
Theme.Reminder = {
	PixelsPerStud = 52.8,
	MaxDistance = 300,
	Back = "#2E5FA8",
	Pad = 20,
	Title = 58,
	Clock = { Y = 88, Height = 132, Icon = 122, When = 30, Time = 62 },
	Strip = { Height = 78, Icon = 58, Text = 40 },
}

-- Classements du lobby (doc 04 §3) : podium des 3 premiers, 7 lignes, et la place du joueur en bas
Theme.Leaderboard = {
	PixelsPerStud = 44,
	MaxDistance = 300,
	Back = { "#262C47", "#0B0E1A" },
	Head = { Title = 78, Detail = 38, Pad = 26 },
	Pad = 16,
	-- Podium, de gauche à droite : 2e, 1er, 3e. Height : marche ; Avatar : diamètre, posé à cheval sur la marche
	Podium = {
		Height = 236,
		Gap = 8,
		Overlap = 16,
		Name = 27,
		Value = 34,
		Badge = 42,
		Crown = 62,
		Rays = 330,
		RaysSeconds = 26,
		Places = {
			{ Rank = 2, Width = 154, Height = 100, Avatar = 86, Fill = "#B4BBC8" },
			{ Rank = 1, Width = 163, Height = 112, Avatar = 100, Fill = "#FFC21A" },
			{ Rank = 3, Width = 154, Height = 90, Avatar = 86, Fill = "#E08A4A" },
		},
	},
	Row = {
		Height = 46,
		Gap = 6,
		Y = 12,
		Rank = 46,
		Avatar = 36,
		Text = 32,
		Min = 22,
		Value = 160,
		Colors = { "#39416B", "#2A3050" },
		Mine = { "#3FA8FF", "#1273EE" }, -- sa propre ligne
	},
	Me = { Height = 64, Text = 34, Fill = "#2F9BFF" },
	Empty = 0.55, -- transparence d'une place que personne n'occupe
	New = 0.25, -- durée du « pop » d'une place qui change de joueur
}

-- Admin abuse (AdminController) : grande bannière en travers de l'écran, une par cadeau ou annonce
Theme.Admin = {
	Order = 41, -- devant le titre de la météo
	Y = 0.36, -- sous les toasts, qui descendent du haut
	Band = 270,
	Pad = 24,
	Width = 1500, -- plus long : le texte rétrécit, puis passe sur deux lignes
	Over = 38,
	Main = 104,
	MainHeight = 126,
	Lines = 60, -- taille la plus grande d'un texte sur deux lignes
	Min = 24,
	Detail = 38,
	Stroke = 7,
	Seconds = 4.2,
	SaySeconds = 7, -- un message se lit
	Wait = 40, -- retenue par une scène ou un menu plus longtemps que ça, elle est oubliée (s)
	Looks = {
		Cash = { Main = "#22A84C", Dark = "#0C4A22", Light = "#C9FFD8" },
		Berry = { Main = "#E8456B", Dark = "#5E1230", Light = "#FFD9E2" },
		Boost = { Main = "#FF6A2B", Dark = "#6B2208", Light = "#FFE3B0" },
		Luck = { Main = "#F2A900", Dark = "#6B4200", Light = "#FFF1A8" },
		Rain = { Main = "#8A3FFC", Dark = "#2E1466", Light = "#E6D4FF" },
		Say = { Main = "#2F7BE8", Dark = "#12305E", Light = "#D6E8FF" },
	} :: { [string]: { Main: string, Dark: string, Light: string } },
}

-- Animaux mystère (doc 04 §3) : le « ¿ » aux fantômes cyan et rouge (UI/MysteryMark), l'annonce, les bandes de l'écran
Theme.Mystery = {
	Mark = {
		Text = 0.98, -- taille du signe, en part du cadre
		Ghosts = { "#35E6FF", "#FF2E57" },
		Split = 0.085, -- écart d'un fantôme, en part du cadre
		Every = { 0.8, 2.2 }, -- il saute toutes les … (s)
		Jumps = 4,
		Jump = 0.1,
		Frame = 0.06,
	},
	Guest = { Size = 118, Stay = 6 },
	ScreenOrder = 90, -- les bandes passent devant le HUD
}

-- Panneau de retour : gain hors ligne (UIController/WelcomeBack, doc 04 §4.8). Positions depuis le haut du corps
Theme.WelcomeBack = {
	Size = Vector2.new(760, 560),
	Look = { Radius = 24, Header = 100, TitleSize = 62, Close = 60, TitleX = 30 },
	Delay = 1, -- après le chargement des données
	HintY = 14,
	HintSize = 34,
	BandY = 78,
	BandHeight = 132,
	BandTransparency = 0.72,
	Icon = 104,
	AmountSize = 84,
	CountSeconds = 0.9,
	AwayY = 226,
	AwaySize = 38,
	Button = Vector2.new(340, 96),
	Double = Vector2.new(340, 96), -- bouton « x2 », à droite du premier quand il est proposé
	Side = 16, -- marge des deux boutons
	ButtonBottom = 14,
}

-- Icônes d'un gain encaissé, du bouton au compteur du HUD (UI/FlyIcons)
Theme.FlyIcons = {
	Order = 60,
	Count = 12,
	Size = 64,
	Spread = 190,
	BurstSeconds = 0.25,
	Stagger = 0.035,
	FlySeconds = 0.45,
}

-- Message affiché tant que le menu de Roblox est ouvert (LeaveController, doc 04 §4.9)
Theme.Leave = {
	Order = 110, -- au-dessus de toute l'UI du jeu
	Lines = { 0.115, 0.885 }, -- centre de chaque ligne, en part de l'écran
	Width = 0.84, -- part de l'écran, au plus…
	Height = 0.1, -- …et hauteur des lettres
	TextSize = 100, -- taille dans la maquette, avant mise à l'échelle
	Margin = 20, -- place pour le contour et la respiration
	Stroke = 9,
	Keys = 12,
	Hues = 0.78, -- du rouge au violet
	Saturation = 0.72,
	Drift = 0.12, -- tours de teinte par seconde
	Beat = 0.015,
	BeatSpeed = 3,
}

-- UnlockPopup (doc 04 §2)
Theme.Unlock = {
	Seconds = 8,
	Width = 430,
	Height = 168,
	Zoom = 1.6, -- toute la popup agrandie d'autant (688 × 269 à l'écran)
	Y = 0.025, -- haut de la popup, en part de l'écran
	Drop = 60, -- elle tombe de cette hauteur
	ToastGap = 24, -- tant qu'elle est là, les messages passent dessous, à cette distance
	PhoneFactor = 1.1,
	Title = 25,
	TitleMin = 17,
}

-- Messages courts (UIKit.Toast, doc 04 §2) : plaque brillante à tenons, icône qui déborde à gauche avec
-- sa pastille (croix, coche), précision facultative dans une étiquette encre à cheval sur le bas
Theme.Toast = {
	Max = 3, -- messages affichés en même temps
	Y = 0.2, -- haut de la pile, en part de l'écran…
	MenuY = 0.06, -- …et quand un menu est ouvert : au-dessus de sa fenêtre
	Gap = 16,
	Height = 70,
	Lip = 7,
	TextSize = 36,
	MinTextSize = 24, -- un long message rétrécit jusque-là…
	MaxTextWidth = 860, -- …pour tenir dans cette largeur
	Pad = 34,
	Icon = { Size = 96, X = 34, Y = 0.46, Rotation = -8, TextX = 98, PopDelay = 0.08 },
	Mark = { Size = 40, X = 0.82, Y = 0.8 }, -- pastille, en part de l'icône
	Detail = { Height = 40, TextSize = 25, Pad = 20, Overlap = 13 },
	Drop = 46, -- le message tombe de cette hauteur (pixels de la maquette)
	Shake = { Pixels = 12, Seconds = 0.3 }, -- refus : le message secoue la tête
	-- Couleur de fond, icône et pastille de chaque sorte de message
	Kinds = {
		error = { Fill = "#FF4040", Icon = "Cross", Mark = "Cross", Shake = true },
		success = { Fill = "#2BD94A", Icon = "Check", Mark = "Check" },
		info = { Fill = "#8A3FFC", Icon = "Clock" },
		announce = { Fill = "#FFC21A", Icon = "Clover" },
		-- Un animal d'événement est dans le couloir (WeatherController) : l'icône est l'animal lui-même
		Snow = { Fill = "#4FA8E8", Icon = "WeatherSnow" },
		Sleigh = { Fill = "#D8323C", Icon = "WeatherSleigh" },
		Meteors = { Fill = "#F2683C", Icon = "WeatherMeteors" },
		Mystery = { Fill = "#33313F", Icon = "Clock" }, -- MysteryController : l'icône est le « ¿ »
	} :: { [string]: { Fill: string, Icon: string, Mark: string?, Shake: boolean? } },
}

-- Message de prise au retour à la base (UI/CatchBanner, doc 04 §2) : plaque à tenons aux couleurs de la rareté,
-- animal dans un médaillon qui déborde à gauche, étiquettes à cheval sur les bords. Pixels de la maquette
Theme.CatchBanner = {
	Y = 0.085, -- haut de la plaque, en part de l'écran
	Height = 112,
	Lip = 8,
	TextX = 152, -- début du nom, à droite du médaillon
	Pad = 40,
	MinWidth = 520,
	Name = { Size = 50, Min = 26, MaxWidth = 960 },
	Medal = { Size = 170, X = 50, Y = 0.5, Animal = 1.06, Rotation = -6, PopDelay = 0.1, SpinSeconds = 14 },
	Chip = { Height = 42, TextSize = 25, Pad = 20, Gap = 10, Overlap = 20, Icon = 46, PopDelay = 0.2, PopStep = 0.12 },
	Top = { Height = 40, TextSize = 25, Overlap = 22 }, -- « TU AS CAPTURÉ »
	Drop = 60, -- la plaque tombe de cette hauteur
}

-- Nom sur deux lignes dans une petite case (UIKit.fitName) : seulement s'il faudrait le réduire sous `Keep` ; chaque
-- ligne fait alors au plus `Size` de la taille normale
Theme.TwoLines = { Keep = 0.72, Size = 0.8 }

-- Épaisseur du contour de texte selon la taille de police (maquette 1920×1080)
Theme.Stroke = {
	{ UpTo = 22, Thickness = 2.5 },
	{ UpTo = 34, Thickness = 3 },
	{ UpTo = 56, Thickness = 4 },
	{ UpTo = math.huge, Thickness = 5 },
}

-- Quêtes du jour (UIController/Quests, doc 04 §4.10), ordinateur puis téléphone. Side : colonne de Kitsu ;
-- Chest : tuiles des coffres ; Row : lignes des quêtes
Theme.Quests = {
	Full = {
		Size = Vector2.new(1240, 780),
		Side = 310,
		Gap = 18,
		Kitsu = 410, -- image en pied, coupée par les bords de sa plaque
		Bubble = { Height = 132, TextSize = 29 },
		Chest = { Height = 252, Icon = 142, Name = 27, Button = 52, Reward = 48 },
		Row = { Height = 122, Icon = 92, Text = 34, Bar = 38, Gap = 12, Swap = Vector2.new(116, 44), SwapText = 22 },
	},
	Phone = {
		Size = Vector2.new(1120, 560),
		Side = 220,
		Gap = 12,
		Kitsu = 300,
		Bubble = { Height = 104, TextSize = 22 },
		Chest = { Height = 172, Icon = 92, Name = 22, Button = 42, Reward = 36 },
		Row = { Height = 80, Icon = 58, Text = 25, Bar = 26, Gap = 8, Swap = Vector2.new(104, 34), SwapText = 17 },
	},
	-- Couleur d'une quête, selon sa famille (Config/Quests.Families) : chasse, adresse, entraînement et argent
	Families = { "#FF6A2B", "#2F9BFF", "#2BD94A" },
	-- Plaque d'un coffre selon son état
	Current = "#8A3FFC",
	Ready = "#FFC21A",
	Dim = "#8A8FA3", -- teinte d'un coffre pas encore atteint
}

-- Quête de Noël (UIController/SeasonQuest) : page du même menu. Columns × 2 cartes d'animaux, une barre, six récompenses.
-- Tab : onglets dans le bandeau, à la place du titre
Theme.SeasonQuest = {
	Full = {
		Columns = 3,
		Gap = 14,
		Card = 192,
		Animal = 142,
		Name = 27,
		Tag = 20,
		Check = 40,
		Bar = 36,
		StepGap = 10,
		Icon = 82,
		Label = 23,
		Button = 42,
		Tab = { X = 118, Width = 350, Height = 46, Gap = 12 },
	},
	Phone = {
		Columns = 3,
		Gap = 9,
		Card = 134,
		Animal = 92,
		Name = 22,
		Tag = 16,
		Check = 30,
		Bar = 26,
		StepGap = 8,
		Icon = 56,
		Label = 19,
		Button = 34,
		Tab = { X = 150, Width = 330, Height = 46, Gap = 10 },
	},
	Side = "#D9263A", -- plaque du Père Noël
	Cards = { "#D9263A", "#1F9A54" }, -- animaux trouvés : rouge, vert
	Bar = "#2BD94A",
	Ready = "#FFC21A",
}

-- Résolutions 2027 (UIController/NewYearQuest) : deux colonnes de quatre cartes, une barre, quatre récompenses. Wide : largeur
-- de celle de l'épée, en part des autres. Onglets : ceux de Theme.SeasonQuest
Theme.NewYear = {
	Full = {
		Gap = 12,
		Side = 290, -- colonne des grosses récompenses
		Bar = 16, -- la barre de défilement
		Node = 40,
		Road = 14,
		Card = 146,
		Gift = 112,
		Top = 8,
		Title = 28,
		Text = 21,
		Line = 30,
		Check = 50,
		Take = Vector2.new(132, 54),
	},
	Phone = {
		Clock = 38, -- Kitsu laisse sa place à la frise : le temps qui reste passe sous les récompenses
		Gap = 8,
		Side = 250,
		Bar = 14,
		Node = 38,
		Road = 12,
		Card = 142,
		Gift = 112,
		Top = 6,
		Title = 30,
		Text = 25,
		Line = 28,
		Check = 48,
		Take = Vector2.new(150, 58),
	},
	Side = "#2A3FA0", -- plaque de Kitsu, et de l'épée
	PetSide = "#6B3BE0",
	SwordShare = 0.58, -- hauteur de la plaque de l'épée, en part de la colonne
	Tilt = -28, -- degrés
	Cards = { "#6B3BE0", "#2489E8", "#1BA38B" }, -- cartes selon la famille de la quête : boss, adresse, entraînement
	Storm = { Tint = "#8CCBFF", Rim = "#19F0FF" }, -- monstre électrique du Titan : sa teinte, son contour
	Zoom = 1.25, -- cadre d'une image de quête, en parts de la place libre ; un modèle laisse du vide autour de lui
	IconZoom = 0.82,
	SwordZoom = 1.3,
	Kept = "#2FBF4A", -- quête réussie
	Bar = "#FFC21A",
	Ready = "#FFC21A",
}

-- Chances d'un achat au hasard (UIController/OddsPanel)
Theme.Odds = {
	Size = Vector2.new(700, 720),
	PhoneSize = Vector2.new(700, 460),
	Row = 38,
	Text = 24,
	Column = 128, -- largeur d'une colonne de %
}

-- Ce qui est sorti de plusieurs œufs (UIController/HatchPanel) : Columns vignettes par ligne
Theme.Hatch = {
	Size = Vector2.new(960, 520),
	PhoneSize = Vector2.new(960, 480),
	Columns = 5,
	Tile = Vector2.new(170, 186),
	Gap = 12,
	Thumb = 124,
	NameSize = 22,
	DetailSize = 20,
	Every = 0.09, -- elles arrivent l'une après l'autre (s)
	Few = { Count = 3, Scale = 1.5, Height = 340 }, -- petit lot : vignettes plus grandes, sur une seule ligne
}

-- Cadeaux (UIController/GiftPanel)
Theme.Gift = {
	Size = Vector2.new(900, 620),
	PhoneSize = Vector2.new(900, 460),
	Row = 112,
	Portrait = 82,
	Button = 168,
	ButtonHeight = 42,
}

-- Flamme du jour (UIController/Daily, doc 04 §4.12). Top : la flamme, ce qu'il doit faire, son gel et son bonus. Track : la frise,
-- de haut en bas : les cases des œufs, la barre de feu et ses jalons, le jour, le bonus gagné (UIController/DailyTrack).
-- Day, Card : largeur et hauteur d'une case ; BigDay, BigCard : celles d'un grand œuf ; Walker : la flamme qui avance
Theme.Daily = {
	Full = {
		Size = Vector2.new(1240, 800),
		Gap = 14,
		Rule = 24,
		Button = 80,
		Top = {
			Height = 130,
			Flame = 158,
			Number = 66,
			NumberY = 0.62,
			Title = 50,
			Line = 28,
			Freeze = { Width = 136, Icon = 74, Text = 24 },
			Bonus = { Width = 330, Title = 24, Amount = 58, Text = 22, Icon = 58 },
		},
		Track = {
			Height = 424,
			Pad = 16,
			Day = 158,
			BigDay = 218,
			Gap = 12,
			Card = 196,
			BigCard = 232,
			Egg = 124,
			BigEgg = 162,
			Bar = 42,
			Node = 54,
			BigNode = 70,
			Walker = 104,
			Promise = 24,
			BigPromise = 31,
			Label = 25,
			Chip = 38,
			ChipText = 26,
			Arrow = 46,
			Open = true, -- bouton OUVRIR dans la case du jour
		},
	},
	Phone = {
		Size = Vector2.new(1120, 560),
		Gap = 8,
		Rule = 21,
		Button = 58,
		Top = {
			Height = 84,
			Flame = 100,
			Number = 44,
			NumberY = 0.62,
			Title = 36,
			Line = 23,
			Freeze = { Width = 104, Icon = 46, Text = 19 },
			Bonus = { Width = 270, Title = 19, Amount = 42, Text = 18, Icon = 42 },
		},
		Track = {
			Height = 272,
			Pad = 10,
			Day = 140,
			BigDay = 186,
			Gap = 10,
			Card = 118,
			BigCard = 132,
			Egg = 74,
			BigEgg = 92,
			Bar = 28,
			Node = 38,
			BigNode = 48,
			Walker = 70,
			Promise = 20,
			BigPromise = 25,
			Label = 21,
			Chip = 28,
			ChipText = 21,
		},
	},
	-- Case : œuf à ouvrir, à venir, déjà ouvert, et les grands (selon leur promesse)
	Today = "#FFC21A",
	Next = "#8A3FFC",
	Done = "#4A4E60",
	Big = { Ruby = "#FF3B4E", Rainbow = "#8A3FFC", Diamond = "#2F9BFF" },
	Lit = "#FF6A2B", -- jalon allumé
	Dim = "#8A8FA3", -- jalons éteints
	Weak = "#B9A2A6", -- teinte de la flamme pas encore ravivée
	Frost = "#8FD8FF", -- texte du gel en réserve
	Soft = "#C9CDE0",
	Back = { "#2A1638", "#4A1B2E", "#7A2C1C" }, -- fond de la frise : la nuit, et la lueur du feu en bas
	-- Feu qui coule dans la barre (tools/ui/flame_track.py) : secondes pour une longueur d'image
	Fire = { Image = "rbxassetid://118580984637914", Aspect = 8, Seconds = 2.4 },
	Jump = 4, -- jours passés d'un coup par une flèche
	-- La flamme avance d'un jour, ou recule après un jour raté ; Hold : on la regarde encore avant que l'œuf n'éclose
	Walk = { Wait = 0.45, Seconds = 0.9, Sparks = 18, Hold = 1.1 },
	-- Le gel sauve la flamme (UIController/DailyRescue), en secondes : elle faiblit (Falter : Shrink, sa taille ; Shiver, son
	-- tremblement), le flocon bondit (Leap ; Arc : hauteur de la courbe ; Grow : il grossit), puis se balance derrière
	-- elle (Hold, Sway en degrés) et s'efface (Fade). Trail.Size, Crystal : grains de givre, en part du flocon et de la
	-- flamme. Swell, Shield, Reach : flamme, bouclier et anneau, en part de la flamme
	Rescue = {
		Wait = 0.5,
		Falter = 0.8,
		Shrink = 0.78,
		Shiver = 34,
		Leap = 0.55,
		Arc = 70,
		Grow = 1.5,
		Trail = { Every = 0.02, Seconds = 0.6, Size = 0.95 },
		Swell = 1.35,
		Ring = 6,
		Reach = 2.1,
		Crystals = 18,
		Crystal = 0.5,
		Shield = 1.55,
		Sway = 8,
		Hold = 1.2,
		Fade = 0.4,
		Colors = { "#8FD8FF", "#FFFFFF", "#4FA8E8" },
	},
	-- Braises autour de la flamme (UI/EggAura)
	Embers = {
		Halo = { Color = "#FF7A1F", Size = 2, Beat = 0.6, Transparency = 0.25 },
		Grains = {
			Motion = "Rise",
			Image = "Glow",
			Colors = { "#FFF07A", "#FFB02E", "#FF6A2B" },
			Count = 10,
			Seconds = 1.7,
			Size = { 0.12, 0.26 },
			Reach = 1,
		},
	},
	-- Œufs surprise (demande de Chouaib, 23 déc.) : une silhouette en relief avec un « ? », et une aura à chacun. Model :
	-- forme (Assets/Eggs) ; Body, Rim : sa couleur et son contour ; Mark : taille du « ? » en part de l'icône ; aura :
	-- UI/EggAura. Ambient : lumière d'ambiance (0 à 255), assez basse pour que le relief se lise. Mêmes œufs devant la
	-- base (Config/BaseEgg)
	Egg = { Mark = 0.48, MarkY = 0.56, Ambient = 98 },
	Eggs = {
		-- Premiers jours : une source fraîche, des étincelles qui montent
		FlameSpark = {
			Promise = "Gold", -- au moins cette mutation
			Model = "WobblyJelly",
			Body = "#1B7F96",
			Rim = "#E8FFFD",
			Halo = { Color = "#00C8FF", Size = 2.3, Beat = 0.5, Transparency = 0.15 },
			Grains = {
				Motion = "Rise",
				Image = "Sparkle",
				Colors = { "#FFFFFF", "#B8FFF6", "#7DEBFF" },
				Count = 10,
				Seconds = 2.2,
				Size = { 0.3, 0.55 },
				Reach = 1.1,
			},
		},
		-- L'herbe et la lumière
		FlameWarm = {
			Promise = "Gold", -- au moins cette mutation
			Model = "Bunny",
			Body = "#2C7D3A",
			Rim = "#EFFFD6",
			Halo = { Color = "#6BFF5C", Size = 2.3, Beat = 0.6, Transparency = 0.15 },
			Grains = {
				Motion = "Rise",
				Image = "Sparkle",
				Colors = { "#FFFFFF", "#E2FFB0", "#9BFF7D" },
				Count = 12,
				Seconds = 2,
				Size = { 0.3, 0.55 },
				Reach = 1.1,
			},
		},
		-- Une braise, des feux qui montent
		FlameHot = {
			Promise = "Gold", -- au moins cette mutation
			Model = "Fox",
			Body = "#B4481A",
			Rim = "#FFE9B8",
			Halo = { Color = "#FF8A1F", Size = 2.4, Beat = 0.8, Transparency = 0.1 },
			Grains = {
				Motion = "Rise",
				Image = "Glow",
				Colors = { "#FFF07A", "#FFB02E", "#FF5A3B" },
				Count = 14,
				Seconds = 1.8,
				Size = { 0.24, 0.46 },
				Reach = 1.1,
			},
		},
		-- L'énergie violette, qui tourne
		FlameWild = {
			Promise = "Gold", -- au moins cette mutation
			Model = "IcicleHedgehog",
			Body = "#5B2A9C",
			Rim = "#F0DCFF",
			Halo = { Color = "#A23CFF", Size = 2.4, Beat = 0.9, Transparency = 0.1 },
			Grains = {
				Motion = "Orbit",
				Image = "Sparkle",
				Colors = { "#FFFFFF", "#E3B8FF", "#B56BFF" },
				Count = 14,
				Seconds = 3,
				Size = { 0.24, 0.46 },
				Reach = 0.62,
			},
		},
		-- Tous les 7 jours : le géant, des feux qui tournent autour
		FlameGiant = {
			Promise = "Ruby", -- au moins cette mutation
			Model = "BlueflameWolf",
			Body = "#9C1C48",
			Rim = "#FFC94D",
			Halo = { Color = "#FF1F1F", Size = 2.4, Beat = 0.9, Transparency = 0.1 },
			Grains = {
				Motion = "Orbit",
				Image = "Glow",
				Colors = { "#FFF07A", "#FFB02E", "#FF5A3B" },
				Count = 18,
				Seconds = 3.2,
				Size = { 0.26, 0.5 },
				Reach = 0.62,
			},
		},
		-- Tous les 14 jours : toutes les couleurs autour de lui
		FlameRainbow = {
			Promise = "Rainbow", -- au moins cette mutation
			Model = "SolarLion",
			Body = "#3A3F8F",
			Rim = "#FFFFFF",
			Halo = { Color = "#FF5AD9", Size = 2.4, Beat = 1, Transparency = 0.1 },
			Grains = {
				Motion = "Orbit",
				Image = "Glow",
				Colors = { "#FF4D6D", "#FFB02E", "#FFF07A", "#5CFF8A", "#4DC3FF", "#B56BFF" },
				Count = 18,
				Seconds = 3,
				Size = { 0.26, 0.5 },
				Reach = 0.62,
			},
		},
		-- Tous les 30 jours : la glace et ses éclats
		FlameDiamond = {
			Promise = "Diamond", -- au moins cette mutation
			Model = "NineTailedVixen",
			Body = "#2F86C9",
			Rim = "#FFFFFF",
			Halo = { Color = "#B8F1FF", Size = 2.5, Beat = 0.7, Transparency = 0.05 },
			Grains = {
				Motion = "Orbit",
				Image = "Sparkle",
				Colors = { "#FFFFFF", "#DDFBFF", "#9BE8FF" },
				Count = 18,
				Seconds = 3.4,
				Size = { 0.3, 0.56 },
				Reach = 0.62,
			},
		},
	},
}

-- Coffre gratuit (UIController/FreeChest, doc 04 §4.11). Left : plaque du coffre ; Step : cartes des deux étapes
Theme.FreeChest = {
	Full = {
		Size = Vector2.new(1080, 680),
		Left = 380,
		Gap = 18,
		Chest = 272,
		Reward = { Height = 92, Icon = 84, Text = 38 },
		Step = { Icon = 120, Title = 40, Text = 27, Button = 168 },
		Open = { Height = 84, TextSize = 48 },
	},
	Phone = {
		Size = Vector2.new(1000, 520),
		Left = 290,
		Gap = 12,
		Chest = 170,
		Reward = { Height = 66, Icon = 60, Text = 25 },
		Step = { Icon = 82, Title = 32, Text = 22, Button = 150 },
		Open = { Height = 64, TextSize = 36 },
	},
}

-- Durées (doc 04 §6)
Theme.Motion = {
	Open = 0.2,
	Close = 0.12,
	Hover = 0.12,
	Click = 0.15,
	Pulse = 0.18,
	HoverScale = 1.05,
	HoverGrow = 20, -- gain de largeur le plus grand au survol, en pixels (un bouton large sortirait de sa fenêtre)
	ClickScale = 0.95,
	PulseScale = 1.15,
	FloatSeconds = 0.8,
	FloatPixels = 60,
	ToastIn = 0.25,
	ToastStay = 3,
	ShakePixels = 8, -- refus : le bouton tremble
	ShakeSeconds = 0.25,
}

return Theme
