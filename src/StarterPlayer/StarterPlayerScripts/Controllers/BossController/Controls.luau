--!strict
-- Les commandes du joueur pendant les cinématiques du boss : coupées, et cachées sur téléphone, où le bouton de saut de Roblox
-- recouvrait PASSER et l'image.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")

local Controls = {}

local function module(): any
	local scripts = Players.LocalPlayer:FindFirstChild("PlayerScripts")
	local found = scripts and scripts:FindFirstChild("PlayerModule")
	if not found then
		return nil
	end
	local ok, made = pcall(function()
		return (require :: any)(found):GetControls()
	end)
	return if ok then made else nil
end

function Controls.set(on: boolean)
	local moves = module()
	if moves then
		if on then
			moves:Enable()
		else
			moves:Disable()
		end
	end
	GuiService.TouchControlsEnabled = on
end

return Controls
