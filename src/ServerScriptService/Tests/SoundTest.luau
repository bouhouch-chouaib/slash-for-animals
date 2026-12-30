--!strict
-- Tests de la partition sonore (Config/SoundCues) : chaque couche existe, chaque moment du jeu a le sien.
-- Et des musiques (Config/Music) : une par météo, et une pour les lancers.
-- Module pur, dépendances injectées (tests/run-tests).

local SoundTest = {}

local BUSES = { Hit = true, Space = true, Bed = true }
local HEAVIEST = 8 -- couches au plus pour un même moment

function SoundTest.run(deps: any): { passed: number, failed: number }
	local passed, failed = 0, 0
	local function check(condition: boolean, label: string)
		if condition then
			passed += 1
		else
			failed += 1
			deps.log(`ÉCHEC : {label}`)
		end
	end
	local Cues = deps.SoundCues
	local used: { [string]: boolean } = {}

	for name, cue in Cues.List do
		check(deps.Sounds.List[name] == nil, `{name} : un seul son porte ce nom`)
		check(#cue.Layers >= 1 and #cue.Layers <= HEAVIEST, `{name} : entre 1 et {HEAVIEST} couches`)
		for _, layer in cue.Layers do
			check(layer.Level > 0 and layer.Level <= 1.2, `{name} : niveau {layer.Level}`)
			check(BUSES[layer.Bus or "Hit"] == true, `{name} : bus {layer.Bus}`)
			for _, source in { layer.Sound, table.unpack(layer.Others or {}) } do
				check(Cues.Sources[source] ~= nil, `{name} : son {source}`)
				used[source] = true
			end
		end
	end
	for _, name in { "scene_burst", "scene_blast_3", "apex_blast", "throw_flight", "fire_mark" } do
		check(Cues.List[name].Attack == true, `{name} : au volume des attaques`)
	end
	for _, name in { "gauge_stop", "hatch_blast", "reveal_Exotic" } do
		check(Cues.List[name].Attack == nil, `{name} : au volume du reste`)
	end
	for name, source in Cues.Sources do
		check(used[name] == true, `{name} : chargé pour rien`)
		check(not (source.From and source.Land), `{name} : commence à un endroit, ou finit à un endroit`)
	end

	for _, tier in deps.DashTiers.List do
		for _, sound in tier.Sounds do
			check(Cues.List[sound.Name] ~= nil, `saut : son {sound.Name}`)
		end
	end
	for _, tier in deps.LancerTiers.List do
		for _, sound in tier.Stage.Sounds do
			check(Cues.List[sound.Name] ~= nil, `lancer : son {sound.Name}`)
		end
		check(tier.Burst == nil or Cues.List[tier.Burst.Name] ~= nil, `lancer {tier.Name} : son du départ`)
	end
	for _, name in deps.Cinematic.Reels.HitSounds do
		check(Cues.List[name] ~= nil, `machine à chance : son {name}`)
	end
	for _, name in { "train_slash", "train_slash_heavy" } do
		check(Cues.List[name] ~= nil and Cues.List[name].Attack == nil, `entraînement : son {name}`)
	end
	for _, blade in deps.Blades.List do
		local grade = deps.Throws.BlastSounds[blade.Rarity]
		check(grade ~= nil and Cues.List[`scene_blast_{grade}`] ~= nil, `{blade.Id} : son de son explosion`)
	end
	for _, name in
		{
			"animal_fall",
			"animal_land",
			"animal_poof",
			"egg_pop",
			"egg_tense",
			"egg_relax",
			"hatch_impact",
			"hatch_blast",
			"nature_in",
		}
	do
		check(Cues.List[name] ~= nil, `éclosion : son {name}`)
	end
	for _, rarity in
		{
			"Common",
			"Uncommon",
			"Rare",
			"Epic",
			"Legendary",
			"Mythic",
			"Exotic",
			"Ethereal",
			"Celestial",
			"Divine",
			"Omega",
			"Cosmic",
			"Supreme",
			"Weather",
			"Mystery",
			"Exclusive",
		}
	do
		check(Cues.List[`reveal_{rarity}`] ~= nil, `révélation {rarity}`)
	end

	-- Petits bruits des animaux : un son qui existe, à un instant de leur animation, et jamais fort
	for id, set in deps.AnimalSounds.ById do
		local anims = deps.AnimalAnims.ById[id]
		check(anims ~= nil, `{id} : animé, donc sonore`)
		for clip, marks in set do
			for _, mark in marks do
				local cue = Cues.List[mark[2]]
				check(cue ~= nil, `{id} : son {mark[2]}`)
				check(mark[1] > 0 and mark[1] <= anims[clip].Seconds, `{id} : instant {mark[1]} de {clip}`)
				check(mark[3] > 0.5 and mark[3] < 2, `{id} : hauteur {mark[3]}`)
				for _, layer in cue.Layers do
					check(layer.Level <= 0.3, `{mark[2]} : très léger`)
				end
			end
		end
	end
	local crossed = deps.AnimMath.crossed
	check(crossed(2, 1.9, 2) and not crossed(2, 2, 2.1), "repère : passé une seule fois")
	check(crossed(0.1, 9.9, 0.2) and not crossed(5, 9.9, 0.2), "repère : la boucle recommence")

	-- Musiques
	local Music = deps.Music
	check(Music.Tracks[Music.Normal] ~= nil and Music.pick("") == Music.Normal, "musique sans événement")
	for _, event in deps.Weather.List do
		check(Music.pick(event.Id) == event.Id, `{event.Id} : sa musique`)
	end
	for name, track in Music.Tracks do
		local known = name == Music.Normal
			or name == Music.Launch
			or name == Music.Boss
			or deps.Weather.ById[name] ~= nil
		for _, season in deps.Season.List do
			known = known or season.Music == name
		end
		check(known, `musique {name} : jouée quelque part`)
		check(track.From >= 0 and track.To > track.From, `musique {name} : boucle`)
		local volume = Music.volume(track)
		check(volume > 0 and volume < 1, `musique {name} : sous les sons du jeu ({volume})`)
	end
	check(Music.Tracks[Music.Launch] ~= nil, "musique des lancers")
	check(Music.Tracks[Music.Boss] ~= nil, "musique du titan")
	for _, fades in { Music.Fade, Music.Breath } do
		for name, seconds in fades do
			check(seconds > 0, `musique : fondu {name}`)
		end
	end
	check(Music.Breath.Hold >= deps.Throws.HushBefore, "musique : encore coupée quand l'impact tombe")

	deps.log(`SoundTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return SoundTest
