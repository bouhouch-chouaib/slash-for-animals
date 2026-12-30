--!strict
-- Un joueur en acteur, pour la fin du boss (doc 14 §5) : son avatar, avec un visage de la boutique Roblox, joué à la main.
-- Chaque membre est ancré et posé à chaque image, à la même heure que la caméra : ni physique, ni image de retard. Les mains
-- vont droit à leur place (deux os), le reste suit des angles. Poses et visages : Config/BossFinale.
--
-- Une pose ne contient que des vecteurs, dans le repère du personnage (il regarde -Z, sa droite est +X) :
--   Hips, Waist, Neck, LegR, LegL, KneeR, KneeL : degrés ; X lève vers l'avant, Y tourne vers sa gauche, Z penche
--   Sink : déplace le bassin (studs) ; HandR, HandL : place du poignet depuis la taille ; PoleR, PoleL : où part le coude

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Config.BossFinale)
local Rig = require(ReplicatedStorage.Shared.Rig)

export type Pose = { [string]: Vector3 }
export type Key = { Time: number, Ease: string?, Pose: Pose }
export type Puppet = {
	Model: Model,
	Head: CFrame, -- à jour après Pose
	Chest: CFrame,
	HandR: CFrame,
	Pose: (self: Puppet, feet: CFrame, pose: Pose) -> (),
	Hide: (self: Puppet) -> (),
	Destroy: (self: Puppet) -> (),
}

local Puppet = {}

local AWAY = CFrame.new(0, 6000, 0)
local BODY = Config.Body
local LIMBS = {
	{ "UpperTorso", "Waist", "LowerTorso" },
	{ "Head", "Neck", "UpperTorso" },
	{ "RightUpperArm", "RightShoulder", "UpperTorso" },
	{ "RightLowerArm", "RightElbow", "RightUpperArm" },
	{ "RightHand", "RightWrist", "RightLowerArm" },
	{ "LeftUpperArm", "LeftShoulder", "UpperTorso" },
	{ "LeftLowerArm", "LeftElbow", "LeftUpperArm" },
	{ "LeftHand", "LeftWrist", "LeftLowerArm" },
	{ "RightUpperLeg", "RightHip", "LowerTorso" },
	{ "RightLowerLeg", "RightKnee", "RightUpperLeg" },
	{ "RightFoot", "RightAnkle", "RightLowerLeg" },
	{ "LeftUpperLeg", "LeftHip", "LowerTorso" },
	{ "LeftLowerLeg", "LeftKnee", "LeftUpperLeg" },
	{ "LeftFoot", "LeftAnkle", "LeftLowerLeg" },
}
local ANGLES = {
	Waist = "Waist",
	Neck = "Neck",
	RightHip = "LegR",
	RightKnee = "KneeR",
	LeftHip = "LegL",
	LeftKnee = "KneeL",
	RightAnkle = "FootR",
	LeftAnkle = "FootL",
}

----------------------------------------------------------------------------------------------------
-- Courbes

local function ease(kind: string?, u: number): number
	if kind == "In" then
		return u * u * u
	elseif kind == "Out" then
		return 1 - (1 - u) ^ 3
	elseif kind == "Back" then
		-- Dépasse, puis se pose
		local v = u - 1
		return 1 + 2.4 * v ^ 3 + 1.4 * v * v
	elseif kind == "Linear" then
		return u
	end
	return u * u * (3 - 2 * u)
end
Puppet.ease = ease

-- Valeur d'une partie du corps : une clé qui n'en parle pas la laisse comme avant
local function value(keys: { Key }, name: string, time: number): Vector3
	local from, to = Config.Rest[name] or Vector3.zero, nil :: Vector3?
	local a, b, kind = 0, 0, nil :: string?
	for _, key in keys do
		local wanted = key.Pose[name]
		if wanted then
			if key.Time <= time then
				from, a = wanted, key.Time
			else
				to, b, kind = wanted, key.Time, key.Ease
				break
			end
		end
	end
	if not to then
		return from
	end
	return from:Lerp(to, ease(kind, (time - a) / (b - a)))
end

-- La pose d'une suite de clés. Tout ne part pas en même temps : la tête et les mains traînent un peu derrière le buste
function Puppet.sample(keys: { Key }, time: number): Pose
	local pose: Pose = {}
	for name in Config.Rest do
		pose[name] = value(keys, name, math.max(time - (Config.Lag[name] or 0), 0))
	end
	return pose
end

-- Il respire et ne se fige jamais. `force` : 1 au calme, plus s'il est essoufflé
function Puppet.breathe(pose: Pose, time: number, force: number): Pose
	local breath = math.sin(time * Config.Breath.Speed) * force
	local drift = math.noise(time * 0.7, 3.1) * 2
	pose.Waist += Vector3.new(breath * Config.Breath.Chest, drift, 0)
	pose.Neck += Vector3.new(-breath * Config.Breath.Chest * 0.6, drift * 1.5, math.noise(time * 0.6, 8.4) * 3)
	pose.HandR += Vector3.yAxis * breath * Config.Breath.Hand
	pose.HandL += Vector3.yAxis * breath * Config.Breath.Hand
	return pose
end

----------------------------------------------------------------------------------------------------
-- L'avatar

local function angles(v: Vector3): CFrame
	return CFrame.fromEulerAnglesYXZ(math.rad(v.X), math.rad(v.Y), math.rad(v.Z))
end

-- Le visage : une tête de la boutique, ses sourcils et son expression. La couleur de peau et la tenue restent les siennes
local function dressed(source: HumanoidDescription, mood: string): HumanoidDescription
	local face = Config.Faces[mood]
	local wanted = source:Clone()
	wanted.Head, wanted.Face, wanted.MoodAnimation = face.Head, 0, face.Mood
	local worn = wanted:GetAccessories(true)
	for index = #worn, 1, -1 do
		if worn[index].AccessoryType == Enum.AccessoryType.Eyebrow then
			table.remove(worn, index)
		end
	end
	if face.Brows then
		table.insert(
			worn,
			{ AssetId = face.Brows, AccessoryType = Enum.AccessoryType.Eyebrow, IsLayered = true, Order = 1 }
		)
	end
	wanted:SetAccessories(worn, true)
	return wanted
end

-- Hors ligne ou refusé par Roblox : son perso tel qu'il est
local function copy(character: Model): Model?
	local before = character.Archivable
	character.Archivable = true
	local made = character:Clone()
	character.Archivable = before
	return made
end

-- Attend Roblox (0,4 s environ) : à demander bien avant de le montrer
function Puppet.new(player: Player, mood: string): Puppet?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid then
		return nil
	end
	local model: Model? = nil
	local ok = pcall(function()
		model = (Players :: any):CreateHumanoidModelFromDescriptionAsync(
			dressed(humanoid:GetAppliedDescription(), mood),
			Enum.HumanoidRigType.R15
		)
	end)
	if not ok or not model then
		model = copy(character)
	end
	if not model or not model:FindFirstChild("LowerTorso") then
		return nil
	end

	local own = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	own.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	own.EvaluateStateMachine = false
	local animate = model:FindFirstChild("Animate")
	local moodHolder = animate and animate:FindFirstChild("mood")
	local expression = moodHolder and moodHolder:FindFirstChildWhichIsA("Animation", true)
	if expression then
		expression.Parent = model
	end
	for _, item in model:GetDescendants() do
		if item:IsA("LuaSourceContainer") or item:IsA("Tool") or item:IsA("BillboardGui") or item:IsA("Sound") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
			item.LocalTransparencyModifier = 0
		end
	end

	-- Même taille pour tous à l'écran : les cadrages sont faits pour elle
	local function centre(part: string, seen: { [string]: CFrame }): CFrame
		return seen[part] or CFrame.identity
	end
	local function rest(): { [string]: CFrame }
		local seen: { [string]: CFrame } = { LowerTorso = CFrame.identity }
		for _, limb in LIMBS do
			local joint = Rig.joint(model :: Model, limb[1], limb[2])
			if joint then
				local a, b = Rig.frames(joint)
				seen[limb[1]] = centre(limb[3], seen) * a * b:Inverse()
			end
		end
		return seen
	end
	local function lowest(seen: { [string]: CFrame }): number
		local low = 0
		for _, name in { "RightFoot", "LeftFoot" } do
			local foot = (model :: Model):FindFirstChild(name)
			if foot and foot:IsA("BasePart") and seen[name] then
				low = math.min(low, seen[name].Position.Y - foot.Size.Y / 2)
			end
		end
		return low
	end
	local seen = rest()
	local tall = centre("Head", seen).Position.Y - lowest(seen)
	if tall > 0.5 then
		model:ScaleTo(model:GetScale() * BODY.Head / tall)
	end
	seen = rest()
	local hips = -lowest(seen)

	type Bone = { Part: BasePart, Name: string, Parent: string, A: CFrame, B: CFrame }
	local bones: { Bone } = {}
	for _, limb in LIMBS do
		local part = model:FindFirstChild(limb[1])
		local joint = Rig.joint(model, limb[1], limb[2])
		if part and part:IsA("BasePart") and joint then
			local a, b = Rig.frames(joint)
			table.insert(bones, { Part = part, Name = limb[2], Parent = limb[3], A = a, B = b })
		end
	end
	local base = model:FindFirstChild("LowerTorso") :: BasePart
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local parts: { BasePart } = { root, base }
	for _, bone in bones do
		table.insert(parts, bone.Part)
	end
	for _, part in parts do
		part.Anchored = true
	end
	model.Name = "FinaleActor"
	model:PivotTo(AWAY)
	model.Parent = Workspace

	local animator = own:FindFirstChildOfClass("Animator")
	if animator and expression and expression:IsA("Animation") then
		pcall(function()
			local track = animator:LoadAnimation(expression)
			track.Looped = true
			track:Play(0)
		end)
	end

	-- Bras : longueurs, et sens de l'os au repos
	local function span(shoulder: string, elbow: string, wrist: string): (Bone?, Bone?, Vector3, Vector3)
		local upper, lower, hand = nil :: Bone?, nil :: Bone?, nil :: Bone?
		for _, bone in bones do
			if bone.Name == shoulder then
				upper = bone
			elseif bone.Name == elbow then
				lower = bone
			elseif bone.Name == wrist then
				hand = bone
			end
		end
		if not upper or not lower or not hand then
			return nil, nil, -Vector3.yAxis, -Vector3.yAxis
		end
		return upper, lower, (upper.B:Inverse() * lower.A).Position, (lower.B:Inverse() * hand.A).Position
	end
	local arms = {}
	for side, names in
		{ R = { "RightShoulder", "RightElbow", "RightWrist" }, L = { "LeftShoulder", "LeftElbow", "LeftWrist" } }
	do
		local upper, lower, one, two = span(names[1], names[2], names[3])
		arms[side] = { Upper = upper, Lower = lower, One = one, Two = two }
	end

	-- Amène l'axe de l'os (au repos) sur `way`, la charnière du coude sur `hinge`
	local function aim(from: Vector3, way: Vector3, hinge: Vector3): CFrame
		local y = -way
		local z = hinge:Cross(y).Unit
		local turned = CFrame.fromMatrix(Vector3.zero, y:Cross(z).Unit, y, z)
		local down = -Vector3.yAxis
		local flat = from.Unit
		local axis = flat:Cross(down)
		if axis.Magnitude < 1e-3 then
			return turned
		end
		return turned * CFrame.fromAxisAngle(axis.Unit, math.asin(math.clamp(axis.Magnitude, -1, 1)))
	end

	local puppet = { Model = model, Head = AWAY, Chest = AWAY, HandR = AWAY } :: Puppet
	local places = table.create(#parts)

	function puppet:Pose(feet: CFrame, pose: Pose)
		local moves: { [string]: CFrame } = {
			LowerTorso = feet * CFrame.new(pose.Sink) * CFrame.new(0, hips, 0) * angles(pose.Hips),
		}
		-- Le bras plie en deux os vers sa cible ; `waist` : le repère où elle est donnée
		local reached: { [string]: CFrame } = {}
		local function reach(side: string, waist: CFrame, chest: CFrame)
			local arm = arms[side]
			local upper, lower = arm.Upper, arm.Lower
			if not upper or not lower then
				return
			end
			local sign = if side == "R" then 1 else -1
			local shoulder = chest * upper.A
			local a, b = arm.One.Magnitude, arm.Two.Magnitude
			-- Les places sont écrites pour un corps type : reportées depuis sa vraie épaule, à la longueur de son bras
			local asked = pose[`Hand{side}`] - Vector3.new(BODY.Shoulder.X * sign, BODY.Shoulder.Y, BODY.Shoulder.Z)
			local mine = waist:PointToObjectSpace(shoulder.Position)
			local target = waist * (mine + asked * ((a + b) / BODY.Arm))
			local way = target - shoulder.Position
			local far = math.clamp(way.Magnitude, math.abs(a - b) + 0.05, (a + b) * 0.995)
			local dir = if way.Magnitude > 1e-3 then way.Unit else -waist.UpVector
			local pole = waist:VectorToWorldSpace(pose[`Pole{side}`])
			local out = pole - dir * pole:Dot(dir)
			out = if out.Magnitude > 1e-3 then out.Unit else waist.LookVector
			local along = (a * a - b * b + far * far) / (2 * far)
			local elbow = shoulder.Position + dir * along + out * math.sqrt(math.max(a * a - along * along, 0))
			local d1 = (elbow - shoulder.Position).Unit
			local d2 = (shoulder.Position + dir * far - elbow).Unit
			local hinge = d1:Cross(d2)
			hinge = if hinge.Magnitude > 1e-3 then hinge.Unit else waist.RightVector
			reached[upper.Part.Name] = (aim(arm.One, d1, hinge) + shoulder.Position) * upper.B:Inverse()
			local joint = (reached[upper.Part.Name] * lower.A).Position
			reached[lower.Part.Name] = (aim(arm.Two, d2, hinge) + joint) * lower.B:Inverse()
		end
		for index, bone in bones do
			local parent = moves[bone.Parent] or moves.LowerTorso
			local turn = ANGLES[bone.Name]
			local at = reached[bone.Part.Name]
				or parent * bone.A * (if turn then angles(pose[turn]) else CFrame.identity) * bone.B:Inverse()
			moves[bone.Part.Name] = at
			places[index + 2] = at
			if bone.Name == "Waist" then
				local waist = (parent * bone.A) * angles(pose.Waist)
				reach("R", waist, at)
				reach("L", waist, at)
			end
		end
		places[1], places[2] = feet * CFrame.new(0, hips, 0), moves.LowerTorso
		self.Head, self.Chest = moves.Head or feet, moves.UpperTorso or feet
		self.HandR = moves.RightHand or feet
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end

	function puppet:Hide()
		for index in parts do
			places[index] = AWAY
		end
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end

	function puppet:Destroy()
		(model :: Model):Destroy()
	end
	return puppet
end

return Puppet
