--!strict
-- Effets de manga des lancers (Config/Throws) : traits de vitesse, regard dans une bande, éclair. Les images
-- d'impact sont dans Impact. Rien ne touche au résultat. `gui` ne doit pas se couper à l'encoche (UIKit.bleed).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Config.Theme)
local Throws = require(ReplicatedStorage.Config.Throws)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

export type Manga = {
	Rush: (self: Manga, strength: number, color: Color3) -> (), -- traits de vitesse (0 : aucun)
	Band: (self: Manga, on: boolean) -> (),
	Flash: (self: Manga, color: Color3, seconds: number, hold: number?) -> (), -- plein écran, bref
	Step: (self: Manga) -> (), -- à chaque image, une fois la caméra posée
	Destroy: (self: Manga) -> (),
}

local INK, WHITE = Theme.Colors.Ink, Theme.Colors.WarmWhite

local Manga = {}

local rng = Random.new()

local function between(pair: { number }): number
	return rng:NextNumber(pair[1], pair[2])
end

function Manga.new(camera: Camera, gui: Instance): Manga
	local root = UIKit.frame(gui, "Manga", UDim2.fromScale(1, 1))
	root.ZIndex = 0
	local alive = true

	-- Traits de vitesse : du bord vers le centre, jamais dedans
	local rushCfg = Throws.Rush
	local rush = UIKit.frame(root, "Rush", UDim2.fromScale(1, 1))
	rush.Visible = false
	local streaks: { Frame } = {}
	for index = 1, rushCfg.Count do
		local streak = UIKit.frame(rush, "Streak", UDim2.fromOffset(10, 2), WHITE)
		streak.AnchorPoint = Vector2.new(0.5, 0.5)
		local fade = Instance.new("UIGradient")
		fade.Transparency = NumberSequence.new(1, 0)
		fade.Parent = streak
		streaks[index] = streak
	end
	local rushStrength, rushAt = 0, 0

	-- Bande du regard
	local bandCfg = Throws.Band
	local lids: { Frame } = {}
	for index = 1, 2 do
		local lid = UIKit.frame(root, `Lid{index}`, UDim2.fromScale(1.4, 1), INK)
		lid.AnchorPoint = Vector2.new(0.5, if index == 1 then 1 else 0)
		lid.Position = UDim2.fromScale(0.5, if index == 1 then -0.2 else 1.2)
		lid.Rotation = bandCfg.Angle
		lid.ZIndex = 3
		local edge = UIKit.frame(lid, "Edge", UDim2.new(1, 0, 0, 4), WHITE)
		edge.AnchorPoint = Vector2.new(0, if index == 1 then 1 else 0)
		edge.Position = UDim2.fromScale(0, if index == 1 then 1 else 0)
		lids[index] = lid
	end

	local manga = {} :: Manga
	function manga:Rush(strength: number, color: Color3)
		rushStrength = strength
		rush.Visible = strength > 0.01
		for _, streak in streaks do
			streak.BackgroundColor3 = color
		end
	end
	function manga:Band(on: boolean)
		local half = bandCfg.Height / 2
		for index, lid in lids do
			local sign = if index == 1 then -1 else 1
			local goal = if on then 0.5 + sign * half else 0.5 + sign * 0.75
			UIKit.tween(lid, bandCfg.Seconds, { Position = UDim2.fromScale(0.5, goal) })
		end
	end
	function manga:Flash(color: Color3, seconds: number, hold: number?)
		local flash = UIKit.cover(root, "Flash")
		flash.BackgroundColor3 = color
		flash.BackgroundTransparency = if hold then 0 else 0.1
		flash.ZIndex = 5
		local function fade()
			UIKit.tween(flash, seconds, { BackgroundTransparency = 1 }).Completed:Once(function()
				flash:Destroy()
			end)
		end
		-- Plein écran pendant `hold` : cache un saut de la caméra, que Roblox met une ou deux images à afficher
		if hold then
			task.delay(hold, fade)
		else
			fade()
		end
	end
	function manga:Step()
		if rush.Visible and os.clock() - rushAt >= rushCfg.EverySeconds then
			rushAt = os.clock()
			local view = camera.ViewportSize
			local reach = view.Magnitude / 2
			for _, streak in streaks do
				local angle = rng:NextNumber() * math.pi * 2
				local long = between(rushCfg.Length) * reach
				local inner = (rushCfg.Inner + rng:NextNumber(0, 0.3)) * reach
				local middle = inner + long / 2
				streak.Size = UDim2.fromOffset(long, between(rushCfg.Width))
				streak.Position = UDim2.new(0.5, math.cos(angle) * middle, 0.5, math.sin(angle) * middle)
				streak.Rotation = math.deg(angle)
				streak.BackgroundTransparency = 1 - rushStrength * rng:NextNumber(0.4, 1)
			end
		end
	end
	function manga:Destroy()
		if alive then
			alive = false
			root:Destroy()
		end
	end
	return manga
end

return Manga
