--!strict
-- Mes animaux (doc 04 §4.4) : panneau latéral droit. Animaux de la base (RANGER dans le sac : il ne rapporte plus
-- rien / VENDRE), puis le sac à dos (POSER : il passe dans les mains, le joueur choisit l'endroit / VENDRE). VENDRE
-- demande confirmation dans la ligne. En bas : ÉQUIPER LES MEILLEURS.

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

local PANEL = Vector2.new(620, 900)
local SIDE = 168 -- largeur des boutons d'une ligne
local MAX_BAG_ROWS = 30
local BEST = { Height = 92, Radius = 20, TextSize = 56, PhoneText = 36 } -- grand bouton du bas
-- Téléphone : fenêtre plus basse et plus large, deux gros boutons côte à côte par ligne
local PHONE_PANEL = Vector2.new(760, 500)
local PHONE_SIDE = 300
local PHONE_BEST = 60
local PHONE_CONFIRM = 50 -- OUI / NON, un peu moins hauts : la question tient au-dessus
local GAP = 14 -- entre la liste et le bouton du bas

type Shown = { Row: AnimalRow.Row, Key: string }

local AnimalsScreen = {}

function AnimalsScreen.build(ui: any): { Panel: UIKit.Panel }
	local panel = UIKit.Panel({
		Name = "Animals",
		Title = Strings.get("Animals.Title"),
		Icon = "Animals",
		Header = Theme.Headers.Animals,
		Size = PANEL,
		PhoneSize = PHONE_PANEL,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -Theme.Hud.Edge, 0.5, 0),
		Look = if UIKit.isPhone() then nil else Theme.TallPanel,
		Blur = false, -- panneau latéral : le plot reste visible à côté
	})
	local body = panel.Body
	local phone = UIKit.isPhone()
	local sideWidth = if phone then PHONE_SIDE else SIDE
	local look: AnimalRow.Look = if phone then Theme.AnimalRow.Compact else Theme.AnimalRow.Full
	local radius = Theme.AnimalRow.ButtonRadius
	local width = panel.Size.X - 32
	local bestHeight = if phone then PHONE_BEST else BEST.Height

	local list = AnimalRow.list(body, UDim2.new(1, 0, 1, -(bestHeight + Theme.Button.Lip + GAP)))
	-- Liste vide : grande patte et une phrase, au milieu
	local empty = UIKit.frame(body, "Empty", UDim2.new(1, 0, 0, 200))
	empty.AnchorPoint = Vector2.new(0, 0.5)
	empty.Position = UDim2.fromScale(0, 0.45)
	local paw = Icons.build("Animals", 110)
	paw.AnchorPoint = Vector2.new(0.5, 0)
	paw.Position = UDim2.fromScale(0.5, 0)
	paw.Parent = empty
	local emptyText = UIKit.label({
		Name = "Text",
		Text = Strings.get("Animals.Empty"),
		TextSize = 26,
		Size = UDim2.new(1, -40, 0, 70),
		Parent = empty,
	})
	emptyText.Position = UDim2.fromOffset(20, 124)
	emptyText.TextWrapped = true

	local best = UIKit.Button("buy", Strings.get("Animals.EquipBest"), width, bestHeight, nil, BEST.Radius)
	best.Label.TextSize =
		UIKit.fitText(best.Label.Text, if phone then BEST.PhoneText else BEST.TextSize, 24, width - 40)
	best.Root.Name = "EquipBest"
	best.Root.AnchorPoint = Vector2.new(0, 1)
	best.Root.Position = UDim2.fromScale(0, 1)
	best.Root.Parent = body

	local busy = false
	local confirming: string? = nil -- uid de la ligne qui demande « Vendre pour X ? »
	local refresh: () -> ()
	local rows: { [string]: Shown } = {} -- une ligne par animal, gardée d'un rafraîchissement à l'autre

	local function run(action: () -> ())
		if busy then
			return
		end
		busy = true
		action()
		busy = false
	end

	local function small(variant: string, text: string, buttonWidth: number, height: number?): UIKit.Button
		local button = UIKit.Button(variant, text, buttonWidth, height or look.Button, nil, radius)
		button.Label.TextSize = UIKit.fitText(text, look.ButtonText, 16, buttonWidth - 18)
		return button
	end

	local function section(text: string, count: string, order: number)
		local title = AnimalRow.section(text, count)
		title.LayoutOrder = order
		title.Parent = list
	end

	-- Boutons d'une ligne : action du haut (RANGER ou POSER) et VENDRE, ou la confirmation
	local function fillSide(row: AnimalRow.Row, uid: string, record: any)
		local price = PlotMath.sellPrice(row.Income, PlotConfig.SellSeconds)
		if confirming == uid then
			local confirmHeight = if phone then PHONE_CONFIRM else look.Button
			-- PC : le prix sous la question ; téléphone : sur une seule ligne
			local ask = Strings.get("Animals.SellConfirm", { price = Format.money(price) })
			local question = UIKit.label({
				Name = "Question",
				Text = if phone then (string.gsub(ask, "\n", " ")) else ask,
				Font = Theme.Fonts.Button,
				TextSize = if phone then 22 else 23,
				Size = UDim2.new(1, 0, 1, -(confirmHeight + Theme.Button.Lip + 4)),
				Parent = row.Side,
			})
			question.TextWrapped = true
			local yes = small("buy", Strings.get("Animals.Yes"), sideWidth / 2 - 4, confirmHeight)
			yes.Root.Name = "Yes"
			yes.Root.AnchorPoint = Vector2.new(0, 1)
			yes.Root.Position = UDim2.fromScale(0, 1)
			yes.Root.Parent = row.Side
			local no = small("idle", Strings.get("Animals.No"), sideWidth / 2 - 4, confirmHeight)
			no.Root.Name = "No"
			no.Root.AnchorPoint = Vector2.new(1, 1)
			no.Root.Position = UDim2.fromScale(1, 1)
			no.Root.Parent = row.Side
			yes.Face.Activated:Connect(function()
				run(function()
					confirming = nil
					local result = Actions.invoke("SellAnimal", uid)
					if result.ok then
						UIKit.playSound("sell")
						local sold = Strings.get("Animals.Sold", { price = Format.money(result.price) })
						UIKit.Toast(sold, "success", { Icon = "Cash" })
					else
						Actions.refuse(result.reason, row.Root)
						refresh()
					end
				end)
			end)
			no.Face.Activated:Connect(function()
				confirming = nil
				refresh()
			end)
			return
		end

		-- PC : l'un au-dessus de l'autre ; téléphone : côte à côte, sur toute la hauteur de la ligne
		local placed = record.Placed == true
		local buttonWidth = if phone then sideWidth / 2 - 6 else sideWidth
		local move = small(
			if placed then "equipped" else "buy",
			Strings.get(if placed then "Animals.PickUp" else "Animals.Place"),
			buttonWidth
		)
		move.Root.Name = if placed then "PickUp" else "Place"
		move.Root.Parent = row.Side
		local sell = small("danger", Strings.get("Animals.Sell"), buttonWidth)
		sell.Root.Name = "Sell"
		sell.Root.AnchorPoint = if phone then Vector2.new(1, 0.5) else Vector2.new(0, 1)
		sell.Root.Position = if phone then UDim2.fromScale(1, 0.5) else UDim2.fromScale(0, 1)
		sell.Root.Parent = row.Side
		if phone then
			move.Root.AnchorPoint = Vector2.new(0, 0.5)
			move.Root.Position = UDim2.fromScale(0, 0.5)
		end

		move.Face.Activated:Connect(function()
			run(function()
				if placed then
					local result = Actions.invoke("PickUpAnimal", uid)
					if result.ok then
						UIKit.playSound("ui_close")
					else
						Actions.refuse(result.reason, move.Root)
					end
					return
				end
				-- Dans les mains : PlaceController prend la suite, il faut une place libre
				local animals = DataController:Get("Animals") or {}
				if not PlotMath.hasRoom(animals, tonumber(DataController:Get("PlotSlots")) or 0) then
					Actions.refuse("PlotFull", move.Root)
					return
				end
				local result = Actions.invoke("HoldAnimal", uid)
				if result.ok then
					ui:Close("Animals")
				else
					Actions.refuse(result.reason, move.Root)
				end
			end)
		end)
		sell.Face.Activated:Connect(function()
			confirming = uid
			refresh()
		end)
	end

	-- La ligne d'un animal : gardée si elle existe, seuls ses boutons sont refaits
	local function show(uid: string, record: any, order: number)
		local key = `{record.Id}:{record.Mutation}:{record.Size}`
		local shown = rows[uid]
		if shown and shown.Key ~= key then
			shown.Row.Root:Destroy()
			shown = nil :: any
		end
		if not shown then
			shown = { Row = AnimalRow.build(record, width, sideWidth, look), Key = key }
			shown.Row.Root.Name = uid
			rows[uid] = shown
		end
		shown.Row.Root.LayoutOrder = order
		shown.Row.Side:ClearAllChildren()
		fillSide(shown.Row, uid, record)
		shown.Row.Root.Parent = list
	end

	refresh = function()
		local animals = DataController:Get("Animals") or {}
		local slots = tonumber(DataController:Get("PlotSlots")) or 0
		local placed = ShopMath.sorted(animals, true, AnimalRow.income)
		local bag = ShopMath.sorted(animals, false, AnimalRow.income)
		local kept: { [string]: boolean } = {}
		for _, uid in placed do
			kept[uid] = true
		end
		for index, uid in bag do
			kept[uid] = if index <= MAX_BAG_ROWS then true else nil
		end
		for uid, shown in rows do
			if not kept[uid] then
				shown.Row.Root:Destroy()
				rows[uid] = nil
			end
		end
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") and not rows[child.Name] then
				child:Destroy() -- titres des parties
			end
		end

		local order = 1
		section(Strings.get("Animals.OnPlot"), `{#placed}/{slots}`, order)
		for _, uid in placed do
			order += 1
			show(uid, animals[uid], order)
		end
		if #bag > 0 then
			order += 1
			section(Strings.get("Animals.InBag"), tostring(#bag), order)
			for index, uid in bag do
				order += 1
				if index > MAX_BAG_ROWS then
					section("", Strings.get("Animals.More", { n = #bag - MAX_BAG_ROWS }), order)
					break
				end
				show(uid, animals[uid], order)
			end
		end
		empty.Visible = #placed + #bag == 0
	end

	best.Face.Activated:Connect(function()
		run(function()
			local result = Actions.invoke("EquipBest")
			if result.ok then
				UIKit.playSound("place_animal")
				UIKit.pulse(best.Scale)
			else
				Actions.refuse(result.reason, best.Root)
			end
		end)
	end)

	panel.OnOpen = function()
		confirming = nil
		refresh()
	end
	DataController.Changed:Connect(function(key: string)
		if panel.IsOpen and (key == "Animals" or key == "PlotSlots") then
			refresh()
		end
	end)

	return { Panel = panel }
end

return AnimalsScreen
