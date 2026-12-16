--!strict
-- Test des boutiques et des menus (étape 8) : état des lames, achat, sac, Index, distance visée,
-- réglages reçus du client, et cohérence des configs dont l'UI a besoin.
-- Module pur, dépendances injectées, lancé en ligne de commande et dans Studio.

local ShopTest = {}

export type Deps = {
	ShopMath: any,
	TrailMath: any,
	TrailLooks: any,
	Blades: any,
	Animals: any,
	Zones: any,
	Provisional: any,
	Sounds: any,
	Launch: any,
	Rolls: any,
	RollMath: any,
	Cinematic: any,
	BladeAuras: any,
	Shop: any,
	Strings: { [string]: string }, -- table anglaise
	Theme: any?, -- seulement dans Studio (le thème a besoin des Enum de Roblox)
	log: (string) -> (),
}

function ShopTest.run(deps: Deps): { passed: number, failed: number }
	local ShopMath, Blades, Animals, Zones = deps.ShopMath, deps.Blades, deps.Animals, deps.Zones
	local log = deps.log
	local passed, failed = 0, 0

	local function check(ok: boolean, label: string)
		if ok then
			passed += 1
		else
			failed += 1
			log(`  ÉCHEC : {label}`)
		end
	end

	-- 1. Lames en vente : celles de la V0, dans l'ordre
	local shop = ShopMath.shopBlades(Blades.List)
	check(#shop == 6, `6 lames en vente dans la V0 ({#shop})`)
	check(shop[1].Id == Blades.StartBlade, "la lame de départ ouvre le carrousel")
	for index = 2, #shop do
		check(shop[index].Price > shop[index - 1].Price, `lame {index} plus chère que la précédente`)
	end

	-- 2. État d'une carte
	local owned = { "PocketKnife", "HunterKnife" }
	local machete, bokken = Blades.ById.BushMachete, Blades.ById.DojoBokken
	check(ShopMath.bladeState(Blades.ById.HunterKnife, owned, "HunterKnife", 0) == "equipped", "lame équipée")
	check(ShopMath.bladeState(Blades.ById.PocketKnife, owned, "HunterKnife", 0) == "owned", "lame possédée")
	check(ShopMath.bladeState(machete, owned, "HunterKnife", machete.Price) == "affordable", "prix juste : abordable")
	check(
		ShopMath.bladeState(machete, owned, "HunterKnife", machete.Price - 1) == "locked",
		"1 $ de moins : trop chère"
	)

	-- 3. Achat : refus et accord
	local function buy(blade: any, cash: number): string
		local ok, reason = ShopMath.canBuyBlade(blade, owned, cash)
		return if ok then "ok" else reason
	end
	check(buy(nil, 1e18) == "UnknownItem", "lame inconnue refusée")
	check(buy(Blades.ById.TideEdge, 1e18) == "UnknownItem", "lame hors V0 refusée")
	check(buy(Blades.ById.HunterKnife, 1e18) == "AlreadyOwned", "lame déjà possédée refusée")
	check(buy(machete, machete.Price - 1) == "NotEnoughCash", "pas assez d'argent")
	check(buy(machete, machete.Price) == "ok", "achat au prix juste")
	check(buy(bokken, bokken.Price) == "ok", "on peut sauter une lame")

	-- 3 bis. Essai : un testeur voit les 25 lames et prend en main celles qui ne sont pas en vente ;
	-- les autres joueurs, jamais
	local tide = Blades.ById.TideEdge
	check(#ShopMath.shopBlades(Blades.List, true) == 25, "un testeur voit les 25 lames")
	check(#ShopMath.shopBlades(Blades.List, false) == 6, "un joueur voit les 6 lames en vente")
	check(ShopMath.canTryBlade(tide, owned, true), "un testeur essaie une lame pas en vente")
	check(not ShopMath.canTryBlade(tide, owned, false), "un joueur ne peut pas l'essayer")
	check(not ShopMath.canTryBlade(machete, owned, true), "une lame en vente s'achète, même pour un testeur")
	check(not ShopMath.canTryBlade(nil, owned, true), "lame inconnue : pas d'essai")
	check(ShopMath.bladeState(tide, owned, "HunterKnife", 0, true) == "trial", "carte ESSAYER")
	check(ShopMath.bladeState(tide, owned, "TideEdge", 0, true) == "equipped", "lame prêtée en main")
	check(ShopMath.bladeState(tide, owned, "HunterKnife", 0) == "locked", "carte fermée pour un joueur")

	-- 4. Lames devenues abordables (popup, pastille)
	local affordable = ShopMath.affordableBlades(Blades.List, owned, bokken.Price)
	check(
		#affordable == 2 and affordable[1] == machete and affordable[2] == bokken,
		"abordables : Machette puis Bokken"
	)
	check(#ShopMath.affordableBlades(Blades.List, owned, 0) == 0, "rien d'abordable sans argent")

	-- 5. Sac et plot, triés du plus cher au moins cher
	local animals = {
		a1 = { Id = "Chick", Mutation = "None", Size = "Normal", Placed = true },
		a2 = { Id = "Fox", Mutation = "None", Size = "Normal", Placed = false },
		a3 = { Id = "Chick", Mutation = "None", Size = "Normal", Placed = false },
		a4 = { Id = "Fox", Mutation = "None", Size = "Normal", Placed = false },
	}
	local function value(record: any): number
		return Animals.ById[record.Id].Income
	end
	local bag, bagTotal = ShopMath.sorted(animals, false, value)
	check(#bag == 3 and bag[1] == "a2" and bag[2] == "a4" and bag[3] == "a3", "sac trié par valeur puis par uid")
	check(math.abs(bagTotal - (7.5 + 7.5 + 1)) < 1e-6, "valeur du sac")
	local placed, placedTotal = ShopMath.sorted(animals, true, value)
	check(#placed == 1 and placed[1] == "a1" and placedTotal == 1, "animaux posés")
	local none, noneTotal = ShopMath.sorted({}, false, value)
	check(#none == 0 and noneTotal == 0, "sac vide")

	-- 6. Index
	local meadow = Animals.ByZone.Meadow
	local have, total = ShopMath.indexProgress({ Chick = true, Fox = true, Tiger = true }, meadow)
	check(have == 2 and total == 8, "Prairie : 2/8")
	check(ShopMath.percent(have, total) == 25, "25 %")
	check(ShopMath.percent(1, 3) == 33 and ShopMath.percent(0, 0) == 0, "pourcentage arrondi, sans division par zéro")
	local species = 0
	for _, zone in Zones.List do
		species += #(Animals.ByZone[zone.Id] or {})
	end
	check(species == #Animals.List, `toutes les espèces sont dans l'Index ({species})`)

	-- 6 bis. Traînées de récompense : une par biome, bonus qui ne baisse jamais, argent et Range en alternance
	local trails = deps.Trails
	check(#trails.List == #Zones.List, "une traînée par biome")
	for index, zone in Zones.List do
		local trail = trails.ByZone[zone.Id]
		check(trail ~= nil and trails.List[index] == trail, `traînée de {zone.Id}, dans l'ordre des biomes`)
		check(deps.Strings[`Trail.{zone.Id}`] ~= nil, `nom de la traînée de {zone.Id}`)
		check(trail.Stat == if index % 2 == 1 then "Cash" else "Range", `traînée de {zone.Id} : argent ou Range`)
		check(trail.Bonus >= 0.02 and trail.Bonus <= 0.18, `traînée de {zone.Id} : de +2 % à +18 %`)
		check(index == 1 or trail.Bonus >= trails.List[index - 1].Bonus, `traînée de {zone.Id} : bonus croissant`)
	end

	-- 6 ter. Gagner une traînée : biome entier capturé, une seule fois ; les bonus s'ajoutent
	local TrailMath, needed = deps.TrailMath, trails.SpeciesNeeded
	local caught: { [string]: boolean } = {}
	for index, animal in meadow do
		if index < #meadow then
			caught[animal.Id] = true
		end
	end
	local function earned(unlocked: { [string]: boolean }): { string }
		return TrailMath.earned(caught, unlocked, trails.List, Animals.ByZone, needed)
	end
	check(#earned({}) == 0, "7 espèces sur 8 : pas encore de traînée")
	caught[meadow[#meadow].Id] = true
	check(#earned({}) == 1 and earned({})[1] == "Meadow", "Prairie complète : sa traînée")
	check(#earned({ Meadow = true }) == 0, "traînée donnée une seule fois")
	check(not TrailMath.complete({}, nil, needed), "biome sans animal : jamais complet")
	check(
		not TrailMath.complete({ Chick = true }, { { Id = "Chick" } }, needed),
		"biome livré en partie : pas de traînée"
	)
	local function near(a: number, b: number): boolean
		return math.abs(a - b) < 1e-9
	end
	check(near(TrailMath.multiplier({}, trails.List, "Cash"), 1), "aucune traînée : gains inchangés")
	local two = { Meadow = true, Savanna = true, Jungle = true }
	check(near(TrailMath.multiplier(two, trails.List, "Cash"), 1.06), "Prairie + Jungle : +6 % argent")
	check(near(TrailMath.multiplier(two, trails.List, "Range"), 1.02), "Savane : +2 % Range")

	-- 6 quater. Chaque traînée a ses propres objets, et une chute connue
	local looks, images = deps.TrailLooks, {} :: { [string]: boolean }
	for _, zone in Zones.List do
		local look = looks.ById[zone.Id]
		check(look ~= nil, `apparence de la traînée de {zone.Id}`)
		check(looks.Items.Drops[look.Drop] ~= nil, `chute des objets de {zone.Id}`)
		check(not images[look.Items], `objets propres à {zone.Id}`)
		images[look.Items] = true
	end

	-- 7. Biome atteint selon la distance visée
	local last = Zones.lastPlayableIndex()
	local savanna, jungle = Zones.ById.Savanna.RangeRequired, Zones.ById.Jungle.RangeRequired
	check(ShopMath.reachedIndex(0, 1, Zones.List, last) == 1, "Range 0 : Prairie")
	check(ShopMath.reachedIndex(savanna, 1, Zones.List, last) == 2, "seuil de la Savane, visée max : Savane")
	check(ShopMath.reachedIndex(savanna, 0.5, Zones.List, last) == 1, "seuil de la Savane, visée à 50 % : Prairie")
	check(ShopMath.reachedIndex(1e30, 1, Zones.List, last) == last, "jamais au-delà du dernier biome")
	check(ShopMath.reachedIndex(jungle, 1, Zones.List, 2) == 2, "jamais au-delà du biome débloqué")

	-- 8. Réglages reçus du client
	local min = deps.Launch.TargetDistance.Min
	check(ShopMath.cleanSetting("TargetDistance", 0.5, min) == 0.5, "distance visée valide")
	check(ShopMath.cleanSetting("TargetDistance", 7, min) == 1, "distance visée bornée à 1")
	check(ShopMath.cleanSetting("TargetDistance", -3, min) == min, "distance visée bornée au minimum")
	check(ShopMath.cleanSetting("TargetDistance", 0 / 0, min) == nil, "NaN refusé")
	check(ShopMath.cleanSetting("TargetDistance", "1", min) == nil, "texte refusé")
	check(ShopMath.cleanSetting("Sfx", false, min) == false, "sons coupés")
	check(ShopMath.cleanSetting("SmallAnimals", true, min) == true, "petits animaux")
	check(ShopMath.cleanSetting("SmallAnimals", 0.01, min) == nil, "petits animaux : oui ou non, rien d'autre")
	check(ShopMath.cleanSetting("Music", 1, min) == nil, "nombre refusé pour un interrupteur")
	check(ShopMath.cleanSetting("PreferredMode", "Sniper", min) == nil, "réglage non modifiable ici")
	check(ShopMath.cleanSetting({}, true, min) == nil, "clé invalide refusée")

	-- 8 bis. Échelle des 25 lames : prix et chance moyenne montent à chaque marche, 8 dés au plus,
	-- chaque type de dé a son rouleau
	local Rolls = deps.Rolls
	local previousLog = -math.huge
	for index, blade in Blades.List do
		check(blade.Order == index, `{blade.Id} : rang {index}`)
		if index > 1 then
			check(blade.Price > Blades.List[index - 1].Price, `{blade.Id} plus chère que la précédente`)
		end
		check(#blade.Dice >= 1 and #blade.Dice <= 8, `{blade.Id} : 1 à 8 dés ({#blade.Dice})`)
		local meanLog = 0
		for _, diceType in blade.Dice do
			local range = Rolls.DiceFaces[diceType]
			check(range ~= nil, `{blade.Id} : dé {diceType} connu`)
			check(deps.Cinematic.Reels.Colors[diceType] ~= nil, `{blade.Id} : rouleau {diceType} coloré`)
			if range then
				meanLog += math.log((range.Min + range.Max) / 2)
			end
		end
		check(meanLog > previousLog, `{blade.Id} : chance moyenne plus haute que la précédente`)
		previousLog = meanLog
		check(deps.Strings[`Blade.{blade.Id}`] ~= nil, `nom de {blade.Id}`)
	end
	check(#Blades.List == 25, `25 lames ({#Blades.List})`)
	local low, high = deps.RollMath.luckRange({ "Gold", "Normal" }, Rolls.DiceFaces)
	check(low == 2 and high == 36, "MIN et MAX : produits des plus petites et des meilleures faces")
	check(deps.Strings["BladeShop.LuckRange"] ~= nil, "texte de l'étiquette des rouleaux")

	-- 8 ter. Auras : rien sur les communes, et de plus en plus de couches avec la rareté
	local auras = deps.BladeAuras
	for id in auras.List do
		check(Blades.ById[(string.gsub(id, "_Left$", ""))] ~= nil, `aura {id} : lame connue`)
	end
	for name, texture in auras.Textures do
		check(string.find(texture, "^rbxassetid://%d+$") ~= nil, `texture d'aura {name} envoyée sur Roblox`)
	end
	for _, blade in Blades.List do
		local aura = auras.List[blade.Id]
		check((blade.Rarity == "Common") == (aura == nil), `{blade.Id} : aura selon la rareté`)
		if aura then
			for _, layer in aura.Layers do
				check(auras.Textures[layer.Texture] ~= nil, `{blade.Id} : texture {layer.Texture} connue`)
			end
		end
	end
	-- Nappe animée : boucle entière, et pas de couche par-dessus (les deux lumières des légendaires tournent autour)
	for id, aura in auras.List do
		local sheath = aura.Sheath
		check(sheath ~= nil or #aura.Layers > 0, `{id} : des couches ou une nappe, jamais rien`)
		if sheath then
			-- Seule la lame Divine sème des étoiles et des plumes en plus (demande de Chouaib du 16 déc.)
			local blade = Blades.ById[(id:gsub("_Left$", ""))]
			check(#aura.Layers == 0 or blade.Rarity == "Divine", `{id} : la nappe est seule`)
			check(sheath.Columns * sheath.Cell[1] <= 1024, `{id} : planche de 1024 px de large`)
			check(sheath.Rows * sheath.Cell[2] <= 1024, `{id} : planche de 1024 px de haut`)
			check(sheath.Rate > 0 and sheath.Lag > 0 and sheath.Width > 0, `{id} : réglages de la nappe`)
			check(sheath.Cell[1] % sheath.Slices == 0, `{id} : tronçons en pixels entiers`)
			for _, image in sheath.Images do
				check(string.find(image, "^rbxassetid://%d+$") ~= nil, `{id} : planche envoyée sur Roblox`)
			end
			local front = sheath.Over
			if front then
				check(sheath.Slices == 1, `{id} : calque de devant sur un seul tronçon`)
				check(#front == #sheath.Images, `{id} : autant de planches devant que derrière`)
				for _, image in front do
					check(
						string.find(image, "^rbxassetid://%d+$") ~= nil,
						`{id} : planche de devant envoyée sur Roblox`
					)
				end
			end
			check(not (sheath.Rise and sheath.Spine), `{id} : haut du dessin vers le ciel ou vers le dos, pas les deux`)
			local view = sheath.End
			if view then
				check(sheath.Mount ~= nil, `{id} : vue en bout réservée aux lames en travers du manche`)
				check(
					#view.Images * view.Columns * view.Rows == #sheath.Images * sheath.Columns * sheath.Rows,
					`{id} : même nombre d'images dans les deux vues`
				)
				check(view.Columns * view.Cell[1] <= 1024, `{id} : planche en bout de 1024 px de large`)
				check(view.Rows * view.Cell[2] <= 1024, `{id} : planche en bout de 1024 px de haut`)
				check(view.Facing[1] < view.Facing[2] and view.Facing[2] <= 1, `{id} : fondu entre les deux vues`)
				for _, image in view.Images do
					check(string.find(image, "^rbxassetid://%d+$") ~= nil, `{id} : planche en bout envoyée sur Roblox`)
				end
			end
		end
	end
	-- Réaction au geste : chaque nappe la reçoit, chaque lame ne change que des réglages qui existent
	local motion = auras.Motion
	check(motion.Speed[1] > 0 and motion.Speed[1] < motion.Speed[2], "aura : vitesses de la réaction au geste")
	for id, aura in auras.List do
		local merged = table.clone(motion)
		for key, setting in aura.Motion or {} do
			check(type(motion[key]) == "number" and type(setting) == "number", `{id} : réglage de geste {key} connu`)
			merged[key] = setting
		end
		check(merged.Damping > 0 and merged.Weight > 0, `{id} : ressort`)
	end

	-- Traînée des coups : chaque lame a la sienne, à sa couleur
	for _, blade in Blades.List do
		check(auras.Edges[blade.Id] ~= nil, `{blade.Id} : traînée des coups`)
	end
	local slash = auras.Trail
	check(slash.Seconds > 0 and slash.Seconds <= 0.4 and slash.Taper > 0, "traînée : brève, et qui s'affine")
	check(slash.Segments >= 1 and slash.Spike > 0 and slash.Jump > slash.Spike, "traînée : finesse et saut")
	check(slash.BoostLength > 0 and slash.BoostLength <= 1, "traînée : longueur pendant le x2")
	check(slash.Speed[1] >= 0 and slash.Speed[1] < slash.Speed[2], "traînée : vitesses")
	check(
		slash.Slice[1] >= 0 and slash.Slice[1] < slash.Slice[2] and slash.Slice[2] <= 1,
		"traînée : part tranchante"
	)
	check(#slash.Transparency >= 2 and slash.Transparency[#slash.Transparency] == 1, "traînée : finit transparente")
	for id, edge in auras.Edges do
		check(Blades.ById[(string.gsub(id, "_Left$", ""))] ~= nil, `traînée {id} : lame connue`)
		check(edge.To[1] > edge.From[1] and edge.From[1] > 0, `{id} : traînée de la garde à la pointe`)
		check(#edge.Colors > 0, `{id} : couleur de la traînée`)
		for _, hex in edge.Colors do
			check(string.find(hex, "^#%x%x%x%x%x%x$") ~= nil, `{id} : couleur {hex}`)
		end
	end

	-- Les deux lumières à traînée : à partir de Légendaire, et de plus en plus grandes
	local bright = { Legendary = true, Mythic = true, Exotic = true, Cosmic = true, Divine = true }
	local previousSize = 0
	for _, blade in Blades.List do
		local aura = auras.List[blade.Id]
		local wisps = aura and aura.Wisps
		check((wisps ~= nil) == (bright[blade.Rarity] == true), `{blade.Id} : lumières selon la rareté`)
		if wisps then
			check(#wisps.Colors == 2, `{blade.Id} : deux lumières`)
			if blade.Category ~= "Dual" then
				check(wisps.Size >= previousSize, `{blade.Id} : lumières au moins aussi grandes que la précédente`)
				previousSize = wisps.Size
			end
		end
	end

	-- 9. Ce dont l'UI a besoin : modèle provisoire, textes, sons
	for _, blade in shop do
		check(deps.Provisional.Blades[blade.Id] ~= nil, `aperçu de {blade.Id}`)
		check(deps.Strings[`Blade.{blade.Id}`] ~= nil, `nom de {blade.Id}`)
		check(deps.Strings[`Rarity.{blade.Rarity}`] ~= nil, `rareté {blade.Rarity}`)
	end
	for _, name in { "ui_open", "ui_close", "unlock_popup", "purchase_success", "error_buzz", "sell", "place_animal" } do
		check(deps.Sounds.List[name] ~= nil, `son {name}`)
	end
	local theme = deps.Theme
	if theme then
		for _, blade in Blades.List do
			check(theme.RarityCard[blade.Rarity] ~= nil, `fond de carte {blade.Rarity}`)
		end
		for _, animal in Animals.List do
			check(theme.RarityCard[animal.Rarity] ~= nil, `fond de carte {animal.Rarity}`)
		end
		-- Reflet qui défile sur le nom des plus hautes raretés : une rareté connue, une bande au milieu du texte
		check(
			theme.RarityShine.Exotic ~= nil and theme.RarityShine.Ethereal ~= nil,
			"reflet de l'Exotique et de l'Éthéré"
		)
		-- Au-dessus de Mythique, chaque rareté a tout son spectacle, plus riche que la précédente
		local bursts, pause = 0, math.huge
		for _, rarity in { "Exotic", "Ethereal", "Celestial", "Secret", "Divine", "Omega", "Cosmic" } do
			check(theme.RarityName[rarity] ~= nil, `{rarity} : dégradé du nom`)
			check(theme.RarityShine[rarity] ~= nil and theme.RarityShine[rarity].Pause < pause, `{rarity} : reflet`)
			check(rarity == "Exotic" or theme.RarityDuo[rarity] ~= nil, `{rarity} : deux couleurs`)
			check((deps.Cinematic.Reveal.ExtraBursts[rarity] or 0) > bursts, `{rarity} : gerbes d'éclats`)
			check(deps.Cinematic.Egg.GoldBand[rarity] == true, `{rarity} : bande dorée`)
			bursts, pause = deps.Cinematic.Reveal.ExtraBursts[rarity], theme.RarityShine[rarity].Pause
		end
		for rarity, duo in theme.RarityDuo do
			check(theme.RarityShine[rarity] ~= nil and #duo == 2, `rareté à deux couleurs {rarity}`)
		end
		for rarity, shine in theme.RarityShine do
			check(theme.Rarity[rarity] ~= nil and theme.RarityCard[rarity] ~= nil, `reflet {rarity} : rareté connue`)
			check(shine.Width > 0 and shine.Width < 0.5, `reflet {rarity} : largeur de la bande`)
			check(shine.Core >= 0 and shine.Core < 1, `reflet {rarity} : cœur blanc de la bande`)
			check(shine.Seconds > 0 and shine.Pause >= 0, `reflet {rarity} : durées`)
			check(deps.Strings[`Rarity.{rarity}`] ~= nil, `reflet {rarity} : nom`)
		end
		for _, zone in Zones.List do
			check(theme.BiomeCard[zone.Id] ~= nil, `carte de biome {zone.Id}`)
		end
		for _, name in { "Shop", "BladeShop", "Index", "Animals", "Sell", "Settings", "Unlock" } do
			check(theme.Headers[name] ~= nil, `bandeau {name}`)
		end
		for _, kind in { "error", "success", "info", "announce" } do
			local look = theme.Toast.Kinds[kind]
			check(look ~= nil and theme.Gloss[look.Fill] ~= nil, `message {kind} : couleur brillante connue`)
		end
		local reels = theme.ShopReels
		local widest = 0
		for _, blade in Blades.List do
			widest = math.max(widest, #blade.Dice)
		end
		local reelWidth = math.min(reels.Width, math.floor((reels.RowWidth - (widest - 1) * reels.Gap) / widest))
		check(reelWidth >= 24, `rouleaux lisibles même à {widest} dés ({reelWidth} px)`)
		check(reels.RowWidth + reels.Padding * 2 <= 276, "les rouleaux tiennent dans la carte")
	end

	-- Boutique Robux : offres complètes, montants des lots
	local offers: { [string]: boolean } = {}
	for _, section in deps.Shop.Sections do
		check(deps.Strings[`Shop.{section.Id}`] ~= nil, `titre de la section {section.Id}`)
		check(section.Kind == "Banner" or #section.Offers == section.Columns, `{section.Id} : une ligne pleine`)
		for _, offer in section.Offers do
			check(not offers[offer.Id], `offre {offer.Id} unique`)
			offers[offer.Id] = true
			check(offer.Robux > 0 and offer.Robux % 1 == 0, `prix de {offer.Id}`)
			check(
				offer.Count ~= nil
					or offer.Minutes ~= nil
					or offer.Share ~= nil
					or deps.Strings[`Shop.{offer.Id}`] ~= nil,
				`nom de {offer.Id}`
			)
			check(offer.Tag == nil or deps.Strings[offer.Tag] ~= nil, `autocollant de {offer.Id}`)
		end
	end
	check(deps.Shop.Open == false, "vente fermée tant que MonetizationService n'existe pas")
	check(ShopMath.cashPack(0, 10, 50_000) == 50_000, "lot d'argent : minimum")
	check(ShopMath.cashPack(1000, 10, 50_000) == 600_000, "lot d'argent : 10 min de revenu")
	check(ShopMath.rangePack(500, 0.2) == 100, "lot de Range : 20 % du seuil")

	log(`ShopTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return ShopTest
