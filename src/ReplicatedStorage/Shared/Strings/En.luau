--!strict
-- Textes anglais (langue par défaut). Les clés sont les mêmes dans Fr.luau.

return {
	-- Format des nombres
	["Format.DecimalSep"] = ".",
	["Format.ThousandsSep"] = ",",
	["Format.OneIn"] = "1 in {n}",
	["Format.Money"] = "${n}",
	["Format.PerSecond"] = "${n}/s",
	["Format.Fraction"] = "{a} / {b}",

	-- Stats et modes
	["Stat.Range"] = "Range",
	["Stat.Cash"] = "Cash",
	["Mode.Throw"] = "THROW",
	["Mode.Sniper"] = "SNIPER",

	-- Erreurs
	["Error.DataLoad"] = "Your data couldn't be loaded. Please rejoin.",
	["Error.SessionEnded"] = "Your data was opened on another server. Please rejoin.",

	-- Zones
	["Zone.Meadow"] = "Meadow",
	["Zone.Savanna"] = "Savanna",
	["Zone.Jungle"] = "Jungle",
	["Zone.Desert"] = "Desert",
	["Zone.Tundra"] = "Tundra",
	["Zone.Swamp"] = "Swamp",
	["Zone.Reef"] = "Reef",
	["Zone.Volcano"] = "Volcano",
	["Zone.AncientRuins"] = "Ancient Ruins",
	["Zone.SkyPeaks"] = "Sky Peaks",
	["Zone.ShadowRealm"] = "Shadow Realm",
	["Zone.Cosmos"] = "Cosmos",

	-- Décor (panneaux du hub)
	["World.BladeShop"] = "Blade Shop",
	["World.Sell"] = "Sell",
	["World.TopCash"] = "TOP CASH",
	["World.TopRange"] = "TOP RANGE",
	["World.TopCatch"] = "RAREST CATCH",
	["World.Events"] = "EVENTS",
	["World.EventsSoon"] = "Weather events are coming soon!",

	-- Animaux
	["Animal.Chick"] = "Chick",
	["Animal.Bunny"] = "Bunny",
	["Animal.Frog"] = "Frog",
	["Animal.Sheep"] = "Sheep",
	["Animal.Pig"] = "Pig",
	["Animal.Fox"] = "Fox",
	["Animal.Pony"] = "Pony",
	["Animal.GladeStag"] = "Glade Stag",
	["Animal.Meerkat"] = "Meerkat",
	["Animal.Warthog"] = "Warthog",
	["Animal.Zebra"] = "Zebra",
	["Animal.Ostrich"] = "Ostrich",
	["Animal.Giraffe"] = "Giraffe",
	["Animal.Rhino"] = "Rhino",
	["Animal.Elephant"] = "Elephant",
	["Animal.SolarLion"] = "Solar Lion",
	["Animal.DartFrog"] = "Dart Frog",
	["Animal.Toucan"] = "Toucan",
	["Animal.Sloth"] = "Sloth",
	["Animal.Monkey"] = "Monkey",
	["Animal.Tapir"] = "Tapir",
	["Animal.NightPanther"] = "Night Panther",
	["Animal.Tiger"] = "Tiger",
	["Animal.JadeGorilla"] = "Jade Gorilla",

	-- Raretés
	["Rarity.Common"] = "Common",
	["Rarity.Uncommon"] = "Uncommon",
	["Rarity.Rare"] = "Rare",
	["Rarity.Epic"] = "Epic",
	["Rarity.Legendary"] = "Legendary",
	["Rarity.Mythic"] = "Mythic",
	["Rarity.Secret"] = "Secret",
	["Rarity.Cosmic"] = "Cosmic",
	["Rarity.Divine"] = "Divine",

	-- Mutations
	["Mutation.None"] = "",
	["Mutation.Silver"] = "Silver",
	["Mutation.Gold"] = "Gold",
	["Mutation.Ruby"] = "Ruby",
	["Mutation.Rainbow"] = "Rainbow",

	-- Tailles
	["Size.Normal"] = "Normal",
	["Size.Big"] = "BIG",
	["Size.Large"] = "LARGE",
	["Size.Huge"] = "HUGE",
	["Size.Massive"] = "MASSIVE",
	["Size.Gigantic"] = "GIGANTIC",
	["Size.Colossal"] = "COLOSSAL",

	-- Lames
	["Blade.PocketKnife"] = "Pocket Knife",
	["Blade.HunterKnife"] = "Hunter's Knife",
	["Blade.BushMachete"] = "Bush Machete",
	["Blade.DojoBokken"] = "Dojo Bokken",
	["Blade.SilverWakizashi"] = "Silver Wakizashi",
	["Blade.EmberFang"] = "Ember Fang",
	["Blade.TideEdge"] = "Tide Edge",
	["Blade.TitanCleaver"] = "Titan Cleaver",
	["Blade.ThunderRail"] = "Thunder Rail",
	["Blade.SpectralScythe"] = "Spectral Scythe",
	["Blade.FrostEmberTwins"] = "Frost-Ember Twins",
	["Blade.PrismBlade"] = "Prism Blade",
	["Blade.VoidRender"] = "Voidrender",
	["Blade.Starforged"] = "Starforged",
	["Blade.ElderWyrmFang"] = "Elder Wyrm Fang",

	-- Techniques signature
	["Technique.WhiteSlash"] = "WHITE SLASH",
	["Technique.CrossSlash"] = "X-SLASH",
	["Technique.LeafStorm"] = "LEAF STORM",
	["Technique.DojoShockwave"] = "DOJO SHOCKWAVE",
	["Technique.LightningDraw"] = "LIGHTNING DRAW",
	["Technique.RingOfFire"] = "RING OF FIRE",
	["Technique.GreatWave"] = "GREAT WAVE",
	["Technique.EarthSplitter"] = "EARTH SPLITTER",
	["Technique.ThunderRush"] = "THUNDER RUSH",
	["Technique.Harvest"] = "HARVEST",
	["Technique.ElementalCross"] = "ELEMENTAL CROSS",
	["Technique.Refraction"] = "REFRACTION",
	["Technique.Breach"] = "BREACH",
	["Technique.MeteorRain"] = "METEOR RAIN",
	["Technique.DragonBreath"] = "DRAGON'S BREATH",

	-- Mannequins
	["Dummy.StrawBale"] = "Straw Bale",
	["Dummy.WoodenDummy"] = "Wooden Dummy",
	["Dummy.BambooPost"] = "Bamboo Post",
	["Dummy.StoneGolem"] = "Stone Golem",
	["Dummy.DojoArmor"] = "Dojo Armor",
	["Dummy.CrystalTotem"] = "Crystal Totem",
	["Dummy.BronzeAutomaton"] = "Bronze Automaton",
	["Dummy.MagmaGolem"] = "Magma Golem",

	-- Mannequins, nom court sur le panneau d'amélioration (« STRAW > WOOD »)
	["DummyShort.StrawBale"] = "STRAW",
	["DummyShort.WoodenDummy"] = "WOOD",
	["DummyShort.BambooPost"] = "BAMBOO",
	["DummyShort.StoneGolem"] = "STONE",
	["DummyShort.DojoArmor"] = "ARMOR",
	["DummyShort.CrystalTotem"] = "CRYSTAL",
	["DummyShort.BronzeAutomaton"] = "BRONZE",
	["DummyShort.MagmaGolem"] = "MAGMA",
	["Sign.Upgrade"] = "{from} > {to}",
	["Sign.Max"] = "MAX",

	-- Entraînement
	["Train.Leave"] = "LEAVE",
	["Train.RangeNext"] = "RANGE: {range} · NEXT: {zone}",
	["Train.RangeMax"] = "RANGE: {range} · LAST BIOME REACHED",
	["Train.Streak"] = "STREAK x{n}",
	["Train.Boost"] = "x{mult} · {n} HITS",
	["Train.BoostOne"] = "x{mult} · 1 HIT",
	["Train.BubbleLabel"] = "x{mult}",

	-- Plateforme, jauge et mode Lancer
	["Launch.Prompt"] = "LAUNCH",
	["Launch.Stop"] = "CLICK TO STOP!",
	["Launch.Exceptional"] = "EXCEPTIONAL!",
	["Launch.RangeMax"] = "RANGE MAX",
	["Launch.Rebound"] = "REBOUND!",
	["Launch.SniperSoon"] = "Sniper mode is coming soon!",
	["Launch.Soon"] = "SOON",
	["Launch.PickPrey"] = "PICK YOUR PREY!",
	["Launch.RandomPick"] = "RANDOM PICK!",

	-- Capture cinematic
	["Capture.Luck"] = "🍀 LUCK x{n} 🍀",
	["Capture.Mult"] = "x{n}",
	["Capture.Skip"] = "SKIP",
	["Capture.Technique"] = "{name}!",
	["Capture.MutatedName"] = "{mutation} {animal}",
	["Capture.FullName"] = "{mutation} {size} {animal}",
	["Capture.Odds"] = "[1 in {n}]",
	["Capture.Shout"] = "{text}!",
	["Capture.Income"] = "+${n}/s",
	["Capture.Continue"] = "CLICK TO CONTINUE",
	["Capture.Caught"] = "YOU CAUGHT",
	["Capture.Lucky"] = "WHAT LUCK!",
	["Capture.NewSpecies"] = "New species in your Index!",
	["Capture.Announce"] = "🍀 {player} caught {name} — 1 in {n}!",
	["Capture.PlotFull"] = "Plot full: the animal goes into your bag",

	-- Prompts et toasts
	["Prompt.Buy"] = "BUY",
	["Notify.NotEnoughCash"] = "Not enough cash!",
	["Notify.DummyBought"] = "New dummy: {name}!",
	["Notify.Failed"] = "That didn't work. Try again.",

	-- HUD (tuiles)
	["Hud.Index"] = "Index",
	["Hud.Blades"] = "Blades",
	["Hud.Animals"] = "Animals",

	-- Blade Shop
	["BladeShop.Title"] = "Blade Shop",
	["BladeShop.Equipped"] = "EQUIPPED",
	["BladeShop.Equip"] = "EQUIP",
	["BladeShop.Preview"] = "PREVIEW",
	["BladeShop.Bought"] = "New blade: {name}!",
	["AttackSet.Light"] = "LIGHT",
	["AttackSet.Katana"] = "KATANA",
	["AttackSet.Heavy"] = "HEAVY",
	["AttackSet.Scythe"] = "SCYTHE",
	["AttackSet.Dual"] = "DUAL",

	-- Index
	["Index.Title"] = "Animal Index",
	["Index.Unlocked"] = "Unlocked: {a}/{b}",
	["Index.Unknown"] = "???",
	["Index.Percent"] = "({n}%)",
	["Index.FoundIn"] = "Lives in: {zone}",
	["Index.NotCaught"] = "Not caught yet",

	-- Mes animaux
	["Animals.Title"] = "My Animals",
	["Animals.OnPlot"] = "ON YOUR PLOT {a}/{b}",
	["Animals.InBag"] = "IN YOUR BAG {n}",
	["Animals.PickUp"] = "PICK UP",
	["Animals.Place"] = "PLACE",
	["Animals.Sell"] = "SELL",
	["Animals.SellConfirm"] = "Sell for {price}?",
	["Animals.Yes"] = "YES",
	["Animals.No"] = "NO",
	["Animals.EquipBest"] = "EQUIP BEST",
	["Animals.Empty"] = "No animals yet. Go catch one!",
	["Animals.Income"] = "({n})",
	["Animals.More"] = "+{n} more",
	["Animals.Sold"] = "Sold for {price}!",
	["Animals.PlotFull"] = "Your plot is full!",

	-- Vente
	["Sell.Title"] = "Sell Animals",
	["Sell.BagValue"] = "BACKPACK VALUE",
	["Sell.SellAll"] = "SELL ALL ({n})",
	["Sell.Bag"] = "BACKPACK {n}",
	["Sell.Empty"] = "No animals in your backpack!",

	-- Paramètres
	["Settings.Title"] = "Settings",
	["Settings.Aim"] = "AIM DISTANCE",
	["Settings.Min"] = "MIN",
	["Settings.Max"] = "MAX",
	["Settings.Reaches"] = "Reaches: {zone}",
	["Settings.Sfx"] = "SOUND EFFECTS",
	["Settings.Music"] = "MUSIC",
	["Settings.On"] = "ON",
	["Settings.Off"] = "OFF",

	-- Popup de déblocage
	["Unlock.Blade"] = "NEW BLADE AVAILABLE!",
	["Unlock.Dummy"] = "NEW DUMMY AVAILABLE!",
	["Unlock.CanBuy"] = "YOU CAN NOW BUY",

	-- Commandes de debug (Studio et créateur seulement)
	["Debug.BadAnimal"] = "Usage: /addanimal [Species] [Mutation] [Size]",
	["Debug.AnimalPlaced"] = "{id} placed on your plot",
	["Debug.AnimalInBag"] = "Plot full: {id} sent to your bag",
	["Debug.BadAmount"] = "Usage: /cash <amount>",
	["Debug.BadRange"] = "Usage: /range <amount>",
	["Debug.BadTier"] = "Usage: /tier <1-4> (0 = off)",
	["Debug.TierForced"] = "Next capture: attack tier {tier}",
	["Debug.TierCleared"] = "Attack tier back to normal",
}
