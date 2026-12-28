--!strict
-- Décollage du mode Sniper, façon anime (doc 07 §B2) : ce que les 4 variantes ont en commun (poses,
-- matières, images). Ce qui change selon la lame et la jauge est dans Config/DashTiers. Aucun effet sur le
-- résultat : le point d'arrivée vient du serveur.
-- Poses : DashController/DashPose. Effets : DashController/DashFx et DashLights.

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
	-- Main qui tient la lame : 1, elle est en GripAt, depuis l'épaule droite, en longueurs de bras
	-- { à droite, en haut, vers l'arrière }, quelle que soit l'inclinaison du corps
	Grip: number,
	GripAt: Vec3,
	Carry: number, -- 1 : GripAt et Blade tournent avec le bassin (Turn) : la lame suit une toupie
	Second: number, -- 1 : la main gauche serre aussi la garde (doubles lames : geste en miroir)
	Wield: number, -- 1 : le poignet oriente la lame vers Blade { à droite, en haut, vers l'arrière }
	Blade: Vec3,
}

-- Durées (s) communes ; celles de l'élan sont dans Config/DashTiers
DashConfig.Timing = {
	ReadyBlend = 0.2, -- de l'animation en cours à la mise en tension
	Launch = 0.3, -- poussée en diagonale
	LaunchBlend = 0.1, -- le corps se déplie (Exponential Out)
	GlideBlend = 0.3, -- de la poussée à la silhouette de vol
}

local poses: { [string]: Pose } = {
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
		Grip = 0,
		GripAt = { 0.1, -0.8, 0.2 },
		Carry = 0,
		Second = 0,
		Wield = 1,
		Blade = { 0.25, -0.35, -1 },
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
		Grip = 0,
		GripAt = { 0.1, -0.8, 0.4 },
		Carry = 0,
		Second = 0,
		Wield = 1,
		Blade = { 0.75, 0.28, 0.8 },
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
		Grip = 0,
		GripAt = { 0.2, -0.6, 0.7 },
		Carry = 0,
		Second = 0,
		Wield = 1,
		Blade = { 0.2, -0.5, 1 },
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
		Grip = 0,
		GripAt = { 0.2, -0.3, 0.9 },
		Carry = 0,
		Second = 0,
		Wield = 1,
		Blade = { 0.14, 0.1, 1 },
	},
}

-- Pose qui part d'une autre (de cette liste, ou de `set` : Config/ThrowPoses)
local function from(base: string, changes: { [string]: any }, set: { [string]: Pose }?): Pose
	local made: any = table.clone((set and set[base] or poses[base]) :: any)
	for key, value in changes do
		made[key] = value
	end
	return made
end

-- Palier 1 : penché en avant, la lame tirée contre la hanche droite, main gauche en garde
poses.Draw = from("Ready", {
	Down = 0.32,
	Ahead = 0.05,
	Lean = 26,
	Turn = -18,
	Waist = { -8, -12, 0 },
	Neck = { 26, 26, 0 },
	LeftShoulder = { 46, 0, -12 },
	LeftElbow = { 46, 0, 0 },
	RightFoot = { X = 0.3, Z = 0.62, Heel = 34 },
	LeftFoot = { X = -0.28, Z = -0.4, Heel = 0 },
	Grip = 1,
	GripAt = { 0.12, -0.68, 0.34 },
	Blade = { 0.2, -0.12, 1 },
})
-- Palier 3 : très bas, les deux mains serrées sur la garde, lame tirée loin derrière
poses.DrawDeep = from("Draw", {
	Down = 0.58,
	Ahead = 0.02,
	Lean = 38,
	Turn = -30,
	Waist = { -10, -16, 0 },
	Neck = { 36, 38, 0 },
	RightFoot = { X = 0.4, Z = 0.9, Heel = 52 },
	LeftFoot = { X = -0.38, Z = -0.56, Heel = 0 },
	GripAt = { 0.02, -0.62, 0.22 },
	Second = 1,
	Blade = { 0.26, 0.08, 1 },
})
-- Palier 4, d'abord : droit, lame à l'horizontale devant le visage, les yeux juste au-dessus
poses.Vow = from("Ready", {
	Down = 0.14,
	Lean = 4,
	Turn = 0,
	Waist = { -4, 0, 0 },
	Neck = { -6, 0, 0 },
	LeftShoulder = { 78, 0, -6 },
	LeftElbow = { 74, 0, 0 },
	RightFoot = { X = 0.34, Z = 0.2, Heel = 6 },
	LeftFoot = { X = -0.34, Z = -0.2, Heel = 0 },
	Grip = 1,
	GripAt = { 0.06, 0.2, -0.5 },
	Blade = { -1, 0.06, -0.06 },
})
-- …puis il s'enfonce, la lame arrachée en arrière
poses.Sink = from("DrawDeep", {
	Down = 0.74,
	Lean = 46,
	Turn = -34,
	Neck = { 46, 42, 0 },
	RightFoot = { X = 0.46, Z = 1.02, Heel = 60 },
	LeftFoot = { X = -0.46, Z = -0.62, Heel = 0 },
	Blade = { 0.3, 0.16, 1 },
})
-- Palier 3 en vol : étiré dans l'axe de la vitesse
poses.Stretch = from("Glide", {
	Lean = 86,
	Waist = { 4, 0, 0 },
	Neck = { 60, 0, 0 },
	RightShoulder = { -10, 0, 6 },
	LeftShoulder = { -10, 0, -6 },
	RightHip = { 0, 0, -2 },
	RightKnee = { 0, 0, 0 },
	LeftHip = { 2, 0, 2 },
	LeftKnee = { -2, 0, 0 },
	Blade = { 0.08, 0.06, 1 },
})
-- Palier 4 au départ : la lame devant, il perce l'air derrière elle
poses.Pierce = from("Launch", {
	Lean = 66,
	Waist = { 6, 10, 0 },
	Neck = { 44, -8, 0 },
	LeftShoulder = { -24, 0, -12 },
	Grip = 1,
	GripAt = { 0.3, 0.4, -0.85 },
	Blade = { 0.24, 0.5, -1 },
})
poses.PierceGlide = from("Stretch", {
	Lean = 84,
	Waist = { 4, 10, 0 },
	Neck = { 56, -8, 0 },
	Grip = 1,
	GripAt = { 0.4, 0.3, -0.85 },
	Blade = { 0.34, 0.2, -1 },
})
DashConfig.Poses = poses
DashConfig.from = from

-- Le sol éclate : dalles soulevées en couronnes autour de lui (tailles : Config/DashTiers)
DashConfig.Crater = {
	TopThickness = 0.16, -- plaque de la couleur du sol, sur la terre
	Soil = { "#8D93AD", "#A3A8BF", "#777E9C" }, -- ombre bleu lavande : la terre brune passait pour du sang séché
	RiseSeconds = 0.09,
	SinkSeconds = 0.5,
	CrackColor = "#46507A", -- fissures peintes au sol…
	PitColor = "#333B5E", -- …et le fond du trou
	PixelsPerStud = 24,
	GlowBrightness = 2.2,
	Clear = 34, -- degrés : rien ne s'élève entre la caméra et lui, de chaque côté de son axe
	FloatColor = "#C9DBFF", -- brins de lumière suspendus autour de lui (plus de cubes de terre)
	FloatRise = 0.5, -- ils montent en autant (s)
	FloatSpeed = { 60, 130 }, -- …et partent en arrière à cette vitesse (studs/s)
}

DashConfig.Dust = {
	Color = "#F4F1EA",
}

-- Ondes de choc : au sol, ou traversées par le joueur dans l'axe du départ
DashConfig.Shockwave = { Color = "#FFFFFF", Transparency = 0.05 }

-- Cône de vent autour du torse : des filaments de lumière tendus du nez vers l'arrière
DashConfig.Wind = {
	Color = "#FFFFFF",
	Nose = 1.5, -- pointe, devant le torse (studs)
	NoseRadius = 1.1,
	Curve = 0.12, -- cambrure des filaments (0 : droits) : vus de derrière, ils doivent rester des traits
	Width = { 0.3, 0.8 },
	FadeIn = 0.08,
	Spin = 200, -- degrés par seconde
	FullSpeed = 90, -- studs/s : en dessous, le vent s'efface
}

-- Arcs d'énergie autour des jambes et de la lame
DashConfig.Arcs = {
	EverySeconds = 0.05, -- ils changent de place à ce rythme…
	Show = 0.7, -- …et ne sont allumés que cette part du temps
	Reach = 1.3, -- écart au corps (studs)
	Transparency = 0.05,
}

-- Image noir et blanc au départ
-- Pale : le clair de l'image d'impact, de la couleur de la lame (0) au blanc (1)
DashConfig.Impact =
	{ Pale = 0.25, Contrast = 1.4, Brightness = 0.12, Flash = 0.2, BloomSize = 40, BloomThreshold = 0.9 }

-- Couleur des lumières sans lame ; sinon celle de la lame (Config/BladeAuras.Edges)
DashConfig.DefaultTint = "#8FEEFF"

-- Autres joueurs : vus de plus loin que ça (studs), rien n'est joué
DashConfig.ViewDistance = 250

-- Images dessinées par tools/vfx/dash_textures.py et dash_tier_textures.py
DashConfig.Textures = {
	Cracks = "rbxassetid://133457597484970",
	Dust = "rbxassetid://79083586271748", -- planche 4x4
	Ring = "rbxassetid://94642582551134",
	Arc = "rbxassetid://106965763506472",
	Flare = "rbxassetid://113824219574112",
	Pillar = "rbxassetid://117170924381296",
	Pit = "rbxassetid://123890616731407",
}

return DashConfig
