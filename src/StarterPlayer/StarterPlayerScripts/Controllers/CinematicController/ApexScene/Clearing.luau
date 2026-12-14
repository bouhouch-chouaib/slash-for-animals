--!strict
-- Fait place nette dans le couloir pour les grands plans du palier 5 : la caméra recule loin, et les arches entre
-- biomes ou les rochers boucheraient la vue. Caché seulement chez ce joueur, et rendu à la fin.

local Workspace = game:GetService("Workspace")

local Clearing = {}

local FOLDERS = { "Props", "Arch" }

-- Entre `back` studs derrière `ground` et `front` studs devant, dans le sens `ahead` (`arches` pour les arches, qui se
-- découpent loin derrière l'animal) ; `half` : demi-largeur du couloir.
-- Renvoie de quoi tout remontrer
function Clearing.make(
	ground: Vector3,
	ahead: Vector3,
	back: number,
	front: number,
	arches: number,
	half: number
): () -> ()
	local hidden: { BasePart } = {}
	local signs: { LayerCollector } = {}
	local lane = Workspace:FindFirstChild("Lane")
	for _, zone in if lane then lane:GetChildren() else {} do
		for _, name in FOLDERS do
			local folder = zone:FindFirstChild(name)
			for _, item in if folder then folder:GetDescendants() else {} do
				if not item:IsA("BasePart") then
					continue
				end
				local away = (item.Position - ground):Dot(ahead)
				local isArch = name == "Arch"
				if away < -back or away > (if isArch then arches else front) then
					continue
				end
				if not isArch and math.abs(item.Position.X) > half then
					continue
				end
				item.LocalTransparencyModifier = 1
				table.insert(hidden, item)
				for _, sign in item:GetDescendants() do
					if sign:IsA("SurfaceGui") or sign:IsA("BillboardGui") then
						if sign.Enabled then
							sign.Enabled = false
							table.insert(signs, sign)
						end
					end
				end
			end
		end
	end
	return function()
		for _, item in hidden do
			item.LocalTransparencyModifier = 0
		end
		for _, sign in signs do
			(sign :: any).Enabled = true
		end
		table.clear(hidden)
		table.clear(signs)
	end
end

return Clearing
