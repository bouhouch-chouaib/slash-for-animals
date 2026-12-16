--!strict
-- L'Impératrice de diamant (Config/Diamond, modèle Assets/Effects/Diamond/Empress) : ses pièces sont posées une à une,
-- articulation par articulation. Elle passe d'une pose à l'autre ; robe et cheveux ondulent avec un temps de retard.
-- Elle finit en poussière, des pieds à la tête.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Config.Diamond)

type Kind = "Robe" | "Hair" | "Body"
type Joint = { Name: string, Parent: string, At: Vector3, Kind: Kind, Axis: Vector3, Phase: number }
type Piece = { Part: BasePart, Joint: string, Rest: CFrame }
export type Empress = {
	To: (self: Empress, pose: string, seconds: number) -> (),
	Hand: (self: Empress, name: string) -> (),
	Eyes: (self: Empress, open: boolean) -> (),
	Place: (self: Empress, at: CFrame, t: number) -> (), -- ses pieds ; regard vers -Z
	Where: (self: Empress, joint: string) -> Vector3,
	Dissolve: (self: Empress, share: number, puff: (at: Vector3) -> ()) -> (),
	Model: Model,
	Destroy: (self: Empress) -> (),
}

local Empress = {}

local DOWN = -Vector3.yAxis
local FAR_AWAY = CFrame.new(0, -500, 0)

local function smooth(a: number): number
	local x = math.clamp(a, 0, 1)
	return x * x * (3 - 2 * x)
end

local function kindOf(name: string): Kind
	if string.find(name, "^Petal") or string.find(name, "^Veil") or name == "Under" then
		return "Robe"
	elseif string.find(name, "^Back") or string.find(name, "^Side") then
		return "Hair"
	end
	return "Body"
end

-- nil : le modèle n'est pas dans la place
function Empress.new(tall: number): Empress?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local effects = assets and assets:FindFirstChild("Effects")
	local kit = effects and effects:FindFirstChild("Diamond")
	local source = kit and kit:FindFirstChild("Empress")
	if not source or not source:IsA("Model") or not source.PrimaryPart then
		return nil
	end
	local scale = tall / Config.Empress.Tall
	local model = source:Clone()
	model.Name = "DiamondEmpress"
	local origin = (source.PrimaryPart :: BasePart).CFrame

	local joints: { Joint } = {}
	for index, item in Config.Rig do
		local name = item[1]
		local at = Vector3.new(item[3], item[4], item[5])
		local kind = kindOf(name)
		-- Robe et cheveux basculent vers l'extérieur, depuis l'axe du corps
		local out = Vector3.new(at.X, 0, at.Z)
		if kind == "Hair" then
			out = Vector3.new(at.X * 0.6, 0, math.max(at.Z, 0.5))
		end
		joints[index] = {
			Name = name,
			Parent = item[2],
			At = at,
			Kind = kind,
			Axis = if out.Magnitude > 0.01 then DOWN:Cross(out.Unit) else Vector3.xAxis,
			Phase = index * 2.4,
		}
	end
	local owner: { [string]: string } = {}
	for name, versions in Config.Swaps do
		for _, version in versions do
			owner[version] = if name == "Head" then "Head" else version
		end
	end

	local pieces: { Piece } = {}
	local parts: { BasePart } = {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part ~= model.PrimaryPart then
			local rest = origin:ToObjectSpace(part.CFrame)
			part.Size *= scale
			part.Anchored = true
			table.insert(
				pieces,
				{ Part = part, Joint = owner[part.Name] or part.Name, Rest = rest.Rotation + rest.Position }
			)
			table.insert(parts, part)
		end
	end
	-- Des pieds à la tête, pour la fin
	table.sort(pieces, function(a, b)
		return a.Rest.Y < b.Rest.Y
	end)
	for index, piece in pieces do
		parts[index] = piece.Part
	end
	local frames = table.create(#parts, FAR_AWAY);
	(model.PrimaryPart :: BasePart).CFrame = FAR_AWAY

	local function swap(group: string, name: string)
		for _, version in Config.Swaps[group] do
			local part = model:FindFirstChild(version)
			if part and part:IsA("BasePart") then
				part.LocalTransparencyModifier = if version == name then 0 else Config.Warm
			end
		end
	end
	local veil = Instance.new("Highlight")
	veil.DepthMode = Enum.HighlightDepthMode.Occluded
	veil.FillColor = Color3.fromHex(Config.Empress.Veil.Color)
	veil.FillTransparency = Config.Empress.Veil.Clear
	veil.OutlineTransparency = 1
	veil.Parent = model
	swap("Head", "HeadClosed")
	swap("HandR", "HandROpen")
	model.Parent = Workspace

	local from, goal = Config.Poses.Descend, Config.Poses.Descend
	local startedAt, seconds = -math.huge, 1
	local now = 0
	local base = FAR_AWAY
	local world: { [string]: CFrame } = {}
	local gone = 0

	-- Valeur entre la pose quittée et la pose visée
	local function mix(a: number, b: number, u: number): number
		return a + (b - a) * u
	end
	local function angles(pose: Config.Pose, name: string): { number }
		return pose.Joints[name] or { 0, 0, 0 }
	end

	local empress = { Model = model } :: Empress
	function empress:To(name: string, time: number)
		from, goal = goal, Config.Poses[name]
		startedAt, seconds = now, time
	end
	function empress:Hand(name: string)
		swap("HandR", name)
	end
	function empress:Eyes(open: boolean)
		swap("Head", if open then "HeadOpen" else "HeadClosed")
	end
	function empress:Place(at: CFrame, t: number)
		now = t
		base = at
		local u = smooth((t - startedAt) / seconds)
		-- La robe et les cheveux suivent, et dépassent un peu
		local late = (t - startedAt) / (seconds * 1.9)
		local v = smooth(late) + 0.16 * math.sin(math.clamp(late, 0, 1) * math.pi * 2) * (1 - math.clamp(late, 0, 1))
		local flare, hair = mix(from.Flare, goal.Flare, v), mix(from.Hair, goal.Hair, v)
		local sway = mix(from.Sway, goal.Sway, u)
		world.Root = CFrame.identity
		for _, joint in joints do
			local turn: CFrame
			if joint.Kind == "Body" then
				local a, b = angles(from, joint.Name), angles(goal, joint.Name)
				turn = CFrame.fromEulerAnglesYXZ(
					math.rad(mix(a[1], b[1], u)),
					math.rad(mix(a[2], b[2], u)),
					math.rad(mix(a[3], b[3], u))
				)
			else
				local open = if joint.Kind == "Robe" then flare else hair
				if joint.Name == "Under" then
					open = 0
				elseif string.find(joint.Name, "^Veil") then
					open *= 1.35
				end
				local wave = math.sin(t * 1.9 + joint.Phase) * 0.6 + math.sin(t * 3.1 + joint.Phase * 1.7) * 0.4
				local cross = math.sin(t * 1.4 + joint.Phase * 0.6) * sway * 0.5
				turn = CFrame.fromAxisAngle(joint.Axis, math.rad(open + wave * sway))
					* CFrame.Angles(0, 0, math.rad(cross))
			end
			world[joint.Name] = world[joint.Parent] * CFrame.new(joint.At) * turn * CFrame.new(-joint.At)
		end
		for index, piece in pieces do
			if index <= gone then
				frames[index] = FAR_AWAY
				continue
			end
			local put = (world[piece.Joint] or CFrame.identity) * piece.Rest
			frames[index] = at * (put.Rotation + put.Position * scale)
		end
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	function empress:Where(name: string): Vector3
		for _, joint in joints do
			if joint.Name == name then
				local put = (world[name] or CFrame.identity) * joint.At
				return base * (put * scale)
			end
		end
		return base.Position
	end
	function empress:Dissolve(share: number, puff: (at: Vector3) -> ())
		local wanted = math.floor(math.clamp(share, 0, 1) * #pieces + 0.5)
		for index = gone + 1, wanted do
			if pieces[index].Part.LocalTransparencyModifier < 0.5 then
				puff(pieces[index].Part.Position)
			end
		end
		gone = math.max(gone, wanted)
	end
	function empress:Destroy()
		model:Destroy()
	end
	return empress
end

return Empress
