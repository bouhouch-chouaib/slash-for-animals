--!strict
-- Machine du pôle Nord (doc 13 §6) : les sucres d'orge du joueur en haut, puis ses animaux, les plus rentables d'abord,
-- avec ce que chacun rapporterait. Payer se confirme dans la ligne ; CandyController joue ensuite la scène.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage.Config.CandyMachine)
local MutationGlow = require(ReplicatedStorage.Config.MutationGlow)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Theme = require(ReplicatedStorage.Config.Theme)
local Preloader = require(ReplicatedStorage.Shared.Preloader)
local ShopMath = require(ReplicatedStorage.Shared.ShopMath)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.Parent.DataController)
local Actions = require(script.Parent.Actions)
local AnimalRow = require(script.Parent.AnimalRow)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))
local Format = require(UI:WaitForChild("Format"))
local Icons = require(UI:WaitForChild("Icons"))

local PANEL = Vector2.new(680, 900)
local SIDE = 200
local PHONE_PANEL = Vector2.new(800, 500)
local PHONE_SIDE = 320
local MAX_ROWS = 40
local GAP = 12
local NEW_INCOME = 32 -- texte de ce qu'il rapporterait

local CandyMachine = {}

CandyMachine.Dipped = Signal.new() -- (animal, avant de passer dans la machine) : le serveur a dit oui

local function candyOf(): number
	local state = DataController:Get("Season")
	return if type(state) == "table" then tonumber(state.Candy) or 0 else 0
end

-- Carte du haut : le compte, et ce que fait la machine
local function purse(parent: Instance, width: number, phone: boolean): (UIKit.ProgressBar, number)
	local height = if phone then 84 else 138
	local size = if phone then 52 else 92
	local root, card = AnimalRow.card("Purse", height)
	root.Size = UDim2.new(1, -6, 0, height)
	root.Position = UDim2.fromOffset(3, 3)
	root.Parent = parent
	local icon = Icons.build("Candy", size)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, 12, 0.5, 0)
	icon.Parent = card

	local left = size + 26
	local barWidth = if phone then 250 else width - left - 40
	local barHeight = if phone then 34 else 38
	local bar = UIKit.ProgressBar(barWidth, barHeight, Theme.Colors.Candy)
	bar.Root.Position = UDim2.fromOffset(left, if phone then (height - 10 - barHeight) / 2 else 16)
	bar.Root.Parent = card
	local text = UIKit.label({
		Name = "Explain",
		Text = Strings.get("Candy.Explain", { mult = Rolls.CandyMult }),
		Font = Theme.Fonts.Button,
		TextSize = if phone then 19 else 23,
		XAlign = Enum.TextXAlignment.Left,
		Size = if phone
			then UDim2.new(1, -(left + barWidth + 30), 1, -8)
			else UDim2.new(1, -left - 14, 0, height - 10 - 16 - barHeight - 10),
		Parent = card,
	})
	text.Position = if phone
		then UDim2.fromOffset(left + barWidth + 18, 4)
		else UDim2.fromOffset(left, 16 + barHeight + 4)
	text.TextWrapped = true
	return bar, height
end

function CandyMachine.build(ui: any): { Panel: UIKit.Panel }
	local phone = UIKit.isPhone()
	local panel = UIKit.Panel({
		Name = "CandyMachine",
		Title = Strings.get("Candy.Title"),
		Icon = "Candy",
		Header = Theme.Headers.CandyMachine,
		Size = PANEL,
		PhoneSize = PHONE_PANEL,
		Look = if phone then nil else Theme.TallPanel,
	})
	local body = panel.Body
	local width = panel.Size.X - 32
	local sideWidth = if phone then PHONE_SIDE else SIDE
	local look: AnimalRow.Look = if phone then Theme.AnimalRow.Compact else Theme.AnimalRow.Full

	local bar, height = purse(body, width, phone)
	local top = height + 6 + GAP
	local list = AnimalRow.list(body, UDim2.new(1, 0, 1, -top))
	list.Position = UDim2.fromOffset(0, top)
	local empty = AnimalRow.empty(body, "Animals", Strings.get("Candy.Empty"))
	empty.Position = UDim2.new(0, 0, 0.5, top / 2)

	local rows = AnimalRow.rows(list, width, sideWidth, look)
	local busy = false
	local confirming: string? = nil
	local refresh: () -> ()

	local function pay(row: AnimalRow.Row, uid: string, record: any)
		if busy then
			return
		end
		busy = true
		confirming = nil
		local before = table.clone(record)
		local result = Actions.invoke("CandyAnimal", uid)
		busy = false
		if result.ok then
			ui:Close("CandyMachine")
			CandyMachine.Dipped:Fire(before)
		else
			Actions.refuse(result.reason, row.Root)
			refresh()
		end
	end

	-- Côté droit : ce qu'il rapporterait et le prix, ou la confirmation
	local function fillSide(row: AnimalRow.Row, uid: string, record: any)
		if record.Candy then
			local done = UIKit.chunkyLabel({
				Name = "Done",
				Text = `×{Rolls.CandyMult}`,
				TextSize = 46,
				Color = Theme.Colors.Candy,
				Parent = row.Side,
			})
			done.Size = UDim2.fromScale(1, 1)
			return
		end
		if confirming == uid then
			local ask = Strings.get("Candy.Ask", { n = Config.Cost })
			AnimalRow.confirm(row, look, phone, sideWidth, ask, function()
				pay(row, uid, record)
			end, function()
				confirming = nil
				refresh()
			end)
			return
		end
		local buttonWidth = if phone then sideWidth / 2 - 6 else sideWidth
		local text = `> {Format.perSecond(row.Income * Rolls.CandyMult)}`
		UIKit.chunkyLabel({
			Name = "NewIncome",
			Text = text,
			TextSize = UIKit.fitText(text, NEW_INCOME, 17, buttonWidth - 6),
			Color = Theme.Colors.Cash,
			Size = if phone
				then UDim2.new(0, buttonWidth, 1, 0)
				else UDim2.new(1, 0, 1, -(look.Button + Theme.Button.Lip)),
			Parent = row.Side,
		})
		local enough = candyOf() >= Config.Cost
		local button = UIKit.Button(
			if enough then "buy" else "idle",
			tostring(Config.Cost),
			buttonWidth,
			look.Button,
			"Candy",
			Theme.AnimalRow.ButtonRadius
		)
		button.Root.Name = "Dip"
		button.Root.AnchorPoint = if phone then Vector2.new(1, 0.5) else Vector2.new(0, 1)
		button.Root.Position = if phone then UDim2.fromScale(1, 0.5) else UDim2.fromScale(0, 1)
		button.Root.Parent = row.Side
		button.Face.Activated:Connect(function()
			if candyOf() < Config.Cost then
				Actions.refuse("NotEnoughCandy", button.Root)
				return
			end
			confirming = uid
			refresh()
		end)
	end

	refresh = function()
		local candy = candyOf()
		bar:Set(math.min(candy, Config.Cost), Config.Cost, `{candy}/{Config.Cost}`)

		local animals = DataController:Get("Animals") or {}
		local plain, done = ShopMath.byCandy(animals, AnimalRow.income)
		local kept: { [string]: boolean } = {}
		for _, uids in { plain, done } do
			for index, uid in uids do
				kept[uid] = if index <= MAX_ROWS then true else nil
			end
		end
		rows:Keep(kept)
		local order = 0
		for _, part in { { Uids = plain, Key = "Candy.Pick" }, { Uids = done, Key = "Candy.DoneList" } } do
			if #part.Uids > 0 then
				order += 1
				rows:Section(Strings.get(part.Key), tostring(#part.Uids), order)
			end
			for index, uid in part.Uids do
				order += 1
				if index > MAX_ROWS then
					rows:Section("", Strings.get("Animals.More", { n = #part.Uids - MAX_ROWS }), order)
					break
				end
				fillSide(rows:Show(uid, animals[uid], order), uid, animals[uid])
			end
		end
		empty.Visible = #plain + #done == 0
	end

	panel.OnOpen = function()
		confirming = nil
		-- Les rayures doivent être là quand il ressort
		local flow = MutationGlow.Candy.Flow
		if flow then
			Preloader.now({ flow.Image })
		end
		refresh()
	end
	DataController.Changed:Connect(function(key: string)
		if panel.IsOpen and not busy and (key == "Animals" or key == "Season") then
			refresh()
		end
	end)

	return { Panel = panel }
end

return CandyMachine
