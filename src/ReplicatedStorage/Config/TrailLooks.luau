--!strict
-- Apparence des traînées de personnage (doc 07 §3 ter) : les petits objets en briques du biome que le joueur sème en
-- courant, sans aucune bande derrière lui (décision de Chouaib du 15 déc.). Dessin : TrailController. Objets :
-- tools/ui/trail_sprites.py (planches 2 × 2, un objet au hasard par particule). Qui gagne quoi, bonus : Config/Trails.

export type Drop = "Fall" | "Float" | "Rise" -- les objets retombent, flottent ou montent
export type Look = { Drop: Drop, Items: string }

local TrailLooks = {}

-- Vitesse au sol (studs/s) où les objets commencent à sortir, et où ils sortent au rythme plein
TrailLooks.Speed = { 5, 20 }
TrailLooks.Jump = 14 -- déplacement en une image (studs) pris pour une téléportation : rien ne sort
TrailLooks.Far = 220 -- plus loin de la caméra, ceux des autres joueurs ne sont pas dessinés

TrailLooks.Items = {
	Rate = 18, -- objets par seconde en pleine course
	Size = 1.15,
	SizeSpread = 0.2, -- part de la taille, en plus ou en moins
	Seconds = { 0.9, 1.35 },
	Spin = 110, -- degrés par seconde
	Tilt = 25,
	Out = { 3, 7 }, -- vitesse de départ
	Spread = 80,
	Drops = { -- accélération verticale
		Fall = -13,
		Float = -1.5,
		Rise = 5,
	},
}

TrailLooks.ById = {
	Meadow = { Drop = "Fall", Items = "rbxassetid://76232110680589" },
	Savanna = { Drop = "Fall", Items = "rbxassetid://124004887209462" },
	Jungle = { Drop = "Fall", Items = "rbxassetid://100840655752205" },
	Desert = { Drop = "Fall", Items = "rbxassetid://107640959189036" },
	Tundra = { Drop = "Float", Items = "rbxassetid://100891053920509" },
	Swamp = { Drop = "Rise", Items = "rbxassetid://78462916929198" },
	Reef = { Drop = "Rise", Items = "rbxassetid://109979243211750" },
	Volcano = { Drop = "Rise", Items = "rbxassetid://74097869380564" },
	AncientRuins = { Drop = "Fall", Items = "rbxassetid://95812400670803" },
	SkyPeaks = { Drop = "Float", Items = "rbxassetid://84671282741870" },
	ShadowRealm = { Drop = "Rise", Items = "rbxassetid://106634551398126" },
	Cosmos = { Drop = "Float", Items = "rbxassetid://91990687561821" },
	Castle = { Drop = "Fall", Items = "rbxassetid://127782503621400" },
	FeudalJapan = { Drop = "Float", Items = "rbxassetid://124731694200164" },
	PirateCove = { Drop = "Fall", Items = "rbxassetid://89006033388484" },
	CandyKingdom = { Drop = "Fall", Items = "rbxassetid://129623045404237" },
	DinoValley = { Drop = "Fall", Items = "rbxassetid://93717151745697" },
	NeonCity = { Drop = "Float", Items = "rbxassetid://122877636029709" },
	Inferno = { Drop = "Rise", Items = "rbxassetid://101421593646546" },
	Paradise = { Drop = "Float", Items = "rbxassetid://120071578888591" },
	Christmas = { Drop = "Fall", Items = "rbxassetid://124339828939774" }, -- event de Noël
} :: { [string]: Look }

return TrailLooks
