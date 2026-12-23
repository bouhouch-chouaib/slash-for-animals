--!strict
-- Ouverture d'un coffre (doc 07 §D bis) : coffre de quête qui tombe devant Kitsu, ou coffre gratuit du hub. Mesures en
-- studs, temps en secondes. La suite, quand un œuf en sort, est celle de la capture (Config/Cinematic).

local ChestScene = {}

ChestScene.HideRadius = 28 -- les joueurs aussi près, lui compris, sont cachés pendant la scène
ChestScene.Scale = 1.12 -- des coffres de quête (ReplicatedStorage/Assets/Chests)

-- Caméra, depuis le pied du coffre : de côté, en hauteur, en arrière ; Look : hauteur visée. Elle avance pendant les coups
ChestScene.Camera = { Side = 2.8, Up = 4.4, Back = 13.5, Look = 3.1, Fov = 55, Seconds = 0.55, Push = 2.4 }

ChestScene.Fall = {
	At = 0.35,
	Height = 18,
	Seconds = 0.46,
	Turn = 40, -- degrés dont il est penché en tombant
	Bounce = { Height = 1.1, Seconds = 0.3 },
	Dust = { Color = "#E9E2D0", Count = 16, Size = 0.5 },
	Shake = { Amplitude = 0.7, Seconds = 0.35 },
}
ChestScene.StandAt = 0.6 -- coffre déjà là : premier coup

-- Trois coups venus de l'intérieur, de plus en plus forts ; le couvercle s'entrouvre à chacun
ChestScene.Knock = {
	Gaps = { 0.42, 0.34 },
	Seconds = 0.26,
	Hop = { 0.25, 0.45, 0.75 },
	Roll = { 4, 7, 11 }, -- degrés
	Lid = { 7, 12, 20 }, -- degrés
	Pitch = { 0.9, 1, 1.15 },
	Shake = 0.16, -- amplitude, × le rang du coup
}
-- Puis il tremble, et tout s'arrête un instant
ChestScene.Tremble = { After = 0.3, Seconds = 0.5, Angle = 3, Frequency = 17 }

ChestScene.Open = {
	Degrees = 106,
	Seconds = 0.42,
	Hop = 0.9,
	Flash = { Transparency = 0.25, Seconds = 0.25 },
	Shake = { Amplitude = 0.55, Seconds = 0.4 },
	Fov = 1.1, -- le champ s'ouvre d'un coup, × Camera.Fov
	Light = { Brightness = 0.9, Range = 16 },
	Rays = { Count = 12, Size = 17, Seconds = 9, Transparency = 0.55 },
	Coins = { Colors = { "#FFD23F", "#FFB01F", "#FFF6C8" }, Count = 11, Size = 0.42, Times = 5, Every = 0.13 },
}

-- Couleur de la lumière, par coffre
ChestScene.Colors = {
	Wood = "#FFD23F",
	Silver = "#BFE6FF",
	Gold = "#FFC21A",
	Dragon = "#FF6A2B",
	Free = "#7DFF8A",
	GiftRed = "#FF6A78",
	GiftGold = "#FFD23F",
	GiftStar = "#A9EEFF",
} :: { [string]: string }

-- Cadeau de Noël (Config/Gifts) : il éclate en morceaux de papier et de ruban, à la place des pièces
ChestScene.Paper = {
	GiftRed = { "#E3263A", "#FFFFFF", "#FFC233" },
	GiftGold = { "#FFC233", "#E3263A", "#FFF6C8" },
	GiftStar = { "#8FE8FF", "#FFFFFF", "#FFD23F" },
} :: { [string]: { string } }

-- Lots : des plaques sortent du coffre l'une après l'autre et se rangent en haut de l'écran
ChestScene.Cards = {
	After = 0.22, -- de l'ouverture à la première
	Every = 0.24,
	FlySeconds = 0.42,
	Width = 250,
	Height = 220,
	Gap = 46,
	Y = 0.3, -- part de la hauteur de l'écran
	Icon = 170, -- déborde au-dessus de la plaque
	Text = 48,
	Alone = 0.55, -- aucun lot : de l'ouverture à l'œuf
	Stay = 1.5, -- avant que l'œuf saute (ou avant « CONTINUER »)
	LeaveSeconds = 0.2,
}

-- Œuf : il saute du coffre et se pose devant. Height : taille d'animal qui donne l'échelle de la scène (Cinematic.scaleFor)
ChestScene.Egg = { Ahead = 4.6, Mouth = 2.4, Height = 7 }

export type Times = {
	LandAt: number?,
	KnockAt: { number },
	TrembleAt: number,
	HushAt: number,
	OpenAt: number,
	CardAt: { number },
	Seconds: number, -- l'œuf saute, ou on peut continuer
}

function ChestScene.times(falls: boolean, cards: number): Times
	local fall, knock, open = ChestScene.Fall, ChestScene.Knock, ChestScene.Cards
	local landAt = if falls then fall.At + fall.Seconds else nil
	local at = if landAt then landAt + fall.Bounce.Seconds + 0.25 else ChestScene.StandAt
	local knockAt = { at }
	for index, gap in knock.Gaps do
		knockAt[index + 1] = knockAt[index] + gap
	end
	local trembleAt = knockAt[#knockAt] + ChestScene.Tremble.After
	local hushAt = trembleAt + ChestScene.Tremble.Seconds
	local openAt = hushAt + 0.14
	local cardAt = {}
	for index = 1, cards do
		cardAt[index] = openAt + open.After + (index - 1) * open.Every
	end
	local last = cardAt[#cardAt]
	return {
		LandAt = landAt,
		KnockAt = knockAt,
		TrembleAt = trembleAt,
		HushAt = hushAt,
		OpenAt = openAt,
		CardAt = cardAt,
		-- Rien d'autre qu'un œuf : il saute dès l'éclat
		Seconds = if last then last + open.FlySeconds + open.Stay else openAt + open.Alone,
	}
end

-- Œuf de la boutique : il éclot au milieu du hub, là où tombent les coffres de quête. Height : taille de l'animal dont
-- il tiendrait la place (elle règle la sienne et la caméra) ; Drop : d'où il tombe
ChestScene.Shop = { Height = 7, Drop = 9, HideRadius = 34, Wait = 0.4 }

return ChestScene
