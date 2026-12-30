--!strict
-- Tests des lancers d'arme (Config/Throws) : montage des plans, éveil selon la chance. Module pur,
-- dépendances injectées (tests/run-tests).

local ThrowTest = {}

local LONGEST = 9.5 -- secondes : une scène complète ne dépasse pas ça…
local LONGEST_EXCLUSIVE = 10.1 -- …celle d'une épée d'event, qui finit en bouquet…
local LONGEST_DIVINE = 14.5 -- …sauf celle de la dernière lame, aussi longue que le palier 5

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

	local KINDS = {
		Plant = true,
		Cross = true,
		Boomerang = true,
		Bounce = true,
		Drop = true,
		Dash = true,
		Soar = true,
		Judge = true,
	}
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
		Seraph = true,
		Gate = true,
		Aegis = true,
		Choir = true,
		Plumes = true,
		Sigil = true,
		Bouquet = true,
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
		local judges = scene.Flight.Kind == "Judge"
		for _, name in { "Omen", "Mark", "Judge", "Smite", "Quake" } do
			check(not judges or plain.At[name] ~= nil, `{id} : plan {name}`)
		end
		for _, pose in scene.Poses do
			check(deps.ThrowPoses[pose] ~= nil, `{id} : pose {pose}`)
		end
		-- Les yeux : à chaque lancer si la lame l'a choisi, sinon quand elle s'éveille
		local always = false
		for _, shot in scene.Shots do
			always = always or (shot.Id == "Eyes" and not shot.Awake)
		end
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
				check(
					math.abs(line.Total - t) < 1e-6
						and t
							<= (if blade and blade.Rarity == "Divine"
								then LONGEST_DIVINE
								elseif blade and blade.Rarity == "Exclusive" then LONGEST_EXCLUSIVE
								else LONGEST),
					`{id} : durée {t}`
				)
				check((line.At.Eyes ~= nil) == (awake or always), `{id} : les yeux seulement si elle s'éveille`)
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
				local on = timed.Shot.On
				check(on == "Prey" or on == "Blade" or on == "Sky", `{id} : {timed.Shot.Id} sans le joueur`)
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

	-- Coups : chaque lame a ses couleurs, chaque image d'impact joue un moment connu qui tient dans sa durée
	local Impacts, Strikes = deps.Impacts, deps.Strikes
	for moment, hit in Strikes.Hits do
		local layers = Strikes.Moments[hit.Play]
		check(layers ~= nil and Impacts.Seconds[moment] ~= nil, `image d'impact {moment} : moment et durée`)
		for _, layer in if moment == "Loose" then {} else layers or {} do
			check(layer.At + layer.Seconds <= Impacts.Seconds[moment] + 1e-6, `{moment} : {layer.Kind} finit à temps`)
		end
	end
	for name, layers in Strikes.Moments do
		for _, layer in layers do
			check(layer.Set == nil or Strikes.Sets[layer.Set] ~= nil, `{name} : dessins {layer.Set}`)
		end
	end
	for _, blade in Blades.List do
		local cfg = Impacts.Blades[blade.Id]
		check(cfg ~= nil, `{blade.Id} : couleurs d'impact`)
		if not cfg then
			continue
		end
		local star = tonumber(string.sub(cfg.B, 2), 16) or 0
		check(
			math.max(star // 65536, star // 256 % 256, star % 256) >= 190,
			`{blade.Id} : l'étoile d'impact est claire`
		)
		for _, key in { "Ink", "Paper", "A", "B", "C" } do
			local hex = cfg[key]
			check(
				(hex == nil and key == "C") or (type(hex) == "string" and string.match(hex, "^#%x%x%x%x%x%x$") ~= nil),
				`{blade.Id} : couleur d'impact {key}`
			)
		end
		local line = Throws.timeline(Throws.Scenes[blade.Id], 1, false)
		for _, timed in line.Shots do
			check(timed.Hold < timed.Seconds, `{blade.Id} : le plan {timed.Shot.Id} continue après son impact`)
		end
	end

	-- Rien de rouge au moment du coup : Roblox compte comme du sang les particules rouges qui apparaissent au contact
	-- (classification du 27 déc. 2026, doc 03 §4). `scope` : ce qu'on parcourt, tables comprises
	local function bloody(hex: string): boolean
		local r, g, b = string.match(hex, "^#(%x%x)(%x%x)(%x%x)$")
		local red, green, blue = tonumber(r, 16) :: number, tonumber(g, 16) :: number, tonumber(b, 16) :: number
		local low = math.min(green, blue)
		if red <= green or red <= blue or red < 90 or (red - low) / red < 0.6 then
			return false
		end
		local hue = 60 * (green - blue) / (red - low) -- 0 : rouge ; vers 30 : orange ; en dessous de 0 : vers le rose
		return hue < 14 and hue > -16
	end
	local function noBlood(value: any, scope: string)
		if type(value) == "table" then
			for key, item in value do
				noBlood(item, `{scope}.{key}`)
			end
		elseif type(value) == "string" and string.match(value, "^#%x%x%x%x%x%x$") then
			check(not bloody(value), `{scope} : {value} passerait pour du sang`)
		end
	end
	check(
		bloody("#C8142A") and bloody("#FF3B4E") and not bloody("#FF6A1F") and not bloody("#FF8FBE"),
		"rouge sang reconnu"
	)
	noBlood(Impacts.Blades, "Impacts.Blades")
	noBlood(Strikes, "Strikes")
	-- Le ciel et l'air d'une attaque aussi : la modération juge des images fixes (28 déc. 2026)
	noBlood(Throws.Skies, "Throws.Skies")
	noBlood(Throws.RingOfFire, "Throws.RingOfFire")
	noBlood(deps.Apex.Skies, "Apex.Skies")
	noBlood(deps.Apex.Moods, "Apex.Moods")
	noBlood(deps.Apex.Space, "Apex.Space")
	noBlood(deps.Apex.Tunnel, "Apex.Tunnel")
	noBlood(deps.Apex.Below, "Apex.Below")
	noBlood(deps.BladeAuras.Trail, "BladeAuras.Trail")
	noBlood(deps.BladeAuras.Edges, "BladeAuras.Edges")
	noBlood(deps.Dummies.Plinths, "Dummies.Plinths")
	for _, kind in deps.Gifts.Kinds do
		noBlood(kind.Bits, `Gifts.{kind.Id}.Bits`)
	end
	noBlood(deps.Gifts.Spill.BitColors, "Gifts.Spill.BitColors")
	for index, stage in deps.Cinematic.Reels.Stages do
		noBlood({ stage.A, stage.B, stage.Ink }, `Reels.Stages.{index}`)
	end
	for _, blade in Blades.List do
		local scene = Throws.Scenes[blade.Id]
		noBlood(scene.Colors, `Scenes.{blade.Id}.Colors`)
		noBlood(scene.Finish, `Scenes.{blade.Id}.Finish`)
	end

	-- Palier 5 (Config/Apex) : la même scène pour toutes les lames, dans les deux modes
	local Apex = deps.Apex
	local SKY_PLACES = { Body = true, Face = true, Hand = true, Blade = true, Prey = true, Space = true }
	for _, afar in { false, true } do
		local line = Apex.timeline(afar)
		local label = if afar then "palier 5, Lancer" else "palier 5, Sniper"
		check(line.Total >= 10 and line.Total <= 16, `{label} : durée {line.Total}`)
		check(line.Shots[1].At == 0 and line.Shots[1].Shot.Id == (if afar then "Chase" else "Eyes"), `{label} : début`)
		for _, name in
			{ "Chase", "Stop", "Climb", "Soar", "Space", "Turn", "Dive", "Fall", "Below", "Hit", "Blast", "Planet" }
		do
			check(line.At[name] ~= nil, `{label} : plan {name}`)
		end
		check(line.At[if afar then "Scar" else "Back"] ~= nil, `{label} : dernier plan`)
		for _, timed in line.Shots do
			local shot = timed.Shot
			check(SKY_PLACES[shot.On] == true, `{label} : {shot.Id} suit {shot.On}`)
			check(Apex.Moods[shot.Mood] ~= nil, `{label} : {shot.Id}, lumière {shot.Mood}`)
			check(shot.MoodTo == nil or Apex.Moods[shot.MoodTo] ~= nil, `{label} : {shot.Id}, lumière {shot.MoodTo}`)
			for _, sky in shot.Sky do
				check(Apex.Skies[sky] ~= nil, `{label} : {shot.Id}, ciel {sky}`)
			end
			check(timed.Seconds > 0.3, `{label} : {shot.Id} se lit`)
			if afar then
				check(
					shot.On ~= "Body" and shot.On ~= "Face" and shot.On ~= "Hand",
					`{label} : {shot.Id} sans le joueur`
				)
			end
		end
		-- L'écran n'est tranché qu'une fois l'image prise, et l'explosion est découverte par les moitiés
		local cut = Apex.Cut
		local shoot = line.At.Hit + Impacts.Seconds.Apex + cut.ShootAt
		local draw = line.At.Blast - cut.LineSeconds - cut.HoldSeconds
		check(draw - shoot >= 0.15, `{label} : le temps de prendre l'image ({draw - shoot} s)`)
		check(cut.BlastAt < cut.SlideSeconds, `{label} : l'explosion part derrière les moitiés`)
	end
	for name, sky in Apex.Skies do
		local last = -math.huge
		for _, key in sky do
			check(key[1] > last and string.match(key[2], "^#%x%x%x%x%x%x$") ~= nil, `ciel {name} : {key[1]}°`)
			last = key[1]
		end
	end
	for _, name in
		{
			"stop",
			"raise",
			"climb",
			"soar",
			"space",
			"turn",
			"dive",
			"fall",
			"below",
			"hit",
			"cut",
			"blast",
			"planet",
			"scar",
		}
	do
		check(deps.SoundCues.List[`apex_{name}`] ~= nil, `palier 5 : son {name}`)
	end

	-- Mutation Diamant (Config/Diamond) : l'Impératrice remplace l'attaque, dans les deux modes
	local Diamond = deps.Diamond
	local DIAMOND_PLACES = {
		Blade = true,
		Head = true,
		Face = true,
		Prey = true,
		Queen = true,
		Feet = true,
		Hand = true,
		Both = true,
		Gate = true,
	}
	check(Diamond.Id == Rolls.Mutations[#Rolls.Mutations].Id, "Diamant : la plus rare des mutations")
	for _, afar in { false, true } do
		local line = Diamond.timeline(afar)
		local label = if afar then "diamant, Lancer" else "diamant, Sniper"
		check(line.Total >= 10 and line.Total <= 17, `{label} : durée {line.Total}`)
		check(line.Shots[1].Shot.Id == (if afar then "Freeze" else "Flake"), `{label} : début`)
		local last = -1
		for _, name in
			{ "Frost", "Gate", "Descend", "Eyes", "Touch", "Choose", "Whirl", "Still", "Close", "Hit", "Blast" }
		do
			check(line.At[name] ~= nil and line.At[name] > last, `{label} : plan {name}, dans l'ordre`)
			last = line.At[name] or last
		end
		for _, timed in line.Shots do
			local shot = timed.Shot
			check(DIAMOND_PLACES[shot.On] == true, `{label} : {shot.Id} suit {shot.On}`)
			check(Diamond.Moods[shot.Mood] ~= nil, `{label} : {shot.Id}, lumière {shot.Mood}`)
			check(timed.Seconds > 0.3 and timed.Seconds <= 2.2, `{label} : {shot.Id} dure {timed.Seconds} s`)
			for _, sky in shot.Sky do
				check(Apex.Skies[sky] ~= nil, `{label} : {shot.Id}, ciel {sky}`)
			end
		end
	end
	local jointed: { [string]: boolean } = { Root = true }
	for _, joint in Diamond.Rig do
		check(jointed[joint[2]] == true, `diamant : {joint[1]} tenu par {joint[2]}, déclaré avant`)
		jointed[joint[1]] = true
	end
	for _, name in
		{
			"flake",
			"freeze",
			"frost",
			"gate",
			"descend",
			"eyes",
			"touch",
			"choose",
			"whirl",
			"turn",
			"still",
			"close",
			"hit",
			"blast",
			"leave",
		}
	do
		check(deps.SoundCues.List[`diamond_{name}`] ~= nil, `diamant : son {name}`)
	end
	-- Le chœur a le temps de monter, et le silence d'avant l'impact l'arrête
	check(deps.SoundCues.List.diamond_still.Silence == true, "diamant : le chœur se tait avant l'impact")

	deps.log(`ThrowTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return ThrowTest
