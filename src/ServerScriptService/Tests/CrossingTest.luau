--!strict
-- Tests des traversées du couloir (Config/AnimalMoves, Shared/Crossing) : chaque espèce a sa façon de bouger,
-- passe par les portes et finit par arriver. Module pur, dépendances injectées (tests/run-tests).

local CrossingTest = {}

local DT = 1 / 60
local TRIES = 12
local LONGEST = 80 -- secondes : même le plus lent finit sa traversée (marge : les tirages du Bébé phoque frôlent 75 s)
-- Les plus grands (Mammouth de givre, 14,5) peuvent dépasser un peu le haut de la porte avec la pointe de leur
-- couronne, et passer un peu à côté du milieu de la porte, qui reste bien plus large qu'eux (décision du 14 déc.)
local OVER_DOOR = 0.5 -- studs au-dessus de la porte
local OFF_MIDDLE = 1 -- studs à côté du milieu de la porte

function CrossingTest.run(deps: any): { passed: number, failed: number }
	local passed, failed = 0, 0
	local function check(condition: boolean, label: string)
		if condition then
			passed += 1
		else
			failed += 1
			deps.log(`ÉCHEC : {label}`)
		end
	end
	local Crossing, AnimalMoves, AnimalAnims = deps.Crossing, deps.AnimalMoves, deps.AnimalAnims
	local Animals, World, Launch, Rolls = deps.Animals, deps.World, deps.Launch, deps.Rolls
	local lane, rng = World.Lane, deps.rng

	local every = Launch.Ambient.Every
	check(#every == #Rolls.RankOneIn, "une fréquence de passage par rang")
	for rank = 2, #every do
		check(every[rank] > every[rank - 1], `rang {rank - 1} : passe moins souvent que le précédent`)
	end

	check(Launch.Ambient.MaxSame <= 2, "deux identiques ne peuvent que se croiser")

	local known: { [string]: string } = {}
	local times = {}
	for _, animal in Animals.List do
		local id = animal.Id
		local move = AnimalMoves.ById[id]
		check(move ~= nil, `{id} : a sa façon de se déplacer`)
		if not move then
			continue
		end
		-- Les grands passent sous la porte
		check(animal.Height <= lane.CaveHeight + OVER_DOOR, `{id} : passe sous la porte ({animal.Height})`)
		local look = `{move.Speed}/{move.Path}/{move.Amp}/{move.Turns}`
		check(known[look] == nil, `{id} : pas la même allure que {known[look]}`)
		known[look] = id
		local set = AnimalAnims.ById[id]
		local stride = (if set then set.Stride else 0.9) * animal.Height
		check(move.Speed / stride <= AnimalAnims.MaxStepsPerSecond, `{id} : ses pattes suivent son allure`)

		local inside = lane.Width / 2 + AnimalMoves.Inside + animal.Height * animal.Long / 2
		local total = 0
		for _ = 1, TRIES do
			local path = Crossing.path(
				move,
				-inside,
				0,
				inside,
				0,
				AnimalMoves.DoorClear,
				(rng() * 2 - 1) * (move.Drift or AnimalMoves.Drift),
				rng
			)
			local widest, atDoor = 0, 0
			for i, x in path.X do
				widest = math.max(widest, math.abs(path.Z[i]))
				if math.abs(x) > lane.Width / 2 - 1 then
					atDoor = math.max(atDoor, math.abs(path.Z[i]))
				end
			end
			check(widest < lane.CaveSpacing / 2, `{id} : reste devant sa porte ({widest})`)
			check(atDoor < OFF_MIDDLE, `{id} : passe au milieu de la porte ({atDoor})`)
			local walker = Crossing.walker(move, path, stride, AnimalMoves.Accel, AnimalMoves.DoorClear, rng)
			local seconds, previous, back = 0, 0, false
			while walker.Distance < path.Length and seconds < LONGEST * 2 do
				walker:Step(DT)
				seconds += DT
				back = back or walker.Distance < previous
				previous = walker.Distance
			end
			check(not back, `{id} : avance toujours`)
			check(seconds < LONGEST, `{id} : arrive en face ({seconds} s)`)
			total += seconds
		end
		table.insert(times, string.format("%s %.0f", id, total / TRIES))
	end
	deps.log(`Traversées (s) : {table.concat(times, ", ")}`)
	deps.log(`CrossingTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return CrossingTest
