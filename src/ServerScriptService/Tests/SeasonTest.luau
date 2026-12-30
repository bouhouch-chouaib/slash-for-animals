--!strict
-- Tests des events de saison (Config/Season, Shared/SeasonMath) : dates dans l'ordre, étapes, calendrier du traîneau,
-- décor et textes. Module pur, dépendances injectées.

local SeasonTest = {}

function SeasonTest.run(deps: any): { passed: number, failed: number }
	local passed, failed = 0, 0
	local function check(condition: boolean, label: string)
		if condition then
			passed += 1
		else
			failed += 1
			deps.log(`ÉCHEC : {label}`)
		end
	end
	local Season, Math, Weather, WeatherMath = deps.Season, deps.SeasonMath, deps.Weather, deps.WeatherMath

	-- Récompense du rappel : petite, et jamais nulle pour un débutant
	local reward = deps.Reminder.Reward
	check(reward.Minutes > 0 and reward.Minutes <= 15 and reward.Least > 0, "rappel : petite récompense")
	check(reward.LuckySlash == nil and reward.Egg == nil, "rappel : seulement de l'argent, non vérifiable")
	check(deps.Reminder.PromptDistance < deps.Reminder.ClaimDistance, "rappel : la touche est à portée du serveur")

	-- Ce qui reste d'une saison quand une autre la met en pause : rien qu'une autre saison, jamais un trou
	local function other(now: number, id: string): string
		for _, season in Season.List do
			if season.Id ~= id and now >= season.StartsAt and now < season.ClosesAt then
				return season.Id
			end
		end
		return ""
	end

	for _, season in Season.List do
		local id = season.Id
		-- Dates
		local before = season.StartsAt
		for _, at in season.Stages do
			check(at > before, `{id} : étapes dans l'ordre`)
			before = at
		end
		check(season.EndsAt > before and season.ClosesAt >= season.EndsAt, `{id} : fin après les étapes`)
		local eve = season.StartsAt - 1
		check(Math.at(eve, Season.List).Id == other(eve, id), `{id} : rien d'elle une seconde avant`)
		local first = Math.at(season.StartsAt, Season.List)
		check(first.Id == id and first.Stage == 1 and first.Running, `{id} : commence à l'heure`)
		check(first.NextStageAt == (season.Stages[1] or 0), `{id} : étape suivante annoncée`)
		for index, at in season.Stages do
			check(Math.at(at - 1, Season.List).Stage == index, `{id} : pas l'étape {index + 1} avant l'heure`)
			check(Math.at(at, Season.List).Stage == index + 1, `{id} : étape {index + 1} à l'heure`)
		end
		check(Math.at(season.EndsAt - 1, Season.List).Running, `{id} : le rendez-vous tient jusqu'au bout`)
		if season.ClosesAt > season.EndsAt then
			local late = Math.at(season.EndsAt, Season.List)
			check(late.Id == id and not late.Running, `{id} : on échange encore après la fin`)
			check(late.NextStageAt == 0, `{id} : plus d'étape à venir`)
		end
		local closed = season.ClosesAt
		check(Math.at(closed, Season.List).Id == other(closed, id), `{id} : tout s'arrête à la fermeture`)
		check(Math.expected(season.StartsAt - 86400, { season }), `{id} : attendu la veille, ses modèles se chargent`)
		check(Math.expected(season.ClosesAt - 1, { season }), `{id} : attendu jusqu'à la fermeture`)
		check(not Math.expected(season.ClosesAt, { season }), `{id} : plus rien à charger après`)
		check(Math.forced(season, 99).Stage == #season.Stages + 1, `{id} : étape forcée bornée`)
		check(Math.forced(season, nil).Running, `{id} : forcé, il tourne`)

		-- Panneau de rappel : le début, puis chaque étape, puis plus rien
		local only = { season }
		local coming = Math.next(season.StartsAt - 1, only)
		check(coming ~= nil and coming.Key == `{id}1` and coming.At == season.StartsAt, `{id} : rappel avant le début`)
		for index, at in season.Stages do
			local stage = Math.next(at - 1, only)
			check(
				stage ~= nil and stage.Key == `{id}{index + 1}` and stage.At == at,
				`{id} : rappel de l'étape {index + 1}`
			)
		end
		check(Math.next(season.Stages[#season.Stages] or season.StartsAt, only) == nil, `{id} : plus de rappel ensuite`)
		for stage = 1, #season.Stages + 1 do
			for _, lang in { "En", "Fr" } do
				check(deps[lang][`Reminder.Title.{id}{stage}`] ~= nil, `{lang} : titre du rappel {id}{stage}`)
			end
		end

		-- Ce que ça montre
		check(deps.WeatherDecor.ById[season.Look] ~= nil, `{id} : décor`)
		check(deps.WeatherDecor.ById[season.Look].Light.Lane.Atmosphere == nil, `{id} : le couloir reste dégagé`)
		check(deps.Music.Tracks[season.Music] ~= nil, `{id} : musique`)
		check(deps.Music.pick("", season.Music) == season.Music, `{id} : musique hors passage`)
		if not season.Weather then
			continue
		end

		-- Calendrier : un passage à chaque début de cycle, seconde par seconde sur deux heures
		local plan = WeatherMath.plan(Weather, Weather.ById, season.Weather)
		check(#plan.List == #season.Weather.List, `{id} : événements connus`)
		check(season.StartsAt % plan.Cycle == 0, `{id} : le premier passage ouvre l'event`)
		local starts, active = 0, 0
		for now = season.StartsAt, season.StartsAt + 7199 do
			local moment = WeatherMath.at(now, plan)
			local into = now % plan.Cycle
			check((moment.Event ~= nil) == (into < plan.Active), `{id} : passage au début du cycle ({into} s)`)
			check(moment.NextAt > now and moment.NextAt % plan.Cycle == 0, `{id} : prochain passage à l'heure ronde`)
			if moment.Event then
				active += 1
				starts += if now == moment.StartsAt then 1 else 0
				check(moment.EndsAt == moment.StartsAt + plan.Active, `{id} : durée du passage`)
			end
		end
		check(starts == 7200 / plan.Cycle and active == starts * plan.Active, `{id} : nombre de passages`)

		for _, name in season.Weather.List do
			local event, look = Weather.ById[name], deps.WeatherDecor.ById[name]
			check(event ~= nil and look ~= nil, `{name} : événement et décor`)
			for _, guest in event.Guests do
				check(deps.Animals.ById[guest.Id] ~= nil, `{guest.Id} : dans Config/Animals`)
			end
			for _, sound in { look.Start or false, look.Loop or false } do
				check(not sound or deps.SoundCues.List[sound] ~= nil, `{name} : son {sound}`)
			end
			for _, strings in { deps.En, deps.Fr } do
				check(strings[`Weather.{name}`] ~= nil and strings[`Weather.{name}.Detail`] ~= nil, `{name} : textes`)
			end
		end
	end

	-- Le Nouvel An met Noël en pause du 31 déc. 20 h au 2 janv. midi (Paris), puis Noël reprend
	local newYear = Season.ById.NewYear
	check(newYear.StartsAt == 1798743600 and newYear.ClosesAt == 1798887600, "Nouvel An : dates")
	check(Math.at(newYear.StartsAt - 1, Season.List).Id == "Christmas", "Noël jusqu'à 20 h")
	check(Math.at(newYear.StartsAt, Season.List).Id == "NewYear", "Nouvel An à 20 h")
	check(Math.at(newYear.ClosesAt - 1, Season.List).Id == "NewYear", "Nouvel An jusqu'à midi")
	local back = Math.at(newYear.ClosesAt, Season.List)
	check(back.Id == "Christmas" and back.Stage == 2 and back.Running, "Noël reprend à midi, là où il en était")
	check(Season.List[1].Id == "Christmas", "/season on : Noël")

	-- Sans saison, le calendrier normal ne bouge pas
	check(WeatherMath.plan(Weather, Weather.ById, nil) == Weather, "calendrier normal hors saison")

	-- Cinématique du traîneau : plans, sons et cadeaux
	local Sleigh = deps.Sleigh
	check(Weather.ById[Sleigh.Event] ~= nil, "traîneau : son événement existe")
	check(deps.Animals.ById[Sleigh.Convoy.Deer.Id] ~= nil, "traîneau : ses rennes existent")
	local shots: { [string]: boolean } = {}
	local long, short = 0, 0
	for _, shot in Sleigh.Shots do
		shots[shot.Name] = true
		long += shot.Seconds
		if shot.Short then
			short += shot.Seconds
		end
	end
	check(long <= 10 and short <= 5 and short > 0, `traîneau : {long} s et {short} s, ça reste court`)
	for _, item in Sleigh.Sounds do
		check(deps.SoundCues.List[item[1]] ~= nil, `traîneau : son {item[1]}`)
		check(shots[item[2]] == true and item[3] >= 0 and item[3] < 1, `traîneau : {item[1]} dans un plan`)
	end
	local gifts = { GiftRed = true, GiftGold = true, GiftStar = true }
	for _, scene in { Sleigh.Gifts, Sleigh.Away } do
		for _, item in scene.List do
			check(#item == 5 and gifts[item[1]] == true, `traîneau : cadeau {item[1]}`)
		end
	end

	deps.log(`SeasonTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return SeasonTest
