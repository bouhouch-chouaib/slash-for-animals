--!strict
-- Mur de la Range (doc 02 §4.1) : un voile rouge en travers du couloir, à la limite de ce que le joueur peut atteindre
-- (Config/Launch.Wall), avec « RANGE MAX » et le nom du biome au-dessus. En Sniper, un animal derrière lui est trop
-- loin. Créé par le client, visible de lui seul.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Launch = require(ReplicatedStorage.Config.Launch)
local Theme = require(ReplicatedStorage.Config.Theme)
local World = require(ReplicatedStorage.Config.World)
local Zones = require(ReplicatedStorage.Config.Zones)
local LaneMath = require(ReplicatedStorage.Shared.LaneMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

export type Marker = {
	Update: (self: Marker, range: number, targetFraction: number) -> (),
	Place: (self: Marker, limit: number) -> (), -- distance donnée par le serveur
	SetLabel: (self: Marker, shown: boolean) -> (),
	SetVisible: (self: Marker, visible: boolean) -> (),
}

local LABEL_WIDTH, LABEL_HEIGHT = 320, 96
local PIXELS = 12 -- px par stud du voile

local Marker = {}

local function part(name: string, size: Vector3, material: Enum.Material, color: Color3, parent: Instance): Part
	local item = Instance.new("Part")
	item.Name = name
	item.Anchored = true
	item.CanCollide = false
	item.CanQuery = false
	item.CanTouch = false
	item.CastShadow = false
	item.Material = material
	item.Color = color
	item.Size = size
	item.Parent = parent
	return item
end

function Marker.new(): Marker
	local look = Launch.Show.Marker
	local last = Zones.lastPlayableIndex()
	local width = World.Lane.Width
	local red = Color3.fromHex(Theme.Colors.Close)

	local model = Instance.new("Model")
	model.Name = "RangeWall"

	-- Le voile : rouge au sol, il s'efface vers le haut ; des bandes en biais y défilent
	local pane = part("Pane", Vector3.new(width, look.Height, look.Thickness), Enum.Material.SmoothPlastic, red, model)
	pane.Transparency = 1
	model.PrimaryPart = pane
	local stripes: { { Line: Frame, At: number } } = {}
	local stripe = look.Stripe
	local every = (stripe.Width + stripe.Gap) * PIXELS
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local surface = Instance.new("SurfaceGui")
		surface.Face = face
		surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		surface.PixelsPerStud = PIXELS
		surface.LightInfluence = 0
		surface.ClipsDescendants = true
		surface.MaxDistance = 5000
		surface.Parent = pane
		local veil = UIKit.frame(surface, "Veil", UDim2.fromScale(1, 1), Theme.Colors.Close)
		local fade = Instance.new("UIGradient")
		fade.Rotation = 90
		fade.Transparency = NumberSequence.new(1, look.Pane)
		fade.Parent = veil
		local band = UIKit.frame(surface, "Stripes", UDim2.fromScale(1, 1))
		band.ClipsDescendants = false
		for index = -2, math.ceil(width * PIXELS / every) + 2 do
			local line =
				UIKit.frame(band, `Stripe{index}`, UDim2.new(0, stripe.Width * PIXELS, 1.6, 0), Theme.Colors.Close)
			line.AnchorPoint = Vector2.new(0.5, 0.5)
			line.Rotation = 35
			local soft = Instance.new("UIGradient")
			soft.Rotation = 90
			soft.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.25, 1),
				NumberSequenceKeypoint.new(1, stripe.Transparency),
			})
			soft.Parent = line
			table.insert(stripes, { Line = line, At = index * every })
		end
	end

	-- Trait lumineux au sol et le long des falaises : on lit la limite même de loin
	local rails = {
		{ At = Vector3.new(0, look.Rail / 2, 0), Size = Vector3.new(width, look.Rail, look.Rail) },
		{ At = Vector3.new(-width / 2, look.Height / 2, 0), Size = Vector3.new(look.Rail, look.Height, look.Rail) },
		{ At = Vector3.new(width / 2, look.Height / 2, 0), Size = Vector3.new(look.Rail, look.Height, look.Rail) },
	}
	for _, rail in rails do
		local bar = part("Rail", rail.Size, Enum.Material.Neon, red, model)
		bar.Position = pane.Position + rail.At - Vector3.new(0, look.Height / 2, 0)
	end

	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromOffset(LABEL_WIDTH, LABEL_HEIGHT)
	gui.StudsOffsetWorldSpace = Vector3.new(0, look.LabelHeight - look.Height / 2, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = math.huge
	gui.Parent = pane
	local title = UIKit.label({
		Name = "Title",
		Text = Strings.get("Launch.RangeMax"),
		TextSize = 40,
		Color = Theme.Colors.Close,
		Size = UDim2.fromScale(1, 0.55),
		Parent = gui,
	})
	title.Position = UDim2.fromScale(0, 0)
	local zoneLabel = UIKit.label({ Name = "Zone", TextSize = 30, Size = UDim2.fromScale(1, 0.4), Parent = gui })
	zoneLabel.Position = UDim2.fromScale(0, 0.58)

	local marker = {} :: Marker
	local running: RBXScriptConnection? = nil

	function marker:Place(limit: number)
		model:PivotTo(CFrame.new(0, look.Height / 2, -limit))
		local zoneIndex = WorldLayout.zoneAt(limit, Zones.Layout, last)
		zoneLabel.Text = Strings.upper(Strings.get(`Zone.{Zones.List[zoneIndex].Id}`))
	end

	function marker:Update(range: number, targetFraction: number)
		local spot = LaneMath.fullPower(range, targetFraction, Zones.List, last, Zones.Layout)
		marker:Place(spot.distance + Launch.Wall.Ahead)
	end

	function marker:SetLabel(shown: boolean)
		gui.Enabled = shown
	end

	function marker:SetVisible(visible: boolean)
		model.Parent = if visible then Workspace else nil
		if running then
			running:Disconnect()
			running = nil
		end
		if visible then
			running = RunService.RenderStepped:Connect(function()
				local shift = os.clock() * stripe.Speed * PIXELS % every
				for _, item in stripes do
					item.Line.Position = UDim2.new(0, item.At + shift, 0.5, 0)
				end
			end)
		end
	end

	return marker
end

return Marker
