--!strict
-- Trajet lissé par des points (Catmull-Rom), mesuré en studs : l'attelage est long, chaque renne est plus loin que le
-- traîneau sur le même trajet, et tout le convoi serpente. Avant et après les points, on continue tout droit.

export type Course = {
	Length: number,
	At: (self: Course, distance: number) -> CFrame, -- regard vers l'avant ; penche dans les virages
}

local Course = {}

local STEPS = 16 -- morceaux entre deux points
local UP = Vector3.yAxis
local LEAN = 1.6 -- inclinaison en virage
local LEAN_MAX = math.rad(28)

local function spline(a: Vector3, b: Vector3, c: Vector3, d: Vector3, t: number): Vector3
	local t2, t3 = t * t, t * t * t
	return ((b * 2) + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t2 + (b * 3 - a - c * 3 + d) * t3) * 0.5
end

function Course.new(list: { { number } }): Course
	local points: { Vector3 } = {}
	for _, item in list do
		table.insert(points, Vector3.new(item[1], item[2], item[3]))
	end
	local line: { Vector3 } = { points[1] }
	local lengths: { number } = { 0 }
	for index = 1, #points - 1 do
		local b, c = points[index], points[index + 1]
		local a = points[index - 1] or b * 2 - c
		local d = points[index + 2] or c * 2 - b
		for step = 1, STEPS do
			local point = spline(a, b, c, d, step / STEPS)
			table.insert(lengths, lengths[#lengths] + (point - line[#line]).Magnitude)
			table.insert(line, point)
		end
	end

	local course = { Length = lengths[#lengths] } :: Course
	local function where(distance: number): Vector3
		if distance <= 0 then
			return line[1] + (line[2] - line[1]).Unit * distance
		elseif distance >= course.Length then
			return line[#line] + (line[#line] - line[#line - 1]).Unit * (distance - course.Length)
		end
		local low, high = 1, #line
		while high - low > 1 do
			local middle = (low + high) // 2
			if lengths[middle] <= distance then
				low = middle
			else
				high = middle
			end
		end
		return line[low]:Lerp(line[high], (distance - lengths[low]) / math.max(lengths[high] - lengths[low], 1e-4))
	end

	function course:At(distance: number): CFrame
		local here = where(distance)
		local ahead = (where(distance + 4) - where(distance - 4)).Unit
		local later = (where(distance + 14) - where(distance + 6)).Unit
		local bend = ahead:Cross(later).Y -- > 0 : il tourne à gauche
		local lean = math.clamp(bend * LEAN, -LEAN_MAX, LEAN_MAX)
		return CFrame.lookAt(here, here + ahead, UP) * CFrame.Angles(0, 0, lean)
	end
	return course
end

return Course
