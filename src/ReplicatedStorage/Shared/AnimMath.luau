--!strict
-- Lecture des pistes de Config/AnimalAnims : module pur, testé par AnimalTest.

local AnimMath = {}

AnimMath.CHANNELS = 6 -- tangage, lacet, roulis, x, y, z (après le temps)

-- Valeurs d'une piste au temps `t`, dans [0 ; temps de la dernière clé], adoucies entre deux clés.
-- Elles sont ajoutées à `into` avec le poids `weight` (fondu entre deux animations).
function AnimMath.sample(track: { { number } }, t: number, weight: number, into: { number })
	local last = #track
	local index = last
	for i = 1, last - 1 do
		if t < track[i + 1][1] then
			index = i
			break
		end
	end
	local a, b = track[index], track[math.min(index + 1, last)]
	local span = b[1] - a[1]
	local alpha = if span > 0 then math.clamp((t - a[1]) / span, 0, 1) else 0
	alpha = (1 - math.cos(alpha * math.pi)) / 2
	for channel = 1, AnimMath.CHANNELS do
		local from = a[channel + 1]
		into[channel] += (from + (b[channel + 1] - from) * alpha) * weight
	end
end

return AnimMath
