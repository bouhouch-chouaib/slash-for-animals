--!strict
-- Index (doc 04 §4.3, doc 02 §13) : colonne des biomes avec leur pourcentage, grille 4×2 des
-- animaux du biome (silhouette noire « ??? » tant que l'espèce n'est pas capturée, fond à la
-- couleur de la rareté), fiche de l'animal choisi à droite, total « Débloqués : 3/24 » en bas.
-- La récompense de biome (traînée) n'est pas dans la V0.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Animals = require(ReplicatedStorage.Config.Animals)
local Biomes = require(ReplicatedStorage.Config.Biomes)
local Theme = require(ReplicatedStorage.Config.Theme)
local Zones = require(ReplicatedStorage.Config.Zones)
local ShopMath = require(ReplicatedStorage.Shared.ShopMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.Parent.DataController)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))
local Format = require(UI:WaitForChild("Format"))
local Icons = require(UI:WaitForChild("Icons"))
local Preview = require(UI:WaitForChild("Preview"))

local PANEL = Vector2.new(1240, 640)
local LEFT = 230 -- colonne des biomes
local RIGHT = 290 -- fiche de l'animal
local GUTTER = 16
local COLUMNS = 4
local TILE = Vector2.new(150, 200)
local TILE_GAP = 12
local BIOME_TILE = 150
local TOP_HEIGHT = 2 * TILE.Y + TILE_GAP -- hauteur de la grille

type BiomeTile = { Zone: Zones.Zone, Stroke: UIStroke, Percent: TextLabel }

local IndexScreen = {}

function IndexScreen.build(_ui: any): { Panel: UIKit.Panel }
	local panel = UIKit.Panel({
		Name = "Index",
		Title = Strings.get("Index.Title"),
		Header = Theme.Headers.Index,
		Size = PANEL,
	})
	local body = panel.Body
	local gridWidth = COLUMNS * TILE.X + (COLUMNS - 1) * TILE_GAP

	local zones: { Zones.Zone } = {}
	local allSpecies = {}
	for _, zone in Zones.List do
		if zone.V0 then
			table.insert(zones, zone)
			for _, animal in Animals.ByZone[zone.Id] or {} do
				table.insert(allSpecies, animal)
			end
		end
	end

	local selectedZone = zones[1]
	local selectedAnimal: Animals.Animal? = nil
	local views: { Preview.View } = {}
	local sheetView: Preview.View? = nil
	local biomeTiles: { BiomeTile } = {}
	local refresh: () -> ()

	local function index(): { [string]: boolean }
		return DataController:Get("Index") or {}
	end

	----------------------------------------------------------------------------------------------
	-- Colonne des biomes

	local biomeList = Instance.new("ScrollingFrame")
	biomeList.Name = "Biomes"
	biomeList.Size = UDim2.fromOffset(LEFT, TOP_HEIGHT + 44)
	biomeList.BackgroundTransparency = 1
	biomeList.BorderSizePixel = 0
	biomeList.ScrollingDirection = Enum.ScrollingDirection.Y
	biomeList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	biomeList.CanvasSize = UDim2.new()
	biomeList.ScrollBarThickness = 8
	biomeList.ScrollBarImageColor3 = UIKit.hex(Theme.Colors.WarmWhite)
	biomeList.ScrollBarImageTransparency = 0.3
	biomeList.Parent = body
	local biomePadding = Instance.new("UIPadding")
	biomePadding.PaddingTop = UDim.new(0, 4)
	biomePadding.PaddingLeft = UDim.new(0, 4)
	biomePadding.PaddingBottom = UDim.new(0, 4)
	biomePadding.Parent = biomeList
	local biomeLayout = Instance.new("UIListLayout")
	biomeLayout.Padding = UDim.new(0, 10)
	biomeLayout.SortOrder = Enum.SortOrder.LayoutOrder
	biomeLayout.Parent = biomeList

	for order, zone in zones do
		local biome = Biomes.ById[zone.Id]
		local tile = Instance.new("TextButton")
		tile.Name = zone.Id
		tile.Text = ""
		tile.AutoButtonColor = false
		tile.BorderSizePixel = 0
		tile.Size = UDim2.fromOffset(LEFT - 20, BIOME_TILE)
		tile.BackgroundColor3 = Color3.new(1, 1, 1)
		tile.LayoutOrder = order
		UIKit.corner(tile, Theme.Corner.Panel)
		local stroke = UIKit.stroke(tile, 3, nil, true)
		UIKit.gradient(tile, { biome.Ground[1], biome.Ground[2] })

		local name = UIKit.label({
			Name = "Name",
			Text = Strings.get(`Zone.{zone.Id}`),
			TextSize = 24,
			Size = UDim2.new(1, 0, 0, 30),
			Parent = tile,
		})
		name.Position = UDim2.fromOffset(0, 8)

		-- Mini-diorama provisoire : un bloc de falaise coiffé d'herbe
		local block = UIKit.frame(tile, "Block", UDim2.fromOffset(74, 50), biome.Wall)
		block.AnchorPoint = Vector2.new(0.5, 0)
		block.Position = UDim2.new(0.5, 0, 0, 52)
		UIKit.corner(block, 6)
		UIKit.stroke(block, 2, nil, true)
		local cap = UIKit.frame(tile, "Grass", UDim2.fromOffset(86, 20), biome.Grass)
		cap.AnchorPoint = Vector2.new(0.5, 0)
		cap.Position = UDim2.new(0.5, 0, 0, 42)
		UIKit.corner(cap, 6)
		UIKit.stroke(cap, 2, nil, true)

		local percent = UIKit.label({
			Name = "Percent",
			TextSize = 20,
			Size = UDim2.new(1, 0, 0, 26),
			Parent = tile,
		})
		percent.Position = UDim2.new(0, 0, 1, -32)

		local scale = Instance.new("UIScale")
		scale.Parent = tile
		tile.Activated:Connect(function()
			UIKit.playSound("ui_click")
			UIKit.pulse(scale, 1.06)
			selectedZone = zone
			selectedAnimal = nil
			refresh()
		end)
		tile.Parent = biomeList
		table.insert(biomeTiles, { Zone = zone, Stroke = stroke, Percent = percent })
	end

	----------------------------------------------------------------------------------------------
	-- Grille du biome et sa barre

	local grid = UIKit.frame(body, "Grid", UDim2.fromOffset(gridWidth, TOP_HEIGHT))
	grid.Position = UDim2.fromOffset(LEFT + GUTTER, 4)
	local biomeBar = UIKit.ProgressBar(gridWidth, 30, Theme.Colors.Cash)
	biomeBar.Root.Name = "BiomeBar"
	biomeBar.Root.Position = UDim2.fromOffset(LEFT + GUTTER, TOP_HEIGHT + 16)
	biomeBar.Root.Parent = body

	----------------------------------------------------------------------------------------------
	-- Fiche de l'animal choisi

	local sheetX = LEFT + GUTTER + gridWidth + GUTTER
	local sheet = UIKit.frame(body, "Sheet", UDim2.fromOffset(RIGHT, 300))
	sheet.Position = UDim2.fromOffset(sheetX, 4)
	local facts = UIKit.frame(body, "Facts", UDim2.fromOffset(RIGHT, TOP_HEIGHT + 46 - 312), Theme.Colors.Ink)
	facts.Position = UDim2.fromOffset(sheetX, 316)
	facts.BackgroundTransparency = 0.45
	UIKit.corner(facts, Theme.Corner.Button)
	UIKit.stroke(facts, 2, nil, true)
	local factA = UIKit.label({ Name = "Line1", TextSize = 22, Size = UDim2.new(1, -16, 0, 30), Parent = facts })
	factA.Position = UDim2.fromOffset(8, 22)
	local factB = UIKit.label({ Name = "Line2", TextSize = 22, Size = UDim2.new(1, -16, 0, 30), Parent = facts })
	factB.Position = UDim2.fromOffset(8, 62)

	----------------------------------------------------------------------------------------------
	-- Total en bas

	local totalY = TOP_HEIGHT + 62
	local book = Icons.build("Index", 44)
	book.Position = UDim2.fromOffset(4, totalY)
	book.Parent = body
	local totalBar = UIKit.ProgressBar(PANEL.X - 32 - 60, 40, Theme.Headers.Index)
	totalBar.Root.Name = "TotalBar"
	totalBar.Root.Position = UDim2.fromOffset(58, totalY + 2)
	totalBar.Root.Parent = body

	----------------------------------------------------------------------------------------------

	local function clearViews()
		for _, view in views do
			view:Destroy()
		end
		table.clear(views)
		if sheetView then
			sheetView:Destroy()
			sheetView = nil
		end
	end

	local function showSheet(animal: Animals.Animal, known: boolean)
		sheet:ClearAllChildren()
		if sheetView then
			sheetView:Destroy()
			sheetView = nil
		end
		local card = UIKit.Card(animal.Rarity, RIGHT, 300)
		card.CanTilt = function()
			return false
		end
		card.Name.Text = if known then Strings.get(`Animal.{animal.Id}`) else Strings.get("Index.Unknown")
		local stage = UIKit.frame(card.Face, "Stage", UDim2.new(1, -40, 0, 210))
		stage.Position = UDim2.fromOffset(20, 76)
		UIKit.spot(stage)
		local view = Preview.animal(stage, animal.Id, nil, not known)
		view:SetSpinning(panel.IsOpen)
		sheetView = view
		card.Root.Parent = sheet

		local zoneName = Strings.get(`Zone.{animal.Zone}`)
		factA.Text = Strings.get("Index.FoundIn", { zone = zoneName })
		if known then
			factB.Text = Format.perSecond(animal.Income)
			factB.TextColor3 = UIKit.hex(Theme.Colors.Cash)
		else
			factB.Text = Strings.get("Index.NotCaught")
			factB.TextColor3 = UIKit.hex(Theme.Colors.WarmWhite)
		end
	end

	refresh = function()
		clearViews()
		grid:ClearAllChildren()
		local caught = index()
		local species = Animals.ByZone[selectedZone.Id] or {}

		for _, biomeTile in biomeTiles do
			local have, total = ShopMath.indexProgress(caught, Animals.ByZone[biomeTile.Zone.Id] or {})
			biomeTile.Percent.Text = Strings.get("Index.Percent", { n = ShopMath.percent(have, total) })
			local chosen = biomeTile.Zone == selectedZone
			biomeTile.Stroke.Color = UIKit.hex(if chosen then Theme.Colors.WarmWhite else Theme.Colors.Ink)
			biomeTile.Stroke.Thickness = if chosen then 5 else 3
		end

		local chosenAnimal = selectedAnimal or species[1]
		for position, animal in species do
			local known = caught[animal.Id] == true
			local column = (position - 1) % COLUMNS
			local line = math.floor((position - 1) / COLUMNS)
			local card = UIKit.Card(animal.Rarity, TILE.X, TILE.Y)
			card.Root.Name = animal.Id
			card.Root.Position = UDim2.fromOffset(column * (TILE.X + TILE_GAP), line * (TILE.Y + TILE_GAP))
			card.CanTilt = function()
				return false
			end
			card.Name.TextSize = 20
			card.Name.Text = if known then Strings.get(`Animal.{animal.Id}`) else Strings.get("Index.Unknown")
			card:SetSelected(animal == chosenAnimal)
			local stage = UIKit.frame(card.Face, "Stage", UDim2.new(1, -24, 0, 120))
			stage.Position = UDim2.fromOffset(12, 70)
			UIKit.spot(stage)
			table.insert(views, Preview.animal(stage, animal.Id, nil, not known))

			local hit = Instance.new("TextButton")
			hit.Name = "Select"
			hit.Text = ""
			hit.BackgroundTransparency = 1
			hit.Size = UDim2.fromScale(1, 1)
			hit.ZIndex = 5
			hit.Parent = card.Face
			hit.Activated:Connect(function()
				UIKit.playSound("ui_click")
				selectedAnimal = animal
				refresh()
			end)
			card.Root.Parent = grid
		end

		if chosenAnimal then
			showSheet(chosenAnimal, caught[chosenAnimal.Id] == true)
		end

		local have, total = ShopMath.indexProgress(caught, species)
		biomeBar:Set(have, total, Strings.get("Format.Fraction", { a = have, b = total }))
		local allHave, allTotal = ShopMath.indexProgress(caught, allSpecies)
		totalBar:Set(allHave, allTotal, Strings.get("Index.Unlocked", { a = allHave, b = allTotal }))
	end

	panel.OnOpen = refresh
	panel.OnClose = function()
		if sheetView then
			sheetView:SetSpinning(false)
		end
	end
	DataController.Changed:Connect(function(key: string)
		if panel.IsOpen and key == "Index" then
			refresh()
		end
	end)

	return { Panel = panel }
end

return IndexScreen
