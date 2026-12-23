--!strict
-- Quels badges un joueur mérite maintenant (Config/Badges). Module pur, sans require.

type Badge = { Id: string, Before: number?, Caught: number?, Mutation: string? }
-- Mutation : celle de la prise qui vient d'avoir lieu, nil à l'arrivée du joueur
export type Facts = { Now: number, Caught: number, Mutation: string? }

local BadgeMath = {}

function BadgeMath.earned(badges: { Badge }, facts: Facts): { Badge }
	local list = {}
	for _, badge in badges do
		if
			(not badge.Before or facts.Now < badge.Before)
			and (not badge.Caught or facts.Caught >= badge.Caught)
			and (not badge.Mutation or facts.Mutation == badge.Mutation)
		then
			table.insert(list, badge)
		end
	end
	return list
end

return BadgeMath
