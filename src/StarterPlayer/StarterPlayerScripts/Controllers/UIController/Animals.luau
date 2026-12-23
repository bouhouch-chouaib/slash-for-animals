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

local PANEL = Vector2.new(620, 900)
local SIDE = 168 -- largeur des boutons d'une ligne
local MAX_BAG_ROWS = 30
-- Téléphone : fenêtre plus basse et plus large, deux gros boutons côte à côte par ligne
local PHONE_PANEL = Vector2.new(760, 500)
local PHONE_SIDE = 300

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
		Scale = Theme.AnimalsPanelScale,
		Blur = false, -- panneau latéral : le plot reste visible à côté
	})
	local body = panel.Body
	local phone = UIKit.isPhone()
	local sideWidth = if phone then PHONE_SIDE else SIDE
	local look: AnimalRow.Look = if phone then Theme.AnimalRow.Compact else Theme.AnimalRow.Full
	local width = panel.Size.X - 32

	local list = AnimalRow.list(body, UDim2.new(1, 0, 1, -AnimalRow.bigSpace(phone)))
	local empty = AnimalRow.empty(body, "Animals", Strings.get("Animals.Empty"))
	local best = AnimalRow.bigButton(body, "EquipBest", Strings.get("Animals.EquipBest"), width, phone)

	local busy = false
	local confirming: string? = nil -- uid de la ligne qui demande « Vendre pour X ? »
	local refresh: () -> ()
	local rows = AnimalRow.rows(list, width, sideWidth, look)

	local function run(action: () -> ())
		if busy then
			return
		end
		busy = true
		action()
		busy = false
	end

	-- Boutons d'une ligne : action du haut (RANGER ou POSER) et VENDRE, ou la confirmation
	local function fillSide(row: AnimalRow.Row, uid: string, record: any)
		local price = PlotMath.sellPrice(row.Income, PlotConfig.SellSeconds)
		if confirming == uid then
			local ask = Strings.get("Animals.SellConfirm", { price = Format.money(price) })
			AnimalRow.confirm(row, look, phone, sideWidth, ask, function()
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
			end, function()
				confirming = nil
				refresh()
			end)
			return
		end

		-- PC : l'un au-dessus de l'autre ; téléphone : côte à côte, sur toute la hauteur de la ligne
		local placed = record.Placed == true
		local buttonWidth = if phone then sideWidth / 2 - 6 else sideWidth
		local move = AnimalRow.button(
			look,
			if placed then "equipped" else "buy",
			Strings.get(if placed then "Animals.PickUp" else "Animals.Place"),
			buttonWidth
		)
		move.Root.Name = if placed then "PickUp" else "Place"
		move.Root.Parent = row.Side
		local sell = AnimalRow.button(look, "danger", Strings.get("Animals.Sell"), buttonWidth)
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
		rows:Keep(kept)

		local order = 1
		rows:Section(Strings.get("Animals.OnPlot"), `{#placed}/{slots}`, order)
		for _, uid in placed do
			order += 1
			fillSide(rows:Show(uid, animals[uid], order), uid, animals[uid])
		end
		if #bag > 0 then
			order += 1
			rows:Section(Strings.get("Animals.InBag"), tostring(#bag), order)
			for index, uid in bag do
				order += 1
				if index > MAX_BAG_ROWS then
					rows:Section("", Strings.get("Animals.More", { n = #bag - MAX_BAG_ROWS }), order)
					break
				end
				fillSide(rows:Show(uid, animals[uid], order), uid, animals[uid])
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
