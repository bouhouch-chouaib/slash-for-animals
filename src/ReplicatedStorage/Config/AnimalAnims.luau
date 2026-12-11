--!strict
-- Animations des animaux finis (doc 03 §4), une entrée par espèce : la marche (couloir, suiveur) et
-- la vie sur place (base du joueur, pauses, révélation). Jouées par Shared/AnimalRig, en boucle.
--
-- Une piste par pièce du modèle (Body, Head, WingL…), plus « Root » qui déplace tout l'animal (sauts).
-- Une clé = { temps, tangage, lacet, roulis, x, y, z } : angles en degrés autour de l'articulation,
-- décalages en part de la hauteur de l'animal. Repère de l'animal (il regarde -Z, sa droite est +X) :
--   tangage + = le nez monte, une patte part vers l'avant ; lacet + = tourne vers sa gauche ;
--   roulis + = penche vers sa gauche, l'aile droite se lève (l'aile gauche : roulis -).
-- Le mouvement est adouci entre deux clés. Dernière clé = première clé, pour que la boucle soit propre.

export type Key = { number }
export type Clip = { Seconds: number, Tracks: { [string]: { Key } } }
export type Set = {
	Stride: number, -- distance parcourue en un cycle de marche, en hauteurs d'animal
	JoyAt: number, -- moment le plus joyeux d'Idle (secondes) : la révélation commence là
	Walk: Clip, -- un cycle = deux pas ; son rythme suit la distance parcourue
	Idle: Clip,
}

local AnimalAnims = {}

AnimalAnims.MaxStepsPerSecond = 4.5 -- cycles de marche par seconde au plus (suiveur d'un joueur rapide)
AnimalAnims.BlendSeconds = 0.18 -- passage de la marche à l'arrêt
AnimalAnims.TurnSpeed = 7 -- demi-tours dans le couloir (rad/s)
AnimalAnims.MaxDistance = 160 -- dans le couloir, plus loin de la caméra, l'animal glisse sans s'animer (studs)

AnimalAnims.ById = {
	-- Poussin : marche en se dandinant ; dans la base, il regarde autour, picore deux fois, puis bat des
	-- ailes en sautillant
	Chick = {
		Stride = 0.95,
		JoyAt = 6.2,
		Walk = {
			Seconds = 1,
			Tracks = {
				LegFL = {
					{ 0, 38, 0, 0, 0, 0, 0 },
					{ 0.5, -38, 0, 0, 0, 0, 0 },
					{ 0.75, 0, 0, 0, 0, 0.05, 0 },
					{ 1, 38, 0, 0, 0, 0, 0 },
				},
				LegFR = {
					{ 0, -38, 0, 0, 0, 0, 0 },
					{ 0.25, 0, 0, 0, 0, 0.05, 0 },
					{ 0.5, 38, 0, 0, 0, 0, 0 },
					{ 1, -38, 0, 0, 0, 0, 0 },
				},
				Body = {
					{ 0, -4, 5, 0, 0, 0, 0 },
					{ 0.25, -4, 0, 9, 0, 0.035, 0 },
					{ 0.5, -4, -5, 0, 0, 0, 0 },
					{ 0.75, -4, 0, -9, 0, 0.035, 0 },
					{ 1, -4, 5, 0, 0, 0, 0 },
				},
				Head = {
					{ 0, 4, -5, 0, 0, 0, 0 },
					{ 0.25, -3, 0, -5, 0, 0, -0.02 },
					{ 0.5, 4, 5, 0, 0, 0, 0 },
					{ 0.75, -3, 0, 5, 0, 0, -0.02 },
					{ 1, 4, -5, 0, 0, 0, 0 },
				},
				WingL = {
					{ 0, 0, 0, -8, 0, 0, 0 },
					{ 0.25, 0, 0, -26, 0, 0, 0 },
					{ 0.5, 0, 0, -8, 0, 0, 0 },
					{ 0.75, 0, 0, -26, 0, 0, 0 },
					{ 1, 0, 0, -8, 0, 0, 0 },
				},
				WingR = {
					{ 0, 0, 0, 8, 0, 0, 0 },
					{ 0.25, 0, 0, 26, 0, 0, 0 },
					{ 0.5, 0, 0, 8, 0, 0, 0 },
					{ 0.75, 0, 0, 26, 0, 0, 0 },
					{ 1, 0, 0, 8, 0, 0, 0 },
				},
				Tail = { { 0, 0, 14, 0, 0, 0, 0 }, { 0.5, 0, -14, 0, 0, 0, 0 }, { 1, 0, 14, 0, 0, 0, 0 } },
			},
		},
		Idle = {
			Seconds = 9,
			Tracks = {
				-- Deux sautillements, ailes battantes
				Root = {
					{ 0, 0, 0, 0, 0, 0, 0 },
					{ 6.5, 0, 0, 0, 0, 0, 0 },
					{ 6.7, 0, 0, 0, 0, 0.16, 0 },
					{ 6.9, 0, 0, 0, 0, 0, 0 },
					{ 7, 0, 0, 0, 0, 0, 0 },
					{ 7.2, 0, 0, 0, 0, 0.16, 0 },
					{ 7.4, 0, 0, 0, 0, 0, 0 },
					{ 9, 0, 0, 0, 0, 0, 0 },
				},
				-- Respiration, puis le corps bascule pour picorer
				Body = {
					{ 0, 0, 0, 0, 0, 0, 0 },
					{ 1, 0, 0, 0, 0, 0.014, 0 },
					{ 2, 0, 0, 0, 0, 0, 0 },
					{ 3, 0, 0, 0, 0, 0.014, 0 },
					{ 4, 0, 0, 0, 0, 0, 0 },
					{ 4.35, -30, 0, 0, 0, 0, 0 },
					{ 4.6, -20, 0, 0, 0, 0, 0 },
					{ 4.85, -30, 0, 0, 0, 0, 0 },
					{ 5.1, -30, 0, 0, 0, 0, 0 },
					{ 5.5, 0, 0, 0, 0, 0, 0 },
					{ 6.3, 0, 0, 0, 0, 0, 0 },
					{ 6.5, -6, 0, 0, 0, -0.015, 0 },
					{ 6.7, 8, 0, 0, 0, 0, 0 },
					{ 7.4, 0, 0, 0, 0, 0, 0 },
					{ 8.2, 0, 0, 0, 0, 0.014, 0 },
					{ 9, 0, 0, 0, 0, 0, 0 },
				},
				Head = {
					{ 0, 0, 0, 0, 0, 0, 0 },
					{ 0.7, 0, 0, 0, 0, 0, 0 },
					{ 0.95, 3, 32, 7, 0, 0, 0 },
					{ 1.8, 3, 32, 7, 0, 0, 0 },
					{ 2.1, 3, -32, -7, 0, 0, 0 },
					{ 3, 3, -32, -7, 0, 0, 0 },
					{ 3.3, 0, 0, 0, 0, 0, 0 },
					{ 4, 0, 0, 0, 0, 0, 0 },
					{ 4.35, -24, 0, 0, 0, 0, 0 },
					{ 4.6, -8, 0, 0, 0, 0, 0 },
					{ 4.85, -24, 0, 0, 0, 0, 0 },
					{ 5.1, -22, 8, 0, 0, 0, 0 },
					{ 5.5, 0, 0, 0, 0, 0, 0 },
					{ 6.5, -4, 0, 0, 0, 0, 0 },
					{ 6.7, 12, 0, 0, 0, 0, 0 },
					{ 7.4, 0, 0, 0, 0, 0, 0 },
					{ 7.9, 0, 0, 12, 0, 0, 0 },
					{ 8.5, 0, 0, 12, 0, 0, 0 },
					{ 9, 0, 0, 0, 0, 0, 0 },
				},
				WingL = {
					{ 0, 0, 0, 0, 0, 0, 0 },
					{ 6.4, 0, 0, 0, 0, 0, 0 },
					{ 6.55, 0, 0, -85, 0, 0, 0 },
					{ 6.67, 0, 0, -15, 0, 0, 0 },
					{ 6.79, 0, 0, -85, 0, 0, 0 },
					{ 6.91, 0, 0, -15, 0, 0, 0 },
					{ 7.03, 0, 0, -85, 0, 0, 0 },
					{ 7.15, 0, 0, -15, 0, 0, 0 },
					{ 7.27, 0, 0, -85, 0, 0, 0 },
					{ 7.5, 0, 0, 0, 0, 0, 0 },
					{ 9, 0, 0, 0, 0, 0, 0 },
				},
				WingR = {
					{ 0, 0, 0, 0, 0, 0, 0 },
					{ 6.4, 0, 0, 0, 0, 0, 0 },
					{ 6.55, 0, 0, 85, 0, 0, 0 },
					{ 6.67, 0, 0, 15, 0, 0, 0 },
					{ 6.79, 0, 0, 85, 0, 0, 0 },
					{ 6.91, 0, 0, 15, 0, 0, 0 },
					{ 7.03, 0, 0, 85, 0, 0, 0 },
					{ 7.15, 0, 0, 15, 0, 0, 0 },
					{ 7.27, 0, 0, 85, 0, 0, 0 },
					{ 7.5, 0, 0, 0, 0, 0, 0 },
					{ 9, 0, 0, 0, 0, 0, 0 },
				},
				-- La queue frétille quand il picore
				Tail = {
					{ 0, 0, 0, 0, 0, 0, 0 },
					{ 4.3, 0, 0, 0, 0, 0, 0 },
					{ 4.45, 0, 18, 0, 0, 0, 0 },
					{ 4.6, 0, -18, 0, 0, 0, 0 },
					{ 4.75, 0, 18, 0, 0, 0, 0 },
					{ 4.9, 0, -18, 0, 0, 0, 0 },
					{ 5.1, 0, 0, 0, 0, 0, 0 },
					{ 9, 0, 0, 0, 0, 0, 0 },
				},
			},
		},
	},
} :: { [string]: Set }

return AnimalAnims
