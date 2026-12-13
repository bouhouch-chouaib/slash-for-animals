--!strict
-- Banque de sons (doc 07 §4). Les fichiers sont fabriqués par tools/sfx/build_sounds.py puis envoyés
-- sur le compte de Chouaib : tant qu'un Id est vide, le son est muet. Les noms sont ceux du doc.

export type Sound = { Id: string, Category: string }

local Sounds = {}

-- Volumes de départ par catégorie
Sounds.Volumes = { UI = 0.4, Base = 0.5, Capture = 0.6, Reveal = 0.7, Music = 0.25 } :: { [string]: number }

Sounds.List = {
	ui_click = { Id = "rbxassetid://104045253227958", Category = "UI" },
	ui_hover = { Id = "rbxassetid://105351447272316", Category = "UI" },
	purchase_success = { Id = "rbxassetid://91639645404538", Category = "UI" },
	error_buzz = { Id = "rbxassetid://88806209809156", Category = "UI" },
	toast = { Id = "rbxassetid://115525238204508", Category = "UI" },
	ui_open = { Id = "rbxassetid://130505989254261", Category = "UI" },
	ui_close = { Id = "rbxassetid://121683074163762", Category = "UI" },
	unlock_popup = { Id = "rbxassetid://82963701031742", Category = "UI" },

	coin_tick = { Id = "rbxassetid://128910138975476", Category = "Base" },
	place_animal = { Id = "rbxassetid://130807934849249", Category = "Base" },
	sell = { Id = "rbxassetid://118178513347872", Category = "Base" },
	slash_light = { Id = "", Category = "Base" },
	dummy_hit_Straw = { Id = "", Category = "Base" },
	dummy_hit_Wood = { Id = "", Category = "Base" },
	dummy_hit_Bamboo = { Id = "", Category = "Base" },
	dummy_hit_Stone = { Id = "", Category = "Base" },
	dummy_hit_Metal = { Id = "", Category = "Base" },
	dummy_hit_Bronze = { Id = "", Category = "Base" },
	dummy_hit_Crystal = { Id = "", Category = "Base" },
	dummy_hit_Magma = { Id = "", Category = "Base" },
	train_bubble = { Id = "", Category = "Base" },
	dummy_upgrade = { Id = "", Category = "Base" },
	dummy_slide = { Id = "", Category = "Base" },
	dummy_bump = { Id = "", Category = "Base" },
	-- Chorégraphie d'entraînement (doc 07 §1 E)
	train_dash = { Id = "", Category = "Base" },
	train_land = { Id = "", Category = "Base" },
	blade_throw = { Id = "", Category = "Base" },
	blade_catch = { Id = "", Category = "Base" },
	blade_sheathe = { Id = "", Category = "Base" },
	blade_draw = { Id = "", Category = "Base" }, -- dégainé (katana)
	train_ground = { Id = "", Category = "Base" }, -- l'arme frappe le sol
	train_wave = { Id = "", Category = "Base" }, -- lame d'air, croissant
	train_shock = { Id = "", Category = "Base" }, -- onde de choc au sol
	train_crack = { Id = "", Category = "Base" }, -- la nuque craque
	train_flick = { Id = "", Category = "Base" }, -- lame secouée d'un coup sec

	mode_switch = { Id = "rbxassetid://111238673774254", Category = "UI" },
	gauge_tick = { Id = "", Category = "Capture" },
	gauge_stop = { Id = "", Category = "Capture" },
	perfect_ding = { Id = "", Category = "Capture" },
	throw_whoosh = { Id = "", Category = "Capture" },
	biome_chime = { Id = "", Category = "Capture" },
	rebound_prompt = { Id = "", Category = "Capture" },
	rebound_hit = { Id = "", Category = "Capture" },
	blade_impact = { Id = "", Category = "Capture" },
	jump_charge_release = { Id = "", Category = "Capture" },
	focus_enter = { Id = "", Category = "Capture" },
	hover_tick = { Id = "", Category = "Capture" },
	target_lock = { Id = "", Category = "Capture" },

	brush_swipe = { Id = "", Category = "Capture" },
	dice_land = { Id = "", Category = "Capture" },
	luck_big = { Id = "", Category = "Capture" },
	slash_1 = { Id = "", Category = "Capture" },
	slash_2 = { Id = "", Category = "Capture" },
	slash_3 = { Id = "", Category = "Capture" },
	slash_heavy = { Id = "", Category = "Capture" },
	slash_finisher = { Id = "", Category = "Capture" },
	voxel_shatter = { Id = "", Category = "Capture" },

	mutation_reveal = { Id = "", Category = "Reveal" },
	egg_pop = { Id = "", Category = "Reveal" },
	rank_up = { Id = "", Category = "Reveal" },
	egg_shake_1 = { Id = "", Category = "Reveal" },
	egg_shake_2 = { Id = "", Category = "Reveal" },
	egg_shake_3 = { Id = "", Category = "Reveal" },
	hatch_burst = { Id = "", Category = "Reveal" },
	reveal_Common = { Id = "", Category = "Reveal" },
	reveal_Uncommon = { Id = "", Category = "Reveal" },
	reveal_Rare = { Id = "", Category = "Reveal" },
	reveal_Epic = { Id = "", Category = "Reveal" },
	reveal_Legendary = { Id = "", Category = "Reveal" },
	reveal_Mythic = { Id = "", Category = "Reveal" },
	catch_toast = { Id = "", Category = "Reveal" },
	catch_lucky = { Id = "", Category = "Reveal" },
} :: { [string]: Sound }

return Sounds
