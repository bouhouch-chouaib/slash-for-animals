--!strict
-- Coffre gratuit du hub (doc 02 §12) : deux petits gestes, et il s'ouvre une seule fois par joueur.
-- Roblox ne dit à aucun jeu qui l'a aimé, ni si une invitation est vraiment partie : les étapes se font sur
-- l'honneur. Pour en retirer une, enlever sa ligne de Steps.

export type Step = {
	Id: string, -- clé sauvegardée dans FreeChest.Steps
	Icon: string, -- Config/Icons
	Color: string, -- Theme.Gloss
	MinSeconds: number, -- délai entre « commencer » et « fait » : un clic double ne suffit pas
}

local FreeChest = {}

FreeChest.Steps = {
	{ Id = "Like", Icon = "Like", Color = "Buy", MinSeconds = 1 },
	{ Id = "Invite", Icon = "Invite", Color = "Equipped", MinSeconds = 1 },
} :: { Step }

FreeChest.Reward = { Egg = "Welcome", Minutes = 15, Floor = 300, Least = 2_500 } -- Config/Quests, Reward

FreeChest.ClaimDistance = 40 -- il faut être près du coffre (studs)

return FreeChest
