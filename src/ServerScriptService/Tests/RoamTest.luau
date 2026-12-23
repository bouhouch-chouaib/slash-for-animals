--!strict
-- Tests de la vie des animaux dans la base (Shared/Roam, Config/Plot.Roam) : chaque espèce, à chaque taille, tient
-- dans la clôture (jusqu'à HUGE ; les géants en débordent), n'en sort jamais, se promène et ne s'agite pas. Module pur, dépendances injectées (tests/run-tests).

local RoamTest = {}

local DT = 1 / 30
local SECONDS = 120

function RoamTest.run(deps: any): { passed: number, failed: number }
	local passed, failed = 0, 0
	local function check(condition: boolean, label: string)
		if condition then
			passed += 1
		else
			failed += 1
			deps.log(`ÉCHEC : {label}`)
		end
	end
	local Roam, Animals, Rolls, rng = deps.Roam, deps.Animals, deps.Rolls, deps.rng
	local cfg, hub = deps.Plot.Roam, deps.World.Hub
	local half, gate = hub.PlotSize / 2, hub.GateWidth
	local levels = deps.Plot.Levels
	local yard = { Half = half, Back = half }

	local function body(id: string, scale: number, x: number, z: number)
		local animal = Animals.ById[id]
		local height = Animals.caughtHeight(id, scale)
		local set = deps.AnimalAnims.ById[id]
		local stride = (if set then set.Stride else 0.9) * height
		return Roam.new(x, z, rng() * 6, height, height * math.max(animal.Long, 0.3) / 2, stride, rng)
	end

	for _, animal in Animals.List do
		local move = deps.AnimalMoves.ById[animal.Id]
		local previous = 0
		for _, size in Rolls.Sizes do
			local label = `{animal.Id} {size.Id}`
			local height = Animals.caughtHeight(animal.Id, size.Scale)
			check(height > previous, `{label} : plus grand que la taille d'avant`)
			previous = height
			local one = body(animal.Id, size.Scale, 0, 0)
			local limit = Roam.limit(cfg, half, one.Reach)
			if size.Scale <= Animals.Giant.UpTo then
				check(limit + one.Reach <= half + 4, `{label} : dépasse à peine de la clôture`)
			end
			local inside, walked, fastest, stops, was = true, 0, 0, 0, false
			for _ = 1, SECONDS / DT do
				local x, z = one.X, one.Z
				Roam.step(cfg, move, one, { one }, yard, gate, DT, rng)
				local moved = math.sqrt((one.X - x) ^ 2 + (one.Z - z) ^ 2)
				walked += moved
				fastest = math.max(fastest, moved / DT)
				inside = inside and math.abs(one.X) <= limit + 0.02 and math.abs(one.Z) <= limit + 0.02
				if was and not one.Moving then
					stops += 1
				end
				was = one.Moving
			end
			check(inside, `{label} : reste dans la clôture`)
			check(fastest <= cfg.MaxSpeed * 1.05, `{label} : pas trop rapide ({fastest})`)
			check(stops >= 3, `{label} : s'arrête souvent ({stops})`)
			check(walked > 25, `{label} : se promène ({walked} studs)`)
		end
	end

	-- Une base améliorée est plus longue : ils vont jusqu'au fond, sans en sortir
	for index, level in levels do
		local long = { Half = half, Back = level.Depth - half }
		local one = body("Fox", 1, 0, 0)
		local limit, back = Roam.bounds(cfg, long, one.Reach)
		local deepest, inside = -math.huge, true
		for _ = 1, 4 * SECONDS / DT do
			Roam.step(cfg, deps.AnimalMoves.ById.Fox, one, { one }, long, gate, DT, rng)
			deepest = math.max(deepest, one.Z)
			inside = inside and math.abs(one.X) <= limit + 0.02 and one.Z >= -limit - 0.02 and one.Z <= back + 0.02
		end
		check(inside, `base {index} : reste dans la clôture`)
		check(deepest > back - 8, `base {index} : va jusqu'au fond ({deepest} sur {back})`)
	end

	-- Il arrive derrière le joueur, dehors et de côté : il entre par le portillon
	for _, x in { -15, 0, 15 } do
		local guest = body("Sheep", 1, x, -half - 8)
		local crossedAt = nil
		for _ = 1, 15 / DT do
			local before = guest.Z
			Roam.step(cfg, deps.AnimalMoves.ById.Sheep, guest, {}, yard, gate, DT, rng)
			if before < -half and guest.Z >= -half then
				crossedAt = guest.X
			end
		end
		check(crossedAt ~= nil and math.abs(crossedAt) <= gate / 2 + 1, `entre par le portillon (x = {crossedAt})`)
	end

	-- Une base pleine : ceux de même taille ne se rentrent pas dedans, sauf un court instant
	-- Hasard repris à zéro, comme pour les colosses : le résultat ne change pas à chaque animal ajouté au jeu
	if deps.reseed then
		deps.reseed()
	end
	local herd, moves = {}, {}
	for index, id in { "Sheep", "Pig", "Fox", "Bunny", "Sheep", "Pig", "Fox", "Meerkat" } do
		herd[index] = body(id, 1, (index % 4) * 9 - 13, if index > 4 then 9 else -9)
		moves[index] = deps.AnimalMoves.ById[id]
	end
	local close, seen = 0, 0
	local walked = table.create(#herd, 0)
	for _ = 1, SECONDS / DT do
		for index, one in herd do
			walked[index] += Roam.step(cfg, moves[index], one, herd, yard, gate, DT, rng)
		end
		for a = 1, #herd do
			for b = a + 1, #herd do
				seen += 1
				local gap = math.sqrt((herd[a].X - herd[b].X) ^ 2 + (herd[a].Z - herd[b].Z) ^ 2)
				if gap < (herd[a].Reach + herd[b].Reach) * cfg.Touch * 0.8 then
					close += 1
				end
			end
		end
	end
	check(close / seen < 0.01, `base pleine : ils s'évitent ({close / seen})`)
	for index, distance in walked do
		check(distance > 25, `base pleine : le n° {index} se promène quand même ({distance})`)
	end

	-- Rien que des colosses : ils se frôlent, mais aucun ne reste bloqué. Hasard repris à zéro : le résultat ne
	-- change pas à chaque animal ajouté au jeu (les boucles d'avant en tirent pour chacun)
	if deps.reseed then
		deps.reseed()
	end
	local giants, far = {}, table.create(8, 0)
	for index = 1, 8 do
		giants[index] = body(
			if index % 2 == 0 then "Elephant" else "Rhino",
			Rolls.SizeById.Colossal.Scale,
			index % 3 * 4 - 4,
			index - 4
		)
	end
	for _ = 1, SECONDS / DT do
		for index, one in giants do
			local id = if index % 2 == 0 then "Elephant" else "Rhino"
			local x, z = one.X, one.Z
			Roam.step(cfg, deps.AnimalMoves.ById[id], one, giants, yard, gate, DT, rng)
			far[index] += math.sqrt((one.X - x) ^ 2 + (one.Z - z) ^ 2)
		end
	end
	for index, distance in far do
		check(distance > 20, `que des colosses : le n° {index} se promène quand même ({distance})`)
	end

	deps.log(`RoamTest : {passed} OK, {failed} échec(s)`)
	return { passed = passed, failed = failed }
end

return RoamTest
