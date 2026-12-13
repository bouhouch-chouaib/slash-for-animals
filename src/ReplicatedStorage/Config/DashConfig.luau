--!strict
-- Décollage du mode Sniper, façon anime (doc 07 §B2) : se tend, s'accroupit poing au sol, le sol éclate,
-- il part en diagonale corps tendu, puis file bras en arrière jusqu'au ralenti. Aucun effet sur le
-- résultat : le point d'arrivée et les durées viennent du serveur (Config/Launch.Sniper).
-- Poses : DashController/DashPose. Effets : DashController/DashFx. Trajectoire : Shared/SniperMath.launch.

local DashConfig = {}

-- Pose. Angles en degrés : x > 0 lève le membre vers l'avant (x < 0 : buste penché en avant, bras vers
-- l'arrière, genou plié), y > 0 tourne vers la gauche, z > 0 écarte vers la droite.
-- Longueurs en parts de la longueur de jambe : la même pose va aux petits et aux grands avatars.
export type Vec3 = { number }
export type Foot = { X: number, Z: number, Heel: number } -- sur le sol ; Z < 0 : devant ; Heel : talon levé
export type Pose = {
	Down: number, -- le bassin descend…
	Ahead: number, -- …et avance
	Lean: number, -- tout le corps penché en avant
	Turn: number, -- bassin tourné vers la gauche
	Waist: Vec3,
	Neck: Vec3,
	RightShoulder: Vec3,
	RightElbow: Vec3,
	RightWrist: Vec3,
	LeftShoulder: Vec3,
	LeftElbow: Vec3,
	LeftWrist: Vec3,
	RightHip: Vec3,
	RightKnee: Vec3,
	RightAnkle: Vec3,
	LeftHip: Vec3,
	LeftKnee: Vec3,
	LeftAnkle: Vec3,
	Planted: number, -- 1 : pieds posés au sol (RightFoot, LeftFoot) ; 0 : jambes aux angles ci-dessus
	RightFoot: Foot,
	LeftFoot: Foot,
	Fist: number, -- 1 : poing droit posé au sol (FistAt)
	FistAt: { X: number, Z: number },
}

-- Durées (s). Les trois premières tiennent dans l'élan compté par le serveur (Launch.Sniper.WindupSeconds) :
-- elles finissent pile au décollage, le temps qui reste avant est la mise en tension
DashConfig.Timing = {
	ReadyBlend = 0.2, -- de l'animation en cours à la mise en tension
	Crouch = 0.25, -- il s'accroupit (Quint Out)
	Hold = 0.16, -- compression tenue…
	Ignite = 0.1, -- …dont, juste avant le départ, le sol qui éclate
	Launch = 0.3, -- poussée en diagonale
	LaunchBlend = 0.1, -- le corps se déplie (Exponential Out)
	GlideBlend = 0.3, -- de la poussée à la silhouette de vol
}

-- Poussée du départ (studs), puis il rejoint le point décidé par le serveur
DashConfig.Force = {
	Forward = 15,
	Up = 11, -- il passe sous les arches (Config/World.Lane.ArchHeight), caméra comprise (SniperTest)
	MaxShare = 0.4, -- saut très court : la poussée ne prend pas plus de cette part de la distance
	EaseIn = 1.7, -- après la poussée, la vitesse monte (> 1)…
	EaseOut = 2.4, -- …puis retombe avant le ralenti (> 1)
}

DashConfig.Poses = {
	-- Debout, un peu ramassé, poings serrés
	Ready = {
		Down = 0.1,
		Ahead = 0,
		Lean = 8,
		Turn = -8,
		Waist = { -8, 4, 0 },
		Neck = { 8, 4, 0 },
		RightShoulder = { 12, 0, 14 },
		RightElbow = { 42, 0, 0 },
		RightWrist = { 0, 0, 0 },
		LeftShoulder = { 18, 0, -14 },
		LeftElbow = { 46, 0, 0 },
		LeftWrist = { 0, 0, 0 },
		RightHip = { 10, 0, 4 },
		RightKnee = { -20, 0, 0 },
		RightAnkle = { 10, 0, 0 },
		LeftHip = { 10, 0, -4 },
		LeftKnee = { -20, 0, 0 },
		LeftAnkle = { 10, 0, 0 },
		Planted = 1,
		RightFoot = { X = 0.26, Z = 0.16, Heel = 8 },
		LeftFoot = { X = -0.26, Z = -0.16, Heel = 0 },
		Fist = 0,
		FistAt = { X = 0.3, Z = -0.5 },
	},
	-- Ramassé au plus bas, buste à ~45°, poing droit planté, bras gauche tiré derrière lui
	Crouch = {
		Down = 0.66,
		Ahead = -0.05,
		Lean = 36,
		Turn = 16,
		Waist = { -14, 10, 0 },
		Neck = { 40, -14, 0 },
		RightShoulder = { 60, 0, 8 },
		RightElbow = { 10, 0, 0 },
		RightWrist = { 0, 0, 0 },
		LeftShoulder = { -80, 0, -34 },
		LeftElbow = { 12, 0, 0 },
		LeftWrist = { 0, 0, 0 },
		RightHip = { 60, 0, 0 },
		RightKnee = { -110, 0, 0 },
		RightAnkle = { 20, 0, 0 },
		LeftHip = { 100, 0, 0 },
		LeftKnee = { -110, 0, 0 },
		LeftAnkle = { 20, 0, 0 },
		Planted = 1,
		RightFoot = { X = 0.34, Z = 0.95, Heel = 60 },
		LeftFoot = { X = -0.4, Z = -0.56, Heel = 0 },
		Fist = 1,
		FistAt = { X = 0.36, Z = -0.74 },
	},
	-- Déplié d'un coup dans l'axe du départ (45°), jambes traînantes, bras plaqués en arrière
	Launch = {
		Down = 0,
		Ahead = 0,
		Lean = 45,
		Turn = 0,
		Waist = { 8, 0, 0 },
		Neck = { 32, 0, 0 },
		RightShoulder = { -38, 0, 16 },
		RightElbow = { 8, 0, 0 },
		RightWrist = { -10, 0, 0 },
		LeftShoulder = { -38, 0, -16 },
		LeftElbow = { 8, 0, 0 },
		LeftWrist = { -10, 0, 0 },
		RightHip = { -10, 0, 1 },
		RightKnee = { -4, 0, 0 },
		RightAnkle = { -48, 0, 0 },
		LeftHip = { -2, 0, -1 },
		LeftKnee = { -14, 0, 0 },
		LeftAnkle = { -48, 0, 0 },
		Planted = 0,
		RightFoot = { X = 0.34, Z = 0.95, Heel = 60 },
		LeftFoot = { X = -0.4, Z = -0.56, Heel = 0 },
		Fist = 0,
		FistAt = { X = 0.36, Z = -0.74 },
	},
	-- Silhouette de vol : presque à plat, bras le long du corps vers l'arrière, jambes jointes
	Glide = {
		Down = 0,
		Ahead = 0,
		Lean = 80,
		Turn = 0,
		Waist = { 10, 0, 0 },
		Neck = { 52, 0, 0 },
		RightShoulder = { -22, 0, 10 },
		RightElbow = { 4, 0, 0 },
		RightWrist = { -8, 0, 0 },
		LeftShoulder = { -22, 0, -10 },
		LeftElbow = { 4, 0, 0 },
		LeftWrist = { -8, 0, 0 },
		RightHip = { -6, 0, -1 },
		RightKnee = { -3, 0, 0 },
		RightAnkle = { -55, 0, 0 },
		LeftHip = { -4, 0, 1 },
		LeftKnee = { -6, 0, 0 },
		LeftAnkle = { -55, 0, 0 },
		Planted = 0,
		RightFoot = { X = 0.34, Z = 0.95, Heel = 60 },
		LeftFoot = { X = -0.4, Z = -0.56, Heel = 0 },
		Fist = 0,
		FistAt = { X = 0.36, Z = -0.74 },
	},
} :: { [string]: Pose }

-- Caméra : elle descend près du sol pendant l'accroupi, reste là quand il part, puis le rattrape.
-- Studs depuis le centre du perso au départ : Side à droite, Back derrière, LookSide / LookAhead : point visé
DashConfig.Camera = {
	Low = { Side = 5.2, Height = -0.7, Back = 5.6, LookSide = 0.9, LookHeight = -0.9, LookAhead = 1.6, Fov = 62 },
	Stay = 0.05, -- elle reste au sol ce temps après le départ…
	Catch = 0.45, -- …puis le rattrape en autant…
	MaxGap = 13, -- …sans jamais être à plus de ça de lui (studs) : on voit sa pose de départ
	LaunchFov = 96, -- coup de champ au départ, qui revient à Launch.SniperShow.FlightFov
	FovIn = 0.1,
	FovOut = 0.45,
	Shake = { Amplitude = 0.5, Seconds = 0.35, Frequency = 26 }, -- le sol éclate
	LaunchShake = { Amplitude = 0.3, Seconds = 0.3, Frequency = 24 },
}

-- Le sol éclate : dalles soulevées en couronne autour de lui
DashConfig.Crater = {
	Radius = 3.6, -- studs, jusqu'au milieu des dalles
	Slabs = 11,
	Width = { 1.3, 2.1 },
	Depth = { 1.3, 2.2 },
	Thickness = 0.6, -- terre, sous une plaque de la couleur du sol
	TopThickness = 0.16,
	Tilt = { 24, 46 }, -- inclinaison vers l'extérieur (degrés)
	Rise = { 0.15, 0.55 },
	Soil = { "#8A5A3A", "#744A30", "#9C6A46" },
	RiseSeconds = 0.09,
	StaySeconds = 1.6,
	SinkSeconds = 0.5,
	CrackSize = 10, -- fissures peintes au sol
	CrackColor = "#2A1A14",
	Debris = { Count = 16, Size = { 0.18, 0.5 }, Speed = { 22, 46 }, Seconds = 0.9 },
}

DashConfig.Dust = {
	Color = "#EADBC6",
	Count = 18,
	Ring = 7, -- couronne d'où elle part (diamètre, studs) : le perso reste visible au milieu
	Size = { 1.4, 4.2 },
	Speed = { 14, 30 },
	Drag = 5,
	Lifetime = { 0.45, 0.8 },
	Transparency = 0.15,
}

-- Onde de choc : une au sol, une traversée par le joueur dans l'axe du départ
DashConfig.Shockwave = {
	Color = "#FFFFFF",
	Ground = { From = 3, To = 26, Seconds = 0.38 },
	Air = { From = 2, To = 15, Seconds = 0.32, Ahead = 4 },
	Transparency = 0.05,
}

-- Cône de vent autour du torse : des filaments de lumière tendus du nez vers l'arrière
DashConfig.Wind = {
	Streaks = 12,
	Color = "#FFFFFF",
	Nose = 1.5, -- pointe, devant le torse (studs)
	NoseRadius = 1.1,
	Length = 7,
	TailRadius = 4.6,
	Curve = 0.12, -- cambrure des filaments (0 : droits) : vus de derrière, ils doivent rester des traits
	Width = { 0.3, 0.8 },
	Transparency = 0.15,
	GlideTransparency = 0.6, -- plus discret en vol
	FadeIn = 0.08,
	Spin = 200, -- degrés par seconde
	FullSpeed = 90, -- studs/s : en dessous, le vent s'efface
}

-- Traînée du corps (aspect : Config/Choreo.DashTrail) : courte, il vole à plus de 150 studs/s et la caméra
-- le suit de près
DashConfig.Trail = { Lifetime = 0.07 }

-- Autres joueurs : vus de plus loin que ça (studs), rien n'est joué
DashConfig.ViewDistance = 250

-- Images dessinées par tools/vfx/dash_textures.py
DashConfig.Textures = {
	Cracks = "rbxassetid://133457597484970",
	Dust = "rbxassetid://79083586271748", -- planche 4x4
	Ring = "rbxassetid://94642582551134",
}

return DashConfig
