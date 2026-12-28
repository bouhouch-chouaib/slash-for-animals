-- Range les modèles de Noël importés de Blender (tools/stud/christmas_props.py, christmas_village.py) dans ReplicatedStorage/Assets/Christmas.
-- Dans le Blender de Ropilot : animal_kit.py, christmas_props.py puis christmas_village.py dans le même espace de noms, et pour chaque modèle
--   m = ns["CHRISTMAS"][nom](); m.build(); print(ns["finish"](nom))
-- puis ropilot_blender_import de chaque collection sous le nom « N_<nom> », et ce fichier dans Studio
-- (ropilot_edit_ctx_run_command ; il rend une fonction à appeler).
-- Résultat : « Root » à l'origine Blender (au sol), regard vers -Z, une MeshPart ancrée par pièce, lueurs en Neon,
-- attribut `Height`. Le Père Noël (santa.py, import-quest-props.lua) y est copié depuis ServerStorage/Assets/Props :
-- le client en a besoin pour la cinématique. Un modèle absent de Workspace est laissé tel quel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

-- Boîtes données par `finish` (Blender) et couleurs des lueurs (GLOWS) ; Clear : pièces transparentes (la glace)
local MODELS = {
	Sleigh = {
		Low = { -5.613, -14.06, 0.201 },
		High = { 5.613, 12.766, 21.782 },
		Glows = { BodyGlowA = "#FFD85A", BodyGlowB = "#FFF3B0" },
	},
	GiftRed = { Low = { -4.05, -4.05, 0 }, High = { 4.05, 4.05, 9.866 } },
	GiftGold = { Low = { -4.05, -4.05, 0 }, High = { 4.05, 4.05, 9.866 } },
	GiftStar = {
		Low = { -4.05, -4.05, 0 },
		High = { 4.05, 4.05, 13.2 },
		Glows = { BodyGlowA = "#8FF0FF", LidGlowA = "#FFE27A" },
	},
	GiftChute = { Low = { -7.95, -7.95, 0.113 }, High = { 7.95, 7.95, 15.45 } },
	ChristmasTree = {
		Low = { -16.125, -16.125, 0 },
		High = { 16.125, 16.125, 44.4 },
		Glows = {
			StarGlowA = "#FFE27A",
			BodyGlowA = "#FF4D5E",
			BodyGlowB = "#4FC3FF",
			BodyGlowC = "#FFD23F",
			BodyGlowD = "#FF7AD1",
			BodyGlowE = "#4FC3FF",
			BodyGlowF = "#FF4D5E",
			BodyGlowG = "#FF7AD1",
			BodyGlowH = "#FFD23F",
			BodyGlowI = "#FF4D5E",
			BodyGlowJ = "#4FC3FF",
			BodyGlowK = "#FFD23F",
			BodyGlowL = "#FF7AD1",
		},
	},
	Harness = { Low = { -2.95, -5.425, 6.55 }, High = { 2.95, 4.618, 12.591 } },
	-- Village (christmas_village.py)
	SantaChalet = {
		Low = { -9.089, -5.229, 0 },
		High = { 9.089, 3.35, 17.35 },
		Glows = { BodyGlowA = "#FFD36B", BodyGlowB = "#FF5566", BodyGlowC = "#6BE07A", StarGlowA = "#FFE27A" },
	},
	CandyLamp = { Low = { -1.7, -1.7, 0 }, High = { 3.998, 1.7, 10.728 }, Glows = { BodyGlowA = "#FFE08A" } },
	NorthPoleMachine = {
		Low = { -9.35, -6.656, 0 },
		High = { 9.35, 4.7, 19.75 },
		Glows = { BodyGlowA = "#FF9A3C", BodyGlowB = "#8FF0FF" },
		Clear = { Ice = 0.2 },
	},
	SellSnow = {
		Low = { -7.3, -7.8, 3.095 },
		High = { 7.3, -0.05, 9.65 },
		Glows = { BodyGlowA = "#FFD36B", BodyGlowB = "#FF5566", BodyGlowC = "#6BE07A" },
	},
}

local function put(model, parent)
	local old = parent:FindFirstChild(model.Name)
	if old then
		old:Destroy()
	end
	model.Parent = parent
end

return function()
	local folder = ReplicatedStorage.Assets:FindFirstChild("Christmas")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Christmas"
		folder.Parent = ReplicatedStorage.Assets
	end
	local done = {}
	for name, look in MODELS do
		local source = workspace:FindFirstChild("N_" .. name)
		if not source then
			continue
		end
		-- Origine Blender dans Studio, d'après la boîte ; Blender regarde -Y, soit +Z à l'import
		local box, size = source:GetBoundingBox()
		local origin = box.Position
			- Vector3.new((look.Low[1] + look.High[1]) / 2, size.Y / 2 + look.Low[3], -(look.Low[2] + look.High[2]) / 2)
		local model = Instance.new("Model")
		model.Name = name
		local root = Instance.new("Part")
		root.Name = "Root"
		root.Size = Vector3.one * 0.2
		root.Transparency = 1
		root.CastShadow = false
		root.CFrame = CFrame.new(origin) * CFrame.Angles(0, math.pi, 0)
		root.Parent = model
		model.PrimaryPart = root
		for _, item in source:GetDescendants() do
			if item:IsA("MeshPart") then
				local part = item:Clone()
				part.Name = string.match(item.Name, "_(%w+)") or item.Name
				local glow = look.Glows and look.Glows[part.Name]
				if glow then
					part.Material = Enum.Material.Neon
					part.TextureID = ""
					part.Color = Color3.fromHex(glow)
				end
				part.Transparency = look.Clear and look.Clear[part.Name] or 0
				part.Parent = model
			end
		end
		for _, part in model:GetChildren() do
			part:ClearAllChildren()
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			if part:IsA("MeshPart") then
				part.CollisionFidelity = Enum.CollisionFidelity.Box -- voir tools/light-models.lua
			end
		end
		model:SetAttribute("Height", look.High[3])
		model:PivotTo(CFrame.new())
		put(model, folder)
		source:Destroy()
		table.insert(done, name)
	end
	local santa = ServerStorage.Assets.Props:FindFirstChild("Santa")
	if santa then
		put(santa:Clone(), folder)
		table.insert(done, "Santa")
	end
	return "Noël : " .. table.concat(done, ", ")
end
