--!strict
-- Quels badges un joueur mérite maintenant (Config/Badges). Module pur, sans require.

type Badge = { Id: string, Before: number?, Caught: number?, Mutation: string?, Gift: string? }
-- Mutation : celle de la prise qui vient d'avoir lieu ; Gift : l'event dont il ouvre un cadeau ; nil à l'arrivée du joueur
export type Facts = { Now: number, Caught: number, Mutation: string?, Gift: string? }

local BadgeMath = {}

function BadgeMath.earned(badges: { Badge }, facts: Facts): { Badge }
	local list = {}
	for _, badge in badges do
		if
			(not badge.Before or facts.Now < badge.Before)
			and (not badge.Caught or facts.Caught >= badge.Caught)
			and (not badge.Mutation or facts.Mutation == badge.Mutation)
			and (not badge.Gift or facts.Gift == badge.Gift)
		then
			table.insert(list, badge)
		end
	end
	return list
end

return BadgeMath
