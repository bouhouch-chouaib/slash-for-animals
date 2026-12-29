--!strict
-- Le professeur en mouvement (doc 14 §5). Comme le titan : une pose ne dépend que du temps, rien n'est gardé.
-- `Arrive` : il parle, frappe le sol et s'envole vers la cabine. `Defeat` : l'explosion l'en éjecte, noirci, et il
-- disparaît au loin dans une étoile.
-- Trajet et membres : Config/BossScene.Professor.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossPose = require(script.Parent.BossPose)
local Config = require(ReplicatedStorage.Config.BossScene)

export type Actor = {
	Origin: CFrame,
	Model: Model,
	Parts: { BasePart },
	Rests: { CFrame },
	Pieces: { string },
	Sooty: boolean,
}

local BossActor = {}

local TAU = 2 * math.pi
local AWAY = CFrame.new(0, -5000, 0)
local flee, joints = Config.Professor.Flee, Config.Professor.Joints

-- Temps de sa vrille : il tourne vite, ralentit devant la caméra pour qu'on voie sa tête, puis repart
local function whirl(elapsed: number): number
	local slow = flee.Slow
	return elapsed - slow.Share * math.clamp(elapsed - slow.From, 0, slow.To - slow.From)
end

-- Où il est, `elapsed` secondes après le départ de `Defeat` ; rien avant l'éjection ni après sa disparition
function BossActor.flee(elapsed: number): CFrame?
	local path = flee.Path
	if elapsed < path[1].Time or elapsed > path[#path].Time then
		return nil
	end
	local at = path[#path].At
	for index = 2, #path do
		local b, c = path[index - 1], path[index]
		if elapsed < c.Time then
			-- Courbe qui passe par chaque point sans angle
			local a, d = path[math.max(1, index - 2)], path[math.min(#path, index + 1)]
			local long = c.Time - b.Time
			local x = (elapsed - b.Time) / long
			local from = if a == b then (c.At - b.At) / long else (c.At - a.At) / (c.Time - a.Time)
			local to = if d == c then (c.At - b.At) / long else (d.At - b.At) / (d.Time - b.Time)
			at = b.At * (1 + 2 * x) * (1 - x) ^ 2
				+ from * long * x * (1 - x) ^ 2
				+ c.At * x * x * (3 - 2 * x)
				+ to * long * x * x * (x - 1)
			break
		end
	end
	local turn = flee.Face.Turn + flee.Spin * (whirl(elapsed) - whirl(flee.Face.Time))
	return CFrame.new(at) * CFrame.Angles(math.rad(turn.X), math.rad(turn.Y), math.rad(turn.Z))
end

-- `origin` : centre du sol de l'arène. Le modèle peut être rangé n'importe où, debout et tourné vers +Z
function BossActor.new(model: Model, origin: CFrame): Actor
	local actor: Actor = { Origin = origin, Model = model, Parts = {}, Rests = {}, Pieces = {}, Sooty = false }
	local chest = (model:FindFirstChild("Professor__Body", true) :: BasePart).Position
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(actor.Parts, part)
			table.insert(actor.Rests, CFrame.new(chest):ToObjectSpace(part.CFrame))
			table.insert(actor.Pieces, string.split(part.Name, "__")[2])
		end
	end
	return actor
end

-- Le noircit : plus de couleurs, seuls ses yeux et ses lampes restent allumés
local function soot(actor: Actor)
	actor.Sooty = true
	for _, part in actor.Parts do
		if part.Material ~= Enum.Material.Neon then
			part.Color = flee.Soot
			if part:IsA("MeshPart") then
				part.TextureID = ""
			end
		end
	end
end

local function turned(angles: Vector3?): CFrame
	local a = angles or Vector3.zero
	return CFrame.Angles(math.rad(a.X), math.rad(a.Y), math.rad(a.Z))
end

local function around(pivot: Vector3, turn: CFrame): CFrame
	return CFrame.new(pivot) * turn * CFrame.new(-pivot)
end

-- Pose de l'entrée : place du torse, et mouvement de chaque pièce ; rien une fois qu'il est dans la cabine
function BossActor.arrive(elapsed: number): (CFrame?, { [string]: CFrame })
	local moves: { [string]: CFrame } = {}
	local keys = Config.Professor.Arrive
	if elapsed < keys[1].Time or elapsed > keys[#keys].Time then
		return nil, moves
	end
	local a, b = keys[1], keys[2]
	for index = 2, #keys do
		a, b = keys[index - 1], keys[index]
		if elapsed < b.Time then
			break
		end
	end
	local share = BossPose.Eases[b.Ease or "InOut"](math.clamp((elapsed - a.Time) / (b.Time - a.Time), 0, 1))
	local function limb(name: string): CFrame
		return turned((a :: any)[name]):Lerp(turned((b :: any)[name]), share)
	end
	local laugh = (a.Laugh or 0) + ((b.Laugh or 0) - (a.Laugh or 0)) * share
	local shake = math.sin(elapsed * TAU * 4.5) * laugh
	local bust = around(joints.Hips, limb("Bust") * CFrame.Angles(shake * 0.03, 0, 0))
	moves.Body = bust
	-- Son manteau suit le buste, un peu en retard
	moves.Coat = bust * around(joints.Head, CFrame.Angles(math.sin(elapsed * 2.6) * 0.03, 0, 0))
	moves.Head = bust * around(joints.Head, limb("Head") * CFrame.Angles(shake * 0.09, 0, 0))
	moves.ArmL = bust * around(joints.ArmL, limb("ArmL"))
	moves.ArmR = bust * around(joints.ArmR, limb("ArmR") * CFrame.Angles(shake * 0.05, 0, 0))
	moves.LegL = around(joints.LegL, limb("LegL"))
	moves.LegR = around(joints.LegR, limb("LegR"))
	return CFrame.new(a.At:Lerp(b.At, share)) * limb("Turn") * CFrame.new(0, Config.Professor.Chest, 0), moves
end

local function flailing(elapsed: number): { [string]: CFrame }
	local moves = {}
	for name, limb in flee.Limbs do
		local swing = math.sin(elapsed * TAU * flee.Beat + limb.Lag) * limb.Swing
		moves[name] = around(joints[name], turned(limb.Open + Vector3.new(swing, 0, 0)))
	end
	return moves
end

-- À chaque image pendant une cinématique : `Defeat` par défaut, ou `Arrive`. Hors scène, il est rangé loin de la vue
function BossActor.apply(actor: Actor, elapsed: number, scene: string?)
	local at: CFrame?, moves: { [string]: CFrame }
	if scene == "Arrive" then
		at, moves = BossActor.arrive(elapsed)
	else
		at, moves = BossActor.flee(elapsed), flailing(elapsed)
		if at and not actor.Sooty then
			soot(actor)
		end
	end
	local places = table.create(#actor.Parts)
	for index, piece in actor.Pieces do
		places[index] = if at then actor.Origin * at * (moves[piece] or CFrame.identity) * actor.Rests[index] else AWAY
	end
	workspace:BulkMoveTo(actor.Parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

return BossActor
