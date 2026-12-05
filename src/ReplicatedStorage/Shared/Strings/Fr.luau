--!strict
-- Textes français. Mêmes clés que En.luau ; une clé absente retombe sur l'anglais.

return {
	-- Format des nombres (espace insécable comme séparateur de milliers)
	["Format.DecimalSep"] = ",",
	["Format.ThousandsSep"] = "\u{00A0}",
	["Format.OneIn"] = "1 sur {n}",
	["Format.Money"] = "{n} $",
	["Format.PerSecond"] = "{n} $/s",
	["Format.Fraction"] = "{a} / {b}",

	-- Stats et modes
	["Stat.Range"] = "Range",
	["Stat.Cash"] = "Argent",
	["Mode.Throw"] = "LANCER",
	["Mode.Sniper"] = "SNIPER",

	-- Erreurs
	["Error.DataLoad"] = "Impossible de charger tes données. Reconnecte-toi.",
	["Error.SessionEnded"] = "Tes données ont été ouvertes sur un autre serveur. Reconnecte-toi.",

	-- Zones
	["Zone.Meadow"] = "Prairie",
	["Zone.Savanna"] = "Savane",
	["Zone.Jungle"] = "Jungle",
	["Zone.Desert"] = "Désert",
	["Zone.Tundra"] = "Toundra",
	["Zone.Swamp"] = "Marais",
	["Zone.Reef"] = "Récif",
	["Zone.Volcano"] = "Volcan",
	["Zone.AncientRuins"] = "Ruines antiques",
	["Zone.SkyPeaks"] = "Cimes célestes",
	["Zone.ShadowRealm"] = "Royaume d'ombre",
	["Zone.Cosmos"] = "Cosmos",

	-- Décor (panneaux du hub)
	["World.BladeShop"] = "Blade Shop",
	["World.Sell"] = "Vente",
	["World.TopCash"] = "TOP ARGENT",
	["World.TopRange"] = "TOP RANGE",
	["World.TopCatch"] = "PRISE LA PLUS RARE",
	["World.Events"] = "ÉVÉNEMENTS",
	["World.EventsSoon"] = "Les événements météo arrivent bientôt !",

	-- Animaux
	["Animal.Chick"] = "Poussin",
	["Animal.Bunny"] = "Lapin",
	["Animal.Frog"] = "Grenouille",
	["Animal.Sheep"] = "Mouton",
	["Animal.Pig"] = "Cochon",
	["Animal.Fox"] = "Renard",
	["Animal.Pony"] = "Poney",
	["Animal.GladeStag"] = "Cerf des clairières",
	["Animal.Meerkat"] = "Suricate",
	["Animal.Warthog"] = "Phacochère",
	["Animal.Zebra"] = "Zèbre",
	["Animal.Ostrich"] = "Autruche",
	["Animal.Giraffe"] = "Girafe",
	["Animal.Rhino"] = "Rhinocéros",
	["Animal.Elephant"] = "Éléphant",
	["Animal.SolarLion"] = "Lion solaire",
	["Animal.DartFrog"] = "Grenouille dard",
	["Animal.Toucan"] = "Toucan",
	["Animal.Sloth"] = "Paresseux",
	["Animal.Monkey"] = "Singe",
	["Animal.Tapir"] = "Tapir",
	["Animal.NightPanther"] = "Panthère noire",
	["Animal.Tiger"] = "Tigre",
	["Animal.JadeGorilla"] = "Gorille de jade",

	-- Raretés
	["Rarity.Common"] = "Commun",
	["Rarity.Uncommon"] = "Peu commun",
	["Rarity.Rare"] = "Rare",
	["Rarity.Epic"] = "Épique",
	["Rarity.Legendary"] = "Légendaire",
	["Rarity.Mythic"] = "Mythique",
	["Rarity.Cosmic"] = "Cosmique",
	["Rarity.Divine"] = "Divin",
	["Rarity.Secret"] = "Secret",

	-- Mutations
	["Mutation.None"] = "",
	["Mutation.Silver"] = "Argent",
	["Mutation.Gold"] = "Or",
	["Mutation.Ruby"] = "Rubis",
	["Mutation.Rainbow"] = "Arc-en-ciel",

	-- Tailles (les gros mots anglais restent, comme dans le doc 04)
	["Size.Normal"] = "Normal",
	["Size.Big"] = "BIG",
	["Size.Large"] = "LARGE",
	["Size.Huge"] = "HUGE",
	["Size.Massive"] = "MASSIVE",
	["Size.Gigantic"] = "GIGANTIC",
	["Size.Colossal"] = "COLOSSAL",

	-- Lames
	["Blade.PocketKnife"] = "Couteau de poche",
	["Blade.HunterKnife"] = "Couteau du chasseur",
	["Blade.BushMachete"] = "Machette de brousse",
	["Blade.DojoBokken"] = "Bokken du dojo",
	["Blade.SilverWakizashi"] = "Wakizashi d'argent",
	["Blade.EmberFang"] = "Croc de Braise",
	["Blade.TideEdge"] = "Lame des Marées",
	["Blade.TitanCleaver"] = "Couperet du Titan",
	["Blade.ThunderRail"] = "Rail du Tonnerre",
	["Blade.SpectralScythe"] = "Faux Spectrale",
	["Blade.FrostEmberTwins"] = "Jumelles Givre-Braise",
	["Blade.PrismBlade"] = "Lame Prisme",
	["Blade.VoidRender"] = "Déchireuse du Néant",
	["Blade.Starforged"] = "Forgée-des-Étoiles",
	["Blade.ElderWyrmFang"] = "Croc du Wyrm Ancien",

	-- Techniques signature
	["Technique.WhiteSlash"] = "ENTAILLE BLANCHE",
	["Technique.CrossSlash"] = "DOUBLE ENTAILLE EN X",
	["Technique.LeafStorm"] = "PLUIE DE FEUILLES",
	["Technique.DojoShockwave"] = "ONDE DE CHOC DU DOJO",
	["Technique.LightningDraw"] = "DÉGAINAGE ÉCLAIR",
	["Technique.RingOfFire"] = "CERCLE DE FEU",
	["Technique.GreatWave"] = "GRANDE VAGUE",
	["Technique.EarthSplitter"] = "FENTE DU SOL",
	["Technique.ThunderRush"] = "RUÉE ÉCLAIR",
	["Technique.Harvest"] = "MOISSON",
	["Technique.ElementalCross"] = "CROIX ÉLÉMENTAIRE",
	["Technique.Refraction"] = "RÉFRACTION",
	["Technique.Breach"] = "BRÈCHE",
	["Technique.MeteorRain"] = "PLUIE DE MÉTÉORES",
	["Technique.DragonBreath"] = "SOUFFLE DU DRAGON",

	-- Mannequins
	["Dummy.StrawBale"] = "Botte de paille",
	["Dummy.WoodenDummy"] = "Mannequin de bois",
	["Dummy.BambooPost"] = "Poteau de bambou",
	["Dummy.StoneGolem"] = "Golem de pierre",
	["Dummy.DojoArmor"] = "Armure de dojo",
	["Dummy.CrystalTotem"] = "Totem de cristal",
	["Dummy.BronzeAutomaton"] = "Automate de bronze",
	["Dummy.MagmaGolem"] = "Golem de magma",

	-- Mannequins, nom court sur le panneau d'amélioration (« PAILLE > BOIS »)
	["DummyShort.StrawBale"] = "PAILLE",
	["DummyShort.WoodenDummy"] = "BOIS",
	["DummyShort.BambooPost"] = "BAMBOU",
	["DummyShort.StoneGolem"] = "PIERRE",
	["DummyShort.DojoArmor"] = "ARMURE",
	["DummyShort.CrystalTotem"] = "CRISTAL",
	["DummyShort.BronzeAutomaton"] = "BRONZE",
	["DummyShort.MagmaGolem"] = "MAGMA",
	["Sign.Upgrade"] = "{from} > {to}",
	["Sign.Max"] = "MAX",

	-- Entraînement
	["Train.Leave"] = "QUITTER",
	["Train.RangeNext"] = "RANGE : {range} · PROCHAIN : {zone}",
	["Train.RangeMax"] = "RANGE : {range} · DERNIER BIOME ATTEINT",
	["Train.Streak"] = "SÉRIE x{n}",
	["Train.Boost"] = "x{mult} · {n} COUPS",
	["Train.BoostOne"] = "x{mult} · 1 COUP",
	["Train.BubbleLabel"] = "x{mult}",

	-- Plateforme, jauge et mode Lancer
	["Launch.Prompt"] = "LANCER",
	["Launch.Stop"] = "CLIQUE POUR ARRÊTER !",
	["Launch.Exceptional"] = "EXCEPTIONNEL !",
	["Launch.RangeMax"] = "RANGE MAX",
	["Launch.Rebound"] = "REBOND !",
	["Launch.SniperSoon"] = "Le mode Sniper arrive bientôt !",
	["Launch.Soon"] = "BIENTÔT",
	["Launch.PickPrey"] = "CHOISIS TA PROIE !",
	["Launch.RandomPick"] = "AU HASARD !",

	-- Cinématique de capture
	["Capture.Luck"] = "🍀 CHANCE x{n} 🍀",
	["Capture.Mult"] = "x{n}",
	["Capture.Skip"] = "PASSER",
	["Capture.Technique"] = "{name} !",
	["Capture.MutatedName"] = "{animal} {mutation}",
	["Capture.FullName"] = "{animal} {mutation} {size}",
	["Capture.Odds"] = "[1 sur {n}]",
	["Capture.Shout"] = "{text} !",
	["Capture.Income"] = "+{n} $/s",
	["Capture.Continue"] = "CLIQUE POUR CONTINUER",
	["Capture.Caught"] = "TU AS CAPTURÉ",
	["Capture.Lucky"] = "QUELLE CHANCE !",
	["Capture.NewSpecies"] = "Nouvelle espèce dans ton Index !",
	["Capture.Announce"] = "🍀 {player} a capturé {name} — 1 sur {n} !",
	["Capture.PlotFull"] = "Plot plein : l'animal va dans ton sac",

	-- Prompts et toasts
	["Prompt.Buy"] = "ACHETER",
	["Notify.NotEnoughCash"] = "Pas assez d'argent !",
	["Notify.DummyBought"] = "Nouveau mannequin : {name} !",
	["Notify.Failed"] = "Ça n'a pas marché. Réessaie.",

	-- HUD (tuiles)
	["Hud.Index"] = "Index",
	["Hud.Blades"] = "Lames",
	["Hud.Animals"] = "Animaux",

	-- Blade Shop
	["BladeShop.Title"] = "Blade Shop",
	["BladeShop.Equipped"] = "ÉQUIPÉE",
	["BladeShop.Equip"] = "ÉQUIPER",
	["BladeShop.Preview"] = "APERÇU",
	["BladeShop.Bought"] = "Nouvelle lame : {name} !",
	["AttackSet.Light"] = "LÉGER",
	["AttackSet.Katana"] = "KATANA",
	["AttackSet.Heavy"] = "LOURD",
	["AttackSet.Scythe"] = "FAUX",
	["AttackSet.Dual"] = "DOUBLE",

	-- Index
	["Index.Title"] = "Index des animaux",
	["Index.Unlocked"] = "Débloqués : {a}/{b}",
	["Index.Unknown"] = "???",
	["Index.Percent"] = "({n} %)",
	["Index.FoundIn"] = "Vit dans : {zone}",
	["Index.NotCaught"] = "Pas encore capturé",

	-- Mes animaux
	["Animals.Title"] = "Mes animaux",
	["Animals.OnPlot"] = "SUR TON PLOT {a}/{b}",
	["Animals.InBag"] = "DANS TON SAC {n}",
	["Animals.PickUp"] = "RAMASSER",
	["Animals.Place"] = "POSER",
	["Animals.Sell"] = "VENDRE",
	["Animals.SellConfirm"] = "Vendre pour {price} ?",
	["Animals.Yes"] = "OUI",
	["Animals.No"] = "NON",
	["Animals.EquipBest"] = "ÉQUIPER LE MEILLEUR",
	["Animals.Empty"] = "Aucun animal. Va en capturer un !",
	["Animals.Income"] = "({n})",
	["Animals.More"] = "+{n} de plus",
	["Animals.Sold"] = "Vendu pour {price} !",
	["Animals.PlotFull"] = "Ton plot est plein !",

	-- Vente
	["Sell.Title"] = "Vendre des animaux",
	["Sell.BagValue"] = "VALEUR DU SAC",
	["Sell.SellAll"] = "TOUT VENDRE ({n})",
	["Sell.Bag"] = "SAC {n}",
	["Sell.Empty"] = "Aucun animal dans ton sac !",

	-- Paramètres
	["Settings.Title"] = "Paramètres",
	["Settings.Aim"] = "DISTANCE VISÉE",
	["Settings.Min"] = "MIN",
	["Settings.Max"] = "MAX",
	["Settings.Reaches"] = "Atteint : {zone}",
	["Settings.Sfx"] = "EFFETS SONORES",
	["Settings.Music"] = "MUSIQUE",
	["Settings.On"] = "OUI",
	["Settings.Off"] = "NON",

	-- Popup de déblocage
	["Unlock.Blade"] = "NOUVELLE LAME DISPONIBLE !",
	["Unlock.Dummy"] = "NOUVEAU MANNEQUIN DISPONIBLE !",
	["Unlock.CanBuy"] = "TU PEUX ACHETER",

	-- Commandes de debug (Studio et créateur seulement)
	["Debug.BadAnimal"] = "Usage : /addanimal [Espèce] [Mutation] [Taille]",
	["Debug.AnimalPlaced"] = "{id} posé sur ton plot",
	["Debug.AnimalInBag"] = "Plot plein : {id} envoyé dans ton sac",
	["Debug.BadAmount"] = "Usage : /cash <montant>",
	["Debug.BadRange"] = "Usage : /range <montant>",
	["Debug.BadTier"] = "Usage : /tier <1-4> (0 = annule)",
	["Debug.TierForced"] = "Prochaine capture : palier d'attaque {tier}",
	["Debug.TierCleared"] = "Palier d'attaque de nouveau normal",
}
