--!strict
-- Quêtes du jour et coffre gratuit (doc 02 §12, §14) : tirages, objectifs de plus en plus durs, avancement,
-- récompenses, textes. Lancé hors de Studio : lune run tests/run-tests

local QuestTest = {}

local DRAWS = 400

function QuestTest.run(deps: any): { passed: number, failed: number }
	local cfg, Math = deps.Quests, deps.QuestMath
	local Rolls, Zones, Animals, Dummies = deps.Rolls, deps.Zones, deps.Animals, deps.Dummies
	local rng: () -> number = deps.rng
	local passed, failed = 0, 0
	local function check(ok: boolean, label: string)
		if ok then
			passed += 1
		else
			failed += 1
			deps.log(`  ÉCHEC QuestTest : {label}`)
		end
	end

	check(#cfg.Tiers == 4, "quatre coffres par jour")
	check(#cfg.Families == cfg.PerTier, "une quête par famille")
	local sizes = {}
	for index, size in Rolls.Sizes do
		sizes[index] = size.Id
	end

	-- Chaque sorte a un objectif à chaque coffre, et il ne baisse jamais
	local function weight(kind: string, goal: any): number
		if type(goal) == "number" then
			return goal
		elseif kind == "Size" then
			return (table.find(sizes, goal.Size) or 0) * 100 + goal.Amount
		end
		return goal.Rank * 100 + goal.Amount
	end
	for _, family in cfg.Families do
		check(#family >= 3, "au moins trois sortes : deux coffres de suite ne se ressemblent pas")
		for _, kind in family do
			local before = 0
			for index, tier in cfg.Tiers do
				local goal = tier.Goals[kind]
				check(goal ~= nil, `{tier.Id} : pas d'objectif {kind}`)
				local value = weight(kind, goal)
				check(
					if kind == "CatchZone" or kind == "Catch" then value > before else value >= before,
					`{kind} baisse au coffre {index}`
				)
				before = value
			end
			for _, lang in { "En", "Fr" } do
				check(deps[lang][`Quest.{kind}`] ~= nil, `{lang} : texte de {kind}`)
			end
		end
	end

	-- Tirages, pour un joueur de chaque biome
	for index, zone in Zones.List do
		local rarities = {}
		for rank, animal in Animals.forZone(zone.Id) do
			rarities[rank] = animal.Rarity
		end
		local player = {
			Zone = zone,
			Rarities = rarities,
			StrikeGain = Dummies.List[math.min(index * 2, #Dummies.List)].Gain,
			StrikeSeconds = Dummies.StrikeInterval,
			Income = 0,
		}
		for _ = 1, DRAWS / 20 do
			local last: { string } = {}
			for tier = 1, #cfg.Tiers do
				local list = Math.draw(tier, last, player, cfg, rng)
				check(#list == cfg.PerTier, "trois quêtes")
				local kinds = {}
				for spot, quest in list do
					check(table.find(cfg.Families[spot], quest.Kind) ~= nil, "une quête de chaque famille")
					check(table.find(last, quest.Kind) == nil, `{quest.Kind} deux fois de suite`)
					check(quest.Goal >= 1 and quest.Goal < math.huge, `objectif de {quest.Kind}`)
					check(not Math.isDone(quest), "déjà finie en arrivant")
					if quest.Kind == "CatchRarity" then
						check(table.find(cfg.Rarities, quest.Param) ~= nil, `rareté {quest.Param}`)
					end
					table.insert(kinds, quest.Kind)
				end
				last = kinds
			end
		end
	end

	-- Avancement
	local function step(kind: string, goal: number, param: string, event: any): number
		return Math.step({ Kind = kind, Goal = goal, Progress = 0, Param = param }, event, cfg.Rarities, sizes)
	end
	local catch = {
		Kind = "Catch",
		Zone = "Savanna",
		Rarity = "Epic",
		Mutation = "Gold",
		Size = "Large",
		Mode = "Sniper",
		Exceptional = true,
	}
	local plain =
		{ Kind = "Catch", Zone = "Meadow", Rarity = "Common", Mutation = "None", Size = "Normal", Mode = "Throw" }
	for _, case in
		{
			{ "Catch", "", 1, 1 },
			{ "CatchZone", "Savanna", 1, 0 },
			{ "CatchRarity", "Rare", 1, 0 },
			{ "CatchRarity", "Legendary", 0, 0 },
			{ "Exceptional", "", 1, 0 },
			{ "Sniper", "", 1, 0 },
			{ "Mutation", "", 1, 0 },
			{ "Size", "Big", 1, 0 },
			{ "Size", "Huge", 0, 0 },
			{ "Range", "", 0, 0 },
		}
	do
		check(step(case[1], 5, case[2], catch) == case[3], `{case[1]} {case[2]} : belle prise`)
		check(step(case[1], 5, case[2], plain) == case[4], `{case[1]} {case[2]} : petite prise`)
	end
	check(step("CatchRarity", 1, "Cosmic", { Kind = "Catch", Rarity = "Weather" }) == 1, "Météo hors échelle")
	check(step("Range", 100, "", { Kind = "Range", Amount = 12.5 }) == 12.5, "Range gagnée")
	check(step("Earn", 100, "", { Kind = "Sell", Amount = 3 }) == 0, "vendre n'est pas gagner")

	-- Jours
	check(Math.day(86_399, 86_400) == 0 and Math.day(86_400, 86_400) == 1, "changement de jour")
	check(Math.timeLeft(86_400 * 5 + 100, 86_400) == 86_300, "temps restant")
	check(Math.nice(1_234) == 1_300 and Math.nice(7) == 7 and Math.nice(100) == 100, "nombres ronds")
	check(Math.ready({ Finished = 2, Claimed = { true, false } }) == 2, "coffre prêt")
	check(Math.ready({ Finished = 1, Claimed = { true, false } }) == nil, "aucun coffre prêt")

	-- Récompenses : elles montent, et ne donnent jamais rien de vide
	local before = 0
	for _, tier in cfg.Tiers do
		local cash = Math.cash(tier.Reward, 0, 0)
		check(cash >= before, `argent du coffre {tier.Id}`)
		check(Math.cash(tier.Reward, 1e6, 0) == 1e6 * 60 * tier.Reward.Minutes, "minutes de revenu")
		before = cash
		check(tier.Reward.Egg == nil or cfg.Eggs[tier.Reward.Egg] ~= nil, "œuf connu")
	end
	check(cfg.Eggs[deps.FreeChest.Reward.Egg] ~= nil, "œuf du coffre gratuit")
	for name, egg in cfg.Eggs do
		for _, zone in Zones.List do
			local animals = Animals.forZone(zone.Id)
			for _ = 1, DRAWS / 20 do
				local id, mutation, size = Math.egg(egg, animals, rng)
				check(Animals.ById[id] ~= nil, `{name} : espèce`)
				check(
					Rolls.MutationById[mutation] ~= nil and Rolls.SizeById[size] ~= nil,
					`{name} : mutation et taille`
				)
			end
		end
		for _, key in { "Ranks", "Mutations", "Sizes" } do
			local sum = 0
			for _, outcome in egg[key] do
				sum += outcome.P
			end
			check(math.abs(sum - 1) < 1e-6, `{name}.{key} : somme {sum}`)
		end
	end

	-- Textes du coffre gratuit
	for _, entry in deps.FreeChest.Steps do
		for _, lang in { "En", "Fr" } do
			for _, key in { "Title", "Text", "Button" } do
				check(deps[lang][`FreeChest.{entry.Id}.{key}`] ~= nil, `{lang} : FreeChest.{entry.Id}.{key}`)
			end
		end
	end

	-- Ouverture : les moments se suivent, qu'il tombe ou non
	for _, falls in { true, false } do
		for cards = 0, 3 do
			local times = deps.ChestScene.times(falls, cards)
			local last = times.LandAt or 0
			local list = table.clone(times.KnockAt)
			table.insert(list, times.TrembleAt)
			table.insert(list, times.HushAt)
			table.insert(list, times.OpenAt)
			for _, at in times.CardAt do
				table.insert(list, at)
			end
			table.insert(list, times.Seconds)
			for _, at in list do
				check(at > last, `ChestScene : {at} après {last}`)
				last = at
			end
			check(#times.CardAt == cards and times.Seconds < 8, `ChestScene : {cards} lots en {times.Seconds} s`)
		end
	end

	deps.log(`[QuestTest] {passed} réussis, {failed} échecs`)
	return { passed = passed, failed = failed }
end

return QuestTest
