--!strict
-- Animaux mystère (doc 02 §14) : des erreurs du jeu qui surgissent dans le couloir à des moments que personne ne peut
-- prévoir. Pas de calendrier ni de compte à rebours : le serveur tire l'attente au sort, puis l'animal. On annonce
-- seulement que quelque chose bugue, et dans quel biome, sans dire qui. Ils partagent le même œuf noir, marqué d'un « ¿ ».
-- Leurs fiches sont dans Config/Animals.Event ; les textes dans Strings (« Mystery.… »).

export type Guest = { Id: string, Weight: number, Draw: number }

local Mystery = {}

Mystery.Id = "Mystery" -- leur `Event`, leur rareté et leur œuf

-- Attente entre deux apparitions (s), tirée au hasard entre les deux : 10 minutes en moyenne
Mystery.Wait = { 120, 1080 }
Mystery.First = { 45, 600 } -- la première, après l'ouverture du serveur
Mystery.Stay = 40 -- il reste ce temps dans le couloir (s)
Mystery.Pause = 2.5 -- entre deux traversées (s)

-- Il surgit dans un seul biome : le serveur tire un joueur présent, puis l'un des … derniers biomes qu'il a débloqués.
-- Pas plus loin en arrière : son revenu suit le biome, il n'y vaudrait plus rien
Mystery.Biomes = 2

-- Weight : part des apparitions ; Draw : tant qu'il est là, chance qu'un animal tiré en Lancer soit lui. En Sniper, il
-- faut le voir passer et le viser
Mystery.List = {
	{ Id = "ErrorChameleon", Weight = 50, Draw = 0.14 },
	{ Id = "JumbledPlatypus", Weight = 30, Draw = 0.1 },
	{ Id = "TrojanHorse", Weight = 14, Draw = 0.06 },
	{ Id = "DesyncCerberus", Weight = 6, Draw = 0.035 },
} :: { Guest }

-- Ils n'ont pas de biome à eux : à la révélation, on les retrouve dans l'un de ces décors, au hasard
Mystery.Natures = { "Meadow", "Savanna", "Jungle", "Desert", "Tundra" }

-- Glitch d'un modèle (UI/Glitch) : l'image saute toutes les Frame secondes. Le corps est coupé en Bands tranches
-- décalées de côté, deux fantômes de couleur dépassent, des pixels sautent autour. Mesures en parts de sa hauteur
Mystery.Glitch = {
	Frame = 0.07,
	Clean = 0.22, -- part des images où il redevient normal
	Bands = 7,
	Shift = 0.16, -- plus grand décalage d'une tranche
	Split = 0.07, -- écart des deux fantômes
	-- Back : les fantômes sont reculés, on ne les voit que sur les bords ; MinSize : pas pour les petites pièces
	Ghost = { Colors = { "#35E6FF", "#FF2E57" }, Transparency = 0.2, Back = 0.2, MinSize = 0.12 },
	Pixels = {
		Count = 12,
		Size = { 0.03, 0.08 },
		Spread = 0.75,
		Colors = { "#35E6FF", "#FF2E57", "#F2F4FF", "#14131C" },
	},
	MaxDistance = 260, -- plus loin de la caméra, on ne le voit pas : rien (studs)
	-- Dans le couloir : il apparaît et disparaît en tranches (s), et bugue de temps en temps
	Appear = 0.9,
	Vanish = 0.8,
	Every = { 1.2, 3.2 },
	Burst = { 0.25, 0.5 },
	Enter = { 0.12, 0.4 }, -- part de sa traversée où il surgit
	Leave = 0.86, -- part de sa traversée où il se dissout, avant la porte
	-- L'œuf : à son arrivée, à chaque craquement, puis l'animal chez lui
	Egg = { Pop = 0.5, Crack = 0.34, Light = "#35E6FF" },
	Hatch = 1.1,
}

-- L'écran du joueur saute à l'annonce : des bandes décalées et un sursaut de la caméra. Peu de surface et pas d'éclair
-- blanc : rien qui clignote en plein écran
Mystery.Screen = {
	Seconds = 0.55,
	Frame = 0.07,
	Bars = 9,
	Height = { 0.006, 0.05 }, -- part de l'écran
	Width = { 0.25, 1 },
	Transparency = { 0.25, 0.6 },
	Colors = { "#35E6FF", "#FF2E57", "#14131C", "#F2F4FF" },
	Jolt = 0.45, -- sursaut de la caméra (studs)
}

Mystery.ById = {} :: { [string]: Guest }
for _, guest in Mystery.List do
	Mystery.ById[guest.Id] = guest
end

return Mystery
