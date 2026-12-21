--!strict
-- Pas d'escalade : les blocs en relief des falaises du hub forment une échelle pour Roblox, et le joueur y grimpait
-- jusqu'au plateau. L'état « Climbing » est coupé sur le perso du joueur (c'est son client qui fait tourner l'humanoïde).
-- Les murs invisibles du hub (WorldBuilder/Hub, « Guards ») gardent le reste.

local Players = game:GetService("Players")

local ClimbController = {}

local function noClimb(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	end
end

function ClimbController:Start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(noClimb)
	if player.Character then
		task.spawn(noClimb, player.Character)
	end
end

return ClimbController
