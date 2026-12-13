--!strict
-- Tests des lancers d'arme (Config/Throws) : montage des plans, éveil selon la chance. Module pur,
-- dépendances injectées (tests/run-tests).

local ThrowTest = {}

local LONGEST = 9.5 -- secondes : une scène complète ne dépasse pas ça

function ThrowTest.run(deps: any): { passed: number, failed: number }
	local passed, failed = 0, 0
	local function check(condition: boolean, label: string)
		if condition then
			passed += 1
		else
			failed += 1
			deps.log(`ÉCHEC : {label}`)
		end
	end
	local Throws, RollMath, Rolls, Blades = deps.Throws, deps.RollMath, deps.Rolls, deps.Blades

	local KINDS = { Plant = true, Cross = true, Boomerang = true, Bounce = true }
	for id, scene in Throws.Scenes do
		local blade = Blades.ById[id]
		check(KINDS[scene.Flight.Kind] == true, `{id} : trajet connu`)
		check(#scene.Colors == 3, `{id} : trois couleurs`)
		for _, sky in { scene.Sky or "Ember", scene.AwakeSky or "Ember" } do
			check(Throws.Skies[sky] ~= nil, `{id} : ciel {sky}`)
		end
		local plain = Throws.timeline(scene, 1, false)
		check(
			scene.Recall.At + scene.Recall.Seconds < plain.BlastAt - plain.At.Catch - 0.1,
			`{id} : lame rentrée avant l'explosion, avec un temps de silence`
		)
		check(scene.Flight.Kind ~= "Cross" or plain.At.Mark ~= nil, `{id} : un plan pour le deuxième passage`)
		check(blade ~= nil, `{id} : existe`)
		check(blade and blade.Signature == scene.Signature, `{id} : sa scène porte sa technique`)
		for tier = 1, 4 do
			for _, awake in { false, true } do
				local line = Throws.timeline(scene, tier, awake)
				local t = 0
				for _, shot in line.Shots do
					check(math.abs(shot.At - t) < 1e-6, `{id} : {shot.Shot.Id} suit le plan d'avant`)
					check(shot.Seconds > 0.25, `{id} : {shot.Shot.Id} se lit`)
					t += shot.Seconds
				end
				check(math.abs(line.Total - t) < 1e-6 and t <= LONGEST, `{id} : durée {t}`)
				check((line.At.Eyes ~= nil) == awake, `{id} : les yeux seulement si elle s'éveille`)
				for _, name in { "Coil", "Release", "Chase", "Pierce", "Catch", "Blast" } do
					check(line.At[name] ~= nil, `{id} : plan {name}`)
				end
			end
		end
		check(
			Throws.timeline(scene, 4, false).Total > Throws.timeline(scene, 1, false).Total,
			`{id} : plus longue pour une grosse prise`
		)
	end
	for _, blade in Blades.List do
		check(not blade.V0 or Throws.Scenes[blade.Id] ~= nil, `{blade.Id} : en vente, elle a sa scène`)
	end

	-- Éveil : un 6 sur un dé simple, et toujours possible quelle que soit la lame
	local faces, share = Rolls.DiceFaces, Throws.Awake.Share
	check(RollMath.diceShare({ "Normal" }, faces, 6) <= share, "un 6 au premier couteau réveille la lame")
	check(RollMath.diceShare({ "Normal" }, faces, 5) > share, "pas un 5")
	check(math.abs(RollMath.diceShare({ "Normal", "Gold" }, faces, 1) - 1) < 1e-9, "tout tirage vaut au moins 1")
	for _, blade in Blades.List do
		local best = 1
		for _, dice in blade.Dice do
			best *= faces[dice].Max
		end
		check(RollMath.diceShare(blade.Dice, faces, best) <= share, `{blade.Id} : peut s'éveiller`)
	end

	deps.log(`ThrowTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return ThrowTest
