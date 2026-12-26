--!strict
-- Ombre du tutoriel (Config/Tutorial.Light) : tout l'écran s'assombrit, sauf ce que le joueur doit toucher ou rejoindre.
-- Un cadre transparent est posé sur le but ; son contour, plus épais que l'écran, fait l'ombre autour. Plusieurs cadres
-- l'un dans l'autre adoucissent le bord. Rien n'arrête les clics : on peut toucher ce qui est dans l'ombre.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Theme = require(ReplicatedStorage.Config.Theme)
local Tutorial = require(ReplicatedStorage.Config.Tutorial)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))

-- Boîte du monde à laisser éclairée
export type Box = { At: CFrame, Size: Vector3 }

export type Spotlight = {
	-- Éclaire ce bouton, sinon cette boîte ; rien des deux : l'ombre s'en va
	Set: (self: Spotlight, button: GuiObject?, box: Box?) -> (),
}

type Rect = { Center: Vector2, Size: Vector2 }

local ORDER = 58 -- au-dessus des menus, sous les textes et la main du tutoriel (60)

local Spotlight = {}

-- Rectangle qui entoure la boîte à l'écran ; nil si un coin est derrière la caméra ou si elle est hors de l'image
local function rectOf(box: Box): Rect?
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end
	local low, high = Vector2.one * math.huge, Vector2.one * -math.huge
	for x = -0.5, 0.5 do
		for y = -0.5, 0.5 do
			for z = -0.5, 0.5 do
				local at = camera:WorldToViewportPoint(box.At * (box.Size * Vector3.new(x, y, z)))
				if at.Z <= 0 then
					return nil
				end
				low = Vector2.new(math.min(low.X, at.X), math.min(low.Y, at.Y))
				high = Vector2.new(math.max(high.X, at.X), math.max(high.Y, at.Y))
			end
		end
	end
	local view = camera.ViewportSize
	if high.X < 0 or high.Y < 0 or low.X > view.X or low.Y > view.Y then
		return nil
	end
	return { Center = (low + high) / 2, Size = high - low }
end

function Spotlight.new(): Spotlight
	local cfg = Tutorial.Light
	local gui = UIKit.screen("TutorialShade", ORDER)
	UIKit.bleed(gui)
	gui.Enabled = false

	local layers: { { Frame: Frame, Corner: UICorner, Stroke: UIStroke } } = {}
	for _ = 1, cfg.Layers do
		local frame = UIKit.frame(gui, "Hole", UDim2.new())
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		local corner = UIKit.corner(frame, 0)
		local stroke = Instance.new("UIStroke")
		stroke.Color = UIKit.hex(Theme.Colors.Ink)
		stroke.Transparency = 1
		stroke.Parent = frame
		table.insert(layers, { Frame = frame, Corner = corner, Stroke = stroke })
	end

	local button: GuiObject? = nil
	local box: Box? = nil
	local shown: Rect? = nil -- là où est la lumière en ce moment
	local dark = 0 -- 0 : pas d'ombre, 1 : toute l'ombre

	local function wanted(): Rect?
		local target = button
		if target then
			if not target.Parent or target.AbsoluteSize.X <= 0 then
				return nil
			end
			return {
				Center = target.AbsolutePosition + target.AbsoluteSize / 2 - gui.AbsolutePosition,
				Size = target.AbsoluteSize,
			}
		end
		return if box then rectOf(box) else nil
	end

	RunService.RenderStepped:Connect(function(dt: number)
		local camera = Workspace.CurrentCamera
		local goal = wanted()
		if not camera or (not goal and dark <= 0) then
			return
		end
		dark = math.clamp(dark + (if goal then dt else -dt) / cfg.Fade, 0, 1)
		gui.Enabled = dark > 0
		if dark <= 0 then
			shown = nil
			return
		end
		local view = camera.ViewportSize
		local scale = UIKit.screenScale()
		if goal then
			-- La lumière part de tout l'écran et se resserre sur le but, puis glisse d'un but à l'autre
			local from = shown or { Center = view / 2, Size = view }
			local follow = 1 - math.exp(-cfg.Follow * dt)
			local size = goal.Size + Vector2.one * cfg.Pad * 2 * scale
			shown = { Center = from.Center:Lerp(goal.Center, follow), Size = from.Size:Lerp(size, follow) }
		end
		local at = shown
		if not at then
			return
		end
		-- Les couches se superposent : ensemble, elles donnent cfg.Dark
		local each = 1 - (1 - cfg.Dark * dark) ^ (1 / cfg.Layers)
		local reach = (view.X + view.Y) * 2
		for index, layer in layers do
			local grow = (index - 1) * cfg.Soft * 2 * scale
			local size = at.Size + Vector2.one * grow
			layer.Frame.Position = UDim2.fromOffset(at.Center.X, at.Center.Y)
			layer.Frame.Size = UDim2.fromOffset(size.X, size.Y)
			layer.Corner.CornerRadius = UDim.new(0, math.min(cfg.Round * scale + grow / 2, size.X / 2, size.Y / 2))
			layer.Stroke.Thickness = reach
			layer.Stroke.Transparency = 1 - each
		end
	end)

	local spotlight = {} :: Spotlight
	function spotlight:Set(target: GuiObject?, around: Box?)
		button, box = target, around
	end
	return spotlight
end

return Spotlight
