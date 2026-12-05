--!strict
-- Modèles finis des mannequins (kit stud, doc 03 §1), rangés dans la place sous
-- ReplicatedStorage/Assets/Dummies/<Id> (fabriqués par tools/stud/dummies.py) : pivot aux pieds,
-- LookVector dans le sens du visage. Lus par le serveur (mannequin du plot) et par le client
-- (aperçu du popup de déblocage).
-- Un mannequin pas encore modélisé prend le premier modèle fini de Config/Dummies.List (décision
-- du 5 déc. : plus aucun mannequin en blocs provisoires).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dummies = require(ReplicatedStorage.Config.Dummies)

local DummyAssets = {}

local function folder(): Instance?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	return assets and assets:FindFirstChild("Dummies")
end

local function named(id: string): Model?
	local dummies = folder()
	local found = dummies and dummies:FindFirstChild(id)
	return if found and found:IsA("Model") then found else nil
end

-- Modèle du mannequin `id`, ou à défaut le premier modèle fini ; nil s'il n'y en a aucun
function DummyAssets.find(id: string): Model?
	local own = named(id)
	if own then
		return own
	end
	for _, dummy in Dummies.List do
		local other = named(dummy.Id)
		if other then
			return other
		end
	end
	return nil
end

return DummyAssets
