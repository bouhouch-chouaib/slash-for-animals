--!strict
-- Test des passages du couloir (Shared/LaneTraffic) : le serveur et le client calculent les mêmes, le couloir n'est
-- jamais vide, deux identiques ne se suivent pas, et une espèce passe aussi souvent que sa cote le dit. Module pur,
-- dépendances injectées (tests/run-tests).

local TrafficTest = {}

local SEED = 4242
local FROM = 1_765_900_000 -- une heure de serveur comme les vraies
local SECONDS = 3000
local EVERY = 5
local LONG = 120_000 -- pour compter les espèces, sans jouer leurs traversées

function TrafficTest.run(deps: any): { passed: number, failed: number }
	local passed, failed = 0, 0
	local function check(condition: boolean, label: string)
		if condition then
			passed += 1
		else
			failed += 1
			deps.log(`ÉCHEC : {label}`)
		end
	end
	local LaneTraffic, Crossing = deps.LaneTraffic, deps.Crossing
	local Animals, Rolls, World, Zones = deps.Animals, deps.Rolls, deps.World, deps.Zones

	local function build(seed: number): any
		local all = table.clone(deps)
		all.Seed = seed
		return LaneTraffic.new(all)
	end
	local server, client, other = build(SEED), build(SEED), build(SEED + 1)

	local crowd, moments, follows, empty = 0, 0, 0, 0
	for zoneIndex = 1, Zones.lastPlayableIndex() do
		local species = Animals.forZone(Zones.List[zoneIndex].Id)
		for doorIndex, door in server.Doors[zoneIndex] do
			local name = `{Zones.List[zoneIndex].Id}, porte {doorIndex}`
			local pair = Rolls.DoorPairs[doorIndex]
			-- Densité et identiques qui se suivent, sur les premiers biomes (les mêmes réglages partout)
			if zoneIndex <= 7 then
				local tracks: { [string]: any } = {}
				for time = FROM, FROM + SECONDS, EVERY do
					local walking, sides = 0, {}
					for _, passage in server:Around(zoneIndex, doorIndex, time) do
						if tracks[passage.Key] == nil then
							tracks[passage.Key] = server:Track(passage)
						end
						local track = tracks[passage.Key]
						if track then
							local distance, done = track:To(time)
							if done then
								tracks[passage.Key] = false
							else
								walking += 1
								local side = `{passage.Id}{passage.Side}`
								follows += if sides[side] then 1 else 0
								sides[side] = true
								local x, z = Crossing.at(track.Path, distance)
								if math.abs(z - door.Z) > World.Lane.CaveSpacing / 2 or math.abs(x) > 60 then
									check(false, `{name} : {passage.Id} reste devant sa porte`)
								end
							end
						end
					end
					crowd += walking
					moments += 1
					empty += if walking == 0 then 1 else 0
				end
			end

			-- Chaque espèce passe par cette porte si elle y a droit ; les plus rares moins souvent
			local count, total = {}, 0
			for time = FROM, FROM + LONG, LaneTraffic.Longest do
				for _, passage in server:Around(zoneIndex, doorIndex, time) do
					count[passage.Id] = (count[passage.Id] or 0) + 1
					total += 1
				end
			end
			for _, animal in species do
				local allowed = animal.Rank >= pair.MinRank and animal.Rank <= pair.MaxRank
				check(allowed or count[animal.Id] == nil, `{name} : pas de {animal.Id}`)
				if allowed then
					-- Jamais deux identiques à la suite : les communs, et les lents qui occupent longtemps le couloir,
					-- sortent un peu moins que leur cote. Les rares, eux, doivent la suivre
					local index = table.find(door.Ids, animal.Id) :: number
					local expected = door.Probs[index] * LONG * deps.Launch.Ambient.Flow
					local seen = count[animal.Id] or 0
					check(
						seen <= expected * 1.25 + 4 * math.sqrt(expected) + 2,
						`{name} : {animal.Id} pas plus souvent que sa cote ({seen} pour {expected})`
					)
					if animal.Rank >= 6 then
						check(
							seen >= expected * 0.75 - 4 * math.sqrt(expected),
							`{name} : {animal.Id} aussi souvent que sa cote ({seen} pour {expected})`
						)
					end
				end
			end
			check(total > 0, `{name} : des animaux passent`)
		end
	end
	local average = crowd / moments
	check(average >= 3 and average <= 7, `animaux par paire de portes : {average}`)
	check(empty <= moments * 0.02, `une porte presque jamais vide ({empty} fois sur {moments})`)
	check(follows <= moments * 0.2, `deux identiques dans le même sens : presque jamais ({follows} sur {moments})`)

	-- Même graine : mêmes passages et mêmes places, quelle que soit la cadence du calcul
	local apart, same = 0, 0
	for doorIndex in server.Doors[3] do
		local time = FROM + 1234.5
		local mine, theirs = server:Around(3, doorIndex, time), client:Around(3, doorIndex, time)
		check(#mine == #theirs and #mine > 0, "serveur et client : autant de passages")
		for index, passage in mine do
			check(theirs[index].Key == passage.Key and theirs[index].Id == passage.Id, "serveur et client : les mêmes")
			local track = client:Track(theirs[index])
			for frame = passage.Start, time, 0.017 do
				track:To(frame)
			end
			apart = math.max(apart, math.abs((track:To(time)) - (server:Track(passage):To(time))))
			local found = server:Find(passage.Key, {}, time)
			check(found ~= nil and found.Key == passage.Key, "le serveur retrouve le passage visé")
		end
		for index, passage in other:Around(3, doorIndex, time) do
			same += if mine[index] and mine[index].Id == passage.Id and mine[index].Start == passage.Start then 1 else 0
		end
	end
	check(apart < 0.05, `serveur et client au même endroit ({apart} studs d'écart)`)
	check(same == 0, "une autre graine donne d'autres passages")

	-- Un nom inventé ou périmé ne donne rien
	for _, key in { "", "1", "1:1:1:1", "99:1:2943166:1", "1:9:2943166:1", "a:b:c:d", "Weather:1:1:1", "1:1:-1:1" } do
		check(server:Find(key, {}, FROM) == nil, `passage inventé refusé : « {key} »`)
	end
	local old = server:Around(1, 1, FROM)[1]
	check(server:Find(old.Key, {}, FROM + LaneTraffic.Longest * 2) == nil, "passage fini depuis longtemps refusé")

	-- Animaux de passage : dans un seul biome s'il est donné, et seulement pendant leur visite
	local visit = {
		Source = "Mystery",
		Id = deps.Mystery.List[1].Id,
		At = FROM + 0.25,
		Until = FROM + 40,
		Zone = Zones.List[2].Id,
		OneIn = 7,
		Pause = 2.5,
		Enter = { 0.12, 0.4 },
		Leave = 0.86,
	}
	local met = 0
	for time = FROM, FROM + 60 do
		check(#server:Guests(visit, 1, time) == 0, "mystère : pas dans un autre biome")
		for _, passage in server:Guests(visit, 2, time) do
			met += 1
			check(passage.Start >= visit.At and passage.Start < visit.Until, "mystère : pendant sa visite")
			check(client:Find(passage.Key, { visit }, time) ~= nil, "mystère : retrouvé par son nom")
			check(client:Find(passage.Key, {}, time) == nil, "mystère : refusé s'il n'est pas annoncé")
		end
	end
	check(met > 0, "mystère : il traverse")

	deps.log(`TrafficTest : {string.format("%.1f", average)} animaux par porte, {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return TrafficTest
