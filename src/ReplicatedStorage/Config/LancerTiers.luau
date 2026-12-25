--!strict
-- Les 4 variantes du lancer en mode Lancer (doc 07 §B1) : avec la lame et la jauge (Launch.ShowTiers), le geste, les plans et
-- les effets deviennent plus épiques. Le serveur choisit le palier ; il fixe aussi la durée du geste et du
-- vol, comptées par le serveur. Rien ici ne change la prise.
-- `Stage` : le geste, après les rouleaux de chance ; même format que le décollage Sniper (Config/DashTiers), donc
-- les « At » y sont en secondes AVANT que la lame parte. Poses : Config/LancerPoses.
-- `Flight` : le vol, joué par ThrowController/BladeFlight. Les « At » y sont des parts du vol (0 à 1).
-- Module pur : lu aussi par les tests.

local DashTiers = require("./DashTiers")

export type Vec3 = { number }
-- Un plan du vol. Eye et Look : { à droite, en haut, vers l'avant } depuis ce qu'il suit, du début à la fin du plan
export type Shot = {
	At: number,
	-- "Blade" : la caméra voyage avec la lame ; "Path" : elle attend au bord du trajet, la lame lui passe devant
	On: string,
	Meet: number?, -- Path : part du trajet où elle attend
	Eye: { Vec3 },
	Look: { Vec3 }, -- Path : elle regarde toujours la lame, à cet écart
	Fov: { number },
	Roll: { number }?, -- degrés
	Orbit: { number }?, -- degrés
	Ease: string?, -- "Out" : freine, "In" : accélère
}
export type Flight = {
	More: number, -- secondes en plus du vol normal (Launch.Throw.FlightMin à FlightMax) : la place de plus de plans
	Freeze: number, -- image d'impact quand la lame quitte la main (s ; 0 : aucune)
	Stay: number, -- puis la caméra reste sur lui : la lame s'arrache (s)
	Power: number, -- 1 : vitesse régulière ; plus : elle part doucement et accélère
	Scale: number, -- exagération de manga : plus grande en vol qu'en main
	-- Trajet : en cloche ("Bell"), ou elle plonge et rase le sol du canyon ("Skim")
	Path: { Kind: string, Low: number, Down: number, Up: number, Weave: number },
	Shots: { Shot },
	Rush: number, -- traits de vitesse à l'écran (0 à 1)
	Rumble: number, -- grondement de la caméra (studs)
	Aura: number, -- aura manga autour de la lame (LancerTiers.Aura) : 1 à sa mesure, plus : elle déborde
	Trail: { Seconds: number, Width: number, Core: number }, -- traînée de la couleur de la lame ; Core : cœur clair (0 à 1)
	Light: { Brightness: number, Range: number }?,
	Cone: { { Back: number, Size: number, Transparency: number } }, -- anneaux qui volent avec elle
	Rings: { Every: number, From: number, To: number, Seconds: number }?, -- ondes traversées tous les tant de studs
	-- Le sol du canyon se soulève derrière elle, tous les tant de studs ; Bits : une fois sur deux
	Wake: {
		Every: number,
		Reach: number, -- pas plus bas que ça sous elle (studs)
		Dust: { Count: number, Ring: number, Size: { number }, Speed: { number } },
		Bits: { Count: number, Size: { number }, Speed: { number }, Seconds: number }?,
	}?,
	-- Elle entre dans un biome : onde, secousse, coup de champ
	Cross: { Size: number, Seconds: number, Shake: number, Fov: number },
}
-- Planche d'images d'une aura : cases lues de gauche à droite puis de haut en bas
export type AuraSheet = { Images: { string }, Cell: { number }, Columns: number, Rows: number }
export type Tier = {
	Name: string,
	Hold: string, -- pose pendant les rouleaux de chance
	Land: string?, -- il a lancé en l'air : pose de sa réception
	Stage: DashTiers.Tier,
	Burst: { Name: string, Speed: number }?, -- son quand la lame s'arrache, après l'image d'impact
	Flight: Flight,
}

local LancerTiers = {}

-- Il ne s'envole pas : ces réglages du décollage ne servent pas ici
local function stage(own: { [string]: any }): DashTiers.Tier
	local full: { [string]: any } = {
		Force = { Forward = 0, Up = 0, MaxShare = 0, EaseIn = 1, EaseOut = 1 },
		Glide = own.Launch,
		Blur = 0,
		Camera = {
			Stay = 0,
			Catch = 1,
			Recoil = 0,
			MaxGap = 12,
			Near = 1,
			LaunchFov = 70,
			FlightFov = 70,
			FovIn = 0.1,
			FovOut = 0.1,
			Rumble = 0,
			SpeedLines = 1,
		},
		Wind = { Streaks = 0, TailRadius = 1, Length = 1, Transparency = 0, GlideTransparency = 0 },
		Cone = {},
		Trail = { Lifetime = 0.05, Tint = 1 },
		Rings = {},
		Waves = {},
		Glints = {},
		BladeGlow = 0,
	}
	for key, value in own do
		full[key] = value
	end
	return full :: any
end

LancerTiers.List = {
	-- 1. Jet sec : un pas, le bras part
	{
		Name = "Snap",
		Hold = "Stance",
		Stage = stage({
			Name = "Snap",
			Windup = 0.6,
			Poses = {
				{ At = 0.58, Pose = "Cock", Seconds = 0.28 },
				{ At = 0.14, Pose = "Hurl", Seconds = 0.15 },
			},
			Launch = "Follow",
			Cuts = {
				{
					At = 0.6,
					On = "Body",
					Eye = { { 6.2, 0.4, 3.6 }, { 6.4, 0, 2.8 } },
					Look = { { 0, 0.4, 1.2 }, { 0, 0.3, 2.2 } },
					Fov = { 60, 62 },
					Glide = true,
					Round = true,
				},
			},
			Shakes = { { At = 0, Amplitude = 0.15, Seconds = 0.2, Frequency = 24 } },
			Cracks = { At = 0.12, Size = 5, GrowSeconds = 0.08, Glow = 0, Pit = 0 },
			Stay = 0.8,
			Bits = { At = 0.12, Count = 5, Size = { 0.15, 0.3 }, Speed = { 10, 20 }, Seconds = 0.6 },
			Dust = { At = 0.12, Count = 7, Ring = 3, Size = { 0.8, 2.2 }, Speed = { 6, 14 } },
			Waves = { { On = "Air", From = 1, To = 8, Seconds = 0.26, Delay = 0, Ahead = 4 } },
			Sounds = { { At = 0, Name = "throw_whoosh", Speed = 1 } },
		}),
		Flight = {
			More = 0,
			Freeze = 0,
			Stay = 0.16,
			Power = 1,
			Scale = 2,
			Path = { Kind = "Bell", Low = 0, Down = 0, Up = 1, Weave = 0 },
			Shots = {
				{
					At = 0,
					On = "Blade",
					Eye = { { 4.3, 1.9, -7.6 }, { 3.1, 1.3, -5.8 } },
					Look = { { -0.8, 0.6, 7 } },
					Fov = { 72, 84 },
					Roll = { 3, -3 },
				},
			},
			Rush = 0.55,
			Aura = 1.15,
			Rumble = 0.02,
			Trail = { Seconds = 0.2, Width = 1.1, Core = 0 },
			Cone = {},
			Cross = { Size = 22, Seconds = 0.4, Shake = 0.25, Fov = 5 },
		},
	},

	-- 2. À pleine jambe : la lame traîne au sol, il se dresse sur une jambe, puis un grand pas
	{
		Name = "Heave",
		Hold = "Stance",
		Stage = stage({
			Name = "Heave",
			Windup = 1.05,
			Poses = {
				{ At = 1.03, Pose = "Drag", Seconds = 0.3 },
				{ At = 0.66, Pose = "Kick", Seconds = 0.34 },
				{ At = 0.26, Pose = "Stride", Seconds = 0.14 },
				{ At = 0.11, Pose = "HurlLow", Seconds = 0.12 },
			},
			Launch = "Follow",
			Cuts = {
				{
					At = 1.02,
					On = "Body",
					Eye = { { 6.4, -1, 4.6 }, { 5.8, -1.6, 5.2 } },
					Look = { { 0, 0.2, 0 }, { 0, 1, 0.4 } },
					Fov = { 56, 52 },
					Roll = { 0, -6 },
					Glide = true,
					Round = true,
				},
				{
					At = 0.3,
					On = "Body",
					Eye = { { 7.6, -1.6, 1.6 }, { 7, -1.5, 3.6 } },
					Look = { { 0, 0.1, 1.2 } },
					Fov = { 58, 64 },
					Roll = { -7, -3 },
					Ease = "Out",
				},
			},
			Shakes = {
				{ At = 0.18, Amplitude = 0.45, Seconds = 0.3, Frequency = 26 },
				{ At = 0, Amplitude = 0.35, Seconds = 0.3, Frequency = 24 },
			},
			Rings = {
				{
					At = 0.18,
					Radius = 3.6,
					Slabs = 11,
					Width = { 1.2, 2 },
					Depth = { 1.2, 2.1 },
					Thickness = 0.6,
					Tilt = { 22, 42 },
					Rise = { 0.1, 0.5 },
				},
			},
			Cracks = { At = 0.18, Size = 11, GrowSeconds = 0.07, Glow = 0.4, Pit = 0 },
			Stay = 1.6,
			Bits = { At = 0.18, Count = 16, Size = { 0.18, 0.5 }, Speed = { 20, 42 }, Seconds = 0.9 },
			Dust = { At = 0.18, Count = 16, Ring = 6, Size = { 1.3, 4 }, Speed = { 12, 26 } },
			Waves = {
				{ On = "Ground", From = 3, To = 26, Seconds = 0.38, Delay = 0, Ahead = 0 },
				{ On = "Air", From = 2, To = 15, Seconds = 0.32, Delay = 0, Ahead = 5 },
			},
			Glints = { { At = 0.46, On = "Tip", Size = 1.5, Seconds = 0.28 } },
			BladeGlow = 0.35,
			Light = { At = 0.6, Brightness = 1.6, Range = 12, Flight = 0 },
			Sounds = {
				{ At = 1.02, Name = "jump_charge", Speed = 1.1 },
				{ At = 0.46, Name = "jump_glint", Speed = 1.1 },
				{ At = 0.18, Name = "jump_crack", Speed = 1.15 },
				{ At = 0, Name = "throw_whoosh", Speed = 0.92 },
			},
		}),
		Burst = { Name = "jump_go_2", Speed = 1 },
		Flight = {
			More = 0.25,
			Freeze = 0,
			Stay = 0.24,
			Power = 1.1,
			Scale = 2.1,
			Path = { Kind = "Bell", Low = 0, Down = 0, Up = 1, Weave = 0 },
			Shots = {
				{
					At = 0,
					On = "Blade",
					Eye = { { 5, 3, -11.5 }, { 3.4, 1.8, -8.5 } },
					Look = { { 0, 0, 12 } },
					Fov = { 78, 92 },
					Roll = { 6, -4 },
				},
				{
					At = 0.4,
					On = "Blade",
					Eye = { { 11, 0.6, 4 }, { 10, 0.2, -2 } },
					Look = { { 0, 0, 1 } },
					Fov = { 60, 56 },
					Roll = { -8, -3 },
				},
				{
					At = 0.72,
					On = "Blade",
					Eye = { { -4.6, 2.8, -10 }, { -3, 1.7, -7.6 } },
					Look = { { 0, -0.4, 14 } },
					Fov = { 80, 96 },
					Roll = { -6, 6 },
					Ease = "In",
				},
			},
			Rush = 0.7,
			Aura = 1.2,
			Rumble = 0.04,
			Trail = { Seconds = 0.2, Width = 1.3, Core = 0 },
			Light = { Brightness = 1.6, Range = 14 },
			Cone = { { Back = 0.4, Size = 4.4, Transparency = 0.5 } },
			Cross = { Size = 34, Seconds = 0.45, Shake = 0.45, Fov = 9 },
		},
	},

	-- 3. Toupie : deux tours et demi bras écartés, le sol craque, image d'impact ; la lame rase le canyon
	{
		Name = "Cyclone",
		Hold = "DeepStance",
		Stage = stage({
			Name = "Cyclone",
			Windup = 1.7,
			Poses = {
				{ At = 1.68, Pose = "Wound", Seconds = 0.4 },
				{ At = 0.94, Pose = "Whirl", Seconds = 0.8 },
				{ At = 0.14, Pose = "WhirlHurl", Seconds = 0.14 },
			},
			Launch = "WhirlFollow",
			Tremble = { From = 1.2, Degrees = 2.2 },
			Cuts = {
				{
					At = 1.69,
					On = "Body",
					Eye = { { 5.6, -0.9, 4.4 }, { 5, -1.3, 4.6 } },
					Look = { { 0, 0, 0.2 } },
					Fov = { 56, 50 },
					Roll = { 0, -5 },
					Glide = true,
					Round = true,
				},
				{
					At = 1.34,
					On = "Blade",
					Along = { 0.35, 0.9 }, -- la lame est derrière lui, à gauche
					Eye = { { -2.8, 0.8, 2.6 }, { -2.2, 0.5, 3 } },
					Look = { { 0, 0, 0 } },
					Fov = { 46, 38 },
					Roll = { -10, -4 },
				},
				{
					At = 1.06,
					On = "Body",
					Eye = { { 6.6, -1.8, 5 }, { 8.6, 1.6, 4.6 } },
					Look = { { 0, 0.2, 0 } },
					Fov = { 60, 68 },
					Roll = { -8, 6 },
					Orbit = { -34, 26 },
					Ease = "In",
				},
				{
					At = 0.2,
					On = "Body",
					Eye = { { 5.4, -1.9, 6.4 }, { 4.6, -1.9, 7.6 } },
					Look = { { 0.2, 0.2, 0 } },
					Fov = { 66, 74 },
					Roll = { 9, 12 },
					Ease = "Out",
				},
			},
			Shakes = {
				{ At = 0.92, Amplitude = 0.25, Seconds = 0.8, Frequency = 28 },
				{ At = 0.1, Amplitude = 0.7, Seconds = 0.4, Frequency = 24 },
			},
			Rings = {
				{
					At = 0.92,
					Radius = 3.2,
					Slabs = 10,
					Width = { 1.1, 1.8 },
					Depth = { 1.1, 1.8 },
					Thickness = 0.6,
					Tilt = { 16, 32 },
					Rise = { 0.05, 0.35 },
				},
				{
					At = 0.1,
					Radius = 6.4,
					Slabs = 15,
					Width = { 1.6, 2.8 },
					Depth = { 1.7, 2.8 },
					Thickness = 0.9,
					Tilt = { 32, 56 },
					Rise = { 0.3, 0.9 },
				},
			},
			Cracks = { At = 0.92, Size = 20, GrowSeconds = 0.8, Glow = 0.85, Pit = 0 },
			Stay = 2.2,
			Bits = { At = 0.1, Count = 26, Size = { 0.25, 0.8 }, Speed = { 28, 60 }, Seconds = 1.1 },
			Float = { At = 1.4, Count = 10, Size = { 0.25, 0.6 }, Radius = { 3, 7 }, Height = { 0.8, 3.6 } },
			Dust = { At = 0.9, Count = 24, Ring = 9, Size = { 1.6, 5 }, Speed = { 16, 34 } },
			Waves = {
				{ On = "Ground", From = 4, To = 40, Seconds = 0.45, Delay = 0, Ahead = 0 },
				{ On = "Air", From = 2, To = 19, Seconds = 0.34, Delay = 0, Ahead = 6 },
				{ On = "Air", From = 2, To = 13, Seconds = 0.3, Delay = 0.07, Ahead = 15 },
			},
			Glints = {
				{ At = 1.16, On = "Tip", Size = 1.8, Seconds = 0.3 },
			},
			BladeGlow = 0.7,
			Arcs = { At = 1.3, Count = 8, Flight = 0, Width = 1.1 },
			Light = { At = 1.3, Brightness = 2.8, Range = 14, Flight = 0.6 },
			Sounds = {
				{ At = 1.66, Name = "jump_charge", Speed = 1 },
				{ At = 1.16, Name = "jump_glint", Speed = 1 },
				{ At = 0.92, Name = "jump_crack", Speed = 1.05 },
				{ At = 0.86, Name = "scene_spin", Speed = 0.9 },
				{ At = 0.48, Name = "scene_spin", Speed = 1.1 },
				{ At = 0, Name = "scene_loose", Speed = 1 },
			},
		}),
		Burst = { Name = "jump_go_3", Speed = 1 },
		Flight = {
			More = 0.7,
			Freeze = 0.16,
			Stay = 0.3,
			Power = 1.15,
			Scale = 2.4,
			Path = { Kind = "Skim", Low = 5.5, Down = 0.3, Up = 0.86, Weave = 3 },
			Shots = {
				{
					At = 0,
					On = "Path",
					Meet = 0.13,
					Eye = { { 5, -2, 2 } },
					Look = { { 0, 0, 0 } },
					Fov = { 70, 60 },
					Roll = { 8, -6 },
				},
				{
					At = 0.22,
					On = "Blade",
					Eye = { { 4.4, 2.6, -11 }, { 3, 1.7, -8 } },
					Look = { { 0, 0, 14 } },
					Fov = { 88, 100 },
					Roll = { 8, -10 },
				},
				{
					At = 0.46,
					On = "Blade",
					Eye = { { -11, 1.4, 5 }, { -10, 0.4, -3 } },
					Look = { { 0, 0, 0 } },
					Fov = { 62, 58 },
					Roll = { 9, 4 },
				},
				{
					At = 0.66,
					On = "Blade",
					Eye = { { 1.8, 1.4, 9 }, { 1.2, 0.8, 6 } },
					Look = { { 0, 0.4, 0 } },
					Fov = { 64, 72 },
					Roll = { -6, 6 },
				},
				{
					At = 0.83,
					On = "Blade",
					Eye = { { 4.4, 3, -10.5 }, { 2.8, 1.8, -7.6 } },
					Look = { { 0, -0.4, 14 } },
					Fov = { 86, 104 },
					Roll = { -4, 8 },
					Ease = "In",
				},
			},
			Rush = 0.85,
			Aura = 1.2,
			Rumble = 0.07,
			Trail = { Seconds = 0.26, Width = 1.6, Core = 0.5 },
			Light = { Brightness = 2.4, Range = 20 },
			Cone = { { Back = -0.4, Size = 4, Transparency = 0.35 }, { Back = 2.6, Size = 7.4, Transparency = 0.6 } },
			Rings = { Every = 62, From = 3, To = 17, Seconds = 0.36 },
			Wake = {
				Every = 15,
				Reach = 9,
				Dust = { Count = 5, Ring = 4, Size = { 3, 7.5 }, Speed = { 8, 20 } },
				Bits = { Count = 4, Size = { 0.3, 0.9 }, Speed = { 24, 46 }, Seconds = 0.9 },
			},
			Cross = { Size = 46, Seconds = 0.5, Shake = 0.7, Fov = 14 },
		},
	},

	-- 4. Le ciel : lame dressée dans un pilier de lumière, il s'enfonce, s'arrache du sol en vrille et la jette d'en haut
	{
		Name = "Skyfall",
		Hold = "DeepStance",
		Land = "SkyLand",
		Stage = stage({
			Name = "Skyfall",
			Windup = 2.6,
			Poses = {
				{ At = 2.58, Pose = "Raise", Seconds = 0.45 },
				{ At = 1.36, Pose = "Sunk", Seconds = 0.34 },
				{ At = 0.84, Pose = "Leap", Seconds = 0.42 },
				{ At = 0.42, Pose = "SkyCock", Seconds = 0.28 },
				{ At = 0.1, Pose = "SkyHurl", Seconds = 0.1 },
			},
			Launch = "SkyHurl",
			Tremble = { From = 1.0, Degrees = 2.6 },
			Cuts = {
				{
					At = 2.55,
					On = "Blade",
					Along = { 0, 1 },
					Eye = { { 2.2, -0.3, 4.2 }, { 1.6, 0.2, 4.8 } },
					Look = { { 0, 0, 0 } },
					Fov = { 50, 42 },
					Roll = { -10, 4 },
				},
				{
					At = 1.9,
					On = "Face",
					Eye = { { -1.2, 0.1, 4.8 }, { -0.8, 0.05, 3.6 } },
					Look = { { 0, 0, 0 } },
					Fov = { 40, 30 },
					Roll = { 6, 0 },
				},
				{
					At = 1.36,
					On = "Feet",
					Eye = { { 6.4, 0.6, 4.4 }, { 8.2, 1.4, 6.4 } },
					Look = { { 0, 1.2, 0 }, { 0, 2, 0 } },
					Fov = { 58, 70 },
					Roll = { -6, -10 },
				},
				{
					At = 0.84,
					On = "Torso",
					Eye = { { 5.6, 3.4, 7 }, { 7.6, -2.6, 5 } },
					Look = { { 0, 0.4, 0 } },
					Fov = { 78, 66 },
					Roll = { 12, -4 },
					Orbit = { -20, 24 },
					Ease = "Out",
				},
				{
					At = 0.26,
					On = "Torso",
					Eye = { { 5.2, -2.6, 7.4 }, { 4.4, -2.6, 8.8 } },
					Look = { { 0, -0.2, 0 } },
					Fov = { 68, 80 },
					Roll = { -10, -16 },
					Ease = "Out",
				},
			},
			Shakes = {
				{ At = 2.2, Amplitude = 0.2, Seconds = 0.8, Frequency = 30 },
				{ At = 1.2, Amplitude = 0.45, Seconds = 0.4, Frequency = 28 },
				{ At = 0.8, Amplitude = 0.9, Seconds = 0.4, Frequency = 24 },
				{ At = 0, Amplitude = 1.2, Seconds = 0.6, Frequency = 20 },
			},
			Rings = {
				{
					At = 2.2,
					Radius = 3,
					Slabs = 9,
					Width = { 1.1, 1.8 },
					Depth = { 1.1, 1.8 },
					Thickness = 0.6,
					Tilt = { 16, 30 },
					Rise = { 0, 0.25 },
				},
				{
					At = 1.2,
					Radius = 6.2,
					Slabs = 15,
					Width = { 1.7, 2.9 },
					Depth = { 1.8, 3 },
					Thickness = 1,
					Tilt = { 30, 50 },
					Rise = { 0.3, 0.9 },
				},
				{
					At = 0.78,
					Radius = 10.5,
					Slabs = 21,
					Width = { 2.4, 4.2 },
					Depth = { 2.4, 4.4 },
					Thickness = 1.5,
					Tilt = { 42, 70 },
					Rise = { 0.5, 1.6 },
				},
			},
			Cracks = { At = 2.2, Size = 30, GrowSeconds = 1, Glow = 1, Pit = 9 },
			Stay = 3,
			Bits = { At = 0.78, Count = 40, Size = { 0.3, 1.3 }, Speed = { 36, 85 }, Seconds = 1.4 },
			Float = { At = 2.2, Count = 20, Size = { 0.25, 0.9 }, Radius = { 3, 9 }, Height = { 0.8, 6 } },
			Dust = { At = 0.78, Count = 30, Ring = 15, Size = { 2, 5.4 }, Speed = { 24, 46 } },
			Waves = {
				{ On = "Ground", From = 5, To = 60, Seconds = 0.6, Delay = 0, Ahead = 0 },
				{ On = "Air", From = 3, To = 26, Seconds = 0.4, Delay = 0, Ahead = 7 },
				{ On = "Air", From = 3, To = 20, Seconds = 0.36, Delay = 0.08, Ahead = 18 },
				{ On = "Air", From = 3, To = 14, Seconds = 0.32, Delay = 0.16, Ahead = 30 },
			},
			Glints = {
				{ At = 2.0, On = "Tip", Size = 2.2, Seconds = 0.34 },
				{ At = 1.66, On = "Eyes", Size = 1.9, Seconds = 0.34 },
				{ At = 0.3, On = "Tip", Size = 2, Seconds = 0.26 },
			},
			BladeGlow = 1,
			Arcs = { At = 2.1, Count = 12, Flight = 0, Width = 1.4 },
			Light = { At = 2.3, Brightness = 3.2, Range = 20, Flight = 1 },
			Pillar = { Height = 160, Width = 9, Seconds = 1.1 },
			Sounds = {
				{ At = 2.55, Name = "jump_charge_max", Speed = 1 },
				{ At = 2.0, Name = "jump_glint", Speed = 0.9 },
				{ At = 1.66, Name = "jump_glint", Speed = 1.1 },
				{ At = 1.2, Name = "jump_crack", Speed = 0.9 },
				{ At = 0.8, Name = "jump_go_2", Speed = 0.85 },
				{ At = 0.4, Name = "scene_spin", Speed = 0.8 },
				{ At = 0, Name = "scene_loose", Speed = 0.9 },
			},
		}),
		Burst = { Name = "jump_go_4", Speed = 1 },
		Flight = {
			More = 1.35,
			Freeze = 0.16,
			Stay = 0.4,
			Power = 1.2,
			Scale = 2.8,
			Path = { Kind = "Skim", Low = 5, Down = 0.24, Up = 0.88, Weave = 6 },
			Shots = {
				{
					At = 0,
					On = "Path",
					Meet = 0.12,
					Eye = { { -5.5, -3, 3 } },
					Look = { { 0, 0, 0 } },
					Fov = { 74, 58 },
					Roll = { -10, 8 },
				},
				{
					At = 0.18,
					On = "Blade",
					Eye = { { 4.6, 2.8, -11.5 }, { 2.8, 1.7, -8 } },
					Look = { { 0, 0, 14 } },
					Fov = { 92, 108 },
					Roll = { 10, -14 },
				},
				{
					At = 0.36,
					On = "Blade",
					Eye = { { 12, 1.2, 6 }, { 10.5, 0.2, -4 } },
					Look = { { 0, 0, 0 } },
					Fov = { 60, 56 },
					Roll = { -10, -4 },
				},
				{
					At = 0.5,
					On = "Blade",
					Eye = { { -2, 1.6, 10 }, { -1.2, 0.9, 6 } },
					Look = { { 0, 0.5, 0 } },
					Fov = { 62, 74 },
					Roll = { 7, -7 },
				},
				{
					At = 0.65,
					On = "Path",
					Meet = 0.75,
					Eye = { { 6, -3, 4 } },
					Look = { { 0, 0, 0 } },
					Fov = { 78, 60 },
					Roll = { -8, 10 },
				},
				{
					At = 0.8,
					On = "Blade",
					Eye = { { -4.6, 3.4, -11 }, { -2.8, 1.8, -7.6 } },
					Look = { { 0, -0.4, 14 } },
					Fov = { 92, 112 },
					Roll = { 16, -12 },
					Ease = "In",
				},
			},
			Rush = 1,
			Aura = 1.35,
			Rumble = 0.11,
			Trail = { Seconds = 0.34, Width = 2, Core = 0.7 },
			Light = { Brightness = 3.2, Range = 26 },
			Cone = {
				{ Back = -1.4, Size = 3.6, Transparency = 0.25 },
				{ Back = 1.6, Size = 6.8, Transparency = 0.45 },
				{ Back = 5, Size = 10.5, Transparency = 0.65 },
			},
			Rings = { Every = 46, From = 4, To = 26, Seconds = 0.42 },
			Wake = {
				Every = 13,
				Reach = 9,
				Dust = { Count = 7, Ring = 6, Size = { 3.4, 8 }, Speed = { 12, 28 } },
				Bits = { Count = 6, Size = { 0.4, 1.3 }, Speed = { 30, 62 }, Seconds = 1.1 },
			},
			Cross = { Size = 60, Seconds = 0.55, Shake = 1, Fov = 18 },
		},
	},
} :: { Tier }

-- Aura manga de la lame lancée (ThrowController/BladeAuraFx) : une flamme d'énergie cernée d'encre, à la couleur de la
-- lame. Images de tools/vfx/throw_aura.py, publiées le 25 déc. 2026 : la flamme à teinter, puis son blanc chaud.
-- Mesures en hauteurs d'image de côté ; Facing : 0 = vue de côté, 1 = dans l'axe du vol
LancerTiers.Aura = {
	Side = {
		Images = { "rbxassetid://130623355532851", "rbxassetid://72170920206734" },
		Cell = { 512, 256 },
		Columns = 2,
		Rows = 4,
	} :: AuraSheet,
	Back = {
		Images = { "rbxassetid://79426992303603", "rbxassetid://115641354843605" },
		Cell = { 256, 256 },
		Columns = 4,
		Rows = 2,
	} :: AuraSheet,
	Rate = 20, -- images par seconde
	Brightness = 1.35,
	Blade = 0.85, -- la lame tient dans le creux de la flamme
	-- Autour d'une grande lame, la flamme reste fine : pas plus haute que Tall, ni plus longue que la lame + Tail (studs)
	Tall = 11,
	Tail = 9,
	Drawn = 1.86, -- de la pointe au bout de la queue, dans l'image
	Nose = 0.9, -- du milieu de l'image à sa pointe
	NoseAhead = 0.08, -- la flamme dépasse un peu la pointe
	BackSize = 0.9,
	BackAt = 0.1, -- la couronne est un peu derrière le milieu de la lame
	SideFade = { 0.95, 0.99 }, -- de face, le dessin de côté s'efface…
	BackFade = { 0.93, 0.98 }, -- …et la couronne prend sa place
	LightAt = 0.4, -- elle s'allume à cette part du geste, en main
	HandSize = 0.8, -- en main, plus petite qu'en vol
	Burst = { Grow = 0.7, Seconds = 0.28 }, -- quand la lame part
}

-- Où la lame quitte le vol pour fondre sur l'animal : en arrière et au-dessus de lui (studs)
LancerTiers.Gate = { Back = 34, Height = 13, MaxShare = 0.4 } -- MaxShare : recul limité à cette part du trajet
LancerTiers.Creep = 1.4 -- pendant l'image d'impact, elle avance de tant de studs
-- La caméra reste dans le canyon (studs). Les plans du vol sont écrits pour une lame de BladeLong studs ; une plus
-- longue fait reculer la caméra d'autant, entre ces bornes
LancerTiers.Camera = { WallMargin = 4, UnderArch = 3, AboveGround = 0.6, BladeLong = 9, Room = { 0.85, 1.6 } }

-- Numéro du lancer (1 à 4) pour ce palier du jeu (Launch.ShowTiers) : au dernier, c'est toujours le plus grand, et
-- c'est l'attaque qui change
function LancerTiers.forTier(tier: number): number
	return math.clamp(tier, 1, #LancerTiers.List)
end

-- Palier reçu du réseau : toujours un palier valide
function LancerTiers.get(index: any): Tier
	return LancerTiers.List[tonumber(index) or 1] or LancerTiers.List[1]
end

return LancerTiers
