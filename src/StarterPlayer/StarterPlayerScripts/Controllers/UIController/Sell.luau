--!strict
-- Vente (doc 04 §4.5) : ouverte au stand du PNJ Vente. Valeur du sac, TOUT VENDRE, liste du sac.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlotConfig = require(ReplicatedStorage.Config.Plot)
local Theme = require(ReplicatedStorage.Config.Theme)
local PlotMath = require(ReplicatedStorage.Shared.PlotMath)
local ShopMath = require(ReplicatedStorage.Shared.ShopMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.Parent.DataController)
local Actions = require(script.Parent.Actions)
local AnimalRow = require(script.Parent.AnimalRow)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))
local Format = require(UI:WaitForChild("Format"))
local Icons = require(UI:WaitForChild("Icons"))

local PANEL = Vector2.new(680, 620)
local PHONE_PANEL = Vector2.new(680, 470) -- téléphone : moins haute, la liste défile, les boutons grossissent
local MAX_ROWS = 40 -- au-delà, la liste indique seulement combien il en reste
local PRICE_WIDTH = 150

local Sell = {}

local function priceOf(record: any): number
	return PlotMath.sellPrice(AnimalRow.income(record), PlotConfig.SellSeconds)
end

function Sell.build(_ui: any): { Panel: UIKit.Panel }
	local panel = UIKit.Panel({
		Name = "Sell",
		Title = Strings.get("Sell.Title"),
		Icon = "Cash",
		Header = Theme.Headers.Sell,
		Size = PANEL,
		PhoneSize = PHONE_PANEL,
	})
	local body = panel.Body

	-- Valeur du sac + TOUT VENDRE
	local box = UIKit.frame(body, "Value", UDim2.new(1, 0, 0, 96), Theme.Colors.Track)
	UIKit.corner(box, Theme.Corner.Panel)
	UIKit.stroke(box, Theme.Outline, nil, true)
	local caption = UIKit.label({
		Name = "Caption",
		Text = Strings.get("Sell.BagValue"),
		TextSize = 20,
		XAlign = Enum.TextXAlignment.Left,
		Size = UDim2.fromOffset(300, 24),
		Parent = box,
	})
	caption.Position = UDim2.fromOffset(16, 12)
	local icon = Icons.build("Cash", 40)
	icon.Position = UDim2.fromOffset(16, 44)
	icon.Parent = box
	local value = UIKit.label({
		Name = "Amount",
		TextSize = 36,
		Color = Theme.Colors.Cash,
		XAlign = Enum.TextXAlignment.Left,
		Size = UDim2.fromOffset(260, 44),
		Parent = box,
	})
	value.Position = UDim2.fromOffset(66, 42)
	local valueScale = Instance.new("UIScale")
	valueScale.Parent = value
	local sellAll = UIKit.Button("idle", "", 290, Theme.Button.Height)
	sellAll.Root.Name = "SellAll"
	sellAll.Root.AnchorPoint = Vector2.new(1, 0.5)
	sellAll.Root.Position = UDim2.new(1, -16, 0.5, 0)
	sellAll.Root.Parent = box

	local bagPill = UIKit.SectionPill("")
	bagPill.Name = "Bag"
	bagPill.AnchorPoint = Vector2.new(0.5, 0)
	bagPill.Position = UDim2.new(0.5, 0, 0, 104)
	bagPill.Parent = body
	local bagLabel = bagPill:FindFirstChild("Text") :: TextLabel

	local list = AnimalRow.list(body, UDim2.new(1, 0, 1, -140))
	list.Position = UDim2.fromOffset(0, 140)
	local empty = UIKit.label({
		Name = "Empty",
		Text = Strings.get("Sell.Empty"),
		TextSize = 24,
		Size = UDim2.new(1, 0, 0, 40),
		Parent = body,
	})
	empty.Position = UDim2.fromScale(0, 0.55)

	local count = 0
	local shownValue = -1

	local function refresh()
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local animals = DataController:Get("Animals") or {}
		local uids, total = ShopMath.sorted(animals, false, priceOf)
		count = #uids
		for order, uid in uids do
			if order > MAX_ROWS then
				local more = UIKit.label({
					Name = "More",
					Text = Strings.get("Animals.More", { n = count - MAX_ROWS }),
					TextSize = 20,
					Size = UDim2.new(1, -4, 0, 30),
					Parent = list,
				})
				more.LayoutOrder = order
				break
			end
			local row = AnimalRow.build(animals[uid], panel.Size.X - 32, PRICE_WIDTH, Theme.AnimalRow.Compact)
			row.Root.LayoutOrder = order
			UIKit.label({
				Name = "Price",
				Text = Format.money(priceOf(animals[uid])),
				Font = Theme.Fonts.Button,
				TextSize = 30,
				Color = Theme.Colors.Cash,
				XAlign = Enum.TextXAlignment.Right,
				Parent = row.Side,
			})
			row.Root.Parent = list
		end

		value.Text = Format.money(total)
		if shownValue >= 0 and total > shownValue then
			UIKit.pulse(valueScale)
		end
		shownValue = total
		bagLabel.Text = Strings.get("Sell.Bag", { n = count })
		sellAll:SetText(Strings.get("Sell.SellAll", { n = count }))
		sellAll:SetVariant(if count > 0 then "buy" else "idle")
		empty.Visible = count == 0
	end

	local busy = false
	sellAll.Face.Activated:Connect(function()
		if busy then
			return
		end
		if count == 0 then
			UIKit.playSound("error_buzz")
			UIKit.shake(sellAll.Root)
			return
		end
		busy = true
		local result = Actions.invoke("SellAll")
		busy = false
		if result.ok then
			UIKit.playSound("sell")
			UIKit.Toast(
				Strings.get("Animals.Sold", { price = Format.money(result.price) }),
				"success",
				{ Icon = "Cash" }
			)
		else
			Actions.refuse(result.reason, sellAll.Root)
		end
	end)

	panel.OnOpen = refresh
	DataController.Changed:Connect(function(key: string)
		if panel.IsOpen and key == "Animals" then
			refresh()
		end
	end)

	return { Panel = panel }
end

return Sell
