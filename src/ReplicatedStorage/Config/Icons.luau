--!strict
-- Images de l'UI (doc 04 §3). Tant qu'un Id est vide, l'icône est dessinée par code (UI/Icons) ;
-- y mettre un « rbxassetid://… » la remplace par l'image, sans toucher au reste.

local Icons = {}

Icons.Images = {
	Index = "", -- livre bleu
	Blades = "", -- épée orange
	Animals = "", -- patte
	Settings = "", -- engrenage
	Range = "", -- cible traversée par une flèche
	Cash = "", -- billets
} :: { [string]: string }

return Icons
