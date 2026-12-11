--!strict
-- Affichage des plots (doc 02 §10, doc 04 §5) à partir de ce que le serveur pose dans la scène :
-- nom + avatar + revenu au-dessus de chaque plot occupé, étiquette au-dessus de chaque animal posé,
-- respiration des animaux, et « +$X » au-dessus de son propre plot toutes les quelques secondes.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PlotConfig = require(ReplicatedStorage.Config.Plot)
local Provisional = require(ReplicatedStorage.Config.Provisional)
local Theme = require(ReplicatedStorage.Config.Theme)
local World = require(ReplicatedStorage.Config.World)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Strings = require(ReplicatedStorage.Shared.Strings)
local SoundController = require(script.Parent.SoundController)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

local OWNER_HEIGHT = 15 -- hauteur du panneau du propriétaire au-dessus du sol du plot (studs)
local COIN_POP_HEIGHT = 9

local PlotController = {}

local localPlayer = Players.LocalPlayer

type AnimalView = { Bend: Motor6D, Phase: number, Amplitude: number }
local animalViews: { [Model]: AnimalView } = {}
local animalRigs: { [Model]: AnimalRig.Rig } = {} -- animaux finis : leur vie sur place (Config/AnimalAnims)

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
-- Panneau du propriétaire : avatar dans un cercle, nom, revenu total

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
	refresh()
end

----------------------------------------------------------------------------------------------------
-- Animaux posés : étiquette (mutation + nom, taille, $/s) et respiration

local function watchAnimal(model: Instance)
	if not model:IsA("Model") or animalViews[model] or animalRigs[model] then
		return
	end
	local root = model.PrimaryPart or model:WaitForChild("Root", 5)
	if not root or not root:IsA("BasePart") then
		return
	end
	local height = tonumber(model:GetAttribute("Height")) or Provisional.Animal.RankHeight[1]
	local id = tostring(model:GetAttribute("AnimalId"))
	local mutation = tostring(model:GetAttribute("Mutation"))
	local size = tostring(model:GetAttribute("Size"))

	local gui = Instance.new("BillboardGui")
	gui.Name = "AnimalTag"
	gui.Adornee = root
	gui.Size = UDim2.fromScale(7, 2.6)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height + 1.6, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = PlotConfig.AnimalLabelDistance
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

	local rig = AnimalRig.animate(model, id, math.random())
	if rig then
		animalRigs[model] = rig
		return
	end
	local bend = root:FindFirstChild("Bend")
	if bend and bend:IsA("Motor6D") then
		animalViews[model] = {
			Bend = bend,
			Phase = math.random() * math.pi * 2,
			Amplitude = Provisional.Animal.IdleBob.Height * height,
		}
	end
end

local function unwatchAnimal(model: Instance)
	animalViews[model :: Model] = nil
	animalRigs[model :: Model] = nil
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

function PlotController:GetOwnPlot(): Model?
	return ownPlot()
end

function PlotController:Start()
	CollectionService:GetInstanceAddedSignal(World.Tags.Plot):Connect(watchPlot)
	for _, plot in CollectionService:GetTagged(World.Tags.Plot) do
		task.spawn(watchPlot, plot)
	end

	local animalTag = World.Tags.PlotAnimal
	CollectionService:GetInstanceAddedSignal(animalTag):Connect(function(model)
		watchAnimal(model)
		-- Un animal vient d'être posé sur son plot : petit retour sonore
		local plot = ownPlot()
		if plot and model:IsDescendantOf(plot) then
			SoundController:Play("place_animal")
		end
	end)
	CollectionService:GetInstanceRemovedSignal(animalTag):Connect(unwatchAnimal)
	for _, model in CollectionService:GetTagged(animalTag) do
		task.spawn(watchAnimal, model)
	end

	-- Respiration et animations : seulement près de la caméra (doc 06 §5)
	local bob = Provisional.Animal.IdleBob
	local clock = 0
	local sinceCoinPop = 0
	RunService.RenderStepped:Connect(function(dt)
		clock += dt
		local camera = workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else Vector3.zero
		for model, view in animalViews do
			local root = model.PrimaryPart
			if root and (root.Position - eye).Magnitude <= PlotConfig.AnimalLabelDistance then
				local lift = (math.sin(clock * 2 * math.pi / bob.Seconds + view.Phase) + 1) / 2
				view.Bend.C0 = CFrame.new(0, lift * view.Amplitude, 0)
			end
		end

		for model, rig in animalRigs do
			local root = model.PrimaryPart
			if root and (root.Position - eye).Magnitude <= PlotConfig.AnimalLabelDistance then
				rig:Step(dt, 0)
			end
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
				UIKit.WorldFloatingText(
					plot.PrimaryPart.Position + Vector3.new(0, COIN_POP_HEIGHT, 0),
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
