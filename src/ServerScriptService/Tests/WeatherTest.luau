--!strict
-- Tests des événements météo (Shared/WeatherMath, Config/Weather et WeatherDecor) : le calendrier tourne sans trou, le
-- rare vient à chaque événement, l'invité prend la part de tirages annoncée. Module pur, dépendances injectées.

local WeatherTest = {}

local DRAWS = 40_000

function WeatherTest.run(deps: any): { passed: number, failed: number }
	local passed, failed = 0, 0
	local function check(condition: boolean, label: string)
		if condition then
			passed += 1
		else
			failed += 1
			deps.log(`ÉCHEC : {label}`)
		end
	end
	local Math, cfg, Animals, rng = deps.WeatherMath, deps.Weather, deps.Animals, deps.rng

	-- Calendrier, seconde par seconde sur deux tours complets
	local from = 1_765_900_800
	local active, wait, longest = 0, 0, 0
	local seen: { [string]: number } = {}
	local before = Math.at(from - 1, cfg)
	for now = from, from + cfg.Cycle * #cfg.List * 2 - 1 do
		local moment = Math.at(now, cfg)
		if moment.Event then
			active += 1
			wait = 0
			seen[moment.Event] = (seen[moment.Event] or 0) + 1
			check(moment.EndsAt > now and moment.EndsAt - now <= cfg.Active, `{now} : fin de l'événement`)
			if not before.Event then
				check(before.Next == moment.Event, `{now} : l'événement annoncé est celui qui vient`)
			end
		else
			wait += 1
			longest = math.max(longest, wait)
		end
		check(moment.NextAt > now, `{now} : le prochain est à venir`)
		before = moment
	end
	check(active == cfg.Active * #cfg.List * 2, "durée totale des événements")
	for _, event in cfg.List do
		check(seen[event.Id] == cfg.Active * 2, `{event.Id} : revient à chaque tour`)
	end
	check(longest == cfg.Cycle - cfg.Active, "attente la plus longue")

	for _, event in cfg.List do
		check(#event.Guests == 2, `{event.Id} : deux animaux`)
		for _ = 1, 300 do
			local visits = Math.visits(event.Guests, cfg.Active, cfg, rng)
			local rare, last = false, 0
			for _, visit in visits do
				rare = rare or visit.Rare
				check(visit.At >= last, `{event.Id} : un invité à la fois`)
				check(visit.Until - visit.At >= cfg.Guests.MinStay, `{event.Id} : le temps de l'attraper`)
				check(visit.Until <= cfg.Active, `{event.Id} : parti avec l'événement`)
				last = visit.Until
			end
			check(rare, `{event.Id} : le rare vient à chaque événement`)
		end
		for _, guest in event.Guests do
			local animal = Animals.ById[guest.Id]
			check(animal ~= nil, `{guest.Id} : dans Config/Animals`)
			check(animal.Event == event.Id, `{guest.Id} : son événement`)
			check(animal.Rarity == "Weather", `{guest.Id} : rareté Météo`)
			check(deps.PlotMath.speciesIncome(guest.Id, "Jungle", Animals) > 0, `{guest.Id} : revenu en Jungle`)
			local last = 0
			for _, zone in deps.Zones.List do
				local income = deps.PlotMath.speciesIncome(guest.Id, zone.Id, Animals)
				check(income >= last, `{guest.Id} : paie au moins autant dans {zone.Id} qu'avant`)
				last = income
			end
			for _, strings in { deps.En, deps.Fr } do
				check(strings[`Animal.{guest.Id}`] ~= nil, `{guest.Id} : nom`)
				check(strings[`Animal.{guest.Id}.One`] ~= nil, `{guest.Id} : nom avec article`)
			end
		end
		for _, animal in Animals.List do
			check(
				animal.Event == nil and animal.Rarity ~= "Weather",
				`{animal.Id} : un animal de biome n'est pas d'un événement`
			)
		end
		local look = deps.WeatherDecor.ById[event.Id]
		check(look ~= nil, `{event.Id} : décor`)
		for face, id in look.Skybox do
			check(string.match(id, "^rbxassetid://%d+$") ~= nil, `{event.Id} : ciel {face}`)
		end
		for _, fall in look.Falls do
			check(string.match(fall.Texture, "^rbxassetid://%d+$") ~= nil, `{event.Id} : particules`)
		end
		for _, name in { look.Start, look.Loop, "weather_guest", "weather_guest_rare", "weather_meteor_hit" } do
			check(deps.SoundCues.List[name] ~= nil, `son {name}`)
		end
		for _, strings in { deps.En, deps.Fr } do
			check(
				strings[`Weather.{event.Id}`] ~= nil and strings[`Weather.{event.Id}.Detail`] ~= nil,
				`{event.Id} : textes`
			)
		end
	end

	-- Sniper : l'invité vient aussi souvent que prévu et ne prend jamais la place du seul animal courant
	for _, rare in { false, true } do
		local chance = Math.drawChance(rare, cfg)
		local came = 0
		local ranks = { 0, 4, 5, 6, 3, 4, 5 }
		for _ = 1, DRAWS do
			local slot = Math.preySlot(ranks, 1, chance, rng)
			if slot then
				came += 1
				check(slot ~= 1, "sniper : l'animal courant garanti reste")
			end
		end
		local expected = 1 - (1 - chance) ^ #ranks
		check(math.abs(came / DRAWS - expected) < 0.015, `sniper : {came / DRAWS} au lieu de {expected}`)
		check(math.abs(1 / Math.shared(4, chance) - (1 - chance) / 4) < 1e-9, "cote des autres animaux")
	end

	deps.log(`WeatherTest : attente la plus longue {longest / 60} min, {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return WeatherTest
