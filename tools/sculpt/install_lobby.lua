-- Range le lobby du Nouvel An (tools/sculpt/lobby.py, « NewYearLobby », échelle 1,8) et l'épée Bouquet Final
-- (tools/blades/designs.py, « GrandFinale »), importés de Blender dans Workspace (ropilot_blender_import), dans
-- ReplicatedStorage/Assets. À lancer dans Studio.
-- Portail et panneau : pivot au sol, face vers -Z. Une pièce qui tourne (aiguilles, tourbillon) a son propre pivot au
-- centre du cadran. La lame : pivot sur la prise, comme les autres (Shared/BladeAssets).

local SCALE = 1.8
local LOW = Vector3.new(0.00699, -0.46, 0) -- bas-centre de l'import, en unités Blender (x, z, -y), depuis l'origine des modèles
local DIAL = 4.35 -- centre du cadran
local GRIP = 2.33 -- la prise de la main, depuis le bas de l'épée
local GLOW = { glow = "#2A6BFF", glowL = "#5CC4FF", hot = "#FFC24A" }
local FIRE = { Glow = "#FFC83A", GlowB = "#38CFFF", GlowV = "#A06BFF", GlowG = "#55F0A6" }
local TURNS = { HandHour = true, HandMinute = true, VeilA = true, VeilB = true, VeilC = true }
local NAMES = { Portal = "NewYearPortal", Panel = "NewYearBoard", Hat = "NewYearHat" }

local assets = game:GetService("ReplicatedStorage").Assets

local function put(model: Model, folder: Instance)
	local old = folder:FindFirstChild(model.Name)
	if old then
		old:Destroy()
	end
	model.Parent = folder
end

local lobby = workspace:FindFirstChild("NewYearLobby")
local sword = workspace:FindFirstChild("GrandFinale")
if not lobby or not sword then
	return "NewYearLobby ou GrandFinale absent de Workspace"
end
local report = {}

-- Le lobby. L'import met l'avant vers +Z : demi-tour
local function bottom(model: Instance): Vector3
	local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			low = low:Min(part.Position - part.Size / 2)
			high = high:Max(part.Position + part.Size / 2)
		end
	end
	return Vector3.new((low.X + high.X) / 2, low.Y, (low.Z + high.Z) / 2)
end
local origin = CFrame.new(bottom(lobby) - LOW * SCALE) * CFrame.Angles(0, math.pi, 0)
local texture = ""
for _, part in lobby:GetDescendants() do
	if part:IsA("MeshPart") and part.TextureID ~= "" then
		texture = part.TextureID
	end
end
for key, name in NAMES do
	local model = Instance.new("Model")
	model.Name = name
	for _, part in lobby:GetDescendants() do
		local words = string.split(part.Name, "__")
		if not part:IsA("BasePart") or words[1] ~= key then
			continue
		end
		local copy = part:Clone()
		copy:ClearAllChildren()
		copy.Name = words[2] .. (if words[3] then "_" .. words[3] else "")
		copy.Anchored, copy.CanCollide, copy.CanTouch, copy.CanQuery = true, false, false, false
		copy.CollisionFidelity = Enum.CollisionFidelity.Box
		local glow = GLOW[words[3]]
		if glow then
			copy.Material, copy.Color, copy.TextureID, copy.CastShadow = Enum.Material.Neon, Color3.fromHex(glow), "", false
		else
			copy.Material, copy.Color, copy.TextureID = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1), texture
		end
		copy.CFrame = origin:ToObjectSpace(part.CFrame)
		if TURNS[words[2]] then
			copy.PivotOffset = copy.CFrame:ToObjectSpace(CFrame.new(0, DIAL * SCALE, copy.Position.Z))
		end
		copy.Parent = model
	end
	model.WorldPivot = CFrame.identity
	model:SetAttribute("Height", model:GetExtentsSize().Y)
	put(model, assets.NewYear)
	table.insert(report, `{name} {#model:GetChildren()} pièces, {model:GetExtentsSize()}`)
end
lobby:Destroy()

-- L'épée
local grip = CFrame.new(bottom(sword) + Vector3.yAxis * GRIP)
local blade = Instance.new("Model")
blade.Name = "GrandFinale"
local root: BasePart? = nil
for _, part in sword:GetDescendants() do
	if part:IsA("BasePart") then
		local copy = part:Clone()
		copy:ClearAllChildren()
		copy.CFrame = grip:ToObjectSpace(part.CFrame)
		copy.CanCollide, copy.CanTouch, copy.CanQuery = false, false, false
		local fire = FIRE[string.gsub(copy.Name, "^GrandFinale_", "")]
		if fire then
			copy.Material, copy.Color = Enum.Material.Neon, Color3.fromHex(fire)
		end
		if copy.Name == "GrandFinale_Gold" then
			root = copy
		end
		copy.Parent = blade
	end
end
assert(root)
for _, part in blade:GetChildren() do
	if part ~= root then
		local weld = Instance.new("WeldConstraint")
		weld.Name = "RopilotWeld"
		weld.Part0, weld.Part1 = root, part
		weld.Parent = root
	end
end
blade.PrimaryPart = root
root.PivotOffset = root.CFrame:Inverse()
put(blade, assets.Blades)
sword:Destroy()
table.insert(report, `GrandFinale {#blade:GetChildren()} pièces, pivot {blade:GetPivot()}`)
return table.concat(report, "\n")
