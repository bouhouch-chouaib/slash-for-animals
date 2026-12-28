--!strict
-- Mesures (Config/Metrics) : étapes d'accueil dans l'ordre du tutoriel, repères de temps, tranches, limites de Roblox.
-- Lancé hors de Studio : lune run tests/run-tests

local MetricsTest = {}

function MetricsTest.run(deps: any): { passed: number, failed: number }
	local cfg, Math, Steps = deps.Metrics, deps.MetricsMath, deps.Tutorial.Steps
	local passed, failed = 0, 0
	local function check(ok: boolean, label: string)
		if ok then
			passed += 1
		else
			failed += 1
			deps.log(`  ÉCHEC MetricsTest : {label}`)
		end
	end

	-- Chaque étape du tutoriel est reliée, et l'entonnoir ne recule jamais
	local order = {}
	for name, value in Steps do
		check(table.find(cfg.Onboarding, cfg.ByTutorial[name]) ~= nil, `étape {name} reliée à l'entonnoir`)
		table.insert(order, value)
	end
	table.sort(order)
	local last = 0
	for _, value in order do
		local step = Math.onboardingStep(value, 2, Steps, cfg)
		check(step > last, `l'étape {value} du tutoriel avance l'entonnoir ({last} → {step})`)
		last = step
	end
	check(last == #cfg.Onboarding - 1, "tutoriel fini : il ne reste que la prise libre")
	check(
		Math.onboardingStep(Steps.Done, cfg.FreeCatchAt, Steps, cfg) == #cfg.Onboarding,
		"prise libre : tout est fait"
	)
	check(Math.onboardingStep(Steps.Hunt, 0, Steps, cfg) == 1, "au départ : seulement chargé")

	local seen = {}
	for _, name in cfg.Onboarding do
		check(not seen[name], `étape {name} en double`)
		seen[name] = true
	end
	check(#cfg.Onboarding <= 100 and #cfg.Survival.Marks <= 100, "100 étapes au plus par entonnoir")

	-- Premier départ : une étape à la fois ; la ligne et la jauge prouvent celles d'avant
	local first = cfg.FirstSteps
	local function reached(...: string): number
		local done = {}
		for _, name in { ... } do
			check(table.find(first.Order, name) ~= nil, `premier départ : étape {name} connue`)
			done[name] = true
		end
		return Math.stepsReached(done, first.Order, first.Proves)
	end
	check(reached() == 0, "premier départ : rien")
	check(reached("Arrived") == 1, "premier départ : arrivé")
	check(reached("Arrived", "FirstStep") == 1, "il marche sans avoir vu la consigne")
	check(reached("Arrived", "TextShown", "FirstTouch") == 3, "consigne vue, puis touchée")
	check(reached("Arrived", "LineReached") == 5, "sur la ligne : tout est fait avant")
	check(reached("Arrived", "GaugeOpened") == #first.Order, "jauge ouverte : tout est fait")
	for _, list in { first.FromClient, first.Proves } do
		for name in list do
			check(table.find(first.Order, name) ~= nil, `premier départ : {name} dans l'ordre`)
		end
	end

	-- Arrivée : une étape après l'autre, aucune ne prouve les autres
	local arrival = cfg.Arrival
	local done: { [string]: boolean } = {}
	for index, name in arrival.Order do
		done[name] = true
		check(Math.stepsReached(done, arrival.Order, arrival.Proves) == index, `arrivée : {name} est l'étape {index}`)
	end
	check(
		Math.stepsReached({ Joined = true, TextShown = true }, arrival.Order, arrival.Proves) == 1,
		"arrivée : pas de saut d'étape"
	)
	for name in arrival.FromClient do
		check(table.find(arrival.Order, name) ~= nil, `arrivée : {name} dans l'ordre`)
	end
	check(arrival.Funnel ~= first.Funnel and arrival.Funnel ~= cfg.Survival.Funnel, "arrivée : entonnoir à part")

	-- Seule une sauvegarde intacte est nouvelle
	local function facts(change: { [string]: number }): any
		local list: any = { Caught = 0, Animals = 0, DummyLevel = 0, Blades = 1, TutorialStep = Steps.Hunt }
		for key, value in change do
			list[key] = value
		end
		return list
	end
	check(Math.isNew(facts({}), Steps), "sauvegarde neuve")
	for key, value in { Caught = 1, Animals = 1, DummyLevel = 1, Blades = 2, TutorialStep = Steps.Done } do
		check(not Math.isNew(facts({ [key] = value }), Steps), `{key} = {value} : pas un nouveau`)
	end

	-- Survie : un repère à la fois, dans l'ordre
	local marks = cfg.Survival.Marks
	check(marks[1].At == 0, "la survie part de 0 s")
	for index, mark in marks do
		check(index == 1 or mark.At > marks[index - 1].At, `repère {mark.Name} dans l'ordre`)
		check(Math.marksPassed(mark.At, marks) == index, `repère {mark.Name} passé à l'heure`)
		check(Math.marksPassed(mark.At - 0.01, marks) == index - 1, `repère {mark.Name} pas en avance`)
	end

	for label, buckets in { chargement = cfg.LoadBuckets, jeu = cfg.PlayBuckets } do
		check(buckets[#buckets].Below == math.huge, `tranches de {label} : la dernière prend tout`)
		check(Math.bucket(0, buckets) == buckets[1].Name, `tranches de {label} : 0`)
		check(Math.bucket(1e9, buckets) == buckets[#buckets].Name, `tranches de {label} : très long`)
		for index = 1, #buckets - 1 do
			check(
				Math.bucket(buckets[index].Below, buckets) == buckets[index + 1].Name,
				`tranche {buckets[index].Name}`
			)
		end
	end

	deps.log(`[MetricsTest] {passed} réussis, {failed} échoués`)
	return { passed = passed, failed = failed }
end

return MetricsTest
