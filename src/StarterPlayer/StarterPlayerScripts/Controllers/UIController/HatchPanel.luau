--!strict
-- Tout ce qui est sorti d'un lot d'œufs de la boutique (doc 04 §4.2), après l'éclosion du plus beau : une vignette par
-- animal, du plus rentable au moins rentable, qui arrivent l'une après l'autre. Mesures : Theme.Hatch.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Animals = require(ReplicatedStorage.Config.Animals)
local Theme = require(ReplicatedStorage.Config.Theme)
local Strings = require(ReplicatedStorage.Shared.Strings)
local SoundController = require(script.Parent.Parent.SoundController)
local AnimalRow = require(script.Parent.AnimalRow)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Format = require(UI:WaitForChild("Format"))
local Preview = require(UI:WaitForChild("Preview"))
local UIKit = require(UI:WaitForChild("UIKit"))

local cfg = Theme.Hatch

local HatchPanel = {}

local NAME_MIN = 13 -- un texte trop long rétrécit jusque-là

local bought = ""
local hatched: { any } = {}
local list: ScrollingFrame
local title: TextLabel? = nil

local function line(parent: Instance, name: string, text: string, size: number, y: number): TextLabel
	local label = UIKit.chunkyLabel({
		Name = name,
		Text = text,
		TextSize = (UIKit.fitText(text, size, NAME_MIN, cfg.Tile.X - 14)),
		Size = UDim2.new(1, -14, 0, size + 6),
		Parent = parent,
	})
	label.Position = UDim2.fromOffset(7, y)
	label.ZIndex = 3
	return label
end

local function tile(egg: any): (Frame, UIScale)
	local animal = Animals.ById[egg.id]
	local root = UIKit.frame(nil, egg.uid, UDim2.fromOffset(cfg.Tile.X, cfg.Tile.Y))
	local card = UIKit.frame(root, "Card", UDim2.fromScale(1, 1), "#FFFFFF")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	UIKit.corner(card, Theme.Corner.Tile)
	UIKit.stroke(card, Theme.Outline, nil, true)
	UIKit.gradient(card, Theme.RarityCard[animal.Rarity])
	local spot = UIKit.frame(card, "Thumb", UDim2.fromOffset(cfg.Thumb, cfg.Thumb))
	spot.AnchorPoint = Vector2.new(0.5, 0)
	spot.Position = UDim2.new(0.5, 0, 0, 6)
	local mutation = if egg.mutation ~= "None" then egg.mutation else nil
	Preview.animalThumb(spot, egg.id, mutation, cfg.Thumb)

	-- Mutation et taille en haut, nom et revenu en bas
	local traits = {}
	if mutation then
		table.insert(traits, Strings.get(`Mutation.{mutation}`))
	end
	if egg.size ~= "Normal" then
		table.insert(traits, Strings.get(`Size.{egg.size}`))
	end
	if #traits > 0 then
		local label = line(card, "Traits", table.concat(traits, " "), cfg.DetailSize, 4)
		label.TextColor3 = UIKit.hex(if mutation then Theme.Mutation[mutation][1] else Theme.Size[egg.size])
	end
	local bottom = cfg.Tile.Y - cfg.DetailSize - 12
	-- Deux lignes pour un nom long : la seconde garde sa place, la première monte
	local name, nameSize, _, lines =
		UIKit.fitName(Strings.get(`Animal.{egg.id}`), cfg.NameSize, NAME_MIN, cfg.Tile.X - 14)
	local label = line(card, "Name", name, nameSize, bottom - nameSize * lines - 2)
	label.Size = UDim2.new(1, -14, 0, nameSize * lines + 6)
	line(card, "Income", Format.perSecond(egg.income), cfg.DetailSize, bottom).TextColor3 = UIKit.hex(Theme.Colors.Cash)
	local scale = Instance.new("UIScale")
	scale.Scale = 0
	scale.Parent = card
	return root, scale
end

local function refresh()
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	if title then
		title.Text = Strings.upper(Strings.get(`Product.{bought}`))
	end
	local scales: { UIScale } = {}
	-- Un petit lot tient en une ligne : plus grand, au milieu du panneau
	local few = #hatched <= cfg.Few.Count
	local columns = if few then #hatched else cfg.Columns
	local wide = columns * cfg.Tile.X + (columns - 1) * cfg.Gap
	local row: Frame? = nil
	for index, egg in hatched do
		local column = (index - 1) % columns
		if column == 0 then
			local band =
				UIKit.frame(nil, `Row{index}`, UDim2.new(1, 0, 0, if few then cfg.Few.Height else cfg.Tile.Y + 6))
			band.LayoutOrder = index
			band.Parent = list
			local made = UIKit.frame(band, "Tiles", UDim2.fromOffset(wide, cfg.Tile.Y))
			made.AnchorPoint = Vector2.new(0.5, 0.5)
			made.Position = UDim2.fromScale(0.5, 0.5)
			if few then
				local bigger = Instance.new("UIScale")
				bigger.Scale = cfg.Few.Scale
				bigger.Parent = made
			end
			row = made
		end
		local card, scale = tile(egg)
		card.Position = UDim2.fromOffset(column * (cfg.Tile.X + cfg.Gap), 0)
		card.Parent = row
		table.insert(scales, scale)
	end
	list.CanvasPosition = Vector2.zero
	for index, scale in scales do
		task.delay(Theme.Motion.Open + (index - 1) * cfg.Every, function()
			if scale.Parent then
				UIKit.tween(scale, Theme.Motion.Open, { Scale = 1 }, Enum.EasingStyle.Back)
				SoundController:Play("egg_pop", nil, 1 + index * 0.04)
			end
		end)
	end
end

function HatchPanel.build(_ui: any): { Panel: UIKit.Panel }
	local panel = UIKit.Panel({
		Name = "Hatch",
		Title = "",
		Icon = "Egg",
		Header = Theme.Headers.Shop,
		Size = cfg.Size,
		PhoneSize = cfg.PhoneSize,
	})
	list = AnimalRow.list(panel.Body, UDim2.fromScale(1, 1))
	title = panel.Title
	panel.OnOpen = refresh
	return { Panel = panel }
end

-- À appeler avant d'ouvrir l'écran « Hatch ». `id` : produit acheté ; `eggs` : ce que le serveur a donné
-- (EggService.EggGift), déjà trié
function HatchPanel.set(id: string, eggs: { any })
	bought, hatched = id, eggs
end

return HatchPanel
