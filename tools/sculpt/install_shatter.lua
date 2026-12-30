-- Range l'arène brisée (tools/sculpt/shatter.py), importée de Blender dans Workspace (« NewYearShatter », échelle 4,
-- ropilot_blender_import), dans ServerStorage/NewYear. À lancer dans Studio, après install.lua : sa texture est celle de
-- l'arène. Son pivot est le centre du sol, comme les autres modèles du boss ; ses pièces sont posées là où est le vrai sol
-- (sauf les rochers, à côté).

local ServerStorage = game:GetService("ServerStorage")

local GLOW = { glow = "#1672FF", glowL = "#36A4FF" }
local HUB = Vector3.new(0.0329, -0.0854, -0.0289) -- le milieu de la lumière du moyeu, depuis le centre du sol

local source = workspace:FindFirstChild("NewYearShatter")
local folder = ServerStorage.NewYear
local lamp = source and source:FindFirstChild("Shatter__Hub__glow", true)
if not source or not lamp then
	return "NewYearShatter absent de Workspace"
end
local origin = CFrame.new(lamp.Position - HUB)
local made = Instance.new("Model")
made.Name = "NewYearShatter"
for _, part in source:GetDescendants() do
	if part:IsA("BasePart") then
		local copy = part:Clone()
		copy:ClearAllChildren()
		copy.Anchored, copy.CanCollide, copy.CanTouch, copy.CanQuery = true, false, false, false
		copy.CollisionFidelity = Enum.CollisionFidelity.Box
		copy.CastShadow = false
		local glow = GLOW[string.split(copy.Name, "__")[3]]
		if glow then
			copy.Material, copy.Color, copy.TextureID = Enum.Material.Neon, Color3.fromHex(glow), ""
		else
			copy.Material, copy.Color = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1)
			copy.TextureID = folder.NewYearArena.Arena__Floor.TextureID
		end
		copy.CFrame = origin:ToObjectSpace(part.CFrame)
		copy.Parent = made
	end
end
made.WorldPivot = CFrame.identity
local old = folder:FindFirstChild(made.Name)
if old then
	old:Destroy()
end
made.Parent = folder
source:Destroy()
return `{made.Name} {#made:GetChildren()} pièces`
