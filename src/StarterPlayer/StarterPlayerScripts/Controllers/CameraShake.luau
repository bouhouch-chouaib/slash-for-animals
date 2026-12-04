--!strict
-- Secousses de caméra (doc 07 §2) : bruit de Perlin dont l'amplitude retombe pendant la durée.
-- Ce module ne touche pas à la caméra : la séquence qui la pilote multiplie sa CFrame par
-- CameraShake.offset() à chaque image.

type Shake = { Amplitude: number, StartedAt: number, Seconds: number, Frequency: number, Seed: number }

local DEFAULT_FREQUENCY = 20
local ROLL_PER_STUD = math.rad(1.5) -- la caméra penche un peu en même temps qu'elle se décale

local CameraShake = {}

local active: { Shake } = {}

-- `amplitude` : décalage maximal en studs ; plusieurs secousses s'additionnent
function CameraShake.shake(amplitude: number, seconds: number, frequency: number?)
	table.insert(active, {
		Amplitude = amplitude,
		StartedAt = os.clock(),
		Seconds = math.max(seconds, 0.01),
		Frequency = frequency or DEFAULT_FREQUENCY,
		Seed = math.random() * 1000,
	})
end

-- Décalage à appliquer cette image, dans le repère de la caméra
function CameraShake.offset(): CFrame
	local now = os.clock()
	local x, y = 0, 0
	for index = #active, 1, -1 do
		local shake = active[index]
		local elapsed = now - shake.StartedAt
		if elapsed >= shake.Seconds then
			table.remove(active, index)
		else
			local left = 1 - elapsed / shake.Seconds
			local strength = shake.Amplitude * left * left
			local t = elapsed * shake.Frequency
			x += math.noise(t, shake.Seed) * 2 * strength
			y += math.noise(shake.Seed, t) * 2 * strength
		end
	end
	if x == 0 and y == 0 then
		return CFrame.identity
	end
	return CFrame.new(x, y, 0) * CFrame.Angles(0, 0, x * ROLL_PER_STUD)
end

function CameraShake.clear()
	table.clear(active)
end

return CameraShake
