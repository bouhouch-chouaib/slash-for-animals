-- Monte un animal et son œuf importés de Blender (tools/stud/<zone>_animals.py) dans ReplicatedStorage/Assets.
-- À lancer dans Studio (ropilot_edit_ctx_run_command), serveur local du dépôt allumé (voir CLAUDE.md) :
--   local rig = loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/stud/rig-animal.lua", true))()
--   rig({
--       Id = "Chick", Model = workspace.A_Chick, Egg = workspace.A_ChickEgg, Skins = workspace.A_ChickSkins,
--       Low = { -3.692, -4.326 }, High = { 3.692, 4.45, 11.1 },   -- boîte donnée par `finish` (Blender)
--       Pivots = { Body = { 0, 0.2, 1.6 }, ... },                  -- PIVOTS du fichier de la zone (Blender)
--       Parents = { EarL = "Head", ... },                         -- PARENTS du fichier de la zone (facultatif)
--       Colors = { Body = "#FFE03E", ... }, EggColor = "#FFE03E",  -- couleur des éclats de chaque pièce
--   })                                                          -- (et couleur du Neon des pièces « …Glow… »)
-- Résultat (contrat de Shared/AnimalRig et de CinematicController/Egg) : Assets/Animals/<Id>, « Root » au sol,
-- regard vers -Z, une MeshPart par pièce tenue par un Motor6D du même nom ; Assets/Eggs/<Id>, pièce « Shell ».
-- Les pièces « <Pièce>Glow<Lettre> » (parties lumineuses) passent en Neon, sans texture, attribut `Glow`,
-- soudées à <Pièce> par une WeldConstraint (pas de Motor6D : elles suivent la pièce sans animation à elles).
-- Les modèles importés sont supprimés à la fin.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Pièces accrochées au sol plutôt qu'au corps : les pattes (« Leg » : l'unique jambe du Parapluie hanté), la boule de
-- la Lionne-dragon et la corniche de la Gargouille ne suivent pas ses balancements
local ON_ROOT = { Body = true, Orb = true, Ledge = true } -- et toute pièce dont le nom commence par « Leg »
local SHELL_HEIGHT = 8 -- coquille de animal_kit.py, sans les accessoires

local function folder(name)
	local assets = ReplicatedStorage.Assets
	local found = assets:FindFirstChild(name)
	if not found then
		found = Instance.new("Folder")
		found.Name = name
		found.Parent = assets
	end
	return found
end

local function clean(part)
	for _, child in part:GetChildren() do
		child:Destroy()
	end
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	-- Rien ne le touche : une boîte, sinon sa forme détaillée part chez chaque joueur à l'arrivée (tools/light-models.lua)
	if part:IsA("MeshPart") then
		part.CollisionFidelity = Enum.CollisionFidelity.Box
	end
end

local function replace(parent, model)
	local old = parent:FindFirstChild(model.Name)
	if old then
		old:Destroy()
	end
	model.Parent = parent
end

return function(spec)
	-- Origine Blender (0, 0, 0) dans Studio : l'import pose le centre du dessous de la boîte
	local box, size = spec.Model:GetBoundingBox()
	local origin = box.Position
		- Vector3.new((spec.Low[1] + spec.High[1]) / 2, size.Y / 2, -(spec.Low[2] + spec.High[2]) / 2)
	local facing = CFrame.Angles(0, math.pi, 0)

	local model = Instance.new("Model")
	model.Name = spec.Id
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.one * 0.2
	root.Transparency = 1
	root.Anchored = true
	root.Massless = true
	root.CastShadow = false
	clean(root)
	root.CFrame = facing + origin
	root.Parent = model
	model.PrimaryPart = root

	local parts = { Root = root }
	for _, source in spec.Model:GetDescendants() do
		if source:IsA("MeshPart") then
			local piece = source.Name:match("_(%w+)")
			local part = source:Clone()
			clean(part)
			part.Name = piece
			part.Anchored = false
			part.Massless = true
			part.Color = Color3.fromHex(spec.Colors[piece])
			if string.find(piece, "Glow") then
				part.Material = Enum.Material.Neon
				part.TextureID = ""
				part:SetAttribute("Glow", true)
			end
			part.Parent = model
			parts[piece] = part
		end
	end
	for piece, part in parts do
		local holder = string.match(piece, "^(%w-)Glow")
		if holder then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = assert(parts[holder], `pièce {holder} introuvable pour {piece}`)
			weld.Part1 = part
			weld.Parent = part
		end
	end
	for piece, at in spec.Pivots do
		local parent = spec.Parents and spec.Parents[piece]
		local base = if parent then parts[parent] elseif ON_ROOT[piece] or string.sub(piece, 1, 3) == "Leg" then root else parts.Body
		local joint = facing + (origin + Vector3.new(at[1], at[3], -at[2]))
		local motor = Instance.new("Motor6D")
		motor.Name = piece
		motor.Part0 = base
		motor.Part1 = parts[piece]
		motor.C0 = base.CFrame:ToObjectSpace(joint)
		motor.C1 = parts[piece].CFrame:ToObjectSpace(joint)
		motor.Parent = base
	end
	model:SetAttribute("Height", spec.High[3])

	-- Textures des mutations : elles passent par l'import d'un petit modèle (« Skin_<Mutation> »), sinon la
	-- place refuse de les charger
	if spec.Skins then
		for _, skin in spec.Skins:GetDescendants() do
			if skin:IsA("MeshPart") then
				model:SetAttribute("Texture" .. skin.Name:match("Skin_(%a+)"), skin.TextureID)
			end
		end
		spec.Skins:Destroy()
	end
	model:PivotTo(CFrame.new())
	replace(folder("Animals"), model)
	spec.Model:Destroy()

	if spec.Egg then
		local shell = spec.Egg:FindFirstChildWhichIsA("MeshPart", true):Clone()
		clean(shell)
		shell.Name = "Shell"
		shell.Anchored = true
		shell.Color = Color3.fromHex(spec.EggColor)
		shell.PivotOffset = CFrame.new(0, -shell.Size.Y / 2, 0) * facing
		local egg = Instance.new("Model")
		egg.Name = spec.Id
		shell.Parent = egg
		egg.PrimaryPart = shell
		egg:SetAttribute("ShellHeight", SHELL_HEIGHT)
		egg:PivotTo(CFrame.new())
		replace(folder("Eggs"), egg)
		spec.Egg:Destroy()
	end
	return model
end
