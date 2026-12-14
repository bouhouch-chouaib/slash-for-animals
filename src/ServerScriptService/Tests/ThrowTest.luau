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

	local KINDS = { Plant = true, Cross = true, Boomerang = true, Bounce = true, Drop = true, Dash = true, Soar = true }
	local ELEMENTS = {
		Film = true,
		Spikes = true,
		Bolts = true,
		Swarm = true,
		Winds = true,
		Tail = true,
		Rays = true,
		Orb = true,
		Pillar = true,
		Tint = true,
		Eruption = true,
		Sparks = true,
	}
	for id, scene in Throws.Scenes do
		local blade = Blades.ById[id]
		check(KINDS[scene.Flight.Kind] == true, `{id} : trajet connu`)
		check(#scene.Colors == 3, `{id} : trois couleurs`)
		for _, sky in { scene.Sky or "Ember", scene.AwakeSky or "Ember" } do
			check(Throws.Skies[sky] ~= nil, `{id} : ciel {sky}`)
		end
		check(
			deps.ThrowPoses[scene.Poses.Coil] ~= nil and deps.ThrowPoses[scene.Poses.Release] ~= nil,
			`{id} : poses connues`
		)
		for _, element in scene.Finish.Elements or {} do
			check(ELEMENTS[element.Kind] == true, `{id} : élément {element.Kind} connu`)
			for _, hex in element.Colors or {} do
				check(string.match(hex, "^#%x%x%x%x%x%x$") ~= nil, `{id} : couleur {hex}`)
			end
			if element.Kind == "Film" then
				local aura = deps.BladeAuras.List[element.Blade]
				check(aura ~= nil and aura.Sheath ~= nil, `{id} : dessin de {element.Blade} publié`)
			end
		end
		for _, name in scene.Finish.Voice or {} do
			check(type(name) ~= "string" or deps.SoundCues.List[name] ~= nil, `{id} : son {name}`)
		end
		local plain = Throws.timeline(scene, 1, false)
		check(
			scene.Recall.At + scene.Recall.Seconds < plain.BlastAt - plain.At.Catch - 0.1,
			`{id} : lame rentrée avant l'explosion, avec un temps de silence`
		)
		local needsMark = scene.Flight.Kind == "Cross" or scene.Flight.Kind == "Dash" or scene.Flight.Kind == "Soar"
		check(not needsMark or plain.At.Mark ~= nil, `{id} : un plan pour le deuxième passage`)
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
		-- Mode Lancer : la lame arrive de loin, la scène commence par son approche et garde sa technique
		for _, awake in { false, true } do
			local near, far = Throws.timeline(scene, 1, awake), Throws.timeline(scene, 1, awake, true)
			check(far.Shots[1].Shot.Id == "Chase" and far.At.Chase == 0, `{id} : le Lancer commence par l'approche`)
			check(far.Total < near.Total, `{id} : plus courte en Lancer`)
			check((far.At.Mark ~= nil) == (near.At.Mark ~= nil), `{id} : la technique reste en Lancer`)
			for _, timed in far.Shots do
				check(timed.Shot.On == "Prey" or timed.Shot.On == "Blade", `{id} : {timed.Shot.Id} sans le joueur`)
			end
			local leave = Throws.Afar.Return
			check(leave.At + leave.Seconds < far.BlastAt - far.At.Catch - 0.1, `{id} : lame partie avant l'explosion`)
		end
		-- À la fin, on voit le joueur et l'explosion : caméra pas plus bas que son bassin, et presque à plat
		for _, timed in plain.Shots do
			local shot = timed.Shot
			if shot.Id == "Catch" or shot.Id == "Blast" then
				for index, eye in shot.Eye do
					local look = shot.Look[math.min(index, #shot.Look)]
					local pitch = math.deg(math.atan2(look[2] - eye[2], math.abs(look[3] - eye[3])))
					check(
						eye[2] >= 0 and math.abs(pitch) <= 12,
						`{id} : {shot.Id} cadré à hauteur d'homme ({pitch}°)`
					)
				end
			end
		end
		-- De loin, il faut quelque chose à voir : du feu, ou un élément rejoué en géant
		local shown = scene.Finish.Fire ~= nil and scene.Finish.Fire ~= false
		for _, element in scene.Finish.Elements or {} do
			shown = shown or Throws.Awake.Far.Kinds[element.Kind] == true
		end
		check(Throws.timeline(scene, 4, true).At.Far == nil or shown, `{id} : le plan de loin n'est pas vide`)
		check(
			Throws.timeline(scene, 4, false).Total > Throws.timeline(scene, 1, false).Total,
			`{id} : plus longue pour une grosse prise`
		)
	end
	for _, blade in Blades.List do
		check(Throws.Scenes[blade.Id] ~= nil, `{blade.Id} : elle a sa scène`)
	end

	-- Plus la lame est rare, plus sa scène est longue
	local RANKS = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Exotic", "Cosmic", "Divine" }
	local shortest, longest = {}, 0
	for _, blade in Blades.List do
		local seconds = Throws.timeline(Throws.Scenes[blade.Id], 1, false).Total
		shortest[blade.Rarity] = math.min(shortest[blade.Rarity] or math.huge, seconds)
	end
	for _, rank in RANKS do
		if shortest[rank] then
			check(shortest[rank] >= longest, `{rank} : scène la plus courte {shortest[rank]} s, au moins {longest} s`)
			longest = shortest[rank]
		end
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

	-- Images d'impact : chaque lame a son style, des couleurs, et n'éblouit pas
	local Impacts = deps.Impacts
	local KEYS = { Ink = true, Paper = true, A = true, B = true, C = true }
	for _, blade in Blades.List do
		local cfg = Impacts.Blades[blade.Id]
		check(cfg ~= nil and Impacts.Styles[cfg.Style] ~= nil, `{blade.Id} : style d'impact`)
		if not cfg then
			continue
		end
		for key in KEYS do
			local hex = cfg[key]
			check(
				(hex == nil and key == "C") or (type(hex) == "string" and string.match(hex, "^#%x%x%x%x%x%x$") ~= nil),
				`{blade.Id} : couleur d'impact {key}`
			)
		end
		for moment in Impacts.Seconds do
			local drawings, palette = Impacts.of(blade.Id, moment)
			local label = `{blade.Id}, {moment}`
			local hold, flips, last = 0, 0, nil
			for _, drawing in drawings do
				hold += drawing.Hold
				local names = { drawing.Back, drawing.Body, drawing.Edge, drawing.Blade, drawing.Real }
				for _, layer in drawing.Layers do
					table.insert(names, layer.Color)
					check(
						Impacts.Textures[layer.Art] ~= nil or layer.Art == "Disc" or layer.Art == "Half",
						`{label} : dessin {layer.Art} connu`
					)
				end
				for _, name in names do
					check(palette[name] ~= nil, `{label} : couleur {name} dans la palette`)
				end
				-- Un éclair : le fond passe du sombre au clair, ou l'inverse
				local bright = Impacts.luminance(palette[drawing.Back]) > 0.35
				if last ~= nil and bright ~= last then
					flips += 1
				end
				last = bright
			end
			check(math.abs(hold - 1) < 1e-6, `{label} : les poses remplissent le moment ({hold})`)
			check(flips <= Impacts.MaxFlips, `{label} : {flips} éclairs`)
		end
		local line = Throws.timeline(Throws.Scenes[blade.Id], 1, false)
		for _, timed in line.Shots do
			check(timed.Hold < timed.Seconds, `{blade.Id} : le plan {timed.Shot.Id} continue après son impact`)
		end
	end

	deps.log(`ThrowTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return ThrowTest
