-- À lancer en mode édition, puis enregistrer la place. Sans effet si c'est déjà fait ; à relancer si des modèles ont été
-- importés sans passer par tools/stud.
-- Chaque joueur télécharge tout ReplicatedStorage avant d'entrer. Une MeshPart y transporte sa forme de collision
-- détaillée (8 Mo pour les animaux et les œufs), même quand rien ne la touche : une simple boîte suffit alors.
-- L'image ne change pas. Les pièces qui servent aux collisions ou aux rayons ne sont pas touchées.
-- Studio recalcule les formes en arrière-plan : environ 10 min pour 4 500 pièces. Attendre avant d'enregistrer, sinon une
-- partie du poids reste dans la place (il partira à un enregistrement suivant).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

-- Les décors de ServerStorage sont copiés dans ReplicatedStorage à l'ouverture du serveur (NatureService, WeatherService)
local items = ReplicatedStorage.Assets:GetDescendants()
local stored = ServerStorage:FindFirstChild("Assets")
if stored then
	for _, item in stored:GetDescendants() do
		table.insert(items, item)
	end
end

local lightened, kept, already = 0, 0, 0
for _, item in items do
	if item:IsA("MeshPart") then
		if item.CanCollide or item.CanQuery or item.CanTouch then
			kept += 1
		elseif item.CollisionFidelity == Enum.CollisionFidelity.Box then
			already += 1
		else
			item.CollisionFidelity = Enum.CollisionFidelity.Box
			lightened += 1
			if lightened % 200 == 0 then
				task.wait()
			end
		end
	end
end
return string.format("%d pièces allégées, %d déjà faites, %d laissées (collisions)", lightened, already, kept)
