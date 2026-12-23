--!strict
-- Page « Quête de Noël » du menu du Père Noël (doc 13 §5) : les six animaux des cadeaux en 3D, en silhouette tant qu'ils
-- ne sont pas trouvés, puis les six récompenses. Posée par UIController/Quests à la place des quêtes du jour.
-- Mesures : Theme.SeasonQuest.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Animals = require(ReplicatedStorage.Config.Animals)
local Gifts = require(ReplicatedStorage.Config.Gifts)
local SeasonQuest = require(ReplicatedStorage.Config.SeasonQuest)
local Sleigh = require(ReplicatedStorage.Config.Sleigh)
local Theme = require(ReplicatedStorage.Config.Theme)
local GiftMath = require(ReplicatedStorage.Shared.GiftMath)
local SeasonModels = require(ReplicatedStorage.Shared.SeasonModels)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.Parent.DataController)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Icons = require(UI:WaitForChild("Icons"))
local Preview = require(UI:WaitForChild("Preview"))
local UIKit = require(UI:WaitForChild("UIKit"))

export type Page = {
	Root: Frame,
	Refresh: () -> (),
}

local Page = {}

local TOTAL = #Gifts.Animals

-- Où en est ce joueur : animaux trouvés, nombre, récompenses prises, récompense à prendre
function Page.state(): ({ [string]: boolean }, number, number, number?)
	local season = DataController:Get("Season")
	if type(season) ~= "table" or season.Id ~= Gifts.Season then
		return {}, 0, 0, nil
	end
	local found = season.Found
	return found,
		GiftMath.found(found, Gifts.Animals),
		season.Claimed,
		GiftMath.claimable(found, season.Claimed, Gifts.Animals, #SeasonQuest.Steps)
end

-- Ce que donne une récompense, en un mot
function Page.describe(step: SeasonQuest.Step): string
	if step.Candy then
		return Strings.get("Chest.Candy", { n = step.Candy })
	elseif step.LuckySlash then
		return Strings.get("Chest.LuckySlash", { n = step.LuckySlash })
	elseif step.Berry then
		return Strings.get(`Berry.{step.Berry}`)
	end
	return Strings.get(`Trail.{step.Trail}`)
end

local function picture(parent: Instance, step: SeasonQuest.Step, size: number)
	if step.Berry then
		Preview.berry(parent, step.Berry, size)
	elseif step.Trail then
		-- La traînée sème des cadeaux : on en montre un
		local gift = SeasonModels.build(Sleigh.Folder, "GiftStar", 6)
		if gift then
			Preview.model(parent, gift, size)
		end
	else
		Icons.build(if step.Candy then "Candy" else "Clover", size).Parent = parent
	end
end

-- `claim` : le joueur prend sa récompense ; rend la main quand le serveur a répondu
function Page.build(parent: Instance, width: number, height: number, claim: (button: GuiObject) -> ()): Page
	local cfg = if UIKit.isPhone() then Theme.SeasonQuest.Phone else Theme.SeasonQuest.Full
	local colors = Theme.SeasonQuest
	local root = UIKit.frame(parent, "SeasonQuest", UDim2.fromOffset(width, height))

	------------------------------------------------------------------------------------------------
	-- Les six animaux

	local cardWidth = (width - cfg.Gap * (cfg.Columns - 1)) / cfg.Columns
	local cards: { (found: boolean, late: boolean) -> () } = {}
	for index, entry in Gifts.Animals do
		local animal = Animals.ById[entry.Id]
		local column, row = (index - 1) % cfg.Columns, (index - 1) // cfg.Columns
		local card = UIKit.frame(root, entry.Id, UDim2.fromOffset(cardWidth, cfg.Card))
		card.Position = UDim2.fromOffset(column * (cardWidth + cfg.Gap), row * (cfg.Card + cfg.Gap))
		local dark = UIKit.Well(card, "Dark", cardWidth, cfg.Card, true)
		local lit = UIKit.Plate(card, "Lit", cardWidth, cfg.Card, colors.Cards[(column + row) % 2 + 1])
		lit.ClipsDescendants = true
		UIKit.burst(lit, cfg.Card * 1.7, 0.45, 0.5)

		local holder = UIKit.frame(card, "Animal", UDim2.fromOffset(cfg.Animal, cfg.Animal))
		holder.AnchorPoint = Vector2.new(0.5, 1)
		holder.Position = UDim2.new(0.5, 0, 1, -(cfg.Name + 14))
		holder.ZIndex = 3
		local tag = UIKit.RarityTag(animal.Rarity, cfg.Tag)
		tag.Position = UDim2.fromOffset(12, 6)
		tag.Size = UDim2.new(1, -24, 0, cfg.Tag + 6)
		tag.TextXAlignment = Enum.TextXAlignment.Left
		tag.ZIndex = 4
		tag.Parent = card
		local name = UIKit.chunkyLabel({
			Name = "Name",
			TextSize = cfg.Name,
			Size = UDim2.new(1, -16, 0, cfg.Name + 8),
			Parent = card,
		})
		name.AnchorPoint = Vector2.new(0, 1)
		name.Position = UDim2.new(0, 8, 1, -8)
		name.ZIndex = 4
		local check = UIKit.checkMark(card, cfg.Check)
		check.AnchorPoint = Vector2.new(1, 0)
		check.Position = UDim2.new(1, -8, 0, 8)
		check.ZIndex = 5

		local shown = ""
		local view: Preview.View? = nil
		cards[index] = function(found: boolean, late: boolean)
			local state = if found then "found" elseif late then "late" else "hidden"
			if state == shown then
				return
			end
			shown = state
			dark.Visible = not found
			lit.Visible = found
			check.Visible = found
			if view then
				view:Destroy()
			end
			view = Preview.animalThumb(holder, entry.Id, nil, cfg.Animal, not found)
			if view and late then
				view.Frame.ImageTransparency = 0.55
			end
			local text = if found
				then Strings.get(`Animal.{entry.Id}`)
				else Strings.get(if late then "Season.Late" else "Index.Unknown")
			name.Text = text
			name.TextColor3 = UIKit.hex(if late then Theme.Colors.Energy else Theme.Colors.WarmWhite)
			name.TextSize = UIKit.fitText(text, cfg.Name, 15, cardWidth - 20)
		end
	end

	------------------------------------------------------------------------------------------------
	-- La barre et les six récompenses

	local top = 2 * cfg.Card + 2 * cfg.Gap
	local bar = UIKit.ProgressBar(width - 6, cfg.Bar, colors.Bar)
	bar.Root.Position = UDim2.fromOffset(3, top)
	bar.Root.Parent = root
	local tileTop = top + cfg.Bar + cfg.Gap
	local tileHeight = height - tileTop - 4
	local steps = SeasonQuest.Steps
	local tileWidth = (width - cfg.StepGap * (#steps - 1)) / #steps
	local busy = false
	local tiles: { (state: string) -> () } = {}
	for index, step in steps do
		local tile = UIKit.frame(root, `Step{index}`, UDim2.fromOffset(tileWidth, tileHeight))
		tile.Position = UDim2.fromOffset((index - 1) * (tileWidth + cfg.StepGap), tileTop)
		local dark = UIKit.Well(tile, "Dark", tileWidth, tileHeight, true)
		local gold = UIKit.Plate(tile, "Ready", tileWidth, tileHeight, colors.Ready)
		local holder = UIKit.frame(tile, "Icon", UDim2.fromOffset(cfg.Icon, cfg.Icon))
		holder.AnchorPoint = Vector2.new(0.5, 0)
		holder.Position = UDim2.new(0.5, 0, 0, 8)
		holder.ZIndex = 3
		local pop = Instance.new("UIScale")
		pop.Parent = holder
		picture(holder, step, cfg.Icon)
		local number = UIKit.label({
			Name = "Number",
			Text = tostring(index),
			TextSize = cfg.Tag + 2,
			Color = Theme.Colors.Energy,
			Size = UDim2.fromOffset(30, cfg.Tag + 6),
			Parent = tile,
		})
		number.Position = UDim2.fromOffset(6, 4)
		number.ZIndex = 4
		local text = Page.describe(step)
		local label = UIKit.chunkyLabel({
			Name = "Label",
			Text = text,
			TextSize = UIKit.fitText(text, cfg.Label, 12, tileWidth - 14),
			Size = UDim2.new(1, -8, 0, cfg.Label + 8),
			Parent = tile,
		})
		label.AnchorPoint = Vector2.new(0, 1)
		label.Position = UDim2.new(0, 4, 1, -8)
		label.ZIndex = 4
		local check = UIKit.checkMark(tile, cfg.Check)
		check.AnchorPoint = Vector2.new(1, 0)
		check.Position = UDim2.new(1, -6, 0, 6)
		check.ZIndex = 5
		local button = UIKit.Button("buy", Strings.get("Season.Take"), tileWidth - 16, cfg.Button)
		button.Root.Name = "Take"
		button.Root.AnchorPoint = Vector2.new(0.5, 1)
		button.Root.Position = UDim2.new(0.5, 0, 1, -6)
		button.Root.ZIndex = 5
		button.Root.Parent = tile
		button.Face.Activated:Connect(function()
			if not busy then
				busy = true
				claim(button.Root)
				busy = false
			end
		end)
		local beat = TweenService:Create(
			pop,
			TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Scale = 1.12 }
		)
		local shown = ""
		tiles[index] = function(state: string)
			if state == shown then
				return
			end
			shown = state
			local ready = state == "ready"
			dark.Visible = not ready
			gold.Visible = ready
			button.Root.Visible = ready
			label.Visible = not ready
			check.Visible = state == "taken"
			if ready then
				beat:Play()
			else
				beat:Cancel()
				pop.Scale = 1
			end
		end
	end

	local function refresh()
		local found, count, claimed, ready = Page.state()
		local stage = tonumber(workspace:GetAttribute("SeasonStage")) or 1
		for index, entry in Gifts.Animals do
			local has = found[entry.Id] == true
			cards[index](has, not has and entry.Stage > stage)
		end
		bar:Set(count, TOTAL, Strings.get("Season.Found", { n = count, max = TOTAL }))
		for index in steps do
			tiles[index](if index <= claimed then "taken" elseif index == ready then "ready" else "next")
		end
	end

	return { Root = root, Refresh = refresh }
end

return Page
