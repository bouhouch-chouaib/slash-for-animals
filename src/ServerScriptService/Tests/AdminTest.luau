--!strict
-- « Admin abuse » (Config/AdminAbuse) : lecture des commandes, limites, cadeaux, chance du serveur, textes et sons.
-- Lancé hors de Studio : lune run tests/run-tests

local AdminTest = {}

function AdminTest.run(deps: any): { passed: number, failed: number }
	local cfg, Math, Rolls = deps.Admin, deps.AdminMath, deps.Rolls
	local passed, failed = 0, 0
	local function check(ok: boolean, label: string)
		if ok then
			passed += 1
		else
			failed += 1
			deps.log(`  ÉCHEC AdminTest : {label}`)
		end
	end
	local tables =
		{ Admin = cfg, Berries = deps.Berries.ById, Weather = deps.Weather.ById, Mystery = deps.Mystery.ById }
	local function order(line: string): any
		local words = string.split(line, " ")
		return Math.parse(table.remove(words, 1), words, tables)
	end

	-- Bien écrites
	local good: { [string]: { [string]: any } } = {
		["all cash"] = { Kind = "Cash", Minutes = cfg.Cash.Default },
		["all CASH  20"] = { Kind = "Cash", Minutes = 20 },
		["all boost 5"] = { Kind = "Boost", Minutes = 5 },
		["all berry gold"] = { Kind = "Berry", Id = "Gold", Count = cfg.Berry.Default },
		["all berry Massive 3"] = { Kind = "Berry", Id = "Massive", Count = 3 },
		["luck"] = { Kind = "Luck", Mult = cfg.Luck.Mult.Default, Minutes = cfg.Luck.Minutes.Default },
		["luck 5 10"] = { Kind = "Luck", Mult = 5, Minutes = 10 },
		["luck off"] = { Kind = "Luck", Mult = 1, Minutes = 0 },
		["say Hello  all"] = { Kind = "Say", Text = "Hello all" },
		["rain"] = { Kind = "Rain", Count = cfg.Rain.Default },
		["rain off"] = { Kind = "Rain", Count = 0 },
		["weather snow"] = { Kind = "Weather", Id = "Snow" },
		["weather off"] = { Kind = "Weather", Id = "" },
		["mystery"] = { Kind = "Mystery", Id = "" },
		["mystery trojanhorse"] = { Kind = "Mystery", Id = "TrojanHorse" },
	}
	for line, wanted in good do
		local got = order(line)
		check(got ~= nil, `« {line} » refusée`)
		for name, value in wanted do
			check(got ~= nil and got[name] == value, `« {line} » : {name} = {got and got[name]}`)
		end
	end

	-- Mal écrites, ou au-delà des limites
	for _, line in
		{
			"all",
			"all gems 5",
			"all cash 0",
			"all cash -5",
			"all cash nan",
			"all cash inf",
			"all cash 1.5",
			`all cash {cfg.Cash.Max + 1}`,
			`all boost {cfg.Boost.Max + 1}`,
			"all berry",
			"all berry Banana",
			`all berry Gold {cfg.Berry.Max + 1}`,
			"luck 1",
			`luck {cfg.Luck.Mult.Max + 1}`,
			`luck 5 {cfg.Luck.Minutes.Max + 1}`,
			"say",
			"say  ",
			`say {string.rep("a", cfg.Say.MaxChars + 1)}`,
			`rain {cfg.Rain.Max + 1}`,
			"weather",
			"weather sun",
			"mystery Chick",
			"cash 1000",
			"",
		}
	do
		check(order(line) == nil, `« {line} » acceptée`)
	end
	check(order(`say {string.rep("é", cfg.Say.MaxChars)}`) ~= nil, "les accents comptent pour une lettre")

	-- Le cadeau suit le revenu de chacun
	check(Math.gift(0, 10, cfg.Cash.Min) == cfg.Cash.Min, "cadeau minimum")
	check(Math.gift(50, 10, cfg.Cash.Min) == 30000, "10 minutes de revenu")

	-- Chance du serveur
	local targets = cfg.Luck.Targets
	for _, id in targets do
		check(Rolls.MutationById[id] ~= nil or Rolls.SizeById[id] ~= nil, `{id} : issue inconnue`)
	end
	check(Math.withLuck(nil, targets, 1) == nil, "sans chance, rien ne change")
	local berries = { Gold = 2 }
	local both = Math.withLuck(berries, targets, 5)
	check(both.Gold == 10 and both.Diamond == 5 and berries.Gold == 2, "la baie s'ajoute à la chance")
	for _, outcomes in { Rolls.Mutations, Rolls.Sizes } do
		for luck = 1, 1296, 185 do
			local before = deps.RollMath.adjust(outcomes, luck, Rolls.LuckExponent)
			local after = deps.RollMath.boost(outcomes, before, Math.withLuck(nil, targets, cfg.Luck.Mult.Max))
			local sum = 0
			for index, outcome in outcomes do
				sum += after[index]
				local better = table.find(targets, outcome.Id) ~= nil
				check((after[index] > before[index]) == better, `{outcome.Id} : chance dans le mauvais sens`)
			end
			check(math.abs(sum - 1) < 1e-9, "les chances somment à 1")
		end
	end

	-- La pluie : une vague reste plus longtemps que l'attente de la suivante
	check(cfg.Rain.Every <= deps.Mystery.Stay, "pluie sans trou")

	for kind, sound in cfg.Sounds do
		check(deps.SoundCues.List[sound] ~= nil, `{kind} : son {sound} inconnu`)
	end
	for _, lang in { "En", "Fr" } do
		for _, verb in { "all", "luck", "say", "rain" } do
			check(deps[lang][`Debug.BadOrder.{verb}`] ~= nil, `{lang} : aide de /{verb}`)
		end
		for _, name in { "Gift", "Say", "Event", "Berry", "Boost", "Luck", "Luck.Timer", "Rain" } do
			check(deps[lang][`Admin.{name}`] ~= nil, `{lang} : texte Admin.{name}`)
		end
	end

	deps.log(`[AdminTest] {passed} réussis, {failed} échoués`)
	return { passed = passed, failed = failed }
end

return AdminTest
