--!strict
-- Ordre de chargement à l'arrivée d'un joueur (doc 06 §5) : le lobby et l'interface d'abord, tout seuls ; ensuite
-- seulement les animaux, les sons, les scènes et les biomes lointains. Images, sons et modèles : Shared/Preloader
-- (client). Envoi des biomes : StreamingService (serveur).

local Loading = {}

-- Du plus pressé au moins pressé
Loading.Order = {
	Lobby = 1, -- décor et stands du lobby
	Screen = 2, -- icônes de l'interface et jauge
	Lane = 3, -- un animal qui doit entrer dans le couloir
	Sounds = 4, -- bruitages courants
	Ahead = 5, -- animaux des biomes où le joueur peut lancer
	Scenes = 6, -- rouleaux, Sniper, partition des captures, ciels de la météo
	Rest = 7, -- tous les autres animaux et les œufs (Index, boutique)
}
Loading.FirstOrders = 2 -- les priorités 1 et 2 partent tout de suite, les autres attendent que le lobby soit prêt

-- Lobby prêt : plus rien de nouveau n'y arrive depuis SettleSeconds et tout y est chargé. LobbySeconds : on n'attend
-- jamais plus longtemps
Loading.SettleSeconds = 1
Loading.LobbySeconds = 15
Loading.ScanSeconds = 0.5 -- entre deux recherches de nouvelles pièces (elles arrivent peu à peu)

-- Biomes envoyés un par un, du plus proche au plus lointain, une fois le lobby prêt chez le joueur
Loading.ZoneEverySeconds = 0.4
Loading.ZonesAfterSeconds = 25 -- …ou après ce délai, si son client ne dit rien

Loading.Workers = 4 -- lots chargés en même temps
Loading.Batch = 8 -- éléments par lot (un animal entier = un élément)
-- Un lot ne part que si le jeu a moins de demandes que ça en attente : ce qui s'affiche garde la priorité.
-- Sans valeur : il part tout de suite
Loading.QueueLimit = { [4] = 40, [5] = 40, [6] = 30, [7] = 8 } :: { [number]: number }
Loading.PatienceSeconds = 3 -- …ou s'il a attendu tout ce temps
Loading.PollSeconds = 0.1
Loading.AnimalWaitSeconds = 4 -- un animal pas encore chargé entre quand même dans le couloir après ce délai

-- Modèles de l'event dessinés d'avance, minuscules (Controllers/Warmup) : hauteur, distance à la caméra (studs), place
-- (1 = bord bas de l'écran), durée
Loading.Warmup = { Height = 0.035, Away = 10, Low = 0.985, Seconds = 4 }

return Loading
