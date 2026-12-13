--!strict
-- Les 4 variantes du décollage Sniper (doc 07 §B2) : plus le saut est long, plus c'est épique. Le palier
-- vient de la distance tirée par le serveur ; il fixe aussi la durée de l'élan, comptée par le serveur.
-- Rien ici ne change la prise. Poses : Config/DashConfig.Poses. Effets : DashController/DashFx (sol, vent)
-- et DashController/DashLights (lumières). Caméra : DashController/DashCamera.
-- Tous les moments « At » sont en secondes AVANT le décollage (0 : au décollage).

export type Vec3 = { number }
export type PoseKey = { At: number, Pose: string, Seconds: number }
-- Un plan de caméra. `On` : ce qu'il suit ; Eye et Look en studs depuis ce point { à droite, en haut, vers
-- l'avant } dans le sens du saut ; deux valeurs : au début et à la fin du plan
export type Cut = {
	At: number,
	On: string, -- "Body" | "Face" | "Feet" | "Blade"
	Along: { number }?, -- Blade : point suivi le long de la lame (0 : la main, 1 : la pointe)
	Eye: { Vec3 },
	Look: { Vec3 },
	Fov: { number },
	Roll: { number }?, -- degrés
	Glide: boolean?, -- la caméra y glisse depuis où elle est, au lieu d'y sauter
}
export type Ring = {
	At: number,
	Radius: number, -- jusqu'au milieu des dalles (studs)
	Slabs: number,
	Width: { number },
	Depth: { number },
	Thickness: number,
	Tilt: { number }, -- vers l'extérieur (degrés)
	Rise: { number },
}
export type Wave = { On: string, From: number, To: number, Seconds: number, Delay: number, Ahead: number }
export type Glint = { At: number, On: string, Size: number, Seconds: number } -- On : "Hilt" | "Eyes" | "Tip"

export type Tier = {
	Name: string,
	From: number, -- joué à partir de cette part du couloir ouvert (0 à 1) : les 4 se voient, quel que soit le nombre de biomes
	Windup: number, -- élan avant le décollage (s)
	Force: { Forward: number, Up: number, MaxShare: number, EaseIn: number, EaseOut: number },
	Poses: { PoseKey },
	Launch: string, -- pose du départ…
	Glide: string, -- …puis du vol
	Tremble: { From: number, Degrees: number }?, -- il tremble sous l'effort, de plus en plus
	Blur: number, -- au départ il disparaît dans un flou ce temps-là (s)

	Cuts: { Cut },
	Camera: {
		Stay: number, -- elle reste au sol ce temps après le départ…
		Catch: number, -- …puis le rattrape en autant…
		Recoil: number, -- …en reculant de ça (studs)
		MaxGap: number, -- …sans jamais être à plus de ça de lui une fois partie (studs)
		Near: number, -- en vol, part de la distance de Launch.SniperShow.ChaseCamera
		LaunchFov: number,
		FlightFov: number,
		FovIn: number,
		FovOut: number,
		Rumble: number, -- grondement continu en vol (studs)
		SpeedLines: number, -- × le nombre de traits de vitesse à l'écran
	},
	Shakes: { { At: number, Amplitude: number, Seconds: number, Frequency: number } },

	Rings: { Ring },
	Cracks: { At: number, Size: number, GrowSeconds: number, Glow: number, Pit: number }, -- Glow : 0 à 1 ; Pit : fond noir (studs)
	Stay: number, -- le cratère reste…
	Bits: { At: number, Count: number, Size: { number }, Speed: { number }, Seconds: number },
	-- Gros éclats qui flottent autour de lui, puis partent en arrière au décollage
	Float: { At: number, Count: number, Size: { number }, Radius: { number }, Height: { number } }?,
	Dust: { At: number, Count: number, Ring: number, Size: { number }, Speed: { number } },
	Waves: { Wave },
	Wind: { Streaks: number, TailRadius: number, Length: number, Transparency: number, GlideTransparency: number },
	Cone: { { Back: number, Size: number, Transparency: number } }, -- anneaux qui volent avec lui (cône de Mach)
	Trail: { Lifetime: number, Tint: number }, -- Tint : 0 blanc, 1 couleur de la lame

	Glints: { Glint },
	BladeGlow: number, -- 0 à 1 : la lame s'illumine avec la lumière
	Arcs: { At: number, Count: number, Flight: number, Width: number }?, -- arcs d'énergie : avant, puis en vol
	Light: { At: number, Brightness: number, Range: number, Flight: number }?, -- lumière sur lui
	Impact: { At: number, Seconds: number, Fade: number, Bloom: number }?, -- image noir et blanc, puis éblouissement
	Pillar: { Height: number, Width: number, Seconds: number }?,
	Aura: { Fill: number, Outline: number }?, -- voile de lumière sur lui en vol (transparences)
	Sounds: { { At: number, Name: string, Speed: number } },
}

local DashTiers = {}

DashTiers.List = {
	-- 1. Pas éclair : les tout petits sauts
	{
		Name = "Quick",
		From = 0,
		Windup = 0.65,
		Force = { Forward = 13, Up = 8, MaxShare = 0.4, EaseIn = 1.7, EaseOut = 2.4 },
		Poses = { { At = 0.42, Pose = "Draw", Seconds = 0.2 } },
		Launch = "Launch",
		Glide = "Glide",
		Blur = 0,
		Cuts = {
			{
				At = 0.6,
				On = "Body",
				Eye = { { 3.6, 0.6, -6 }, { 3.2, 0.2, -5.4 } },
				Look = { { 0.6, 0.1, 5 } },
				Fov = { 70, 66 },
				Glide = true,
			},
		},
		Camera = {
			Stay = 0,
			Catch = 0.35,
			Recoil = 0,
			MaxGap = 13,
			Near = 1,
			LaunchFov = 82,
			FlightFov = 80,
			FovIn = 0.12,
			FovOut = 0.4,
			Rumble = 0,
			SpeedLines = 0.6,
		},
		Shakes = { { At = 0, Amplitude = 0.18, Seconds = 0.22, Frequency = 24 } },
		Rings = {},
		Cracks = { At = 0.08, Size = 7, GrowSeconds = 0.08, Glow = 0, Pit = 0 },
		Stay = 1,
		Bits = { At = 0.05, Count = 6, Size = { 0.15, 0.32 }, Speed = { 14, 26 }, Seconds = 0.6 },
		Dust = { At = 0.05, Count = 8, Ring = 4, Size = { 0.9, 2.6 }, Speed = { 8, 18 } },
		Waves = {},
		Wind = { Streaks = 7, TailRadius = 3.4, Length = 6, Transparency = 0.45, GlideTransparency = 0.75 },
		Cone = {},
		Trail = { Lifetime = 0.05, Tint = 0 },
		Glints = {},
		BladeGlow = 0,
		Sounds = { { At = 0.05, Name = "train_land", Speed = 1 }, { At = 0, Name = "train_dash", Speed = 1.1 } },
	},

	-- 2. Grand bond : poing au sol, couronne de dalles
	{
		Name = "Heavy",
		From = 0.15,
		Windup = 0.9,
		Force = { Forward = 15, Up = 11, MaxShare = 0.4, EaseIn = 1.7, EaseOut = 2.4 },
		Poses = { { At = 0.41, Pose = "Crouch", Seconds = 0.25 } },
		Launch = "Launch",
		Glide = "Glide",
		Blur = 0,
		Cuts = {
			{
				At = 0.85,
				On = "Body",
				Eye = { { -5.4, -0.4, -4.6 }, { -4.7, -1, -3.9 } },
				Look = { { -0.3, -0.9, 1.2 } },
				Fov = { 62, 58 },
				Glide = true,
			},
		},
		Camera = {
			Stay = 0.05,
			Catch = 0.45,
			Recoil = 0,
			MaxGap = 13,
			Near = 1,
			LaunchFov = 95,
			FlightFov = 85,
			FovIn = 0.1,
			FovOut = 0.45,
			Rumble = 0,
			SpeedLines = 1,
		},
		Shakes = {
			{ At = 0.1, Amplitude = 0.5, Seconds = 0.35, Frequency = 26 },
			{ At = 0, Amplitude = 0.3, Seconds = 0.3, Frequency = 24 },
		},
		Rings = {
			{
				At = 0.1,
				Radius = 3.6,
				Slabs = 11,
				Width = { 1.3, 2.1 },
				Depth = { 1.3, 2.2 },
				Thickness = 0.6,
				Tilt = { 24, 46 },
				Rise = { 0.15, 0.55 },
			},
		},
		Cracks = { At = 0.1, Size = 10, GrowSeconds = 0.06, Glow = 0, Pit = 0 },
		Stay = 1.6,
		Bits = { At = 0.1, Count = 16, Size = { 0.18, 0.5 }, Speed = { 22, 46 }, Seconds = 0.9 },
		Dust = { At = 0.1, Count = 18, Ring = 7, Size = { 1.4, 4.2 }, Speed = { 14, 30 } },
		Waves = {
			{ On = "Ground", From = 3, To = 26, Seconds = 0.38, Delay = 0, Ahead = 0 },
			{ On = "Air", From = 2, To = 15, Seconds = 0.32, Delay = 0, Ahead = 4 },
		},
		Wind = { Streaks = 12, TailRadius = 4.6, Length = 7, Transparency = 0.15, GlideTransparency = 0.6 },
		Cone = {},
		Trail = { Lifetime = 0.07, Tint = 0.25 },
		Glints = {},
		BladeGlow = 0,
		Sounds = {
			{ At = 0.1, Name = "train_ground", Speed = 1 },
			{ At = 0, Name = "train_dash", Speed = 1 },
			{ At = 0, Name = "jump_charge_release", Speed = 1 },
		},
	},

	-- 3. Éclair supersonique : main serrée sur la garde, arcs d'énergie, image noir et blanc
	{
		Name = "Supersonic",
		From = 0.4,
		Windup = 1.35,
		Force = { Forward = 19, Up = 11, MaxShare = 0.4, EaseIn = 1.8, EaseOut = 2.4 },
		Poses = { { At = 1.15, Pose = "DrawDeep", Seconds = 0.25 } },
		Launch = "Launch",
		Glide = "Stretch",
		Tremble = { From = 0.8, Degrees = 2.2 },
		Blur = 0,
		Cuts = {
			{
				At = 1.0,
				On = "Blade",
				Along = { 0.02, 0.2 },
				Eye = { { 2.8, 0.5, 0.9 }, { 2.3, 0.35, 0.6 } },
				Look = { { 0, 0, 0 } },
				Fov = { 44, 34 },
				Roll = { -8, -4 },
			},
			{
				At = 0.48,
				On = "Feet",
				Eye = { { 5, 0.5, -0.6 }, { 6, 1.4, -1.2 } },
				Look = { { 0.2, 0.9, 0.4 } },
				Fov = { 58, 66 },
				Roll = { -5, -8 },
			},
		},
		Camera = {
			Stay = 0.16,
			Catch = 0.5,
			Recoil = 2,
			MaxGap = 12,
			Near = 0.85,
			LaunchFov = 105,
			FlightFov = 90,
			FovIn = 0.08,
			FovOut = 0.6,
			Rumble = 0.04,
			SpeedLines = 1.8,
		},
		Shakes = {
			{ At = 0.42, Amplitude = 0.25, Seconds = 0.4, Frequency = 28 },
			{ At = 0, Amplitude = 0.9, Seconds = 0.45, Frequency = 22 },
		},
		Rings = {
			{
				At = 0.4,
				Radius = 3,
				Slabs = 9,
				Width = { 1.1, 1.8 },
				Depth = { 1.1, 1.8 },
				Thickness = 0.6,
				Tilt = { 18, 34 },
				Rise = { 0.05, 0.35 },
			},
			{
				At = 0.04,
				Radius = 6,
				Slabs = 15,
				Width = { 1.6, 2.8 },
				Depth = { 1.7, 2.8 },
				Thickness = 0.9,
				Tilt = { 34, 58 },
				Rise = { 0.3, 0.9 },
			},
		},
		Cracks = { At = 0.42, Size = 17, GrowSeconds = 0.35, Glow = 0.8, Pit = 5 },
		Stay = 2.2,
		Bits = { At = 0.03, Count = 26, Size = { 0.25, 0.8 }, Speed = { 30, 62 }, Seconds = 1.1 },
		Float = { At = 0.4, Count = 9, Size = { 0.25, 0.6 }, Radius = { 2.6, 6 }, Height = { 0.8, 3.2 } },
		Dust = { At = 0.03, Count = 26, Ring = 10, Size = { 1.8, 5.4 }, Speed = { 18, 38 } },
		Waves = {
			{ On = "Ground", From = 4, To = 38, Seconds = 0.45, Delay = 0, Ahead = 0 },
			{ On = "Air", From = 2, To = 18, Seconds = 0.34, Delay = 0, Ahead = 5 },
			{ On = "Air", From = 2, To = 12, Seconds = 0.3, Delay = 0.08, Ahead = 14 },
		},
		Wind = { Streaks = 16, TailRadius = 4.2, Length = 9, Transparency = 0, GlideTransparency = 0.4 },
		Cone = { { Back = 0.2, Size = 4.4, Transparency = 0.35 }, { Back = 2.6, Size = 7.4, Transparency = 0.6 } },
		Trail = { Lifetime = 0.09, Tint = 0.7 },
		Glints = { { At = 0.72, On = "Hilt", Size = 1.7, Seconds = 0.3 } },
		BladeGlow = 0.6,
		Arcs = { At = 0.75, Count = 7, Flight = 4, Width = 1.1 },
		Light = { At = 0.75, Brightness = 2.6, Range = 13, Flight = 1.8 },
		Impact = { At = 0.06, Seconds = 0.05, Fade = 0.2, Bloom = 0.5 },
		Sounds = {
			{ At = 0.74, Name = "blade_draw", Speed = 1 },
			{ At = 0.4, Name = "train_crack", Speed = 0.8 },
			{ At = 0.04, Name = "train_ground", Speed = 0.85 },
			{ At = 0, Name = "train_shock", Speed = 1 },
			{ At = 0, Name = "train_dash", Speed = 0.9 },
			{ At = 0, Name = "jump_charge_release", Speed = 1 },
		},
	},

	-- 4. Cataclysme : visage, lame, jambes, puis le sol s'effondre et il disparaît dans un pilier de lumière
	{
		Name = "Cataclysm",
		From = 0.75,
		Windup = 2.1,
		Force = { Forward = 24, Up = 11, MaxShare = 0.4, EaseIn = 1.9, EaseOut = 2.4 },
		Poses = { { At = 1.9, Pose = "Vow", Seconds = 0.3 }, { At = 0.78, Pose = "Sink", Seconds = 0.3 } },
		Launch = "Pierce",
		Glide = "PierceGlide",
		Tremble = { From = 0.5, Degrees = 2.6 },
		Blur = 0.1,
		Cuts = {
			{
				At = 1.85,
				On = "Face",
				Eye = { { -1.5, 0.15, 5 }, { -1, 0.1, 3.7 } },
				Look = { { 0, 0, 0 } },
				Fov = { 42, 32 },
				Roll = { 5, 0 },
			},
			{
				At = 1.3,
				On = "Blade",
				Along = { 0.05, 0.95 },
				Eye = { { -0.3, 0.7, 2.2 }, { 0.3, 0.45, 2 } },
				Look = { { 0, 0, 0 } },
				Fov = { 46, 40 },
				Roll = { -14, -6 },
			},
			{
				At = 0.74,
				On = "Feet",
				Eye = { { -5, 0.5, -4 }, { -7.6, 2.6, -6 } },
				Look = { { 0.2, 1, 0.5 }, { 0.4, 1.4, 1 } },
				Fov = { 56, 72 },
				Roll = { 6, 10 },
			},
		},
		Camera = {
			Stay = 0.34,
			Catch = 0.5,
			Recoil = 5,
			MaxGap = 12,
			Near = 0.72,
			LaunchFov = 110,
			FlightFov = 92,
			FovIn = 0.07,
			FovOut = 0.8,
			Rumble = 0.09,
			SpeedLines = 3,
		},
		Shakes = {
			{ At = 0.62, Amplitude = 0.3, Seconds = 0.6, Frequency = 30 },
			{ At = 0.3, Amplitude = 0.45, Seconds = 0.3, Frequency = 28 },
			{ At = 0, Amplitude = 1.4, Seconds = 0.7, Frequency = 20 },
		},
		Rings = {
			{
				At = 0.6,
				Radius = 3,
				Slabs = 9,
				Width = { 1.1, 1.8 },
				Depth = { 1.1, 1.8 },
				Thickness = 0.6,
				Tilt = { 16, 30 },
				Rise = { 0, 0.25 },
			},
			{
				At = 0.3,
				Radius = 6.2,
				Slabs = 15,
				Width = { 1.7, 2.9 },
				Depth = { 1.8, 3 },
				Thickness = 1,
				Tilt = { 30, 50 },
				Rise = { 0.3, 0.9 },
			},
			{
				At = 0.02,
				Radius = 10.5,
				Slabs = 21,
				Width = { 2.4, 4.2 },
				Depth = { 2.4, 4.4 },
				Thickness = 1.5,
				Tilt = { 42, 70 },
				Rise = { 0.5, 1.6 },
			},
		},
		Cracks = { At = 0.62, Size = 30, GrowSeconds = 0.58, Glow = 1, Pit = 9 },
		Stay = 3,
		Bits = { At = 0.02, Count = 40, Size = { 0.3, 1.3 }, Speed = { 36, 85 }, Seconds = 1.4 },
		Float = { At = 0.6, Count = 20, Size = { 0.25, 0.9 }, Radius = { 3, 9 }, Height = { 0.8, 5 } },
		Dust = { At = 0.02, Count = 30, Ring = 17, Size = { 2, 5.4 }, Speed = { 24, 46 } },
		Waves = {
			{ On = "Ground", From = 5, To = 60, Seconds = 0.6, Delay = 0, Ahead = 0 },
			{ On = "Ground", From = 4, To = 38, Seconds = 0.5, Delay = 0.12, Ahead = 0 },
			{ On = "Air", From = 3, To = 24, Seconds = 0.4, Delay = 0, Ahead = 5 },
			{ On = "Air", From = 3, To = 18, Seconds = 0.36, Delay = 0.1, Ahead = 18 },
		},
		Wind = { Streaks = 14, TailRadius = 4.4, Length = 11, Transparency = 0.1, GlideTransparency = 0.5 },
		Cone = {
			{ Back = -1.2, Size = 3.4, Transparency = 0.3 },
			{ Back = 1.4, Size = 6.2, Transparency = 0.5 },
			{ Back = 4.4, Size = 9.6, Transparency = 0.7 },
		},
		Trail = { Lifetime = 0.12, Tint = 1 },
		Glints = {
			{ At = 1.62, On = "Eyes", Size = 1.9, Seconds = 0.34 },
			{ At = 0.86, On = "Tip", Size = 1.8, Seconds = 0.3 },
		},
		BladeGlow = 0.95,
		Arcs = { At = 1.3, Count = 12, Flight = 8, Width = 1.4 },
		Light = { At = 1.6, Brightness = 3, Range = 18, Flight = 2.5 },
		Impact = { At = 0.07, Seconds = 0.06, Fade = 0.4, Bloom = 0.3 },
		Pillar = { Height = 160, Width = 9, Seconds = 1.1 },
		Aura = { Fill = 0.72, Outline = 0.1 },
		Sounds = {
			{ At = 1.62, Name = "train_flick", Speed = 0.8 },
			{ At = 1.25, Name = "blade_draw", Speed = 0.85 },
			{ At = 0.6, Name = "train_crack", Speed = 0.6 },
			{ At = 0.3, Name = "train_ground", Speed = 0.8 },
			{ At = 0.02, Name = "train_ground", Speed = 0.6 },
			{ At = 0, Name = "train_shock", Speed = 0.7 },
			{ At = 0, Name = "train_dash", Speed = 0.75 },
			{ At = 0, Name = "jump_charge_release", Speed = 1 },
		},
	},
} :: { Tier }

-- Numéro du palier (1 à 4) d'un saut de `distance` studs, dans un couloir ouvert sur `laneLength` studs
function DashTiers.forDistance(distance: number, laneLength: number): number
	local found = 1
	for index, tier in DashTiers.List do
		if distance >= tier.From * laneLength then
			found = index
		end
	end
	return found
end

-- Palier reçu du réseau : toujours un palier valide
function DashTiers.get(index: any): Tier
	return DashTiers.List[tonumber(index) or 1] or DashTiers.List[1]
end

return DashTiers
