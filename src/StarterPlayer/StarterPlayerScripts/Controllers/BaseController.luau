--!strict
-- Amélioration de la base (doc 02 §10) : panneau « 8 > 10 » à droite du portillon, prompt d'achat, et la montée du
-- nouveau modèle, pièce par pièce, chez tous les joueurs. Le serveur vend et pose le modèle (PlotService/BaseModel).
-- Réglages : Config/Plot (Levels, Upgrade).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local PlotConfig = require(ReplicatedStorage.Config.Plot)
local Theme = require(ReplicatedStorage.Config.Theme)
local World = require(ReplicatedStorage.Config.World)
local PlotMath = require(ReplicatedStorage.Shared.PlotMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.DataController)
local PlotController = require(script.Parent.PlotController)
local SoundController = require(script.Parent.SoundController)
local Fx = require(script.Parent.ThrowController.Fx)
local Actions = require(script.Parent.UIController.Actions)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UpgradeSign = require(UI:WaitForChild("UpgradeSign"))

type Piece = { Part: BasePart, Home: CFrame, Delay: number, Drop: number }

local BaseController = {}

local cfg = PlotConfig.Upgrade
local sign: UpgradeSign.UpgradeSign
local prompt: ProximityPrompt? = nil
local busy = false

local function cash(): number
	return tonumber(DataController:Get("Cash")) or 0
end

local function levelOf(plot: Model): number
	return math.clamp(tonumber(plot:GetAttribute("BaseLevel")) or 1, 1, #PlotConfig.Levels)
end

-- « 8 > 10 », le nombre de places gagné en vert ; au dernier niveau, juste ses places
local function describe(plot: Model): UpgradeSign.Look
	local level = levelOf(plot)
	local current, nextLevel = PlotConfig.Levels[level], PlotConfig.Levels[level + 1]
	if not nextLevel then
		return { Title = tostring(current.Slots) }
	end
	local gained = `<font color="{Theme.Colors.Cash}">{nextLevel.Slots}</font>`
	return {
		Title = Strings.get("Sign.Upgrade", { from = tostring(current.Slots), to = gained }),
		Price = nextLevel.Price,
	}
end

local function buy()
	local plot = PlotController:GetOwnPlot()
	local nextLevel = plot and PlotConfig.Levels[levelOf(plot) + 1]
	if busy or not plot or not nextLevel then
		return
	end
	busy = true
	local name = Strings.upper(Strings.get(`Base.{nextLevel.Id}`))
	local bought =
		Actions.buy("Base", nextLevel.Id, Strings.get("Notify.BaseBought", { name = name, n = nextLevel.Slots }))
	busy = false
	if not bought then
		sign:Shake(plot)
	end
end

-- Pose le prompt d'achat sur le panneau de son plot, et l'enlève au dernier niveau
local function refresh()
	local plot = PlotController:GetOwnPlot()
	if not plot then
		return
	end
	local model = plot:FindFirstChild("BaseSign")
	local board = model and model:FindFirstChild("Board")
	if board and not prompt then
		local made = Instance.new("ProximityPrompt")
		made.Name = "BasePrompt"
		made.Style = Enum.ProximityPromptStyle.Custom -- dessiné par PromptController
		made.ActionText = Strings.get("Prompt.Upgrade")
		made.HoldDuration = 0
		made.MaxActivationDistance = cfg.PromptDistance
		made.RequiresLineOfSight = false
		made.KeyboardKeyCode = Enum.KeyCode.E
		made.Triggered:Connect(buy)
		made.Parent = board
		prompt = made
	end
	if prompt then
		prompt.Enabled = PlotConfig.Levels[levelOf(plot) + 1] ~= nil and not DataController:InTutorial()
	end
end

----------------------------------------------------------------------------------------------------
-- Montée du nouveau modèle : chaque pièce sort du sol, du portillon vers le fond

local function rise(plot: Model, base: Model)
	local floor = plot.PrimaryPart
	if not floor then
		return
	end
	local yard = PlotMath.yard(tonumber(base:GetAttribute("Level")) or 1, PlotConfig.Levels)
	local half, long = yard.Half, yard.Half + yard.Back
	local pieces: { Piece } = {}
	local known: { [BasePart]: boolean } = {}
	local function add(item: Instance)
		if not item:IsA("BasePart") or known[item] or item:FindFirstAncestor("Floating") then
			return -- les cristaux qui tournent sont déjà animés (DecorController)
		end
		known[item] = true
		local at = floor.CFrame:PointToObjectSpace(item.Position)
		local far = math.clamp((at.Z + half) / long, 0, 1)
		local high = math.clamp(at.Y / cfg.Tall, 0, 1)
		local piece: Piece = {
			Part = item,
			Home = item.CFrame,
			Delay = far * cfg.Sweep + high * cfg.Climb,
			Drop = at.Y + item.Size.Y / 2 + 1,
		}
		item.CFrame = piece.Home - Vector3.yAxis * piece.Drop
		table.insert(pieces, piece)
	end
	-- Les pièces peuvent arriver en plusieurs fois
	local connection = base.DescendantAdded:Connect(add)
	for _, item in base:GetDescendants() do
		add(item)
	end

	SoundController:Play("dummy_upgrade", floor)
	local startedAt = os.clock()
	local total = cfg.Sweep + cfg.Climb + cfg.Seconds
	local puffed = 0
	while base.Parent and os.clock() - startedAt < total do
		local now = os.clock() - startedAt
		for _, piece in pieces do
			local u = math.clamp((now - piece.Delay) / cfg.Seconds, 0, 1)
			local eased = TweenService:GetValue(u, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			piece.Part.CFrame = piece.Home - Vector3.yAxis * piece.Drop * (1 - eased)
		end
		-- Poussière le long de la clôture, au rythme de la montée
		while puffed < cfg.Puffs and now > puffed / cfg.Puffs * cfg.Sweep do
			local z = -half + puffed / (cfg.Puffs - 1) * long
			for _, x in { -half, half } do
				Fx.burst(floor.CFrame * Vector3.new(x, 1, z), Color3.fromHex(cfg.Dust), cfg.PuffCubes, 0.8)
			end
			puffed += 1
		end
		RunService.Heartbeat:Wait()
	end
	connection:Disconnect()
	for _, piece in pieces do
		if piece.Part.Parent then
			piece.Part.CFrame = piece.Home
		end
	end
end

local function watch(plot: Instance)
	if not plot:IsA("Model") then
		return
	end
	plot.ChildAdded:Connect(function(child: Instance)
		if child.Name ~= "Base" or not child:IsA("Model") then
			return
		end
		-- Une amélioration qui vient d'être achetée, pas une base qui arrive au chargement
		local at = tonumber(plot:GetAttribute("UpgradedAt"))
		if at and Workspace:GetServerTimeNow() - at < cfg.FreshSeconds then
			rise(plot, child)
		end
	end)
	plot:GetAttributeChangedSignal("OwnerUserId"):Connect(refresh)
	plot:GetAttributeChangedSignal("BaseLevel"):Connect(refresh)
	plot.DescendantAdded:Connect(function(item: Instance)
		if item.Name == "Board" then
			refresh()
		end
	end)
end

function BaseController:Start()
	sign = UpgradeSign.new({
		Sign = "BaseSign",
		Attribute = "BaseLevel",
		Icon = "Animals",
		Describe = describe,
		Cash = cash,
		OnClick = function()
			if not DataController:InTutorial() then -- comme la touche E, coupée pendant le tutoriel
				buy()
			end
		end,
		ClickDistance = cfg.ClickDistance,
	})
	CollectionService:GetInstanceAddedSignal(World.Tags.Plot):Connect(function(plot: Instance)
		watch(plot)
		refresh()
	end)
	for _, plot in CollectionService:GetTagged(World.Tags.Plot) do
		watch(plot)
	end
	refresh()
	DataController.Changed:Connect(function(key: string)
		if key == "Cash" then
			sign:RefreshAll()
		elseif key == "TutorialStep" then
			refresh()
		end
	end)
	DataController.Loaded:Connect(function()
		refresh()
		sign:RefreshAll()
	end)
end

return BaseController
