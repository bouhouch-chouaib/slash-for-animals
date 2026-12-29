--!strict
-- Le boss, dessiné chez chaque joueur (doc 14 §5) : le vrai titan s'il est dans l'arène (le serveur l'y met, BossService/Arena),
-- sinon un corps provisoire aux mêmes noms de pièces (StandIn). Gesture donne sa pose, BossPose le fait bouger, BossFx joue
-- ses effets. Le serveur n'en connaît que ce qu'on peut frapper (BossMath) et la vie.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Boss = require(ReplicatedStorage.Config.Boss)
local BossScene = require(ReplicatedStorage.Config.BossScene)
local Theme = require(ReplicatedStorage.Config.Theme)
local BossFx = require(ReplicatedStorage.Shared.BossFx)
local BossMath = require(ReplicatedStorage.Shared.BossMath)
local BossPose = require(ReplicatedStorage.Shared.BossPose)
local Gesture = require(script.Parent.Gesture)
local StandIn = require(script.Parent.StandIn)

export type Machine = {
	Root: BasePart, -- sur son cœur
	Announce: (self: Machine, attack: BossMath.Attack) -> (),
	-- La lame du joueur a touché la main, l'épée ou le cœur, à cet endroit ; rend son milieu
	Struck: (self: Machine, limb: string, at: Vector3, weak: boolean, now: number) -> BasePart,
	-- Cinématique (Config/BossScene.Clips) : son geste et ses effets remplacent le combat. `Halt` : passée, il revient au repos,
	-- ou reste comme elle l'a laissé si c'était sa fin
	Play: (self: Machine, name: string, start: number) -> (),
	Halt: (self: Machine) -> (),
	Step: (self: Machine, limbs: BossMath.Limbs, player: Vector3, now: number, dt: number) -> (),
	Destroy: (self: Machine) -> (),
}

-- Une boîte autour d'une pièce, dans sa pose de repos : les maillages du vrai titan ne disent pas leur forme
type Box = { Piece: string, At: CFrame, Size: Vector3 }
-- Ce qui s'efface d'un bloc quand il passe entre le joueur et sa caméra
type Side = { Boxes: { Box }, Parts: { BasePart }, Veil: number }

local SEE_THROUGH = 0.8 -- transparence de ce qui cache le joueur
local SEE_MARGIN = 2.5
local HIT_FORCE, HIT_WEAK = 1, 1.6 -- recul du titan sous un coup
local FALL = 0.25 -- secondes : du geste en cours au début de sa fin

local joints = BossScene.Joints
local blade = BossScene.SwordTip - BossScene.Sword.Grip

local function bone(piece: string, from: Vector3, to: Vector3): Box
	return { Piece = piece, At = CFrame.lookAt((from + to) / 2, to), Size = Vector3.new(16, 16, (to - from).Magnitude) }
end

local SIDES: { { Boxes: { Box }, Pieces: { string } } } = {
	{
		Pieces = { "HandL", "LowerL", "UpperL" },
		Boxes = {
			{
				Piece = "HandL",
				At = CFrame.new(Boss.Hand.X, 8, Boss.Hand.Z),
				Size = Vector3.new(Boss.Hand.Width, 14, Boss.Hand.Length),
			},
			bone("LowerL", joints.ElbowL, joints.WristL),
			bone("UpperL", joints.ShoulderL, joints.ElbowL),
		},
	},
	{
		Pieces = { "Sword", "HandR", "LowerR", "UpperR" },
		Boxes = {
			{
				Piece = "Sword",
				At = CFrame.lookAlong(BossScene.Sword.Grip + blade / 2, blade),
				Size = Vector3.new(11, 11, blade.Magnitude),
			},
			bone("LowerR", joints.ElbowR, joints.WristR),
			bone("UpperR", joints.ShoulderR, joints.ElbowR),
		},
	},
	{
		Pieces = {
			"Body",
			"Head",
			"ShoulderL",
			"ShoulderR",
			"HaloIn",
			"HaloOut",
			"DialGear",
			"ClockHand0",
			"ClockHand1",
		},
		Boxes = {
			{ Piece = "Body", At = CFrame.new(0, 34, -73), Size = Vector3.new(88, 46, 30) },
			{ Piece = "Body", At = CFrame.new(0, -14, -73), Size = Vector3.new(62, 50, 26) },
			{ Piece = "Head", At = CFrame.new(0, 78, -67), Size = Vector3.new(38, 34, 30) },
		},
	},
}

-- Le milieu de ce qu'on frappe, et sa pièce : d'où partent les sons
local CENTERS: { [string]: { Piece: string, At: Vector3 } } = {
	Hand = { Piece = "HandL", At = Vector3.new(Boss.Hand.X, 14, Boss.Hand.Z) },
	Sword = { Piece = "Sword", At = BossScene.Sword.Grip + blade * 0.65 },
	Heart = { Piece = "Body", At = BossScene.Heart },
}

local Machine = {}

-- Cette boîte passe-t-elle entre la caméra et le joueur ?
local function hides(box: CFrame, size: Vector3, player: Vector3): boolean
	local camera = Workspace.CurrentCamera
	if not camera then
		return false
	end
	local from = box:PointToObjectSpace(camera.CFrame.Position)
	local way = box:PointToObjectSpace(player) - from
	local half = size / 2 + Vector3.one * SEE_MARGIN
	-- Part du trajet caméra → joueur qui est dans la boîte, un axe après l'autre
	local first, last = 0, 1
	for _, axis in { "X", "Y", "Z" } do
		local start, step, most = (from :: any)[axis], (way :: any)[axis], (half :: any)[axis]
		if math.abs(step) < 1e-4 then
			if math.abs(start) > most then
				return false
			end
		else
			local a, b = (-most - start) / step, (most - start) / step
			first, last = math.max(first, math.min(a, b)), math.min(last, math.max(a, b))
		end
	end
	return first < last
end

local function center(parent: Instance): BasePart
	local part = Instance.new("Part")
	part.Name = "Center"
	part.Size = Vector3.one
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Parent = parent
	return part
end

-- Coincée : elle rougeoie, c'est le moment de la frapper
local function glowOf(parent: Instance, parts: { BasePart }): Highlight?
	local biggest: BasePart? = nil
	for _, part in parts do
		if not biggest or part.Size.Magnitude > biggest.Size.Magnitude then
			biggest = part
		end
	end
	if not biggest then
		return nil
	end
	local glow = Instance.new("Highlight")
	glow.Name = "Weak"
	glow.Adornee = biggest
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.FillColor = Color3.fromHex(Theme.Boss.Overheat)
	glow.OutlineColor = Color3.fromHex(Theme.Boss.DamageHot)
	glow.Enabled = false
	glow.Parent = parent
	return glow
end

-- `hidden` : il n'est pas encore sorti du vide, il attend son entrée sous l'arène
function Machine.new(hidden: boolean): Machine
	local origin = CFrame.new(Boss.Arena.X, Boss.Arena.Y, Boss.Arena.Z)
	local arena = Workspace:FindFirstChild("BossArena")
	local given = arena and arena:FindFirstChild("MidnightMachine")
	local model = given
	if not model then
		local made = StandIn.build()
		made:PivotTo(origin)
		made.Parent = Workspace
		model = made
	end

	local rig = BossPose.new(model :: Instance, origin)
	local fx = BossFx.new(origin)
	local rests = table.create(#rig.Parts) -- le modèle du serveur resservira si le joueur revient
	local byPiece: { [string]: { BasePart } } = {}
	for index, part in rig.Parts do
		rests[index] = part.CFrame
		local piece = rig.Pieces[index]
		byPiece[piece] = byPiece[piece] or {}
		table.insert(byPiece[piece], part)
	end

	local holder = Instance.new("Folder")
	holder.Name = "BossCenters"
	holder.Parent = Workspace
	local centers: { [string]: BasePart } = {}
	for name in CENTERS do
		centers[name] = center(holder)
	end
	local weakness: { [string]: Highlight? } = {}
	for name, piece in { Hand = "HandL", Sword = "Sword" } do
		weakness[name] = glowOf(holder, byPiece[piece] or {})
	end
	local sides: { Side } = {}
	for index, side in SIDES do
		local parts: { BasePart } = {}
		for _, piece in side.Pieces do
			for _, part in byPiece[piece] or {} do
				table.insert(parts, part)
			end
		end
		sides[index] = { Boxes = side.Boxes, Parts = parts, Veil = 0 }
	end

	local machine = { Root = centers.Heart } :: Machine
	local clips: { Gesture.Clip } = {}
	local scene: { Name: string, Start: number }? = nil
	if hidden then
		scene = { Name = "Arrive", Start = math.huge }
	end

	function machine:Announce(attack: BossMath.Attack)
		local targets: { Vector3 } = {}
		if attack.Kind == "Bolts" then
			for _, circle in BossMath.boltCircles(attack, Boss) do
				table.insert(targets, Vector3.new(circle.X - Boss.Arena.X, 0, circle.Z - Boss.Arena.Z))
			end
		end
		for _, clip in Gesture.clipsOf(attack) do
			table.insert(clips, clip)
			fx:play(clip.Name, clip.Start, {
				Targets = targets,
				Seed = attack.Seed,
				At = clip.At,
				Axis = clip.Axis,
				Way = clip.Way,
			})
		end
	end

	function machine:Struck(limb: string, at: Vector3, weak: boolean, now: number): BasePart
		fx:hit(origin:PointToObjectSpace(at), if weak then HIT_WEAK else HIT_FORCE, now)
		return centers[limb]
	end

	function machine:Play(name: string, start: number)
		fx:clear()
		fx:play(name, start, { Seed = 1 })
		scene = { Name = name, Start = start }
	end

	function machine:Halt()
		local current = scene
		if not current then
			return
		end
		fx:clear()
		if current.Name == "Arrive" then
			scene = nil
		else
			current.Start = -math.huge
		end
	end

	-- La pose de cette image : la cinématique, sinon les gestes du combat
	local function poseAt(now: number): BossPose.Pose
		local current = scene
		if not current then
			return fx:flinch(Gesture.pose(clips, now), now)
		end
		local since, seconds = now - current.Start, (BossScene.Clips :: any)[current.Name].Seconds
		if current.Name == "Arrive" then
			if since >= seconds then
				scene = nil
			end
			return BossPose.clip("Arrive", math.clamp(since, 0, seconds), now)
		end
		local pose = BossPose.clip(current.Name, math.clamp(since, 0, seconds), now)
		if since >= FALL then
			return pose
		end
		return BossPose.mix(Gesture.pose(clips, now), pose, math.clamp(since / FALL, 0, 1))
	end

	local function veil(side: Side, moves: { [string]: CFrame }, player: Vector3, dt: number)
		local wanted = 0
		for _, box in if scene then {} else side.Boxes do
			if hides(origin * moves[box.Piece] * box.At, box.Size, player) then
				wanted = SEE_THROUGH
				break
			end
		end
		if side.Veil ~= wanted then
			side.Veil = if math.abs(wanted - side.Veil) < 0.02
				then wanted
				else side.Veil + (wanted - side.Veil) * math.min(dt * 12, 1)
			for _, part in side.Parts do
				part.LocalTransparencyModifier = side.Veil
			end
		end
	end

	function machine:Step(limbs: BossMath.Limbs, player: Vector3, now: number, dt: number)
		for index = #clips, 1, -1 do
			if now > clips[index].Until then
				table.remove(clips, index)
			end
		end
		local pose = poseAt(now)
		BossPose.apply(rig, pose, now)
		fx:step(pose, now)

		local moves = BossPose.solve(pose, now)
		for name, spot in CENTERS do
			centers[name].CFrame = CFrame.new(origin * (moves[spot.Piece] * spot.At))
		end
		for _, side in sides do
			veil(side, moves, player, dt)
		end
		-- L'épée ne chauffe que plantée : en l'air, on ne l'atteint pas
		local weak: { [string]: boolean } = {}
		for _, limb in BossMath.limbsAt(limbs, now, Boss) do
			weak[limb.Name] = limb.Weak
		end
		for name, glow in weakness do
			if glow then
				glow.Enabled = weak[name] == true and not scene
				glow.FillTransparency = 0.45 + 0.15 * math.sin(now % 100 * 9)
			end
		end
	end

	function machine:Destroy()
		fx:destroy()
		holder:Destroy()
		if not given then
			(model :: Instance):Destroy()
			return
		end
		Workspace:BulkMoveTo(rig.Parts, rests, Enum.BulkMoveMode.FireCFrameChanged)
		for _, glow in rig.Glows do
			glow.Part.Color = glow.Color
		end
		for _, part in rig.Parts do
			part.LocalTransparencyModifier = 0
		end
	end
	return machine
end

return Machine
