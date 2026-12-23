--!strict
-- Traversée du couloir par un animal, d'une porte à celle d'en face (Config/AnimalMoves) : le trajet, puis où il
-- en est à chaque instant (allure, arrêts, pointes de vitesse, bonds). Module pur : des nombres, pas de Vector3,
-- testé hors de Studio (CrossingTest). Repère : x en travers du couloir, z le long.

export type Range = { number }
export type Move = {
	Speed: number,
	Path: string,
	Amp: number?,
	Turns: number?,
	Go: Range?,
	Stop: Range?,
	Dash: { Chance: number, Mult: number }?,
	Hop: { Every: number, Rest: number }?,
	Drift: number?,
}
export type Rng = () -> number

export type Path = { X: { number }, Z: { number }, At: { number }, Length: number }

export type Walker = {
	Distance: number, -- chemin parcouru sur le trajet
	Stopped: boolean,
	-- Avance de `dt` ; rend la distance parcourue
	Step: (self: Walker, dt: number) -> number,
}

local SAMPLES = 120 -- points du trajet
local TAU = math.pi * 2

local Crossing = {}

function Crossing.between(range: Range, rng: Rng): number
	return range[1] + (range[2] - range[1]) * rng()
end

-- Écart de côté le plus grand pour cet animal : jamais jusque devant la porte d'à côté (à `spacing`), trajet compris
function Crossing.drift(move: Move, most: number, spacing: number): number
	local wide = if move.Path == "Loop" then 0 else move.Amp or 0
	return math.min(move.Drift or most, math.max(spacing / 2 - wide - 0.2, 0))
end

local function smooth(a: number): number
	local t = math.clamp(a, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Triangle adouci, entre -1 et 1, de période 1
local function zigzag(u: number): number
	local s = math.sin(u * TAU)
	return math.asin(s * 0.97) / math.asin(0.97)
end

-- Trajet de (x0, z0) à (x1, z1). `clear` : part du début et de la fin où il reste tout droit (la porte).
-- `shift` : entre les deux, il passe à cette distance de la ligne droite (d'un côté ou de l'autre).
function Crossing.path(
	move: Move,
	x0: number,
	z0: number,
	x1: number,
	z1: number,
	clear: number,
	shift: number,
	rng: Rng
): Path
	local dx, dz = x1 - x0, z1 - z0
	local straight = math.sqrt(dx * dx + dz * dz)
	local ax, az = dx / straight, dz / straight -- vers l'avant
	local sx, sz = -az, ax -- sur le côté
	-- Le tour se fait du côté opposé à `shift` : il reste devant sa porte
	local flip = if move.Path == "Loop" then shift > 0 else rng() < 0.5
	local amp = (move.Amp or 0) * (if flip then -1 else 1)
	local turns = move.Turns or 1
	local xs, zs, at = {}, {}, {}

	local function add(forward: number, side: number)
		local x, z = x0 + ax * forward + sx * side, z0 + az * forward + sz * side
		local count = #xs
		local length = 0
		if count > 0 then
			length = at[count] + math.sqrt((x - xs[count]) ^ 2 + (z - zs[count]) ^ 2)
		end
		xs[count + 1], zs[count + 1], at[count + 1] = x, z, length
	end

	-- 0 aux portes, 1 entre les deux
	local function opening(u: number): number
		return smooth(u / clear - 0.5) * smooth((1 - u) / clear - 0.5)
	end

	if move.Path == "Loop" and amp ~= 0 then
		-- Tout droit, un tour complet au milieu, puis tout droit
		local middle = straight / 2
		local half = SAMPLES // 4
		for i = 0, half - 1 do
			add(i / half * middle, shift * opening(i / half / 2))
		end
		for i = 0, SAMPLES do
			local angle = i / SAMPLES * TAU
			add(middle + math.abs(amp) * math.sin(angle), shift + amp * (1 - math.cos(angle)))
		end
		for i = 1, half do
			add(middle + i / half * middle, shift * opening(0.5 + i / half / 2))
		end
	else
		for i = 0, SAMPLES do
			local u = i / SAMPLES
			local side = 0
			if move.Path == "Arc" then
				side = amp * math.sin(u * math.pi)
			elseif move.Path == "Wave" then
				side = amp * math.sin(u * turns * TAU)
			elseif move.Path == "Zigzag" then
				side = amp * zigzag(u * turns)
			end
			add(u * straight, (shift + side) * opening(u))
		end
	end
	return { X = xs, Z = zs, At = at, Length = at[#at] }
end

-- Point et direction (unitaire) à cette distance du départ
function Crossing.at(path: Path, distance: number): (number, number, number, number)
	local at = path.At
	local low, high = 1, #at
	while high - low > 1 do
		local middle = (low + high) // 2
		if at[middle] <= distance then
			low = middle
		else
			high = middle
		end
	end
	local span = at[high] - at[low]
	local hx, hz = (path.X[high] - path.X[low]) / span, (path.Z[high] - path.Z[low]) / span
	local beyond = distance - at[low] -- avant le début ou après la fin : tout droit
	return path.X[low] + hx * beyond, path.Z[low] + hz * beyond, hx, hz
end

-- Fait avancer un animal sur un trajet. `stride` : studs parcourus par cycle de son animation (pour que ses
-- bonds tombent avec elle). `clear` : part du trajet, à chaque bout, sans arrêt.
function Crossing.walker(move: Move, path: Path, stride: number, accel: number, clear: number, rng: Rng): Walker
	local walker = { Distance = 0, Stopped = false } :: Walker
	local go, stop, dash, hop = move.Go, move.Stop, move.Dash, move.Hop
	local speed = move.Speed -- allure du moment
	local wanted = move.Speed
	local left = if go then Crossing.between(go, rng) else math.huge -- fin de l'allure ou de l'arrêt
	local rest = 0 -- au sol entre deux bonds
	local leap = if hop then stride * hop.Every else 0

	function walker:Step(dt: number): number
		if rest > 0 then
			rest -= dt
			self.Stopped = rest > 0
			return 0
		end
		left -= dt
		if self.Stopped and left <= 0 or left <= 0 and not stop then
			-- Il repart, parfois à toute vitesse
			self.Stopped = false
			wanted = move.Speed * (if dash and rng() < dash.Chance then dash.Mult else 1)
			left = if go then Crossing.between(go, rng) else math.huge
		elseif left <= 0 and go and stop then
			local part = self.Distance / path.Length
			if part > clear and part < 1 - clear then
				self.Stopped = true
				speed = 0
				left = Crossing.between(stop, rng)
			else
				left = 0.2 -- dans la porte : il s'arrêtera plus loin
			end
		end
		if self.Stopped then
			return 0
		end
		speed += (wanted - speed) * (1 - math.exp(-accel * dt))
		local moved = speed * dt
		if hop and leap > 0 then
			-- Fin d'un bond : il se pose juste sur la fin du cycle
			local nextLanding = (math.floor(self.Distance / leap + 1e-6) + 1) * leap
			if self.Distance + moved >= nextLanding then
				moved = nextLanding - self.Distance
				rest = hop.Rest
			end
		end
		self.Distance += moved
		return moved
	end

	return walker
end

return Crossing
