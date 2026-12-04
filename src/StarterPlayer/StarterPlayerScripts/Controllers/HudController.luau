--!strict
-- HUD permanent (doc 04 §3). Étape 3 : Range et Argent en bas à gauche, et les toasts du serveur
-- (Remote Notify). Les tuiles, la hotbar et les icônes définitives arrivent à l'étape 8.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Config.Theme)
local Net = require(ReplicatedStorage.Shared.Net)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.DataController)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

local ROW_HEIGHT = 52
local ICON_SIZE = 40
local NUMBER_SIZE = 40

local HudController = {}

type Stat = { Label: TextLabel, Scale: UIScale, Value: number }

local stats: { [string]: Stat } = {}

local function abbreviate(value: number): string
	return NumberFormat.abbreviate(value, Strings.get("Format.DecimalSep"))
end

-- Texte d'une stat : la Range est un nombre nu, l'argent suit le format de la langue
local function format(key: string, value: number): string
	if key == "Cash" then
		return Strings.get("Format.Money", { n = abbreviate(value) })
	end
	return abbreviate(value)
end

-- Pastille provisoire devant le nombre (les icônes dessinées arrivent à l'étape 8) :
-- une cible pour la Range, un billet pour l'argent
local function icon(parent: Instance, key: string, colorHex: string)
	local holder = UIKit.frame(parent, "Icon", UDim2.fromOffset(ICON_SIZE, ICON_SIZE))
	holder.LayoutOrder = 1
	if key == "Range" then
		local ring = UIKit.frame(holder, "Ring", UDim2.fromScale(0.8, 0.8), Theme.Colors.WarmWhite)
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = UDim2.fromScale(0.5, 0.5)
		UIKit.corner(ring, ICON_SIZE)
		UIKit.stroke(ring, 6, colorHex, true)
		local dot = UIKit.frame(ring, "Dot", UDim2.fromScale(0.4, 0.4), colorHex)
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromScale(0.5, 0.5)
		UIKit.corner(dot, ICON_SIZE)
	else
		local bill = UIKit.frame(holder, "Bill", UDim2.fromScale(1, 0.66), colorHex)
		bill.AnchorPoint = Vector2.new(0.5, 0.5)
		bill.Position = UDim2.fromScale(0.5, 0.5)
		UIKit.corner(bill, 6)
		UIKit.stroke(bill, 3, nil, true)
		UIKit.label({ Text = "$", TextSize = 22, Parent = bill })
	end
end

local function row(parent: Instance, key: string, colorHex: string, order: number)
	local frame = UIKit.frame(parent, key, UDim2.fromOffset(360, ROW_HEIGHT))
	frame.LayoutOrder = order
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 12)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = frame

	icon(frame, key, colorHex)
	local label = UIKit.label({
		Name = "Value",
		Text = format(key, 0),
		TextSize = NUMBER_SIZE,
		Color = colorHex,
		Size = UDim2.fromOffset(300, ROW_HEIGHT),
		XAlign = Enum.TextXAlignment.Left,
		Parent = frame,
	})
	label.LayoutOrder = 2
	local scale = Instance.new("UIScale")
	scale.Parent = label
	stats[key] = { Label = label, Scale = scale, Value = 0 }
end

local function setStat(key: string, value: any)
	local stat = stats[key]
	if not stat or type(value) ~= "number" then
		return
	end
	stat.Label.Text = format(key, value)
	if value > stat.Value then
		UIKit.pulse(stat.Scale)
	end
	stat.Value = value
end

function HudController:Init()
	local gui = UIKit.screen("Hud", 10)
	local group = UIKit.frame(gui, "Stats", UDim2.fromOffset(360, ROW_HEIGHT * 2 + 8))
	group.AnchorPoint = Vector2.new(0, 1)
	group.Position = UDim2.new(0, 24, 1, -24)
	UIKit.autoScale(group)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = group

	row(group, "Range", Theme.Colors.Range, 1)
	row(group, "Cash", Theme.Colors.Cash, 2)
end

function HudController:Start()
	DataController.Changed:Connect(setStat)
	DataController.Loaded:Connect(function(data)
		setStat("Range", data.Range)
		setStat("Cash", data.Cash)
	end)
	if DataController:IsLoaded() then
		setStat("Range", DataController:Get("Range"))
		setStat("Cash", DataController:Get("Cash"))
	end

	Net.event("Notify").OnClientEvent:Connect(function(message: any)
		if type(message) == "table" and type(message.key) == "string" then
			UIKit.Toast(Strings.get(message.key, message.vars), message.color)
		end
	end)
end

return HudController
