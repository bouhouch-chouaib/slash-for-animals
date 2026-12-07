--!strict
-- Modèles finis des lames (étape 9 bis), rangés dans la place sous ReplicatedStorage/Assets/Blades/<Id>
-- (fabriqués par tools/blades) : pivot sur la prise de la main, lame le long de +Y, tranchant vers −Z
-- (même repère que les blocs provisoires de Config/Provisional et Config/TrainingWeapons).
-- Une lame pas encore modélisée garde ses blocs provisoires : find rend nil.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BladeAssets = {}

function BladeAssets.find(id: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local blades = assets and assets:FindFirstChild("Blades")
	local found = blades and blades:FindFirstChild(id)
	return if found and found:IsA("Model") then found else nil
end

-- Doubles lames : la lame de la main gauche a son propre modèle (<Id>_Left) quand elle diffère de
-- celle de la main droite (Jumelles Givre-Braise : feu à droite, glace à gauche) ; sinon la même
function BladeAssets.leftId(id: string): string
	local left = id .. "_Left"
	return if BladeAssets.find(left) then left else id
end

-- Copie prête à poser : pièces ancrées ou non, sans collision ni requêtes
function BladeAssets.clone(id: string, anchored: boolean): Model?
	local asset = BladeAssets.find(id)
	if not asset then
		return nil
	end
	local model = asset:Clone()
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = anchored
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
		end
	end
	return model
end

-- Étendue le long de la lame (axe +Y du pivot) : du bas du pommeau à la pointe, en studs
function BladeAssets.span(id: string): (number?, number?)
	local asset = BladeAssets.find(id)
	if not asset then
		return nil, nil
	end
	local pivot = asset:GetPivot()
	local low, high = math.huge, -math.huge
	for _, part in asset:GetDescendants() do
		if part:IsA("BasePart") then
			local half = part.Size / 2
			for _, corner in
				{
					Vector3.new(half.X, half.Y, half.Z),
					Vector3.new(-half.X, half.Y, half.Z),
					Vector3.new(half.X, -half.Y, half.Z),
					Vector3.new(-half.X, -half.Y, half.Z),
					Vector3.new(half.X, half.Y, -half.Z),
					Vector3.new(-half.X, half.Y, -half.Z),
					Vector3.new(half.X, -half.Y, -half.Z),
					Vector3.new(-half.X, -half.Y, -half.Z),
				}
			do
				local y = pivot:PointToObjectSpace(part.CFrame * corner).Y
				low = math.min(low, y)
				high = math.max(high, y)
			end
		end
	end
	return low, high
end

return BladeAssets
