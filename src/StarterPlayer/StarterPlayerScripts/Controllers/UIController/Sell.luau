--!strict
-- Vente (doc 04 §4.5) : ouverte au stand du PNJ Vente. Même présentation que Mes animaux : valeur du sac en haut, une
-- ligne par animal du sac avec son prix et VENDRE (confirmé dans la ligne), TOUT VENDRE sur toute la largeur en bas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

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

local PANEL = Vector2.new(620, 900)
local SIDE = 168 -- largeur du prix et du bouton d'une ligne
-- Téléphone : fenêtre plus basse et plus large, prix et bouton côte à côte
local PHONE_PANEL = Vector2.new(760, 500)
local PHONE_SIDE = 300
local MAX_ROWS = 40 -- au-delà, la liste indique seulement combien il en reste
local GAP = 12 -- entre la valeur du sac et la liste
local PRICE = 40 -- texte du prix d'un animal

local Sell = {}

local function priceOf(record: any): number
	return PlotMath.sellPrice(AnimalRow.income(record), PlotConfig.SellSeconds)
end

-- Carte du haut : billets, « VALEUR DU SAC » et le total en vert
local function valueCard(parent: Instance, phone: boolean): TextLabel
	local look = if phone then Theme.AnimalRow.PhoneValue else Theme.AnimalRow.Value
	local root, card = AnimalRow.card("Value", look.Height)
	root.Size = UDim2.new(1, -6, 0, look.Height)
	root.Position = UDim2.fromOffset(3, 3) -- place du contour
	root.Parent = parent
	local icon = Icons.build("Cash", look.Icon)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, 14, 0.5, 0)
	icon.Parent = card

	-- PC : la légende au-dessus du total ; téléphone : à gauche et à droite
	local left = look.Icon + 28
	local caption = UIKit.chunkyLabel({
		Name = "Caption",
		Text = Strings.get("Sell.BagValue"),
		TextSize = look.Caption,
		XAlign = Enum.TextXAlignment.Left,
		Size = if phone then UDim2.new(0.5, -left, 1, 0) else UDim2.new(1, -left, 0, look.Caption + 6),
		Parent = card,
	})
	caption.Position = UDim2.fromOffset(left, if phone then 0 else 14)
	local amount = UIKit.chunkyLabel({
		Name = "Amount",
		TextSize = look.Amount,
		Color = Theme.Colors.Cash,
		XAlign = if phone then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left,
		Size = if phone then UDim2.new(0.5, -18, 1, 0) else UDim2.new(1, -left - 14, 0, look.Amount + 6),
		Parent = card,
	})
	amount.Position = if phone then UDim2.fromScale(0.5, 0) else UDim2.fromOffset(left, 42)
	return amount
end

function Sell.build(_ui: any): { Panel: UIKit.Panel }
	local phone = UIKit.isPhone()
	local panel = UIKit.Panel({
		Name = "Sell",
		Title = Strings.get("Sell.Title"),
		Icon = "Cash",
		Header = Theme.Headers.Sell,
		Size = PANEL,
		PhoneSize = PHONE_PANEL,
		Look = if phone then nil else Theme.TallPanel,
	})
	local body = panel.Body
	local width = panel.Size.X - 32
	local sideWidth = if phone then PHONE_SIDE else SIDE
	local look: AnimalRow.Look = if phone then Theme.AnimalRow.Compact else Theme.AnimalRow.Full

	local value = valueCard(body, phone)
	local valueScale = Instance.new("UIScale")
	valueScale.Parent = value
	local top = (if phone then Theme.AnimalRow.PhoneValue else Theme.AnimalRow.Value).Height + 6 + GAP
	local list = AnimalRow.list(body, UDim2.new(1, 0, 1, -(top + AnimalRow.bigSpace(phone))))
	list.Position = UDim2.fromOffset(0, top)
	local empty = AnimalRow.empty(body, "Animals", Strings.get("Sell.Empty"))
	empty.Position = UDim2.new(0, 0, 0.5, (top - AnimalRow.bigSpace(phone)) / 2)
	local sellAll = AnimalRow.bigButton(body, "SellAll", Strings.get("Sell.SellAll", { n = 0 }), width, phone)

	local rows = AnimalRow.rows(list, width, sideWidth, look)
	local count = 0
	local shownValue = -1
	local busy = false
	local confirming: string? = nil -- uid de la ligne qui demande « Vendre pour X ? »
	local refresh: () -> ()

	local function sold(price: number)
		UIKit.playSound("sell")
		UIKit.Toast(Strings.get("Animals.Sold", { price = Format.money(price) }), "success", { Icon = "Cash" })
	end

	-- Côté droit d'une ligne : le prix et VENDRE, ou la confirmation
	local function fillSide(row: AnimalRow.Row, uid: string, price: number)
		if confirming == uid then
			local ask = Strings.get("Animals.SellConfirm", { price = Format.money(price) })
			AnimalRow.confirm(row, look, phone, sideWidth, ask, function()
				if busy then
					return
				end
				busy = true
				confirming = nil
				local result = Actions.invoke("SellAnimal", uid)
				busy = false
				if result.ok then
					sold(result.price)
				else
					Actions.refuse(result.reason, row.Root)
					refresh()
				end
			end, function()
				confirming = nil
				refresh()
			end)
			return
		end

		local buttonWidth = if phone then sideWidth / 2 - 6 else sideWidth
		local text = Format.money(price)
		local label = UIKit.chunkyLabel({
			Name = "Price",
			Text = text,
			TextSize = UIKit.fitText(text, PRICE, 18, buttonWidth - 8),
			Color = Theme.Colors.Cash,
			Size = if phone
				then UDim2.new(0, buttonWidth, 1, 0)
				else UDim2.new(1, 0, 1, -(look.Button + Theme.Button.Lip)),
			Parent = row.Side,
		})
		label.Position = UDim2.fromOffset(0, 0)
		local sell = AnimalRow.button(look, "danger", Strings.get("Animals.Sell"), buttonWidth)
		sell.Root.Name = "Sell"
		sell.Root.AnchorPoint = if phone then Vector2.new(1, 0.5) else Vector2.new(0, 1)
		sell.Root.Position = if phone then UDim2.fromScale(1, 0.5) else UDim2.fromScale(0, 1)
		sell.Root.Parent = row.Side
		sell.Face.Activated:Connect(function()
			confirming = uid
			refresh()
		end)
	end

	refresh = function()
		local animals = DataController:Get("Animals") or {}
		local uids, total = ShopMath.sorted(animals, false, priceOf)
		count = #uids
		local kept: { [string]: boolean } = {}
		for index, uid in uids do
			if index <= MAX_ROWS then
				kept[uid] = true
			end
		end
		rows:Keep(kept)
		if count > 0 then
			rows:Section(Strings.get("Animals.InBag"), tostring(count), 1)
		end
		for index, uid in uids do
			if index > MAX_ROWS then
				rows:Section("", Strings.get("Animals.More", { n = count - MAX_ROWS }), index + 1)
				break
			end
			fillSide(rows:Show(uid, animals[uid], index + 1), uid, priceOf(animals[uid]))
		end

		value.Text = Format.money(total)
		if shownValue >= 0 and total > shownValue then
			UIKit.pulse(valueScale)
		end
		shownValue = total
		AnimalRow.fitBig(sellAll, Strings.get("Sell.SellAll", { n = count }), width, phone)
		sellAll:SetVariant(if count > 0 then "buy" else "idle")
		empty.Visible = count == 0
	end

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
			sold(result.price)
		else
			Actions.refuse(result.reason, sellAll.Root)
		end
	end)

	panel.OnOpen = function()
		confirming = nil
		refresh()
	end
	DataController.Changed:Connect(function(key: string)
		if panel.IsOpen and key == "Animals" then
			refresh()
		end
	end)

	return { Panel = panel }
end

return Sell
