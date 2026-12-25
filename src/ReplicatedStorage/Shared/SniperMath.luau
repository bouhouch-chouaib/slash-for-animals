--!strict
-- Mode Sniper : calculs partagés entre le serveur (point de vue, limite de la Range) et le client
-- (trajectoire du saut, visée). Module pur : des nombres et des tables, pas de
-- Vector3, pour tourner aussi dans les tests en ligne de commande.
-- Repère du jeu : le couloir part vers -Z, son sol est à Y = 0.

local SniperMath = {}

export type Vec = { x: number, y: number, z: number }

-- Point de vue du mode concentration : `from` au début, `to` à la fin, `look` le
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
}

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
	-- Saut trop court pour prendre tout le recul : le joueur glisse moins et regarde moins loin, sinon il passerait
	-- au-dessus des seules portes à sa portée
	local share = back / cfg.Back
	local glide, ahead = cfg.GlideForward * share, cfg.LookAhead * share
	local from = vec(landing.x - dx * back, landing.y + cfg.Height, landing.z - dz * back)
	local to = vec(from.x + dx * glide, from.y - cfg.GlideDrop * share, from.z + dz * glide)
	local look = vec(landing.x + dx * ahead, landing.y, landing.z + dz * ahead)
	return { from = from, to = to, look = look }
end

-- De combien le joueur peut reculer pendant la visée (studs) : jusqu'à l'entrée du couloir. `eye` : distance de son
-- point de vue
function SniperMath.rewindRoom(eye: number, cfg: { MinEye: number }): number
	return math.max(eye - cfg.MinEye, 0)
end

-- Recul demandé par le client, ramené à ce qui est permis ; 0 si ce n'est pas un vrai nombre
function SniperMath.rewindBy(asked: any, room: number): number
	if type(asked) ~= "number" or asked ~= asked then
		return 0
	end
	return math.clamp(asked, 0, room)
end

-- Position de l'œil pendant la visée (alpha de 0 à 1)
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
