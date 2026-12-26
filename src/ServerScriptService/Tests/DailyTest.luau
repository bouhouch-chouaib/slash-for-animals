--!strict
-- Récompenses du jour (doc 02 §14, Config/Daily) : calcul des jours et de la série, jamais deux fois le même jour,
-- jours ratés, retour au jour 1 après le dernier, récompenses et textes. Lancé hors de Studio : lune run tests/run-tests

local DailyTest = {}

function DailyTest.run(deps: any): { passed: number, failed: number }
	local cfg, Math, Quests, QuestMath = deps.Daily, deps.DailyMath, deps.Quests, deps.QuestMath
	local days = #cfg.Days
	local passed, failed = 0, 0
	local function check(ok: boolean, label: string)
		if ok then
			passed += 1
		else
			failed += 1
			deps.log(`  ÉCHEC DailyTest : {label}`)
		end
	end

	-- Même geste que DailyService:Claim ; rend la case donnée, ou nil si c'est refusé
	local function claim(state: any, today: number, missed: number): number?
		local view = Math.view(state, today, days, missed)
		if not view.Ready then
			return nil
		end
		state.Day, state.Streak = today, view.Streak
		return view.Slot
	end

	-- Trois semaines d'affilée : 1 à 7, puis de nouveau 1, et la série continue
	local state = { Day = 0, Streak = 0 }
	for day = 1, days * 3 do
		local today = 20_000 + day
		check(Math.view(state, today, days, 0).Ready, `jour {day} : une récompense attend`)
		check(claim(state, today, 0) == (day - 1) % days + 1, `jour {day} : bonne case`)
		check(state.Streak == day, `jour {day} : série`)
		check(claim(state, today, 0) == nil, `jour {day} : pas deux fois`)
		check(claim(state, today - 1, 0) == nil, `jour {day} : pas en reculant l'horloge`)
		check(state.Day == today and state.Streak == day, `jour {day} : un refus ne change rien`)
	end

	-- Jour raté : retour au jour 1 ; avec un jour pardonné, la série tient un jour de plus, pas deux
	local function after(gap: number, missed: number): any
		return Math.view({ Day = 100, Streak = 4 }, 100 + gap, days, missed)
	end
	check(after(1, 0).Streak == 5 and after(1, 0).Slot == 5, "le lendemain, la série continue")
	check(after(2, 0).Streak == 1 and after(2, 0).Slot == 1, "un jour raté : jour 1")
	check(after(2, 1).Streak == 5 and after(3, 1).Streak == 1, "un jour pardonné")
	check(after(400, 0).Ready and after(400, 0).Slot == 1, "très longue absence")
	check(not after(0, 0).Ready and after(0, 0).Slot == 4, "déjà prise : la case reste la sienne")

	-- Nouveau joueur, et ancienne sauvegarde complétée par Reconcile
	local new = Math.view({ Day = 0, Streak = 0 }, 20_000, days, cfg.MissedAllowed)
	check(new.Ready and new.Slot == 1 and new.Streak == 1, "nouveau joueur : jour 1")

	-- Le jour change à minuit UTC, quelle que soit l'heure de la dernière prise
	local midnight = 20_000 * Quests.DaySeconds
	local evening = { Day = 0, Streak = 0 }
	claim(evening, QuestMath.day(midnight - 1, Quests.DaySeconds), 0)
	check(claim(evening, QuestMath.day(midnight, Quests.DaySeconds), 0) == 2, "une seconde après minuit : jour 2")
	check(claim(evening, QuestMath.day(midnight + Quests.DaySeconds - 1, Quests.DaySeconds), 0) == nil, "même jour")

	-- L'œuf du lendemain : au changement de jour, et jamais avant quelques heures
	local least = deps.BaseEgg.LeastSeconds
	local function eggAt(now: number): number
		return Math.eggReadyAt(now, Quests.DaySeconds, least)
	end
	check(eggAt(midnight) == midnight + Quests.DaySeconds, "œuf posé à minuit pile : le jour suivant")
	check(eggAt(midnight + 10 * 3600) == midnight + Quests.DaySeconds, "œuf posé dans la journée : minuit")
	check(eggAt(midnight - 60) == midnight - 60 + least, "œuf posé juste avant minuit : pas tout de suite")
	check(least < Quests.DaySeconds / 2, "œuf : toujours prêt le lendemain")
	local tomorrow = Quests.Eggs[deps.BaseEgg.Reward.Egg]
	check(tomorrow ~= nil, "œuf du lendemain : connu")
	for _, outcome in tomorrow.Mutations do
		check(
			deps.Rolls.MutationById[outcome.Id].Mult >= deps.Rolls.MutationById.Gold.Mult,
			"œuf : Or ou mieux, promis"
		)
	end
	for _, name in { "Ranks", "Mutations", "Sizes" } do
		local sum = 0
		for _, outcome in tomorrow[name] do
			sum += outcome.P
		end
		check(math.abs(sum - 1) < 1e-9, `œuf du lendemain : {name} fait 1`)
	end
	for _, key in
		{
			"HatchesIn",
			"Your",
			"Ready",
			"NewTitle",
			"NewText",
			"ReadyTitle",
			"ReadyText",
			"Hatched",
			"Refuse",
			"Leave",
			"LeaveReady",
		}
	do
		check(deps.En[`BaseEgg.{key}`] ~= nil and deps.Fr[`BaseEgg.{key}`] ~= nil, `texte BaseEgg.{key}`)
	end

	-- Cases du calendrier
	local function row(view: any): string
		local states = {}
		for index = 1, days do
			states[index] = string.sub(Math.card(view, index), 1, 3)
		end
		return table.concat(states, " ")
	end
	check(row({ Ready = true, Streak = 3, Slot = 3 }) == "don don tod lat lat lat lat", "cases : à prendre")
	check(row({ Ready = false, Streak = 3, Slot = 3 }) == "don don don tom lat lat lat", "cases : prise")
	check(row({ Ready = false, Streak = 7, Slot = 7 }) == "don don don don don don don", "cases : semaine finie")

	-- Chaque case donne une chose, jamais rien ; la dernière est un œuf connu
	check(days == 7, "sept jours")
	for index, reward in cfg.Days do
		local given = 0
		for _, value in
			{
				QuestMath.cash(reward, 0, 0),
				QuestMath.range(reward, 100),
				reward.LuckySlash or 0,
				reward.Boost or 0,
				if reward.Egg then 1 else 0,
			}
		do
			given += if value > 0 then 1 else 0
		end
		check(given == 1, `jour {index} : une seule récompense ({given})`)
	end
	check(cfg.Days[days].Egg == "Daily", "l'œuf géant au dernier jour")
	for index, reward in cfg.Days do
		local egg = reward.Egg
		if egg then
			check(Quests.Eggs[egg] ~= nil, `jour {index} : œuf connu`)
			local key = `Daily.Egg.{egg}`
			check(deps.En[key] ~= nil and deps.Fr[key] ~= nil, `jour {index} : nom de l'œuf`)
		end
	end
	-- Œufs à la mesure du joueur : ils rapportent leur part de sa base, sans dépasser leurs plafonds
	local Rolls = deps.Rolls
	for name, egg in Quests.Eggs do
		local worth = egg.Worth
		if not worth then
			continue
		end
		check(
			Rolls.SizeById[worth.Size] ~= nil and Rolls.MutationById[worth.Mutation] ~= nil,
			`{name} : plafonds connus`
		)
		local function value(mutation: string, size: string): number
			return Rolls.MutationById[mutation].Mult * Rolls.SizeById[size].Mult
		end
		local m, s = QuestMath.lift(worth, "Gold", "Large", 0, value, Rolls)
		check(m == "Gold" and s == "Large", `{name} : une petite base ne change pas l'œuf`)
		m, s = QuestMath.lift(worth, "Gold", "Large", 12, value, Rolls)
		check(value(m, s) >= 12, `{name} : l'œuf suit le revenu`)
		m, s = QuestMath.lift(worth, "None", "Normal", math.huge, value, Rolls)
		check(m == worth.Mutation and s == worth.Size, `{name} : jamais plus que ses plafonds`)
		m, s = QuestMath.lift(worth, "Diamond", "Colossal", math.huge, value, Rolls)
		check(m == "Diamond" and s == "Colossal", `{name} : un beau tirage n'est jamais baissé`)
	end
	for _, outcome in Quests.Eggs.Daily.Mutations do
		check(outcome.Id ~= "None", "œuf du jour : toujours muté, comme promis à l'écran")
	end

	for _, key in
		{
			"Title",
			"Day",
			"Today",
			"Tomorrow",
			"Streak",
			"Rule",
			"WeekDone",
			"Claim",
			"Wait",
			"Boost",
			"EggText",
		}
	do
		check(deps.En[`Daily.{key}`] ~= nil and deps.Fr[`Daily.{key}`] ~= nil, `texte Daily.{key}`)
	end

	deps.log(`[DailyTest] {passed} réussis, {failed} échecs`)
	return { passed = passed, failed = failed }
end

return DailyTest
