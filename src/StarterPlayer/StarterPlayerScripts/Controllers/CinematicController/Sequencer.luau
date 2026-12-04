--!strict
-- Petit séquenceur (doc 07 §2) : une cinématique est une liste d'étapes `{ t = 0.6, run = … }`,
-- jouée sur une seule horloge. Une étape peut aussi durer : `update` est alors appelé à chaque
-- image pendant `duration`, avec son avancement de 0 à 1. Les étapes facultatives (palier, nom
-- de technique, rayons…) s'ajoutent simplement à la liste selon le résultat du serveur.

local RunService = game:GetService("RunService")

export type Step = {
	t: number, -- secondes depuis le début de la séquence
	run: (() -> ())?, -- appelé une fois, à `t`
	duration: number?,
	update: ((alpha: number, elapsed: number) -> ())?, -- chaque image de `t` à `t + duration`
}

local Sequencer = {}

-- Ajoute à `into` les étapes de `steps`, décalées de `offset` secondes
function Sequencer.append(into: { Step }, steps: { Step }, offset: number?)
	for _, step in steps do
		table.insert(into, {
			t = step.t + (offset or 0),
			run = step.run,
			duration = step.duration,
			update = step.update,
		})
	end
end

-- Joue la séquence et ne rend la main qu'à la fin. `stop` est interrogé à chaque image :
-- s'il répond vrai, la séquence s'arrête tout de suite (bouton PASSER) et `play` renvoie faux.
-- Une erreur dans une étape remonte à l'appelant, qui doit ranger derrière lui (pcall).
function Sequencer.play(steps: { Step }, stop: (() -> boolean)?): boolean
	local order = table.clone(steps)
	table.sort(order, function(a, b)
		return a.t < b.t
	end)
	local total = 0
	for _, step in order do
		total = math.max(total, step.t + (step.duration or 0))
	end

	local started = table.create(#order, false) :: { boolean }
	local done = table.create(#order, false) :: { boolean }
	local startedAt = os.clock()
	while true do
		if stop and stop() then
			return false
		end
		local now = os.clock() - startedAt
		for index, step in order do
			if not done[index] and now >= step.t then
				if not started[index] then
					started[index] = true
					if step.run then
						step.run()
					end
				end
				local update = step.update
				if update and step.duration and step.duration > 0 then
					local alpha = math.min((now - step.t) / step.duration, 1)
					update(alpha, now - step.t)
					done[index] = alpha >= 1
				else
					done[index] = true
				end
			end
		end
		if now >= total then
			return true
		end
		RunService.RenderStepped:Wait()
	end
end

return Sequencer
