--!strict
-- Flamme du jour (doc 02 §14, Config/Daily) : calcul des jours, jamais deux œufs le même jour, jours ratés, choix de
-- l'œuf, grands œufs donnés une seule fois, bonus, promesses tenues et textes. Lancé hors de Studio : lune run
-- tests/run-tests

local DailyTest = {}

function DailyTest.run(deps: any): { passed: number, failed: number }
	local cfg, Math, Quests = deps.Daily, deps.DailyMath, deps.Quests
	local DAY, Rolls = Quests.DaySeconds, deps.Rolls
	local FREEZE = cfg.FreezeDays
	local passed, failed = 0, 0
	local function check(ok: boolean, label: string)
		if ok then
			passed += 1
		else
			failed += 1
			deps.log(`  ÉCHEC DailyTest : {label}`)
		end
	end

	-- Même geste que DailyService:Claim ; rend l'œuf donné, ou nil si c'est refusé
	local function claim(state: any, now: number, notBefore: number?): string?
		local view = Math.view(state, notBefore or 0, now, DAY, cfg.Weaken, FREEZE)
		if not view.Ready then
			return nil
		end
		local egg = Math.egg(view.Streak, state.Best, cfg.Eggs)
		for key, value in Math.revive(state, view, now, DAY, FREEZE) do
			state[key] = value
		end
		return egg.Id
	end

	-- Fin du tutoriel : allumée, œuf prêt le lendemain et jamais avant quelques heures
	local midnight, least = 20_000 * DAY, deps.BaseEgg.LeastSeconds
	local function firstEgg(now: number): number
		local state, notBefore = Math.light(now, DAY, least, FREEZE)
		check(state.Streak == 1 and state.Best == 1, "allumée : jour 1")
		return Math.view(state, notBefore, now, DAY, cfg.Weaken, FREEZE).At
	end
	check(firstEgg(midnight) == midnight + DAY, "allumée à minuit pile : œuf prêt le jour suivant")
	check(firstEgg(midnight + 10 * 3600) == midnight + DAY, "allumée dans la journée : minuit")
	check(firstEgg(midnight - 60) == midnight - 60 + least, "allumée juste avant minuit : pas tout de suite")
	check(least < DAY / 2, "œuf : toujours prêt le lendemain")

	-- Deux mois d'affilée : un œuf par jour, les grands à leur place
	local state, notBefore = Math.light(midnight + 3600, DAY, least, FREEZE)
	check(claim(state, midnight + 7200, notBefore) == nil, "pas d'œuf le premier jour")
	for day = 2, 60 do
		local now = midnight + (day - 1) * DAY + 12 * 3600
		local egg = claim(state, now, notBefore)
		local wanted = if day % 30 == 0
			then "FlameDiamond"
			elseif day % 14 == 0 then "FlameRainbow"
			elseif day % 7 == 0 then "FlameGiant"
			elseif day >= 15 then "FlameWild"
			elseif day >= 5 then "FlameHot"
			elseif day >= 3 then "FlameWarm"
			else "FlameSpark"
		check(egg == wanted, `jour {day} : {wanted} (trouvé {egg})`)
		check(state.Streak == day, `jour {day} : flamme`)
		check(claim(state, now + 60) == nil, `jour {day} : pas deux fois`)
		check(claim(state, now - DAY) == nil, `jour {day} : pas en reculant l'horloge`)
	end

	-- Le jour change à minuit UTC, quelle que soit l'heure de la dernière éclosion
	local evening = { Day = midnight // DAY - 1, Streak = 3, Best = 3, Freeze = FREEZE }
	check(claim(evening, midnight - 1) == nil, "une seconde avant minuit : pas encore")
	check(claim(evening, midnight) ~= nil and evening.Streak == 4, "minuit : un jour de plus")

	-- Jours ratés sans gel : elle faiblit sans jamais s'éteindre
	local function after(streak: number, gap: number, freeze: number?): any
		return Math.view(
			{ Day = 100, Streak = streak, Best = streak, Freeze = freeze or 0 },
			0,
			(100 + gap) * DAY,
			DAY,
			cfg.Weaken,
			FREEZE
		)
	end
	check(after(10, 1).Streak == 11 and after(10, 1).Lost == 0, "le lendemain : rien de perdu")
	check(after(10, 2).Lit == 10 - cfg.Weaken, "un jour raté : elle faiblit")
	check(after(10, 2).Streak < 10, "jouer un jour sur deux ne la fait pas monter")
	check(after(10, 400).Lit == 1 and after(10, 400).Streak == 2, "très longue absence : jamais éteinte")
	check(after(1, 5).Lost == 0 and after(1, 5).Lit == 1, "au premier jour, rien à perdre")

	-- Le gel : il couvre un jour raté, un seul, et ne part que s'il sert
	local one = after(10, 2, FREEZE)
	check(one.Frozen and one.Lit == 10 and one.Lost == 0 and one.Freeze == 0, "gel : un jour raté, rien de perdu")
	check(one.Streak == 11, "gel : l'œuf du retour fait avancer d'un jour")
	local two = after(10, 3, FREEZE)
	check(two.Frozen and two.Lit == 10 - cfg.Weaken, "gel : le deuxième jour raté compte")
	check(not after(10, 1, FREEZE).Frozen and after(10, 1, FREEZE).Freeze == FREEZE, "gel : gardé s'il ne rate rien")
	check(not after(1, 2, FREEZE).Frozen and after(1, 2, FREEZE).Freeze == FREEZE, "gel : gardé au premier jour")
	check(not after(10, 400, FREEZE).Frozen, "gel : pas gâché dans une très longue absence")
	check(
		after(10, 2, FREEZE - 1).Freeze == 0 and after(10, 2, FREEZE - 1).Lost == cfg.Weaken,
		"gel pas prêt : tout repart"
	)

	-- Il revient après FreezeDays œufs d'affilée, celui du retour compris
	local cold = { Day = 100, Streak = 10, Best = 10, Freeze = FREEZE }
	for egg = 1, FREEZE do
		claim(cold, (101 + egg) * DAY)
		check(cold.Freeze == egg and cold.Streak == 10 + egg, `gel servi : {egg} sur {FREEZE}`)
	end
	claim(cold, (102 + FREEZE) * DAY)
	check(cold.Freeze == FREEZE, "gel : jamais plus d'un en réserve")
	local broken = { Day = 100, Streak = 10, Best = 10, Freeze = 1 }
	claim(broken, 102 * DAY)
	check(broken.Freeze == 1, "raté pendant la recharge : elle repart de l'œuf du retour")
	-- Un jour raté sur quatre : la flamme monte, sans jamais reculer
	local steady = { Day = 100, Streak = 5, Best = 5, Freeze = FREEZE }
	for day = 1, 40 do
		if day % 4 ~= 0 then
			claim(steady, (100 + day) * DAY)
		end
	end
	check(steady.Streak == 5 + 30, `un jour raté sur quatre : {steady.Streak} jours`)

	-- La laisser faiblir puis la remonter ne redonne pas un grand œuf
	local trick = { Day = 100, Streak = 30, Best = 30, Freeze = 0 }
	local bigs, best = 0, 30
	local isBig: { [string]: boolean } = {}
	for _, egg in cfg.Eggs do
		isBig[egg.Id] = egg.Every ~= nil
	end
	for day = 1, 90 do
		if day % 3 ~= 1 then -- un jour raté sur trois : elle tourne autour de 30
			local egg = claim(trick, (100 + day) * DAY)
			if trick.Best == best and isBig[egg] then
				bigs += 1
			end
			best = trick.Best
		end
	end
	check(bigs == 0, `grands œufs donnés une seule fois ({bigs} en trop)`)
	check(Math.untilBig(7, 6, cfg.Eggs) == 0 and Math.untilBig(8, 7, cfg.Eggs) == 6, "attente du grand œuf")
	check(Math.untilBig(13, 40, cfg.Eggs) == 29, "déjà eus : le grand œuf d'après")
	check(Math.page(0, 30) == 1 and Math.page(30, 30) == 1 and Math.page(31, 30) == 31, "frise : une page par mois")

	-- Anciennes sauvegardes, complétées par Reconcile (Best = 0)
	local old = { Day = 100, Streak = 9, Best = 0, Freeze = FREEZE }
	Math.migrate(old, 0, DAY)
	check(old.Streak == 9 and old.Best == 9 and old.Day == 100, "ancienne série gardée")
	local waiting = { Day = 0, Streak = 0, Best = 0, Freeze = FREEZE }
	Math.migrate(waiting, midnight, DAY)
	check(claim(waiting, midnight + 60, midnight) ~= nil and waiting.Streak == 2, "œuf du lendemain promis : tenu")
	local veteran = { Day = 0, Streak = 0, Best = 0, Freeze = FREEZE }
	Math.migrate(veteran, 0, DAY)
	check(claim(veteran, midnight) == "FlameSpark" and veteran.Streak == 1, "jamais allumée : un œuf tout de suite")

	-- Bonus : jamais de baisse quand la flamme monte
	local share = 0
	for day = 1, 40 do
		local now = Math.bonus(day, cfg.Bonus)
		check(now >= share, `bonus du jour {day}`)
		share = now
	end
	check(Math.bonus(0, cfg.Bonus) == 0 and Math.bonus(1, cfg.Bonus) == 0, "pas de bonus le premier jour")
	check(Math.bonus(2, cfg.Bonus) > 0, "un bonus dès le deuxième jour")
	check(Math.nextBonus(0, cfg.Bonus) == 2 and Math.nextBonus(5, cfg.Bonus) == 7, "prochain bonus annoncé")
	check(Math.nextBonus(400, cfg.Bonus) == nil, "bonus au plus haut")

	-- Chaque œuf est connu, tient sa promesse, et n'est jamais moins bon que celui d'avant
	local function mult(id: string): number
		return Rolls.MutationById[id].Mult
	end
	local promised = { FlameGiant = "Ruby", FlameRainbow = "Rainbow", FlameDiamond = "Diamond" }
	local average = 0
	for index = #cfg.Eggs, 1, -1 do
		local id = cfg.Eggs[index].Id
		local egg = Quests.Eggs[id]
		check(egg ~= nil and deps.BaseEgg.Tiers[id] ~= nil, `{id} : connu`)
		check(deps.En[`Daily.Egg.{id}`] ~= nil and deps.Fr[`Daily.Egg.{id}`] ~= nil, `{id} : texte`)
		for _, name in { "Ranks", "Mutations", "Sizes" } do
			local sum = 0
			for _, outcome in egg[name] do
				sum += outcome.P
			end
			check(math.abs(sum - 1) < 1e-9, `{id} : {name} fait 1`)
		end
		local mean = 0
		for _, outcome in egg.Mutations do
			check(mult(outcome.Id) >= mult(promised[id] or "Gold"), `{id} : la promesse de l'écran`)
			mean += outcome.P * mult(outcome.Id)
		end
		check(mean > average, `{id} : plus rare que le précédent`)
		average = mean
	end

	-- Œufs à la mesure du joueur : ils rapportent leur part de sa base, sans dépasser leurs plafonds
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
		local m, s = deps.QuestMath.lift(worth, "Gold", "Large", 0, value, Rolls)
		check(m == "Gold" and s == "Large", `{name} : une petite base ne change pas l'œuf`)
		local goal = math.min(12, value(worth.Mutation, worth.Size)) -- un petit œuf plafonne avant
		m, s = deps.QuestMath.lift(worth, "Gold", "Large", goal, value, Rolls)
		check(value(m, s) >= goal, `{name} : l'œuf suit le revenu`)
		m, s = deps.QuestMath.lift(worth, "None", "Normal", math.huge, value, Rolls)
		check(m == worth.Mutation and s == worth.Size, `{name} : jamais plus que ses plafonds`)
		m, s = deps.QuestMath.lift(worth, "Diamond", "Colossal", math.huge, value, Rolls)
		check(m == "Diamond" and s == "Colossal", `{name} : un beau tirage n'est jamais baissé`)
	end

	for _, key in
		{
			"Daily.Title",
			"Daily.Day",
			"Daily.Today",
			"Daily.Tomorrow",
			"Daily.OneDay",
			"Daily.Days",
			"Daily.Percent",
			"Daily.BonusText",
			"Daily.NextBonus",
			"Daily.YourBonus",
			"Daily.DoOpen",
			"Daily.DoLight",
			"Daily.DoWaitFirst",
			"Daily.GotIt",
			"Daily.DoWait",
			"Daily.DoWaitBig",
			"Daily.DoLost",
			"Daily.DoMissed",
			"Daily.DoFrozen",
			"Daily.FreezeReady",
			"Daily.FreezeCount",
			"Daily.Rule",
			"Daily.Open",
			"Daily.Claim",
			"Daily.Wait",
			"Daily.Revived",
			"Daily.RevivedText",
			"BaseEgg.HatchesIn",
			"BaseEgg.Your",
			"BaseEgg.Ready",
			"BaseEgg.NewTitle",
			"BaseEgg.NewText",
			"BaseEgg.ReadyTitle",
			"BaseEgg.ReadyText",
			"BaseEgg.Hatched",
			"BaseEgg.Refuse",
			"BaseEgg.Leave",
			"BaseEgg.LeaveReady",
			"Hud.Flame",
		}
	do
		check(deps.En[key] ~= nil and deps.Fr[key] ~= nil, `texte {key}`)
	end

	deps.log(`[DailyTest] {passed} réussis, {failed} échecs`)
	return { passed = passed, failed = failed }
end

return DailyTest
