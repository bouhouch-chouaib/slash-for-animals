--!strict
-- Tests des cadeaux de Noël (Config/Gifts, Shared/GiftMath) : mêmes places pour tous, dans le couloir et sur la pelouse,
-- parts et contenus conformes, étapes de l'event, modèles et textes. Module pur, dépendances injectées.

local GiftTest = {}

function GiftTest.run(deps: any): { passed: number, failed: number }
	local passed, failed = 0, 0
	local function check(condition: boolean, label: string)
		if condition then
			passed += 1
		else
			failed += 1
			deps.log(`ÉCHEC : {label}`)
		end
	end
	local Gifts, Math, Zones, Layout, World = deps.Gifts, deps.GiftMath, deps.Zones, deps.WorldLayout, deps.World
	local last = Zones.lastPlayableIndex()
	local function span(zone: number): (number, number)
		return Layout.zoneSpan(zone, Zones.Layout)
	end
	local function layout(at: number): { any }
		return Math.layout(at, Gifts, last, span, World.Hub.FloorY)
	end

	local start = 1_798_131_600
	local a, b = layout(start), layout(start)
	local count = Gifts.Lobby.Count + last * Gifts.Lane.PerZone
	check(#a == count, "tous les cadeaux d'un passage")
	local same, keys = true, {}
	for index, gift in a do
		local other = b[index]
		same = same and gift.Key == other.Key and gift.X == other.X and gift.Z == other.Z and gift.Kind == other.Kind
		check(keys[gift.Key] == nil and Math.isKey(gift.Key) and #gift.Key <= 64, `{gift.Key} : clé unique`)
		keys[gift.Key] = true
	end
	check(same, "le serveur et les joueurs trouvent les mêmes")
	check(not Math.isKey("Meadow:1:2") and not Math.isKey(nil), "un animal n'est pas un cadeau")

	-- Places : cent passages de suite
	local kinds, total = {}, 0
	local inside, apart, differs = true, true, false
	for pass = 0, 99 do
		local list = layout(start + pass * 900)
		differs = differs or list[1].X ~= a[1].X or list[2].X ~= a[2].X
		local spots = {}
		for _, gift in list do
			kinds[gift.Kind] = (kinds[gift.Kind] or 0) + 1
			total += 1
			if gift.Zone == 0 then
				apart = apart and not spots[gift.X .. "/" .. gift.Z]
				spots[gift.X .. "/" .. gift.Z] = true
			else
				local from, to = span(gift.Zone)
				inside = inside
					and -gift.Z > from + 5
					and -gift.Z < to - 5
					and math.abs(gift.X) < World.Lane.Width / 2 - 8
			end
		end
	end
	check(inside, "dans leur biome, loin des falaises")
	check(apart, "jamais deux au même endroit du lobby")
	check(differs, "un passage ne ressemble pas au précédent")
	for _, kind in Gifts.Kinds do
		check(math.abs((kinds[kind.Id] or 0) / total - kind.Share) < 0.03, `{kind.Id} : part des cadeaux`)
	end
	for _, spot in Gifts.Lobby.Spots do
		local hub = World.Hub
		check(
			math.abs(spot[1]) < hub.Width / 2 - 14 and spot[2] > 14 and spot[2] < hub.PlotFrontZ - 6,
			`{spot[1]}, {spot[2]} : sur la pelouse, ni sur une base ni contre un mur`
		)
	end

	-- Descente
	local ground = a[1]
	check(Math.at(ground, start, Gifts) == nil, "pas encore lâché au début du passage")
	local _, high = Math.at(ground, start + Gifts.Fall.Delay + 2, Gifts)
	local x, low, z, down = Math.at(ground, start + 60, Gifts)
	check(high > low and low == World.Hub.FloorY and down and x == ground.X and z == ground.Z, "posé dans le lobby")

	-- Cadeau tranché : une canne par sucre d'orge, autour du paquet, et des notes qui montent
	local spill = Gifts.Spill
	for _, number in { 1, 5, 25 } do
		local spots, around = Math.spill(number, spill.Ring, 1.3), true
		for _, spot in spots do
			local far = math.sqrt(spot.X ^ 2 + spot.Z ^ 2)
			around = around and far >= spill.Ring[1] and far <= spill.Ring[2]
		end
		check(#spots == number and around, `{number} sucres d'orge autour du cadeau`)
	end
	local high25 = Math.note(25, spill.Notes, spill.Octaves)
	check(Math.note(1, spill.Notes, spill.Octaves) == 1, "première note : hauteur normale")
	check(Math.note(6, spill.Notes, spill.Octaves) == 2, "la gamme recommence une octave plus haut")
	for index = 2, 25 do
		local before, now =
			Math.note(index - 1, spill.Notes, spill.Octaves), Math.note(index, spill.Notes, spill.Octaves)
		check(now >= before and now <= high25, `note {index} : jamais plus basse`)
	end

	-- Contenu
	local seed = 7
	local function rng(): number
		seed = seed * 48271 % 2147483647
		return seed / 2147483647
	end
	for _, kind in Gifts.Kinds do
		for stage = 1, 2 do
			local sum, late = 0, false
			for _, entry in Math.chances(kind.Id, stage, Gifts.Animals) do
				sum += entry.P
				late = late or stage == 1 and (entry.Id == "ChimeOx" or entry.Id == "FirMoose")
			end
			check(math.abs(sum - 1) < 1e-9, `{kind.Id}, étape {stage} : les chances font 1`)
			check(not late, `{kind.Id} : les deux derniers attendent l'étape 2`)
		end
		local animals, candies = 0, true
		for _ = 1, 4000 do
			local content = Math.content(kind, 2, Gifts.Animals, rng)
			if content.Animal then
				animals += 1
				candies = candies and content.Candy == 0 and content.OneIn >= 1
			else
				candies = candies and content.Candy >= kind.Candy[1] and content.Candy <= kind.Candy[2]
			end
		end
		check(math.abs(animals / 4000 - kind.Animal) < 0.03, `{kind.Id} : chance d'un animal`)
		check(candies, `{kind.Id} : sucres d'orge dans les bornes`)
		for _, strings in deps.stringTables do
			check(strings[`Gift.{kind.Id}`] ~= nil, `{kind.Id} : nom traduit`)
		end
		check(
			deps.ChestScene.Colors[kind.Id] ~= nil and deps.ChestScene.Paper[kind.Id] ~= nil,
			`{kind.Id} : ses couleurs`
		)
	end
	for _, entry in Gifts.Animals do
		local animal = deps.Animals.ById[entry.Id]
		check(animal ~= nil and animal.Event == Gifts.Season, `{entry.Id} : animal de l'event`)
	end
	check(deps.Season.ById[Gifts.Season] ~= nil, "event connu")

	-- Quête : une récompense par animal différent, dans l'ordre, une seule fois
	local steps = deps.SeasonQuest.Steps
	check(#steps == #Gifts.Animals, "quête : autant de récompenses que d'animaux")
	for index, step in steps do
		if step.Trail then
			check(deps.Trails.exists(step.Trail), `récompense {index} : traînée connue`)
		end
	end
	local function claimable(number: number, claimed: number): number?
		local found = { Fox = true } -- un animal ordinaire ne compte pas
		for index = 1, number do
			found[Gifts.Animals[index].Id] = true
		end
		return Math.claimable(found, claimed, Gifts.Animals, #steps)
	end
	check(claimable(0, 0) == nil, "quête : rien sans animal")
	check(claimable(1, 0) == 1 and claimable(1, 1) == nil, "quête : une seule fois")
	check(claimable(4, 1) == 2, "quête : dans l'ordre")
	check(claimable(6, 5) == 6 and claimable(6, 6) == nil, "quête : la dernière, puis plus rien")
	for index, step in steps do
		local things = 0
		for _ in step do
			things += 1
		end
		check(things == 1, `quête, récompense {index} : une seule chose`)
		check(not step.Berry or deps.Berries.ById[step.Berry] ~= nil, `quête, récompense {index} : baie connue`)
	end

	-- Machine du pôle Nord : une étape de l'event, un objet posé, et le revenu multiplié en plus de tout le reste
	local machine, rolls = deps.CandyMachine, deps.Rolls
	local season = deps.Season.ById[machine.Season]
	check(season ~= nil and machine.Stage <= #season.Stages + 1, "machine : étape de l'event")
	local prop = deps.SeasonMath.prop(season, machine.Prop)
	check(prop ~= nil and prop.Name == machine.Prop, "machine : posée par l'event")
	check(deps.SeasonMath.prop(season, "Nothing") == nil and deps.SeasonMath.prop(nil, "X") == nil, "objet inconnu")
	check(machine.Cost > 0 and machine.ServerDistance > machine.LeaveDistance, "machine : prix et distances")
	for _, mutation in rolls.Mutations do
		local record = { Id = "Chick", Mutation = mutation.Id, Size = "Big", Placed = true, Candy = false }
		local before = deps.PlotMath.animalIncome(record, deps.Animals, rolls)
		record.Candy = true
		local after = deps.PlotMath.animalIncome(record, deps.Animals, rolls)
		check(before > 0 and math.abs(after - before * rolls.CandyMult) < 1e-6, `sucre d'orge {mutation.Id} : revenu`)
		-- Il garde l'éclat de sa mutation, seules ses rayures changent
		local own, candy = deps.MutationGlow.of(mutation.Id), deps.MutationGlow.of(mutation.Id, true)
		check(candy ~= nil and candy.Flow.Image == deps.MutationGlow.Candy.Flow.Image, `{mutation.Id} : rayé`)
		check(own == nil or candy.Shards == own.Shards and own ~= candy, `{mutation.Id} : garde ses éclats`)
	end
	check(deps.MutationGlow.of("None") == nil and deps.MutationGlow.of(nil) == nil, "sans mutation : pas d'éclat")
	local plain, done = deps.ShopMath.byCandy({
		a1 = { Id = "A", Candy = true, Value = 1 },
		a2 = { Id = "B", Value = 5 },
		a3 = { Id = "C", Value = 9 },
	}, function(record)
		return record.Value
	end)
	check(#plain == 2 and plain[1] == "a3" and #done == 1 and done[1] == "a1", "machine : ordre des animaux")

	deps.log(`GiftTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return GiftTest
