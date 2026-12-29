--!strict
-- Le professeur en mouvement (doc 14 §5). Comme le titan : une pose ne dépend que du temps, rien n'est gardé.
-- Pour l'instant, sa fuite : l'explosion l'éjecte de la cabine, noirci, et il disparaît au loin dans une étoile.
-- Trajet et membres : Config/BossScene.Professor.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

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
local flee = Config.Professor.Flee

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

-- À chaque image pendant `Defeat`. Hors de sa fuite, il est rangé loin de la vue
function BossActor.apply(actor: Actor, elapsed: number)
	local at = BossActor.flee(elapsed)
	if at and not actor.Sooty then
		soot(actor)
	end
	local places = table.create(#actor.Parts)
	for index, piece in actor.Pieces do
		local limb = flee.Limbs[piece]
		local move = CFrame.new()
		if limb then
			local swing = math.sin(elapsed * TAU * flee.Beat + limb.Lag) * limb.Swing
			move = CFrame.new(limb.At)
				* CFrame.Angles(math.rad(limb.Open.X + swing), 0, math.rad(limb.Open.Z))
				* CFrame.new(-limb.At)
		end
		places[index] = if at then actor.Origin * at * move * actor.Rests[index] else AWAY
	end
	workspace:BulkMoveTo(actor.Parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

return BossActor
