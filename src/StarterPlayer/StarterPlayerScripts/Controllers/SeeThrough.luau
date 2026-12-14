--!strict
-- Un grand animal (porté par un joueur ou dans une base) entre la caméra et le joueur devient transparent, chez ce joueur
-- seulement : on voit toujours où on va, même derrière un éléphant colossal. Réglages : Config/Plot.SeeThrough.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local cfg = require(ReplicatedStorage.Config.Plot).SeeThrough

local SeeThrough = {}

type State = {
	Value: number,
	Belly: number, -- bas du ventre, en part de sa hauteur
	Legs: { BasePart },
}
local shown: { [Model]: State } = setmetatable({}, { __mode = "k" }) :: any

local function newState(model: Model): State
	local state: State = { Value = 0, Belly = 0, Legs = {} }
	local root, body = model.PrimaryPart, model:FindFirstChild("Body", true)
	if root and body and body:IsA("BasePart") then
		local bottom = body.Position.Y - body.Size.Y / 2 - root.Position.Y
		state.Belly = math.clamp(bottom / math.max(model:GetExtentsSize().Y, 0.1), 0, 1)
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and string.match(part.Name, "^Leg%u%u$") then
			table.insert(state.Legs, part)
		end
	end
	return state
end

-- L'animal couvre-t-il la ligne qui va de la caméra au joueur ? Sous le ventre d'un géant, seules ses pattes comptent
local function hides(state: State, feet: Vector3, reach: number, height: number): boolean
	local camera = Workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (camera and root and root:IsA("BasePart")) or camera.CameraType == Enum.CameraType.Scriptable then
		return false
	end
	local from, to = camera.CFrame.Position, root.Position
	local line = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local function crosses(spot: Vector3, radius: number): (boolean, number)
		local away = Vector3.new(spot.X - from.X, 0, spot.Z - from.Z)
		local along = if line.Magnitude > 0.1 then math.clamp(away:Dot(line) / line:Dot(line), 0, 1) else 0
		return (away - line * along).Magnitude < radius, along
	end
	if math.max(from.Y, to.Y + root.Size.Y * 1.5) < feet.Y + state.Belly * height then
		for _, leg in state.Legs do
			if crosses(leg.Position, math.max(leg.Size.X, leg.Size.Z) / 2) then
				return true
			end
		end
		return false
	end
	local crossed, along = crosses(feet, reach * cfg.Reach)
	return crossed and from.Y + (to.Y - from.Y) * along < feet.Y + height
end

-- L'animal porté au-dessus de la tête : la ligne de la caméra au joueur passe-t-elle dans son corps ?
local function covers(state: State, feet: Vector3, reach: number, height: number): boolean
	local camera = Workspace.CurrentCamera
	if not camera or camera.CameraType == Enum.CameraType.Scriptable then
		return false
	end
	local from = camera.CFrame.Position
	local flat = Vector3.new(from.X - feet.X, 0, from.Z - feet.Z).Magnitude
	-- Hauteur de cette ligne au bord de l'animal (la caméra elle-même, si elle est au-dessus ou dedans)
	local eyes = feet.Y - cfg.HeldEyes
	local edge = eyes + (from.Y - eyes) * math.min(reach * cfg.Reach / math.max(flat, 0.1), 1)
	return edge > feet.Y + state.Belly * height
end

local function fade(model: Model, height: number, dt: number, hidden: (state: State) -> boolean)
	local state = shown[model]
	if height < cfg.MinHeight and (not state or state.Value == 0) then
		return
	end
	if not state then
		state = newState(model)
		shown[model] = state
	end
	local goal = if height >= cfg.MinHeight and hidden(state) then cfg.Fade else 0
	local value = state.Value + math.clamp(goal - state.Value, -cfg.PerSecond * dt, cfg.PerSecond * dt)
	if value == state.Value then
		return
	end
	state.Value = value
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = value
		end
	end
end

-- À appeler à chaque image pour chaque animal posé dans une base
function SeeThrough.step(model: Model, feet: Vector3, reach: number, height: number, dt: number)
	fade(model, height, dt, function(state: State): boolean
		return hides(state, feet, reach, height)
	end)
end

-- Même chose pour un animal porté au-dessus de la tête d'un joueur (HoldController)
function SeeThrough.above(model: Model, feet: Vector3, reach: number, height: number, dt: number)
	fade(model, height, dt, function(state: State): boolean
		return covers(state, feet, reach, height)
	end)
end

return SeeThrough
