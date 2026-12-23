--!strict
-- Événements météo (doc 02 §14) : rythme, invités, ciel, lumière, décor du lobby. Rythme de Snipe For Animals, vérifié
-- sur la vidéo de référence (doc 09) : un cycle de 30 minutes, dont les 5 dernières sous un événement. Le cycle suit
-- l'horloge : tous les serveurs ont le même événement au même moment.
-- Les animaux des événements sont dans Config/Animals.Event ; les textes dans Strings (« Weather.<Id> »).

export type Guest = { Id: string, Rare: boolean }
export type Event = {
	Id: string,
	Guests: { Guest },
	Colors: { Main: string, Dark: string, Light: string }, -- affiche, compteur, annonces
	Nature: string, -- biome dont la scène « l'animal chez lui » reprend le décor
}

local Weather = {}

Weather.Cycle = 1800 -- d'un événement au suivant (s)
Weather.Active = 300 -- durée d'un événement (s)

-- Apparitions dans le couloir pendant un événement
Weather.Guests = {
	First = 12, -- la première arrive ce temps après le début (s)
	Every = 58, -- puis une toutes les … (s)
	Stay = 45, -- elle reste ce temps (s)
	MinStay = 15, -- pas d'apparition si l'événement finit avant (s)
	RareChance = 0.2, -- part de l'animal rare ; il vient au moins une fois par événement
	-- Tant qu'il est là : chance qu'un animal tiré en Lancer soit lui. En Sniper, il faut le voir passer et le viser
	Draw = { Common = 0.12, Rare = 0.03 },
	-- Entre deux traversées dans un même biome (s) : le rare n'y passe qu'une fois par apparition
	Pause = { Common = 2.5, Rare = 40 },
}

Weather.List = {
	{
		Id = "Snow",
		Guests = { { Id = "IcicleHedgehog", Rare = false }, { Id = "BlizzardYak", Rare = true } },
		Colors = { Main = "#4FA8E8", Dark = "#1F4F8C", Light = "#E6F6FF" },
		Nature = "Tundra",
	},
	{
		Id = "Meteors",
		Guests = { { Id = "MeteorPangolin", Rare = false }, { Id = "CometAnteater", Rare = true } },
		Colors = { Main = "#F2683C", Dark = "#5A1F55", Light = "#FFE3B0" },
		Nature = "Cosmos",
	},
} :: { Event }

-- Événements qui n'ont pas leur tour dans le calendrier normal : ceux des saisons (Config/Season). Le traîneau amène la
-- tempête de neige et ses deux animaux
Weather.Special = {
	{
		Id = "Sleigh",
		Guests = { { Id = "IcicleHedgehog", Rare = false }, { Id = "BlizzardYak", Rare = true } },
		Colors = { Main = "#D8323C", Dark = "#6E1220", Light = "#FFE9A8" },
		Nature = "Tundra",
	},
} :: { Event }

Weather.ById = {} :: { [string]: Event }
for _, event in Weather.Special do
	Weather.ById[event.Id] = event
end
for _, event in Weather.List do
	Weather.ById[event.Id] = event
end

return Weather
