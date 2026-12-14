--!strict
-- La Terre en briques, vue de l'espace au palier 5 (Config/Apex) : carte du monde simplifiée et couleurs des biomes.
-- Montée par CinematicController/ApexScene/Globe. Module pur : lu aussi par les tests.

local Globe = {}

-- Une ligne par tranche de latitude, du pôle Nord au pôle Sud ; une lettre par tranche de longitude, de -180° à 180°.
-- « . » : la mer ; les autres lettres : Biomes
Globe.Map = {
	"IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII",
	"IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII",
	".......................IIIIIIIIIIIIIIIIIIIII........................................................",
	"..................IIIIIIIIIII..IIIIIIIIIIIIII.................................I.....................",
	"..................................IIIIIIIIII............................WWWWWWWWWW..................",
	".....WWWWWWWWWW..WWWWW..WW.WWWW....IIIIIIII.............WW...........WWWWWWWWWWWWWWWWWWWWWWWWWW.....",
	"....TTTTTTTTTTTTTTTTTTTTTTT..TTT...IIIIII...II.......TTTTTTTT.TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
	"....TTTTMMMTTTTTTTTTTTTTTT.....T....III.............TTTTTTTTTTTTTTMTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT.",
	".....TTT...TTTMTTTTTTTTT....TTTT....................TTT..TTTTTTTTTMTTTTTTTTTTTTTTTTTTTTTTTTTTTTT....",
	".............TTMTTTTTTTTTT..TTTTTT..............TT..TT..TTTTTTTTTTMTTTTTTTTTTTTTTTTTTTTTTT...TT.....",
	"..............TMMTTTTTTTTTTTTTTTTT.............TTT.TTTTTTTTTTTTTTTMTTTTTTTTTTTTTTTTTTTTTT...........",
	"...............GMGGGGGGGGGGGGGGG.................GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG...........",
	"...............GGMGGGGGGGGGGGGGG.................GGGMGGGGG.GGGGGGGGGGGGGDDDDDDDDDGGGGGGG.G..........",
	"...............GGGMGGGGGGGGGGG.................GGGG..GGGGGGGGGMMDDDDGGGGDDDDDDDDDGGGGGG..G..........",
	"................GDDMDDGGGGGGG...................GG......GGGGGGGGDDDDGGGGGGGGGGGGGGGG.G..G...........",
	".................DDDDDGGGGGGG...................GGGGG.......GGGGDDDDGGMMMMMMMMGGGGG....G............",
	"..................DDDDGGGGGG...................DDDDDDDDDDDD.DDDDDDDDGGGGMMMMGGGGGGGG................",
	"..................DDDDGG...G..................DDDDDDDDDDDDDDDDDD.DDDGGSSSSGGGGGGGGG.................",
	"....................GGG.......................DDDDDDDDDDDDDDDDDDDD...GSSSSGGGGGGGGG.................",
	".....................GGG.....................DDDDDDDDDDDDDDDGDDDDD....SSSS.GJJJJ....................",
	".......................GJJ...................GDDGGGGGGGGGGGGGDDDD.....JSS....JJJ...G................",
	".........................JJ...................GSSSSSSSSSSSSSSSS........G.....JJJ...GG...............",
	"............................JGGGGG............GGGSSSSSSSSSSSMSSS.......G.....J......G...............",
	"............................JJJJJGG............JJJ.JSSSSSSSSMSS...................J.................",
	"............................JJJJJJJJ................JJJJJJSSMSS..............J...JJ.................",
	"............................GJJJJJJJJG...............JJJJJSSMS................J..JJJ...J............",
	"...........................GMJJJJJJJJGGG.............JJJJJSSS...........................JJ..........",
	"............................GMJJJJJJJSSG.............SSSSSSSS............................JJ.........",
	".............................MJJJJJJSSS..............SSSSSSSS.........................SS............",
	"..............................MGSSSSSSS..............SSSSSSSS.GJ....................SSSSSS..........",
	"..............................MGSSSSSSS..............GDDSSSS..GJ..................SSSSSSSSS.........",
	"..............................MGSSSSSS................DDSSSS..G...................GDDDDDDSSS........",
	"..............................MGGGGGG.................DDSSS.......................GDDDDDDSSSG.......",
	"..............................MGGGGG..................GSSSS.......................GDDDDDDSSS........",
	"..............................MGGGG....................GG.........................GG....GGGG........",
	"..............................MGGG.......................................................GG.......G.",
	".............................GGG....................................................................",
	".............................GGG.................................................................G..",
	".............................GGG....................................................................",
	"..............................G.....................................................................",
	"....................................................................................................",
	"....................................................................................................",
	"....................................................................................................",
	".............................IIII.................IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII",
	".............................IIII.................IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII",
	"IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII",
	"IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII",
	"IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII",
	"IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII",
	"IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII",
}

-- Rise : hauteur de la brique au-dessus de la mer (studs) ; Trees : part des briques qui portent un arbre
export type Biome = { Color: string, Rise: number, Trees: number?, Tree: string? }
Globe.Biomes = {
	G = { Color = "#5FDB46", Rise = 3.4, Trees = 0.34, Tree = "#2FA53A" }, -- prairies
	J = { Color = "#22AE4B", Rise = 4, Trees = 0.62, Tree = "#0F7F3C" }, -- jungle
	S = { Color = "#C6DA4E", Rise = 3.2, Trees = 0.14, Tree = "#5E9E34" }, -- savane
	D = { Color = "#FFCF6B", Rise = 3 }, -- désert
	T = { Color = "#3FA767", Rise = 3.6, Trees = 0.62, Tree = "#1F6E50" }, -- grande forêt du Nord
	W = { Color = "#CFE8DC", Rise = 3.4 }, -- toundra
	I = { Color = "#F4FBFF", Rise = 5 }, -- glace
	M = { Color = "#A68F80", Rise = 4.4 }, -- montagnes
} :: { [string]: Biome }

-- La mer : claire le long des côtes, de plus en plus profonde au large
Globe.Sea = { "#4FE0F2", "#2BA6FF", "#1C74F5", "#1860E0" }
Globe.Shade = 0.07 -- chaque brique s'éclaircit d'un rien, au hasard

-- Montagnes : étages empilés { largeur, hauteur } en studs ; le dernier est en neige
Globe.Peak = { Steps = { { 9, 6 }, { 6, 5 }, { 3.2, 4 } }, Snow = "#FFFFFF" }
-- Arbres : étages { largeur, hauteur }, à une taille au hasard entre les deux de Size
Globe.Tree = { Steps = { { 5, 3 }, { 3, 3 } }, Size = { 0.8, 1.35 } }
Globe.Brick = { Depth = 11, Over = 1.09 } -- épaisseur (studs) ; un rien plus larges que leur place : pas de fente

-- Nuages : tas de briques blanches, plus hauts au milieu, qui glissent d'ouest en est
Globe.Clouds = {
	Count = 10,
	Bricks = { 7, 11 },
	High = 12, -- au-dessus de la mer
	Size = { 6, 12 }, -- au bord, au milieu
	Thick = { 2.5, 5.5 }, -- de même
	Spread = { 0.2, 0.075 }, -- étalement : d'ouest en est, du nord au sud (radians)
	Drift = 3, -- degrés par seconde
	Color = "#FFFFFF",
}

-- L'endroit du monde tourné vers la caméra (degrés), dans la direction View { droite, haut, devant }, et son penchant
Globe.Facing = { Lat = 24, Lon = 12, View = { -0.05, 0.6, -0.8 }, Lean = -14 }
Globe.PerFrame = 260 -- briques posées par image : monté sans à-coup pendant le début de la scène

return Globe
