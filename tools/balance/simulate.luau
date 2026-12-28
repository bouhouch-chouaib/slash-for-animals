-- Simulateur de progression : joue des parties entières avec les vrais fichiers Config, sans Studio.
-- `lune run tools/balance/simulate` (30 parties par profil), ou `lune run tools/balance/simulate 10` pour en jouer 10.
-- Sert à régler les prix, les gains et les chances (doc 05 §12) : heure d'arrivée dans chaque biome, part du temps
-- passée à s'entraîner, revenu, lame et mannequin à ce moment-là.
-- Joueur sans achat Robux ; hors ligne non compté. Les événements sont comptés (17 déc.) : météo, calée sur l'horloge du
-- serveur, et animaux mystère ; `--sans-evenements` les retire, pour comparer, et `--sans-malchance` la chance qui monte
-- après trop d'échecs (la malchance des espèces, au Lancer, n'est pas comptée). Second argument : autre dossier `src`.

local process = require("@lune/process")

local EVENTS, PITY = true, true
local params: { string } = {}
for _, arg in process.args do
	if arg == "--sans-evenements" then
		EVENTS = false
	elseif arg == "--sans-malchance" then
		PITY = false
	else
		table.insert(params, arg)
	end
end
local RUNS = tonumber(params[1]) or 30
local src = params[2] or "../../src"
local config, shared = src .. "/ReplicatedStorage/Config/", src .. "/ReplicatedStorage/Shared/"
local Animals = require(config .. "Animals")
local Blades = require(config .. "Blades")
local Dummies = require(config .. "Dummies")
local FreeChest = require(config .. "FreeChest")
local Launch = require(config .. "Launch")
local Mystery = require(config .. "Mystery")
local Plot = require(config .. "Plot")
local Quests = require(config .. "Quests")
local Rolls = require(config .. "Rolls")
local Tutorial = require(config .. "Tutorial")
local Weather = require(config .. "Weather")
local Zones = require(config .. "Zones")
local LaneMath = require(shared .. "LaneMath")
local PlotMath = require(shared .. "PlotMath")
local QuestMath = require(shared .. "QuestMath")
local RollMath = require(shared .. "RollMath")
local TrainingMath = require(shared .. "TrainingMath")
local MysteryMath = require(shared .. "MysteryMath")
local WeatherMath = require(shared .. "WeatherMath")

local LAST = #Zones.List
local random = math.random

-- Part des fois où le joueur attrape l'invité d'un événement quand il est dans le couloir. Il le vise en Sniper et la
-- visée n'a plus de limite de temps : il attend de le voir passer. Pas tout à fait 1 : il peut être dans l'autre sens.
local EVENT_AIM = 0.9

-- Capture : secondes d'une prise, de la jauge à l'animal posé, retour au couloir compris. Picks : en Sniper, il prend
-- le plus rare de tant d'animaux à portée. Fill : prises dans un nouveau biome avant de s'entraîner. Session : durée
-- d'une séance, suivie de `Between` prises.
local PROFILES = {
	{
		-- Celui à garder : lent, vise mal, s'entraîne par petits bouts et rate les bulles
		Name = "Débutant sur téléphone",
		Capture = 48,
		Gauge = { 6, 17 },
		Exceptional = 0.05,
		Picks = 1,
		Bubbles = 0.25,
		Walk = 20,
		Fill = 3,
		Session = 60,
		Between = 1,
		RangeMult = 1,
	},
	{
		Name = "Normal",
		Capture = 34,
		Gauge = { 11, 20 },
		Exceptional = 0.1,
		Picks = 2,
		Bubbles = 0.6,
		Walk = 12,
		Fill = 6,
		Session = 180,
		Between = 2,
		RangeMult = 1,
	},
	{
		Name = "Pressé : peu de prises, coffres de quêtes",
		Capture = 28,
		Gauge = { 17, 20 },
		Exceptional = 0.3,
		Picks = 5,
		Bubbles = 1,
		Walk = 6,
		Fill = 2,
		Session = 300,
		Between = 1,
		RangeMult = 1,
		Quests = true,
	},
	{
		Name = "Pressé, avec le pass x2 Range",
		Capture = 28,
		Gauge = { 17, 20 },
		Exceptional = 0.3,
		Picks = 5,
		Bubbles = 1,
		Walk = 6,
		Fill = 2,
		Session = 300,
		Between = 1,
		RangeMult = 2,
		Quests = true,
	},
}

local function play(profile: any): { any }
	local time, cash, range = 0, Plot.StartCash, 0
	local dummy, blade, base = 0, 1, 1
	local placed: { number } = {} -- revenus des animaux posés, du plus petit au plus grand
	local income, trained, zone = 0, 0, 1
	local history =
		{ { Time = 0, Trained = 0, Income = 0, Blade = 1, Dummy = 0, Caught = 0, Weather = 0, Mystery = 0 } }
	local caught, chest, welcomed = 0, 0, false
	local debts = { Mutation = 0, Size = 0 } -- malchance (Config/Rolls.Pity)
	local weather, mystery = 0, 0 -- prises d'animaux d'événement
	local marks: { [number]: number } = { [1] = 0 } -- heure où il a chaque lame, ou une meilleure
	-- Le joueur arrive à un moment quelconque du cycle météo, qui suit l'horloge du serveur
	local offset = random() * Weather.Cycle
	local visitsOf: { [number]: { any } } = {} -- apparitions de chaque événement, tirées une fois
	local mysteryAt = if EVENTS then MysteryMath.between(Mystery.First, random) else math.huge
	local mysteryBiome, mysteryGuest = 0, nil :: any

	local function pass(seconds: number)
		time += seconds
		cash += income * seconds
	end
	local function keep(value: number)
		table.insert(placed, value)
		table.sort(placed)
		if #placed > Plot.Levels[base].Slots then
			cash += PlotMath.sellPrice(table.remove(placed, 1) :: number, Plot.SellSeconds)
		end
		income = 0
		for _, one in placed do
			income += one
		end
	end
	local function value(animal: any, zoneId: string, mutation: string, size: string): number
		return PlotMath.animalIncome(
			{ Id = animal.Id, Mutation = mutation, Size = size, Placed = true, Zone = zoneId },
			Animals,
			Rolls
		)
	end
	local function reward(gift: any)
		cash += QuestMath.cash(gift, income, Zones.List[zone].BaseIncome)
		if gift.Share and zone < LAST then
			range += QuestMath.range(gift, Zones.List[zone + 1].RangeRequired - Zones.List[zone].RangeRequired)
		end
		if gift.Egg then
			local list = Animals.forZone(Zones.List[zone].Id)
			local id, mutation, size = QuestMath.egg(Quests.Eggs[gift.Egg], list, random)
			keep(value(Animals.ById[id], Zones.List[zone].Id, mutation, size))
		end
	end
	local function shop()
		while true do
			local nextDummy, nextBase, best = Dummies.ByLevel[dummy + 1], Plot.Levels[base + 1], nil
			for index = blade + 1, #Blades.List do
				if Blades.List[index].Price <= cash then
					best = index
				end
			end
			if nextDummy and nextDummy.Price <= cash then
				cash -= nextDummy.Price
				dummy += 1
			elseif nextBase and nextBase.Price <= cash then
				cash -= nextBase.Price
				base += 1
			elseif best then
				cash -= Blades.List[best].Price
				for index = blade + 1, best do
					marks[index] = marks[index] or time
				end
				blade = best
			else
				return
			end
			pass(3)
		end
	end
	local function capture()
		pass(profile.Capture)
		caught += 1
		local exceptional = random() < profile.Exceptional
		local low, high = profile.Gauge[1], profile.Gauge[2]
		local gauge = if exceptional then 22 else low + (high - low) * random()
		local effective = LaneMath.effectiveRange(
			range,
			gauge,
			Launch.Gauge.PowerMax,
			Launch.Exceptional.DistanceMult,
			1,
			LaneMath.unlockedCap(range, Zones.List, LAST)
		)
		local spot = LaneMath.locate(effective, Zones.List, LAST, Zones.Layout, zone)
		-- Range de la prise (26 déc.) ; « Launch.CatchRange » absent : une version d'avant
		if Launch.CatchRange then
			range += TrainingMath.worth(
				TrainingMath.catchSeconds(gauge, exceptional, Launch.Gauge.PowerMax, Launch.CatchRange),
				Dummies.ByLevel[math.max(dummy, 1)].Gain,
				Dummies.StrikeInterval,
				profile.RangeMult
			)
		end
		local at = Zones.List[spot.zoneIndex]

		-- Animal d'événement : un invité météo dans le couloir, ou un mystère dans ce biome
		local now = offset + time - profile.Capture / 2
		local guest: string? = nil
		local kind = ""
		if EVENTS then
			local moment = WeatherMath.at(now, Weather)
			if moment.Event then
				local cycle = math.floor(now / Weather.Cycle)
				if not visitsOf[cycle] then
					visitsOf[cycle] =
						WeatherMath.visits(Weather.ById[moment.Event].Guests, Weather.Active, Weather, random)
				end
				local since = now - (moment.EndsAt - Weather.Active)
				local rare: string?, common: string? = nil, nil
				for _, visit in visitsOf[cycle] do
					if since >= visit.At and since <= visit.Until then
						if visit.Rare then
							rare = visit.Id
						else
							common = visit.Id
						end
					end
				end
				-- Le rare vaut mieux : c'est lui qu'il vise s'il les voit tous les deux
				guest = rare or common
				kind = "Weather"
			end
			while now >= mysteryAt + Mystery.Stay do
				-- Plus là : il s'est dissous, le suivant est tiré
				mysteryAt += Mystery.Stay + MysteryMath.between(Mystery.Wait, random)
				mysteryGuest = nil
			end
			if now >= mysteryAt then
				if not mysteryGuest then
					mysteryGuest = MysteryMath.pick(Mystery.List, random)
					mysteryBiome = MysteryMath.biome({ zone }, Mystery.Biomes, random)
				end
				if spot.zoneIndex == mysteryBiome and (not guest or random() < 0.5) then
					guest, kind = mysteryGuest.Id, "Mystery"
				end
			end
			if guest and random() > EVENT_AIM then
				guest = nil
			end
		end
		if guest then
			local _, product = RollMath.rollDice(Blades.List[blade].Dice, Rolls.DiceFaces, random)
			local result = RollMath.capture(
				guest,
				1,
				RollMath.luck(product, exceptional, Launch.Exceptional.LuckMult),
				false,
				Rolls,
				random,
				nil,
				if PITY then debts else nil
			)
			debts.Mutation, debts.Size = result.MutationDebt or 0, result.SizeDebt or 0
			if kind == "Weather" then
				weather += 1
			else
				mystery += 1
			end
			keep(value(Animals.ById[guest], at.Id, result.Mutation, result.Size))
			return
		end

		local ids, probs =
			RollMath.laneProbabilities(Animals.forZone(at.Id), Rolls.RankOneIn, spot.progress, Rolls.DoorPairs)
		local pick = 1
		for _ = 1, profile.Picks do
			pick = math.max(pick, RollMath.pick(probs, random))
		end
		local _, product = RollMath.rollDice(Blades.List[blade].Dice, Rolls.DiceFaces, random)
		local result = RollMath.capture(
			ids[pick],
			1 / probs[pick],
			RollMath.luck(product, exceptional, Launch.Exceptional.LuckMult),
			false,
			Rolls,
			random,
			nil,
			if PITY then debts else nil
		)
		if caught == 1 then -- la deuxième prise du tutoriel est promise
			local promised = Tutorial.SecondCatch
			keep(value(Animals.ById[ids[pick]], at.Id, promised.Mutation, promised.Size))
			return
		end
		debts.Mutation, debts.Size = result.MutationDebt or 0, result.SizeDebt or 0
		keep(value(Animals.ById[ids[pick]], at.Id, result.Mutation, result.Size))
	end
	local function train(most: number)
		local elapsed, bubbles = 0, Dummies.Bubble
		-- Gain moyen des bulles : trois x2 puis une x3, 2 à 3 coups chacune
		local extra = (bubbles.Triple.After * (bubbles.Mult - 1) + bubbles.Triple.Mult - 1) / (bubbles.Triple.After + 1)
		local strikes = (bubbles.Strikes.Min + bubbles.Strikes.Max) / 2
		local bonus = 1 + profile.Bubbles * extra * strikes * Dummies.StrikeInterval / bubbles.Interval
		local goal = if zone < LAST then Zones.List[zone + 1].RangeRequired else math.huge
		local nextDummy = Dummies.ByLevel[dummy + 1]
		while elapsed < most and range < goal and not (nextDummy and elapsed > 20 and cash >= nextDummy.Price) do
			range += Dummies.ByLevel[dummy].Gain * profile.RangeMult * TrainingMath.streak(elapsed, Dummies.Streak) * bonus / Dummies.StrikeInterval
			elapsed += 1
			pass(1)
		end
		trained += elapsed
		pass(profile.Walk)
	end

	-- Tutoriel : première prise, premier mannequin, un peu d'entraînement
	pass(45)
	keep(value(Animals.ById.Chick, "Meadow", "Gold", "Big"))
	while zone < LAST and time < 400 * 3600 do
		shop()
		local fresh = 0
		for _, one in placed do
			if one >= Zones.List[zone].BaseIncome then
				fresh += 1
			end
		end
		if not welcomed and time > 420 then
			welcomed = true
			reward(FreeChest.Reward)
		end
		-- Coffres du jour de Kitsu : les quatre en deux heures environ, puis de nouveaux le lendemain (4 h de jeu)
		if
			profile.Quests
			and chest < 4 * math.ceil((time + 1) / 14_400)
			and time % 14_400 > 900 * (2 ^ (chest % 4))
		then
			chest += 1
			reward(Quests.Tiers[(chest - 1) % 4 + 1].Reward)
		end
		-- Quelques prises dans le nouveau biome, puis il alterne : une séance, une ou deux prises
		if dummy == 0 or fresh < math.min(profile.Fill, Plot.Levels[base].Slots) then
			capture()
		else
			train(profile.Session)
			if zone == LAST or range < Zones.List[zone + 1].RangeRequired then
				for _ = 1, profile.Between do
					capture()
				end
			end
		end
		while zone < LAST and range >= Zones.List[zone + 1].RangeRequired do
			zone += 1
			history[zone] = {
				Time = time,
				Trained = trained,
				Income = income,
				Blade = blade,
				Dummy = dummy,
				Caught = caught,
				Cash = cash,
				Weather = weather,
				Mystery = mystery,
			}
		end
	end
	history.Marks = marks
	return history
end

local function middle(list: { number }): number
	table.sort(list)
	return list[math.ceil(#list / 2)] or 0
end

local function clock(seconds: number): string
	return string.format("%2d h %02d", seconds // 3600, seconds % 3600 // 60)
end

for _, profile in PROFILES do
	math.randomseed(20261217)
	local runs = {}
	for run = 1, RUNS do
		runs[run] = play(profile)
	end
	print(`\n{profile.Name} · {RUNS} parties (médianes)`)
	print(
		"Biome              arrivée    étape  entraîné  prises  météo  myst.  lame  mannequin  revenu / base  argent en min"
	)
	local before = 0
	for index = 2, LAST do
		local function at(key: string): number
			local list = {}
			for _, history in runs do
				if history[index] then
					table.insert(list, history[index][key])
				end
			end
			return middle(list)
		end
		if at("Time") == 0 then
			break
		end
		print(
			string.format(
				"%-16s %9s  %5.1f min   %3d %%     %4d  %5d  %5d    %2d      %2d      %9.1f      %7.1f",
				Zones.List[index].Id,
				clock(at("Time")),
				(at("Time") - before) / 60,
				math.floor(at("Trained") / at("Time") * 100),
				at("Caught"),
				at("Weather"),
				at("Mystery"),
				at("Blade"),
				at("Dummy"),
				at("Income") / Zones.List[index - 1].BaseIncome,
				at("Cash") / at("Income") / 60
			)
		)
		before = at("Time")
	end

	-- Heure à laquelle il a chaque lame : la plus chère qu'il peut payer, donc il en saute parfois. « - » : pas dans la
	-- moitié des parties
	local line = {}
	for index = 1, #Blades.List do
		local list = {}
		for _, history in runs do
			if history.Marks[index] then
				table.insert(list, history.Marks[index])
			end
		end
		table.insert(line, string.format("%2d %s", index, if #list * 2 >= RUNS then clock(middle(list)) else "   -   "))
	end
	print("Lames (heure d'achat) :")
	for index = 1, #line, 5 do
		print("  " .. table.concat(line, "  |  ", index, math.min(index + 4, #line)))
	end
end

-- Chances de chaque mutation et de chaque taille selon la lame
print("\nChances (%) d'une prise, par lame")
for _, index in { 1, 4, 9, 14, 18, 22, 25 } do
	local blade = Blades.List[index]
	local Odds = require(shared .. "Odds")
	local line = {}
	for _, outcomes in { Rolls.Mutations, Rolls.Sizes } do
		for slot, p in Odds.average(outcomes, blade.Dice, Rolls, RollMath) do
			if slot > 1 then
				table.insert(line, `{string.sub(outcomes[slot].Id, 1, 4)} {string.format("%.2f", p * 100)}`)
			end
		end
	end
	print(string.format("%2d  %s", index, table.concat(line, "  ")))
end
