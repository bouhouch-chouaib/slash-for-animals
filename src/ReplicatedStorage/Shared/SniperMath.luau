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
	SafeHead: number,
}

export type ScatterConfig = {
	MinRadius: number,
	MaxRadius: number,
	MinSpacing: number,
	ScreenGapX: number,
	ScreenGapY: number,
	BodyGap: number,
	HideShare: number,
	Tries: number,
	Restarts: number,
}

-- Gabarit d'un animal : demi-longueur et hauteur (studs)
export type Body = { Radius: number, Height: number }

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

-- Un animal posé là reste-t-il à l'écran, des pieds (zone utile) à la tête, du début à la fin du ralenti ?
function SniperMath.inView(point: Vec, view: View, cfg: FocusConfig, height: number?): boolean
	for _, eye in { view.from, view.to } do
		local _, top = SniperMath.project(vec(point.x, point.y + (height or 0), point.z), eye, view.look, cfg.Fov, 1)
		if top > cfg.SafeHead then
			return false
		end
		local sx, sy, depth = SniperMath.project(point, eye, view.look, cfg.Fov, cfg.SafeAspect)
		if depth <= 0 or math.abs(sx) > cfg.SafeX or sy > cfg.SafeTop or sy < -cfg.SafeBottom then
			return false
		end
	end
	return true
end

-- Places des animaux autour du point d'arrivée : dans l'anneau MinRadius–MaxRadius, dans les
-- limites du couloir et du biome, visibles du point de vue, et pas collés les uns aux autres.
-- `bodies` : gabarit de chaque animal ; les plus gros sont placés d'abord, et personne n'en cache un autre.
-- Si une place ne se trouve pas, les règles s'assouplissent (écart, puis anneau) mais personne ne se cache : il y a
-- toujours `count` animaux, toujours dans les limites et toujours visibles.
function SniperMath.scatter(
	landing: Vec,
	view: View,
	count: number,
	cfg: ScatterConfig,
	focus: FocusConfig,
	bounds: Bounds,
	rng: () -> number,
	bodies: { Body }?
): { Vec }
	-- Places déjà prises : au sol, et à l'écran (pieds, tête, demi-largeur ; `top` : mesuré à hauteur de tête, qui
	-- n'est pas au-dessus des pieds quand on regarde d'en haut)
	type Spot = {
		x: number,
		z: number,
		radius: number,
		sx: number,
		foot: number,
		head: number,
		wide: number,
		topX: number,
		topWide: number,
		topDepth: number,
	}
	local spots: { Spot } = {}
	local places: { Vec } = {}

	-- Vu au début du ralenti, en demi-hauteurs d'écran (pareil sur tous les écrans)
	local function seen(x: number, z: number, body: Body): Spot
		local sx, foot, depth =
			SniperMath.project(vec(x, landing.y, z), view.from, view.look, focus.Fov, focus.SafeAspect)
		local topX, head, topDepth =
			SniperMath.project(vec(x, landing.y + body.Height, z), view.from, view.look, focus.Fov, focus.SafeAspect)
		return {
			x = x,
			z = z,
			radius = body.Radius,
			sx = sx * focus.SafeAspect,
			foot = foot,
			head = head,
			wide = body.Radius / (math.max(depth, 0.1) * math.tan(math.rad(focus.Fov) / 2)),
			topX = topX * focus.SafeAspect,
			topWide = body.Radius / (math.max(topDepth, 0.1) * math.tan(math.rad(focus.Fov) / 2)),
			topDepth = topDepth,
		}
	end

	-- L'un des deux est-il derrière l'autre, sans que sa tête dépasse ?
	local function hides(spot: Spot): boolean
		for _, other in spots do
			local front, back = spot, other
			if other.topDepth < spot.topDepth then
				front, back = other, spot
			end
			if
				math.abs(other.topX - spot.topX) < math.max(other.topWide, spot.topWide) * cfg.HideShare
				and back.head - front.head < cfg.ScreenGapY
			then
				return true
			end
		end
		return false
	end

	-- Ni trop près au sol, ni l'un sur l'autre à l'écran : les étiquettes (au-dessus des têtes) se liraient mal,
	-- et un gros cacherait un petit
	local function spaced(spot: Spot, keep: number): boolean
		for _, other in spots do
			local dx, dz = other.x - spot.x, other.z - spot.z
			local spacing = math.max(cfg.MinSpacing, spot.radius + other.radius) * keep
			if dx * dx + dz * dz < spacing * spacing then
				return false
			end
			local across = math.abs(other.sx - spot.sx)
			if across < cfg.ScreenGapX * keep and math.abs(other.head - spot.head) < cfg.ScreenGapY * keep then
				return false
			end
			local covered = math.min(other.head, spot.head) - math.max(other.foot, spot.foot)
			local smallest = math.min(other.head - other.foot, spot.head - spot.foot)
			if across < (other.wide + spot.wide) * cfg.BodyGap * keep and covered > smallest * (1 - 0.7 * keep) then
				return false
			end
		end
		return true
	end

	local function add(index: number, spot: Spot)
		places[index] = vec(spot.x, landing.y, spot.z)
		table.insert(spots, spot)
	end

	local order = table.create(count, 0)
	for index = 1, count do
		order[index] = index
	end
	local function bodyOf(index: number): Body
		return if bodies and bodies[index] then bodies[index] else { Radius = 0, Height = 0 }
	end
	table.sort(order, function(a, b)
		local ra, rb = bodyOf(a).Radius * bodyOf(a).Height, bodyOf(b).Radius * bodyOf(b).Height
		return if ra == rb then a < b else ra > rb
	end)

	-- Passes de plus en plus souples : { part de l'écart gardée, rayon minimal, rayon maximal }. Les premières restent
	-- dans l'anneau ; personne ne se cache, sauf dans la dernière (jamais vue en test)
	local passes = {
		{ 1, cfg.MinRadius, cfg.MaxRadius },
		{ 0.75, cfg.MinRadius, cfg.MaxRadius },
		{ 0.5, cfg.MinRadius, cfg.MaxRadius },
		{ 0.25, cfg.MinRadius, cfg.MaxRadius },
		{ 0.5, 0, cfg.MaxRadius * 1.5 },
		{ 0.25, 0, cfg.MaxRadius * 2.5 },
		{ 0.25, 0, cfg.MaxRadius * 2.5 },
	}
	local inRing = 4

	-- Cherche une place pour un animal, avec les `last` premières passes
	local function find(body: Body, last: number): Spot?
		for step = 1, last do
			local pass = passes[step]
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
					and SniperMath.inView(vec(x, landing.y, z), view, focus, body.Height)
				then
					local spot = seen(x, z, body)
					if spaced(spot, pass[1]) and (step == #passes or not hides(spot)) then
						return spot
					end
				end
			end
		end
		return nil
	end

	-- Les premiers placés peuvent bloquer les suivants : on recommence alors toute la disposition. Seul le dernier
	-- essai a droit aux passes qui sortent de l'anneau
	for attempt = 1, cfg.Restarts do
		table.clear(spots)
		table.clear(places)
		local final = attempt == cfg.Restarts
		local complete = true
		for _, index in order do
			local body = bodyOf(index)
			local spot = find(body, if final then #passes else inRing)
			if not spot then
				if not final then
					complete = false
					break
				end
				-- Dernier recours (jamais vu en test) : sur le point regardé, ramené dans les limites
				local x = math.clamp(view.look.x, bounds.minX, bounds.maxX)
				local z = math.clamp(view.look.z, bounds.minZ, bounds.maxZ)
				spot = seen(x, z, body)
			end
			add(index, spot :: Spot)
		end
		if complete then
			break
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
