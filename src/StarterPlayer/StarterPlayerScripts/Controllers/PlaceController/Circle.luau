--!strict
-- Cercle au sol où l'animal en main sera posé : anneau blanc, fond vert et patte ; rouge quand la base est pleine.
-- Dessiné à plat sur le sol avec l'UI du jeu (aucune image). Chez ce joueur seulement.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local PlotConfig = require(ReplicatedStorage.Config.Plot)
local Theme = require(ReplicatedStorage.Config.Theme)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))
local Icons = require(UI:WaitForChild("Icons"))

local CANVAS = 400 -- pixels du dessin, quelle que soit sa taille au sol
local RING = 20
local LIFT = 0.3 -- au-dessus du sol et des allées (studs)
local REFUSE_SECONDS = 0.3

export type Circle = {
	Show: (self: Circle, at: CFrame, long: number, full: boolean) -> (),
	Hide: (self: Circle) -> (),
	Refuse: (self: Circle) -> (),
}

local Circle = {}

function Circle.new(): Circle
	local cfg = PlotConfig.Place.Circle
	local part = Instance.new("Part")
	part.Name = "PlaceCircle"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1

	local gui = Instance.new("SurfaceGui")
	gui.Name = "Ring"
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(CANVAS, CANVAS)
	gui.LightInfluence = 0
	gui.Parent = part

	local inner = CANVAS - RING * 2 - 8
	local disc = UIKit.frame(gui, "Disc", UDim2.fromOffset(inner, inner), Theme.Colors.Cash)
	disc.AnchorPoint = Vector2.new(0.5, 0.5)
	disc.Position = UDim2.fromScale(0.5, 0.5)
	disc.BackgroundTransparency = 0.45
	UIKit.corner(disc, CANVAS)
	UIKit.stroke(disc, RING, Theme.Colors.WarmWhite, true)
	local paw = Icons.build("Animals", math.floor(inner * 0.5))
	paw.AnchorPoint = Vector2.new(0.5, 0.5)
	paw.Position = UDim2.fromScale(0.5, 0.5)
	paw.Parent = disc

	local refusedAt = -math.huge
	local circle = {} :: Circle

	function circle:Show(at: CFrame, long: number, full: boolean)
		local since = os.clock() - refusedAt
		local shake = if since < REFUSE_SECONDS then math.sin(since * 60) * (1 - since / REFUSE_SECONDS) * 0.5 else 0
		local pulse = 1 + math.sin(os.clock() * 5) * cfg.Pulse
		local size = math.clamp(long * cfg.Share, cfg.Min, cfg.Most) * pulse
		part.Size = Vector3.new(size, 0.05, size)
		-- Le haut du dessin vers l'avant de la base : la patte est à l'endroit vue du portillon
		part.CFrame = at * CFrame.new(shake, LIFT, 0) * CFrame.Angles(0, math.pi, 0)
		disc.BackgroundColor3 = UIKit.hex(if full then Theme.Colors.Close else Theme.Colors.Cash)
		part.Parent = Workspace
	end

	function circle:Hide()
		part.Parent = nil
	end

	function circle:Refuse()
		refusedAt = os.clock()
	end

	return circle
end

return Circle
