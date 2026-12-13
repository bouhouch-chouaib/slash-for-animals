--!strict
-- Images de l'UI (doc 04 §3). Tant qu'un Id est vide, l'icône est dessinée par code (UI/Icons) ;
-- y mettre un « rbxassetid://… » la remplace par l'image, sans toucher au reste.
-- Images : registre Check-UI Clean Roblox (licence MIT), repris par le kit Stud UI Clean Roblox
-- https://github.com/TemporaryLooker22/Stud-UI-Clean-Roblox

local Icons = {}

Icons.Images = {
	Shop = "rbxassetid://118530114512540", -- panier rouge
	BladeShop = "rbxassetid://115124820780410", -- épée (bandeau du Blade Shop)
	Index = "rbxassetid://116366045684496", -- livre bleu
	Animals = "rbxassetid://133801403773046", -- patte brune
	Settings = "rbxassetid://75107759162473", -- engrenage
	Range = "rbxassetid://102422093979712", -- cible
	Cash = "rbxassetid://88694661500877", -- billets
	Tap = "rbxassetid://106117290251569", -- main qui appuie (bulle x2), dessinée par tools/ui/tap_hand.py
	GoldRange = "rbxassetid://100052184065891", -- cible dorée (lots et pass de la boutique)
	GoldCash = "rbxassetid://89267825858001", -- billets dorés
	Robux = "rbxassetid://132619664297815", -- prix en Robux
	Clover = "rbxassetid://83040598127035", -- Lucky Slash
	Dice = "rbxassetid://103321276944691", -- dé blanc, teinté selon le dé vendu
	GoldDice = "rbxassetid://83647098855862",
	-- Plateforme, dessinées par tools/ui/launch_icons.py (modes : silhouettes blanches, teintées par le code)
	GaugeStar = "rbxassetid://82585420832224",
	ModeThrow = "rbxassetid://134985583776574",
	ModeSniper = "rbxassetid://74766851620268",
} :: { [string]: string }

return Icons
