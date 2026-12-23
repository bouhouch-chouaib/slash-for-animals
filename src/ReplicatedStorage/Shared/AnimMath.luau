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

-- Vrai quand un repère à l'instant `mark` vient de passer, entre `from` (exclu) et `to` (compris), dans une boucle
function AnimMath.crossed(mark: number, from: number, to: number): boolean
	if to >= from then
		return mark > from and mark <= to
	end
	return mark > from or mark <= to
end

-- Moments calmes d'une vie sur place : la tête est revenue droite. Un arrêt dans le couloir peut commencer
-- à n'importe lequel, au lieu de rejouer toujours le même début.
function AnimMath.rests(clip: { Seconds: number, Tracks: { [string]: { { number } } } }): { number }
	local rests = { 0 }
	for _, key in clip.Tracks.Head or {} do
		local total = 0
		for channel = 2, AnimMath.CHANNELS + 1 do
			total += math.abs(key[channel])
		end
		if total < 0.5 and key[1] > rests[#rests] + 0.5 and key[1] < clip.Seconds * 0.85 then
			table.insert(rests, key[1])
		end
	end
	return rests
end

return AnimMath
