--!strict
-- Vie des cartes de la boutique (doc 04 §4.2, mesures dans Theme.Shop) : rayons qui tournent derrière un objet, reflet qui
-- traverse la carte, icônes et badges qui vibrent par à-coups. Une seule boucle pour toutes les cartes ; elle ne tourne
-- que boutique ouverte, et saute celles qu'on ne voit pas. Rien ne bouge si le joueur a demandé moins d'animations.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BladeAuras = require(ReplicatedStorage.Config.BladeAuras)
local Theme = require(ReplicatedStorage.Config.Theme)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))

-- Toutes les `Every` s, pendant `Seconds` ; `Offset` : décalage d'un objet à l'autre
export type Jolt = { Every: number, Seconds: number, Speed: number, Degrees: number, Grow: number, Offset: number }
export type Badge = { Root: Frame, Set: (text: string?) -> () }
export type Stage = {
	Jolt: (self: Stage, object: GuiObject, look: Jolt, tilt: number?) -> (),
	Sheen: (self: Stage, card: GuiObject) -> (),
	Badge: (self: Stage, parent: Instance, x: number, y: number, size: number, width: number, gold: boolean?) -> Badge,
	Refresh: () -> (),
	SetRunning: (on: boolean) -> (),
}

type Item = { Object: GuiObject, Draw: (now: number, whole: boolean) -> () }

local EDGE = 12 -- px : un objet penché déborde un peu de son cadre

local ShopFx = {}

-- Rayons de lumière qui tournent lentement, et la lueur au milieu (`x`, `y`). Dans un CanvasGroup : c'est le seul cadre qui
-- rogne une image tournée. `fades` : ils s'éteignent vers la droite, où est le texte.
function ShopFx.rays(
	parent: GuiObject,
	width: number,
	height: number,
	x: number,
	y: number,
	corner: number?,
	fades: boolean?
): CanvasGroup
	local cfg = Theme.Shop.TileRays
	local back = Instance.new("CanvasGroup")
	back.Name = "Rays"
	back.BackgroundTransparency = 1
	back.Size = UDim2.fromOffset(width, height)
	back.Parent = parent
	UIKit.corner(back, corner or Theme.Corner.Tile)
	local function light(name: string, image: string, size: number, transparency: number): ImageLabel
		local label = Instance.new("ImageLabel")
		label.Name = name
		label.BackgroundTransparency = 1
		label.Image = image
		label.ImageColor3 = UIKit.hex(cfg.Color)
		label.ImageTransparency = transparency
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromOffset(x, y)
		label.Size = UDim2.fromOffset(size, size)
		label.Parent = back
		return label
	end
	-- Assez grands pour couvrir les coins, quel que soit leur angle
	local reach = math.ceil(2 * math.sqrt(math.max(x, width - x) ^ 2 + math.max(y, height - y) ^ 2))
	local rays = light("Burst", Theme.Images.CardBurst, reach, cfg.Transparency)
	light("Glow", BladeAuras.Textures.Glow, height * cfg.Glow.Size, cfg.Glow.Transparency)
	local turn = TweenInfo.new(cfg.Seconds, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1)
	TweenService:Create(rays, turn, { Rotation = 360 }):Play()
	if fades then
		local fade = Instance.new("UIGradient")
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.7, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = back
	end
	return back
end

-- `list` : la liste qui défile et contient les cartes
function ShopFx.stage(list: ScrollingFrame): Stage
	local items: { Item } = {}
	local jolts, sheens = 0, 0
	local connection: RBXScriptConnection? = nil
	local stage = {} :: Stage

	-- Vibre par à-coups, chacun son tour ; `tilt` : son angle au repos
	function stage:Jolt(object: GuiObject, look: Jolt, tilt: number?)
		jolts += 1
		local delay = jolts * look.Offset
		local lean = tilt or 0
		local scale = object:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		scale.Parent = object
		object.Rotation = lean
		table.insert(items, {
			Object = object,
			Draw = function(now: number, whole: boolean)
				local at = (now - delay) % look.Every / look.Seconds
				local force = if at < 1 then math.sin(at * math.pi) else 0 -- monte, puis retombe
				-- Un objet penché n'est plus rogné par la liste : droit dès qu'il touche son bord
				object.Rotation = if whole then lean + math.sin(now * look.Speed) * look.Degrees * force else 0
				scale.Scale = 1 + look.Grow * force
			end,
		})
	end

	-- Reflet blanc en biais qui traverse la carte, une carte après l'autre
	function stage:Sheen(card: GuiObject)
		local cfg = Theme.Shop.Sheen
		sheens += 1
		local delay = sheens * cfg.Offset
		local light = UIKit.frame(card, "Sheen", UDim2.fromScale(1, 1), "#FFFFFF")
		light.Visible = false
		UIKit.corner(light, Theme.Corner.Panel)
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = cfg.Rotation
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5 - cfg.Width, 1),
			NumberSequenceKeypoint.new(0.5, cfg.Transparency),
			NumberSequenceKeypoint.new(0.5 + cfg.Width, 1),
			NumberSequenceKeypoint.new(1, 1),
		})
		gradient.Parent = light
		table.insert(items, {
			Object = card,
			Draw = function(now: number)
				local at = (now - delay) % cfg.Every / cfg.Seconds
				light.Visible = at < 1
				if at < 1 then
					gradient.Offset = Vector2.new((at - 0.5) * 2 * cfg.Reach, 0)
				end
			end,
		})
	end

	-- Pastille penchée, centrée sur (x, y), large comme son texte et `width` au plus ; cachée sans texte
	function stage:Badge(parent: Instance, x: number, y: number, size: number, width: number, gold: boolean?): Badge
		local cfg = Theme.Shop.Badge
		local root = UIKit.frame(parent, "Badge", UDim2.fromOffset(size, size + cfg.Pad), "#FFFFFF")
		root.AnchorPoint = Vector2.new(0.5, 0.5)
		root.Position = UDim2.fromOffset(x, y)
		root.ZIndex = 4
		root.Visible = false
		UIKit.corner(root, Theme.Corner.Tile)
		UIKit.stroke(root, cfg.Outline, nil, true)
		UIKit.gradient(root, if gold then cfg.Gold else cfg.Red)
		local label = UIKit.chunkyLabel({ Name = "Text", TextSize = size, Size = UDim2.fromScale(1, 1), Parent = root })
		stage:Jolt(root, cfg.Jolt, cfg.Tilt)
		local badge = { Root = root } :: Badge
		function badge.Set(text: string?)
			root.Visible = text ~= nil
			if text and text ~= label.Text then
				local fitted, wide = UIKit.fitText(text, size, 12, width - cfg.Pad * 2)
				label.TextSize = fitted
				label.Text = text
				root.Size = UDim2.fromOffset(wide + cfg.Pad * 2, size + cfg.Pad)
			end
		end
		return badge
	end

	function stage.Refresh() end

	function stage.SetRunning(on: boolean)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		if not on or GuiService.ReducedMotionEnabled then
			return
		end
		connection = RunService.RenderStepped:Connect(function()
			local now = os.clock()
			local top = list.AbsolutePosition.Y
			local bottom = top + list.AbsoluteSize.Y
			for _, item in items do
				local from = item.Object.AbsolutePosition.Y
				local to = from + item.Object.AbsoluteSize.Y
				if to > top - EDGE and from < bottom + EDGE then
					item.Draw(now, from > top + EDGE and to < bottom - EDGE)
				end
			end
		end)
	end
	return stage
end

return ShopFx
