--!strict
-- Musiques de fond (doc 07 §4) : une par météo et une pour les lancers, en boucle. Jouées par MusicController, chez le
-- client. Morceaux de la banque gratuite de Roblox (APM), par leur ID : rien à publier. « Classic Easter » et « Jingle
-- Bells » sont choisis par Chouaib. Durée et force mesurées dans Studio (AudioPlayer:GetWaveformAsync).

export type Track = {
	Id: number,
	Loudness: number, -- force moyenne mesurée du fichier (dB)…
	Level: number, -- …et force voulue dans le jeu (dB), sous les sons
	From: number, -- la boucle commence ici (s)…
	To: number, -- …et finit là : ni blanc ni fondu entre deux tours
}

local Music = {}

-- Fondus (s)
Music.Fade = {
	In = 2.5, -- la musique de la météo commence ou revient
	Out = 1.5, -- la météo change : l'ancienne s'efface, puis la nouvelle commence
	Launch = 0.25, -- le joueur passe la ligne : la météo s'efface, puis l'action démarre ; ou un coffre s'ouvre
	Kill = 0.6, -- l'animal est mort : l'œuf et la révélation se jouent sans musique
}

-- Silences de la partition (CuePlayer) : la musique se coupe net avec eux, laisse passer l'impact, puis revient (s)
Music.Breath = { Out = 0.03, Hold = 0.35, Back = 0.5 }

Music.Normal = "Normal" -- sans événement
Music.Launch = "Launch" -- du passage de la ligne à la mort de l'animal
Music.Boss = "Boss" -- le combat du titan (doc 14)

-- Les autres noms sont ceux des événements (Config/Weather)
Music.Tracks = {
	-- « Classic Easter », Sylvain Michel Ott
	Normal = { Id = 1836009208, Loudness = -17.9, Level = -28, From = 0, To = 121.3 },
	-- « Jingle Bells », Sammy Burdson
	Snow = { Id = 1846489582, Loudness = -14.6, Level = -28, From = 0.2, To = 157.3 },
	-- « Fire And Hell D », Udi Harpaz
	Meteors = { Id = 1848198372, Loudness = -17.8, Level = -28, From = 0.6, To = 118 },
	-- « Epic Rock Action (No Choir) », Guillaume Roussel
	Launch = { Id = 1838627304, Loudness = -13.5, Level = -26, From = 0, To = 110 },
	-- Nouvel An : « Funky Disco Beats » dans le lobby, « War Machine » contre le titan
	NewYear = { Id = 9038367768, Loudness = -10.7, Level = -28, From = 0, To = 198 },
	Boss = { Id = 1837779434, Loudness = -14, Level = -26, From = 0.3, To = 164.8 },
} :: { [string]: Track }

-- Musique de cette météo (attribut Weather du Workspace ; « » : aucun événement). `season` : celle de l'event de saison
-- en cours (Config/Season.Music), à la place de la normale
function Music.pick(weather: string, season: string?): string
	return if Music.Tracks[weather] then weather else season or Music.Normal
end

-- Volume du lecteur qui donne à ce morceau la force voulue
function Music.volume(track: Track): number
	return 10 ^ ((track.Level - track.Loudness) / 20)
end

return Music
