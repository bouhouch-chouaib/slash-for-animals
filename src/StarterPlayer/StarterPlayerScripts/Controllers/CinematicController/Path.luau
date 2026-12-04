--!strict
-- Trajet de l'attaquant (la lame en Lancer, le joueur en Sniper) pendant un palier : il rejoint
-- le point de départ du premier coup, traverse l'animal à chaque coup (avec un arrêt au contact
-- si le coup le demande), tourne autour de lui entre deux coups, puis rejoint sa place finale.

export type Hit = { At: number, Angle: number, Pitch: number?, Hold: number?, Seconds: number? }

type Dash = {
	From: Vector3, -- direction (unitaire) du point de départ, vue de l'animal
	To: Vector3, -- direction du point de sortie
	Start: number,
	Contact: number,
	Leave: number, -- fin de l'arrêt au contact
	End: number,
}

export type Path = {
	Dashes: { Dash },
	-- Position, direction du mouvement, et index du coup en cours (nil entre deux coups)
	At: (self: Path, t: number) -> (Vector3, Vector3),
	StartOf: (self: Path, index: number) -> (Vector3, number), -- point et moment de départ du coup
	TravelOf: (self: Path, index: number) -> Vector3, -- direction du coup au contact
}

local EXIT_RISE = 0.35 -- un coup venu du haut ressort en remontant un peu, jamais sous le sol

local Path = {}

local function smooth(a: number): number
	local x = math.clamp(a, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Tourne d'une direction à l'autre en restant à la même distance de l'animal
local function swing(from: Vector3, to: Vector3, alpha: number): Vector3
	local a = CFrame.lookAt(Vector3.zero, from)
	local b = CFrame.lookAt(Vector3.zero, to)
	return a:Lerp(b, alpha).LookVector
end

-- `right` et `toward` : la droite de l'écran et la direction de la caméra, vues de l'animal.
-- `finish` : où l'attaquant va après le dernier coup, en `finishSeconds` (nil : il reste où il sort).
function Path.new(
	center: Vector3,
	reach: number,
	start: Vector3,
	hits: { Hit },
	right: Vector3,
	toward: Vector3,
	dashSeconds: number,
	finish: Vector3?,
	finishSeconds: number?
): Path
	local dashes: { Dash } = {}
	for _, hit in hits do
		local angle, pitch = math.rad(hit.Angle), math.rad(hit.Pitch or 0)
		local flat = right * math.cos(angle) - toward * math.sin(angle)
		local seconds = hit.Seconds or dashSeconds
		table.insert(dashes, {
			From = (flat * math.cos(pitch) + Vector3.yAxis * math.sin(pitch)).Unit,
			To = (-flat * math.cos(pitch) + Vector3.yAxis * math.sin(pitch) * EXIT_RISE).Unit,
			Start = hit.At - seconds / 2,
			Contact = hit.At,
			Leave = hit.At + (hit.Hold or 0),
			End = hit.At + (hit.Hold or 0) + seconds / 2,
		})
	end

	local path = { Dashes = dashes } :: Path

	function path:At(t: number): (Vector3, Vector3)
		local first = dashes[1]
		if not first then
			return start, (center - start).Unit
		end
		if t < first.Start then
			-- Approche : de là où il est jusqu'au départ du premier coup, en accélérant
			local a = math.clamp(t / math.max(first.Start, 0.01), 0, 1)
			local goal = center + first.From * reach
			return start:Lerp(goal, a * a), (goal - start).Unit
		end
		for index, dash in dashes do
			if t <= dash.End then
				local from, to = center + dash.From * reach, center + dash.To * reach
				if t < dash.Contact then
					local a = (t - dash.Start) / math.max(dash.Contact - dash.Start, 0.001)
					return from:Lerp(center, a * a), -dash.From
				elseif t < dash.Leave then
					return center, -dash.From
				end
				local a = (t - dash.Leave) / math.max(dash.End - dash.Leave, 0.001)
				return center:Lerp(to, 1 - (1 - a) * (1 - a)), dash.To
			end
			local nextDash = dashes[index + 1]
			if nextDash and t < nextDash.Start then
				-- Entre deux coups : il contourne l'animal jusqu'au départ du coup suivant
				local a = smooth((t - dash.End) / math.max(nextDash.Start - dash.End, 0.001))
				local direction = swing(dash.To, nextDash.From, a)
				return center + direction * reach, -direction
			end
		end
		local last = dashes[#dashes]
		local out = center + last.To * reach
		if finish and finishSeconds then
			local a = smooth((t - last.End) / math.max(finishSeconds, 0.001))
			return out:Lerp(finish, a), (center - finish).Unit
		end
		return out, last.To
	end

	function path:StartOf(index: number): (Vector3, number)
		local dash = dashes[index]
		return center + dash.From * reach, dash.Start
	end

	function path:TravelOf(index: number): Vector3
		local dash = dashes[index]
		return (dash.To - dash.From).Unit
	end

	return path
end

return Path
