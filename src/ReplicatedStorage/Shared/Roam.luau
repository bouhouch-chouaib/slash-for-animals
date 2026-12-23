--!strict
-- Vie d'un animal dans la base (Config/Plot.Roam) : il choisit un endroit, y va à son allure (Config/AnimalMoves),
-- s'arrête, repart. Aucun emplacement : il va où il veut dans la clôture, contourne ceux de sa taille, et les
-- petits passent sous les grands. Module pur (des nombres), testé hors de Studio (RoamTest).
-- Repère du plot : x en travers, z vers le fond (-z = portillon), 0 au centre. `Angle` 0 = regard vers +z.

export type Rng = () -> number
export type Config = {
	Margin: number,
	MinRoom: number,
	Leap: number,
	Pace: number,
	MaxSpeed: number,
	EnterSpeed: number,
	Stop: { number },
	StopMult: number,
	TurnDegrees: number,
	Accel: number,
	Tries: number,
	Touch: number,
	Crowd: number,
	Under: number,
	TripSeconds: number,
	Patience: number,
}
export type Move = {
	Speed: number,
	Stop: { number }?,
	Dash: { Chance: number, Mult: number }?,
	Hop: { Every: number, Rest: number }?,
}
export type Body = {
	X: number,
	Z: number,
	Angle: number,
	Height: number,
	Reach: number, -- demi-longueur : tout l'animal reste dans la clôture
	Stride: number, -- studs parcourus par cycle de marche
	Moving: boolean,
	GoalX: number,
	GoalZ: number,
	Left: number, -- fin de l'arrêt ou du trajet
	Speed: number,
	Wanted: number,
	Travel: number, -- chemin parcouru (rythme des bonds)
	Rest: number,
	Blocked: number, -- fois de suite où quelqu'un lui a barré la route
}

-- Emprise de la base (Shared/PlotMath.yard) : -Half à Half en x, -Half à Back en z
export type Yard = { Half: number, Back: number }

local Roam = {}

-- Jusqu'où son centre peut aller, dans chaque sens. Un colosse garde de quoi marcher : il dépasse alors un peu
-- au-dessus de la clôture
function Roam.limit(cfg: Config, half: number, reach: number): number
	return math.max(half - cfg.Margin - reach, cfg.MinRoom)
end

-- Jusqu'où son centre peut aller dans cette base : de chaque côté et vers le portillon, puis vers le fond
function Roam.bounds(cfg: Config, yard: Yard, reach: number): (number, number)
	local limit = Roam.limit(cfg, yard.Half, reach)
	return limit, math.max(yard.Back - cfg.Margin - reach, limit)
end

function Roam.new(x: number, z: number, angle: number, height: number, reach: number, stride: number, rng: Rng): Body
	return {
		X = x,
		Z = z,
		Angle = angle,
		Height = height,
		Reach = reach,
		Stride = stride,
		Moving = false,
		GoalX = x,
		GoalZ = z,
		Left = rng() * 2, -- ils ne partent pas tous ensemble
		Speed = 0,
		Wanted = 0,
		Travel = 0,
		Rest = 0,
		Blocked = 0,
	}
end

-- Deux animaux se gênent s'ils ont à peu près la même taille ; sinon le petit passe dessous. Jamais plus que
-- cette part de `limit` : deux colosses ensemble n'ont pas la place de s'éviter, ils se frôlent au lieu de se bloquer
local function touch(cfg: Config, a: Body, b: Body, limit: number): number
	local tall, small = math.max(a.Height, b.Height), math.min(a.Height, b.Height)
	return if tall > small * cfg.Under then 0 else math.min((a.Reach + b.Reach) * cfg.Touch, limit * cfg.Crowd)
end

local function distance(ax: number, az: number, bx: number, bz: number): number
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

-- Distance d'un point au trajet (ax, az) → (bx, bz)
local function fromPath(x: number, z: number, ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	local length = dx * dx + dz * dz
	local along = if length > 1e-6 then math.clamp(((x - ax) * dx + (z - az) * dz) / length, 0, 1) else 0
	return distance(x, z, ax + dx * along, az + dz * along)
end

-- Choisit où aller : parmi quelques endroits au hasard, le plus dégagé
local function depart(cfg: Config, move: Move, body: Body, others: { Body }, limit: number, back: number, rng: Rng)
	local best = -math.huge
	for _ = 1, cfg.Tries do
		local x, z = (rng() * 2 - 1) * limit, rng() * (limit + back) - limit
		local room = limit
		local crossed = 0 -- animaux en travers du chemin
		for _, other in others do
			if other ~= body then
				local need = touch(cfg, body, other, limit)
				if need > 0 then
					room = math.min(room, distance(x, z, other.X, other.Z) - need)
					room = math.min(room, distance(x, z, other.GoalX, other.GoalZ) - need)
					local now = distance(body.X, body.Z, other.X, other.Z)
					if fromPath(other.X, other.Z, body.X, body.Z, x, z) < math.min(need, now - 0.01) then
						crossed += 1
					end
				end
			end
		end
		local score = math.min(room, limit / 2)
			+ (rng() + 0.5) * math.min(distance(x, z, body.X, body.Z), limit)
			- crossed * limit
		if score > best then
			best = score
			body.GoalX, body.GoalZ = x, z
		end
	end
	local dash = move.Dash
	local speed = move.Speed * cfg.Pace * (if dash and rng() < dash.Chance then dash.Mult else 1)
	body.Wanted = math.min(speed, cfg.MaxSpeed)
	body.Moving = true
	body.Left = cfg.TripSeconds
end

local function halt(cfg: Config, move: Move, body: Body, rng: Rng)
	local stop = move.Stop or cfg.Stop
	body.Moving = false
	body.Speed = 0
	body.Left = (stop[1] + (stop[2] - stop[1]) * rng()) * cfg.StopMult
end

-- Avance de `dt` ; rend la distance à donner à son animation de marche (0 = il est arrêté)
function Roam.step(
	cfg: Config,
	move: Move,
	body: Body,
	others: { Body },
	yard: Yard,
	gate: number,
	dt: number,
	rng: Rng
): number
	local half = yard.Half
	local limit, back = Roam.bounds(cfg, yard, body.Reach)
	local entering = math.abs(body.X) > limit + 0.01 or body.Z < -limit - 0.01 or body.Z > back + 0.01
	if entering then
		-- Il arrive derrière le joueur : il entre d'un bon pas, sans s'arrêter en chemin
		if not body.Moving then
			depart(cfg, move, body, others, limit, back, rng)
		end
		body.Wanted = cfg.EnterSpeed
		body.Left = cfg.TripSeconds
	end
	if not body.Moving then
		body.Left -= dt
		if body.Left > 0 then
			return 0
		end
		depart(cfg, move, body, others, limit, back, rng)
	end
	if body.Rest > 0 then
		body.Rest -= dt
		return 0
	end

	local goalX, goalZ = body.GoalX, body.GoalZ
	if entering and body.Z < -half and math.abs(body.X) > gate / 2 then
		goalX, goalZ = 0, -half -- dehors et de côté : il passe par le portillon
	end
	local dx, dz = goalX - body.X, goalZ - body.Z
	local far = math.sqrt(dx * dx + dz * dz)

	-- Il se tourne vers là où il va ; un géant tourne plus lentement
	local turn = 0
	if far > 0.05 then
		local gap = (math.atan2(dx, dz) - body.Angle + math.pi) % (2 * math.pi) - math.pi
		local most = math.rad(cfg.TurnDegrees) * math.clamp(math.sqrt(6 / body.Height), 0.4, 1.2) * dt
		turn = math.clamp(gap, -most, most)
		body.Angle = (body.Angle + turn) % (2 * math.pi)
		-- Encore de travers : il ralentit, jusqu'à tourner sur place
		body.Speed += (body.Wanted * math.clamp(1.2 - math.abs(gap), 0, 1) - body.Speed) * (1 - math.exp(
			-cfg.Accel * dt
		))
	end

	local hop = move.Hop
	-- Un sauteur géant raccourcit ses bonds : en entier, un seul traverserait la base
	local fullLeap = if hop then body.Stride * hop.Every else 0
	local leap = math.min(fullLeap, limit * cfg.Leap)
	-- Un sauteur finit toujours son bond, même un peu au-delà
	local moved = if hop then body.Speed * dt else math.min(body.Speed * dt, far)
	local near = math.max(0.6, leap * 0.6)
	local landed = true
	if hop and leap > 0 then
		landed = false
		local nextLanding = (math.floor(body.Travel / leap + 1e-6) + 1) * leap
		if body.Travel + moved >= nextLanding then
			moved = nextLanding - body.Travel
			body.Rest = hop.Rest
			landed = true
		end
	end

	local x, z = body.X + math.sin(body.Angle) * moved, body.Z + math.cos(body.Angle) * moved
	if not entering then
		x, z = math.clamp(x, -limit, limit), math.clamp(z, -limit, back)
	end
	if not entering and body.Blocked < cfg.Patience then
		for _, other in others do
			if other ~= body then
				local after = distance(x, z, other.X, other.Z)
				if
					after < touch(cfg, body, other, limit)
					and after < distance(body.X, body.Z, other.X, other.Z) - 1e-6
				then
					-- Quelqu'un barre la route : il s'arrête un instant, puis va ailleurs
					halt(cfg, move, body, rng)
					body.Left *= 0.3
					body.Blocked += 1
					return 0
				end
			end
		end
	end
	body.X, body.Z = x, z
	body.Travel += moved
	body.Left -= dt

	if (distance(x, z, body.GoalX, body.GoalZ) < near or body.Left <= 0) and landed then
		body.Blocked = 0
		halt(cfg, move, body, rng)
	end
	-- Il piétine en tournant sur place (pas les sauteurs : leurs bonds suivent le chemin parcouru)
	-- Un bond raccourci joue quand même son animation en entier
	if hop then
		return if leap > 0 then moved * fullLeap / leap else moved
	end
	return math.max(moved, math.abs(turn) * body.Reach * 0.5)
end

return Roam
