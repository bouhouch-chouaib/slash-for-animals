--!strict
-- Badges Roblox (Config/Badges, Shared/BadgeMath) : liste complète, et chacun donné au bon moment.
-- Lancé hors de Studio : lune run tests/run-tests

local BadgeTest = {}

function BadgeTest.run(deps: any): { passed: number, failed: number }
	local list, earned = deps.Badges.List, deps.BadgeMath.earned
	local passed, failed = 0, 0
	local function check(ok: boolean, label: string)
		if ok then
			passed += 1
		else
			failed += 1
			deps.log(`  ÉCHEC BadgeTest : {label}`)
		end
	end

	local ids, assets = {}, {}
	for _, badge in list do
		check(ids[badge.Id] == nil, `{badge.Id} : unique`)
		ids[badge.Id] = true
		check(badge.Asset == 0 or assets[badge.Asset] == nil, `{badge.Id} : numéro à lui`)
		assets[badge.Asset] = true
		local conditions = 0
		for key in badge do
			conditions += if key == "Id" or key == "Asset" then 0 else 1
		end
		check(conditions > 0, `{badge.Id} : au moins une condition, sinon tout le monde l'a`)
		check(badge.Size == nil or deps.Rolls.SizeById[badge.Size] ~= nil, `{badge.Id} : taille connue`)
		check(badge.Mutation == nil or deps.Rolls.MutationById[badge.Mutation] ~= nil, `{badge.Id} : mutation connue`)
	end

	local function names(now: number, caught: number, mutation: string?, gift: string?, size: string?): string
		local got = {}
		for _, badge in earned(list, { Now = now, Caught = caught, Mutation = mutation, Size = size, Gift = gift }) do
			table.insert(got, badge.Id)
		end
		return table.concat(got, ",")
	end
	local limit = 0
	for _, badge in list do
		limit = if badge.Id == "OG" then badge.Before else limit
	end
	check(os.date("!%Y-%m-%d", limit) == "2027-02-01", "OG : jusqu'au 31 janvier 2027 compris")
	check(names(limit - 1, 0) == "OG", "nouveau joueur avant la date : OG seul")
	check(names(limit, 0) == "", "après la date : rien à l'arrivée")
	check(names(limit, 1) == "FirstSlash", "première prise")
	check(names(limit, 5, "Rainbow") == "FirstSlash,LivingRainbow", "prise Arc-en-ciel")
	check(names(limit, 5, "Diamond") == "FirstSlash,PureDiamond", "prise Diamant")
	check(names(limit, 0, nil, "Christmas") == "OGChristmas", "cadeau de Noël ouvert")

	-- Badges lus dans la sauvegarde
	local Animals, Rolls, Plot, Zones = deps.Animals, deps.Rolls, deps.Plot, deps.Zones
	local top = Zones.List[#Zones.List]
	local function fresh(): any
		return { Range = 0, PlotSlots = Plot.StartSlots, Index = {}, BladeOwned = { deps.Blades.StartBlade } }
	end
	local function has(id: string, save: any, caught: number?): boolean
		for _, badge in earned(list, { Now = limit, Caught = caught or 0, Save = save }) do
			if badge.Id == id then
				return true
			end
		end
		return false
	end
	for _, id in
		{
			"Colossal",
			"LivingRainbow",
			"DreamBase",
			"FullIndex",
			"Hunter100",
			"Paradise",
			"Supreme",
			"Supporter",
			"Hunter1000",
			"LastBlade",
			"Top10",
			"ColossalDiamond",
		}
	do
		check(ids[id] == true, `{id} : dans la liste`)
		check(not has(id, fresh()), `{id} : pas pour un nouveau joueur`)
		check(not has(id, nil), `{id} : rien pendant le spectacle`)
	end

	-- Colossal : une vraie prise, et la plus grande taille des tirages
	local sizes = Rolls.Sizes
	check(names(limit, 5, "None", nil, sizes[#sizes - 1].Id) == "FirstSlash", "avant-dernière taille : non")
	check(names(limit, 5, "None", nil, sizes[#sizes].Id) == "FirstSlash,Colossal", "la plus grande taille")
	check(names(limit, 5, "Rainbow", nil, sizes[#sizes].Id) == "FirstSlash,Colossal,LivingRainbow", "les deux")

	check(
		names(limit, 5, "Diamond", nil, sizes[#sizes].Id) == "FirstSlash,PureDiamond,Colossal,ColossalDiamond",
		"Colossal et Diamant sur la même prise"
	)

	local save = fresh()
	save.PlotSlots = Plot.Levels[#Plot.Levels - 1].Slots
	check(not has("DreamBase", save), "avant-dernière base : non")
	save.PlotSlots = Plot.Levels[#Plot.Levels].Slots
	check(has("DreamBase", save), "dernière base")

	check(top.Id == "Paradise", "le Paradis est le dernier biome")
	save.Range = top.RangeRequired - 1
	check(not has("Paradise", save), "juste avant le Paradis : non")
	save.Range = top.RangeRequired
	check(has("Paradise", save), "Paradis débloqué")

	check(not has("Hunter100", save, 99) and has("Hunter100", save, 100), "centième prise")

	check(not has("Hunter1000", save, 999) and has("Hunter1000", save, 1000), "millième prise")

	-- La dernière lame est la plus chère, et l'avant-dernière ne suffit pas
	local blades = deps.Blades.List
	local last = blades[#blades]
	for _, blade in blades do
		check(blade.Order <= last.Order and blade.Price <= last.Price, `{blade.Id} : pas après la dernière lame`)
	end
	save.BladeOwned = { blades[1].Id, blades[#blades - 1].Id }
	check(not has("LastBlade", save), "avant-dernière lame : non")
	table.insert(save.BladeOwned, last.Id)
	check(has("LastBlade", save), "dernière lame")

	-- Achats et classements
	local function given(id: string, facts: any): boolean
		facts.Now, facts.Caught = limit, 0
		for _, badge in earned(list, facts) do
			if badge.Id == id then
				return true
			end
		end
		return false
	end
	check(given("Supporter", { Supporter = true }) and not given("Supporter", { Supporter = false }), "un achat")
	check(given("Top10", { Rank = 1 }) and given("Top10", { Rank = 10 }), "dans les dix premiers")
	check(not given("Top10", { Rank = 11 }) and not given("Top10", {}), "onzième, ou place inconnue : non")

	-- Index : tous les animaux des biomes, sans ceux de passage ni ceux de la boutique
	save = fresh()
	for _, animal in Animals.Event do
		save.Index[animal.Id] = true
	end
	check(not has("FullIndex", save) and not has("Supreme", save), "les animaux d'événement ne donnent rien")
	save = fresh()
	local total = 0
	for _, zone in Zones.List do
		for _, animal in Animals.ByZone[zone.Id] do
			save.Index[animal.Id] = true
			total += 1
		end
	end
	check(total == #Animals.List, "Index : exactement les animaux des biomes")
	check(has("FullIndex", save), "Index complet sans aucun animal d'événement")
	save.Index[Animals.List[1].Id] = nil
	check(not has("FullIndex", save), "Index : il en manque un")

	-- La dernière rareté est celle de l'animal le plus rentable du dernier biome
	local best = Animals.ByZone[top.Id][#Animals.ByZone[top.Id]]
	check(best.Rarity == "Supreme", "Suprême : la dernière rareté")
	for _, animal in Animals.List do
		save = fresh()
		save.Index[animal.Id] = true
		check(has("Supreme", save) == (animal.Rarity == best.Rarity), `{animal.Id} : Suprême ou pas`)
	end

	deps.log(`BadgeTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return BadgeTest
