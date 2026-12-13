--!strict
-- Banque de sons (doc 07 §4). Les fichiers sont fabriqués par tools/sfx/build_sounds.py puis envoyés
-- sur le compte de Chouaib : tant qu'un Id est vide, le son est muet. Les noms sont ceux du doc.

export type Sound = {
	Id: string,
	Category: string,
	Others: { string }?, -- autres versions : elles tournent avec la première, dans l'ordre
	Volume: number?, -- remplace le volume de la catégorie
	Vary: number?, -- hauteur tirée à ± cette part à chaque fois (0.06 = ±6 %)
}

local Sounds = {}

-- Volumes de départ par catégorie
Sounds.Volumes = { UI = 0.4, Base = 0.5, Capture = 0.6, Reveal = 0.7, Music = 0.25 } :: { [string]: number }

-- Son placé dans le monde : plein volume jusqu'à cette distance de la caméra (studs), puis il baisse.
-- La caméra d'entraînement est à 15 studs du mannequin.
Sounds.FullVolumeDistance = 20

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
	-- Coups d'entraînement : jusqu'à dix par seconde, d'où la hauteur qui bouge et les versions qui tournent
	slash_light = { Id = "rbxassetid://128390732912493", Category = "Base", Vary = 0.06 },
	dummy_hit_Straw = {
		Id = "rbxassetid://90155812087146",
		Others = { "rbxassetid://125734157457244" },
		Category = "Base",
		Vary = 0.06,
	},
	dummy_hit_Wood = {
		Id = "rbxassetid://96350251872063",
		Others = { "rbxassetid://92773399426068" },
		Category = "Base",
		Vary = 0.06,
	},
	dummy_hit_Bamboo = {
		Id = "rbxassetid://86704356848202",
		Others = { "rbxassetid://110776212366234" },
		Category = "Base",
		Vary = 0.06,
	},
	dummy_hit_Stone = {
		Id = "rbxassetid://108633934461672",
		Others = { "rbxassetid://121210319514733" },
		Category = "Base",
		Vary = 0.06,
	},
	dummy_hit_Metal = {
		Id = "rbxassetid://138127625072487",
		Others = { "rbxassetid://84132239825274" },
		Category = "Base",
		Vary = 0.06,
	},
	dummy_hit_Bronze = {
		Id = "rbxassetid://80797014201586",
		Others = { "rbxassetid://103636108519266" },
		Category = "Base",
		Vary = 0.06,
	},
	dummy_hit_Crystal = {
		Id = "rbxassetid://71955784222069",
		Others = { "rbxassetid://87037567875465" },
		Category = "Base",
		Vary = 0.06,
	},
	dummy_hit_Magma = {
		Id = "rbxassetid://134712004196697",
		Others = { "rbxassetid://121244417846167" },
		Category = "Base",
		Vary = 0.06,
	},
	-- Impact ajouté à chaque coup par-dessus la matière
	train_impact = {
		Id = "rbxassetid://94856197675221",
		Others = { "rbxassetid://121489058487296", "rbxassetid://85363886591500" },
		Category = "Base",
		Vary = 0.06,
		Volume = 0.35,
	},
	train_bubble = { Id = "rbxassetid://120987235531581", Category = "Base" },
	dummy_upgrade = { Id = "rbxassetid://104558230892094", Category = "Base" },
	dummy_slide = { Id = "rbxassetid://130148341385839", Category = "Base" },
	dummy_bump = { Id = "rbxassetid://85693126062500", Category = "Base" },
	-- Un pas dans l'herbe (FootstepController) ; tant que l'Id est vide, les pas de Roblox restent
	step_grass = {
		Id = "rbxassetid://89403109216026",
		Others = {
			"rbxassetid://126603698939212",
			"rbxassetid://110976184389068",
			"rbxassetid://124676441657435",
			"rbxassetid://120747478961315",
			"rbxassetid://125672464876365",
			"rbxassetid://89378667698800",
			"rbxassetid://117852239856429",
		},
		Category = "Base",
		Vary = 0.06,
		Volume = 0.13, -- très bas : un pas toutes les 0,17 s
	},
	-- Chorégraphie d'entraînement (doc 07 §1 E)
	train_dash = { Id = "rbxassetid://122241926937674", Category = "Base" },
	train_land = { Id = "rbxassetid://116912918674366", Category = "Base" },
	blade_throw = { Id = "rbxassetid://79977192853044", Category = "Base" },
	blade_catch = { Id = "rbxassetid://138988091983788", Category = "Base" },
	train_ground = { Id = "rbxassetid://98337126706475", Category = "Base" }, -- l'arme frappe le sol
	train_shock = { Id = "rbxassetid://84390421822465", Category = "Base" }, -- onde de choc au sol
	train_crack = { Id = "rbxassetid://118461952119499", Category = "Base" }, -- la nuque craque
	-- En réserve, plus joués : trop métalliques pour l'entraînement (Chouaib)
	blade_sheathe = { Id = "rbxassetid://110938845134720", Category = "Base" },
	blade_draw = { Id = "rbxassetid://105252100429855", Category = "Base" }, -- dégainé (katana)
	train_wave = { Id = "rbxassetid://106181564437231", Category = "Base" }, -- lame d'air, croissant
	train_flick = { Id = "rbxassetid://111623186539264", Category = "Base" }, -- lame secouée d'un coup sec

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
	-- Visée Sniper : sons prêtés par l'interface et l'entraînement, en attendant les siens
	focus_enter = { Id = "rbxassetid://128390732912493", Category = "Capture" },
	hover_tick = { Id = "rbxassetid://105351447272316", Category = "Capture" },
	focus_beat = { Id = "rbxassetid://105351447272316", Category = "Capture" },
	target_lock = { Id = "rbxassetid://128390732912493", Category = "Capture" },

	-- Machine à chance : sons prêtés par l'entraînement et l'interface, en attendant les siens
	reel_drop = { Id = "rbxassetid://98337126706475", Category = "Capture" }, -- la machine tombe
	reel_spin = { Id = "rbxassetid://79977192853044", Category = "Capture" },
	dice_land = { Id = "rbxassetid://96350251872063", Category = "Capture" }, -- un rouleau s'arrête
	luck_hit = { Id = "rbxassetid://116912918674366", Category = "Capture" }, -- le chiffre percute le total
	luck_total = { Id = "rbxassetid://84390421822465", Category = "Capture" },
	luck_big = { Id = "rbxassetid://82963701031742", Category = "Capture" },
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
