-- Morceaux du Titan pour les images des quêtes du Nouvel An (Config/NewYear.Quests, UIController/NewYearQuest) : copies
-- réduites des pièces de ServerStorage/NewYear/MidnightMachine, rangées dans ReplicatedStorage/Assets/NewYear. À lancer dans
-- Studio, après install.lua. Avant vers -Z, comme les autres modèles.

local SIZE = 8 -- plus grand côté, en studs
local PICTURES = {
	TitanHead = { Pieces = { Head = true } },
	TitanHand = { Pieces = { HandL = true }, Tilt = CFrame.Angles(math.rad(-38), 0, math.rad(-14)) }, -- griffes levées
	TitanHeart = { Pieces = { Body = true } },
}

local source = game:GetService("ServerStorage").NewYear.MidnightMachine
local folder = game:GetService("ReplicatedStorage").Assets.NewYear
local report = {}
for name, picture in PICTURES do
	local model = Instance.new("Model")
	model.Name = name
	for _, part in source:GetDescendants() do
		local words = string.split(part.Name, "__")
		if part:IsA("BasePart") and words[1] == "Titan" and picture.Pieces[words[2]] then
			local copy = part:Clone()
			copy:ClearAllChildren()
			copy.Anchored, copy.CanCollide, copy.CanTouch, copy.CanQuery = true, false, false, false
			copy.CollisionFidelity = Enum.CollisionFidelity.Box
			copy.Parent = model
		end
	end
	local _, size = model:GetBoundingBox()
	model:ScaleTo(SIZE / math.max(size.X, size.Y, size.Z))
	local middle = model:GetBoundingBox().Position
	model.WorldPivot = CFrame.new(middle)
	model:PivotTo(CFrame.Angles(0, math.pi, 0) * (picture.Tilt or CFrame.identity))
	model.WorldPivot = CFrame.identity
	local old = folder:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	model.Parent = folder
	table.insert(report, `{name} : {#model:GetChildren()} pièces`)
end
return table.concat(report, "\n")
