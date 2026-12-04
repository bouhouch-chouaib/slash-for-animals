--!strict
-- Test des boutiques et des menus (étape 8) : état des lames, achat, sac, Index, distance visée,
-- réglages reçus du client, et cohérence des configs dont l'UI a besoin.
-- Module pur, dépendances injectées, lancé en ligne de commande et dans Studio.

local ShopTest = {}

export type Deps = {
	ShopMath: any,
	Blades: any,
	Animals: any,
	Zones: any,
	Provisional: any,
	Sounds: any,
	Launch: any,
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

	-- 4. Lames devenues abordables (popup, pastille)
	local affordable = ShopMath.affordableBlades(Blades.List, owned, bokken.Price)
	check(
		#affordable == 2 and affordable[1] == machete and affordable[2] == bokken,
		"abordables : Machette puis Bokken"
	)
	check(#ShopMath.affordableBlades(Blades.List, owned, 0) == 0, "rien d'abordable sans argent")

	-- 5. Sac et plot, triés du plus cher au moins cher
	local animals = {
		a1 = { Id = "Chick", Mutation = "None", Size = "Normal", Placed = true, Slot = 1 },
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
		if zone.V0 then
			species += #(Animals.ByZone[zone.Id] or {})
		end
	end
	check(species == 24, `24 espèces dans l'Index de la V0 ({species})`)

	-- 7. Biome atteint selon la distance visée
	local last = Zones.lastPlayableIndex()
	local savanna, jungle = Zones.ById.Savanna.RangeRequired, Zones.ById.Jungle.RangeRequired
	check(ShopMath.reachedIndex(0, 1, Zones.List, last) == 1, "Range 0 : Prairie")
	check(ShopMath.reachedIndex(savanna, 1, Zones.List, last) == 2, "seuil de la Savane, visée max : Savane")
	check(ShopMath.reachedIndex(savanna, 0.5, Zones.List, last) == 1, "seuil de la Savane, visée à 50 % : Prairie")
	check(ShopMath.reachedIndex(jungle * 10, 1, Zones.List, last) == last, "jamais au-delà du dernier biome")
	check(ShopMath.reachedIndex(jungle, 1, Zones.List, 2) == 2, "jamais au-delà du biome débloqué")

	-- 8. Réglages reçus du client
	local min = deps.Launch.TargetDistance.Min
	check(ShopMath.cleanSetting("TargetDistance", 0.5, min) == 0.5, "distance visée valide")
	check(ShopMath.cleanSetting("TargetDistance", 7, min) == 1, "distance visée bornée à 1")
	check(ShopMath.cleanSetting("TargetDistance", -3, min) == min, "distance visée bornée au minimum")
	check(ShopMath.cleanSetting("TargetDistance", 0 / 0, min) == nil, "NaN refusé")
	check(ShopMath.cleanSetting("TargetDistance", "1", min) == nil, "texte refusé")
	check(ShopMath.cleanSetting("Sfx", false, min) == false, "sons coupés")
	check(ShopMath.cleanSetting("Music", 1, min) == nil, "nombre refusé pour un interrupteur")
	check(ShopMath.cleanSetting("PreferredMode", "Sniper", min) == nil, "réglage non modifiable ici")
	check(ShopMath.cleanSetting({}, true, min) == nil, "clé invalide refusée")

	-- 9. Ce dont l'UI a besoin : modèle provisoire, textes, sons
	for _, blade in shop do
		check(deps.Provisional.Blades[blade.Id] ~= nil, `aperçu de {blade.Id}`)
		check(deps.Strings[`Blade.{blade.Id}`] ~= nil, `nom de {blade.Id}`)
		check(deps.Strings[`AttackSet.{blade.AttackSet}`] ~= nil, `set {blade.AttackSet}`)
		check(deps.Strings[`Technique.{blade.Signature}`] ~= nil, `technique {blade.Signature}`)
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
		for _, name in { "BladeShop", "Index", "Animals", "Sell", "Settings", "Unlock" } do
			check(theme.Headers[name] ~= nil, `bandeau {name}`)
		end
		for kind in theme.Dice do
			check(theme.Dice[kind] ~= nil, `dé {kind}`)
		end
	end

	log(`ShopTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return ShopTest
