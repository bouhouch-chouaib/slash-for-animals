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
-- courant ; ne pas lui ajouter de couches par-dessus (tools/vfx/element_sheath.py), sauf pour la lame Divine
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
	Spine: boolean?, -- ou du côté du dos : le dessin suit la silhouette d'une lame très courbée (kukri) et s'aplatit avec elle
	-- Lame en travers du manche (faux) : le dessin part de `Up` studs sur le manche et file vers le tranchant.
	-- Son haut reste du côté du dos de la lame, donc la cambrure peut être dessinée dans l'image
	Mount: { Up: number }?,
	End: SheathEnd?, -- avec Mount
	-- Second calque, posé devant la lame : ce qui passe du côté de la caméra (rubans qui tournent autour).
	-- Mêmes cases que `Images`, un seul tronçon
	Over: { string }?,
}

-- Le même dessin, au même instant, vu en bout de lame. Derrière le joueur, la caméra voit une faux par la
-- tranche : la nappe y serait une simple ligne. On passe de l'une à l'autre en fondu
export type SheathEnd = {
	Images: { string }, -- autant d'images que la nappe en tout
	Columns: number,
	Rows: number,
	Cell: { number },
	Width: number, -- largeur de la case (studs), centrée sur la lame
	At: number, -- distance au manche (studs)
	Facing: { number }, -- alignement caméra-lame (0 à 1) : début et fin du fondu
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

-- Réaction de la nappe au geste de la lame (perso qui frappe, court, saute). Valeurs communes dans
-- BladeAuras.Motion ; une lame ne donne que ce qui change (Aura.Motion)
export type Motion = {
	Speed: { number }, -- vitesse de la pointe (studs/s) où la réaction commence, et où elle est entière
	Settle: number, -- retombée de l'élan après le geste (secondes)
	Weight: number, -- poids de la matière : multiplie `Sheath.Lag`
	Damping: number, -- frein du ressort : sous 1, la nappe dépasse la lame quand elle s'arrête
	Whip: number, -- écart permis en plus dans une frappe (fois `Sheath.MaxLag`)
	Wind: number, -- prise au vent : recul en studs par stud/s du perso (course, saut, ruée)
	WindFull: number, -- vitesse du perso (studs/s) où l'écart est permis en entier
	Stretch: number, -- allongement vers la pointe dans une frappe (part de la longueur)
	Hurry: number, -- animation plus rapide dans une frappe (2 : trois fois plus vite)
	Flare: number, -- lumière plus forte dans une frappe
	WispReach: number, -- longueur des traînées des deux lumières dans une frappe (studs) : sinon elles dessinent des cercles
	Jump: number, -- déplacement en une image au-delà duquel le perso s'est téléporté (studs)
}

export type Aura = {
	Layers: { Layer },
	Wisps: Wisps?,
	Sheath: Sheath?,
	Motion: { [string]: number }?, -- ce qui change de BladeAuras.Motion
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
	Feather = "rbxassetid://122124497125588", -- déjà en couleur (blanc, ombre lavande, hampe d'or)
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

-- Réaction commune à toutes les auras
BladeAuras.Motion = {
	Speed = { 10, 65 }, -- la course (24 studs/s) l'effleure, une frappe (70 et plus) la donne entière
	Settle = 0.22,
	Weight = 1,
	Damping = 0.4,
	Whip = 2,
	Wind = 0.06,
	WindFull = 22,
	Stretch = 0.12,
	Hurry = 1.5,
	Flare = 1.2,
	WispReach = 1.2,
	Jump = 14,
} :: Motion

-- Zone d'émission par défaut le long de la lame
BladeAuras.From = 0.28
BladeAuras.To = 1

-- Carte du shop : sprites au plus par carte, et tailles plus grandes que nature (la carte est petite).
-- SmallScale : pour les petits sprites libres (taille max sous SmallBelow : braises, reflets, gouttes),
-- qui ne feraient que 2 ou 3 pixels
BladeAuras.Shop = { MaxSprites = 130, SizeScale = 1.35, SmallScale = 3, SmallBelow = 0.7, RateScale = 0.8 }

----------------------------------------------------------------------------------------------------
-- Une aura par lame (clé : Id du modèle ; <Id>_Left pour la main gauche si elle diffère).
-- Couteau de poche, couteau du chasseur, hachette et machette de brousse : métal nu, pas d'aura.

BladeAuras.List = {
	-- PEU COMMUN : un reflet discret
	DojoBokken = {
		-- Une brise de printemps s'enroule autour du bois et emporte des fleurs de cerisier : un seul dessin
		-- animé (tools/vfx/element_dojo.py). Pas de lumière : c'est une lame Peu commune
		Layers = {},
		Sheath = {
			Images = {
				"rbxassetid://89087861605383",
				"rbxassetid://98048104558705",
				"rbxassetid://83364522359939",
			},
			Columns = 3,
			Rows = 5,
			Cell = { 340, 204 },
			Rate = 15,
			Left = 0,
			Width = 5.2,
			Slices = 1, -- air transparent
			Overlap = 0,
			Bend = { From = 0.66, To = 4.4, Depth = 0.13 }, -- penche vers le dos ; la moitié de la courbure, car le plan est droit
			Lag = 0.08,
			MaxLag = 8,
		},
		-- Les pétales flottent et retombent
		Front = 0.15,
		Back = 0.15,
	},
	ShadowKunai = {
		-- L'encre d'ombre suinte des tranchants, des tourbillons l'enroulent : un seul dessin animé
		-- (tools/vfx/element_shadow.py). Pas de lumière : c'est une lame Peu commune
		Layers = {},
		Sheath = {
			Images = {
				"rbxassetid://117520714527118",
				"rbxassetid://91428382068184",
				"rbxassetid://125036994393538",
			},
			Columns = 3,
			Rows = 6,
			Cell = { 336, 168 },
			Rate = 20,
			Left = 0.1,
			Width = 3.3,
			Slices = 1, -- encre transparente, lame droite
			Overlap = 0,
			Bend = { From = 0.5, To = 2.12, Depth = 0 },
			Lag = 0.08,
			MaxLag = 8,
		},
		-- L'encre reste en suspens et se dilue
		Front = 0.3,
		Back = 0.3,
	},
	RidgeKukri = {
		-- Un vent d'automne chargé de braises et de feuilles mortes suit la courbe de la lame, tranchant chauffé
		-- à blanc : un seul dessin animé (tools/vfx/element_ridge.py). Pas de lumière : c'est une lame Peu commune
		Layers = {},
		Sheath = {
			Images = {
				"rbxassetid://91105966727347",
				"rbxassetid://117265990974499",
				"rbxassetid://119188024705413",
				"rbxassetid://117143708424812",
			},
			Columns = 3,
			Rows = 4,
			Cell = { 340, 240 },
			Rate = 16,
			Left = -0.45,
			Width = 4.8,
			Slices = 1, -- la courbe est dans le dessin
			Overlap = 0,
			Bend = { From = 0.44, To = 3, Depth = 0 },
			Spine = true,
			Lag = 0.08,
			MaxLag = 8,
		},
		-- Le vent emporte braises et feuilles
		Front = 0.15,
		Back = 0.15,
	},
	SilverWakizashi = {
		-- Des rubans de vent bleu s'enroulent de la garde à la pointe, un éclat file sur le tranchant : un seul
		-- dessin animé (tools/vfx/element_silver.py). Pas de lumière : c'est une lame Peu commune
		Layers = {},
		Sheath = {
			Images = {
				"rbxassetid://116226570038331",
				"rbxassetid://114325072439434",
				"rbxassetid://76117640226570",
			},
			Columns = 3,
			Rows = 6,
			Cell = { 336, 168 },
			Rate = 18,
			Left = 0.05,
			Width = 4.5,
			Slices = 1, -- rubans transparents
			Overlap = 0,
			Bend = { From = 0.7, To = 3.5, Depth = 0.18 }, -- penche vers le dos, comme la pointe du sabre
			Lag = 0.08,
			MaxLag = 8,
		},
		-- Des rubans vifs, tendus par le geste
		Motion = { Stretch = 0.18 },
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
		Light = { Color = "#FFA52E", Brightness = 0.7, Range = 6 },
		-- Les flammes montent en s'éteignant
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
		-- La poudre vole loin et retombe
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
		-- L'eau, plus lourde, retombe
		Motion = { Weight = 1.2 },
		Front = 0.25,
		Back = 0.25,
	},
	LunarSickle = {
		-- Une comète tourne autour du croissant et sa queue en dessine un second, semé d'étoiles : un seul dessin
		-- animé, posé en 3D et vu de deux côtés (tools/vfx/element_lunar.py)
		Layers = {},
		Sheath = {
			Images = {
				"rbxassetid://132552548418434",
				"rbxassetid://92184889227663",
				"rbxassetid://116466360042063",
				"rbxassetid://84635555205916",
			},
			Columns = 3,
			Rows = 4,
			Cell = { 336, 256 },
			Rate = 16,
			Left = -1.7, -- centré sur le croissant, à 0,55 devant la hampe
			Width = 4.5,
			Slices = 1,
			Overlap = 0,
			Bend = { From = 0, To = 1, Depth = 0 },
			Lag = 0.08,
			MaxLag = 6,
			Mount = { Up = 2.3 },
			End = {
				Images = {
					"rbxassetid://74466275781243",
					"rbxassetid://82326772319115",
					"rbxassetid://120087333529625",
					"rbxassetid://132161820512754",
				},
				Columns = 3,
				Rows = 4,
				Cell = { 300, 256 },
				Width = 4.02,
				At = 0.55,
				Facing = { 0.5, 0.78 },
			},
		},
		Light = { Color = "#7FB0FF", Brightness = 0.8, Range = 8, Pulse = 0.333 },
		Front = 1.5,
		Back = 0.2,
	},
	IronCleaver = {
		-- Fer sorti de la forge : une onde de chaleur blanchit le tranchant et crache des étincelles, l'air chaud
		-- s'enroule au dos. Un seul dessin animé (tools/vfx/element_iron.py)
		Layers = {},
		Sheath = {
			Images = {
				"rbxassetid://126815304557892",
				"rbxassetid://114735357003827",
				"rbxassetid://106070493712838",
				"rbxassetid://124116521002069",
				"rbxassetid://118980851813872",
				"rbxassetid://130828911643467",
			},
			Columns = 2,
			Rows = 3,
			Cell = { 512, 340 },
			Rate = 18,
			Left = 0.5,
			Width = 5.9,
			Slices = 1, -- fumée transparente, lame droite
			Overlap = 0,
			Bend = { From = 0.9, To = 5.1, Depth = 0 },
			Lag = 0.07,
			MaxLag = 6,
			Rise = true, -- la fumée monte vers le ciel, les étincelles tombent
		},
		Light = { Color = "#FF8A3D", Brightness = 0.6, Range = 7, Pulse = 1 }, -- une onde par seconde
		-- Gerbe d'étincelles qui retombe
		Motion = { Weight = 1.2 },
		Front = 0.7,
		Back = 0.55,
	},

	-- ÉPIQUE : plusieurs matières, une vraie lumière
	TitanCleaver = {
		-- La lame bat comme un cœur : l'énergie violette jaillit des deux bords, les blocs de roche qui flottent
		-- autour sont repoussés puis reviennent. Un seul dessin animé (tools/vfx/element_titan.py)
		Layers = {},
		Sheath = {
			Images = {
				"rbxassetid://133900532577509",
				"rbxassetid://95885037922538",
				"rbxassetid://140332856168859",
				"rbxassetid://71625179796203",
				"rbxassetid://76213863233478",
				"rbxassetid://84857418230638",
			},
			Columns = 2,
			Rows = 3,
			Cell = { 512, 340 },
			Rate = 16,
			Left = 0.35,
			Width = 7,
			Slices = 1, -- énergie transparente, lame droite
			Overlap = 0,
			Bend = { From = 0.95, To = 5.7, Depth = 0 },
			Lag = 0.09,
			MaxLag = 6,
			Rise = true, -- l'énergie du dos monte vers le ciel
		},
		Light = { Color = "#9B3DFF", Brightness = 0.8, Range = 9, Pulse = 0.444 }, -- un battement par boucle
		-- Énergie lourde, qui tarde à suivre
		Motion = { Weight = 1.4 },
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
		-- La foudre ne traîne pas : elle claque à chaque endroit et s'éteint
		Motion = { Whip = 4, Hurry = 2.5, Flare = 2.5 },
		Front = 0.4,
		Back = 0.4,
	},
	ColossusAxe = {
		-- Un tourbillon de sable monte en hélice autour du manche et emporte des blocs de roche : un seul dessin
		-- animé, calculé en volume et vu de deux côtés (tools/vfx/element_colossus.py)
		Layers = {},
		Sheath = {
			Images = {
				"rbxassetid://115052419131092",
				"rbxassetid://129880316070667",
				"rbxassetid://94752036648228",
				"rbxassetid://116833011492751",
			},
			Columns = 3,
			Rows = 4,
			Cell = { 336, 256 },
			Rate = 16,
			Left = -2.3, -- la hache a un fer de chaque côté du manche
			Width = 4.6,
			Slices = 1,
			Overlap = 0,
			Bend = { From = 0, To = 1, Depth = 0 },
			Lag = 0.08,
			MaxLag = 6,
			Mount = { Up = 2.15 },
			End = {
				Images = {
					"rbxassetid://88206546555588",
					"rbxassetid://84595842621117",
					"rbxassetid://80374852256968",
					"rbxassetid://123080538292706",
				},
				Columns = 3,
				Rows = 4,
				Cell = { 300, 256 },
				Width = 4.11,
				At = 0,
				Facing = { 0.5, 0.78 }, -- tôt : le tourbillon est rond, il garde sa largeur quand la hache tourne
			},
		},
		Light = { Color = "#FFB02E", Brightness = 0.8, Range = 9, Pulse = 0.333 },
		-- Tourbillon lourd
		Motion = { Weight = 1.3 },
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
		Light = { Color = "#FFA52E", Brightness = 1.4, Range = 9, Pulse = 0.8 },
		-- La lave tombe de la lame
		Motion = { Weight = 1.2 },
		Front = 0.5,
		Back = 0.25,
	},

	-- LÉGENDAIRE : deux lumières se poursuivent autour de la lame
	SpectralScythe = {
		-- Un courant froid sort de l'orbe, passe sur le dos de la lame et emporte feu, poussières et âmes :
		-- un seul dessin animé (tools/vfx/element_spectral.py), cambrure comprise
		Layers = {},
		Sheath = {
			Images = {
				"rbxassetid://122180951530543",
				"rbxassetid://93099266883878",
				"rbxassetid://83894709242370",
				"rbxassetid://124960685059477",
				"rbxassetid://131753557920680",
			},
			Columns = 3,
			Rows = 4,
			Cell = { 336, 256 },
			Rate = 20,
			Left = -0.6,
			Width = 4.6,
			Slices = 1, -- cambrure déjà dessinée, et âmes transparentes
			Overlap = 0,
			Bend = { From = 0, To = 1, Depth = 0 },
			Lag = 0.07,
			MaxLag = 7,
			Mount = { Up = 2.84 },
			End = {
				Images = {
					"rbxassetid://117215319031689",
					"rbxassetid://140686059266969",
					"rbxassetid://113831547996779",
				},
				Columns = 5,
				Rows = 4,
				Cell = { 200, 256 },
				Width = 3.5, -- un peu plus grand que nature (2,74) : de dos, on ne voit que ça
				At = 0.3,
				Facing = { 0.84, 0.95 },
			},
		},
		Wisps = {
			Colors = { { "#B8FFD8", "#4DF59A", "#148A5E" }, { "#D9B8FF", "#A24BFF", "#4B1E9E" } },
			Size = 0.36,
			Radius = 0.8,
			Turns = 0.42,
			Tail = 0.7,
			Reach = 1.6,
			Brightness = 0.9,
			Range = 7,
		},
		Light = { Color = "#7CFFB2", Brightness = 0.9, Range = 10, Pulse = 0.4 },
		-- Les âmes s'attardent et s'élèvent
		Motion = { Weight = 1.2 },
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
			Colors = { { "#FFE9A0", "#FF8A2B", "#FFB02E" }, { "#FFE9A0", "#FF8A2B", "#FFB02E" } },
			Size = 0.36,
			Radius = 0.6,
			Turns = 0.55,
			Tail = 0.78,
			Brightness = 0.7,
			Range = 6,
		},
		Light = { Color = "#FFA52E", Brightness = 0.6, Range = 8, Pulse = 0.7 },
		-- Les flammes montent en s'éteignant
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
		-- Le givre, pris sur la lame, laisse une buée
		Motion = { Whip = 3 },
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
		-- Le vent file avec le geste
		Motion = { Stretch = 0.2, Hurry = 2 },
		Front = 0.3,
		Back = 0.3,
	},

	-- MYTHIQUE : des lumières plus grandes et des motifs qui pulsent
	PrismBlade = {
		-- La lumière blanche se décompose au cœur de la lame : faisceaux arc-en-ciel et cristaux taillés qui
		-- étincellent à son passage. Un seul dessin animé (tools/vfx/element_prism.py)
		Layers = {},
		Sheath = {
			Images = {
				"rbxassetid://97643272342299",
				"rbxassetid://77152924244374",
				"rbxassetid://73117861998339",
				"rbxassetid://117021148096050",
				"rbxassetid://137045464090279",
				"rbxassetid://85393050413594",
				"rbxassetid://88029784020952",
			},
			Columns = 2,
			Rows = 3,
			Cell = { 512, 340 },
			Rate = 14,
			Left = 0.35,
			Width = 7,
			Slices = 1, -- faisceaux transparents, lame droite
			Overlap = 0,
			Bend = { From = 0.78, To = 4.95, Depth = 0 },
			Lag = 0.08,
			MaxLag = 6,
		},
		Wisps = {
			Colors = { { "#FFD6F4", "#FF4FC3", "#A24BFF" }, { "#D6FBFF", "#2FD8FF", "#2E6BFF" } },
			Size = 0.55,
			Radius = 0.95,
			Turns = 0.5,
			Tail = 0.8,
			Reach = 1.2,
			Brightness = 1,
			Range = 8,
		},
		Light = { Color = "#F2E6FF", Brightness = 0.7, Range = 11, Pulse = 0.333 },
		Front = 0.4,
		Back = 0.4,
	},
	VoidRender = {
		-- Un trou noir s'ouvre au-dessus de la lame : l'énergie des tranchants et des éclats de roche y tombent.
		-- Un seul dessin animé (tools/vfx/element_void.py)
		Layers = {},
		Sheath = {
			Images = {
				"rbxassetid://88913969546646",
				"rbxassetid://116763623489143",
				"rbxassetid://94428377435243",
				"rbxassetid://80282149920634",
				"rbxassetid://113574861847387",
				"rbxassetid://72413218619248",
				"rbxassetid://90656949331633",
			},
			Columns = 2,
			Rows = 3,
			Cell = { 512, 340 },
			Rate = 16,
			Left = 0.35,
			Width = 7,
			Slices = 1, -- énergie transparente, lame droite
			Overlap = 0,
			Bend = { From = 0.95, To = 5.9, Depth = 0 },
			Lag = 0.09,
			MaxLag = 7,
			Rise = true, -- le trou noir reste du côté du ciel
		},
		Wisps = {
			Colors = { { "#E7CCFF", "#8A3FFC", "#2B1163" }, { "#E7CCFF", "#5B2BFF", "#1B0B4A" } },
			Size = 0.55,
			Radius = 1,
			Turns = 0.45,
			Tail = 0.8,
			Reach = 1.2, -- courte : en course, une longue traînée tirait des traits droits
			Brightness = 1,
			Range = 9,
		},
		Light = { Color = "#8A3FFC", Brightness = 0.8, Range = 12, Pulse = 0.5 },
		-- La déchirure reste ouverte un instant
		Motion = { Weight = 1.3 },
		Front = 0.9,
		Back = 0.9,
	},

	-- COSMIQUE : un morceau de ciel
	Starforged = {
		-- Une rivière de nébuleuse serpente autour de la lame, deux constellations s'allument tour à tour :
		-- un seul dessin animé (tools/vfx/element_star.py)
		Layers = {},
		Sheath = {
			Images = {
				"rbxassetid://133101104964380",
				"rbxassetid://128559356395285",
				"rbxassetid://101339245991447",
				"rbxassetid://117759163899631",
				"rbxassetid://131520893321287",
				"rbxassetid://88764979294706",
				"rbxassetid://139557262846387",
			},
			Columns = 2,
			Rows = 3,
			Cell = { 512, 340 },
			Rate = 14,
			Left = 0.35,
			Width = 7,
			Slices = 1, -- nuages transparents : ils se doubleraient entre deux tronçons
			Overlap = 0,
			Bend = { From = 0.78, To = 5, Depth = 0.22 }, -- penche vers le dos, comme la pointe du katana
			Lag = 0.09,
			MaxLag = 7,
			Rise = true, -- la grande constellation reste du côté du ciel
		},
		Wisps = {
			Colors = { { "#FFF6D0", "#FFC21A", "#FF8A3D" }, { "#E0E8FF", "#6F8CFF", "#2A3FB8" } },
			Size = 0.65,
			Radius = 1.1,
			Turns = 0.5,
			Tail = 0.8,
			Reach = 1.2,
			Brightness = 1.1,
			Range = 10,
		},
		Light = { Color = "#8C9BFF", Brightness = 0.8, Range = 13, Pulse = 0.333 },
		-- Une traînée de nébuleuse
		Motion = { Weight = 1.2 },
		Front = 0.5,
		Back = 0.5,
	},
	EclipseAxe = {
		-- La lune noire cache un soleil : couronne de feu en spirale, ombre violette vers le manche. Un seul dessin
		-- animé (tools/vfx/element_eclipse.py), rond autour de la lune : il sert aussi en bout de lame
		Layers = {},
		Sheath = {
			Images = {
				"rbxassetid://97739304011142",
				"rbxassetid://100276350339965",
				"rbxassetid://126832683558633",
				"rbxassetid://72860380721415",
				"rbxassetid://80362329468758",
			},
			Columns = 3,
			Rows = 3,
			Cell = { 340, 340 },
			Rate = 15,
			Left = -2.5, -- centré sur la lune
			Width = 5,
			Slices = 1,
			Overlap = 0,
			Bend = { From = 0, To = 1, Depth = 0 },
			Lag = 0.08,
			MaxLag = 6,
			Mount = { Up = 2.45 },
			End = {
				Images = {
					"rbxassetid://97739304011142",
					"rbxassetid://100276350339965",
					"rbxassetid://126832683558633",
					"rbxassetid://72860380721415",
					"rbxassetid://80362329468758",
				},
				Columns = 3,
				Rows = 3,
				Cell = { 340, 340 },
				Width = 5,
				At = 0,
				Facing = { 0.5, 0.78 },
			},
		},
		Wisps = {
			Colors = { { "#FFF1C9", "#FFB02E", "#FF9A1C" }, { "#E9D6FF", "#8A5BE0", "#2E1A5E" } },
			Size = 0.7,
			Radius = 1.6,
			Turns = 0.42,
			Tail = 0.8,
			Reach = 1.2,
			From = 0.3,
			To = 1.05,
			Brightness = 1.2,
			Range = 10,
		},
		Light = { Color = "#FFB23D", Brightness = 0.8, Range = 13, Pulse = 0.333 },
		Motion = { Weight = 1.2 },
		Front = 1.4,
		Back = 1,
	},

	-- DIVIN : l'épée du paradis
	GrandFinale = {
		-- Un cierge magique : des étoiles des quatre couleurs scintillent sur l'explosion figée, une gerbe d'étincelles jaillit
		-- de la pointe et retombe, des éclairs blancs crépitent
		Layers = {
			{
				Texture = "Sparkle",
				Color = { "#FFD35A", "#7FE0FF", "#C79BFF", "#8CF5C4", "#FFFFFF" },
				Mix = true,
				Emission = 0.8,
				Rate = 30,
				Lifetime = { 0.4, 1.1 },
				Size = { 0, 0.55, 0.2, 0.45, 0 },
				Speed = { 0.4, 1.6 },
				Rise = -0.8,
				Spin = 0,
				Upright = true,
				Transparency = 0,
				FadeIn = 0.1,
				From = 0.2,
				To = 1.05,
			},
			{
				Texture = "Glow",
				Color = { "#FFFFFF", "#FFD35A", "#FFB02E" },
				Emission = 1,
				Rate = 58,
				Lifetime = { 0.3, 0.75 },
				Size = { 0.24, 0.17, 0.08, 0 },
				Speed = { 2.5, 6.5 },
				Rise = -9,
				Spin = 0,
				Transparency = 0,
				FadeIn = 0.02,
				From = 0.8,
				To = 1,
			},
			{
				Texture = "Sparkle",
				Color = { "#FFFFFF", "#FFF0C0" },
				Emission = 1,
				Rate = 11,
				Lifetime = { 0.1, 0.2 },
				Size = { 0, 1.15, 0 },
				Speed = { 0, 0.2 },
				Rise = 0,
				Spin = 0,
				Transparency = 0,
				FadeIn = 0.05,
				From = 0.35,
				To = 1.1,
			},
		},
		Wisps = {
			Colors = { { "#FFFFFF", "#FFD35A", "#FFA92E" }, { "#F2FCFF", "#60D6FF", "#8A6BFF" } },
			Size = 0.6,
			Radius = 1.5,
			Turns = 0.55,
			Tail = 0.8,
			Reach = 1.6,
			Brightness = 0.8,
			Range = 11,
		},
		Light = { Color = "#FFDFA0", Brightness = 0.8, Range = 14, Pulse = 2.6 },
		Front = 1.1,
		Back = 1.1,
	},
	ElderWyrmFang = {
		-- Un courant de lumière monte en spirale du pommeau à la pointe et emporte rubans d'or, étoiles et plumes :
		-- un seul dessin animé (tools/vfx/element_heaven.py) en deux calques, derrière la lame et devant elle
		Layers = {
			-- Ce que le courant laisse derrière le joueur : des étoiles qui s'éteignent sur place, quelques plumes
			{
				Texture = "Sparkle",
				Color = { "#FFFFFF", "#FFE79A", "#FFD15A" },
				Mix = true,
				Emission = 0.7,
				Rate = 21,
				Lifetime = { 0.6, 1.5 },
				Size = { 0, 0.5, 0.2, 0.4, 0 }, -- elles scintillent
				Speed = { 0.1, 0.7 },
				Rise = 0.5,
				Spin = 0,
				Upright = true,
				Transparency = 0,
				FadeIn = 0.1,
				From = -0.1,
			},
			{
				Texture = "Feather",
				Color = { "#FFFFFF" },
				Emission = 0.15,
				Rate = 2.4,
				Lifetime = { 1.8, 2.8 },
				Size = { 0.3, 0.6, 0.6, 0.5 },
				Speed = { 0.3, 1.1 },
				Rise = -0.55, -- elles retombent en tournoyant
				Spin = 70,
				Transparency = 0,
				FadeIn = 0.12,
				From = 0.05,
				To = 0.7,
			},
		},
		Sheath = {
			Images = {
				"rbxassetid://91112707535085",
				"rbxassetid://124986761608934",
				"rbxassetid://115950017229185",
				"rbxassetid://89744995368416",
				"rbxassetid://86786781182916",
				"rbxassetid://119742134436814",
			},
			Over = {
				"rbxassetid://109298225458072",
				"rbxassetid://74106161885093",
				"rbxassetid://107383462696487",
				"rbxassetid://74251603241786",
				"rbxassetid://89540492512887",
				"rbxassetid://88532546276226",
			},
			Columns = 2,
			Rows = 4,
			Cell = { 512, 256 },
			Rate = 16,
			Left = -1.4, -- le courant part du pommeau
			Width = 9.4,
			Slices = 1, -- lame droite
			Overlap = 0,
			Bend = { From = 1.45, To = 6.5, Depth = 0 },
			Rise = true,
			Lag = 0.08,
			MaxLag = 8,
		},
		Wisps = {
			Colors = { { "#FFFFFF", "#FFE08A", "#FFB31F" }, { "#FFFDF2", "#FFD75A", "#F09A12" } },
			Size = 0.8,
			Radius = 1.6,
			Turns = 0.45,
			Tail = 1.2,
			Brightness = 0.8,
			Range = 12,
		},
		Light = { Color = "#FFE3A0", Brightness = 0.6, Range = 14, Pulse = 0.333 },
		-- Peu d'écart : le courant reste enroulé sur l'épée
		Motion = { Whip = 0.3 },
		Front = 1.2,
		Back = 1.2,
	},
} :: { [string]: Aura }

----------------------------------------------------------------------------------------------------
-- Traînée de chaque coup (Shared/BladeTrail) : une seule matière unie, à la couleur de la lame. Elle
-- balaie exactement l'espace entre deux points posés sur la lame ; jamais tournée vers la caméra

export type Edge = {
	Colors: { string }, -- de la lame à la queue
	From: { number }, -- point côté garde : hauteur, puis profondeur (tranchant vers −Z), en studs depuis la prise
	To: { number }, -- et sa pointe
}

BladeAuras.Trail = {
	Seconds = 0.16,
	Speed = { 8, 24 }, -- vitesse de la pointe en travers de la lame (studs/s) : début, pleine couleur
	Slice = { 0.55, 0.85 }, -- part du mouvement en travers de la lame : sous ce seuil elle glisse, elle ne tranche pas
	Taper = 1.6, -- affinement vers la pointe : plus haut, la traînée reste large plus longtemps
	Segments = 8, -- finesse de l'arc entre deux images
	Spike = 1.2, -- aller-retour en une image au-delà duquel la position est ignorée (studs)
	Jump = 14, -- déplacement en une image au-delà duquel le perso s'est téléporté (studs)
	Transparency = { 0.1, 0.2, 1 }, -- de la lame à la queue, à intervalles réguliers
	BoostLength = 0.5, -- x2 : les gestes vont deux fois plus vite, la traînée garde le même arc
}

-- Nappes éteintes à l'entraînement et pendant les attaques : dessinées en rouge, en brun ou en encre qui goutte, elles
-- passent pour du sang sur une image arrêtée (modération Roblox, 28 déc. 2026). Lumière et étincelles restent
BladeAuras.Quiet = {
	ShadowKunai = true,
	RidgeKukri = true,
	EmberFang = true,
	IronCleaver = true,
	ColossusAxe = true,
	VolcanoSplitter = true,
	FrostEmberTwins = true,
	EclipseAxe = true,
} :: { [string]: boolean }

BladeAuras.Edges = {
	PocketKnife = { Colors = { "#6FB2FF" }, From = { 0.45, 0 }, To = { 1.62, 0 } },
	HunterKnife = { Colors = { "#E39A63" }, From = { 0.6, 0 }, To = { 1.98, -0.02 } },
	LumberHatchet = { Colors = { "#FF9F2E" }, From = { 0.9, -0.3 }, To = { 2.04, -0.86 } },
	BushMachete = { Colors = { "#12A05C" }, From = { 1, 0 }, To = { 3.15, 0 } },
	DojoBokken = { Colors = { "#FF8FBE" }, From = { 1.4, 0 }, To = { 4.4, 0.4 } },
	ShadowKunai = { Colors = { "#8A3FFC", "#4A1AA8" }, From = { 0.6, 0 }, To = { 2.12, 0 } },
	RidgeKukri = { Colors = { "#FFB02E", "#D89A2A" }, From = { 1.1, 0.1 }, To = { 3, -0.62 } },
	SilverWakizashi = { Colors = { "#BFE0FF", "#4FA8FF" }, From = { 1.1, 0 }, To = { 3.5, 0.34 } },
	EmberFang = { Colors = { "#FFB02E", "#FF8A1F" }, From = { 1.4, 0 }, To = { 4.5, 0.5 } },
	NorthAxe = { Colors = { "#EAF7FF", "#7CC4FF" }, From = { 1, -0.4 }, To = { 2.4, -1.1 } },
	TideEdge = { Colors = { "#2E9BFF", "#1463D8" }, From = { 1.5, 0 }, To = { 4.75, 0.47 } },
	LunarSickle = { Colors = { "#A9C8FF", "#4C7DF0" }, From = { 1.5, -1.2 }, To = { 3.3, -0.9 } },
	IronCleaver = { Colors = { "#FFB03D", "#E08A2A" }, From = { 1.5, 0 }, To = { 5.1, 0.2 } },
	TitanCleaver = { Colors = { "#9B3DFF", "#5A1FB0" }, From = { 1.6, 0 }, To = { 5.7, -0.1 } },
	ThunderRail = { Colors = { "#8FEEFF", "#1FB4F5" }, From = { 1.6, 0 }, To = { 4.9, 0.22 } },
	ColossusAxe = { Colors = { "#FFC247", "#E07F12" }, From = { 1.1, -0.4 }, To = { 3.1, -1.2 } },
	VolcanoSplitter = { Colors = { "#FFA52E", "#FF8A1F" }, From = { 1.1, 0 }, To = { 4.1, -0.06 } },
	SpectralScythe = { Colors = { "#9A4BFF", "#17CDB8" }, From = { 1.6, -1.2 }, To = { 3.7, -1 } },
	FrostEmberTwins = { Colors = { "#FFB02E", "#FF8A1F" }, From = { 0.95, 0 }, To = { 3.05, 0.33 } },
	FrostEmberTwins_Left = { Colors = { "#BDEBFF", "#5CB8F5" }, From = { 0.95, 0 }, To = { 3.05, 0.33 } },
	WindFangs = { Colors = { "#7DF3FF", "#12A8DC" }, From = { 0.9, 0.3 }, To = { 3.1, -0.22 } },
	PrismBlade = { Colors = { "#FF8AD8", "#9B7BFF", "#4FD8FF" }, From = { 1.7, 0 }, To = { 4.95, 0 } },
	VoidRender = { Colors = { "#7A35FF", "#2E0F8F" }, From = { 1.8, 0 }, To = { 5.9, 0 } },
	Starforged = { Colors = { "#6F7BFF", "#3A22C0" }, From = { 1.5, 0 }, To = { 5, 0.5 } },
	EclipseAxe = { Colors = { "#FFB23D", "#8A2BFF" }, From = { 1.2, -0.4 }, To = { 3.6, -1.1 } },
	GrandFinale = { Colors = { "#FFD35A", "#60D6FF", "#8A6BFF" }, From = { 2.2, 0 }, To = { 6.6, 0 } },
	ElderWyrmFang = { Colors = { "#FFF3C4", "#FFC233" }, From = { 2.4, 0 }, To = { 6.5, 0 } },
} :: { [string]: Edge }

return BladeAuras
