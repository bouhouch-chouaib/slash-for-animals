-- Pose les formes d'effets dans la place ouverte : ReplicatedStorage/Assets/Vfx (lues par CinematicController/Toon).
-- À lancer en mode édition (execute_luau). Le modèle vient de tools/vfx/toon_glb.py, en ligne depuis le 28 déc. 2026.
-- Le relancer remplace le dossier, sans rien mettre en ligne.
local MODEL = 127404312047710
local COUNT = 25
-- Les nuages prennent la lumière du jour ; les traits et les éclats, non
local LIT = { Puff = true }

local model = game:GetService("InsertService"):LoadAsset(MODEL)
local folder = Instance.new("Folder")
folder.Name = "Vfx"
for _, part in model:GetDescendants() do
	if part:IsA("MeshPart") then
		-- L'importateur garde la place de chaque forme : son milieu dit où était l'origine du dessin
		part:SetAttribute("Center", part.Position)
		part:SetAttribute("Size", part.Size)
		part.Material = if LIT[part.Name] then Enum.Material.SmoothPlastic else Enum.Material.Neon
		part.Color = Color3.new(1, 1, 1)
		part.Anchored, part.CastShadow = true, false
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.CollisionFidelity = Enum.CollisionFidelity.Box
		part.DoubleSided = part.Name == "Drill"
		part.Parent = folder
	end
end
model:Destroy()
local made = #folder:GetChildren()
assert(made == COUNT, `{made} formes au lieu de {COUNT}`)
local assets = game:GetService("ReplicatedStorage"):FindFirstChild("Assets")
assert(assets, "pas de dossier Assets")
local old = assets:FindFirstChild("Vfx")
if old then
	old:Destroy()
end
folder.Parent = assets
return `{made} formes posées`
