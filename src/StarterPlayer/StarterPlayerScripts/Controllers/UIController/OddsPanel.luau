--!strict
-- Chances d'un achat au hasard (règles de Roblox, Shared/Odds) : toutes les issues en %, avant de payer, avec les dés
-- que le joueur a vraiment. S'ouvre par-dessus le menu ou l'offre qui l'a demandé, sans le fermer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Animals = require(ReplicatedStorage.Config.Animals)
local Berries = require(ReplicatedStorage.Config.Berries)
local Products = require(ReplicatedStorage.Config.Products)
local Quests = require(ReplicatedStorage.Config.Quests)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Theme = require(ReplicatedStorage.Config.Theme)
local Weather = require(ReplicatedStorage.Config.Weather)
local Zones = require(ReplicatedStorage.Config.Zones)
local CurrentBlade = require(ReplicatedStorage.Shared.CurrentBlade)
local LaneMath = require(ReplicatedStorage.Shared.LaneMath)
local Odds = require(ReplicatedStorage.Shared.Odds)
local OfferMath = require(ReplicatedStorage.Shared.OfferMath)
local RollMath = require(ReplicatedStorage.Shared.RollMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local WeatherMath = require(ReplicatedStorage.Shared.WeatherMath)
local DataController = require(script.Parent.Parent.DataController)
local AnimalRow = require(script.Parent.AnimalRow)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))

local cfg = Theme.Odds

local OddsPanel = {}

local panel: UIKit.Panel? = nil
local list: ScrollingFrame

local function dice(): { string }
	return RollMath.diceList(
		CurrentBlade.get(Players.LocalPlayer).Dice,
		DataController:Get("ExtraDice"),
		Rolls.DiceOrder
	)
end

-- Mutation et taille de la prochaine prise : un Lucky Slash en réserve passe avant les dés
local function nextCatch(): { Odds.Board }
	if (tonumber(DataController:Get("LuckySlash")) or 0) > 0 then
		return Odds.fixed(Rolls.LuckySlash)
	end
	return Odds.capture(dice(), Rolls, RollMath, DataController:Get("Pity"))
end

local function join(...: { Odds.Board }): { Odds.Board }
	local all = {}
	for _, boards in { ... } do
		table.move(boards, 1, #boards, #all + 1, all)
	end
	return all
end

local function boardsOf(id: string): { Odds.Board }
	local product = Products.ById[id]
	local kind = product.Odds
	local extra = if product.Give then product.Give.Dice else nil
	local range = tonumber(DataController:Get("Range")) or 0
	local last = Zones.lastPlayableIndex()
	local unlocked = LaneMath.unlockedIndex(range, Zones.List, last)
	if kind == "Egg" then
		local egg = Products.Eggs[(product.Give :: Products.Give).Egg :: string]
		local species = OfferMath.species(egg, Animals.forZone(Zones.List[unlocked].Id))
		return join({ Odds.hatch(species) }, Odds.fixed(egg))
	elseif kind == "LuckySlash" then
		return Odds.fixed(Rolls.LuckySlash)
	elseif kind == "Dice" then
		return Odds.dice(dice(), extra or "Normal", Rolls, RollMath, DataController:Get("Pity"))
	elseif kind == "Berry" then
		local berry = Berries.ById[(product.Give :: Products.Give).Berry :: string]
		local lucky = (tonumber(DataController:Get("LuckySlash")) or 0) > 0
		return Odds.berry(dice(), berry, Berries.Mult, Rolls, RollMath, lucky, DataController:Get("Pity"))
	elseif kind == "Starter" then
		local lucky = Odds.fixed(Rolls.LuckySlash)
		lucky[1].Title, lucky[2].Title = "Odds.LuckyMutations", "Odds.LuckySizes"
		local die = Odds.dice(dice(), extra or "Normal", Rolls, RollMath, DataController:Get("Pity"))
		die[1].Title, die[2].Title = "Odds.DieMutations", "Odds.DieSizes"
		return join(lucky, die)
	elseif kind == "Ticket" then
		local zone = Zones.List[math.min(unlocked + 1, last)]
		return join({ Odds.species(Animals.forZone(zone.Id), Rolls, RollMath) }, nextCatch())
	elseif kind == "Recall" then
		local lost = workspace:GetAttribute("WeatherLost")
		local guest = if type(lost) == "string" and Animals.ById[lost] then lost else Weather.List[1].Guests[2].Id
		return join({ Odds.guest(guest, WeatherMath.drawChance(true, Weather :: any)) }, nextCatch())
	elseif kind == "QuestChests" then
		return Odds.egg(Quests.Eggs.Quest, Animals.forZone(Zones.List[unlocked].Id))
	end
	return nextCatch()
end

local function nameOf(row: Odds.Row): (string, string?)
	if row.Kind == "Mutation" then
		return Strings.get(if row.Id == "None" then "Odds.NoMutation" else `Mutation.{row.Id}`), nil
	elseif row.Kind == "Size" then
		return Strings.get(`Size.{row.Id}`), nil
	elseif row.Kind == "Animal" then
		return Strings.get(`Animal.{row.Id}`), Theme.Rarity[Animals.ById[row.Id].Rarity]
	end
	return Strings.get(row.Id), nil
end

local function line(
	parent: Instance,
	name: string,
	text: string,
	width: number,
	x: number,
	right: boolean,
	color: string?
)
	local label = UIKit.chunkyLabel({
		Name = name,
		Text = text,
		TextSize = UIKit.fitText(text, cfg.Text, 16, width),
		Color = color,
		XAlign = if right then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left,
		Size = UDim2.new(0, width, 1, 0),
		Parent = parent,
	})
	label.Position = UDim2.fromOffset(x, 0)
end

local function fill(id: string)
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local order = 0
	local function add(object: GuiObject)
		order += 1
		object.LayoutOrder = order
		object.Parent = list
	end
	local inner = cfg.Size.X - 32 - 22
	for _, board in boardsOf(id) do
		add(UIKit.SectionPill(Strings.get(board.Title)))
		local count = #board.Rows[1].Values
		local nameWidth = inner - count * cfg.Column - 24
		if board.Columns then
			local head = UIKit.frame(nil, "Columns", UDim2.fromOffset(inner, cfg.Row))
			for index, key in board.Columns do
				local x = 12 + nameWidth + (index - 1) * cfg.Column
				line(head, key, Strings.get(key), cfg.Column - 8, x, true, Theme.Colors.Energy)
			end
			add(head)
		end
		for index, row in board.Rows do
			local frame = UIKit.frame(nil, row.Id, UDim2.fromOffset(inner, cfg.Row), Theme.Colors.Ink)
			frame.BackgroundTransparency = if index % 2 == 1 then 0.55 else 0.8
			UIKit.corner(frame, 8)
			local name, color = nameOf(row)
			line(frame, "Name", name, nameWidth, 12, false, color)
			for column, value in row.Values do
				local x = 12 + nameWidth + (column - 1) * cfg.Column
				line(frame, `P{column}`, Odds.percent(value), cfg.Column - 8, x, true)
			end
			add(frame)
		end
	end
	local note = UIKit.label({
		Name = "Note",
		Text = Strings.get(if Products.ById[id].Odds == "Egg" then "Odds.RoundedEgg" else "Odds.Rounded"),
		TextSize = 18,
		Size = UDim2.fromOffset(inner, 48),
	})
	note.TextWrapped = true
	add(note)
	list.CanvasPosition = Vector2.zero
end

-- Ouvre les chances de cet achat
function OddsPanel.show(id: string)
	local opened = panel
	if not opened then
		local made = UIKit.Panel({
			Name = "Odds",
			Title = Strings.get("Odds.Title"),
			Icon = "Dice",
			Header = Theme.Headers.Odds,
			Size = cfg.Size,
			PhoneSize = cfg.PhoneSize,
			Order = 45, -- au-dessus des menus et des offres, sous les messages
			Blur = false,
			Over = true,
		})
		made.Window.BackgroundTransparency = 0 -- une fenêtre est déjà dessous : rien ne doit se lire au travers
		list = AnimalRow.list(made.Body, UDim2.fromScale(1, 1))
		panel = made
		opened = made
	end
	if opened then
		fill(id)
		opened:Open()
	end
end

-- Bouton « ODDS » d'un achat au hasard
function OddsPanel.button(id: string, width: number, height: number): UIKit.Button
	local button = UIKit.Button("equipped", Strings.get("Odds.Button"), width, height)
	button.Root.Name = "Odds"
	button.Face.Activated:Connect(function()
		OddsPanel.show(id)
	end)
	return button
end

return OddsPanel
