--!strict
-- Modèles d'un event de saison (ReplicatedStorage/Assets/Christmas, fabriqués par tools/stud/christmas_props.py) : regard
-- vers -Z, pied à l'origine, attribut `Height`. `build` en donne une copie à la hauteur voulue ; nil : pas encore là.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SeasonModels = {}

local function folderOf(folder: string): Instance?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	return assets and assets:FindFirstChild(folder)
end

-- Tous les modèles, pour les charger d'avance
function SeasonModels.all(folder: string): { any }
	local models = folderOf(folder)
	return if models then models:GetChildren() else {}
end

function SeasonModels.find(folder: string, name: string): Model?
	local models = folderOf(folder)
	local found = models and models:FindFirstChild(name)
	return if found and found:IsA("Model") then found else nil
end

-- Hauteur du modèle dans ses unités d'origine
function SeasonModels.heightOf(model: Model): number
	return tonumber(model:GetAttribute("Height")) or model:GetExtentsSize().Y
end

function SeasonModels.build(folder: string, name: string, height: number): Model?
	local asset = SeasonModels.find(folder, name)
	if not asset then
		return nil
	end
	local model = asset:Clone()
	model:ScaleTo(height / SeasonModels.heightOf(asset))
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
		end
	end
	return model
end

return SeasonModels
