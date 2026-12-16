--!strict
-- Animaux mystère (doc 02 §14) : attente au hasard, parts des tirages, textes, sons et œuf partagé.
-- Lancé hors de Studio : lune run tests/run-tests

local MysteryTest = {}

local DRAWS = 40000
local LANGS = { "En", "Fr" }

function MysteryTest.run(deps: any): { passed: number, failed: number }
	local cfg, Math = deps.Mystery, deps.MysteryMath
	local rng: () -> number = deps.rng
	local passed, failed = 0, 0
	local function check(ok: boolean, label: string)
		if ok then
			passed += 1
		else
			failed += 1
			deps.log(`  ÉCHEC MysteryTest : {label}`)
		end
	end

	-- L'attente reste dans ses bornes, 10 minutes en moyenne, et change vraiment d'une fois à l'autre
	local sum, shortest, longest = 0, math.huge, 0
	for _ = 1, DRAWS do
		local wait = Math.between(cfg.Wait, rng)
		sum += wait
		shortest, longest = math.min(shortest, wait), math.max(longest, wait)
	end
	check(shortest >= cfg.Wait[1] and longest <= cfg.Wait[2], "attente hors des bornes")
	check(math.abs(sum / DRAWS - 600) < 10, `attente moyenne {sum / DRAWS} s`)
	check(longest - shortest > 600, "attente trop régulière")

	-- Chacun vient selon son poids
	check(#cfg.List == 4, "quatre animaux mystère")
	local came: { [string]: number } = {}
	local total = 0
	for _, guest in cfg.List do
		total += guest.Weight
	end
	for _ = 1, DRAWS do
		local id = Math.pick(cfg.List, rng).Id
		came[id] = (came[id] or 0) + 1
	end
	for _, guest in cfg.List do
		local share = (came[guest.Id] or 0) / DRAWS
		check(math.abs(share - guest.Weight / total) < 0.02, `{guest.Id} : {share} des apparitions`)
		check(guest.Draw > 0 and guest.Draw < 0.5, `{guest.Id} : part des tirages`)
	end

	-- Biome : l'un des derniers débloqués d'un joueur présent, tous possibles, jamais un biome fermé à tous
	check(Math.biome({}, cfg.Biomes, rng) == 1, "serveur vide : premier biome")
	for _, unlocked in { { 1 }, { 2 }, { 9 }, { 3, 20 } } do
		local allowed: { [number]: boolean } = {}
		local left = 0
		for _, top in unlocked do
			for index = math.max(top - cfg.Biomes + 1, 1), top do
				if not allowed[index] then
					allowed[index] = true
					left += 1
				end
			end
		end
		local seen: { [number]: boolean } = {}
		for _ = 1, 500 do
			local index = Math.biome(unlocked, cfg.Biomes, rng)
			if allowed[index] and not seen[index] then
				seen[index] = true
				left -= 1
			end
			check(allowed[index] == true, `biome {index} hors de portée`)
		end
		check(left == 0, "un biome possible ne sort jamais")
	end
	for _, lang in LANGS do
		check(string.find(deps[lang]["Mystery.Guest"], "{zone}", 1, true) ~= nil, `l'annonce dit le biome {lang}`)
	end

	-- Fiches : même catégorie, même œuf, revenu multiplié par celui du biome de capture, textes
	for _, guest in cfg.List do
		local animal = deps.Animals.ById[guest.Id]
		check(animal ~= nil, `{guest.Id} : fiche`)
		if animal then
			check(
				animal.Event == cfg.Id and animal.Rarity == cfg.Id and animal.Egg == cfg.Id,
				`{guest.Id} : catégorie`
			)
			local near = deps.PlotMath.speciesIncome(guest.Id, "Meadow", deps.Animals)
			local far = deps.PlotMath.speciesIncome(guest.Id, "Desert", deps.Animals)
			check(far > near, `{guest.Id} : revenu selon le biome`)
			for _, lang in LANGS do
				local strings = deps[lang]
				check(strings[`Animal.{guest.Id}`] ~= nil, `{guest.Id} : nom {lang}`)
				check(strings[`Animal.{guest.Id}.One`] ~= nil, `{guest.Id} : nom avec article {lang}`)
			end
		end
	end
	for _, lang in LANGS do
		for _, key in { "Guest", "GuestLeft", "Unknown", "IndexTitle", "IndexHint" } do
			check(deps[lang][`Mystery.{key}`] ~= nil, `texte Mystery.{key} {lang}`)
		end
	end

	-- Météo et mystère ensemble : il reste toujours une bonne part aux animaux du biome
	local weather, mystery = 0, 0
	for _, rare in { false, true } do
		weather = math.max(weather, deps.WeatherMath.drawChance(rare, deps.Weather))
	end
	for _, guest in cfg.List do
		mystery = math.max(mystery, guest.Draw)
	end
	check(weather + mystery < 0.5, `parts des invités : {weather + mystery}`)

	for _, nature in cfg.Natures do
		check(deps.Nature.ById[nature] ~= nil, `décor de révélation {nature}`)
	end
	for _, name in { "mystery_guest", "mystery_glitch", "reveal_Mystery" } do
		check(deps.SoundCues.List[name] ~= nil, `son {name}`)
	end
	local glitch = cfg.Glitch
	check(glitch.Enter[2] < glitch.Leave, "il surgit avant de se dissoudre")
	check(glitch.Appear + glitch.Vanish < cfg.Stay, "durée du passage")

	deps.log(`MysteryTest : attente de {shortest // 1} à {longest // 1} s, {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return MysteryTest
