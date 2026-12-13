--!strict
-- La vraie image en deux tons, encre et couleur, le temps d'une image d'impact. Les autres filtres de couleur
-- s'éteignent pendant ce temps : ensemble, Roblox les mélange et les vraies couleurs reviennent.

local Lighting = game:GetService("Lighting")

export type Duotone = {
	-- tint : la couleur du clair, nil : seulement les filtres éteints (dessins à plat)
	Show: (self: Duotone, tint: Color3?, contrast: number, brightness: number) -> (),
	Hide: (self: Duotone) -> (),
	Destroy: (self: Duotone) -> (),
}

local Duotone = {}

function Duotone.new(name: string): Duotone
	local tone = Instance.new("ColorCorrectionEffect")
	tone.Name = name
	tone.Enabled = false
	tone.Saturation = -1
	tone.Parent = Lighting
	local dimmed: { ColorCorrectionEffect } = {}

	local duotone = {} :: Duotone
	function duotone:Show(tint: Color3?, contrast: number, brightness: number)
		tone.Enabled = tint ~= nil
		tone.TintColor = tint or Color3.new(1, 1, 1)
		tone.Contrast, tone.Brightness = contrast, brightness
		for _, effect in Lighting:GetChildren() do
			if effect:IsA("ColorCorrectionEffect") and effect ~= tone and effect.Enabled then
				effect.Enabled = false
				table.insert(dimmed, effect)
			end
		end
	end
	function duotone:Hide()
		tone.Enabled = false
		for _, effect in dimmed do
			effect.Enabled = true
		end
		table.clear(dimmed)
	end
	function duotone:Destroy()
		duotone:Hide()
		tone:Destroy()
	end
	return duotone
end

return Duotone
