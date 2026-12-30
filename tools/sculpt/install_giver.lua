-- Le professeur qui donne les quêtes 2027 dans le lobby (Config/QuestGiver.Professor, doc 14 §11) : copie articulée de
-- ServerStorage/NewYear/ProfessorMidnight, rangée dans ReplicatedStorage/Assets/NewYear. À lancer dans Studio, après
-- install.lua. Regard vers -Z, pied à l'origine, racine ancrée et Motor6D, comme Kitsu et le Père Noël.

-- Depuis le centre du torse, modèle tourné vers +Z (les mêmes points que Config/BossScene.Professor.Joints)
local JOINTS = {
	Body = { "Root", Vector3.new(-0.1, -2, 0) },
	Head = { "Body", Vector3.new(0, 1.1, 0) },
	ArmL = { "Body", Vector3.new(1, 0.45, 0) },
	ArmR = { "Body", Vector3.new(-1.4, 0.45, -0.1) },
}
local HELD = { Coat = "Body", LegL = "Root", LegR = "Root" } -- pièces fixes : à quoi elles tiennent

local source = game:GetService("ServerStorage").NewYear.ProfessorMidnight
local folder = game:GetService("ReplicatedStorage").Assets.NewYear
local NAME = source.Name

local model = Instance.new("Model")
model.Name = NAME
local chest = source:FindFirstChild("Professor__Body", true).Position
local base = CFrame.Angles(0, math.pi, 0) * CFrame.new(-chest.X, 0, -chest.Z)

local root = Instance.new("Part")
root.Name, root.Size, root.Transparency = "Root", Vector3.one, 1
root.Anchored, root.CanCollide, root.CanTouch, root.CanQuery, root.CastShadow = true, false, false, false, false
root.CFrame, root.Parent = CFrame.identity, model

local main, extras = { Root = root }, {}
for _, part in source:GetDescendants() do
	if part:IsA("BasePart") then
		local words = string.split(part.Name, "__")
		local copy = part:Clone()
		copy:ClearAllChildren()
		copy.CFrame = base * part.CFrame
		copy.Anchored, copy.CanCollide, copy.CanTouch, copy.CanQuery, copy.Massless = false, false, false, false, true
		copy.Parent = model
		if words[3] then
			table.insert(extras, { copy, words[2] })
		else
			copy.Name = words[2]
			main[words[2]] = copy
		end
	end
end

local function weld(part: BasePart, to: BasePart)
	local made = Instance.new("Weld")
	made.Part0, made.Part1, made.C0 = to, part, to.CFrame:ToObjectSpace(part.CFrame)
	made.Parent = part
end
for _, extra in extras do
	weld(extra[1], main[extra[2]])
end
for name, to in HELD do
	weld(main[name], main[to])
end
for name, joint in JOINTS do
	local part, parent = main[name], main[joint[1]]
	local at = base * CFrame.new(chest + joint[2]) * CFrame.Angles(0, math.pi, 0) -- axes du modèle, regard vers -Z
	local motor = Instance.new("Motor6D")
	motor.Name, motor.Part0, motor.Part1 = name, parent, part
	motor.C0, motor.C1 = parent.CFrame:ToObjectSpace(at), part.CFrame:ToObjectSpace(at)
	motor.Parent = parent
end

model.PrimaryPart = root
model:SetAttribute("Height", main.Head.Position.Y + main.Head.Size.Y / 2)
local old = folder:FindFirstChild(NAME)
if old then
	old:Destroy()
end
model.Parent = folder
return `{NAME} : {#model:GetChildren()} pièces, {model:GetAttribute("Height")} de haut`
