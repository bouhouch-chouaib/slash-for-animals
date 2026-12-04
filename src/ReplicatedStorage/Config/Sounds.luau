--!strict
-- Banque de sons (doc 07 §4). Les Id viennent du Creator Store Roblox et sont fournis par Chouaib
-- (étape 11) : tant qu'un Id est vide, le son est muet. Les noms sont ceux du doc.

export type Sound = { Id: string, Category: string }

local Sounds = {}

-- Volumes de départ par catégorie
Sounds.Volumes = { UI = 0.4, Base = 0.5, Capture = 0.6, Reveal = 0.7, Music = 0.25 } :: { [string]: number }

Sounds.List = {
	ui_click = { Id = "", Category = "UI" },
	ui_hover = { Id = "", Category = "UI" },
	purchase_success = { Id = "", Category = "UI" },
	error_buzz = { Id = "", Category = "UI" },
	toast = { Id = "", Category = "UI" },

	coin_tick = { Id = "", Category = "Base" },
	place_animal = { Id = "", Category = "Base" },
	sell = { Id = "", Category = "Base" },
	slash_light = { Id = "", Category = "Base" },
	dummy_hit_Straw = { Id = "", Category = "Base" },
	dummy_hit_Wood = { Id = "", Category = "Base" },
	dummy_hit_Bamboo = { Id = "", Category = "Base" },
	dummy_hit_Stone = { Id = "", Category = "Base" },
	train_bubble = { Id = "", Category = "Base" },
	dummy_upgrade = { Id = "", Category = "Base" },
} :: { [string]: Sound }

return Sounds
