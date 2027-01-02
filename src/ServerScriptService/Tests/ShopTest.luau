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
	Berries: any,
	Products: any,
	Odds: any,
	OfferMath: any,
	LaneMath: any,
	WorldLayout: any,
	QuestMath: any,
	Quests: any,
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

	-- 1. Lames en vente : les 25, dans l'ordre
	local shop = ShopMath.shopBlades(Blades.List)
	check(#shop == 25, `25 lames en vente ({#shop})`)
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
	local tide = Blades.ById.TideEdge
	local closed = table.clone(tide)
	closed.V0 = false
	check(buy(closed, 1e18) == "UnknownItem", "lame retirée de la vente refusée")
	check(buy(tide, tide.Price) == "ok", "lame ouverte le 17 déc. : achat au prix juste")
	check(buy(Blades.ById.HunterKnife, 1e18) == "AlreadyOwned", "lame déjà possédée refusée")
	check(buy(machete, machete.Price - 1) == "NotEnoughCash", "pas assez d'argent")
	check(buy(machete, machete.Price) == "ok", "achat au prix juste")
	check(buy(bokken, bokken.Price) == "ok", "on peut sauter une lame")

	-- 3 bis. Essai : un testeur prend en main les lames trop chères pour lui ou retirées de la vente ;
	-- les autres joueurs, jamais
	check(#ShopMath.shopBlades({ machete, closed }, true) == 2, "un testeur voit une lame retirée de la vente")
	check(#ShopMath.shopBlades({ machete, closed }, false) == 1, "un joueur ne la voit pas")
	check(ShopMath.canTryBlade(tide, owned, true), "un testeur essaie une lame qu'il n'a pas")
	check(not ShopMath.canTryBlade(tide, owned, false), "un joueur ne peut pas l'essayer")
	check(not ShopMath.canTryBlade(Blades.ById.HunterKnife, owned, true), "lame possédée : pas d'essai")
	check(not ShopMath.canTryBlade(nil, owned, true), "lame inconnue : pas d'essai")
	check(ShopMath.bladeState(tide, owned, "HunterKnife", 0, true) == "trial", "carte ESSAYER")
	check(
		ShopMath.bladeState(tide, owned, "HunterKnife", tide.Price, true) == "affordable",
		"assez d'argent : un testeur achète"
	)
	check(ShopMath.bladeState(closed, owned, "HunterKnife", 1e18, true) == "trial", "retirée de la vente : essai seul")
	check(ShopMath.bladeState(tide, owned, "TideEdge", 0, true) == "equipped", "lame prêtée en main")
	check(ShopMath.bladeState(tide, owned, "HunterKnife", 0) == "locked", "trop chère pour un joueur")

	-- 4. Lames devenues abordables (popup, pastille)
	local affordable = ShopMath.affordableBlades(Blades.List, owned, bokken.Price)
	check(
		#affordable == 3
			and affordable[1] == Blades.ById.LumberHatchet
			and affordable[2] == machete
			and affordable[3] == bokken,
		"abordables : Hachette, Machette puis Bokken"
	)
	check(#ShopMath.affordableBlades(Blades.List, owned, 0) == 0, "rien d'abordable sans argent")
	check(
		#ShopMath.affordableBlades(Blades.List, { "PocketKnife", "DojoBokken" }, bokken.Price) == 0,
		"une lame sautée n'est plus annoncée"
	)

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
	-- Traînée d'event : donnée une fois par la dernière récompense de la quête, sans bonus
	local steps = { { Candy = 10 }, { Trail = "Christmas" } } :: { any }
	check(#TrailMath.rewarded(1, steps, {}) == 0, "quête en cours : pas de traînée")
	check(TrailMath.rewarded(2, steps, {})[1] == "Christmas", "quête finie : sa traînée")
	check(#TrailMath.rewarded(2, steps, { Christmas = true }) == 0, "traînée d'event donnée une seule fois")
	check(trails.exists("Christmas") and trails.exists("Meadow") and not trails.exists("Nope"), "traînées connues")
	check(near(TrailMath.multiplier({ Christmas = true }, trails.List, "Cash"), 1), "traînée d'event : sans bonus")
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
	for _, id in deps.Trails.Seasonal do
		local look = looks.ById[id]
		check(look ~= nil and looks.Items.Drops[look.Drop] ~= nil, `apparence de la traînée {id}`)
		check(look ~= nil and not images[look.Items], `objets propres à {id}`)
		check(deps.Strings[`Trail.{id}`] ~= nil, `nom de la traînée {id}`)
	end

	-- 8. Réglages reçus du client
	local most = 1e15
	check(ShopMath.cleanSetting("TargetRange", 1500, most) == 1500, "Range visée valide")
	check(ShopMath.cleanSetting("TargetRange", math.huge, most) == most, "Range visée bornée à la fin du couloir")
	check(ShopMath.cleanSetting("TargetRange", -3, most) == 0, "Range visée négative : MAX")
	check(ShopMath.cleanSetting("TargetRange", 0 / 0, most) == nil, "NaN refusé")
	check(ShopMath.cleanSetting("TargetRange", "1", most) == nil, "texte refusé")
	check(ShopMath.cleanSetting("TargetDistance", 0.5, most) == nil, "ancien réglage refusé")
	check(ShopMath.cleanSetting("Sfx", false, most) == false, "sons coupés")
	check(ShopMath.cleanSetting("SmallAnimals", true, most) == true, "petits animaux")
	check(ShopMath.cleanSetting("SmallAnimals", 0.01, most) == nil, "petits animaux : oui ou non, rien d'autre")
	check(ShopMath.cleanSetting("Music", 1, most) == nil, "nombre refusé pour un interrupteur")
	check(ShopMath.cleanSetting("PreferredMode", "Sniper", most) == nil, "réglage non modifiable ici")
	check(ShopMath.cleanSetting({}, true, most) == nil, "clé invalide refusée")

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

	-- 9. Ce dont l'UI a besoin : textes, sons (les modèles finis des 25 lames sont dans la place, hors de portée d'ici)
	for _, blade in shop do
		check(deps.Strings[`Blade.{blade.Id}`] ~= nil, `nom de {blade.Id}`)
		check(deps.Strings[`Rarity.{blade.Rarity}`] ~= nil, `rareté {blade.Rarity}`)
	end
	for _, name in { "ui_open", "ui_close", "unlock_popup", "purchase_success", "error_buzz", "sell", "place_animal" } do
		check(deps.Sounds.List[name] ~= nil, `son {name}`)
	end
	local theme = deps.Theme
	if theme then
		for _, blade in Blades.List do
			check(theme.BladeCard[blade.Rarity] ~= nil, `fond de carte {blade.Rarity}`)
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
		for _, rarity in { "Exotic", "Ethereal", "Celestial", "Secret", "Divine", "Omega", "Cosmic", "Supreme" } do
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
		check(reels.RowWidth <= reels.Bay.Width, "les rouleaux tiennent dans la machine")
	end

	-- Boutique Robux : offres complètes, montants des lots
	local offers: { [string]: boolean } = {}
	for _, section in deps.Shop.Sections do
		check(deps.Strings[`Shop.{section.Id}`] ~= nil, `titre de la section {section.Id}`)
		check(
			section.Kind == "Banner" or section.Kind == "Egg" or #section.Offers % section.Columns == 0,
			`{section.Id} : des lignes pleines`
		)
		for _, offer in section.Offers do
			check(not offers[offer.Id], `offre {offer.Id} unique`)
			offers[offer.Id] = true
			local product = deps.Products.ById[offer.Id]
			check(product ~= nil and not product.Retired, `{offer.Id} est un produit en vente`)
			local give = product and product.Give or {}
			check(
				give.LuckySlash ~= nil
					or give.Berry ~= nil
					or give.Egg ~= nil
					or give.Minutes ~= nil
					or give.Share ~= nil
					or deps.Strings[`Shop.{offer.Id}`] ~= nil,
				`nom de {offer.Id}`
			)
			if offer.Also then
				check(not offers[offer.Also], `offre {offer.Also} unique`)
				offers[offer.Also] = true
				local also = deps.Products.ById[offer.Also]
				check(
					also ~= nil and also.Give ~= nil and also.Give.Berry == give.Berry and also.Give.Egg == give.Egg,
					`{offer.Also} : la même baie ou le même œuf que {offer.Id}`
				)
			end
		end
	end

	-- Baies de chance : chacune a sa carte (x1 et x3), un nom, et vise une issue qui existe
	local Berries = deps.Berries
	local berryKinds: { [string]: boolean } = {}
	for _, kind in Berries.Kinds do
		berryKinds[kind] = true
	end
	local berrySection = nil
	for _, section in deps.Shop.Sections do
		if section.Kind == "Berry" then
			berrySection = section
		end
	end
	check(berrySection ~= nil and #berrySection.Offers == #Berries.List, "une carte par baie dans la boutique")
	check(deps.Shop.Sections[1].Tab ~= nil, "la première section a son icône dans la barre")
	for _, section in deps.Shop.Sections do
		local tab = section.Tab
		check(tab == nil or (tab.Icon or tab.Egg) ~= nil, `{section.Id} : icône de la barre`)
	end
	for _, berry in Berries.List do
		check(berryKinds[berry.Kind] == true, `baie {berry.Id} : sorte {berry.Kind}`)
		local outcomes = if berry.Kind == "Size" then deps.Rolls.SizeById else deps.Rolls.MutationById
		check(outcomes[berry.Target] ~= nil, `baie {berry.Id} : vise {berry.Target}`)
		check(deps.Strings[`Berry.{berry.Id}`] ~= nil, `baie {berry.Id} : nom`)
		check(#berry.Slices >= 3 and #berry.Slices <= 10, `baie {berry.Id} : ses tranches`) -- 20 couleurs au plus dans un dégradé
		local lots: { [number]: boolean } = {}
		for _, product in deps.Products.List do
			if product.Give and product.Give.Berry == berry.Id then
				lots[product.Give.Count or 1] = true
				check(product.Odds == "Berry" and product.Robux > 0, `{product.Id} : chances affichées, prix`)
			end
		end
		check(lots[1] == true and lots[3] == true, `baie {berry.Id} : x1 et x3`)
	end

	-- Produits Robux : liste validée, rien d'incomplet, vente fermée tant qu'ils ne sont pas créés sur Roblox
	local Products, Odds, OfferMath = deps.Products, deps.Odds, deps.OfferMath
	local function full(boards: { any }, label: string)
		for _, board in boards do
			check(deps.Strings[board.Title] ~= nil, `{label} : titre {board.Title}`)
			for column = 1, #board.Rows[1].Values do
				local sum = 0
				for _, row in board.Rows do
					sum += row.Values[column]
				end
				check(math.abs(sum - 1) < 1e-6, `{label} : {board.Title} colonne {column} fait {sum}`)
			end
			for _, key in board.Columns or {} do
				check(deps.Strings[key] ~= nil, `{label} : colonne {key}`)
			end
		end
	end
	local seenAssets: { [number]: string } = {}
	local passes, names = 0, 0
	for _, product in Products.List do
		check(Products.ById[product.Id] == product, `{product.Id} : identifiant unique`)
		check(product.Robux > 0 and product.Robux % 1 == 0, `prix de {product.Id}`)
		check(deps.Strings[`Product.{product.Id}`] ~= nil, `nom de {product.Id}`)
		passes += if product.Pass then 1 else 0
		-- Les œufs sont arrivés après la liste validée
		names += if product.Soon or (product.Give and product.Give.Egg) then 0 else 1
		if product.Asset > 0 then
			check(seenAssets[product.Asset] == nil, `{product.Id} : même numéro que {seenAssets[product.Asset]}`)
			seenAssets[product.Asset] = product.Id
		end
		check(
			not Products.Open or product.Soon or product.Asset > 0,
			`{product.Id} : vente ouverte sans produit Roblox`
		)
		check((product.Pass == true) == (product.Bonus ~= nil), `{product.Id} : un pass a un bonus`)
		if product.Gift then
			local pass = Products.ById[product.Gift]
			check(pass ~= nil and pass.Pass == true, `{product.Id} : offre un pass`)
			check(pass.Robux == product.Robux, `{product.Id} : au prix du pass`)
		end
		local eggId = product.Give and product.Give.Egg
		if eggId then
			local egg = Products.Eggs[eggId]
			check(egg ~= nil and (product.Give.Count or 0) >= 1, `{product.Id} : œuf connu`)
			check(product.Odds == "Egg", `{product.Id} : chances affichées`)
			check(deps.Strings[`Shop.Hatched.{eggId}`] ~= nil, `{product.Id} : titre de l'éclosion`)
			check((egg.Animals == nil) ~= (egg.Ranks == nil), `{product.Id} : ses animaux, ou ceux du biome`)
			-- Un œuf de biome donne partout quatre animaux de ce biome, tous différents
			for _, zone in Zones.List do
				local residents, seenIds = Animals.forZone(zone.Id), {}
				for _, animal in OfferMath.species(egg, residents) do
					check(seenIds[animal.Id] == nil, `{product.Id} : {animal.Id} deux fois ({zone.Id})`)
					seenIds[animal.Id] = true
					local home = false
					for _, resident in residents do
						home = home or resident.Id == animal.Id
					end
					check(home == (egg.Ranks ~= nil), `{product.Id} : {animal.Id} à sa place ({zone.Id})`)
				end
			end
			local residents = Animals.forZone(Zones.List[2].Id)
			local outcomes = OfferMath.species(egg, residents)
			local share = 0
			for _, animal in outcomes do
				share += animal.P
				check(deps.Strings[`Animal.{animal.Id}`] ~= nil, `{product.Id} : {animal.Id} existe`)
				local beast = Animals.ById[animal.Id]
				if egg.Animals then
					check(
						beast ~= nil and beast.Event == "Shop" and beast.Rarity == "Exclusive",
						`{product.Id} : {animal.Id} est exclusif`
					)
					check(beast ~= nil and beast.Egg == egg.Look, `{product.Id} : {animal.Id} sort de cet œuf`)
				end
			end
			check(math.abs(share - 1) < 1e-9, `{product.Id} : 100 % en tout`)
			-- Les chances affichées sont celles du tirage
			local boards = Odds.fixed(egg)
			table.insert(boards, Odds.hatch(outcomes))
			full(boards, product.Id)
			local seed, hits = 7, 0 -- suite fixe : le même tirage à chaque test, hors de Studio aussi
			local tries = 20_000
			for _ = 1, tries do
				local id, mutation, size, oneIn = OfferMath.hatch(egg, residents, function()
					seed = (seed * 16807) % 2147483647
					return seed / 2147483647
				end)
				hits += if id == outcomes[1].Id then 1 else 0
				if
					not Animals.ById[id]
					or not deps.Rolls.MutationById[mutation]
					or not deps.Rolls.SizeById[size]
					or oneIn < 1
				then
					check(false, `{product.Id} : tirage connu`)
					break
				end
			end
			check(math.abs(hits / tries - outcomes[1].P) < 0.02, `{product.Id} : tirage fidèle`)
		end
		local dice = product.Give and product.Give.Dice
		if dice then
			check(
				deps.Rolls.DiceFaces[dice] ~= nil and product.Odds ~= nil,
				`{product.Id} : dé connu, chances affichées`
			)
			check(dice ~= "Void" and dice ~= "Glitch", `{product.Id} : ce dé n'est pas en vente`)
		end
		if product.Give and product.Give.LuckySlash then
			check(product.Odds ~= nil, `{product.Id} : chances affichées`)
		end
	end
	check(passes == 2 and names == 35, `2 passes et 33 produits ({passes}, {names - passes})`)

	-- Chances : chaque colonne fait 100 %, et un dé de plus ne fait pas baisser les belles mutations
	full(Odds.fixed(deps.Rolls.LuckySlash), "Lucky Slash")
	full(Odds.capture({ "Normal", "Normal" }, deps.Rolls, deps.RollMath), "prise")
	for _, kind in { "Gold", "Rainbow" } do
		local boards = Odds.dice({ "Normal" }, kind, deps.Rolls, deps.RollMath)
		full(boards, `dé {kind}`)
		for _, board in boards do
			local last = board.Rows[#board.Rows].Values
			check(last[2] > last[1], `dé {kind} : {board.Title} plus de chances`)
		end
	end
	for _, berry in Berries.List do
		for _, lucky in { false, true } do
			local boards = Odds.berry({ "Normal" }, berry, Berries.Mult, deps.Rolls, deps.RollMath, lucky)
			full(boards, `baie {berry.Id}`)
			for _, row in boards[1].Rows do
				if row.Id == berry.Target then
					local gain = if row.Values[1] > 0 then row.Values[2] / row.Values[1] else 0
					check(gain > 1.3 and gain <= Berries.Mult, `baie {berry.Id} : chances x{gain}`)
				end
			end
		end
	end
	for _, zone in Zones.List do
		local residents = Animals.forZone(zone.Id)
		if #residents > 0 then
			full({ Odds.species(residents, deps.Rolls, deps.RollMath) }, `espèces {zone.Id}`)
			full(Odds.egg(deps.Quests.Eggs.Quest, residents), `œuf {zone.Id}`)
		end
	end
	full({ Odds.guest("Lion", 0.3) }, "rare de passage")
	check(Odds.percent(0.5) == "50%" and Odds.percent(0) == "0%", "% entiers")
	check(Odds.percent(0.1234) == "12.34%", "% à deux chiffres")
	check(Odds.percent(0.00002) ~= "0%", "une petite chance ne s'affiche pas à 0")

	-- Offres : mutation suivante, appât, pack de départ
	local mutations, lastSold = deps.Rolls.Mutations, Products.Moments.MutationUp.Last
	check(OfferMath.nextMutation("None", mutations, lastSold) == "Silver", "sans mutation → Argent")
	check(OfferMath.nextMutation(lastSold, mutations, lastSold) == nil, "Arc-en-ciel : rien de mieux à vendre")
	check(OfferMath.nextMutation("Diamond", mutations, lastSold) == nil, "Diamant : rien de mieux")
	local lureCfg = Products.Moments.Lure
	local farm = Animals.forZone(Zones.List[1].Id)
	local index: { [string]: boolean } = {}
	check(OfferMath.lure(farm[1].Id, farm, index, lureCfg) == nil, "Index vide : pas d'appât")
	for _, animal in farm do
		index[animal.Id] = true
	end
	check(OfferMath.lure(farm[1].Id, farm, index, lureCfg) == nil, "déjà capturé : pas d'appât")
	index[farm[1].Id], index[farm[#farm].Id] = nil :: any, nil :: any
	check(OfferMath.lure(farm[1].Id, farm, index, lureCfg) == "Lure", "deux manquent : appât")
	check(OfferMath.lure(farm[#farm].Id, farm, index, lureCfg) == "LureLast", "le plus rare : grand appât")
	check(OfferMath.starterLeft({ Since = 0, Bought = false }, 500, 100) == 0, "pack pas encore proposé")
	check(OfferMath.starterLeft({ Since = 450, Bought = false }, 500, 100) == 50, "pack : il reste 50 s")
	check(OfferMath.starterLeft({ Since = 450, Bought = true }, 500, 100) == 0, "pack déjà acheté")

	-- Ticket : le point visé est bien dans le biome d'après
	local LaneMath = deps.LaneMath
	local last = Zones.lastPlayableIndex()
	for zoneIndex = 2, last do
		for _, progress in { Products.Moments.Ticket.From, Products.Moments.Ticket.To } do
			local spot, range = LaneMath.placeIn(zoneIndex, progress, Zones.List, last, Zones.Layout)
			check(
				deps.WorldLayout.zoneAt(spot.distance, Zones.Layout, last) == zoneIndex,
				`ticket : dans le biome {zoneIndex}`
			)
			check(
				range >= Zones.List[zoneIndex].RangeRequired
					and LaneMath.unlockedIndex(range, Zones.List, last) == zoneIndex,
				`ticket : Range du biome {zoneIndex}`
			)
		end
	end

	-- Changer de quête : même famille, autre genre
	local player = {
		Zone = Zones.List[1],
		Rarities = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret", "Exotic" },
		StrikeGain = 2,
		StrikeSeconds = 0.45,
		Income = 10,
	}
	for tier in deps.Quests.Tiers do
		for family, kinds in deps.Quests.Families do
			for _, kind in kinds do
				for _, roll in { 0, 0.5, 0.999 } do
					local quest = deps.QuestMath.swap(tier, family, kind, player, deps.Quests, function()
						return roll
					end)
					check(
						quest == nil or (quest.Kind ~= kind and table.find(kinds, quest.Kind) ~= nil),
						`quête changée : {kind} étape {tier}`
					)
				end
			end
		end
	end
	check(ShopMath.cashPack(0, 10, 50_000) == 50_000, "lot d'argent : minimum")
	check(ShopMath.cashPack(1000, 10, 50_000) == 600_000, "lot d'argent : 10 min de revenu")
	check(ShopMath.rangePack(500, 0.2) == 100, "lot de Range : 20 % du seuil")
	local bonuses, bestLot = ShopMath.lotBonuses({
		{ Amount = 100, Price = 10 },
		{ Amount = 190, Price = 20 },
		{ Amount = 450, Price = 30 },
		{ Amount = 480, Price = 40 },
	})
	check(bonuses[1] == 0 and bonuses[2] == 0, "premier lot, ou lot moins avantageux : pas de bonus affiché")
	check(bonuses[3] == 50 and bonuses[4] == 20, "bonus par Robux, comparé au premier lot")
	check(bestLot == 3, "meilleure offre : le plus par Robux, pas le plus gros lot")
	local _, noBest = ShopMath.lotBonuses({ { Amount = 1, Price = 1 }, { Amount = 2, Price = 2 } })
	check(noBest == nil, "aucun lot ne bat le premier : pas de meilleure offre")

	log(`ShopTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return ShopTest
