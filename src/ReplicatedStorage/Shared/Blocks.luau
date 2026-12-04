--!strict
-- Monte un modèle provisoire à partir d'une liste de blocs (Config/Provisional).
-- Une racine « Root » invisible et ancrée au pied du modèle ; le 1er bloc y est attaché par un
-- Motor6D « Bend » (le client l'incline pour animer : flexion du mannequin, respiration) ;
-- les autres blocs sont soudés au 1er.

export type Block = { Name: string, Size: { number }, Offset: { number }, Color: string }
export type Options = {
	Scale: number?,
	Colors: { [string]: Color3 }?, -- remplace les couleurs nommées ("Main", "Dark"…)
	ColorAt: ((index: number, block: Block) -> Color3?)?, -- prioritaire sur tout le reste
	CanCollide: boolean?,
	Anchored: boolean?, -- racine ancrée (défaut : oui)
}

local Blocks = {}

function Blocks.build(name: string, blocks: { Block }, pivot: CFrame, options: Options?): Model
	local scale = if options and options.Scale then options.Scale else 1
	local collide = if options and options.CanCollide ~= nil then options.CanCollide else true
	local anchored = if options and options.Anchored ~= nil then options.Anchored else true

	local model = Instance.new("Model")
	model.Name = name

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.one * 0.2
	root.Transparency = 1
	root.Anchored = anchored
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CastShadow = false
	root.Massless = true
	root.CFrame = pivot
	root.Parent = model
	model.PrimaryPart = root

	local body: Part? = nil
	local top = 0
	for index, block in blocks do
		local part = Instance.new("Part")
		part.Name = block.Name
		part.Size = Vector3.new(block.Size[1], block.Size[2], block.Size[3]) * scale
		part.CFrame = pivot * CFrame.new(Vector3.new(block.Offset[1], block.Offset[2], block.Offset[3]) * scale)
		part.Material = Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.CanCollide = collide
		part.Massless = not anchored

		local color: Color3? = nil
		if options and options.ColorAt then
			color = options.ColorAt(index, block)
		end
		if not color and options and options.Colors then
			color = options.Colors[block.Color]
		end
		part.Color = color or Color3.fromHex(block.Color)
		part.Parent = model

		top = math.max(top, (block.Offset[2] + block.Size[2] / 2) * scale)

		if body == nil then
			body = part
			local bend = Instance.new("Motor6D")
			bend.Name = "Bend"
			bend.Part0 = root
			bend.Part1 = part
			bend.C1 = part.CFrame:Inverse() * root.CFrame
			bend.Parent = root
		else
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = body
			weld.Part1 = part
			weld.Parent = part
		end
	end

	model:SetAttribute("Height", top)
	return model
end

return Blocks
