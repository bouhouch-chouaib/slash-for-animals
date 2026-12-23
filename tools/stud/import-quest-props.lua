-- Range Kitsu, le Père Noël, le panneau et les cinq coffres importés de Blender (tools/stud/quest_giver.py, santa.py
-- et chests.py).
-- À lancer dans Studio (ropilot_edit_ctx_run_command), serveur local du dépôt allumé (voir CLAUDE.md), après
-- ropilot_blender_import de chaque collection sous le nom « Q_<Collection> » :
--   print(loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/stud/import-quest-props.lua", true))()())
-- Résultat : ServerStorage/Assets/Props/Kitsu et Santa (« Root » au sol, une pièce par articulation, comme un animal) et
-- QuestBoard ; ReplicatedStorage/Assets/Chests/<Coffre> (« Root », « Body », « Lid » sur sa charnière, lueurs en Neon).
-- Un modèle absent de Workspace est laissé tel quel. Les modèles importés sont supprimés.

local Http = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

-- Boîtes données par `finish` (Blender), puis articulations (PIVOTS, PARENTS, HINGE)
local KITSU = {
	Low = { -9.538, -6.6 },
	High = { 6.86, 10.328, 22.5 },
	Pivots = {
		Body = { 0, 0.1, 7.2 },
		Head = { 0, 0.4, 13 },
		ArmL = { 4.2, 0.1, 11.8 },
		ArmR = { -4.2, 0.1, 11.8 },
		LegL = { 2.1, 0.2, 6.6 },
		LegR = { -2.1, 0.2, 6.6 },
		TailA = { -0.4, 2.2, 7 },
		TailB = { -4.4, 7.5, 7.3 },
		EarL = { 3, 0.5, 18.4 },
		EarR = { -3, 0.5, 18.4 },
	},
	Parents = { TailB = "TailA", EarL = "Head", EarR = "Head" },
	Colors = {
		Body = "#2F3F8F",
		Head = "#FF8A33",
		ArmL = "#2F3F8F",
		ArmR = "#2F3F8F",
		LegL = "#3B3F58",
		LegR = "#3B3F58",
		TailA = "#FF8A33",
		TailB = "#FF8A33",
		EarL = "#FF8A33",
		EarR = "#FF8A33",
	},
}
-- Le Père Noël : mêmes noms de pièces ; la pointe du bonnet (TailA, TailB) est tenue par la tête
local SANTA = {
	Low = { -8.573, -4.9 },
	High = { 8.27, 7.875, 22.628 },
	Pivots = {
		Body = { 0, 0.1, 7.2 },
		Head = { 0, 0.4, 13 },
		ArmL = { 4.6, 0.1, 11.8 },
		ArmR = { -4.6, 0.1, 11.8 },
		LegL = { 2.1, 0.2, 6.6 },
		LegR = { -2.1, 0.2, 6.6 },
		TailA = { 0.2, 0.5, 20.2 },
		TailB = { 3.1, 2, 21.3 },
		EarL = { 0.1, -3.4, 14.3 },
		EarR = { -0.1, -3.4, 14.3 },
	},
	Parents = { TailA = "Head", TailB = "TailA", EarL = "Head", EarR = "Head" },
	Colors = {
		Body = "#D8232F",
		Head = "#FFFFFF",
		ArmL = "#D8232F",
		ArmR = "#D8232F",
		LegL = "#3A2A33",
		LegR = "#3A2A33",
		TailA = "#D8232F",
		TailB = "#D8232F",
		EarL = "#FFFFFF",
		EarR = "#FFFFFF",
	},
}
local CHESTS = {
	Free = { Top = 4.57, Box = "#B9713C", Gem = "#FF2E9A", Glow = "#FFE36B" },
	Wood = { Top = 4.57, Box = "#C98B4E", Gem = "#5BEA2E", Glow = "#D9FF7A" },
	Silver = { Top = 4.57, Box = "#3F6FC4", Gem = "#43C8FF", Glow = "#BFF0FF" },
	Gold = { Top = 5.165, Box = "#B3242F", Gem = "#FF8A2B", Glow = "#FFE36B" },
	Dragon = { Top = 6.131, Box = "#4B2A86", Gem = "#FF5A2B", Glow = "#FF9A3C" },
}
local BOARD_LAMP = "#FFB23A"

local function folder(parent, name)
	local found = parent:FindFirstChild(name)
	if not found then
		found = Instance.new("Folder")
		found.Name = name
		found.Parent = parent
	end
	return found
end

local function put(model, parent)
	local old = parent:FindFirstChild(model.Name)
	if old and old ~= model then
		old:Destroy()
	end
	model.Parent = parent
end

return function()
	local rig = loadstring(Http:GetAsync("http://127.0.0.1:34873/tools/stud/rig-animal.lua", true))()
	local props = folder(folder(ServerStorage, "Assets"), "Props")
	local chests = folder(ReplicatedStorage.Assets, "Chests")
	local done = {}

	for id, look in { Kitsu = KITSU, Santa = SANTA } do
		local source = workspace:FindFirstChild("Q_" .. id)
		if source then
			look.Id, look.Model = id, source
			put(rig(look), props)
			table.insert(done, id)
		end
	end

	for id, look in CHESTS do
		local source = workspace:FindFirstChild("Q_Chest" .. id)
		if source then
			local model = rig({
				Id = id,
				Model = source,
				Low = { -2.97, -2.58 },
				High = { 2.97, 2.257, look.Top },
				Pivots = { Body = { 0, 0, 0 }, Lid = { 0, 1.85, 2.45 } },
				Colors = { Body = look.Box, Lid = look.Box, BodyGlowA = look.Glow, LidGlowA = look.Gem },
			})
			put(model, chests)
			table.insert(done, "Chests/" .. id)
		end
	end

	local source = workspace:FindFirstChild("Q_QuestBoard")
	if source then
		-- Pivot au sol, sous le milieu du panneau (origine Blender), façade vers -Z
		local box, size = source:GetBoundingBox()
		local origin = box.Position - Vector3.new((-8.315 + 9.295) / 2, size.Y / 2, -(-4.4 + 3.528) / 2)
		local board = Instance.new("Model")
		board.Name = "QuestBoard"
		for _, part in source:GetDescendants() do
			if part:IsA("MeshPart") then
				local copy = part:Clone()
				copy:ClearAllChildren()
				copy.Name = string.match(copy.Name, "_(%w+)$")
				copy.Anchored = true
				copy.CanCollide = false
				copy.CanQuery = false
				copy.CanTouch = false
				if string.find(copy.Name, "Glow") then
					copy.Material = Enum.Material.Neon
					copy.TextureID = ""
					copy.Color = Color3.fromHex(BOARD_LAMP)
				end
				copy.Parent = board
			end
		end
		board.WorldPivot = CFrame.new(origin) * CFrame.Angles(0, math.pi, 0)
		board:PivotTo(CFrame.new())
		put(board, props)
		source:Destroy()
		table.insert(done, "QuestBoard")
	end
	return "Rangés : " .. table.concat(done, ", ")
end
