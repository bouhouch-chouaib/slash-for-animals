--!strict
-- L'écran tranché du palier 5 (Config/Apex.Cut) : la dernière image est prise en photo, un trait la traverse, puis ses
-- deux moitiés glissent et découvrent la scène suivante, déjà là derrière. Si la photo n'arrive pas à temps, le trait
-- s'ouvre seul.

local CaptureService = game:GetService("CaptureService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Apex = require(ReplicatedStorage.Config.Apex)
local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local Theme = require(ReplicatedStorage.Config.Theme)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

export type ScreenCut = {
	Shoot: (self: ScreenCut) -> (),
	Line: (self: ScreenCut) -> (), -- les moitiés en place, le trait file
	Open: (self: ScreenCut) -> (),
	Destroy: (self: ScreenCut) -> (),
}

local ScreenCut = {}

local ORDER = 29 -- sous les bandes cinéma et le bouton PASSER
local WAITING = 0.985 -- presque invisible : Roblox charge l'image
local EDGE = 0.001 -- le dégradé bascule d'un coup

function ScreenCut.new(color: string): ScreenCut
	local cfg = Apex.Cut
	local gui = UIKit.screen("ApexCut", ORDER)
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.Enabled = true
	local bar = Cinematic.Bars.Height
	local angle = math.rad(cfg.Angle)
	local along = Vector2.new(math.cos(angle), math.sin(angle))
	local apart = Vector2.new(-along.Y, along.X) -- perpendiculaire au trait, vers le bas

	type Half = { Frame: Frame, Image: ImageLabel, Fade: UIGradient, Side: number }
	local halves: { Half } = {}
	for _, side in { -1, 1 } do
		-- La photo montre aussi les bandes : on n'en garde que ce qui est entre elles
		local frame = UIKit.frame(gui, if side > 0 then "Low" else "High", UDim2.fromScale(1, 1 - 2 * bar))
		frame.Position = UDim2.fromScale(0, bar)
		frame.ClipsDescendants = true
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1 / (1 - 2 * bar))
		image.Position = UDim2.fromScale(0, -bar / (1 - 2 * bar))
		image.ImageTransparency = WAITING
		image.Parent = frame
		local fade = Instance.new("UIGradient")
		fade.Rotation = cfg.Angle + 90
		fade.Transparency = if side > 0
			then NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.5 - EDGE, 1),
				NumberSequenceKeypoint.new(0.5, 0),
				NumberSequenceKeypoint.new(1, 0),
			})
			else NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.5, 0),
				NumberSequenceKeypoint.new(0.5 + EDGE, 1),
				NumberSequenceKeypoint.new(1, 1),
			})
		fade.Parent = image
		table.insert(halves, { Frame = frame, Image = image, Fade = fade, Side = side })
	end

	local function stroke(name: string, colorHex: string, thickness: number): Frame
		local line = UIKit.frame(gui, name, UDim2.fromOffset(0, thickness), colorHex)
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Position = UDim2.fromScale(0.5, 0.5)
		line.Rotation = cfg.Angle
		line.Visible = false
		line.ZIndex = 5
		return line
	end
	local edge = stroke("Edge", color, 1)
	local core = stroke("Core", Theme.Colors.WarmWhite, 1)

	local ready, cut = false, false
	local alive = true
	local screenCut = {} :: ScreenCut
	function screenCut:Shoot()
		pcall(function()
			CaptureService:CaptureScreenshot(function(id: string)
				if not alive or cut then
					return
				end
				ready = true
				for _, half in halves do
					half.Image.Image = id
				end
			end)
		end)
	end
	function screenCut:Line()
		cut = true
		local view = gui.AbsoluteSize
		local long = view.Magnitude * 1.1
		local thick = cfg.Line * view.Y / 1080
		for _, half in halves do
			half.Image.ImageTransparency = if ready then 0 else 1
		end
		for line, size in { [edge] = thick * 3, [core] = thick } do
			line.Visible = true
			-- Il part d'un coin et file vers l'autre
			line.Size = UDim2.fromOffset(0, size)
			line.Position = UDim2.new(0.5, -along.X * long / 2, 0.5, -along.Y * long / 2)
			UIKit.tween(
				line,
				cfg.LineSeconds,
				{ Size = UDim2.fromOffset(long, size), Position = UDim2.fromScale(0.5, 0.5) },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
		end
	end
	function screenCut:Open()
		local view = gui.AbsoluteSize
		for _, half in halves do
			local move = (along * cfg.Along * half.Side + apart * cfg.Apart * half.Side) * view.X
			UIKit.tween(
				half.Frame,
				cfg.SlideSeconds,
				{ Position = UDim2.new(0, move.X, bar, move.Y) },
				Enum.EasingStyle.Quint,
				Enum.EasingDirection.In
			)
		end
		-- Le trait s'ouvre avec elles, puis s'éteint
		for line, size in { [edge] = 60, [core] = 24 } do
			UIKit.tween(line, cfg.SlideSeconds * 0.7, {
				Size = UDim2.fromOffset(view.Magnitude * 1.1, size * view.Y / 1080),
				BackgroundTransparency = 1,
			})
		end
		task.delay(cfg.SlideSeconds, function()
			if alive then
				gui.Enabled = false
			end
		end)
	end
	function screenCut:Destroy()
		alive = false
		gui:Destroy()
	end
	return screenCut
end

return ScreenCut
