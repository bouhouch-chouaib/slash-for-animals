--!strict
-- Le corps PROVISOIRE du titan, tant que le vrai modèle n'est pas dans la place (doc 14 §5) : des boîtes à ses mesures, avec les
-- mêmes noms de pièces (`Titan__Pièce`, `Titan__Pièce__glow` pour ce qui s'allume) et dans la même pose de repos. BossPose le
-- fait donc bouger exactement comme le vrai. À supprimer avec son appel dans Machine quand le vrai sera en ligne.
-- Mesures en studs depuis le centre du sol de l'arène ; X positifs : sa gauche, la droite des joueurs qui lui font face.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossScene = require(ReplicatedStorage.Config.BossScene)
local Theme = require(ReplicatedStorage.Config.Theme)

local NAVY, NAVY_LIGHT, GOLD, DIAL, INK, STEEL = "#333E7A", "#4A58A0", "#E0A030", "#FFF8EC", "#0B0E1A", "#B9C6E6"
local GLOW = Theme.Boss.Bolt
local DIAL_AT = Vector3.new(0, 32, -57)
local HALO = { At = Vector3.new(0, 75, -94), Radius = 88, Pieces = 28 }
local HAND = CFrame.lookAlong(Vector3.new(32, 0, -22), Vector3.new(-0.82, 0, 0.57)) -- dessous de la main, vers ses doigts
local SWORD_LENGTH = 72

local StandIn = {}

local function add(parent: Instance, piece: string, size: Vector3, at: CFrame, hex: string): Part
	local part = Instance.new("Part")
	part.Name = `Titan__{piece}{if hex == GLOW then "__glow" else ""}`
	part.Size = size
	part.CFrame = at
	part.Color = Color3.fromHex(hex)
	part.Material = if hex == GLOW then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false -- la caméra passe au travers
	part.Parent = parent
	return part
end

-- Buste au bord du vide, cadran bloqué à 23:59, tête couronnée, grand rouage derrière
local function body(model: Model)
	add(model, "Body", Vector3.new(62, 50, 26), CFrame.new(0, -14, -73), NAVY)
	add(model, "Body", Vector3.new(66, 5, 29), CFrame.new(0, 10, -73), GOLD)
	add(model, "Body", Vector3.new(88, 46, 30), CFrame.new(0, 34, -73), NAVY_LIGHT)
	add(model, "Body", Vector3.new(70, 6, 33), CFrame.new(0, 57, -73), GOLD)
	-- Le contour du cœur s'allume : la cible se voit même dans l'ombre du titan
	for index, disc in { { 32, GLOW }, { 27, DIAL } } do
		local plate = add(
			model,
			"Body",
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
	add(model, "Head", Vector3.new(20, 2.6, 1), CFrame.new(0, 69, -51.8), GLOW)
	for side = -1, 1, 2 do
		add(model, "Head", Vector3.new(9, 4.5, 1), CFrame.new(side * 9, 81, -51.8), GLOW)
		local horn = CFrame.new(side * 19, 104, -67) * CFrame.Angles(0, 0, -side * 0.3)
		add(model, "Head", Vector3.new(6, 26, 6), horn, GOLD)
	end
	for index = 1, HALO.Pieces do
		local turn = CFrame.new(HALO.At) * CFrame.Angles(0, 0, index / HALO.Pieces * math.pi * 2)
		local size = Vector3.new(HALO.Radius * math.pi * 2 / HALO.Pieces + 1, 9, 5)
		add(model, "HaloOut", size, turn * CFrame.new(0, HALO.Radius, 0), GOLD)
		if index % 2 == 0 then
			add(model, "HaloOut", Vector3.new(8, 10, 5), turn * CFrame.new(0, HALO.Radius + 8, 0), GOLD)
		end
	end
end

local function arm(model: Model, side: string, shoulder: Vector3, elbow: Vector3, wrist: Vector3)
	add(model, `Shoulder{side}`, Vector3.new(32, 28, 32), CFrame.new(shoulder + Vector3.yAxis * 3), GOLD)
	for index, bone in { { shoulder, elbow }, { elbow, wrist } } do
		local from, to = bone[1], bone[2]
		add(
			model,
			if index == 1 then `Upper{side}` else `Lower{side}`,
			Vector3.new(15, 15, (to - from).Magnitude),
			CFrame.lookAt((from + to) / 2, to),
			if index == 1 then NAVY_LIGHT else NAVY
		)
	end
	add(model, `Lower{side}`, Vector3.one * 21, CFrame.new(elbow), GOLD).Shape = Enum.PartType.Ball
end

local function hand(model: Model)
	add(model, "HandL", Vector3.new(23, 13, 17), HAND * CFrame.new(0, 7, 3.5), NAVY_LIGHT)
	add(model, "HandL", Vector3.new(16, 15, 7), HAND * CFrame.new(0, 9, 14), GOLD)
	add(model, "HandL", Vector3.new(9, 1, 9), HAND * CFrame.new(0, 13.8, 3), GLOW)
	for finger = 1, 4 do
		local x = (finger - 2.5) * 6
		local near = CFrame.new(x, 8, -7.5) * CFrame.Angles(math.rad(-12), 0, 0)
		local far = CFrame.new(x, 3.6, -13) * CFrame.Angles(math.rad(-24), 0, 0)
		add(model, "HandL", Vector3.new(4.8, 8, 8), HAND * near, NAVY)
		add(model, "HandL", Vector3.new(4.2, 5, 9), HAND * far, GOLD)
	end
end

local function sword(model: Model)
	local set = BossScene.Sword
	local grip = CFrame.lookAlong(set.Grip, set.Point, set.Point:Cross(set.Face)) -- la pointe vers les Z négatifs
	local tip = 14
	local blade = SWORD_LENGTH - 9 - tip
	add(model, "HandR", Vector3.new(9, 10, 9), grip, NAVY_LIGHT)
	add(model, "Sword", Vector3.new(3, 3, 14), grip * CFrame.new(0, 0, 1), INK)
	add(model, "Sword", Vector3.new(4.5, 20, 4), grip * CFrame.new(0, 0, -8), GOLD)
	add(model, "Sword", Vector3.new(3.4, 11, blade), grip * CFrame.new(0, 0, -9 - blade / 2), STEEL)
	add(model, "Sword", Vector3.new(3.8, 1.8, blade - 4), grip * CFrame.new(0, 0, -9 - blade / 2), GLOW)
	local point = grip * CFrame.new(0, 0, -9 - blade - tip / 2)
	add(model, "Sword", Vector3.new(3.4, 7, tip), point, STEEL)
end

function StandIn.build(): Model
	local joints = BossScene.Joints
	local model = Instance.new("Model")
	model.Name = "MidnightMachine"
	body(model)
	arm(model, "L", joints.ShoulderL, joints.ElbowL, joints.WristL)
	arm(model, "R", joints.ShoulderR, joints.ElbowR, joints.WristR)
	hand(model)
	sword(model)
	model.WorldPivot = CFrame.identity
	return model
end

return StandIn
