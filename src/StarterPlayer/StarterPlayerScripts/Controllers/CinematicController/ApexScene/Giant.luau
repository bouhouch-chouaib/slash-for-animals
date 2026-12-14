--!strict
-- La lame géante du palier 5 (Config/Apex.Blade) : une copie du modèle de la lame, longue comme un immeuble. Deux
-- lames jumelles se croisent.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Apex = require(ReplicatedStorage.Config.Apex)
local BladeAssets = require(ReplicatedStorage.Shared.BladeAssets)

export type Giant = {
	Models: { Model },
	Place: (self: Giant, tip: Vector3) -> (), -- pointe en bas
	Show: (self: Giant, on: boolean) -> (),
	Destroy: (self: Giant) -> (),
}

local Giant = {}

-- `ahead` : du joueur vers l'animal. nil si la lame n'a pas de modèle
function Giant.new(bladeId: string, pair: boolean, ahead: Vector3, rimColor: Color3): Giant?
	local cfg = Apex.Blade
	local _, tipY = BladeAssets.span(bladeId)
	if not tipY then
		return nil
	end
	local right = ahead:Cross(Vector3.yAxis)
	local grow = cfg.Giant / tipY
	local pieces: { { Model: Model, Hang: CFrame } } = {}
	local models: { Model } = {}
	for index, id in if pair then { bladeId, BladeAssets.leftId(bladeId) } else { bladeId } do
		local model = BladeAssets.clone(id, true)
		if model then
			model.Name = "ApexGiant"
			model:ScaleTo(grow)
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") then
					part.CastShadow = false
				end
			end
			-- Un liseré clair : elle se lit sur n'importe quel ciel
			local rim = Instance.new("Highlight")
			rim.Name = "Outline"
			rim.FillTransparency = 1
			rim.OutlineColor = rimColor
			rim.DepthMode = Enum.HighlightDepthMode.Occluded
			rim.Parent = model
			-- La lame est le long de +Y : on la retourne, le plat tourné vers la caméra
			local side = if not pair then 0 elseif index == 1 then 1 else -1
			local lean = math.rad(cfg.GiantLean + cfg.TwinLean * side)
			local hang = CFrame.fromMatrix(Vector3.zero, ahead, -Vector3.yAxis, ahead:Cross(-Vector3.yAxis))
			table.insert(pieces, {
				Model = model,
				Hang = CFrame.fromAxisAngle(ahead, lean)
					* CFrame.fromAxisAngle(right, math.rad(cfg.GiantLean))
					* hang
					* CFrame.new(0, -cfg.Giant, 0),
			})
			table.insert(models, model)
		end
	end
	if #models == 0 then
		return nil
	end
	local giant = { Models = models } :: Giant
	function giant:Place(tip: Vector3)
		for _, piece in pieces do
			piece.Model:PivotTo(CFrame.new(tip) * piece.Hang)
		end
	end
	function giant:Show(on: boolean)
		for _, model in models do
			model.Parent = if on then Workspace else nil
		end
	end
	function giant:Destroy()
		for _, model in models do
			model:Destroy()
		end
	end
	return giant
end

return Giant
