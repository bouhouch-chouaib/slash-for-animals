--!strict
-- Mouvement des marques au sol du lobby (Config/World.GroundMarks) : calcul pur, partagé entre le serveur
-- qui pose le cercle d'entraînement et le client qui anime (GroundMarksController).

local GroundMarks = {}

-- Position et profondeur d'un bloc de flèche qui avance de `from` vers `to` (from > to, axe Z du monde).
-- `start` : sa place d'origine. Coupé aux deux bords : il entre et sort de la bande sans déborder.
function GroundMarks.march(
	start: number,
	t: number,
	from: number,
	to: number,
	depth: number,
	speed: number
): (number, number)
	local travelled = (from + depth / 2 - start + t * speed) % (from - to + depth)
	local z = from + depth / 2 - travelled
	local front, back = math.max(z - depth / 2, to), math.min(z + depth / 2, from)
	return (front + back) / 2, math.max(back - front, 0)
end

-- Respiration douce : 0 au repos, 1 à mi-chemin, puis retour
function GroundMarks.breath(t: number, seconds: number): number
	return (1 - math.cos(t / seconds * 2 * math.pi)) / 2
end

-- Longueur d'un trait du cercle : sa part du tour, mesurée sur la corde (`ring` : Config/Dummies.Ring)
function GroundMarks.dashLength(ring: any): number
	return 2 * ring.Radius * math.sin(math.pi / ring.Dashes * ring.DashShare)
end

-- Distance du milieu d'un trait au centre, élargissement compris (`swell`, studs)
function GroundMarks.dashRadius(swell: number, ring: any): number
	return ring.Radius * math.cos(math.pi / ring.Dashes * ring.DashShare) + swell
end

-- Place du trait n° `index` (à partir de 0) autour du centre : tangent au cercle, à fleur du sol.
-- `turn` : rotation du cercle (radians) ; `swell` : élargissement (studs).
function GroundMarks.dashFrame(index: number, turn: number, swell: number, ring: any): CFrame
	local step = 2 * math.pi / ring.Dashes
	return CFrame.Angles(0, -index * step - turn, 0)
		* CFrame.new(0, ring.Thickness / 2, -GroundMarks.dashRadius(swell, ring))
end

return GroundMarks
