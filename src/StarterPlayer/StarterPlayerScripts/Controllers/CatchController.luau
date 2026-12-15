--!strict
-- Après la capture (doc 07 §D) : toast de capture, et annonce des très grosses prises des autres joueurs. L'animal,
-- lui, est dans les mains du joueur : HoldController.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Animals = require(ReplicatedStorage.Config.Animals)
local Launch = require(ReplicatedStorage.Config.Launch)
local Theme = require(ReplicatedStorage.Config.Theme)
local Net = require(ReplicatedStorage.Shared.Net)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Strings = require(ReplicatedStorage.Shared.Strings)
local SoundController = require(script.Parent.SoundController)

local localPlayer = Players.LocalPlayer
local UIKit = require(localPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

local TOAST_ORDER = 50
local TOAST_WIDTH = 640
local TOAST_TOP = 26
local ICON_WIDTH = 120

local CatchController = {}

local toastGui: ScreenGui? = nil

----------------------------------------------------------------------------------------------------
-- Toast de capture : trèfle, « TU AS CAPTURÉ », nom aux couleurs de la mutation, cote

local function tint(label: TextLabel, hexes: { string })
	if #hexes >= 2 then
		local keys = {}
		for i, hex in hexes do
			table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#hexes - 1), UIKit.hex(hex)))
		end
		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(keys)
		gradient.Rotation = if #hexes > 2 then 0 else 90
		gradient.Parent = label
		label.TextColor3 = Color3.new(1, 1, 1)
	elseif hexes[1] then
		label.TextColor3 = UIKit.hex(hexes[1])
	end
end

local function catchToast(result: any)
	local animal = Animals.ById[tostring(result.id)]
	if not animal then
		return
	end
	local mutation, size = tostring(result.mutation), tostring(result.size)
	local oneIn = tonumber(result.oneIn) or 1
	local lucky = oneIn >= Launch.Catch.LuckyOneIn
	local colors, motion = Theme.Colors, Theme.Motion

	local gui = toastGui or UIKit.screen("CatchToast", TOAST_ORDER)
	toastGui = gui
	gui:ClearAllChildren()

	local lines: { { Text: string, Size: number, Hex: string?, Title: boolean?, Tint: { string }? } } = {}
	if lucky then
		table.insert(lines, { Text = Strings.get("Capture.Lucky"), Size = 30, Hex = colors.Energy, Title = true })
	end
	table.insert(lines, { Text = Strings.get("Capture.Caught"), Size = 24 })
	table.insert(lines, {
		Text = Strings.upper(Strings.catchName(animal.Id, mutation, size)),
		Size = 42,
		Title = true,
		Tint = Theme.Mutation[mutation] or Theme.Mutation.None,
	})
	table.insert(lines, {
		Text = Strings.get("Format.OneIn", { n = NumberFormat.odds(oneIn, Strings.get("Format.DecimalSep")) }),
		Size = 28,
		Hex = colors.Energy,
	})
	if result.newSpecies == true then
		table.insert(lines, { Text = Strings.get("Capture.NewSpecies"), Size = 22, Hex = colors.Cash })
	end
	local height = 20
	for _, line in lines do
		height += line.Size + 8
	end

	local panel = UIKit.frame(gui, "Panel", UDim2.fromOffset(TOAST_WIDTH, height), colors.PanelBody)
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.new(0.5, 0, 0, TOAST_TOP)
	UIKit.corner(panel, Theme.Corner.Panel)
	UIKit.stroke(panel, 3, if lucky then colors.Energy else colors.Ink, true)
	local scale = Instance.new("UIScale")
	local screen = UIKit.screenScale()
	scale.Scale = screen * 0.6
	scale.Parent = panel

	local icon = UIKit.label({
		Font = Theme.Fonts.Capture,
		Name = "Clover",
		Text = "🍀",
		TextSize = 64,
		Size = UDim2.new(0, ICON_WIDTH, 1, 0),
		Stroke = 0,
		Parent = panel,
	})
	icon.Position = UDim2.fromOffset(0, 0)

	local y = 10
	for index, line in lines do
		local label = UIKit.label({
			Font = Theme.Fonts.Capture,
			Name = `Line{index}`,
			Text = line.Text,
			Title = line.Title,
			Color = line.Hex,
			Size = UDim2.new(1, -ICON_WIDTH - 16, 0, line.Size + 8),
			Stroke = if line.Size >= 40 then 4 else nil,
			XAlign = Enum.TextXAlignment.Left,
			Parent = panel,
		})
		label.Position = UDim2.fromOffset(ICON_WIDTH, y)
		-- Un nom très long rétrécit plutôt que de sortir du panneau
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = line.Size
		limit.Parent = label
		if line.Tint then
			tint(label, line.Tint)
		end
		y += line.Size + 8
	end

	UIKit.tween(scale, motion.ToastIn, { Scale = screen }, Enum.EasingStyle.Back)
	SoundController:Play(if lucky then "catch_lucky" else "catch_toast")
	task.delay(motion.ToastStay, function()
		if panel.Parent then
			UIKit.tween(scale, motion.Close, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(motion.Close)
			panel:Destroy()
		end
	end)
end

----------------------------------------------------------------------------------------------------

-- La cinématique de cette prise est finie et le joueur est devant sa base : le toast de capture s'affiche
function CatchController:Present(result: any)
	if type(result) == "table" and type(result.uid) == "string" then
		catchToast(result)
	end
end

-- Le toast de capture est à l'écran : les popups attendent qu'il parte (UIController/Unlocks)
function CatchController:IsShowing(): boolean
	return toastGui ~= nil and toastGui:FindFirstChild("Panel") ~= nil
end

function CatchController:Start()
	-- Très grosse prise d'un autre joueur
	Net.event("CatchAnnounce").OnClientEvent:Connect(function(message: any)
		if type(message) ~= "table" or not Animals.ById[tostring(message.id)] then
			return
		end
		UIKit.Toast(
			Strings.get("Capture.Announce", {
				player = tostring(message.player),
				name = Strings.upper(
					Strings.catchName(tostring(message.id), tostring(message.mutation), tostring(message.size))
				),
				n = NumberFormat.odds(tonumber(message.oneIn) or 1, Strings.get("Format.DecimalSep")),
			}),
			"announce"
		)
	end)
end

return CatchController
