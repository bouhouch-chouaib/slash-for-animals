--!strict
-- Affichage des plots (doc 02 §10, doc 04 §5) à partir de ce que le serveur pose dans la scène :
-- nom + avatar + revenu au-dessus de chaque plot occupé, étiquette au-dessus de chaque animal posé, et « +$X »
-- au-dessus de son propre plot toutes les quelques secondes. Les animaux posés s'y promènent librement : chaque
-- client les dessine et les fait marcher chez lui (Shared/Roam) ; le serveur ne pose qu'un repère par animal.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local AnimalAnims = require(ReplicatedStorage.Config.AnimalAnims)
local AnimalMoves = require(ReplicatedStorage.Config.AnimalMoves)
local Animals = require(ReplicatedStorage.Config.Animals)
local PlotConfig = require(ReplicatedStorage.Config.Plot)
local Provisional = require(ReplicatedStorage.Config.Provisional)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Theme = require(ReplicatedStorage.Config.Theme)
local World = require(ReplicatedStorage.Config.World)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local PlotMath = require(ReplicatedStorage.Shared.PlotMath)
local ProvisionalAnimal = require(ReplicatedStorage.Shared.ProvisionalAnimal)
local Roam = require(ReplicatedStorage.Shared.Roam)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.DataController)
local HoldController = require(script.Parent.HoldController)
local SeeThrough = require(script.Parent.SeeThrough)
local SmallAnimals = require(script.Parent.SmallAnimals)
local SoundController = require(script.Parent.SoundController)
local Fx = require(script.Parent.ThrowController.Fx)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Icons = require(UI:WaitForChild("Icons"))
local MutationShine = require(UI:WaitForChild("MutationShine"))
local UIKit = require(UI:WaitForChild("UIKit"))

local OWNER_HEIGHT = 15 -- hauteur du panneau du propriétaire au-dessus du sol du plot (studs)
local OWNER_ABOVE = 11 -- …et au-dessus du plus grand de ses animaux
local OWNER_MOST = 38 -- …mais pas plus haut : avec un géant, il s'affiche par-dessus lui
local COIN_POP_BELOW = 6 -- le « +$X » monte d'autant sous le panneau
local TAG = { Width = 7, Height = 2.6, Above = 1.6, From = 7, Most = 2.4, Top = 26 } -- étiquette d'un animal ; elle grandit avec lui ; au-delà de Top (studs), par-dessus lui

local PlotController = {}

local localPlayer = Players.LocalPlayer

type AnimalView = {
	Plot: Model,
	Model: Model, -- l'animal, dessiné chez ce client
	Tag: BillboardGui,
	Scale: number, -- 1 = sa vraie taille (réglage « Petits animaux »)
	Height: number, -- à sa vraie taille, comme les deux suivants
	Reach: number,
	Stride: number,
	Body: Roam.Body,
	Move: Roam.Move,
	Rig: AnimalRig.Rig?, -- animal fini : marche et vie sur place (Config/AnimalAnims)
	Bend: Motor6D?, -- animal provisoire : il respire
	Phase: number,
	Toss: Toss?, -- il saute des mains de son joueur
}
-- Saut des mains jusqu'au sol de la base (Config/Plot.Place.Toss)
type Toss = { From: CFrame, Elapsed: number }
local animalViews: { [Model]: AnimalView } = {} -- repère du serveur → animal dessiné
local folder = Instance.new("Folder")
folder.Name = "PlotAnimals"
local early: { [string]: Model } = {} -- animal que le joueur vient de poser, avant le repère du serveur : uid → le sien
local herds: { [Model]: { Roam.Body } } = {} -- plot → ses animaux
local boards: { [Model]: BillboardGui } = {}
local rng = Random.new()
local started = false -- les animaux déjà là à l'arrivée du joueur ne font pas de bruit

local function nextNumber(): number
	return rng:NextNumber()
end

-- Repère du plot, au sol (nil tant que le streaming ne l'a pas apporté)
local function groundOf(plot: Model): CFrame?
	local floor = plot.PrimaryPart
	return if floor then floor.CFrame * CFrame.new(0, floor.Size.Y / 2, 0) else nil
end

-- Le panneau du propriétaire passe au-dessus de son plus grand animal
local function liftBoard(plot: Model)
	local board = boards[plot]
	if board then
		local height = OWNER_HEIGHT
		for _, body in herds[plot] or {} do
			height = math.max(height, body.Height + OWNER_ABOVE)
		end
		board.StudsOffsetWorldSpace = Vector3.new(0, math.min(height, OWNER_MOST), 0)
		board.AlwaysOnTop = height > OWNER_MOST
	end
end

local function perSecond(income: number): string
	local text = NumberFormat.abbreviate(income, Strings.get("Format.DecimalSep"))
	return Strings.get("Format.PerSecond", { n = text })
end

local function gradient(parent: Instance, hexes: { string })
	if #hexes < 2 then
		return
	end
	local points = {}
	for index, hex in hexes do
		table.insert(points, ColorSequenceKeypoint.new((index - 1) / (#hexes - 1), UIKit.hex(hex)))
	end
	local uiGradient = Instance.new("UIGradient")
	uiGradient.Color = ColorSequence.new(points)
	uiGradient.Rotation = if #hexes > 2 then 0 else 90
	uiGradient.Parent = parent
end

----------------------------------------------------------------------------------------------------
-- Panneau du propriétaire : avatar dans un cercle, nom, revenu total, badge de son multiplicateur d'argent

-- Rend sa mise à jour ; sans bonus, le badge est caché
local function multBadge(gui: BillboardGui): (mult: number, pass: boolean) -> ()
	local cfg = Theme.PlotBadge
	local badge = UIKit.frame(gui, "Mult", UDim2.fromScale(cfg.Width, cfg.Height), "#FFFFFF")
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.fromScale(cfg.X, cfg.Y)
	badge.Rotation = cfg.Tilt
	badge.ZIndex = 2
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.3, 0)
	round.Parent = badge
	UIKit.stroke(badge, cfg.Outline, nil, true)
	local colors = UIKit.gradient(badge, cfg.Green)
	local text = UIKit.label({
		Name = "Text",
		Font = Theme.Fonts.Button,
		Size = UDim2.fromScale(0.96, cfg.Text),
		Stroke = cfg.Outline,
		Parent = badge,
	})
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.Position = UDim2.fromScale(0.5, 0.5)
	text.ZIndex = 3
	return function(mult: number, pass: boolean)
		badge.Visible = mult > 1
		local n = NumberFormat.abbreviate(mult, Strings.get("Format.DecimalSep"))
		text.Text = Strings.get("Capture.Mult", { n = n })
		local hexes = if pass then cfg.Gold else cfg.Green
		colors.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, UIKit.hex(hexes[1])),
			ColorSequenceKeypoint.new(0.5, UIKit.hex(hexes[2])),
			ColorSequenceKeypoint.new(1, UIKit.hex(hexes[3])),
		})
	end
end

local function watchPlot(plot: Instance)
	if not plot:IsA("Model") then
		return
	end
	-- Avec le streaming, le sol du plot peut arriver après le modèle : on l'attend
	local floor = plot.PrimaryPart or plot:WaitForChild("Floor", 30)
	if not floor or not floor:IsA("BasePart") or floor:FindFirstChild("OwnerBoard") then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "OwnerBoard"
	gui.Adornee = floor
	gui.Size = UDim2.fromScale(18, 5)
	gui.StudsOffsetWorldSpace = Vector3.new(0, OWNER_HEIGHT, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 400
	gui.Parent = floor
	boards[plot] = gui
	liftBoard(plot)

	local avatar = Instance.new("ImageLabel")
	avatar.Name = "Avatar"
	avatar.Size = UDim2.fromScale(0.26, 0.94)
	avatar.Position = UDim2.fromScale(0.02, 0.03)
	avatar.BackgroundColor3 = UIKit.hex(Theme.Colors.PanelBody)
	avatar.BorderSizePixel = 0
	avatar.Parent = gui
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.Parent = avatar
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = avatar
	UIKit.stroke(avatar, 4, Theme.Colors.WarmWhite, true)

	local name = UIKit.label({ Name = "OwnerName", Size = UDim2.fromScale(0.68, 0.44), Stroke = 3, Parent = gui })
	name.Position = UDim2.fromScale(0.3, 0.04)
	name.TextXAlignment = Enum.TextXAlignment.Left
	local income = UIKit.label({
		Name = "Income",
		Size = UDim2.fromScale(0.68, 0.5),
		Color = Theme.Colors.Cash,
		Stroke = 3,
		Parent = gui,
	})
	income.Position = UDim2.fromScale(0.3, 0.48)
	income.TextXAlignment = Enum.TextXAlignment.Left

	local showMult = multBadge(gui)
	local shownUser = 0
	local function refresh()
		local userId = plot:GetAttribute("OwnerUserId")
		local owned = type(userId) == "number" and userId ~= 0
		gui.Enabled = owned
		if not owned then
			shownUser = 0
			return
		end
		name.Text = tostring(plot:GetAttribute("OwnerName") or "")
		income.Text = perSecond(tonumber(plot:GetAttribute("Income")) or 0)
		showMult(tonumber(plot:GetAttribute("CashMult")) or 1, plot:GetAttribute("CashPass") == true)
		if userId ~= shownUser then
			shownUser = userId :: number
			avatar.Image = ""
			task.spawn(function()
				local ok, image = pcall(function()
					return Players:GetUserThumbnailAsync(
						userId :: number,
						Enum.ThumbnailType.HeadShot,
						Enum.ThumbnailSize.Size150x150
					)
				end)
				if ok and shownUser == userId then
					avatar.Image = image
				end
			end)
		end
	end
	plot:GetAttributeChangedSignal("OwnerUserId"):Connect(refresh)
	plot:GetAttributeChangedSignal("OwnerName"):Connect(refresh)
	plot:GetAttributeChangedSignal("Income"):Connect(refresh)
	plot:GetAttributeChangedSignal("CashMult"):Connect(refresh)
	plot:GetAttributeChangedSignal("CashPass"):Connect(refresh)
	refresh()
end

----------------------------------------------------------------------------------------------------
-- Animaux posés : étiquette (mutation + nom, taille, $/s) et promenade

-- Met l'étiquette, le pas et la place de l'animal à la taille où on le montre
local function fit(view: AnimalView)
	local body = view.Body
	body.Height, body.Reach, body.Stride = view.Height * view.Scale, view.Reach * view.Scale, view.Stride * view.Scale
	local tagScale = math.clamp(body.Height / TAG.From, 1, TAG.Most)
	view.Tag.Size = UDim2.fromScale(TAG.Width * tagScale, TAG.Height * tagScale)
	local tagHeight = body.Height + TAG.Above * tagScale
	view.Tag.StudsOffsetWorldSpace = Vector3.new(0, math.min(tagHeight, TAG.Top), 0)
	view.Tag.AlwaysOnTop = tagHeight > TAG.Top
	view.Tag.MaxDistance = PlotConfig.AnimalLabelDistance -- l'échelle du modèle la change aussi
	liftBoard(view.Plot)
end

local function watchAnimal(model: Instance)
	if not model:IsA("Model") or animalViews[model] then
		return
	end
	if not game:IsLoaded() then
		game.Loaded:Wait() -- les modèles des animaux doivent être arrivés
	end
	local mark = model:WaitForChild("Root", 5)
	if not mark or not mark:IsA("BasePart") or not model:IsDescendantOf(Workspace) then
		return
	end
	local height = tonumber(model:GetAttribute("Height")) or 2
	local id = tostring(model:GetAttribute("AnimalId"))
	local mutation = tostring(model:GetAttribute("Mutation"))
	local size = tostring(model:GetAttribute("Size"))
	local candy = model:GetAttribute("Candy") == true
	local plot = model:FindFirstAncestorWhichIsA("Model")
	local animal = Animals.ById[id]
	if not plot or not animal or animalViews[model] then
		return
	end
	-- Le joueur l'a posé lui-même : il est déjà là, il passe au repère du serveur
	local uid = tostring(model:GetAttribute("Uid"))
	local mine = early[uid]
	if mine and mine ~= model then
		early[uid] = nil
		local view = animalViews[mine]
		animalViews[mine] = nil
		mine:Destroy()
		if view then
			animalViews[model] = view
			return
		end
	end
	local scale = SmallAnimals.scale(height)
	local shown = ProvisionalAnimal.build("PlotAnimal", id, mutation, size, mark.CFrame, "Caught", candy)
	local root = shown.PrimaryPart :: BasePart
	MutationShine.attach(shown, mutation, height, candy)

	local gui = Instance.new("BillboardGui")
	gui.Name = "AnimalTag"
	gui.Adornee = root
	gui.LightInfluence = 0
	gui.Parent = root

	local mutationName = Strings.get(`Mutation.{mutation}`)
	local title = Strings.get(`Animal.{id}`)
	if mutationName ~= "" then
		title = `{Strings.upper(mutationName)} {title}`
	end
	local name = UIKit.label({ Name = "AnimalName", Text = title, Size = UDim2.fromScale(1, 0.4), Stroke = 2 })
	name.TextColor3 = Color3.new(1, 1, 1)
	gradient(name, Theme.Mutation[mutation] or Theme.Mutation.None)
	if #(Theme.Mutation[mutation] or {}) == 1 then
		name.TextColor3 = UIKit.hex(Theme.Mutation[mutation][1])
	end
	name.Parent = gui

	if size ~= "Normal" then
		local sizeLabel = UIKit.label({
			Name = "SizeName",
			Text = Strings.get(`Size.{size}`),
			Size = UDim2.fromScale(1, 0.28),
			Color = Theme.Size[size],
			Stroke = 2,
			Parent = gui,
		})
		sizeLabel.Position = UDim2.fromScale(0, 0.4)
	end

	local income = UIKit.label({
		Name = "Income",
		Text = perSecond(tonumber(model:GetAttribute("Income")) or 0),
		Size = UDim2.fromScale(1, 0.32),
		Color = Theme.Colors.Cash,
		Stroke = 2,
		Parent = gui,
	})
	income.Position = UDim2.fromScale(0, 0.68)

	-- Passé dans la machine du pôle Nord : un sucre d'orge au-dessus de son nom
	if candy then
		gui.ClipsDescendants = false
		local cane = Icons.build("Candy", 0)
		cane.AnchorPoint = Vector2.new(0.5, 1)
		cane.Position = UDim2.fromScale(0.5, 0.02)
		cane.Size = UDim2.fromScale(1, 0.56)
		cane.Parent = gui
	end

	local rig = AnimalRig.animate(shown, id, math.random())
	local bend = root:FindFirstChild("Bend")
	local set = AnimalAnims.ById[id]
	local ground = groundOf(plot) or mark.CFrame
	-- Il part des mains de son joueur et saute là où le serveur l'a mis ; sinon, il y est déjà
	local userId = tonumber(plot:GetAttribute("OwnerUserId")) or 0
	local seen, facing = HoldController:LastSeen(userId, uid)
	local at = ground:PointToObjectSpace(mark.Position)
	local look = ground:VectorToObjectSpace(facing or mark.CFrame.LookVector)
	local reach = height * animal.Long / 2
	local stride = (if set then set.Stride else 0.9) * height
	local body = Roam.new(at.X, at.Z, math.atan2(look.X, look.Z), height, reach, stride, nextNumber)
	shown:ScaleTo(scale)
	local view: AnimalView = {
		Plot = plot,
		Model = shown,
		Tag = gui,
		Scale = scale,
		Height = height,
		Reach = reach,
		Stride = stride,
		Body = body,
		Move = AnimalMoves.ById[id] :: any,
		Rig = rig,
		Bend = if bend and bend:IsA("Motor6D") then bend else nil,
		Phase = math.random() * math.pi * 2,
		Toss = if seen then { From = CFrame.lookAt(seen, seen + (facing or Vector3.zAxis)), Elapsed = 0 } else nil,
	}
	animalViews[model] = view
	local herd = herds[plot] or {}
	herds[plot] = herd
	table.insert(herd, body)
	fit(view)
	shown.Parent = folder
	if not view.Toss and started and userId == localPlayer.UserId then
		SoundController:Play("place_animal")
	end
end

local function unwatchAnimal(instance: Instance)
	local model = instance :: Model
	local view = animalViews[model]
	if not view then
		return
	end
	animalViews[model] = nil
	view.Model:Destroy()
	local herd = herds[view.Plot]
	local index = herd and table.find(herd, view.Body)
	if index then
		table.remove(herd, index)
	end
	liftBoard(view.Plot)
end

-- Le joueur pose cet animal : il saute à sa place tout de suite, sans attendre le serveur. `at` : repère de la base.
-- Rend son repère, à passer à CancelEarly
function PlotController:PlaceEarly(entry: HoldController.Entry, at: Vector3): Model?
	local plot = PlotController:GetOwnPlot()
	local ground = plot and groundOf(plot)
	local record = (DataController:Get("Animals") or {})[entry.Uid]
	if not plot or not ground or not record or early[entry.Uid] then
		return nil
	end
	-- Même repère que celui du serveur (PlotService/AnimalModel), chez ce client seulement
	local mark = Instance.new("Model")
	mark.Name = entry.Uid
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.one * 0.2
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CFrame = ground * CFrame.new(at)
	root.Parent = mark
	mark.PrimaryPart = root
	mark:SetAttribute("Uid", entry.Uid)
	mark:SetAttribute("AnimalId", entry.Id)
	mark:SetAttribute("Mutation", entry.Mutation)
	mark:SetAttribute("Size", entry.Size)
	mark:SetAttribute("Candy", entry.Candy)
	mark:SetAttribute("Income", PlotMath.animalIncome(record, Animals, Rolls))
	mark:SetAttribute("Height", ProvisionalAnimal.height(entry.Id, entry.Size, "Caught"))
	early[entry.Uid] = mark
	mark.Parent = plot
	watchAnimal(mark)
	return mark
end

-- Le serveur a refusé, ou son repère n'est jamais venu : l'animal s'en va
function PlotController:CancelEarly(mark: Model?)
	if mark and early[mark.Name] == mark then
		early[mark.Name] = nil
		unwatchAnimal(mark)
		mark:Destroy()
	end
end

-- Son saut des mains jusqu'à sa place : un arc, puis il se pose dans un petit nuage de poussière
local function toss(view: AnimalView, flight: Toss, ground: CFrame, root: BasePart, dt: number)
	local cfg, body = PlotConfig.Place.Toss, view.Body
	flight.Elapsed += dt
	local u = math.clamp(flight.Elapsed / cfg.Seconds, 0, 1)
	local goal = ground * CFrame.new(body.X, 0, body.Z) * CFrame.Angles(0, body.Angle + math.pi, 0)
	local arc = 4 * u * (1 - u) * (cfg.Height + body.Height * cfg.HeightShare)
	root.CFrame = flight.From:Lerp(goal, u) + Vector3.yAxis * arc
	view.Tag.Enabled = u >= 1
	if u >= 1 then
		view.Toss = nil
		Fx.burst(goal.Position + Vector3.yAxis * 0.5, Color3.fromHex(cfg.Color), cfg.Dust, cfg.Cube * view.Scale)
		if view.Plot:GetAttribute("OwnerUserId") == localPlayer.UserId then
			SoundController:Play("place_animal")
		end
	end
end

-- Une image de la vie d'un animal posé
local function live(view: AnimalView, eye: Vector3, clock: number, dt: number)
	local root = view.Model.PrimaryPart
	local ground = groundOf(view.Plot)
	-- Sa base n'est plus affichée (streaming) : lui non plus
	view.Model.Parent = if ground then folder else nil
	if not root or not ground then
		return
	end
	local scale = SmallAnimals.step(view.Model, view.Scale, view.Height, dt)
	if scale ~= view.Scale then
		view.Scale = scale
		fit(view)
	end
	if view.Toss then
		toss(view, view.Toss, ground, root, dt)
		return
	end
	local body = view.Body
	local feet = ground * Vector3.new(body.X, 0, body.Z)
	if (feet - eye).Magnitude > PlotConfig.AnimalLabelDistance + body.Height + body.Reach then
		return
	end
	local hub = World.Hub
	local herd = herds[view.Plot] or {}
	local moved = Roam.step(
		PlotConfig.Roam,
		view.Move,
		body,
		herd,
		PlotController:YardOf(view.Plot),
		hub.GateWidth,
		dt,
		nextNumber
	)
	local spot = ground * CFrame.new(body.X, 0, body.Z) * CFrame.Angles(0, body.Angle + math.pi, 0)
	root.CFrame = spot
	if view.Rig then
		view.Rig:Step(dt, moved)
	elseif view.Bend then
		local bob = Provisional.Animal.IdleBob
		local lift = (math.sin(clock * 2 * math.pi / bob.Seconds + view.Phase) + 1) / 2
		view.Bend.C0 = CFrame.new(0, lift * bob.Height * body.Height, 0)
	end
	SeeThrough.step(view.Model, spot.Position, body.Reach, body.Height, dt)
end

----------------------------------------------------------------------------------------------------

local function ownPlot(): Model?
	for _, plot in CollectionService:GetTagged(World.Tags.Plot) do
		if plot:IsA("Model") and plot:GetAttribute("OwnerUserId") == localPlayer.UserId then
			return plot
		end
	end
	return nil
end

-- Emprise de cette base, selon son niveau (posé par le serveur)
local yards: { [number]: PlotMath.Yard } = {}
function PlotController:YardOf(plot: Instance?): PlotMath.Yard
	local level = tonumber(plot and plot:GetAttribute("BaseLevel")) or 1
	local yard = yards[level] or PlotMath.yard(level, PlotConfig.Levels)
	yards[level] = yard
	return yard
end

function PlotController:GetOwnPlot(): Model?
	return ownPlot()
end

function PlotController:Start()
	folder.Parent = Workspace
	CollectionService:GetInstanceAddedSignal(World.Tags.Plot):Connect(watchPlot)
	for _, plot in CollectionService:GetTagged(World.Tags.Plot) do
		task.spawn(watchPlot, plot)
	end

	local animalTag = World.Tags.PlotAnimal
	CollectionService:GetInstanceAddedSignal(animalTag):Connect(watchAnimal)
	CollectionService:GetInstanceRemovedSignal(animalTag):Connect(unwatchAnimal)
	for _, model in CollectionService:GetTagged(animalTag) do
		task.spawn(watchAnimal, model)
	end

	started = true

	-- Promenade et animations : seulement près de la caméra (doc 06 §5)
	local clock = 0
	local sinceCoinPop = 0
	RunService.RenderStepped:Connect(function(dt)
		clock += dt
		local camera = Workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else Vector3.zero
		for _, view in animalViews do
			live(view, eye, clock, math.min(dt, 0.1))
		end

		-- « +$X » au-dessus de son plot
		sinceCoinPop += dt
		if sinceCoinPop >= PlotConfig.CoinPopEvery then
			sinceCoinPop = 0
			local plot = ownPlot()
			local income = if plot then tonumber(plot:GetAttribute("Income")) or 0 else 0
			if plot and plot.PrimaryPart and income > 0 then
				local amount =
					NumberFormat.abbreviate(income * PlotConfig.CoinPopEvery, Strings.get("Format.DecimalSep"))
				local board = boards[plot]
				local top = if board then board.StudsOffsetWorldSpace.Y else OWNER_HEIGHT
				UIKit.WorldFloatingText(
					plot.PrimaryPart.Position + Vector3.new(0, top - COIN_POP_BELOW, 0),
					"+" .. Strings.get("Format.Money", { n = amount }),
					Theme.Colors.Cash,
					2.4
				)
				SoundController:Play("coin_tick")
			end
		end
	end)
end

return PlotController
