--!strict
-- Le boss, dessiné chez chaque joueur : un géant PROVISOIRE aux mesures et aux noms de pièces du vrai titan (doc 14 §5,
-- Config/BossScene de Chouaib), dont seuls les bras bougent : la main gauche posée sur l'arène, l'épée dans la droite. En
-- surchauffe, il joue le vrai geste `Overheat` (BossPose) et s'effondre.
-- Le serveur n'en connaît que la main, l'épée (BossMath.handAt, swordAt, limbsAt) et la vie. Pour brancher le vrai modèle, il
-- suffit de remplacer ce fichier : `Step` reçoit tout ce qu'il faut pour le poser.
-- Mesures en studs depuis le centre du sol de l'arène ; X positifs : sa gauche, la droite des joueurs qui lui font face.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Boss = require(ReplicatedStorage.Config.Boss)
local BossScene = require(ReplicatedStorage.Config.BossScene)
local Theme = require(ReplicatedStorage.Config.Theme)
local BossMath = require(ReplicatedStorage.Shared.BossMath)
local BossPose = require(ReplicatedStorage.Shared.BossPose)

export type Machine = {
	Root: BasePart, -- milieu du boss
	Announce: (self: Machine, attack: BossMath.Attack) -> (),
	Struck: (self: Machine, limb: string) -> BasePart, -- la lame du joueur a touché la main, l'épée ou le cœur ; rend son milieu
	Step: (self: Machine, limbs: BossMath.Limbs, player: Vector3, hot: boolean, now: number, dt: number) -> (),
	Destroy: (self: Machine) -> (),
}

type Piece = { Part: BasePart, Color: Color3 }
type Side = {
	Center: BasePart,
	Smoke: ParticleEmitter,
	Struck: { Piece }, -- la main, l'épée ou le cœur : ce qui blanchit et chauffe
	Pieces: { Piece }, -- avec le bras, ou tout le corps : ce qui s'efface devant le joueur
	Blockers: { BasePart },
	StruckAt: number,
	Jolt: number,
	Veil: number,
	Painted: boolean,
}
type Blade = { Grip: Vector3, Point: Vector3, Up: Vector3 }

local NAVY, NAVY_LIGHT, GOLD, DIAL, INK, STEEL = "#333E7A", "#4A58A0", "#E0A030", "#FFF8EC", "#0B0E1A", "#B9C6E6"
local DIAL_AT = Vector3.new(0, 32, -57)
local HALO = { At = Vector3.new(0, 75, -94), Radius = 88, Pieces = 28 }

local SHOULDER_L, SHOULDER_R = Vector3.new(57.6, 41.6, -68.8), Vector3.new(-57.6, 48, -68.8)
local BONE = 34 -- longueur du bras, et de l'avant-bras
local ELBOW_L, ELBOW_R = Vector3.new(1, -0.2, -0.2), Vector3.new(-1, 0.3, 0) -- vers où sortent les coudes
local WRIST = Vector3.new(20, 10.8, -14) -- depuis le dessous de la main gauche
local FINGERS = Vector3.new(-0.82, 0, 0.57) -- vers où pointent ses doigts
local RAISE_TILT = math.rad(28) -- main levée : les doigts se dressent

-- L'épée : longueur, et ses poses. Up : le dos de la lame ; le tranchant est en face
local SWORD_LENGTH = 72
local REST: Blade = {
	Grip = Vector3.new(-77.1, 79.8, -31.1),
	Point = Vector3.new(0.6, 0.8, 0.07),
	Up = -Vector3.zAxis,
}
local RAISED: Blade = {
	Grip = Vector3.new(-68, 111, -56),
	Point = Vector3.new(-0.12, 0.95, 0.25),
	Up = -Vector3.zAxis,
}
local SHOCK: Blade = {
	Grip = Vector3.new(-38.5, 24.5, -23),
	Point = Vector3.new(0.74, -0.42, 0.52),
	Up = Vector3.yAxis,
}
local SLAM_GRIP, SLAM_TIP = 11, -1.5 -- hauteurs de la poignée et de la pointe, abattue sur un joueur

local FLASH_SECONDS, FLASH_WHITE = 0.1, 0.3
local SEE_THROUGH = 0.8 -- transparence d'un bras quand il cache le joueur à sa caméra
local SEE_MARGIN = 2.5
local LAND_SECONDS = 0.35
local FOLLOWS = { Head = true, ShoulderL = true, ShoulderR = true }
local FALL_BLEND, RISE_BLEND = 0.4, 0.7 -- de sa pose à celle de la surchauffe, et retour

-- Sa pose d'ici, dans les mots de BossPose : tout à zéro. Partir du repos garde les valeurs que BossPose pourrait ajouter
local STILL = BossPose.idle(0)
for name, value in STILL :: any do
	if type(value) == "number" then
		(STILL :: any)[name] = 0
	end
end
STILL.Elbow = ELBOW_R
STILL.Sword = CFrame.identity -- l'épée est posée à part (`poseSword`)
STILL.Hand = CFrame.new(BossScene.Joints.WristL)

local Machine = {}

-- Cette pièce passe-t-elle entre la caméra et le joueur ?
local function hides(part: BasePart, player: Vector3): boolean
	local camera = Workspace.CurrentCamera
	if not camera then
		return false
	end
	local from = part.CFrame:PointToObjectSpace(camera.CFrame.Position)
	local way = part.CFrame:PointToObjectSpace(player) - from
	local half = part.Size / 2 + Vector3.one * SEE_MARGIN
	-- Part du trajet caméra → joueur qui est dans la boîte, un axe après l'autre
	local first, last = 0, 1
	for _, axis in { "X", "Y", "Z" } do
		local start, step, size = (from :: any)[axis], (way :: any)[axis], (half :: any)[axis]
		if math.abs(step) < 1e-4 then
			if math.abs(start) > size then
				return false
			end
		else
			local a, b = (-size - start) / step, (size - start) / step
			first, last = math.max(first, math.min(a, b)), math.min(last, math.max(a, b))
		end
	end
	return first < last
end

local function add(parent: Instance, name: string, size: Vector3, at: CFrame, hex: string, neon: boolean?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = at
	part.Color = Color3.fromHex(hex)
	part.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false -- la caméra passe au travers
	part.Parent = parent
	return part
end

-- Le corps, immobile hors surchauffe : buste au bord du vide, cadran bloqué à 23:59, tête couronnée, grand rouage derrière
local function bodyOf(model: Model)
	add(model, "Body", Vector3.new(62, 50, 26), CFrame.new(0, -14, -73), NAVY)
	add(model, "Body", Vector3.new(66, 5, 29), CFrame.new(0, 10, -73), GOLD)
	add(model, "Body", Vector3.new(88, 46, 30), CFrame.new(0, 34, -73), NAVY_LIGHT)
	add(model, "Body", Vector3.new(70, 6, 33), CFrame.new(0, 57, -73), GOLD)
	for index, disc in { { 32, GOLD }, { 27, DIAL } } do
		local plate = add(
			model,
			"DialGear",
			Vector3.new(1, disc[1] :: number, disc[1] :: number),
			CFrame.new(DIAL_AT + Vector3.zAxis * index * 0.5) * CFrame.Angles(0, math.pi / 2, 0),
			disc[2] :: string
		)
		plate.Shape = Enum.PartType.Cylinder
	end
	for index, hand in { { 11, 1.4, 6 }, { 7.5, 2, 1 } } do
		add(
			model,
			`ClockHand{index - 1}`,
			Vector3.new(hand[2], hand[1], 0.5),
			CFrame.new(DIAL_AT + Vector3.zAxis * (1.8 + index * 0.1))
				* CFrame.Angles(0, 0, math.rad(hand[3]))
				* CFrame.new(0, hand[1] / 2, 0),
			INK
		)
	end
	add(model, "Head", Vector3.new(38, 34, 30), CFrame.new(0, 78, -67), NAVY)
	add(model, "Head", Vector3.new(44, 6, 35), CFrame.new(0, 91, -67), GOLD)
	for side = -1, 1, 2 do
		add(model, "Glow", Vector3.new(9, 4.5, 1), CFrame.new(side * 9, 81, -51.8), Theme.Boss.Bolt, true)
		add(
			model,
			"Head",
			Vector3.new(6, 26, 6),
			CFrame.new(side * 19, 104, -67) * CFrame.Angles(0, 0, -side * 0.3),
			GOLD
		)
	end
	add(model, "Glow", Vector3.new(20, 2.6, 1), CFrame.new(0, 69, -51.8), Theme.Boss.Bolt, true)
	add(model, "ShoulderL", Vector3.new(32, 28, 32), CFrame.new(SHOULDER_L + Vector3.new(-3, 4, 0)), GOLD)
	add(model, "ShoulderR", Vector3.new(32, 28, 32), CFrame.new(SHOULDER_R + Vector3.new(3, 2, 0)), GOLD)
	for index = 1, HALO.Pieces do
		local turn = CFrame.new(HALO.At) * CFrame.Angles(0, 0, index / HALO.Pieces * math.pi * 2)
		local size = Vector3.new(HALO.Radius * math.pi * 2 / HALO.Pieces + 1, 9, 5)
		add(model, "HaloOut", size, turn * CFrame.new(0, HALO.Radius, 0), GOLD)
		if index % 2 == 0 then
			add(model, "HaloOut", Vector3.new(8, 10, 5), turn * CFrame.new(0, HALO.Radius + 8, 0), GOLD)
		end
	end
end

local function limbModel(model: Model, name: string): Model
	local limb = Instance.new("Model")
	limb.Name = name
	limb.Parent = model
	return limb
end

-- Pivot : au sol, sous le milieu de la main ; les doigts vers les Z négatifs du modèle
local function handOf(model: Model): Model
	local hand = limbModel(model, "HandL")
	add(hand, "HandL", Vector3.new(23, 13, 17), CFrame.new(0, 7, 3.5), NAVY_LIGHT)
	add(hand, "HandL", Vector3.new(16, 15, 7), CFrame.new(0, 9, 14), GOLD)
	add(hand, "Glow", Vector3.new(9, 1, 9), CFrame.new(0, 13.8, 3), Theme.Boss.Bolt, true)
	for finger = 1, 4 do
		local x = (finger - 2.5) * 6
		add(hand, "HandL", Vector3.new(4.8, 8, 8), CFrame.new(x, 8, -7.5) * CFrame.Angles(math.rad(-12), 0, 0), NAVY)
		add(hand, "HandL", Vector3.new(4.2, 5, 9), CFrame.new(x, 3.6, -13) * CFrame.Angles(math.rad(-24), 0, 0), GOLD)
	end
	hand.WorldPivot = CFrame.identity
	return hand
end

-- Pivot : la poignée ; la pointe vers les Z négatifs, le dos de la lame vers le haut
local function swordOf(model: Model): Model
	local sword = limbModel(model, "Sword")
	local tip = 14
	local blade = SWORD_LENGTH - 9 - tip
	add(sword, "HandR", Vector3.new(9, 10, 9), CFrame.new(0, 0, 0), NAVY_LIGHT)
	add(sword, "Sword", Vector3.new(3, 3, 14), CFrame.new(0, 0, 1), INK)
	add(sword, "Sword", Vector3.new(4.5, 20, 4), CFrame.new(0, 0, -8), GOLD)
	add(sword, "Sword", Vector3.new(3.4, 11, blade), CFrame.new(0, 0, -9 - blade / 2), STEEL)
	add(sword, "Glow", Vector3.new(3.8, 1.8, blade - 4), CFrame.new(0, 0, -9 - blade / 2), Theme.Boss.Bolt, true)
	for side = -1, 1, 2 do
		-- La pointe : deux coins dos à dos
		local wedge = Instance.new("WedgePart")
		wedge.Name = "Sword"
		wedge.Size = Vector3.new(3.4, 5.5, tip)
		wedge.CFrame = CFrame.new(0, side * 2.75, -9 - blade - tip / 2)
			* CFrame.Angles(0, 0, if side < 0 then math.pi else 0)
		wedge.Color = Color3.fromHex(STEEL)
		wedge.Material = Enum.Material.SmoothPlastic
		wedge.Anchored = true
		wedge.CanCollide = false
		wedge.CanTouch = false
		wedge.CanQuery = false
		wedge.Parent = sword
	end
	sword.WorldPivot = CFrame.identity
	return sword
end

local function center(parent: Instance): BasePart
	local root = add(parent, "Center", Vector3.one, CFrame.identity, NAVY)
	root.Transparency = 1
	return root
end

local function smokeOf(root: BasePart): ParticleEmitter
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromHex(Theme.Colors.WarmWhite))
	smoke.LightEmission = 0.4
	smoke.Size = NumberSequence.new(4, 10)
	smoke.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})
	smoke.Lifetime = NumberRange.new(0.8, 1.3)
	smoke.Speed = NumberRange.new(12, 18)
	smoke.SpreadAngle = Vector2.new(35, 35)
	smoke.Rate = 16
	smoke.Enabled = false
	smoke.Parent = root
	return smoke
end

local function piecesOf(from: Instance): { Piece }
	local pieces: { Piece } = {}
	for _, item in from:GetDescendants() do
		if item:IsA("BasePart") then
			table.insert(pieces, { Part = item, Color = item.Color })
		end
	end
	return pieces
end

-- Étire une pièce du bras entre deux points
local function stretch(part: BasePart, from: Vector3, to: Vector3)
	if (to - from).Magnitude > 0.1 then
		part.Size = Vector3.new(part.Size.X, part.Size.Y, (to - from).Magnitude)
		part.CFrame = CFrame.lookAt((from + to) / 2, to)
	end
end

local function bladeFrame(blade: Blade): CFrame
	return CFrame.lookAlong(blade.Grip, blade.Point, blade.Up)
end

-- L'épée abattue pour cette attaque
local function downFrame(attack: BossMath.Attack): CFrame
	if attack.Kind == "Shock" then
		return bladeFrame(SHOCK)
	end
	local axis = Vector3.new(attack.Axis.X, 0, attack.Axis.Z)
	local at = Vector3.new(attack.X - Boss.Arena.X, 0, attack.Z - Boss.Arena.Z)
	local drop = SLAM_GRIP - SLAM_TIP
	local tip = at + axis * Boss.Sword.Length / 2 + Vector3.yAxis * SLAM_TIP
	local grip = tip - axis * math.sqrt(SWORD_LENGTH ^ 2 - drop ^ 2) + Vector3.yAxis * drop
	return CFrame.lookAlong(grip, tip - grip, Vector3.yAxis)
end

-- Il s'effondre après chaque onde : la pose du geste à cette heure, et sa part (0 : il est debout)
local function collapse(limbs: BossMath.Limbs, now: number): (BossPose.Pose, number)
	local last = limbs.Sword
	local since = if last and last.Kind == "Shock" then now - last.StartAt - Boss.Overheat.After else -1
	local left = Boss.Overheat.Seconds - since
	if since <= 0 or left <= 0 then
		return STILL, 0
	end
	local share = math.min(1, since / FALL_BLEND, left / RISE_BLEND)
	return BossPose.clip("Overheat", since, now), share * share * (3 - 2 * share)
end

function Machine.new(): Machine
	local floor = Vector3.new(Boss.Arena.X, Boss.Arena.Y, Boss.Arena.Z)
	local model = Instance.new("Model")
	model.Name = "BossMachine"
	bodyOf(model)
	local root = center(model)
	root.Position = DIAL_AT
	-- Pièces du corps, à leur place debout : le geste les déplace ensemble
	local bodyParts: { BasePart }, bodyRests: { CFrame }, bodyNames: { string } = {}, {}, {}
	local dial: { Piece }, blockers: { BasePart } = {}, {}
	for _, item in model:GetChildren() do
		if item:IsA("BasePart") then
			table.insert(bodyParts, item)
			table.insert(bodyRests, item.CFrame)
			-- Les yeux et la bouche suivent la tête ; le cadran, ses aiguilles et le rouage, le buste
			local name = if item.Name == "Glow" then "Head" else item.Name
			table.insert(bodyNames, if FOLLOWS[name] then name else "Body")
			if item.Name == "DialGear" then
				table.insert(dial, { Part = item, Color = item.Color })
			elseif (item.Name == "Body" or item.Name == "Head") and item.Size.Y > 20 and item.Size.X > 20 then
				table.insert(blockers, item)
			end
		end
	end

	-- Un bras : deux os étirés et un coude
	local function armOf(letter: string): { BasePart }
		local arm = limbModel(model, `Arm{letter}`)
		local upper = add(arm, `Upper{letter}`, Vector3.new(16, 16, BONE), CFrame.identity, NAVY_LIGHT)
		local lower = add(arm, `Lower{letter}`, Vector3.new(14, 14, BONE), CFrame.identity, NAVY)
		local elbow = add(arm, `Lower{letter}`, Vector3.one * 21, CFrame.identity, GOLD)
		elbow.Shape = Enum.PartType.Ball
		return { upper, lower, elbow }
	end
	local function sideOf(struck: Model, arm: { BasePart }, blocker: BasePart): Side
		local middle = center(model)
		local pieces = piecesOf(struck)
		for _, part in arm do
			table.insert(pieces, { Part = part, Color = part.Color })
		end
		return {
			Center = middle,
			Smoke = smokeOf(middle),
			Struck = piecesOf(struck),
			Pieces = pieces,
			Blockers = { blocker, arm[1], arm[2] },
			StruckAt = -math.huge,
			Jolt = 0,
			Veil = 0,
			Painted = false,
		}
	end
	local body = piecesOf(model)
	local rim = dial[1].Part
	local hand, sword = handOf(model), swordOf(model)
	local armL, armR = armOf("L"), armOf("R")
	local function biggest(from: Model): BasePart
		local best: BasePart? = nil
		for _, piece in piecesOf(from) do
			if not best or piece.Part.Size.Magnitude > best.Size.Magnitude then
				best = piece.Part
			end
		end
		return best :: BasePart
	end
	local sides: { [string]: Side } = {
		Hand = sideOf(hand, armL, biggest(hand)),
		Sword = sideOf(sword, armR, biggest(sword)),
		Heart = {
			Center = root,
			Smoke = smokeOf(root),
			Struck = dial,
			Pieces = body,
			Blockers = blockers,
			StruckAt = -math.huge,
			Jolt = 0,
			Veil = 0,
			Painted = false,
		},
	}
	local glows: { [string]: { Piece } } = { Hand = {}, Sword = {}, Eyes = {} }
	for _, piece in piecesOf(model) do
		if piece.Part.Name == "Glow" then
			local parent = piece.Part.Parent
			table.insert(
				if parent == hand then glows.Hand elseif parent == sword then glows.Sword else glows.Eyes,
				piece
			)
		end
	end
	model.WorldPivot = CFrame.identity
	model:PivotTo(CFrame.new(floor))
	model.Parent = Workspace

	local machine = { Root = root } :: Machine
	local attack: BossMath.Attack? = nil
	local gesture, fallen, bodyNow = STILL, 0, CFrame.identity -- la surchauffe : pose, part, déplacement du buste
	local white, heat = Color3.new(1, 1, 1), Color3.fromHex(Theme.Boss.Overheat)

	function machine:Announce(new: BossMath.Attack)
		attack = new
	end
	function machine:Struck(limb: string): BasePart
		local side = sides[limb]
		side.StruckAt = os.clock()
		side.Jolt = 1
		return side.Center
	end

	-- Force de la lumière : elle monte pendant l'annonce
	local function lightOf(now: number): number
		if not attack then
			return 0
		end
		local u = 1 - (attack.StartAt - now) / BossMath.warn(attack.Kind, Boss)
		local after = now - attack.StartAt
		if u > 0 and u < 1 then
			return u
		end
		return if after >= 0 and after < LAND_SECONDS then 1 - after / LAND_SECONDS else 0
	end

	local function bend(arm: { BasePart }, shoulder: Vector3, wrist: Vector3, toward: Vector3)
		local reach = wrist - shoulder
		local along = reach.Unit
		local out = (toward - along * toward:Dot(along)).Unit
		local elbow = shoulder + reach / 2 + out * math.sqrt(math.max(BONE ^ 2 - (reach.Magnitude / 2) ^ 2, 16))
		stretch(arm[1], floor + shoulder, floor + elbow)
		stretch(arm[2], floor + elbow, floor + wrist)
		arm[3].CFrame = CFrame.new(floor + elbow)
	end

	-- Coincée, elle tremble en tirant pour se libérer
	local function shaking(side: Side, weak: boolean, now: number, dt: number): CFrame
		side.Jolt *= math.exp(-dt * 12)
		local shake = if weak then math.sin(now * 34) * 0.008 else 0
		return CFrame.new(0, -side.Jolt * 0.7, side.Jolt * 0.5) * CFrame.Angles(shake, shake, 0)
	end

	-- Le corps : debout, il ne bouge pas ; en surchauffe, tout s'effondre ensemble
	local function poseBody(limbs: BossMath.Limbs, now: number)
		local before = fallen
		gesture, fallen = collapse(limbs, now)
		if fallen == 0 and before == 0 then
			return
		end
		local moves = BossPose.solve(BossPose.mix(STILL, gesture, fallen), now)
		bodyNow = if fallen > 0 then moves.Body else CFrame.identity
		local places = table.create(#bodyParts)
		for index, name in bodyNames do
			local move = if fallen > 0 then moves[name] else CFrame.identity
			places[index] = CFrame.new(floor) * move * bodyRests[index]
		end
		Workspace:BulkMoveTo(bodyParts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end

	local function poseHand(limbs: BossMath.Limbs, now: number, dt: number): boolean
		local at, height, weak = BossMath.handAt(limbs, now, Boss)
		local ground = Vector3.new(at.X, Boss.Arena.Y + height * Boss.Hand.Lift, at.Z) - floor
		local frame = CFrame.lookAlong(ground, FINGERS)
			* CFrame.Angles(math.min(height, 1) * RAISE_TILT, 0, 0)
			* shaking(sides.Hand, weak, now, dt)
		hand:PivotTo(CFrame.new(floor) * frame)
		sides.Hand.Center.CFrame = CFrame.new(floor + ground + Vector3.yAxis * 14)
		bend(armL, bodyNow * SHOULDER_L, ground + WRIST, ELBOW_L)
		return weak
	end

	local function poseSword(limbs: BossMath.Limbs, now: number, dt: number): boolean
		local raised, down = BossMath.swordAt(limbs, now, Boss)
		local last = limbs.Sword
		local weak = last ~= nil and down >= 1
		local frame = bladeFrame(REST):Lerp(bladeFrame(RAISED), raised)
		if last and down > 0 then
			frame = frame:Lerp(downFrame(last), down)
		end
		if fallen > 0 then
			-- Il s'appuie dessus. BossPose : X vers le haut de la lame, Y vers la pointe
			local crutch = gesture.Sword
			frame = frame:Lerp(CFrame.lookAlong(crutch.Position, crutch.YVector, crutch.XVector), fallen)
		end
		frame *= shaking(sides.Sword, weak, now, dt)
		sword:PivotTo(CFrame.new(floor) * frame)
		sides.Sword.Center.CFrame = CFrame.new(floor + frame * Vector3.new(0, 0, -SWORD_LENGTH * 0.65))
		bend(armR, bodyNow * SHOULDER_R, frame * Vector3.new(0, -1, 4), ELBOW_R:Lerp(gesture.Elbow, fallen))
		return weak
	end

	local function paint(side: Side, player: Vector3, hot: boolean, now: number, dt: number)
		local wanted = 0
		for _, blocker in side.Blockers do
			if hides(blocker, player) then
				wanted = SEE_THROUGH
			end
		end
		if side.Veil ~= wanted then
			side.Veil = if math.abs(wanted - side.Veil) < 0.02
				then wanted
				else side.Veil + (wanted - side.Veil) * math.min(dt * 12, 1)
			for _, item in side.Pieces do
				item.Part.LocalTransparencyModifier = side.Veil
			end
		end
		side.Smoke.Enabled = hot
		local flash = os.clock() - side.StruckAt < FLASH_SECONDS
		if flash or hot or side.Painted then
			side.Painted = flash or hot
			for _, item in side.Struck do
				local color = item.Color
				if hot then
					color = color:Lerp(heat, 0.8 + math.sin(now * 9) * 0.15)
				end
				item.Part.Color = if flash then color:Lerp(white, FLASH_WHITE) else color
			end
		end
	end

	function machine:Step(limbs: BossMath.Limbs, player: Vector3, hot: boolean, now: number, dt: number)
		-- Ses yeux, et ce avec quoi il va frapper
		local lit = lightOf(now)
		local using = attack and BossMath.limbOf(attack.Kind)
		for name, pieces in glows do
			local share = if name == "Eyes" or name == using then lit else 0
			for _, glow in pieces do
				glow.Part.Color = glow.Color:Lerp(white, share)
			end
		end
		poseBody(limbs, now)
		local handWeak = poseHand(limbs, now, dt)
		local swordWeak = poseSword(limbs, now, dt)
		-- L'épée ne chauffe que plantée : en l'air, on ne l'atteint pas
		paint(sides.Hand, player, handWeak, now, dt)
		paint(sides.Heart, player, hot, now, dt)
		-- Le contour du cœur s'allume : la cible se voit même dans l'ombre du titan
		rim.Material = if hot then Enum.Material.Neon else Enum.Material.SmoothPlastic
		paint(sides.Sword, player, swordWeak, now, dt)
	end
	function machine:Destroy()
		model:Destroy()
	end
	return machine
end

return Machine
