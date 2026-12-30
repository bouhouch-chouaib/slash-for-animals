--!strict
-- Index (doc 04 §4.3, doc 02 §13), disposition choisie par Chouaib le 15 déc. Une seule liste qui défile, une rangée
-- par biome : sa carte (mini-décor, pourcentage), ses animaux en grille (silhouette noire « ??? » tant que l'espèce
-- n'est pas capturée), sa barre « 3/8 » avec la traînée à gagner au bout. Dessous, le total. À droite, la fiche de
-- l'animal choisi et la récompense du biome choisi : une traînée qu'on équipe ici une fois gagnée (TrailService).
-- Après les biomes, trois catégories sans traînée à gagner : Météo, les animaux de tous les événements, Mystère, et
-- Exclusif, ceux des œufs de la boutique. Puis Noël, les six des cadeaux du traîneau, avec la traînée du Père Noël.
-- Enfin Nouvel An, les animaux du boss. Payants ou de passage, les animaux de ces trois dernières ne comptent pas dans le total.
-- Seules les rangées proches de ce qu'on voit existent : plus de cent aperçus 3D à la fois figeraient un téléphone.
-- Mesures : Theme.Index.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Animals = require(ReplicatedStorage.Config.Animals)
local Biomes = require(ReplicatedStorage.Config.Biomes)
local Boss = require(ReplicatedStorage.Config.Boss)
local Gifts = require(ReplicatedStorage.Config.Gifts)
local Mystery = require(ReplicatedStorage.Config.Mystery)
local Products = require(ReplicatedStorage.Config.Products)
local Season = require(ReplicatedStorage.Config.Season)
local Theme = require(ReplicatedStorage.Config.Theme)
local Trails = require(ReplicatedStorage.Config.Trails)
local Weather = require(ReplicatedStorage.Config.Weather)
local Zones = require(ReplicatedStorage.Config.Zones)
local BossMath = require(ReplicatedStorage.Shared.BossMath)
local ShopMath = require(ReplicatedStorage.Shared.ShopMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.Parent.DataController)
local Actions = require(script.Parent.Actions)
local SleighCard = require(script.Parent.SleighCard)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))
local Format = require(UI:WaitForChild("Format"))
local Icons = require(UI:WaitForChild("Icons"))
local MysteryMark = require(UI:WaitForChild("MysteryMark"))
local Preview = require(UI:WaitForChild("Preview"))

local SCROLL_BAR = 8
local EXCLUSIVE = "Exclusive" -- rareté des animaux de la boutique
local CHRISTMAS = Gifts.Season -- les animaux des cadeaux, et leur traînée
local NEW_YEAR = "NewYear" -- les animaux du boss
local BORDER = 4 -- place des contours dans la liste, qui les rognerait
local NEAR = 0.6 -- une rangée existe jusqu'à cette distance du cadre, en part de sa hauteur

type TileView = { Animal: Animals.Animal, Stroke: UIStroke }
type Row = {
	Zone: Zones.Zone?, -- nil : catégorie Météo, Mystère, Exclusif, Noël ou Nouvel An
	Trail: string?, -- traînée à gagner
	Id: string,
	Title: string,
	Species: { Animals.Animal },
	Root: Frame, -- garde la place de la rangée, même vide
	Content: Frame?,
	Stroke: UIStroke?, -- contour de la carte du biome
	Tiles: { TileView },
	Views: { Preview.View },
}

local IndexScreen = {}

-- Comment avoir un animal du boss ; le premier si aucun n'est choisi
local function bossHint(id: string): string
	local pet = Boss.Pets[1]
	for _, other in Boss.Pets do
		if other.Id == id then
			pet = other
		end
	end
	local best = 0
	for _, chance in pet.Chances do
		best = math.max(best, chance)
	end
	local chance = math.round(best * 100)
	return if pet.Wins
		then Strings.get("Index.NewYearHint", { chance = chance, n = pet.Wins })
		else Strings.get("Index.NewYearEggHint", { chance = chance })
end

-- Le vrai œuf de la boutique, ou celui du boss ; l'icône d'œuf si son modèle manque
local function eggPicture(size: number, id: string): GuiObject
	local spot = UIKit.frame(nil, "Egg", UDim2.fromOffset(size, size))
	if not Preview.egg(spot, if id == NEW_YEAR then Boss.EggLook else Products.Eggs.Blade.Look, size) then
		Icons.build("Egg", size).Parent = spot
	end
	return spot
end

-- Texte en relief d'une ligne, qui rétrécit pour tenir dans `width`
local function fitted(parent: Instance, name: string, text: string, size: number, width: number, y: number): TextLabel
	local label = UIKit.chunkyLabel({
		Name = name,
		Text = text,
		TextSize = UIKit.fitText(text, size, Theme.Index.MinText, width),
		Size = UDim2.new(1, 0, 0, math.ceil(size * 1.15)),
		Parent = parent,
	})
	label.Position = UDim2.fromOffset(0, y)
	label.ZIndex = 4
	return label
end

-- Nom d'une rareté à sa couleur : dégradé clair, ou le reflet qui défile des plus rares
local function rarityLabel(parent: Instance, rarity: string, size: number, width: number, y: number): TextLabel
	local label = fitted(parent, "Rarity", Strings.get(`Rarity.{rarity}`), size, width, y)
	label.TextColor3 = Color3.new(1, 1, 1)
	local front = label:FindFirstChild("Front") :: TextLabel
	if Theme.RarityShine[rarity] then
		UIKit.shine(front, rarity)
	else
		UIKit.gradient(front, Theme.RarityName[rarity] or Theme.RarityName.Common)
	end
	return label
end

local function animalName(animal: Animals.Animal, known: boolean): string
	if known then
		return Strings.get(`Animal.{animal.Id}`)
	end
	return Strings.get(if animal.Event == Mystery.Id then "Mystery.Unknown" else "Index.Unknown")
end

-- Repeint une surface brillante (UIKit.Tile, UIKit.Plate) avec un dégradé haut → bas, tenons plus discrets : sur une
-- petite tuile, ils gêneraient la lecture de l'animal
-- Quand vient cet animal de la météo. Pendant une saison (Config/Season), seuls ceux de son calendrier passent
local function weatherHint(id: string): string
	local season = Season.ById[workspace:GetAttribute("Season") or ""]
	if not season or not season.Weather or workspace:GetAttribute("SeasonRunning") ~= true then
		return Strings.get("Weather.IndexHint", { n = math.floor(Weather.Cycle * #Weather.List / 60) })
	end
	local next = Weather.ById[workspace:GetAttribute("WeatherNext") or ""]
	for _, guest in if next then next.Guests else {} do
		if guest.Id == id then
			local cycle = tonumber(workspace:GetAttribute("WeatherCycle")) or Weather.Cycle
			return Strings.get("Weather.IndexHint", { n = math.floor(cycle / 60) })
		end
	end
	return Strings.get("Weather.IndexAway")
end

local function repaint(face: Instance, hues: { string })
	local paint = face:FindFirstChildOfClass("UIGradient")
	if paint then
		paint.Color = ColorSequence.new(UIKit.hex(hues[1]), UIKit.hex(hues[2]))
	end
	local studs = face:FindFirstChild("Studs", true)
	if studs and studs:IsA("ImageLabel") then
		studs.ImageTransparency = Theme.Index.Studs
	end
end

local function highlight(stroke: UIStroke, on: boolean)
	stroke.Color = UIKit.hex(if on then Theme.Colors.WarmWhite else Theme.Colors.Ink)
	stroke.Thickness = if on then Theme.Outline + 2 else Theme.Outline
end

function IndexScreen.build(_ui: any): { Panel: UIKit.Panel }
	local cfg = Theme.Index
	local phone = UIKit.isPhone()
	local look = if phone then cfg.Phone else cfg.Full
	local panel = UIKit.Panel({
		Name = "Index",
		Title = Strings.get("Index.Title"),
		Icon = "Index",
		Badge = look.Badge,
		Header = Theme.Headers.Index,
		Size = cfg.Full.Size,
		PhoneSize = cfg.Phone.Size,
		Look = if phone then nil else Theme.TallPanel,
	})
	local body = panel.Body
	local header = if phone then Theme.Panel.Header else Theme.TallPanel.Header
	local width = look.Size.X - 32
	local height = look.Size.Y - header - Theme.Outline - 32

	-- Biomes qui ont des animaux à eux, dans l'ordre du couloir
	local rows: { Row } = {}
	local allSpecies = {}
	for _, zone in Zones.List do
		local species = Animals.ByZone[zone.Id]
		if species then
			table.move(species, 1, #species, #allSpecies + 1, allSpecies)
			table.insert(rows, {
				Zone = zone,
				Trail = zone.Id,
				Id = zone.Id,
				Title = Strings.get(`Zone.{zone.Id}`),
				Species = species,
				Root = UIKit.frame(nil, zone.Id, UDim2.new()),
				Content = nil,
				Stroke = nil,
				Tiles = {},
				Views = {},
			})
		end
	end
	-- Animaux de passage, sans biome. `id` : la rareté de la catégorie, ou la saison
	local function category(id: string, guests: { { Id: string } }, apart: boolean?)
		local species = {}
		for _, guest in guests do
			table.insert(species, Animals.ById[guest.Id])
			if not apart then
				table.insert(allSpecies, Animals.ById[guest.Id])
			end
		end
		table.insert(rows, {
			Zone = nil,
			Trail = if id == CHRISTMAS then id else nil,
			Id = id,
			Title = Strings.get(if id == CHRISTMAS or id == NEW_YEAR then `Index.{id}` else `Rarity.{id}`),
			Species = species,
			Root = UIKit.frame(nil, id, UDim2.new()),
			Content = nil,
			Stroke = nil,
			Tiles = {},
			Views = {},
		})
	end
	local weatherGuests = {}
	for _, event in Weather.List do
		table.move(event.Guests, 1, #event.Guests, #weatherGuests + 1, weatherGuests)
	end
	category("Weather", weatherGuests)
	category(Mystery.Id, Mystery.List)
	local hatched = {}
	for _, egg in Products.Eggs do
		-- Un œuf de mutation n'a pas d'animaux à lui : il prend ceux des biomes, déjà dans leurs rangées
		local own = egg.Animals or {}
		table.move(own, 1, #own, #hatched + 1, hatched)
	end
	category(EXCLUSIVE, hatched, true)
	category(CHRISTMAS, Gifts.Animals, true)
	category(NEW_YEAR, Boss.Pets, true)
	-- Surprise : cette rangée, la dernière, n'arrive qu'avec l'event (refresh)
	local secret: Row? = table.remove(rows)

	local selectedRow = rows[1]
	local selectedAnimal = selectedRow.Species[1]
	local sheetView: Preview.View? = nil
	local pending: { () -> () } = {} -- aperçus à monter, quelques-uns par image
	local building: RBXScriptConnection? = nil

	local function caught(): { [string]: boolean }
		return DataController:Get("Index") or {}
	end

	----------------------------------------------------------------------------------------------
	-- Cadres

	local leftWidth = width - look.Right - look.Gap
	local listHeight = height - look.Total - Theme.GlossBar.Lip - look.Gap
	local left = UIKit.Well(body, "Biomes", leftWidth, listHeight)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "List"
	scroll.Position = UDim2.fromOffset(cfg.Pad - BORDER, Theme.Well.Line + 1)
	scroll.Size = UDim2.fromOffset(leftWidth - cfg.Pad - Theme.Well.Line, listHeight - (Theme.Well.Line + 1) * 2)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ScrollBarThickness = SCROLL_BAR
	scroll.ScrollBarImageColor3 = UIKit.hex(Theme.Colors.WarmWhite)
	scroll.ScrollBarImageTransparency = 0.4
	scroll.ZIndex = 2
	scroll.Parent = left

	local gridWidth = cfg.Columns * look.Tile.X + (cfg.Columns - 1) * look.TileGap
	local barHeight = look.Bar + Theme.GlossBar.Lip
	local rowTop = cfg.Pad
	local function place(row: Row)
		local lines = math.ceil(#row.Species / cfg.Columns)
		local rowHeight = lines * (look.Tile.Y + look.TileGap) + barHeight
		row.Root.Size = UDim2.fromOffset(look.Biome + look.TileGap + gridWidth, rowHeight)
		row.Root.Position = UDim2.fromOffset(BORDER, rowTop)
		row.Root.Parent = scroll
		rowTop += rowHeight + cfg.RowGap
		scroll.CanvasSize = UDim2.fromOffset(0, rowTop - cfg.RowGap + cfg.Pad)
	end
	for _, row in rows do
		place(row)
	end

	-- Total : le livre déborde à gauche de la barre
	local totalBar = UIKit.GlossBar(leftWidth, look.Total, Theme.Buttons.buy.Fill)
	totalBar.Root.Name = "TotalBar"
	totalBar.Root.Position = UDim2.fromOffset(0, listHeight + look.Gap)
	totalBar.Root.Parent = body
	local book = Icons.build("Index", look.Book)
	book.AnchorPoint = Vector2.new(0.5, 0.5)
	book.Position = UDim2.fromOffset(look.Book * 0.55, listHeight + look.Gap + look.Total * 0.42)
	book.Rotation = Theme.Panel.Icon.Rotation
	book.ZIndex = 5
	book.Parent = body

	local rightX = leftWidth + look.Gap
	local sheet = UIKit.Well(body, "Sheet", look.Right, look.Sheet, true)
	sheet.Position = UDim2.fromOffset(rightX, 0)
	local rewardHeight = height - look.Sheet - look.Gap
	local reward = UIKit.Well(body, "Reward", look.Right, rewardHeight, true)
	reward.Position = UDim2.fromOffset(rightX, look.Sheet + look.Gap)

	----------------------------------------------------------------------------------------------
	-- Fiche de l'animal choisi

	local sheetContent: Frame? = nil
	local function showSheet()
		if sheetView then
			sheetView:Destroy()
			sheetView = nil
		end
		if sheetContent then
			sheetContent:Destroy()
		end
		local animal = selectedAnimal
		local known = caught()[animal.Id] == true
		local content = UIKit.frame(sheet, "Content", UDim2.fromScale(1, 1))
		content.ZIndex = 2
		sheetContent = content

		local inner = look.Right - cfg.Pad * 2
		local plate = UIKit.Plate(content, "Stage", inner, look.Stage, Theme.Rarity[animal.Rarity])
		plate.Position = UDim2.fromOffset(cfg.Pad, cfg.Pad)
		repaint(plate, Theme.RarityCard[animal.Rarity] or Theme.RarityCard.Common)
		local stage = UIKit.frame(plate, "Animal", UDim2.fromOffset(look.Stage, look.Stage))
		stage.AnchorPoint = Vector2.new(0.5, 0.5)
		stage.Position = UDim2.fromScale(0.5, 0.5)
		local view = Preview.animalThumb(stage, animal.Id, nil, look.Stage, not known)
		-- Il arrive en grossissant : on voit que la fiche a changé
		local pop = Instance.new("UIScale")
		pop.Scale = Theme.Panel.OpenScale
		pop.Parent = stage
		UIKit.tween(pop, Theme.Motion.Open, { Scale = 1 }, Enum.EasingStyle.Back)
		sheetView = view

		local y = cfg.Pad + look.Stage + cfg.Pad * 0.7
		fitted(content, "Name", animalName(animal, known), look.Name, inner, y)
		y += look.Name * 1.12
		rarityLabel(content, animal.Rarity, look.Rarity, inner, y)
		y += look.Rarity * 1.2
		local line = if not known
			then Strings.get("Index.NotCaught")
			elseif animal.Event then Strings.get("Weather.Income")
			else Format.perSecond(animal.Income)
		local income = fitted(content, "Income", line, look.Income, inner, y)
		if known then
			income.TextColor3 = UIKit.hex(Theme.Colors.Cash)
		end
	end

	----------------------------------------------------------------------------------------------
	-- Récompense du biome choisi : traînée, bonus, état

	local rewardContent: Frame? = nil
	local asking = false -- demande d'équipement en cours
	local showReward: () -> ()
	function showReward()
		if rewardContent then
			rewardContent:Destroy()
		end
		local zone, trailId = selectedRow.Zone, selectedRow.Trail
		if not trailId then
			-- Pas de traînée : on dit pendant quel événement il vient, ou que personne ne sait quand
			local strange = selectedRow.Id == Mystery.Id
			local bought = selectedRow.Id == EXCLUSIVE
			local fought = selectedRow.Id == NEW_YEAR
			local event = if strange
				then Mystery.Id
				elseif Weather.ById[selectedAnimal.Event or ""] then selectedAnimal.Event :: string
				else Weather.List[1].Id
			local note = UIKit.frame(reward, "Content", UDim2.fromScale(1, 1))
			note.ZIndex = 2
			rewardContent = note
			local size = math.min(look.RewardIcon, rewardHeight * 0.42)
			local icon: GuiObject = if strange
				then MysteryMark.build(math.floor(size))
				elseif bought or fought then eggPicture(math.floor(size), selectedRow.Id)
				else Icons.build(`Weather{event}`, math.floor(size))
			icon.AnchorPoint = Vector2.new(0.5, 0)
			icon.Position = UDim2.new(0.5, 0, 0, cfg.Pad)
			icon.Parent = note
			local room = look.Right - cfg.Pad * 2
			local title = Strings.get(
				if strange
					then "Mystery.IndexTitle"
					elseif bought then "Shop.BladeEgg"
					elseif fought then "Boss.Name"
					else `Weather.{event}`
			)
			fitted(note, "Event", title, look.RewardName, room, size + cfg.Pad * 1.2)
			local top = size + cfg.Pad * 1.2 + look.RewardName * 1.2
			local hint = UIKit.label({
				Name = "Hint",
				Text = if strange
					then Strings.get("Mystery.IndexHint")
					elseif bought then Strings.get("Index.ShopHint")
					elseif fought then bossHint(selectedAnimal.Id)
					else weatherHint(selectedAnimal.Id),
				Font = Theme.Fonts.Button,
				TextSize = look.RewardName * 0.7,
				Size = UDim2.new(1, -cfg.Pad * 2, 1, -top - cfg.Pad),
				Parent = note,
			})
			hint.TextWrapped = true
			hint.Position = UDim2.fromOffset(cfg.Pad, top)
			return
		end
		local trail = Trails.ByZone[trailId] -- nil : traînée d'event, sans bonus
		local content = UIKit.frame(reward, "Content", UDim2.fromScale(1, 1))
		content.ZIndex = 2
		rewardContent = content

		local buttonTop = rewardHeight - cfg.Pad - look.Button - Theme.Button.Lip
		local middle = (buttonTop + cfg.Pad * 0.5) / 2
		local iconX = cfg.Pad * 0.5 + look.RewardIcon / 2
		local burst = Instance.new("ImageLabel")
		burst.Name = "Burst"
		burst.BackgroundTransparency = 1
		burst.Image = Theme.Images.CardBurst
		burst.ImageTransparency = 0.55
		burst.AnchorPoint = Vector2.new(0.5, 0.5)
		burst.Position = UDim2.fromOffset(iconX, middle)
		burst.Size = UDim2.fromOffset(look.RewardIcon * 1.15, look.RewardIcon * 1.15)
		UIKit.corner(burst, 999)
		burst.Parent = content
		local icon = Icons.trail(trailId, UDim2.fromOffset(look.RewardIcon, look.RewardIcon))
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = burst.Position
		icon.ZIndex = 2
		icon.Parent = content

		local textX = cfg.Pad * 0.5 + look.RewardIcon
		local room = look.Right - textX - cfg.Pad
		local texts = UIKit.frame(content, "Texts", UDim2.fromOffset(room, buttonTop))
		texts.Position = UDim2.fromOffset(textX, 0)
		-- Nom sur deux lignes au plus, puis le bonus et son icône
		local name = UIKit.label({
			Name = "Name",
			Text = Strings.get(`Trail.{trailId}`),
			Font = Theme.Fonts.Button,
			TextSize = look.RewardName,
			Size = UDim2.new(1, 0, 0, look.RewardName * 2.1),
			Parent = texts,
		})
		name.TextWrapped = true
		name.TextYAlignment = Enum.TextYAlignment.Bottom
		name.Position = UDim2.fromOffset(0, middle - look.RewardName * 2.1 + look.RewardName * 0.35)
		if trail then
			local isCash = trail.Stat == "Cash"
			local bonusRow = UIKit.frame(texts, "Bonus", UDim2.new(1, 0, 0, look.Bonus * 1.3))
			bonusRow.Position = UDim2.fromOffset(0, middle + look.RewardName * 0.5)
			local layout = Instance.new("UIListLayout")
			layout.FillDirection = Enum.FillDirection.Horizontal
			layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
			layout.VerticalAlignment = Enum.VerticalAlignment.Center
			layout.Padding = UDim.new(0, 8)
			layout.SortOrder = Enum.SortOrder.LayoutOrder
			layout.Parent = bonusRow
			local bonus = UIKit.chunkyLabel({
				Name = "Value",
				Text = Strings.get("Index.Bonus", { n = math.floor(trail.Bonus * 100 + 0.5) }),
				TextSize = look.Bonus,
				Color = if isCash then Theme.Colors.Cash else Theme.Colors.Range,
				Size = UDim2.fromScale(0, 1),
				Parent = bonusRow,
			})
			bonus.AutomaticSize = Enum.AutomaticSize.X
			bonus.LayoutOrder = 1
			local stat = Icons.build(if isCash then "Cash" else "Range", math.floor(look.Bonus * 1.15))
			stat.LayoutOrder = 2
			stat.Parent = bonusRow
		else
			local exclusive = UIKit.chunkyLabel({
				Name = "Exclusive",
				Text = Strings.get("Season.Exclusive"),
				TextSize = UIKit.fitText(Strings.get("Season.Exclusive"), look.Bonus, 14, room),
				Color = Theme.Rarity.Exclusive,
				Size = UDim2.new(1, 0, 0, look.Bonus * 1.3),
				Parent = texts,
			})
			exclusive.Position = UDim2.fromOffset(0, middle + look.RewardName * 0.5)
		end

		-- Gagnée : on l'équipe ou on l'enlève. Sinon verrouillée, ou « bientôt » si le biome n'a pas encore
		-- toutes ses espèces (Trails.SpeciesNeeded)
		local have, total = ShopMath.indexProgress(caught(), selectedRow.Species)
		local owned = (DataController:Get("TrailsUnlocked") or {})[trailId] == true
		local worn = owned and Players.LocalPlayer:GetAttribute("Trail") == trailId
		local complete = have >= total
		local text = Strings.get(
			if worn
				then "Index.Equipped"
				elseif owned then "Index.Equip"
				elseif complete and zone then "Index.Soon"
				else "Index.Locked"
		)
		local buttonWidth = look.Right - cfg.Pad * 2
		local button = UIKit.Button(
			if worn then "equipped" elseif owned then "buy" else "idle",
			text,
			buttonWidth,
			look.Button,
			nil,
			Theme.Well.Radius
		)
		button.Label.TextSize = UIKit.fitText(text, math.floor(look.Button * 0.6), 20, buttonWidth - 30)
		button.Root.Position = UDim2.fromOffset(cfg.Pad, buttonTop)
		button.Root.Parent = content
		button.Face.Activated:Connect(function()
			if owned then
				if asking then
					return
				end
				asking = true
				local result = Actions.equipTrail(if worn then "" else trailId, trailId, button.Root)
				asking = false
				if result then
					showReward()
				end
			elseif not zone then
				-- Noël : les six trouvés, il reste à aller voir le Père Noël
				UIKit.shake(button.Root)
				local ready = complete and workspace:GetAttribute("Season") == CHRISTMAS
				UIKit.Toast(Strings.get(if ready then "Season.NewText" else "Index.ChristmasHint"), "info")
			elseif complete then
				UIKit.Toast(Strings.get("Shop.Soon"), "info")
			else
				UIKit.shake(button.Root)
				local missing = { n = total - have, zone = Strings.get(`Zone.{zone.Id}`) }
				UIKit.Toast(Strings.get("Index.LeftToCatch", missing), "info")
			end
		end)
	end

	----------------------------------------------------------------------------------------------
	-- Choix d'un biome ou d'un animal

	local function mark()
		for _, row in rows do
			if row.Stroke then
				highlight(row.Stroke, row == selectedRow)
			end
			for _, tile in row.Tiles do
				highlight(tile.Stroke, tile.Animal == selectedAnimal)
			end
		end
	end

	local function choose(row: Row, animal: Animals.Animal?)
		local moved = row ~= selectedRow
		selectedRow = row
		if animal and animal ~= selectedAnimal then
			selectedAnimal = animal
			showSheet()
			-- L'événement change avec l'animal, et la victoire qui le garantit aussi
			moved = moved or row.Id == "Weather" or row.Id == NEW_YEAR
		end
		if moved then
			showReward()
		end
		mark()
	end

	----------------------------------------------------------------------------------------------
	-- Rangées

	local function buildPending()
		if building then
			return
		end
		building = RunService.Heartbeat:Connect(function()
			for _ = 1, cfg.BuildPerFrame do
				local job = table.remove(pending, 1)
				if job then
					job()
				end
			end
			if #pending == 0 and building then
				building:Disconnect()
				building = nil
			end
		end)
	end

	local function unmount(row: Row)
		if not row.Content then
			return
		end
		for _, view in row.Views do
			view:Destroy()
		end
		row.Content:Destroy()
		row.Content = nil
		row.Stroke = nil
		row.Tiles = {}
		row.Views = {}
	end

	-- Décor de la carte Météo : les icônes des événements, en diagonale
	local function weatherScene(size: number): Frame
		local scene = UIKit.frame(nil, "Scene", UDim2.fromOffset(size * 1.4, size * 1.4))
		for index, event in Weather.List do
			local icon = Icons.build(`Weather{event.Id}`, size)
			local at = (index - 1) / math.max(#Weather.List - 1, 1)
			icon.AnchorPoint = Vector2.new(at, at)
			icon.Position = UDim2.fromScale(at, at)
			icon.Parent = scene
		end
		return scene
	end

	local function biomeCard(row: Row, content: Frame, have: number, total: number)
		local zone = row.Zone
		local cardHeight = row.Root.Size.Y.Offset
		local base = if zone then Biomes.ById[zone.Id].Ground[1] else Theme.Rarity[row.Id] or Theme.BiomeCard[row.Id][1]
		local card = UIKit.Tile(look.Biome, cardHeight, base, Theme.Well.Radius)
		card.Root.Name = "Biome"
		repaint(card.Face, Theme.BiomeCard[row.Id])
		local room = look.Biome - 20
		fitted(card.Face, "Name", row.Title, look.BiomeText, room, cfg.Pad + 4)
		local percent = Strings.get("Index.Percent", { n = ShopMath.percent(have, total) })
		fitted(card.Face, "Percent", percent, look.BiomeText, room, cardHeight - look.BiomeText * 1.15 - cfg.Pad - 12)
		local free = cardHeight - look.BiomeText * 2.3 - cfg.Pad * 2 - 16 -- entre le nom et le pourcentage
		-- Noël : une scène sur toute la carte, où le traîneau passe en boucle
		local sleigh = if row.Id == CHRISTMAS then SleighCard.build(look.Biome, cardHeight - Theme.Button.Lip) else nil
		if sleigh then
			table.insert(pending, function()
				if row.Content == content then
					sleigh.Start()
				end
			end)
		end
		local scene: GuiObject = if sleigh
			then sleigh.Root
			elseif zone then Icons.fromSheet(
				"Biomes",
				zone.Index,
				UDim2.new(1, -8, 0, (look.Biome - 8) * 341 / 256)
			)
			elseif row.Id == Mystery.Id then MysteryMark.build(math.floor(math.min(look.Biome * 0.9, free)))
			elseif row.Id == EXCLUSIVE or row.Id == NEW_YEAR then eggPicture(
				math.floor(math.min(look.Biome * 0.9, free)),
				row.Id
			)
			else weatherScene(math.floor(math.min(look.Biome * 0.62, free / 1.4)))
		scene.AnchorPoint = Vector2.new(0.5, 0.5)
		-- Le décor est calé en bas de son image : on remonte pour le centrer entre le nom et le pourcentage
		scene.Position = UDim2.fromScale(0.5, if sleigh then 0.5 else 0.46)
		scene.ZIndex = 2
		scene.Parent = card.Face
		row.Stroke = card.Face:FindFirstChildOfClass("UIStroke") :: UIStroke
		card.Face.Activated:Connect(function()
			choose(row)
		end)
		card.Root.Parent = content
	end

	local function animalTile(row: Row, content: Frame, animal: Animals.Animal, position: number, known: boolean)
		local tile = UIKit.Tile(look.Tile.X, look.Tile.Y, Theme.Rarity[animal.Rarity], Theme.Well.Radius - 2)
		tile.Root.Name = animal.Id
		repaint(tile.Face, Theme.RarityCard[animal.Rarity] or Theme.RarityCard.Common)
		local column, line = (position - 1) % cfg.Columns, (position - 1) // cfg.Columns
		tile.Root.Position = UDim2.fromOffset(
			look.Biome + look.TileGap + column * (look.Tile.X + look.TileGap),
			line * (look.Tile.Y + look.TileGap)
		)
		local faceHeight = look.Tile.Y - Theme.Button.Lip
		local room = look.Tile.X - 16
		local nameText, nameSize, _, lines =
			UIKit.fitName(animalName(animal, known), look.TileText, Theme.Index.MinText, room)
		local nameLabel = fitted(tile.Face, "Name", nameText, nameSize, room, 5)
		nameLabel.Size = UDim2.new(1, 0, 0, math.ceil(math.max(nameSize * lines, look.TileText) * 1.15))
		rarityLabel(tile.Face, animal.Rarity, look.RarityText, room, faceHeight - look.RarityText * 1.15 - 6)
		local stage = UIKit.frame(tile.Face, "Stage", UDim2.fromOffset(look.Animal, look.Animal))
		stage.AnchorPoint = Vector2.new(0.5, 0.5)
		stage.Position = UDim2.new(0.5, 0, 0.5, 2)
		stage.ZIndex = 2
		table.insert(pending, function()
			if row.Content == content then
				table.insert(row.Views, Preview.animalThumb(stage, animal.Id, nil, look.Animal, not known))
			end
		end)
		table.insert(row.Tiles, {
			Animal = animal,
			Stroke = tile.Face:FindFirstChildOfClass("UIStroke") :: UIStroke,
		})
		tile.Face.Activated:Connect(function()
			choose(row, animal)
		end)
		tile.Root.Parent = content
	end

	local function mount(row: Row)
		if row.Content then
			return
		end
		local index = caught()
		local have, total = ShopMath.indexProgress(index, row.Species)
		local content = UIKit.frame(row.Root, "Content", UDim2.fromScale(1, 1))
		row.Content = content
		biomeCard(row, content, have, total)
		for position, animal in row.Species do
			animalTile(row, content, animal, position, index[animal.Id] == true)
		end

		local bar = UIKit.GlossBar(gridWidth, look.Bar, Theme.Buttons.buy.Fill)
		bar.Root.Name = "Progress"
		bar.Root.Position = UDim2.new(0, look.Biome + look.TileGap, 1, -barHeight)
		bar:Set(have, total, Strings.get("Format.Fraction", { a = have, b = total }))
		bar.Root.Parent = content
		if row.Trail then
			local trail = Icons.trail(row.Trail, UDim2.fromOffset(look.Trail, look.Trail))
			trail.AnchorPoint = Vector2.new(1, 0.5)
			trail.Position = UDim2.new(1, -2, 1, -barHeight / 2 - look.Bar * 0.1)
			trail.ZIndex = 4
			trail.Parent = content
		end
		buildPending()
	end

	-- Monte les rangées visibles ou presque, vide les autres
	local function refreshRows()
		if not panel.IsOpen then
			return
		end
		local top, size = scroll.AbsolutePosition.Y, scroll.AbsoluteSize.Y
		local margin = size * NEAR
		for _, row in rows do
			local y = row.Root.AbsolutePosition.Y
			if y + row.Root.AbsoluteSize.Y > top - margin and y < top + size + margin then
				mount(row)
			else
				unmount(row)
			end
		end
		mark()
	end

	-- En défilant, le biome choisi est la rangée qu'on voit le plus. Deux petites rangées entières à la fois (les
	-- catégories de la fin) : la plus proche d'une ligne qui descend du haut au bas du cadre à mesure qu'on avance,
	-- pour que la dernière ait aussi son tour. L'animal de la fiche, lui, ne change pas tout seul.
	local watched = selectedRow
	local function follow()
		local room = scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteSize.Y
		if not panel.IsOpen or room <= 0 then
			return
		end
		local top, size = scroll.AbsolutePosition.Y, scroll.AbsoluteSize.Y
		local line = top + math.clamp(scroll.CanvasPosition.Y / room, 0, 1) * size
		local seen, best, nearest = watched, 0, math.huge
		for _, row in rows do
			local y, tall = row.Root.AbsolutePosition.Y, row.Root.AbsoluteSize.Y
			local shown = (math.min(y + tall, top + size) - math.max(y, top)) / math.min(tall, size)
			local far = math.abs(y + tall / 2 - line)
			if shown > best + 0.01 or (shown > best - 0.01 and far < nearest) then
				seen, best, nearest = row, shown, far
			end
		end
		if seen ~= watched then
			watched = seen
			choose(seen)
		end
	end

	local function clear()
		table.clear(pending)
		for _, row in rows do
			unmount(row)
		end
	end

	-- Les animaux du boss se montrent avec son portail
	local function unveil()
		local row = secret
		if not row then
			return
		end
		local known, owned = caught(), false
		for _, pet in Boss.Pets do
			owned = owned or known[pet.Id] == true
		end
		local nextAt = tonumber(Workspace:GetAttribute("BossNextAt")) or 0
		if BossMath.revealed(Workspace:GetServerTimeNow(), nextAt, owned, Boss) then
			secret = nil
			table.insert(rows, row)
			place(row)
		end
	end

	local function refresh()
		clear()
		unveil()
		local have, total = ShopMath.indexProgress(caught(), allSpecies)
		totalBar:Set(have, total, Strings.get("Index.Unlocked", { a = have, b = total }))
		showSheet()
		showReward()
		refreshRows()
	end

	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		refreshRows()
		follow()
	end)
	scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(refreshRows)
	panel.OnOpen = refresh
	panel.OnClose = function()
		-- Une fois la fenêtre refermée, plus aucun aperçu ne reste en mémoire
		task.delay(Theme.Motion.Close, function()
			if not panel.IsOpen then
				clear()
			end
		end)
	end
	DataController.Changed:Connect(function(key: string)
		if panel.IsOpen and key == "Index" then
			refresh()
		elseif panel.IsOpen and key == "TrailsUnlocked" then
			showReward()
		end
	end)
	Players.LocalPlayer:GetAttributeChangedSignal("Trail"):Connect(function()
		if panel.IsOpen then
			showReward()
		end
	end)

	return { Panel = panel }
end

return IndexScreen
