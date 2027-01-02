-- Envoie dans Studio les scripts préparés par `python tools/studio_push.py` (remplace Rojo).
-- À lancer en mode édition avec ropilot_edit_ctx_run_command (paramètre « lua » = ce fichier).
-- Prérequis : `python -m http.server 34873 --bind 127.0.0.1` lancé à la racine du dépôt.
-- Crée les dossiers et scripts manquants, change la classe si besoin (en gardant les enfants),
-- colle le code, puis vérifie que Studio a bien le même texte que le fichier.
-- Avant d'écrire, compare chaque script de Studio aux versions connues de la copie qui envoie : s'il
-- a été modifié par quelqu'un d'autre, rien n'est envoyé.

-- « localhost » et pas 127.0.0.1 : depuis janv. 2027, Studio refuse les adresses écrites en chiffres
local URL = "http://localhost:34873/"

local Http = game:GetService("HttpService")
local SES = game:GetService("ScriptEditorService")
local Encoding = game:GetService("EncodingService")

local SCRIPT_CLASSES = { Script = true, LocalScript = true, ModuleScript = true }

local function resolve(segment, parent)
	if segment.class == "Service" then
		return game:GetService(segment.name)
	end
	local child = parent:FindFirstChild(segment.name)
	if segment.class == "Existing" then
		assert(child, "Introuvable dans Studio : " .. parent:GetFullName() .. "." .. segment.name)
		return child
	end
	if child and child.ClassName ~= segment.class then
		-- Changement de classe (ex. Folder → ModuleScript) : on garde les enfants
		local replacement = Instance.new(segment.class)
		replacement.Name = segment.name
		for _, grandChild in child:GetChildren() do
			grandChild.Parent = replacement
		end
		child:Destroy()
		replacement.Parent = parent
		child = replacement
	elseif not child then
		child = Instance.new(segment.class)
		child.Name = segment.name
		child.Parent = parent
	end
	if type(segment.attributes) == "table" then
		for key, value in segment.attributes do
			child:SetAttribute(key, value)
		end
	end
	return child
end

local function find(names)
	local current = game:GetService(names[1])
	for i = 2, #names do
		current = current and current:FindFirstChild(names[i])
	end
	return current
end

local function stripCR(text)
	return (string.gsub(text, "\r", ""))
end

-- Même empreinte que `digest` dans studio_push.py
local function digest(text)
	local raw = Encoding:ComputeStringHash(stripCR(text), Enum.HashAlgorithm.Sha1)
	return (string.gsub(raw, ".", function(char)
		return string.format("%02x", string.byte(char))
	end))
end

-- Le code est dans le plan : une seule requête, car Studio met 0,2 s par requête et les traite une par une
local plan = Http:JSONDecode(Http:GetAsync(URL .. ".studio-push/plan.json", true))
local sent, same, removed, pruned, failed = 0, 0, 0, 0, 0

-- Scripts de Studio dont la version est inconnue de cette copie : on s'arrête avant toute écriture
local conflicts = {}
for _, item in plan.items do
	local names = {}
	for _, segment in item.path do
		table.insert(names, segment.name)
	end
	local instance = find(names)
	if instance and SCRIPT_CLASSES[instance.ClassName] and instance.Source ~= "" then
		if not table.find(item.known, digest(instance.Source)) then
			table.insert(conflicts, item.file)
		end
	end
end
if #conflicts > 0 then
	error(
		"REFUS, rien n'a été envoyé. Version inconnue dans Studio (modifiée par quelqu'un d'autre) : "
			.. table.concat(conflicts, ", "),
		0
	)
end

for _, item in plan.items do
	local ok, err = pcall(function()
		local instance = nil
		for _, segment in item.path do
			instance = resolve(segment, instance)
		end
		assert(SCRIPT_CLASSES[instance.ClassName], item.file .. " n'est pas un script dans Studio")
		local source = item.text
		if stripCR(instance.Source) == source then
			same += 1 -- rien à écrire : un envoi complet ne prend que le temps des vrais changements
			return
		end
		SES:UpdateSourceAsync(instance, function()
			return source
		end)
		assert(stripCR(instance.Source) == source, "le code dans Studio ne correspond pas au fichier")
		sent += 1
	end)
	if not ok then
		failed += 1
		warn("ÉCHEC", item.file, err)
	end
end

for _, names in plan.remove do
	local instance = find(names)
	if instance and SCRIPT_CLASSES[instance.ClassName] then
		print("Retiré", instance:GetFullName())
		instance:Destroy()
		removed += 1
	end
end

-- Envoi complet : supprime les scripts des racines du projet qui n'existent plus dans le dépôt
if #plan.prune > 0 then
	local keep = {}
	for _, names in plan.keep do
		keep[table.concat(names, "/")] = true
	end
	for _, rootPath in plan.prune do
		local names = {}
		for _, segment in rootPath do
			table.insert(names, segment.name)
		end
		local root = find(names)
		if root then
			for _, descendant in root:GetDescendants() do
				if descendant.Parent and SCRIPT_CLASSES[descendant.ClassName] then
					local path = {}
					local node = descendant
					while node and node ~= game do
						table.insert(path, 1, node.Name)
						node = node.Parent
					end
					if not keep[table.concat(path, "/")] then
						print("Supprimé (absent du dépôt)", descendant:GetFullName())
						descendant:Destroy()
						pruned += 1
					end
				end
			end
		end
	end
end

print(
	string.format(
		"[push-to-studio] %d envoyé(s), %d déjà à jour, %d retiré(s), %d supprimé(s), %d échec(s)",
		sent,
		same,
		removed,
		pruned,
		failed
	)
)
