--!strict
-- Tutoriel (doc 02 §15, Config/Tutorial) : ordre des étapes, chemin de flèches, textes, et argent suffisant à chaque
-- achat demandé. Lancé hors de Studio : lune run tests/run-tests

local TutorialTest = {}

function TutorialTest.run(deps: any): { passed: number, failed: number }
	local cfg, Math = deps.Tutorial, deps.TutorialMath
	local Steps = cfg.Steps
	local passed, failed = 0, 0
	local function check(ok: boolean, label: string)
		if ok then
			passed += 1
		else
			failed += 1
			deps.log(`  ÉCHEC TutorialTest : {label}`)
		end
	end

	-- Une action à la fois, dans l'ordre demandé
	local facts = { Caught = 0, Animals = 0, Placed = 0, DummyLevel = 0, Trained = false, Blades = 1 }
	check(not Math.isVeteran(facts), "sauvegarde neuve : tutoriel")
	local step = Steps.Hunt
	local function after(change: { [string]: any }, expected: string)
		for key, value in change do
			(facts :: any)[key] = value
		end
		step = Math.advance(step, facts, Steps)
		check(step == Steps[expected], `étape {expected} (trouvée : {step})`)
	end
	after({}, "Hunt")
	after({ Caught = 1, Animals = 1 }, "Place")
	after({ Placed = 1 }, "Dummy")
	after({ DummyLevel = 1 }, "Train")
	after({ Trained = true }, "Blade")
	after({ Blades = 2 }, "HuntAgain")
	after({ Caught = 2, Animals = 2 }, "Home")
	after({}, "Home") -- seul le retour à la base la finit
	check(Math.isVeteran(facts), "une sauvegarde qui a joué ne refait pas le tutoriel")
	check(Math.advance(Steps.Done, facts, Steps) == Steps.Done, "fini reste fini")

	-- Débutant : la boucle du jeu seule, jusqu'au premier nouveau biome
	check(Math.isBeginner({ Learning = true, Range = 900, Gifted = true }, 300), "dans le tutoriel : débutant")
	check(
		Math.isBeginner({ Learning = false, Range = 299, Gifted = false }, 300),
		"pas encore à la Savane : débutant"
	)
	check(not Math.isBeginner({ Learning = false, Range = 300, Gifted = false }, 300), "à la Savane : tout s'ouvre")
	check(
		not Math.isBeginner({ Learning = false, Range = 50, Gifted = true }, 300),
		"déjà récompensé : il garde tout"
	)

	-- Modes imposés et textes
	check(cfg.Modes[Steps.Hunt] == "Throw" and cfg.Modes[Steps.HuntAgain] == "Sniper", "Lancer, puis Sniper")
	for _, name in
		{
			"Hunt",
			"Stick",
			"Throw",
			"Place",
			"Click",
			"Tap",
			"Dummy",
			"Ring",
			"Train",
			"Leave",
			"Blade",
			"HuntAgain",
			"Jump",
			"Done",
		}
	do
		local key = `Tutorial.{name}`
		check(type(deps.En[key]) == "string" and type(deps.Fr[key]) == "string", `texte {key}`)
	end

	-- La première prise et les achats : tout se paie avec ce qu'il gagne en chemin
	local first = cfg.FirstCatch
	local income = deps.PlotMath.animalIncome(first, deps.Animals, deps.Rolls)
	check(math.abs(income - 4.5) < 1e-6, `première prise : 4,5 $/s (trouvé {income})`)
	check(deps.Plot.StartCash >= deps.Dummies.List[1].Price, "le premier mannequin se paie avec l'argent de départ")
	-- La deuxième : promise Arc-en-ciel, sans taille énorme (elle ferait sauter le début du jeu)
	local second = cfg.SecondCatch
	check(second.Mutation == "Rainbow" and deps.Rolls.SizeById[second.Size].Mult == 1, "deuxième prise : Arc-en-ciel")
	local blade = deps.Blades.ById[cfg.Blade]
	local wait = (blade.Price - deps.Plot.StartCash + deps.Dummies.List[1].Price) / income
	check(wait <= 10, `le couteau se paie en moins de 10 s de revenu ({wait} s)`)

	-- Chemin : par le portillon d'un côté de la clôture à l'autre, tout droit sinon
	local half, margin = deps.World.Hub.PlotSize / 2, cfg.Trail.GateMargin
	local out = Math.route({ x = 10, z = -60 }, { x = 0, z = 0 }, half, margin)
	check(#out == 4 and out[2].x == 0 and out[2].z < -half and out[3].z > -half, "rentrer par le portillon")
	local back = Math.route({ x = 0, z = 0 }, { x = 10, z = -60 }, half, margin)
	check(#back == 4 and back[2].z > -half and back[3].z < -half, "sortir par le portillon")
	check(#Math.route({ x = 30, z = -40 }, { x = 0, z = -90 }, half, margin) == 2, "dehors : tout droit")

	local line = { { x = 0, z = 0 }, { x = 0, z = -10 }, { x = 10, z = -10 } }
	check(Math.length(line) == 20, "longueur du chemin")
	local at, way = Math.along(line, 15)
	check(math.abs(at.x - 5) < 1e-6 and at.z == -10 and way.x == 1, "point et sens après le virage")
	local trail = cfg.Trail
	for i = 0, 20 do
		local list = Math.arrows(40, i * 0.17, trail)
		check(#list > 0 and #list <= trail.Max, "des flèches sur le chemin")
		check(list[1] >= trail.Start and list[#list] <= 40 - trail.Stop, "jamais sous le joueur ni sur le but")
	end
	check(#Math.arrows(2, 0, trail) == 0, "arrivé : plus de flèches")

	deps.log(`[TutorialTest] {passed} réussis, {failed} échecs`)
	return { passed = passed, failed = failed }
end

return TutorialTest
