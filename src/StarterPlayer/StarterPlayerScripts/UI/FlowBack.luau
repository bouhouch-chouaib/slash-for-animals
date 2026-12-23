--!strict
-- Fond dont les couleurs coulent en diagonale (panneau des baies, cartes des œufs de mutation) : un dégradé deux fois plus
-- grand que son cadre, rogné à ses coins arrondis, qui glisse d'un cycle entier à chaque tour pour ne jamais sauter.
-- Ne bouge que tant que `active` rend vrai.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))

export type Look = {
	Colors: { string },
	Cycles: number, -- tours de couleurs dans le dégradé (Roblox limite un dégradé à 20 couleurs)
	Seconds: number, -- un tour
	Rotation: number,
}

local FlowBack = {}

function FlowBack.attach(parent: GuiObject, look: Look, corner: number, active: () -> boolean): CanvasGroup
	local back = Instance.new("CanvasGroup")
	back.Name = "Flow"
	back.BackgroundTransparency = 1
	back.Size = UDim2.fromScale(1, 1)
	back.ZIndex = 0
	back.Parent = parent
	UIKit.corner(back, corner)
	local band = UIKit.frame(back, "Band", UDim2.fromScale(2, 2), "#FFFFFF")
	band.AnchorPoint = Vector2.new(0.5, 0.5)
	band.Position = UDim2.fromScale(0.5, 0.5)
	local hexes = {}
	for _ = 1, look.Cycles do
		table.move(look.Colors, 1, #look.Colors, #hexes + 1, hexes)
	end
	table.insert(hexes, look.Colors[1])
	local gradient = UIKit.gradient(band, hexes, look.Rotation)
	local connection = RunService.Heartbeat:Connect(function()
		if active() then
			gradient.Offset = Vector2.new((os.clock() / look.Seconds) % 1 / look.Cycles, 0)
		end
	end)
	back.Destroying:Connect(function()
		connection:Disconnect()
	end)
	return back
end

return FlowBack
