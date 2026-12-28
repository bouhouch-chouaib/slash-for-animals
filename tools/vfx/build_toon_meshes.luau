-- Fabrique les formes de tools/vfx/toon_meshes.py en MeshPart sous ReplicatedStorage/Assets/Vfx.
-- Sert au labo (EditableMesh, jamais enregistré) ; `return function(data)`.
local AssetService = game:GetService("AssetService")
local RS = game:GetService("ReplicatedStorage")
-- Les volumes prennent la lumière du jour, comme un jouet ; les traits et les éclats, non
local TOYS = { Puff = true }
local LIT = { Puff = true, Leaf = true }
return function(data)
	local assets = RS:FindFirstChild("Assets") or Instance.new("Folder", RS)
	assets.Name = "Assets"
	-- Celles déjà en ligne (tools/vfx/install-toon.lua) restent ; on ne fabrique que les nouvelles
	local folder = assets:FindFirstChild("Vfx") or Instance.new("Folder")
	folder.Name = "Vfx"
	for name, shape in data do
		if folder:FindFirstChild(name) then
			continue
		end
		local mesh = AssetService:CreateEditableMesh()
		local ids, low, high = {}, Vector3.one * 1e9, Vector3.one * -1e9
		for i = 1, #shape.V, 3 do
			local p = Vector3.new(shape.V[i], shape.V[i + 1], shape.V[i + 2])
			low, high = low:Min(p), high:Max(p)
			table.insert(ids, mesh:AddVertex(p))
		end
		local tones = {}
		for i, tone in shape.T do
			-- Les ombres des nuages tirent vers le bleu lavande : ils se lisent aussi sur la neige
			local dark = 1 - tone
			local shade = if shape.H
				then Color3.fromHex(shape.H[i])
				elseif TOYS[name] then Color3.new(1 - dark * 2.1, 1 - dark * 1.6, 1 - dark * 0.4)
				else Color3.new(tone, tone, tone)
			tones[i] = mesh:AddColor(shade, 1)
		end
		for i = 1, #shape.F, 4 do
			local ok, face = pcall(mesh.AddTriangle, mesh, ids[shape.F[i]], ids[shape.F[i + 1]], ids[shape.F[i + 2]])
			if ok and face then
				local c = tones[shape.F[i + 3]]
				mesh:SetFaceColors(face, { c, c, c })
			end
		end
		-- À taille fixe : sinon une dizaine de maillages suffit à épuiser la mémoire permise au client
		local fixed = AssetService:CreateEditableMeshAsync(Content.fromObject(mesh), { FixedSize = true })
		mesh:Destroy()
		local part = AssetService:CreateMeshPartAsync(
			Content.fromObject(fixed),
			{ CollisionFidelity = Enum.CollisionFidelity.Box }
		)
		part.Name = name
		part.Material = if LIT[name] then Enum.Material.SmoothPlastic else Enum.Material.Neon
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.DoubleSided = name == "Drill"
		part:SetAttribute("Center", Vector3.new(shape.C[1], shape.C[2], shape.C[3]))
		part:SetAttribute("Size", (high - low):Max(Vector3.one * 0.002))
		part.Parent = folder
	end
	folder.Parent = assets
	return folder
end
