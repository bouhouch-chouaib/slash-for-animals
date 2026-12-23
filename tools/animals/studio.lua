-- Atelier des animaux, côté Studio en mode édition (doc 11), par ropilot_edit_ctx_run_command, serveur du dépôt allumé :
--   local A = loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/tools/animals/studio.lua", true))()
--   A.mount({ Tengu = "rbxassetid://…" })     -- monte ce que `export` a préparé ; id = son calque arc-en-ciel
--   A.stage({ { "Tengu", nil, 4.2 }, { "Tengu", "Gold", 0.6 } })   -- dans le décor : espèce, mutation, instant d'Idle
--   A.glow("Tengu", "#1FC873")                -- règle la couleur de ses lumières, puis la noter dans NEON (Blender)
--   A.try({ "Tengu" })                        -- prépare l'essai en jeu AVANT la fusion (tools/animals/play.luau)
--   A.finish()                                -- enlève tout ce que l'atelier a posé, et dit ce qui reste
-- Les réglages sont lus dans les fichiers du dépôt : le code du jeu dans la place commune n'est jamais touché.

local URL = "http://127.0.0.1:34873/"
-- La place est partagée : chacun sa scène et son essai, au nom de son compte, sinon on efface ceux de l'autre
local ME = game:GetService("StudioService"):GetUserId()
local STAGE, TRIAL = `ATELIER_ANIMAUX_{ME}`, `AtelierAnimaux_{ME}`
local CONFIG = "src/ReplicatedStorage/Config/"

local Http = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")

local function read(path)
	return (string.gsub(Http:GetAsync(URL .. path, true), "\r", ""))
end
local function load(path)
	return loadstring(read(path))()
end
-- Texte d'une entrée d'un fichier de Config : « <Id> = { … } », ou la fiche de la liste Animals
local function entry(file, id)
	local text = read(CONFIG .. file .. ".luau")
	local from = string.find(text, `\n\t{id} = \{\n`, 1, true)
	if file == "Animals" then
		local at = assert(string.find(text, `\n\t\tId = "{id}",`, 1, true), `{id} absent de Config/Animals`)
		return string.sub(text, at - 1, (string.find(text, "\n\t},\n", at, true)) + 2)
	end
	assert(from, `{id} absent de Config/{file}`)
	local open = string.find(text, "{", from, true)
	return string.sub(text, open, (string.find(text, "\n\t},\n", from, true)) + 2)
end
local function value(text)
	return loadstring("return " .. text)()
end
-- Les animaux se regardent dans leur propre biome ; ceux d'un événement météo, qui passent partout, dans le premier
local function middle(zone)
	local Zones = require(RS.Config.Zones)
	return -((Zones.ById[zone] or Zones.List[1]).Index - 1) * Zones.Layout.ZoneLength - Zones.Layout.Head
end

local A = {}

function A.mount(masks)
	local plan = Http:JSONDecode(read(".studio-push/animals.json"))
	local rig, eggs, rainbow = load("tools/stud/rig-animal.lua"), load("tools/stud/import-eggs.lua"), load("tools/stud/rainbow-skins.lua")
	local table_, names = {}, {}
	-- Tout vérifier avant de toucher à quoi que ce soit
	for id in masks do
		assert(plan[id], `{id} : pas dans le plan, relancer export`)
		-- Sans `Egg` : il n'a pas d'œuf à lui (animaux des cadeaux de Noël)
		for _, name in { "A_" .. id, `A_{id}Skins`, if plan[id].Egg then (plan[id].EggId or id) .. "Egg" else nil } do
			assert(workspace:FindFirstChild(name), `{name} n'est pas importé`)
		end
	end
	for id in masks do
		local spec = plan[id]
		spec.Id, spec.Model, spec.Skins = id, workspace["A_" .. id], workspace[`A_{id}Skins`]
		if spec.Egg then
			table_[spec.EggId or id] = spec.Egg
		end
		spec.Egg, spec.EggId = nil, nil
		local model = rig(spec)
		-- Verre : lisse et transparent au lieu du Neon ; il garde sa couleur sous les mutations
		for piece, clear in spec.Glass or {} do
			local part = model[piece]
			part.Material, part.Transparency, part.CastShadow = Enum.Material.SmoothPlastic, clear, false
		end
		local motors, skins = 0, 0
		for _, part in model:GetDescendants() do
			motors += if part:IsA("Motor6D") and part.Part0 and part.Part1 then 1 else 0
		end
		for name in model:GetAttributes() do
			skins += if string.find(name, "^Texture") then 1 else 0
		end
		table.insert(names, `{id} : {motors} articulations, {skins} mutations`)
	end
	print(table.concat(names, "\n"))
	if next(table_) then
		print(eggs(table_))
	end
	print(rainbow(masks))
	game:GetService("ChangeHistoryService"):SetWaypoint("Atelier des animaux : montage")
	A.finish()
end

function A.stage(list)
	local old = workspace:FindFirstChild(STAGE)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = STAGE
	folder.Archivable = false
	folder.Parent = workspace
	local Anims, Rig = require(RS.Config.AnimalAnims), require(RS.Shared.AnimalRig)
	local models, total, zone, gap = {}, 0, nil, 3
	for i, item in list do
		local id, mutation, time = item[1], item[2], item[3] or 0
		local fiche = value(entry("Animals", id))
		zone = zone or fiche.Zone
		local before = Anims.ById[id]
		Anims.ById[id] = value(entry("AnimalAnims", id))
		local model = assert(Rig.build("M" .. i, id, mutation, fiche.Height, CFrame.new(0, 0.1, 0)), `{id} : pas monté`)
		model:SetAttribute("Species", id) -- pour A.glow
		model.Parent = folder
		local rig = Rig.animate(model, id, time / Anims.ById[id].Idle.Seconds)
		rig:Step(0.001, 0)
		rig:Step(0, 0)
		Anims.ById[id] = before
		local low, high = math.huge, -math.huge
		for _, part in model:GetDescendants() do
			if part:IsA("MeshPart") and not string.find(part.Name, "^%u%l+%d") then -- sans les pièces projetées
				local r = math.max(part.Size.X, part.Size.Z) / 2
				low, high = math.min(low, part.Position.X - r), math.max(high, part.Position.X + r)
			end
		end
		models[i] = { model, high - low }
		total += high - low + gap
	end
	local z, x = middle(zone) - 56, -(total - gap) / 2
	for i, item in models do
		local at = x + item[2] / 2
		local turn = math.clamp(-at / 60, -0.4, 0.4)
		item[1]:PivotTo(CFrame.new(at, 0.1, z) * CFrame.Angles(0, math.pi + turn, 0))
		x += item[2] + gap
	end
	game:GetService("ContentProvider"):PreloadAsync({ folder })
	task.wait(9) -- les textures arrivent d'abord brouillées, et les lumières en dernier
	local back = math.max(32, total * 0.62)
	print(`largeur {math.round(total)} studs` .. (if total > 62 then " : trop large pour le couloir, faire deux scènes" else ""))
	print(`screen_capture : camera_position [0, 10, {z + back}], look_at_position [0, 7, {z}]`)
end

function A.glow(id, hex)
	local count, roots = 0, { RS.Assets.Animals[id] }
	-- Dans la scène, seulement les modèles de cette espèce
	local stage = workspace:FindFirstChild(STAGE)
	for _, model in if stage then stage:GetChildren() else {} do
		if model:GetAttribute("Species") == id then
			table.insert(roots, model)
		end
	end
	for _, root in roots do
		for _, part in root:GetDescendants() do
			if part:IsA("BasePart") and part:GetAttribute("Glow") then
				part.Color = Color3.fromHex(hex)
				count += 1
			end
		end
	end
	print(`{count} lumière(s) en {hex}. La noter dans NEON du fichier de la zone`)
end

function A.try(ids)
	local lines = {}
	local en = read("src/ReplicatedStorage/Shared/Strings/En.luau")
	for _, id in ids do
		local name = string.match(en, `%["Animal%.{id}"%] = ("[^\n]*"),`) or `"{id}"`
		local parts = { `Animal = {entry("Animals", id)}`, `Anims = {entry("AnimalAnims", id)}`, `Move = {entry("AnimalMoves", id)}`, `Name = {name}` }
		table.insert(lines, `\t{id} = \{ {table.concat(parts, ",\n")} },`)
	end
	A.finish(true)
	local module = Instance.new("ModuleScript")
	module.Name = TRIAL
	module.Source = string.gsub(read("tools/animals/play.luau"), "local TRIED = {}", function()
		return "local TRIED = {\n" .. table.concat(lines, "\n") .. "\n}"
	end)
	module.Parent = RS
	print(`Essai prêt : lancer le jeu, puis require(game.ReplicatedStorage.{TRIAL}). À la fin, A.finish()`)
end

function A.finish(quiet)
	local stage, trial = workspace:FindFirstChild(STAGE), RS:FindFirstChild(TRIAL)
	if stage then
		stage:Destroy()
	end
	if trial then
		trial:Destroy()
	end
	if not quiet then
		local rest = {}
		for _, child in workspace:GetChildren() do
			table.insert(rest, child.Name)
		end
		print("Rangé. Dans Workspace : " .. table.concat(rest, ", "))
	end
end

return A
