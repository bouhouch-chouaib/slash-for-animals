--!strict
-- Les petits monstres d'avant le boss (doc 14 §3) : des animaux électrisés. Module pur, sans require.
-- Un monstre suit des trajets décidés par le serveur et annoncés `Attacks.Lead` à l'avance : chacun le voit donc au même
-- endroit à la même heure du serveur, quel que soit son retard. Il approche, tourne autour de sa cible, puis s'annonce et
-- fonce tout droit ; la charge est une attaque comme les autres (BossMath, sorte « Charge »), jugée de la même façon.

export type Spot = { X: number, Z: number }
export type Leg = { At: number, Until: number, From: Spot, To: Spot, Dash: boolean? }
export type Mob = {
	Id: number,
	Look: number, -- son animal, dans Config/Boss.Wave.Looks
	Life: number, -- part de vie qui reste
	Legs: { Leg }, -- le premier : son arrivée, sur place
}
-- Un joueur, pour ceux qui cherchent une cible. FreeAt : pas d'autre charge sur lui avant cette heure
export type Target = { X: number, Z: number, FreeAt: number }
export type Charge = { StartAt: number, X: number, Z: number, Axis: Spot, Length: number, Target: number }

local BossWave = {}

local function apart(a: Spot, b: Spot): number
	return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
end

-- De `from` vers `to`, en longueur 1 ; vers le milieu de l'arène s'ils se touchent
local function way(from: Spot, to: Spot, cfg: any): Spot
	local distance = apart(from, to)
	if distance > 0.01 then
		return { X = (to.X - from.X) / distance, Z = (to.Z - from.Z) / distance }
	end
	local middle = { X = cfg.Arena.X, Z = cfg.Arena.Z }
	local out = apart(from, middle)
	return if out > 0.01 then way(from, middle, cfg) else { X = 0, Z = 1 }
end

-- Ramené dans l'arène
local function kept(at: Spot, cfg: any): Spot
	local room = cfg.Arena.Radius - cfg.Wave.Edge
	local middle = { X = cfg.Arena.X, Z = cfg.Arena.Z }
	local out = apart(at, middle)
	if out <= room then
		return at
	end
	return { X = middle.X + (at.X - middle.X) * room / out, Z = middle.Z + (at.Z - middle.Z) * room / out }
end

-- Distance jusqu'au cercle de rayon `room` en partant de `at` dans ce sens
local function roomAhead(at: Spot, axis: Spot, room: number, cfg: any): number
	local x, z = at.X - cfg.Arena.X, at.Z - cfg.Arena.Z
	local along = x * axis.X + z * axis.Z
	return math.sqrt(math.max(along ^ 2 - (x * x + z * z) + room ^ 2, 0)) - along
end

----------------------------------------------------------------------------------------------------
-- Combien, et combien de vie

function BossWave.count(players: number, cfg: any): number
	return cfg.Wave.PerPlayer * math.max(players, 1)
end

-- Combien à la fois
function BossWave.together(players: number, cfg: any): number
	return cfg.Wave.Together * math.max(players, 1)
end

-- Vie d'un monstre : tant de coups de la lame moyenne. `damages` : ce que fait un coup de chaque joueur
function BossWave.healthOf(damages: { number }, cfg: any): number
	local total = 0
	for _, damage in damages do
		total += damage
	end
	return cfg.Wave.Hits * total / math.max(#damages, 1)
end

----------------------------------------------------------------------------------------------------
-- Où il est

-- Sa place à cette heure, le sens où il regarde, et s'il fonce. Nil : pas encore arrivé
function BossWave.at(mob: Mob, time: number): (Spot?, Spot, boolean)
	local current: Leg? = nil
	local facing: Leg? = nil
	for _, leg in mob.Legs do
		if leg.At <= time then
			current = leg
		end
		-- Arrêté, il se tourne déjà vers là où il va partir : c'est son annonce
		if leg.Until > time and not facing and apart(leg.From, leg.To) > 0.01 then
			facing = leg
		elseif leg.Until <= time and apart(leg.From, leg.To) > 0.01 then
			facing = nil
		end
	end
	local first = mob.Legs[1]
	if not facing then
		for index = #mob.Legs, 1, -1 do
			if apart(mob.Legs[index].From, mob.Legs[index].To) > 0.01 then
				facing = mob.Legs[index]
				break
			end
		end
	end
	local axis: Spot = { X = 0, Z = 1 }
	if facing then
		local distance = apart(facing.From, facing.To)
		axis = { X = (facing.To.X - facing.From.X) / distance, Z = (facing.To.Z - facing.From.Z) / distance }
	end
	if not first or not current then
		return nil, axis, false
	end
	local u = math.clamp((time - current.At) / math.max(current.Until - current.At, 1e-3), 0, 1)
	return {
		X = current.From.X + (current.To.X - current.From.X) * u,
		Z = current.From.Z + (current.To.Z - current.From.Z) * u,
	},
		axis,
		current.Dash == true and u < 1
end

-- Celui que la lame touche : le plus proche à moins de `reach` de son bord, et le point touché
function BossWave.nearest(mobs: { Mob }, at: Spot, time: number, reach: number, cfg: any): (Mob?, Spot?)
	local best, touched, nearest = nil :: Mob?, nil :: Spot?, reach
	for _, mob in mobs do
		local spot = BossWave.at(mob, time)
		if spot then
			local distance = apart(at, spot)
			local gap = math.max(distance - cfg.Wave.Body, 0)
			if gap <= nearest then
				local axis = way(spot, at, cfg)
				local edge = math.min(cfg.Wave.Body, distance)
				best, nearest = mob, gap
				touched = { X = spot.X + axis.X * edge, Z = spot.Z + axis.Z * edge }
			end
		end
	end
	return best, touched
end

-- Oublie les trajets finis depuis longtemps, en gardant toujours le dernier
function BossWave.trim(mob: Mob, time: number, cfg: any)
	while #mob.Legs > 1 and mob.Legs[1].Until < time - cfg.Wave.Keep do
		table.remove(mob.Legs, 1)
	end
end

----------------------------------------------------------------------------------------------------
-- Ce qu'il fait

-- Il arrive au bord, loin des joueurs. `roll` : tirage entre 0 et 1
function BossWave.arrive(id: number, targets: { Target }, time: number, roll: () -> number, cfg: any): Mob
	local wave, arena = cfg.Wave, cfg.Arena
	local best: Spot, far = { X = arena.X, Z = arena.Z }, -1
	for _ = 1, wave.Tries do
		local angle = roll() * math.pi * 2
		local spot = { X = arena.X + math.cos(angle) * wave.Ring, Z = arena.Z + math.sin(angle) * wave.Ring }
		local nearest = math.huge
		for _, target in targets do
			nearest = math.min(nearest, apart(spot, target))
		end
		if nearest > far then
			best, far = spot, nearest
		end
		if nearest >= wave.Away then
			break
		end
	end
	local at = time + cfg.Attacks.Lead
	return {
		Id = id,
		Look = (id - 1) % #wave.Looks + 1,
		Life = 1,
		Legs = { { At = at, Until = at + wave.Land, From = best, To = best } },
	}
end

-- Son prochain trajet, s'il est temps de le décider ; avec sa charge, si c'en est une
function BossWave.think(
	mob: Mob,
	mobs: { Mob },
	targets: { Target },
	time: number,
	roll: () -> number,
	cfg: any
): (Leg?, Charge?)
	local wave, move = cfg.Wave, cfg.Charge
	local last = mob.Legs[#mob.Legs]
	local start = last.Until + (if last.Dash then wave.Tired else 0)
	if #targets == 0 or time < start - cfg.Attacks.Lead then
		return nil, nil
	end
	start = math.max(start, time + cfg.Attacks.Lead)
	local here = last.To
	local chosen, distance = 1, math.huge
	for index, target in targets do
		local gap = apart(here, target)
		if gap < distance then
			chosen, distance = index, gap
		end
	end
	local target = targets[chosen]

	-- Assez près : il s'arrête, s'annonce, et traverse sa cible tout droit
	if distance <= wave.From and time >= target.FreeAt then
		local axis = way(here, target, cfg)
		local length = math.min(move.Length, roomAhead(here, axis, cfg.Arena.Radius + move.Past, cfg))
		local run = math.min(length, roomAhead(here, axis, cfg.Arena.Radius - wave.Edge, cfg))
		if run > 1 then
			local at = start + move.Warn
			-- La bande va jusqu'au mur ; lui s'arrête avant
			local to = { X = here.X + axis.X * run, Z = here.Z + axis.Z * run }
			return { At = at - move.Run / 2, Until = at + move.Run / 2, From = here, To = to, Dash = true }, {
				StartAt = at,
				X = here.X + axis.X * length / 2,
				Z = here.Z + axis.Z * length / 2,
				Axis = axis,
				Length = length,
				Target = chosen,
			}
		end
	end

	-- Sinon il approche, ou tourne autour en attendant son tour
	-- Contre le mur, il se remet du côté du milieu pour reprendre son élan
	local middle = { X = cfg.Arena.X, Z = cfg.Arena.Z }
	local walled = apart(target, middle) > cfg.Arena.Radius - wave.Stop
	local out = way(target, if walled then middle else here, cfg)
	local near = distance <= wave.Stop + 2
	local turn = if near then wave.Turn * (if mob.Id % 2 == 0 then 1 else -1) else (roll() - 0.5) * wave.Turn
	local cos, sin = math.cos(turn), math.sin(turn)
	local goal = {
		X = target.X + (out.X * cos - out.Z * sin) * wave.Stop,
		Z = target.Z + (out.X * sin + out.Z * cos) * wave.Stop,
	}
	local step = math.min(apart(here, goal), wave.Speed * wave.Step)
	local toward = way(here, goal, cfg)
	local to = { X = here.X + toward.X * step, Z = here.Z + toward.Z * step }
	-- Pas l'un dans l'autre
	for _, other in mobs do
		if other ~= mob then
			local spot = other.Legs[#other.Legs].To
			local gap = apart(to, spot)
			if gap < wave.Apart then
				local off = way(spot, to, cfg)
				to = { X = to.X + off.X * (wave.Apart - gap), Z = to.Z + off.Z * (wave.Apart - gap) }
			end
		end
	end
	to = kept(to, cfg)
	return { At = start, Until = start + math.max(apart(here, to) / wave.Speed, wave.Least), From = here, To = to }, nil
end

return BossWave
