-- Range l'Œuf 2027 et son aura (tools/stud/new_year_egg.py), importés de Blender dans Workspace (« NewYearEgg »,
-- « NewYearAura » et « NewYearStar », ropilot_blender_import). À lancer dans Studio avec la fonction que rend import-eggs.lua :
--   install(eggs)
-- Résultat : ReplicatedStorage/Assets/Eggs/NewYearEgg (Config/Boss.EggLook), et Assets/NewYear avec Nimbus, Halo, Medal et Star.
-- Le pivot de Nimbus et de Halo est celui de l'œuf (dessous, face avant vers -Z), à la même échelle.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EGG = { -5.6, 5.6, -4.4, 4, 0, "#FFC526" } -- `import_table` (Blender)
local AURA = { X = { -9.89, 32.11 }, Y = { -2.88, 3.28 }, Bottom = -5.49 }

return function(importEggs)
	local assets = ReplicatedStorage.Assets
	local report = importEggs({ NewYear = EGG })
	local egg = assets.Eggs:FindFirstChild("NewYear")
	if egg then
		local old = assets.Eggs:FindFirstChild("NewYearEgg")
		if old then
			old:Destroy()
		end
		egg.Name = "NewYearEgg"
	end
	local source = workspace:FindFirstChild("NewYearAura")
	if not source then
		return report .. " ; aura absente"
	end
	local box, size = source:GetBoundingBox()
	local origin = box.Position
		- Vector3.new((AURA.X[1] + AURA.X[2]) / 2, size.Y / 2 + AURA.Bottom, -(AURA.Y[1] + AURA.Y[2]) / 2)
	local pivot = CFrame.new(origin) * CFrame.Angles(0, math.pi, 0)
	local folder = assets:FindFirstChild("NewYear") or Instance.new("Folder")
	folder.Name = "NewYear"
	folder.Parent = assets
	for _, part in source:GetDescendants() do
		local name = part:IsA("BasePart") and string.match(part.Name, "_(%w+)$")
		if name then
			local old = folder:FindFirstChild(name)
			if old then
				old:Destroy()
			end
			local copy = part:Clone()
			copy:ClearAllChildren()
			copy.Name = name
			copy.Anchored = true
			copy.CanCollide = false
			copy.CanQuery = false
			copy.CanTouch = false
			copy.CastShadow = false
			if copy:IsA("MeshPart") then
				copy.CollisionFidelity = Enum.CollisionFidelity.Box -- voir tools/light-models.lua
			end
			if name ~= "Medal" then
				copy.PivotOffset = copy.CFrame:ToObjectSpace(pivot)
			end
			copy:PivotTo(CFrame.new())
			copy.Parent = folder
		end
	end
	source:Destroy()
	local star = workspace:FindFirstChild("NewYearStar")
	local shape = star and star:FindFirstChildWhichIsA("MeshPart", true)
	if star and shape then
		local old = folder:FindFirstChild("Star")
		if old then
			old:Destroy()
		end
		local copy = shape:Clone()
		copy:ClearAllChildren()
		copy.Name = "Star"
		copy.Anchored = true
		copy.CanCollide = false
		copy.CanQuery = false
		copy.CanTouch = false
		copy.CastShadow = false
		copy.CollisionFidelity = Enum.CollisionFidelity.Box
		copy.Material = Enum.Material.Neon
		copy.Color = Color3.fromHex("#FFC21A")
		copy.CFrame = CFrame.identity
		copy.Parent = folder
		star:Destroy()
	end
	return report .. ` ; aura : {#folder:GetChildren()} pièces`
end
