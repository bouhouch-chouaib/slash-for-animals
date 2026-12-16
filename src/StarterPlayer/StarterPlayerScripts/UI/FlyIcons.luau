--!strict
-- Gain encaissé : des icônes jaillissent du bouton et filent vers leur compteur du HUD (Range ou argent). Un gain sans
-- compteur (Lucky Slash…) jaillit et s'efface sur place. Mesures : Theme.FlyIcons.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Config.Theme)
local Icons = require(script.Parent.Icons)
local UIKit = require(script.Parent.UIKit)

local FlyIcons = {}

-- `from` : milieu du bouton, à l'écran ; `counter` : nom du compteur dans le HUD
function FlyIcons.play(icon: string, from: Vector2, counter: string?)
	local cfg = Theme.FlyIcons
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui
	local hud = playerGui:FindFirstChild("Hud")
	local target = if hud and counter then hud:FindFirstChild(counter, true) else nil
	local goal: Vector2? = nil
	if target and target:IsA("GuiObject") then
		goal = target.AbsolutePosition + Vector2.new(target.AbsoluteSize.Y, target.AbsoluteSize.Y) / 2
	end
	local gui = UIKit.screen("FlyIcons", cfg.Order)
	local inset = gui.AbsolutePosition
	local size = cfg.Size * UIKit.screenScale()
	for index = 1, cfg.Count do
		local item = Icons.build(icon, size)
		item.AnchorPoint = Vector2.new(0.5, 0.5)
		item.Position = UDim2.fromOffset(from.X - inset.X, from.Y - inset.Y)
		item.Rotation = math.random(-40, 40)
		item.Parent = gui
		local angle = index / cfg.Count * 2 * math.pi
		local spread = cfg.Spread * UIKit.screenScale() * (0.6 + math.random() * 0.4)
		UIKit.tween(item, cfg.BurstSeconds, {
			Position = item.Position + UDim2.fromOffset(math.cos(angle) * spread, math.sin(angle) * spread * 0.6),
		})
		task.delay(cfg.BurstSeconds + index * cfg.Stagger, function()
			local goals: { [string]: any } = { Rotation = 0, Size = UDim2.fromOffset(0, 0) }
			if goal then
				goals.Position = UDim2.fromOffset(goal.X - inset.X, goal.Y - inset.Y)
				goals.Size = UDim2.fromOffset(size * 0.6, size * 0.6)
			end
			local fly = UIKit.tween(item, cfg.FlySeconds, goals, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			fly.Completed:Wait()
			UIKit.playSound("coin_tick")
			item:Destroy()
		end)
	end
	task.delay(cfg.BurstSeconds + cfg.Count * cfg.Stagger + cfg.FlySeconds + 0.5, function()
		gui:Destroy()
	end)
end

return FlyIcons
