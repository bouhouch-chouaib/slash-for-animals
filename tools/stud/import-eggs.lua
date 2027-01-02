-- Range dans ReplicatedStorage/Assets/Eggs les œufs en briques importés de Blender (tools/stud/egg_kit.py).
-- À lancer dans Studio (ropilot_edit_ctx_run_command), serveur local du dépôt allumé (voir CLAUDE.md), après
-- ropilot_blender_import de chaque collection « <Id>Egg » (qui la pose dans Workspace sous ce nom) :
--   local eggs = loadstring(game:GetService("HttpService"):GetAsync("http://localhost:34873/tools/stud/import-eggs.lua", true))()
--   print(eggs({ Chick = { -3.6, 3.6, -3.6, 4.4, 0, "#FFE03E" }, ... }))   -- table donnée par `import_table` (Blender)
-- Résultat (contrat de CinematicController/Egg) : un Model par espèce, « Shell » et « Shard1 »…« Shard9 », pivot sous
-- l'œuf, sa face avant vers -Z. Les modèles importés sont supprimés ; un œuf incomplet est laissé de côté.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SHELL_HEIGHT = 8 -- LAYERS × BRICK de egg_kit.py, sans les reliefs
local SHARDS = 9

return function(list, target)
	local folder = target or ReplicatedStorage.Assets.Eggs
	local done, missing = {}, {}
	for id, spec in list do
		local source = workspace:FindFirstChild(id .. "Egg")
		local parts = {}
		for _, part in if source then source:GetDescendants() else {} do
			local piece = part:IsA("BasePart") and string.match(part.Name, "_(%w+)$")
			if piece then
				parts[piece] = part
			end
		end
		local complete = parts.Shell ~= nil
		for n = 1, SHARDS do
			complete = complete and parts["Shard" .. n] ~= nil
		end
		if not complete then
			table.insert(missing, id)
			continue
		end
		-- Origine Blender (sous l'œuf) : l'import pose le centre du dessous de la boîte
		local box, size = source:GetBoundingBox()
		local origin = box.Position
			- Vector3.new((spec[1] + spec[2]) / 2, size.Y / 2 + spec[5], -(spec[3] + spec[4]) / 2)
		local pivot = CFrame.new(origin) * CFrame.Angles(0, math.pi, 0)
		local egg = Instance.new("Model")
		egg.Name = id
		for piece, part in parts do
			local copy = part:Clone()
			copy:ClearAllChildren()
			copy.Name = piece
			copy.Anchored = true
			copy.CanCollide = false
			copy.CanQuery = false
			copy.CanTouch = false
			if copy:IsA("MeshPart") then
				copy.CollisionFidelity = Enum.CollisionFidelity.Box -- voir tools/light-models.lua
			end
			copy.Color = Color3.fromHex(spec[6])
			if piece == "Shell" then
				copy.PivotOffset = copy.CFrame:ToObjectSpace(pivot)
				egg.PrimaryPart = copy
			end
			copy.Parent = egg
		end
		egg:SetAttribute("ShellHeight", spec[7] or SHELL_HEIGHT) -- plus grand : œuf affiché plus petit
		egg:PivotTo(CFrame.new())
		local old = folder:FindFirstChild(id)
		if old then
			old:Destroy()
		end
		egg.Parent = folder
		source:Destroy()
		table.insert(done, id)
	end
	return `{#done} œuf(s) rangé(s), {#missing} incomplet(s) : {table.concat(missing, ", ")}`
end
