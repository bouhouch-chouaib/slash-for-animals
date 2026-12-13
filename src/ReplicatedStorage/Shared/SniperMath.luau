--!strict
-- Mode Sniper : calculs partagés entre le serveur (où poser les 7 animaux) et le client
-- (trajectoire du saut, point de vue, visée). Module pur : des nombres et des tables, pas de
-- Vector3, pour tourner aussi dans les tests en ligne de commande.
-- Repère du jeu : le couloir part vers -Z, son sol est à Y = 0.

local SniperMath = {}

export type Vec = { x: number, y: number, z: number }

-- Point de vue du mode concentration : `from` au début du ralenti, `to` à la fin, `look` le
-- point regardé. Le serveur le calcule et l'envoie tel quel au client.
export type View = { from: Vec, to: Vec, look: Vec }

export type FocusConfig = {
	Back: number,
	Height: number,
	MinAdvance: number,
	GlideForward: number,
	GlideDrop: number,
	LookAhead: number,
	Fov: number,
	SafeAspect: number,
	SafeX: number,
	SafeTop: number,
	SafeBottom: number,
}

export type ScatterConfig = {
	MinRadius: number,
	MaxRadius: number,
	MinSpacing: number,
	ScreenGapX: number,
	ScreenGapY: number,
	Tries: number,
}

export type Bounds = { minX: number, maxX: number, minZ: number, maxZ: number }

local function vec(x: number, y: number, z: number): Vec
	return { x = x, y = y, z = z }
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Direction horizontale (unitaire) de `a` vers `b` ; vers le couloir si les points se confondent
local function heading(a: Vec, b: Vec): (number, number, number)
	local dx, dz = b.x - a.x, b.z - a.z
	local length = math.sqrt(dx * dx + dz * dz)
	if length < 1e-6 then
		return 0, -1, 0
	end
	return dx / length, dz / length, length
end

-- Où se trouve le joueur pendant la concentration : en arrière et au-dessus du point d'arrivée,
-- sur la ligne qui vient de la bande de lancement.
function SniperMath.focus(start: Vec, landing: Vec, cfg: FocusConfig): View
	local dx, dz, length = heading(start, landing)
	local back = math.min(cfg.Back, math.max(length - cfg.MinAdvance, 0))
	local from = vec(landing.x - dx * back, landing.y + cfg.Height, landing.z - dz * back)
	local to = vec(from.x + dx * cfg.GlideForward, from.y - cfg.GlideDrop, from.z + dz * cfg.GlideForward)
	local look = vec(landing.x + dx * cfg.LookAhead, landing.y, landing.z + dz * cfg.LookAhead)
	return { from = from, to = to, look = look }
end

-- Position de l'œil pendant le ralenti (alpha de 0 à 1)
function SniperMath.glide(view: View, alpha: number): Vec
	local a = math.clamp(alpha, 0, 1)
	return vec(lerp(view.from.x, view.to.x, a), lerp(view.from.y, view.to.y, a), lerp(view.from.z, view.to.z, a))
end

export type LaunchForce = { Forward: number, Up: number, MaxShare: number, EaseIn: number, EaseOut: number }

-- Saut de la bande jusqu'au point de concentration, `t` secondes après le départ : d'abord une
-- poussée en diagonale de `burstSeconds`, puis l'accélération vers `apex`, atteint à `seconds`.
function SniperMath.launch(
	start: Vec,
	apex: Vec,
	t: number,
	seconds: number,
	burstSeconds: number,
	force: LaunchForce
): Vec
	local dx, dz, length = heading(start, apex)
	local forward = math.min(force.Forward, length * force.MaxShare)
	local push = 1 - (1 - math.clamp(t / burstSeconds, 0, 1)) ^ 3
	local s = math.clamp(t / seconds, 0, 1)
	local travel = 1 - (1 - s ^ force.EaseIn) ^ force.EaseOut
	return vec(
		lerp(start.x + dx * forward * push, apex.x, travel),
		lerp(start.y + force.Up * push, apex.y, travel),
		lerp(start.z + dz * forward * push, apex.z, travel)
	)
end

-- Projette un point sur l'écran d'une caméra placée en `eye` qui regarde `look` (haut = +Y).
-- Retourne x et y entre -1 et 1 (bords de l'écran, y vers le haut) et la profondeur en studs.
function SniperMath.project(
	point: Vec,
	eye: Vec,
	look: Vec,
	fovDegrees: number,
	aspect: number
): (number, number, number)
	local fx, fy, fz = look.x - eye.x, look.y - eye.y, look.z - eye.z
	local fl = math.sqrt(fx * fx + fy * fy + fz * fz)
	fx, fy, fz = fx / fl, fy / fl, fz / fl
	-- droite = avant × haut du monde ; haut = droite × avant
	local rx, ry, rz = -fz, 0, fx
	local rl = math.sqrt(rx * rx + rz * rz)
	rx, rz = rx / rl, rz / rl
	local ux, uy, uz = ry * fz - rz * fy, rz * fx - rx * fz, rx * fy - ry * fx
	local px, py, pz = point.x - eye.x, point.y - eye.y, point.z - eye.z
	local depth = px * fx + py * fy + pz * fz
	if depth <= 1e-6 then
		return math.huge, math.huge, depth
	end
	local half = math.tan(math.rad(fovDegrees) / 2)
	local sx = (px * rx + py * ry + pz * rz) / (depth * half * aspect)
	local sy = (px * ux + py * uy + pz * uz) / (depth * half)
	return sx, sy, depth
end

-- Ce point reste-t-il à l'écran, dans la zone utile, du début à la fin du ralenti ?
function SniperMath.inView(point: Vec, view: View, cfg: FocusConfig): boolean
	for _, eye in { view.from, view.to } do
		local sx, sy, depth = SniperMath.project(point, eye, view.look, cfg.Fov, cfg.SafeAspect)
		if depth <= 0 or math.abs(sx) > cfg.SafeX or sy > cfg.SafeTop or sy < -cfg.SafeBottom then
			return false
		end
	end
	return true
end

-- Places des animaux autour du point d'arrivée : dans l'anneau MinRadius–MaxRadius, dans les
-- limites du couloir et du biome, visibles du point de vue, et pas collés les uns aux autres.
-- Si une place ne se trouve pas, les règles s'assouplissent (écart, puis anneau) : il y a
-- toujours `count` animaux, toujours dans les limites et toujours visibles.
function SniperMath.scatter(
	landing: Vec,
	view: View,
	count: number,
	cfg: ScatterConfig,
	focus: FocusConfig,
	bounds: Bounds,
	rng: () -> number
): { Vec }
	local places: { Vec } = {}
	local screen: { { x: number, y: number } } = {} -- les mêmes places, vues à l'écran

	-- Position à l'écran au début du ralenti, en demi-hauteurs d'écran (pareil sur tous les écrans)
	local function onScreen(x: number, z: number): (number, number)
		local sx, sy = SniperMath.project(vec(x, landing.y, z), view.from, view.look, focus.Fov, focus.SafeAspect)
		return sx * focus.SafeAspect, sy
	end

	-- Ni trop près au sol, ni l'un sur l'autre à l'écran (les étiquettes se liraient mal)
	local function spaced(x: number, z: number, keep: number): boolean
		local spacing = cfg.MinSpacing * keep
		local hx, hy = onScreen(x, z)
		for index, other in places do
			local dx, dz = other.x - x, other.z - z
			if dx * dx + dz * dz < spacing * spacing then
				return false
			end
			local seen = screen[index]
			if math.abs(seen.x - hx) < cfg.ScreenGapX * keep and math.abs(seen.y - hy) < cfg.ScreenGapY * keep then
				return false
			end
		end
		return true
	end

	local function add(x: number, z: number)
		local hx, hy = onScreen(x, z)
		table.insert(places, vec(x, landing.y, z))
		table.insert(screen, { x = hx, y = hy })
	end

	-- Passes de plus en plus souples : { part de l'écart gardée, rayon minimal, rayon maximal }
	local passes = {
		{ 1, cfg.MinRadius, cfg.MaxRadius },
		{ 0.5, cfg.MinRadius, cfg.MaxRadius },
		{ 0.5, 0, cfg.MaxRadius * 1.5 },
		{ 0.25, 0, cfg.MaxRadius * 2.5 },
	}
	for _ = 1, count do
		local placed = false
		for _, pass in passes do
			for _ = 1, cfg.Tries do
				local angle = rng() * math.pi * 2
				-- Racine : densité uniforme sur la surface de l'anneau
				local radius = math.sqrt(lerp(pass[2] * pass[2], pass[3] * pass[3], rng()))
				local x = landing.x + math.cos(angle) * radius
				local z = landing.z + math.sin(angle) * radius
				if
					x >= bounds.minX
					and x <= bounds.maxX
					and z >= bounds.minZ
					and z <= bounds.maxZ
					and spaced(x, z, pass[1])
					and SniperMath.inView(vec(x, landing.y, z), view, focus)
				then
					add(x, z)
					placed = true
					break
				end
			end
			if placed then
				break
			end
		end
		if not placed then
			-- Dernier recours (jamais vu en test) : sur le point regardé, ramené dans les limites
			add(math.clamp(view.look.x, bounds.minX, bounds.maxX), math.clamp(view.look.z, bounds.minZ, bounds.maxZ))
		end
	end
	return places
end

-- Tire `count` animaux indépendants avec `draw` ; si aucun n'a un rang ≤ `maxRank`, l'un d'eux
-- (au hasard) est remplacé par un tirage `drawLow`, limité à ces rangs.
function SniperMath.drawSet<T>(
	count: number,
	maxRank: number,
	rankOf: (T) -> number,
	draw: () -> T,
	drawLow: () -> T,
	rng: () -> number
): { T }
	local set: { T } = {}
	local hasLow = false
	for index = 1, count do
		set[index] = draw()
		if rankOf(set[index]) <= maxRank then
			hasLow = true
		end
	end
	if not hasLow and count > 0 then
		set[math.clamp(math.floor(rng() * count) + 1, 1, count)] = drawLow()
	end
	return set
end

-- Visée : parmi des cibles à l'écran ({ x, y, radius } en px), celle que désigne le pointeur.
-- Une cible compte si le pointeur est dans son rayon ou à moins de `assistPx` de son centre
-- (aimant, 0 sur PC). La plus proche du pointeur gagne.
function SniperMath.pick(
	pointerX: number,
	pointerY: number,
	targets: { { x: number, y: number, radius: number } },
	assistPx: number
): number?
	local best: number? = nil
	local bestDistance = math.huge
	for index, target in targets do
		local dx, dy = target.x - pointerX, target.y - pointerY
		local distance = math.sqrt(dx * dx + dy * dy)
		if distance <= math.max(target.radius, assistPx) and distance < bestDistance then
			best = index
			bestDistance = distance
		end
	end
	return best
end

-- Rayon à l'écran (px) d'un objet de `studs` de rayon, vu à `depth` studs
function SniperMath.screenRadius(studs: number, depth: number, fovDegrees: number, viewportHeight: number): number
	return studs * viewportHeight / (2 * math.max(depth, 0.1) * math.tan(math.rad(fovDegrees) / 2))
end

return SniperMath
