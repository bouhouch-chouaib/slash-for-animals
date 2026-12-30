--!strict
-- Tests du Nouvel An (doc 14) : résolutions, récompenses, épée, feux d'artifice, et tous les sons de l'event.
-- Module pur, dépendances injectées (tests/run-tests).

local NewYearTest = {}

-- Joués par leur nom dans le code (Portal, Fireworks, HeldBladeController, QuestController, ThrowScene)
local NAMED = {
	"portal_beat",
	"portal_open",
	"portal_close",
	"firework_launch",
	"firework_burst",
	"midnight_bells",
	"resolution_kept",
	"sword_pop",
	"sword_reveal",
	"sword_rocket",
}

function NewYearTest.run(deps: any): { passed: number, failed: number }
	local passed, failed = 0, 0
	local function check(condition: boolean, label: string)
		if condition then
			passed += 1
		else
			failed += 1
			deps.log(`ÉCHEC : {label}`)
		end
	end
	local NewYear, Math, Cues = deps.NewYear, deps.NewYearMath, deps.SoundCues.List
	local quests, steps = NewYear.Quests, NewYear.Steps

	-- Résolutions
	local seen: { [string]: boolean } = {}
	for _, quest in quests do
		check(not seen[quest.Id] and quest.Goal > 0, `{quest.Id} : unique, avec un but`)
		seen[quest.Id] = true
		for _, texts in { deps.En, deps.Fr } do
			check(texts[`NewYear.Quest.{quest.Id}`] ~= nil, `{quest.Id} : son titre`)
			check(texts[`NewYear.Quest.{quest.Id}.Text`] ~= nil, `{quest.Id} : sa phrase`)
		end
	end
	local before = 0
	for index, step in steps do
		check(step.Done > before and step.Done <= #quests, `récompense {index} : dans l'ordre`)
		before = step.Done
		check((step.LuckySlash or step.Pet or step.Blade) ~= nil, `récompense {index} : elle donne quelque chose`)
		check(step.Blade == nil or deps.Blades.ById[step.Blade] ~= nil, `récompense {index} : l'épée existe`)
	end

	local save = { Counts = {}, Claimed = 0 }
	check(Math.claimable(save, quests, steps) == nil, "rien à prendre au début")
	local given = 0
	for index, quest in quests do
		local moved, kept = Math.add(save, quest, quest.Goal - 1)
		check(moved == (quest.Goal > 1) and not kept, `{quest.Id} : presque`)
		moved, kept = Math.add(save, quest, 99)
		check(moved and kept and save.Counts[quest.Id] == quest.Goal, `{quest.Id} : tenue, jamais plus que le but`)
		moved, kept = Math.add(save, quest, 1)
		check(not moved and not kept, `{quest.Id} : tenue une seule fois`)
		check(Math.done(save, quests) == index, `{index} tenues`)
		while true do
			local claim = Math.claimable(save, quests, steps)
			if not claim then
				break
			end
			check(claim == given + 1 and steps[claim].Done <= index, `récompense {claim} : gagnée, dans l'ordre`)
			given = claim
			save.Claimed = claim
		end
	end
	check(given == #steps, "tout est donné")

	-- L'animal qui manque
	local pets = deps.Boss.Pets
	local index: { [string]: boolean } = {}
	for left = #pets, 1, -1 do
		local id = Math.missing(index, pets, NewYear.PetEgg, "Any", (left * 0.37) % 1)
		check(id ~= nil and not index[id], `il en manque {left} : un nouveau`)
		if id then
			index[id] = true
		end
	end
	check(Math.missing(index, pets, NewYear.PetEgg, "Any", 0.5) == nil, "il les a tous")
	local rare = Math.missing({}, pets, NewYear.PetEgg, "Rarest", 0)
	for _, pet in pets do
		local least = 0
		for _, other in pets do
			least = if other.Id == rare then other.Chances[NewYear.PetEgg] else least
		end
		check(pet.Chances[NewYear.PetEgg] >= least, `{rare} : pas plus rare que {pet.Id}`)
	end

	-- Sons
	local function heard(where: string, name: any)
		check(Cues[name] ~= nil, `{where} : son {name}`)
	end
	for key, name in deps.Boss.Sounds do
		heard(`boss {key}`, name)
	end
	for _, name in NAMED do
		heard("nommé dans le code", name)
	end
	for _, list in { deps.Scene.Cues, deps.Finale.Cues } do
		for shot, cues in list do
			local last = -1
			for _, cue in cues do
				heard(shot, cue[1])
				check(cue[2] >= last, `{shot} : {cue[1]} dans l'ordre`)
				last = cue[2]
			end
		end
	end
	heard("roue", deps.Finale.Sounds.Tick)
	heard("coups", deps.Finale.Sounds.Swing)
	for _, name in deps.Finale.Sounds.Hits do
		heard("coups", name)
	end

	-- Feux d'artifice : ni rouge ni rose, ouverts pendant l'event
	for id, kind in deps.Fireworks.Kinds do
		local tint = kind.Tint
		check(not (tint.R > 0.7 and tint.G < 0.45), `feu {id} : ni rouge ni rose`)
	end
	local midnight = deps.Fireworks.Midnight.At
	local open = false
	for _, season in deps.Season.List do
		open = open or (season.Id == NewYear.Season and midnight > season.StartsAt and midnight < season.ClosesAt)
	end
	check(open, "minuit tombe pendant l'event")

	deps.log(`NewYearTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return NewYearTest
