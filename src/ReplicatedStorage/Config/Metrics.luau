--!strict
-- Mesures envoyées à Roblox (Creator Hub > Analytics), voir MetricsService et docs/12 §11. Rien ici ne change le jeu.
-- Ne pas renommer ni réordonner une étape une fois en ligne : les graphiques mélangeraient l'ancien et le nouveau sens.

local Metrics = {}

-- À changer à chaque version du jeu qu'on veut comparer (« v1 » : avant les changements de l'audit)
Metrics.Version = "v10-chargement"

-- Entonnoir d'accueil, dans l'ordre imposé par le tutoriel (Config/Tutorial). Une étape sautée vaudrait « faite »
-- pour Roblox : n'y mettre que des étapes par lesquelles tout le monde passe
Metrics.Onboarding = {
	"Loaded", -- sauvegarde chargée
	"Control", -- le jeu est chargé chez lui et son perso est là
	"GaugeOpened", -- première jauge
	"GaugeStopped",
	"FirstCatch",
	"FirstPlace",
	"FirstDummy",
	"FirstTraining", -- assez de Range, et sorti du cercle
	"FirstBlade",
	"SecondCatch",
	"TutorialDone",
	"FreeCatch", -- première prise sans guide
}

-- Étape du tutoriel (Tutorial.Steps) → dernière étape de l'entonnoir forcément faite
Metrics.ByTutorial = {
	Hunt = "Loaded",
	Place = "FirstCatch",
	Dummy = "FirstPlace",
	Train = "FirstDummy",
	Blade = "FirstTraining",
	HuntAgain = "FirstBlade",
	Home = "SecondCatch",
	Done = "TutorialDone",
}
Metrics.FreeCatchAt = 3 -- prises : les deux du tutoriel, puis celle-ci

-- Survie de la première session : temps de jeu depuis « Control » (s)
Metrics.Survival = {
	Funnel = "FirstSession",
	Marks = {
		{ At = 0, Name = "0s" },
		{ At = 15, Name = "15s" },
		{ At = 30, Name = "30s" },
		{ At = 60, Name = "1min" },
		{ At = 120, Name = "2min" },
		{ At = 180, Name = "3min" },
		{ At = 300, Name = "5min" },
		{ At = 600, Name = "10min" },
		{ At = 900, Name = "15min" },
		{ At = 1800, Name = "30min" },
	},
}

-- Le tout premier départ, entre « Control » et la première jauge : où le nouveau joueur bloque-t-il ? Entonnoir à part,
-- l'autre garde ses étapes
Metrics.FirstSteps = {
	Funnel = "FirstSteps",
	Order = {
		"Arrived", -- « Control »
		"TextShown", -- la consigne est affichée chez lui
		"FirstTouch", -- il a touché l'écran, ou une touche, après l'avoir vue
		"FirstStep", -- il a bougé
		"LineReached", -- il est sur la ligne orange
		"GaugeOpened",
	},
	-- Le client les annonce ; le serveur voit les autres lui-même
	FromClient = { TextShown = true, FirstTouch = true } :: { [string]: boolean },
	-- Arrivé là, il a forcément passé les étapes d'avant. Les autres attendent leur tour : un joueur qui marche sans
	-- avoir vu la consigne reste compté à « Arrived »
	Proves = { LineReached = true, GaugeOpened = true } :: { [string]: boolean },
	MovedStuds = 2,
}

-- L'arrivée, avant et pendant le chargement. « Arrived » ne suffit pas : les vieilles versions de l'appli Roblox (surtout
-- Android) se disent connectées sans attendre d'avoir chargé le jeu (Player.Presence)
Metrics.Arrival = {
	Funnel = "Arrival",
	Order = {
		"Joined", -- le serveur le voit arriver ; chez lui, le jeu se télécharge encore
		"ClientStarted", -- le jeu est chargé, son premier script tourne
		"ControllersReady", -- tout le code du client a démarré
		"TextShown", -- la première consigne est affichée
	},
	FromClient = { ClientStarted = true, ControllersReady = true, TextShown = true } :: { [string]: boolean },
	Proves = {} :: { [string]: boolean },
}

-- Événements : leur valeur est un temps en secondes, et le second champ dit dans quelle tranche il tombe
Metrics.Events = {
	Load = "LoadSeconds", -- de l'arrivée à « Control »
	Client = "ClientStartedAt", -- première session : de l'arrivée au premier script chez lui
	Text = "TextShownAt", -- première session : de l'arrivée à la première consigne affichée
	Dummy = "SecondDummyAt", -- première session : quand il achète le mannequin 2
	Biome = "SavannaAt", -- première session : quand il débloque le biome 2
	Egg = "TomorrowEggHatched", -- œuf de la flamme du jour (Config/Daily) : retard sur l'heure où il était prêt
	Flame = "FlameDay", -- jours de flamme à chaque éclosion
	Leave = "LeaveAt", -- durée de la session, avec ce qu'il faisait en partant
}
Metrics.DummyLevel = 2
Metrics.BiomeIndex = 2

-- Tranches : la première dont `Below` dépasse la valeur
Metrics.LoadBuckets = {
	{ Below = 5, Name = "0-5s" },
	{ Below = 10, Name = "5-10s" },
	{ Below = 20, Name = "10-20s" },
	{ Below = 40, Name = "20-40s" },
	{ Below = math.huge, Name = "40s+" },
}
Metrics.PlayBuckets = {
	{ Below = 60, Name = "0-1min" },
	{ Below = 180, Name = "1-3min" },
	{ Below = 360, Name = "3-6min" },
	{ Below = 600, Name = "6-10min" },
	{ Below = 900, Name = "10-15min" },
	{ Below = math.huge, Name = "15min+" },
}

Metrics.EggBuckets = {
	{ Below = 6 * 3600, Name = "0-6h" },
	{ Below = 24 * 3600, Name = "6-24h" },
	{ Below = 72 * 3600, Name = "1-3j" },
	{ Below = math.huge, Name = "3j+" },
}

Metrics.FlameBuckets = {
	{ Below = 3, Name = "1-2j" },
	{ Below = 7, Name = "3-6j" },
	{ Below = 14, Name = "7-13j" },
	{ Below = 30, Name = "14-29j" },
	{ Below = math.huge, Name = "30j+" },
}

Metrics.EverySeconds = 1 -- relevé du temps et de l'activité

return Metrics
