--!strict
-- Repère « RANGE MAX » (doc 02 §4.1) : un faisceau planté dans le couloir, là où tombe un lancer
-- à pleine puissance (jauge à 20), avec le nom du biome. Créé par le client, visible de lui seul.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Launch = require(ReplicatedStorage.Config.Launch)
local Theme = require(ReplicatedStorage.Config.Theme)
local Zones = require(ReplicatedStorage.Config.Zones)
local LaneMath = require(ReplicatedStorage.Shared.LaneMath)
local Strings = require(ReplicatedStorage.Shared.Strings)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

export type Marker = {
	Update: (self: Marker, range: number, targetFraction: number) -> (),
	SetVisible: (self: Marker, visible: boolean) -> (),
}

local LABEL_WIDTH, LABEL_HEIGHT = 320, 96

local Marker = {}

function Marker.new(): Marker
	local look = Launch.Show.Marker
	local last = Zones.lastPlayableIndex()

	local beam = Instance.new("Part")
	beam.Name = "RangeMaxMarker"
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.CastShadow = false
	beam.Material = Enum.Material.Neon
	beam.Color = Color3.fromHex(Theme.Colors.Energy)
	beam.Transparency = 0.35
	beam.Size = Vector3.new(look.Width, look.Height, look.Width)

	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromOffset(LABEL_WIDTH, LABEL_HEIGHT)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = math.huge
	gui.Parent = beam
	local title = UIKit.label({
		Name = "Title",
		Text = Strings.get("Launch.RangeMax"),
		TextSize = 40,
		Color = Theme.Colors.Energy,
		Size = UDim2.fromScale(1, 0.55),
		Parent = gui,
	})
	title.Position = UDim2.fromScale(0, 0)
	local zoneLabel = UIKit.label({ Name = "Zone", TextSize = 30, Size = UDim2.fromScale(1, 0.4), Parent = gui })
	zoneLabel.Position = UDim2.fromScale(0, 0.58)

	local marker = {} :: Marker

	function marker:Update(range: number, targetFraction: number)
		local gauge = Launch.Gauge
		local unlocked = LaneMath.unlockedIndex(range, Zones.List, last)
		local cap = LaneMath.unlockedCap(range, Zones.List, last)
		local effective = LaneMath.effectiveRange(
			range,
			gauge.PowerMax,
			gauge.PowerMax,
			Launch.Exceptional.DistanceMult,
			targetFraction,
			cap
		)
		local spot = LaneMath.locate(effective, Zones.List, last, Zones.Layout, unlocked)
		beam.CFrame = CFrame.new(0, look.Height / 2, -spot.distance)
		gui.StudsOffsetWorldSpace = Vector3.new(0, look.LabelHeight - look.Height / 2, 0)
		zoneLabel.Text = Strings.upper(Strings.get(`Zone.{Zones.List[spot.zoneIndex].Id}`))
	end

	function marker:SetVisible(visible: boolean)
		beam.Parent = if visible then Workspace else nil
	end

	return marker
end

return Marker
