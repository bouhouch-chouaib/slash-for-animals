--!strict
-- Les formes « jouet 3D » (tools/vfx/toon_meshes.py), rangées sous ReplicatedStorage/Assets/Vfx : les cloner, les
-- teinter, les poser. Aucune image, aucun fondu.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Strikes = require(ReplicatedStorage.Config.Strikes)

export type Place = (frame: CFrame, scale: Vector3) -> ()

local Shapes = {}

local HIDDEN = CFrame.new(0, 9000, 0)

local function template(name: string): MeshPart?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("Vfx")
	local found = folder and folder:FindFirstChild(name)
	return if found and found:IsA("MeshPart") then found else nil
end

-- Toutes les formes, à charger d'avance (Shared/Preloader)
function Shapes.all(): { Instance }
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("Vfx")
	return if folder then folder:GetChildren() else {}
end

-- Jamais de rouge ni de rose vif dans un effet : Roblox le compte comme du sang. La teinte glisse vers l'or
function Shapes.clean(color: Color3): Color3
	local hue, rich, value = color:ToHSV()
	local red = Strikes.Red
	if rich < red.Rich or (hue > red.To and hue < red.From) then
		return color
	end
	return Color3.fromHSV(red.Gold, rich, math.max(value, red.Value))
end

-- `place(origine, échelle)` : le maillage est centré sur sa boîte, pas sur son origine. Sans la forme, il ne se passe rien
function Shapes.make(name: string, tint: Color3, parent: Instance): (MeshPart?, Place)
	local from = template(name)
	if not from then
		return nil, function() end
	end
	local part = from:Clone()
	local center = from:GetAttribute("Center") or Vector3.zero
	local size = from:GetAttribute("Size") or from.Size
	tint = Shapes.clean(tint)
	if part.Material == Enum.Material.Neon then
		-- Le néon éclaircit tout : une teinte pâle doit partir de plus bas
		local pale = math.min(tint.R, tint.G, tint.B)
		local glow = Strikes.Glow
		local keep = if string.sub(name, 1, 5) == "Flame"
			then glow.Flame
			else glow.Full + (glow.White - glow.Full) * pale
		tint = Color3.new(tint.R * keep, tint.G * keep, tint.B * keep)
	end
	part.Color = tint
	part.CFrame = HIDDEN
	part.Parent = parent
	return part,
		function(frame: CFrame, scale: Vector3)
			if scale.X * scale.Y * scale.Z < 1e-7 then
				part.CFrame = HIDDEN
				return
			end
			part.Size = (size :: Vector3) * scale
			part.CFrame = frame * CFrame.new((center :: Vector3) * scale)
		end
end

return Shapes
