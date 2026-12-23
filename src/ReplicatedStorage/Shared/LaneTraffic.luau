--!strict
-- Qui traverse le couloir, où et quand (doc 02 §4.3, doc 06 §4). Le serveur publie une graine ; avec elle et
-- l'heure du serveur, chacun calcule les mêmes passages : le client les montre (AmbientController), le serveur
-- vérifie celui que le joueur a visé en Sniper. Rien d'autre ne circule sur le réseau.
-- À chaque paire de portes, les espèces sortent selon leur poids (Config/Rolls) : ce qu'on voit passer est aussi
-- rare que sa cote. Module pur, sans require : ses dépendances sont passées à `new` (tests hors de Studio).

export type Rng = () -> number

-- Un animal de passage annoncé par le serveur (événement météo, mystère) : il traverse dans chaque biome, ou dans un seul
export type Visit = {
	Source: string,
	Id: string,
	At: number, -- heures du serveur
	Until: number,
	Zone: string?,
	OneIn: number,
	Pause: number, -- entre deux traversées dans un même biome (s)
	Enter: { number }?, -- part du trajet où il surgit
	Leave: number?, -- part du trajet où il disparaît
}

export type Passage = {
	Key: string,
	Id: string,
	Zone: number,
	Door: number,
	Side: number, -- mur d'où il part : -1 ou 1
	Shift: number, -- de combien il passe à côté du milieu de la porte
	Start: number, -- heure du serveur
	Seed: number,
	From: number, -- part du trajet déjà faite au départ
	To: number, -- part du trajet où il disparaît
	OneIn: number,
	Visit: Visit?,
}

export type Track = {
	Passage: Passage,
	Path: any,
	-- Chemin parcouru à cette heure, et s'il est arrivé. L'heure ne recule pas
	To: (self: Track, time: number) -> (number, boolean),
}

export type Deps = {
	Seed: number,
	Animals: any,
	AnimalMoves: any,
	AnimalAnims: any,
	Launch: any,
	Rolls: any,
	World: any,
	Zones: any,
	Crossing: any,
	RollMath: any,
	WorldLayout: any,
}

type Door = { Z: number, Ids: { string }, Probs: { number }, Chunks: { [number]: { Passage } } }

export type Traffic = {
	Doors: { { Door } }, -- par biome
	-- Passages partis et peut-être encore en chemin à cette heure (le Track dit s'ils sont arrivés)
	Around: (self: Traffic, zoneIndex: number, doorIndex: number, time: number) -> { Passage },
	-- Traversées d'un animal de passage dans ce biome, parties et peut-être encore en chemin
	Guests: (self: Traffic, visit: Visit, zoneIndex: number, time: number) -> { Passage },
	Find: (self: Traffic, key: string, visits: { Visit }, time: number) -> Passage?,
	Track: (self: Traffic, passage: Passage) -> Track,
}

local MODULUS = 2147483647 -- générateur de Park et Miller : des entiers exacts, donc le même partout
local FACTOR = 48271
local TICK = 1 / 30 -- pas de calcul d'une traversée : le même partout, quelle que soit la cadence d'image
local CHUNK = 600 -- les passages sont tirés par tranches de ce temps (s)
local LONGEST = 80 -- aucune traversée ne dure plus (s, vérifié par CrossingTest)
local SHIFT_TRIES = 6 -- tirages pour trouver un passage loin des autres
local SHIFT_PAST = 5 -- …parmi les derniers partis
local DEFAULT_STRIDE = 0.9 -- animal provisoire, sans animation : longueur d'un cycle, en part de sa hauteur

local LaneTraffic = {}

LaneTraffic.Longest = LONGEST

-- Mélange des nombres en une graine
local function mix(...: number): number
	local hash = 17
	for _, value in { ... } do
		hash = (hash * FACTOR + math.floor(value) % MODULUS * 69621 + 11) % MODULUS
	end
	return hash
end

function LaneTraffic.random(seed: number): Rng
	local state = seed % (MODULUS - 1) + 1
	local function step(): number
		state = state * FACTOR % MODULUS
		return (state - 1) / (MODULUS - 1)
	end
	for _ = 1, 4 do
		step() -- deux graines voisines se séparent
	end
	return step
end

function LaneTraffic.new(deps: Deps): Traffic
	local Animals, AnimalMoves, AnimalAnims = deps.Animals, deps.AnimalMoves, deps.AnimalAnims
	local Rolls, Zones, World, Launch = deps.Rolls, deps.Zones, deps.World, deps.Launch
	local Crossing, RollMath, WorldLayout = deps.Crossing, deps.RollMath, deps.WorldLayout
	local ambient, lane = Launch.Ambient, World.Lane

	local traffic = { Doors = {} } :: Traffic

	-- Allures du couloir : celles de Config/AnimalMoves, un peu plus vite
	local moves: { [string]: any } = {}
	for id, move in AnimalMoves.ById do
		local quick = table.clone(move)
		quick.Speed *= AnimalMoves.LanePace
		moves[id] = quick
	end

	for zoneIndex = 1, Zones.lastPlayableIndex() do
		local offsets = WorldLayout.doors(zoneIndex, Zones.Layout, lane, 1)
		local species = Animals.forZone(Zones.List[zoneIndex].Id)
		local doors: { Door } = {}
		for index, offset in offsets do
			local progress = if index == 1 then 0 else Rolls.DoorPairs[index - 1].UpTo
			local ids, probs = RollMath.laneProbabilities(species, Rolls.RankOneIn, progress, Rolls.DoorPairs)
			doors[index] = { Z = -offset, Ids = ids, Probs = probs, Chunks = {} }
		end
		traffic.Doors[zoneIndex] = doors
	end

	-- Durée d'une traversée, à peu près et plutôt trop : deux identiques ne doivent pas se suivre
	local function usualSeconds(id: string): number
		local move = moves[id]
		local seconds = (lane.Width + 10) / move.Speed * 1.5
		if move.Go and move.Stop then
			seconds *= 1 + (move.Stop[1] + move.Stop[2]) / (move.Go[1] + move.Go[2])
		end
		return math.min(seconds, LONGEST)
	end

	local function drift(id: string): number
		return Crossing.drift(AnimalMoves.ById[id], AnimalMoves.Drift, lane.CaveSpacing)
	end

	-- Tous les départs d'une porte pendant une tranche
	local function chunkAt(zoneIndex: number, doorIndex: number, chunk: number): { Passage }
		local door = traffic.Doors[zoneIndex][doorIndex]
		local known = door.Chunks[chunk]
		if known then
			return known
		end
		for old in door.Chunks do
			if math.abs(old - chunk) > 1 then
				door.Chunks[old] = nil
			end
		end
		local rng = LaneTraffic.random(mix(deps.Seed, zoneIndex, doorIndex, chunk))
		local list: { Passage } = {}
		local lastBySide: { [string]: number } = {} -- espèce et mur → heure où il sera arrivé
		local time = chunk * CHUNK + rng() / ambient.Flow
		local serial = 0
		while time < (chunk + 1) * CHUNK do
			serial += 1
			local id = door.Ids[RollMath.pick(door.Probs, rng)]
			local side = if rng() < 0.5 then -1 else 1
			-- Deux identiques se croisent, ils ne se suivent jamais : chacun part d'un autre mur
			if time < (lastBySide[`{id}{side}`] or 0) then
				side = -side
			end
			if time >= (lastBySide[`{id}{side}`] or 0) then
				lastBySide[`{id}{side}`] = time + usualSeconds(id)
				-- Le passage le plus loin de ceux des derniers partis
				local shift, gap = 0, -1
				for _ = 1, SHIFT_TRIES do
					local try = (rng() * 2 - 1) * drift(id)
					local nearest = math.huge
					for at = math.max(#list - SHIFT_PAST + 1, 1), #list do
						nearest = math.min(nearest, math.abs(list[at].Shift - try))
					end
					if nearest > gap then
						shift, gap = try, nearest
					end
				end
				table.insert(list, {
					Key = `{zoneIndex}:{doorIndex}:{chunk}:{serial}`,
					Id = id,
					Zone = zoneIndex,
					Door = doorIndex,
					Side = side,
					Shift = shift,
					Start = time,
					Seed = mix(deps.Seed, zoneIndex, doorIndex, chunk, serial),
					From = 0,
					To = 1,
					OneIn = 1 / door.Probs[table.find(door.Ids, id) :: number],
				})
			end
			time += (0.5 + rng()) / ambient.Flow
		end
		door.Chunks[chunk] = list
		return list
	end

	function traffic:Around(zoneIndex: number, doorIndex: number, time: number): { Passage }
		local found = {}
		local chunk = math.floor(time / CHUNK)
		for at = math.floor((time - LONGEST) / CHUNK), chunk do
			for _, passage in chunkAt(zoneIndex, doorIndex, at) do
				if passage.Start > time then
					break
				end
				if passage.Start > time - LONGEST then
					table.insert(found, passage)
				end
			end
		end
		return found
	end

	function traffic:Track(passage: Passage): Track
		local animal = Animals.ById[passage.Id]
		local move = moves[passage.Id]
		local rng = LaneTraffic.random(passage.Seed)
		local inside = lane.Width / 2 + AnimalMoves.Inside + animal.Height * animal.Long / 2
		local z = traffic.Doors[passage.Zone][passage.Door].Z
		local side, clear = passage.Side, AnimalMoves.DoorClear
		-- Le décalage est compté vers la gauche de l'animal : on le retourne pour le comparer d'un mur à l'autre
		local path = Crossing.path(move, side * inside, z, -side * inside, z, clear, -side * passage.Shift, rng)
		local set = AnimalAnims.ById[passage.Id]
		local stride = (if set then set.Stride else DEFAULT_STRIDE) * animal.Height
		local walker = Crossing.walker(move, path, stride, AnimalMoves.Accel, clear, rng)
		walker.Distance = passage.From * path.Length

		local finish = passage.To * path.Length
		local steps = 0
		local before, after = walker.Distance, walker.Distance
		local track = { Passage = passage, Path = path } :: Track
		-- selene: allow(shadowing)
		function track:To(time: number): (number, boolean)
			local wanted = math.max((time - passage.Start) / TICK, 0)
			while steps < wanted and before < finish do
				steps += 1
				before = after
				walker:Step(TICK)
				after = walker.Distance
			end
			local part = math.clamp(wanted - (steps - 1), 0, 1)
			local distance = before + (after - before) * part
			return math.min(distance, finish), distance >= finish
		end
		return track
	end

	-- Traversées d'une visite dans un biome : l'une après l'autre, à une porte au hasard, jusqu'à la fin de la visite
	local chains: { [string]: { Passage } } = {}
	local function chain(visit: Visit, zoneIndex: number): { Passage }
		if visit.Zone and visit.Zone ~= Zones.List[zoneIndex].Id then
			return {}
		end
		local id = string.format("%s:%d:%d", visit.Source, math.floor(visit.At * 10), zoneIndex)
		local known = chains[id]
		if known then
			return known
		end
		local list: { Passage } = {}
		local name = 0
		for index = 1, #visit.Source do
			name = name * 31 + string.byte(visit.Source, index)
		end
		local rng = LaneTraffic.random(mix(deps.Seed, name, visit.At * 10, zoneIndex))
		local time = visit.At + rng() * visit.Pause / 2
		while time < visit.Until do
			local passage: Passage = {
				Key = `{id}:{#list + 1}`,
				Id = visit.Id,
				Zone = zoneIndex,
				Door = math.min(math.floor(rng() * #traffic.Doors[zoneIndex]) + 1, #traffic.Doors[zoneIndex]),
				Side = if rng() < 0.5 then -1 else 1,
				Shift = (rng() * 2 - 1) * drift(visit.Id),
				Start = time,
				Seed = mix(deps.Seed, name, visit.At * 10, zoneIndex, #list + 1),
				From = if visit.Enter then Crossing.between(visit.Enter, rng) else 0,
				To = visit.Leave or 1,
				OneIn = visit.OneIn,
				Visit = visit,
			}
			table.insert(list, passage)
			-- La suivante part quand celle-ci est finie
			local track = traffic:Track(passage)
			local seconds, done = 0, false
			while not done and seconds < LONGEST do
				seconds += 0.5
				_, done = track:To(time + seconds)
			end
			time += seconds + visit.Pause
		end
		chains[id] = list
		return list
	end

	function traffic:Guests(visit: Visit, zoneIndex: number, time: number): { Passage }
		local found = {}
		for _, passage in chain(visit, zoneIndex) do
			if passage.Start <= time and passage.Start > time - LONGEST then
				table.insert(found, passage)
			end
		end
		return found
	end

	-- Le passage qui porte ce nom, s'il peut être en chemin à cette heure. `visits` : les visites vraiment annoncées
	function traffic:Find(key: string, visits: { Visit }, time: number): Passage?
		local zoneText, doorText, chunkText = string.match(key, "^(%d+):(%d+):(%d+):%d+$")
		local zoneIndex, doorIndex, chunk = tonumber(zoneText), tonumber(doorText), tonumber(chunkText)
		if zoneIndex and doorIndex and chunk then
			local doors = traffic.Doors[zoneIndex]
			local now = math.floor(time / CHUNK)
			if doors and doors[doorIndex] and (chunk == now or chunk == now - 1) then
				for _, passage in traffic:Around(zoneIndex, doorIndex, time) do
					if passage.Key == key then
						return passage
					end
				end
			end
			return nil
		end
		for _, visit in visits do
			for index = 1, #traffic.Doors do
				for _, passage in traffic:Guests(visit, index, time) do
					if passage.Key == key then
						return passage
					end
				end
			end
		end
		return nil
	end

	return traffic
end

return LaneTraffic
