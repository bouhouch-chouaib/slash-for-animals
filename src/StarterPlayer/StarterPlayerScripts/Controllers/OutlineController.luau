--!strict
-- Contour sombre autour de son propre perso (doc 03 §3, Config/Choreo.PlayerOutline), reposé à chaque
-- réapparition. Il se cache derrière ce qui le masque, et ne teinte pas le perso.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Choreo = require(ReplicatedStorage.Config.Choreo)

local OutlineController = {}

local function outline(character: Model)
	local highlight = Instance.new("Highlight")
	highlight.Name = "PlayerOutline"
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.FillTransparency = 1
	highlight.OutlineColor = Color3.fromHex(Choreo.PlayerOutline.Color)
	highlight.OutlineTransparency = Choreo.PlayerOutline.Transparency
	highlight.Adornee = character
	highlight.Parent = character
end

function OutlineController:Start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(outline)
	if player.Character then
		outline(player.Character)
	end
end

return OutlineController
