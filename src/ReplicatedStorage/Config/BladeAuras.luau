--!strict
-- Auras des lames (doc 07 §3 bis, doc 03 §4 bis) : plus la lame est rare et haute dans l'échelle, plus
-- son aura a de couches. Commun : rien. Peu commun : un reflet. Rare : une matière visible (braises,
-- eau, givre). Épique : deux ou trois matières et une lumière. Légendaire et plus : en plus, deux
-- lumières qui se poursuivent autour de la lame, toujours plus grandes. Jamais de cercle dessiné.
-- Les mêmes réglages servent en main (Shared/BladeAura : ParticleEmitter) et dans la carte du shop
-- (UI/AuraSprites : un ViewportFrame n'affiche pas les particules, on les dessine en images).
--
-- Repère de la lame : prise à l'origine, lame vers +Y, tranchant vers −Z. From / To : parts de la
-- longueur de la lame au-dessus de la prise (1 = la pointe). Tailles en studs, vitesses en studs/s,
-- Rise = accélération vers le haut du monde (négatif : tombe).

-- Deux lumières qui se poursuivent autour de la lame en laissant une traînée (Légendaire et plus)
export type Wisps = {
	Colors: { { string } }, -- une suite de couleurs par lumière, de la tête à la queue
	Size: number, -- diamètre de la tête (studs) ; la traînée en découle (BladeAuras.Wisp)
	Radius: number, -- distance moyenne à l'axe de la lame (studs)
	Turns: number, -- tours par seconde, en moyenne
	Tail: number, -- durée de la traînée (secondes)
	Reach: number?, -- et sa longueur maximum (studs) : sinon elle s'étire quand le joueur court
	From: number?, -- zone de la lame parcourue
	To: number?,
	Brightness: number, -- lumière portée par chaque tête
	Range: number,
}

-- Nappe d'un élément (eau…) : un seul dessin animé en boucle, posé sur l'axe de la lame et tourné vers la
-- caméra, en tronçons pour suivre la courbe de la lame et fouetter derrière elle. Tout y suit le même
-- courant ; ne pas lui ajouter de couches par-dessus (tools/vfx/element_sheath.py)
export type Sheath = {
	Images: { string }, -- planches, dans l'ordre
	Columns: number, -- cases par planche
	Rows: number,
	Cell: { number }, -- largeur et hauteur d'une case (pixels)
	Rate: number, -- images par seconde
	Left: number, -- bord gauche de la case, en studs depuis la prise (la pointe est à droite)
	Width: number, -- largeur de la case (studs)
	Slices: number, -- tronçons
	Overlap: number, -- pixels débordant sur le tronçon voisin (sinon une fente s'ouvre dans la courbe)
	Bend: { From: number, To: number, Depth: number }, -- cambrure de la lame vers son dos (studs)
	Lag: number, -- retard sur la lame quand elle bouge (secondes)
	MaxLag: number, -- et écart maximum de la pointe (degrés)
	Rise: boolean?, -- le haut du dessin reste côté ciel (flammes qui montent, lave qui coule)
}

export type Layer = {
	Texture: string, -- clé de BladeAuras.Textures
	Color: { string }, -- de la naissance à la fin ; avec Mix, une couleur par particule
	Mix: boolean?,
	Emission: number, -- LightEmission (bas pour la fumée : elle disparaîtrait sur l'herbe vive)
	Rate: number, -- particules par seconde
	Lifetime: { number }, -- min, max
	Size: { number }, -- tailles au fil de la vie, à intervalles réguliers
	Speed: { number }, -- min, max, dans toutes les directions
	Rise: number,
	Spin: number, -- rotation max (degrés/s)
	Upright: boolean?, -- toujours à l'endroit (gouttes)
	Transparency: number, -- la plus forte opacité atteinte
	FadeIn: number, -- à cette part de la vie
	Locked: boolean?, -- collée à la lame (éclairs, fissures)
	From: number?,
	To: number?,
}

export type Light = { Color: string, Brightness: number, Range: number, Pulse: number? } -- Pulse : battements/s

export type Aura = {
	Layers: { Layer },
	Wisps: Wisps?,
	Sheath: Sheath?,
	Light: Light?,
	Front: number, -- demi-largeur de la zone d'émission côté tranchant (−Z), en studs
	Back: number, -- et côté dos (+Z)
}

local BladeAuras = {}

-- Dessinées par tools/vfx/blade_aura_textures.py ; Wisp : tools/vfx/dummy_textures.py ; Sparkle :
-- tools/vfx/slash_textures.py. Toutes blanches, teintées par la couche.
BladeAuras.Textures = {
	Glow = "rbxassetid://118302110181074",
	Drop = "rbxassetid://108980486604000",
	Bolt = "rbxassetid://93802051200165",
	Flake = "rbxassetid://130781708025931",
	Shard = "rbxassetid://74102538801183",
	Crack = "rbxassetid://73927595304642",
	Halo = "rbxassetid://85190965266342", -- sans cœur : derrière la lame, dans les cartes du shop
	Wisp = "rbxassetid://111703567174237",
	Sparkle = "rbxassetid://130549754202306",
} :: { [string]: string }

-- Les deux lumières (Aura.Wisps). Leur chemin n'est pas un cercle : la distance, la vitesse et la
-- hauteur varient chacune à leur rythme, l'une monte quand l'autre descend.
BladeAuras.Wisp = {
	Near = 0.55, -- au plus près de la lame (part du rayon)
	Breath = 0.31, -- va-et-vient entre Near et 1, par seconde
	Climb = 0.16, -- montées et descentes par seconde
	Drift = 0.55, -- avance ou retard sur le tour régulier (radians)
	DriftRate = 0.23,
	-- Traînée en main : une lueur large et douce, et un fil clair au milieu (parts de la taille)
	Texture = "rbxassetid://122951050741561", -- aura_streak
	Glow = { Width = 1.4, Emission = 0.3, Brightness = 1.6, Transparency = { 0.05, 0.4, 1 } },
	Core = { Width = 0.5, Emission = 0.5, Brightness = 1.9, Transparency = { 0, 0.2, 1 } },
	Shape = { 0.5, 1, 0.75, 0.5, 0.25, 0 }, -- largeur de la tête à la queue, à intervalles réguliers
	-- Tête : lueur colorée et cœur blanc ; Dust : poussière de lumière perdue en route
	Head = { Rate = 14, Seconds = 0.3, Emission = 0.4, Heart = 0.5 },
	Dust = { Rate = 9, Lifetime = { 0.5, 1.1 }, Scale = 0.32, Speed = { 0.1, 0.5 }, Rise = 0.4 },
	-- Dans la carte du shop : nombre d'images par traînée
	ShopDots = 26,
}

-- Zone d'émission par défaut le long de la lame
BladeAuras.From = 0.28
BladeAuras.To = 1

-- Carte du shop : sprites au plus par carte, et tailles plus grandes que nature (la carte est petite).
-- SmallScale : pour les petits sprites libres (taille max sous SmallBelow : braises, reflets, gouttes),
-- qui ne feraient que 2 ou 3 pixels
BladeAuras.Shop = { MaxSprites = 130, SizeScale = 1.35, SmallScale = 3, SmallBelow = 0.7, RateScale = 0.8 }

local RAINBOW = { "#FF3B4E", "#FF6A2B", "#FFD23F", "#4CE05A", "#2E9BFF", "#A24BFF" }

----------------------------------------------------------------------------------------------------
-- Matières : chaque fonction rend une couche ; `extra` remplace ce qu'on veut

local function layer(base: { [string]: any }, extra: { [string]: any }?): Layer
	if extra then
		for key, value in extra do
			base[key] = value
		end
	end
	return (base :: any) :: Layer
end

-- Étoile à quatre branches qui s'allume et s'éteint sur la lame
local function glint(colors: { string }, rate: number, size: number, extra: { [string]: any }?): Layer
	return layer({
		Texture = "Sparkle",
		Color = colors,
		Emission = 0.8,
		Rate = rate,
		Lifetime = { 0.35, 0.65 },
		Size = { 0, size, 0 },
		Speed = { 0, 0.1 },
		Rise = 0,
		Spin = 60,
		Transparency = 0,
		FadeIn = 0.1,
	}, extra)
end

-- Points lumineux : braises, lucioles, poussières d'étoile
local function motes(colors: { string }, rate: number, size: number, rise: number, extra: { [string]: any }?): Layer
	return layer({
		Texture = "Glow",
		Color = colors,
		Emission = 0.3,
		Rate = rate,
		Lifetime = { 0.7, 1.3 },
		Size = { size, size * 0.8, 0 },
		Speed = { 0.2, 0.7 },
		Rise = rise,
		Spin = 0,
		Transparency = 0,
		FadeIn = 0.1,
	}, extra)
end

-- Volutes : fumée, brume, ombre
local function smoke(colors: { string }, rate: number, size: number, rise: number, extra: { [string]: any }?): Layer
	return layer({
		Texture = "Wisp",
		Color = colors,
		Emission = 0.15,
		Rate = rate,
		Lifetime = { 0.8, 1.4 },
		Size = { size * 0.5, size },
		Speed = { 0.1, 0.4 },
		Rise = rise,
		Spin = 40,
		Transparency = 0.25,
		FadeIn = 0.2,
	}, extra)
end

-- Motif collé à la lame qui apparaît par à-coups : éclairs, fissures
local function flash(
	texture: string,
	colors: { string },
	rate: number,
	size: number,
	life: number,
	extra: { [string]: any }?
): Layer
	return layer({
		Texture = texture,
		Color = colors,
		Emission = 0.7,
		Rate = rate,
		Lifetime = { life * 0.7, life },
		Size = { size * 0.8, size },
		Speed = { 0, 0 },
		Rise = 0,
		Spin = 0,
		Transparency = 0,
		FadeIn = 0.15,
		Locked = true,
	}, extra)
end

----------------------------------------------------------------------------------------------------
-- Une aura par lame (clé : Id du modèle ; <Id>_Left pour la main gauche si elle diffère).
-- Couteau de poche, couteau du chasseur, hachette et machette de brousse : métal nu, pas d'aura.

BladeAuras.List = {
	-- PEU COMMUN : un reflet discret
	DojoBokken = {
		Layers = { glint({ "#FFE3B8" }, 1, 0.5) },
		Front = 0.15,
		Back = 0.15,
	},
	ShadowKunai = {
		Layers = { smoke({ "#4B2E86", "#17122B" }, 7, 0.7, 0.6), glint({ "#C9A8FF" }, 1, 0.45) },
		Front = 0.15,
		Back = 0.15,
	},
	RidgeKukri = {
		Layers = { glint({ "#FFF1C9", "#FFB347" }, 2, 0.6) },
		Front = 0.25,
		Back = 0.15,
	},
	SilverWakizashi = {
		Layers = { glint({ "#FFFFFF", "#8CC8FF" }, 3.5, 0.75), motes({ "#CFE8FF", "#2E9BFF" }, 3, 0.28, 0.5) },
		Front = 0.15,
		Back = 0.15,
	},

	-- RARE : la matière de la lame
	EmberFang = {
		Layers = {}, -- flammes, braises et lave sont d'un seul dessin (tools/vfx/element_fire.py)
		Sheath = {
			Images = {
				"rbxassetid://105363424061334",
				"rbxassetid://90725956867763",
				"rbxassetid://113844293781726",
				"rbxassetid://77264850491955",
				"rbxassetid://137536228778865",
			},
			Columns = 2,
			Rows = 4,
			Cell = { 512, 256 },
			Rate = 24,
			Left = 0.4,
			Width = 5.6,
			Slices = 8,
			Overlap = 4,
			Bend = { From = 0.74, To = 4.5, Depth = 0.34 },
			Lag = 0.06, -- les flammes sont légères : elles traînent un peu plus que l'eau
			MaxLag = 7,
			Rise = true,
		},
		Light = { Color = "#FF6A2B", Brightness = 0.7, Range = 6 },
		Front = 0.25,
		Back = 0.25,
	},
	NorthAxe = {
		-- Un seul vent, de la main vers la pointe, arrache la neige du fer (poudre, grains, flocons) : un
		-- dessin animé (tools/vfx/element_snow.py). La neige posée sur le fer est une pièce du modèle.
		Layers = {},
		Sheath = {
			Images = {
				"rbxassetid://133143747977564",
				"rbxassetid://119895830545201",
				"rbxassetid://108788522754719",
				"rbxassetid://70656647985528",
				"rbxassetid://115520882650471",
			},
			Columns = 3,
			Rows = 4,
			Cell = { 336, 256 },
			Rate = 20,
			Left = 0.5,
			Width = 4.1,
			Slices = 1, -- une poudre transparente se doublerait entre deux tronçons
			Overlap = 0,
			Bend = { From = 0, To = 4.6, Depth = -1.3 }, -- penche vers le tranchant, loin du visage
			Lag = 0.08, -- la poudre ne pèse rien : c'est la plus lente à suivre
			MaxLag = 9,
		},
		Light = { Color = "#9FD3F5", Brightness = 0.5, Range = 6 },
		Front = 0.9,
		Back = 0.2,
	},
	TideEdge = {
		Layers = {}, -- rien par-dessus la nappe : courant, vagues et gouttes sont d'un seul dessin
		Sheath = {
			Images = {
				"rbxassetid://132898347755838",
				"rbxassetid://134108459361661",
				"rbxassetid://109442134535164",
				"rbxassetid://112273915124227",
				"rbxassetid://112715166026013",
			},
			Columns = 2,
			Rows = 4,
			Cell = { 512, 256 },
			Rate = 24,
			Left = 0.5,
			Width = 4.8,
			Slices = 8,
			Overlap = 4,
			Bend = { From = 0.76, To = 4.75, Depth = 0.42 },
			Lag = 0.05,
			MaxLag = 5, -- au-delà, l'eau quitte la lame
		},
		Light = { Color = "#2E9BFF", Brightness = 0.6, Range = 6 },
		Front = 0.25,
		Back = 0.25,
	},
	LunarSickle = {
		Layers = {
			motes({ "#FFFDF0", "#A9B8FF" }, 9, 0.4, 0.7, { From = 0.55 }),
			glint({ "#FFFFFF", "#C4CEFF" }, 4, 0.8, { From = 0.6 }),
			smoke({ "#C4CEFF", "#4A5296" }, 4, 0.9, 0.3, { From = 0.6 }),
		},
		Light = { Color = "#C4CEFF", Brightness = 0.7, Range = 7 },
		Front = 1.5,
		Back = 0.2,
	},
	IronCleaver = {
		Layers = {
			smoke({ "#B9BEC9", "#4A4E5C" }, 8, 1.3, -0.9),
			motes({ "#FFE7A0", "#FF8A3D" }, 8, 0.3, -5, { Speed = { 0.6, 1.6 }, Lifetime = { 0.4, 0.8 } }),
			glint({ "#FFFFFF" }, 2, 0.8),
		},
		Light = { Color = "#FF9A4D", Brightness = 0.4, Range = 6 },
		Front = 0.7,
		Back = 0.5,
	},

	-- ÉPIQUE : plusieurs matières, une vraie lumière
	TitanCleaver = {
		Layers = {
			smoke({ "#4A3038", "#15121A" }, 14, 1.9, -1.1, { Transparency = 0.15 }),
			motes({ "#FF9A8A", "#C8142A" }, 18, 0.5, 2.4),
			flash("Crack", { "#FF6A5A", "#C8142A" }, 2.5, 1.5, 0.5),
			glint({ "#FFD0C8" }, 2, 0.9),
		},
		Light = { Color = "#FF2E3E", Brightness = 1, Range = 8, Pulse = 0.6 },
		Front = 0.8,
		Back = 0.7,
	},
	ThunderRail = {
		-- Une charge court de la garde à la pointe, chaque éclair part à son passage : un seul dessin
		-- animé (tools/vfx/element_thunder.py)
		Layers = {},
		Sheath = {
			Images = {
				"rbxassetid://82824887676035",
				"rbxassetid://78002216553192",
				"rbxassetid://80228771186729",
				"rbxassetid://110488557381786",
				"rbxassetid://86687962880498",
				"rbxassetid://75202102843796",
			},
			Columns = 2,
			Rows = 4,
			Cell = { 512, 256 },
			Rate = 24,
			Left = 0.35,
			Width = 5.6,
			Slices = 1, -- lame droite ; entre deux tronçons, la lueur transparente se doublerait
			Overlap = 0,
			Bend = { From = 0.76, To = 4.9, Depth = 0.1 },
			Lag = 0.02, -- la foudre tient à la lame : elle ne traîne presque pas
			MaxLag = 2,
		},
		Light = { Color = "#BFF3FF", Brightness = 1.3, Range = 9, Pulse = 5 },
		Front = 0.4,
		Back = 0.4,
	},
	ColossusAxe = {
		Layers = {
			smoke({ "#D9C7A8", "#6B5A46" }, 10, 1.5, -0.8, { From = 0.6 }),
			motes({ "#FFE7A0", "#FFB02E" }, 14, 0.45, 1.6, { From = 0.5 }),
			motes({ "#E9DCC2", "#8A745A" }, 5, 0.4, 0, {
				Texture = "Shard",
				Spin = 160,
				Emission = 0.2,
				Speed = { 0.4, 0.9 },
				From = 0.6,
			}),
		},
		Light = { Color = "#FFB02E", Brightness = 1, Range = 8, Pulse = 0.5 },
		Front = 1.1,
		Back = 1.1,
	},
	VolcanoSplitter = {
		Layers = {}, -- flammes, braises et lave sont d'un seul dessin (tools/vfx/element_fire.py)
		Sheath = {
			Images = {
				"rbxassetid://73364971036923",
				"rbxassetid://99949534657426",
				"rbxassetid://81423969336205",
				"rbxassetid://94901209193010",
				"rbxassetid://110492309643211",
			},
			Columns = 2,
			Rows = 4,
			Cell = { 512, 256 },
			Rate = 24,
			Left = 0.1,
			Width = 5.6,
			Slices = 8,
			Overlap = 4,
			Bend = { From = 0.5, To = 4.1, Depth = -0.22 },
			Lag = 0.06, -- les flammes sont légères : elles traînent un peu plus que l'eau
			MaxLag = 7,
			Rise = true,
		},
		Light = { Color = "#FF5A1F", Brightness = 1.4, Range = 9, Pulse = 0.8 },
		Front = 0.5,
		Back = 0.25,
	},

	-- LÉGENDAIRE : deux lumières se poursuivent autour de la lame
	SpectralScythe = {
		Layers = {
			smoke({ "#7B46D6", "#22113F" }, 16, 1.6, 0.9, { From = 0.4 }),
			motes({ "#CFFFE4", "#7CFFB2" }, 16, 0.45, 1.8),
			glint({ "#D9A8FF", "#7CFFB2" }, 5, 0.9, { From = 0.6 }),
		},
		Wisps = {
			Colors = { { "#B8FFD8", "#4DF59A", "#148A5E" }, { "#D9B8FF", "#A24BFF", "#4B1E9E" } },
			Size = 0.5,
			Radius = 1.05,
			Turns = 0.42,
			Tail = 1.04,
			Brightness = 0.9,
			Range = 7,
		},
		Light = { Color = "#7CFFB2", Brightness = 0.7, Range = 10, Pulse = 0.4 },
		Front = 2.2,
		Back = 0.3,
	},
	-- Main droite : le feu ; main gauche : la glace
	FrostEmberTwins = {
		Layers = {}, -- flammes, braises sont d'un seul dessin (tools/vfx/element_fire.py)
		Sheath = {
			Images = {
				"rbxassetid://122378418245137",
				"rbxassetid://82064740209894",
				"rbxassetid://129312551966638",
				"rbxassetid://80969455498183",
				"rbxassetid://73532086866321",
			},
			Columns = 2,
			Rows = 4,
			Cell = { 512, 256 },
			Rate = 24,
			Left = 0.3,
			Width = 4.1,
			Slices = 8,
			Overlap = 4,
			Bend = { From = 0.62, To = 3.05, Depth = 0.22 },
			Lag = 0.06, -- les flammes sont légères : elles traînent un peu plus que l'eau
			MaxLag = 7,
			Rise = true,
		},
		Wisps = {
			Colors = { { "#FFE9A0", "#FF8A2B", "#FF3B1F" }, { "#FFE9A0", "#FF8A2B", "#FF3B1F" } },
			Size = 0.36,
			Radius = 0.6,
			Turns = 0.55,
			Tail = 0.78,
			Brightness = 0.7,
			Range = 6,
		},
		Light = { Color = "#FF6A2B", Brightness = 0.6, Range = 8, Pulse = 0.7 },
		Front = 0.3,
		Back = 0.3,
	},
	FrostEmberTwins_Left = {
		Layers = {}, -- cristaux, éclats et brume sont d'un seul dessin (tools/vfx/element_ice.py)
		Sheath = {
			Images = {
				"rbxassetid://88894294428641",
				"rbxassetid://88215936750326",
				"rbxassetid://100864497737862",
				"rbxassetid://78398314024212",
				"rbxassetid://89654395046618",
				"rbxassetid://70502301764716",
			},
			Columns = 2,
			Rows = 4,
			Cell = { 512, 256 },
			Rate = 18,
			Left = 0.35,
			Width = 3.4,
			Slices = 8,
			Overlap = 4,
			Bend = { From = 0.62, To = 3.05, Depth = 0.22 },
			Lag = 0.03, -- la glace est rigide : elle suit presque tout de suite
			MaxLag = 2,
		},
		Light = { Color = "#8FD8FF", Brightness = 0.6, Range = 8, Pulse = 0.7 },
		Front = 0.3,
		Back = 0.3,
	},
	WindFangs = {
		-- Un seul tourbillon enroule les voiles d'air et emporte les feuilles, de la garde à la pointe : un
		-- seul dessin animé (tools/vfx/element_wind.py)
		Layers = {},
		Sheath = {
			Images = {
				"rbxassetid://123474661144765",
				"rbxassetid://135348330680684",
				"rbxassetid://130260661505725",
				"rbxassetid://119473641508157",
				"rbxassetid://100298348994848",
				"rbxassetid://80465870390817",
			},
			Columns = 2,
			Rows = 4,
			Cell = { 512, 256 },
			Rate = 24,
			Left = 0.1,
			Width = 4.4,
			Slices = 1, -- voile transparent : il se doublerait entre deux tronçons
			Overlap = 0,
			Bend = { From = 0.6, To = 3.1, Depth = 0 },
			Lag = 0.08,
			MaxLag = 8,
		},

		Wisps = {
			Colors = { { "#F2FFFB", "#7DF0D0", "#2FB894" }, { "#F2FFFB", "#7DF0D0", "#2FB894" } },
			Size = 0.26,
			Radius = 0.65,
			Turns = 1.35, -- la vitesse du tourbillon dessiné
			Tail = 0.5,
			Reach = 1.4, -- courte : en course, une longue traînée barrait le vent de traits
			Brightness = 0.7,
			Range = 6,
		},
		Light = { Color = "#8FFFE0", Brightness = 0.6, Range = 8 },
		Front = 0.3,
		Back = 0.3,
	},

	-- MYTHIQUE : des lumières plus grandes et des motifs qui pulsent
	PrismBlade = {
		Layers = {
			motes(RAINBOW, 14, 0.42, 0.6, { Texture = "Shard", Mix = true, Spin = 140, Emission = 0.5 }),
			motes(RAINBOW, 26, 0.42, 0.9, { Mix = true }),
			glint({ "#FFFFFF" }, 8, 1.1),
		},
		Wisps = {
			Colors = { { "#FFD6F4", "#FF4FC3", "#A24BFF" }, { "#D6FBFF", "#2FD8FF", "#2E6BFF" } },
			Size = 0.55,
			Radius = 0.95,
			Turns = 0.5,
			Tail = 1.04,
			Brightness = 1,
			Range = 8,
		},
		Light = { Color = "#F2E6FF", Brightness = 0.7, Range = 11, Pulse = 0.5 },
		Front = 0.4,
		Back = 0.4,
	},
	VoidRender = {
		Layers = {
			flash("Crack", { "#D9A8FF", "#5B2BFF" }, 6, 2, 0.6),
			smoke({ "#2B1163", "#07060F" }, 22, 2.1, 0.5, { Transparency = 0.1, Emission = 0 }),
			motes({ "#E7CCFF", "#8A3FFC", "#2B1163" }, 24, 0.5, 1.6),
		},
		Wisps = {
			Colors = { { "#E7CCFF", "#8A3FFC", "#2B1163" }, { "#E7CCFF", "#5B2BFF", "#1B0B4A" } },
			Size = 0.6,
			Radius = 1.3,
			Turns = 0.45,
			Tail = 1.17,
			Brightness = 1,
			Range = 9,
		},
		Light = { Color = "#8A3FFC", Brightness = 0.8, Range = 12, Pulse = 0.5 },
		Front = 0.9,
		Back = 0.9,
	},

	-- COSMIQUE : un morceau de ciel
	Starforged = {
		Layers = {
			glint({ "#FFFFFF", "#FFE7A0" }, 20, 1, { Lifetime = { 0.5, 1 } }),
			motes(
				{ "#FFFFFF", "#FFD23F", "#4A5BD6" },
				34,
				0.42,
				0.7,
				{ Speed = { 0.4, 1.4 }, Lifetime = { 0.9, 1.7 } }
			),
			smoke({ "#3446B8", "#12163F" }, 12, 1.7, 0.4, { Transparency = 0.2 }),
		},
		Wisps = {
			Colors = { { "#FFF6D0", "#FFC21A", "#FF8A3D" }, { "#E0E8FF", "#6F8CFF", "#2A3FB8" } },
			Size = 0.65,
			Radius = 1.1,
			Turns = 0.5,
			Tail = 1.23,
			Brightness = 1.1,
			Range = 10,
		},
		Light = { Color = "#FFE08A", Brightness = 0.8, Range = 13, Pulse = 0.4 },
		Front = 0.5,
		Back = 0.5,
	},
	EclipseAxe = {
		Layers = {
			smoke({ "#241436", "#06050C" }, 11, 1.8, 0.4, { Transparency = 0.1, Emission = 0, From = 0.5 }),
			motes({ "#FFFFFF", "#FFC23D", "#FF5A1F" }, 34, 0.5, 1.6, { From = 0.5, Speed = { 0.5, 1.5 } }),
			glint({ "#FFFFFF", "#FFE7A0" }, 10, 1, { From = 0.5 }),
		},
		Wisps = {
			Colors = { { "#FFF1C9", "#FFB02E", "#FF4A1F" }, { "#E9D6FF", "#8A5BE0", "#2E1A5E" } },
			Size = 0.7,
			Radius = 1.6,
			Turns = 0.42,
			Tail = 1.3,
			From = 0.3,
			To = 1.05,
			Brightness = 1.2,
			Range = 10,
		},
		Light = { Color = "#FFB23D", Brightness = 0.8, Range = 13, Pulse = 0.4 },
		Front = 1.4,
		Back = 1,
	},

	-- DIVIN : deux longues traînées d'or et d'émeraude, comme un dragon qui s'enroule
	ElderWyrmFang = {
		Layers = {
			motes({ "#FFFFFF", "#FFD23F", "#FF9A2B" }, 46, 0.6, 2.6, { Speed = { 0.5, 1.6 }, Lifetime = { 0.9, 1.7 } }),
			motes({ "#C9FFE0", "#3DDC84" }, 16, 0.5, 0.8, { Texture = "Shard", Spin = 150, Emission = 0.4 }),
			glint({ "#FFFFFF", "#FFE7A0" }, 16, 1.3),
		},
		Wisps = {
			Colors = { { "#FFF6D0", "#FFC21A", "#FF8A1F" }, { "#D0FFE6", "#2FE085", "#0A7A4A" } },
			Size = 0.9,
			Radius = 1.6,
			Turns = 0.45,
			Tail = 1.56,
			Brightness = 1.4,
			Range = 12,
		},
		Light = { Color = "#FFC93D", Brightness = 0.9, Range = 15, Pulse = 0.35 },
		Front = 0.9,
		Back = 0.9,
	},
} :: { [string]: Aura }

return BladeAuras
