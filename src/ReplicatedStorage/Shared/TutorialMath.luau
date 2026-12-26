--!strict
-- Calculs du tutoriel (Config/Tutorial) : quelle étape suit, et par où passe le chemin de flèches.
-- Module pur, sans require, commun au serveur et au client ; testé par tests/run-tests.luau.

export type Steps = {
	Hunt: number,
	Place: number,
	Dummy: number,
	Train: number,
	Blade: number,
	HuntAgain: number,
	Home: number,
	Done: number,
}
-- Ce que le joueur a déjà fait, lu dans sa sauvegarde
export type Facts = {
	Caught: number,
	Animals: number, -- animaux qu'il a, posés ou dans le sac
	Placed: number,
	DummyLevel: number,
	Trained: boolean, -- assez de Range, et sorti du cercle
	Blades: number,
}
type Point = { x: number, z: number }

local TutorialMath = {}

-- Sauvegarde d'avant le tutoriel : il a déjà joué, on ne lui montre rien
function TutorialMath.isVeteran(facts: Facts): boolean
	return facts.Caught > 0 or facts.Animals > 0 or facts.DummyLevel > 0 or facts.Blades > 1
end

-- Ne connaît encore que la boucle de base : il apprend, ou il n'a pas atteint `untilRange`. Celui qui a déjà pris une
-- récompense du jour (joueur d'avant cette règle) garde tout.
function TutorialMath.isBeginner(
	facts: { Learning: boolean, Range: number, Gifted: boolean },
	untilRange: number
): boolean
	return facts.Learning or (facts.Range < untilRange and not facts.Gifted)
end

-- Étape où il en est : on avance tant que ce qu'elle demande est fait. La dernière (Home) ne finit qu'au retour devant
-- la base, décidé par le serveur.
function TutorialMath.advance(step: number, facts: Facts, steps: Steps): number
	local done = {
		[steps.Hunt] = facts.Caught >= 1,
		[steps.Place] = facts.Placed >= 1,
		[steps.Dummy] = facts.DummyLevel >= 1,
		[steps.Train] = facts.Trained,
		[steps.Blade] = facts.Blades >= 2,
		[steps.HuntAgain] = facts.Caught >= 2,
	}
	while done[step] do
		step += 1
	end
	return step
end

-- Chemin au sol de `from` à `to`, dans le repère du plot : `half` est sa demi-largeur, le portillon est au milieu du
-- bord -Z. Si l'un est dans la clôture et l'autre dehors, on passe par le portillon (`margin` de chaque côté).
function TutorialMath.route(from: Point, to: Point, half: number, margin: number): { Point }
	local function inside(p: Point): boolean
		return math.abs(p.x) < half and math.abs(p.z) < half
	end
	local points = { from }
	local a, b = inside(from), inside(to)
	if a ~= b then
		local near = { x = 0, z = -half + (if a then margin else -margin) }
		local far = { x = 0, z = -half + (if a then -margin else margin) }
		table.insert(points, near)
		table.insert(points, far)
	end
	table.insert(points, to)
	return points
end

-- Point à `distance` du début du chemin, et le sens de la marche (unitaire)
function TutorialMath.along(points: { Point }, distance: number): (Point, Point)
	local left = distance
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local dx, dz = b.x - a.x, b.z - a.z
		local length = math.sqrt(dx * dx + dz * dz)
		if length > 0 and (left <= length or i == #points - 1) then
			local t = math.clamp(left / length, 0, 1)
			return { x = a.x + dx * t, z = a.z + dz * t }, { x = dx / length, z = dz / length }
		end
		left -= length
	end
	return points[#points], { x = 0, z = -1 }
end

function TutorialMath.length(points: { Point }): number
	local total = 0
	for i = 1, #points - 1 do
		local dx, dz = points[i + 1].x - points[i].x, points[i + 1].z - points[i].z
		total += math.sqrt(dx * dx + dz * dz)
	end
	return total
end

-- Distances des flèches le long du chemin à l'instant `time` : elles glissent de `gap` en `gap` vers le but
function TutorialMath.arrows(
	length: number,
	time: number,
	cfg: { Gap: number, Speed: number, Start: number, Stop: number, Max: number }
): { number }
	local list = {}
	local distance = cfg.Start + (time * cfg.Speed) % cfg.Gap
	while distance <= length - cfg.Stop and #list < cfg.Max do
		table.insert(list, distance)
		distance += cfg.Gap
	end
	return list
end

return TutorialMath
