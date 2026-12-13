--!strict
-- Panneau d'amélioration planté à côté de chaque mannequin (doc 02 §11) : « PAILLE > BOIS » et
-- le prix. Dessiné sur le panneau DummySign de chaque plot occupé, d'après son attribut DummyLevel.
-- Sur son propre plot, le prix est vert si on peut payer, rouge sinon, et il rebondit quand il
-- devient abordable.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dummies = require(ReplicatedStorage.Config.Dummies)
local Theme = require(ReplicatedStorage.Config.Theme)
local World = require(ReplicatedStorage.Config.World)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Strings = require(ReplicatedStorage.Shared.Strings)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

local PIXELS_PER_STUD = 40

type View = {
	Plot: Model,
	Gui: SurfaceGui,
	Title: TextLabel,
	Price: Frame,
	PriceLabel: TextLabel,
	PriceScale: UIScale,
	Shake: UIScale,
	Affordable: boolean,
}

local Signs = {}

local views: { [Model]: View } = {}
local getCash: () -> number = function()
	return 0
end

-- Mannequin suivant d'un plot (nil si le dernier de la V0 est atteint)
function Signs.nextDummy(level: number): Dummies.Dummy?
	local dummy = Dummies.ByLevel[level + 1]
	return if dummy and dummy.V0 then dummy else nil
end

local function refresh(view: View)
	local plot = view.Plot
	local userId = plot:GetAttribute("OwnerUserId")
	local level = tonumber(plot:GetAttribute("DummyLevel")) or 0
	local owned = type(userId) == "number" and userId ~= 0
	view.Gui.Enabled = owned
	if not owned then
		return
	end

	local current = Dummies.ByLevel[level]
	local nextDummy = Signs.nextDummy(level)
	if not nextDummy then
		view.Title.Text = if current then Strings.get(`DummyShort.{current.Id}`) else ""
		view.PriceLabel.Text = Strings.get("Sign.Max")
		view.Price.BackgroundColor3 = UIKit.hex(Theme.Colors.PanelBody)
		view.Affordable = false
		return
	end

	local nextName = Strings.get(`DummyShort.{nextDummy.Id}`)
	view.Title.Text = if current
		then Strings.get("Sign.Upgrade", { from = Strings.get(`DummyShort.{current.Id}`), to = nextName })
		else nextName
	local price = NumberFormat.abbreviate(nextDummy.Price, Strings.get("Format.DecimalSep"))
	view.PriceLabel.Text = Strings.get("Format.Money", { n = price })

	local mine = userId == Players.LocalPlayer.UserId
	local affordable = mine and getCash() >= nextDummy.Price
	local variant = if not mine
		then Theme.Buttons.equipped
		elseif affordable then Theme.Buttons.buy
		else Theme.Buttons.locked
	view.Price.BackgroundColor3 = UIKit.hex(variant.Fill)
	if affordable and not view.Affordable then
		UIKit.pulse(view.PriceScale, 1.35) -- le prix rebondit quand il devient abordable
	end
	view.Affordable = affordable
end

local function watch(plot: Instance)
	if not plot:IsA("Model") or views[plot] then
		return
	end
	local sign = plot:WaitForChild("DummySign", 10)
	local board = sign and sign:WaitForChild("Board", 10)
	if not board or not board:IsA("BasePart") then
		return
	end

	local gui = Instance.new("SurfaceGui")
	gui.Name = "UpgradeSign"
	gui.Face = Enum.NormalId.Front -- côté canyon, là où se tient le joueur
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	gui.LightInfluence = 0
	gui.Parent = board

	local holder = UIKit.frame(gui, "Holder", UDim2.fromScale(1, 1))
	local shake = Instance.new("UIScale")
	shake.Parent = holder

	local title = UIKit.label({
		Name = "Title",
		Font = Theme.Fonts.Shop,
		Size = UDim2.fromScale(0.92, 0.44),
		Stroke = 3,
		Parent = holder,
	})
	title.Position = UDim2.fromScale(0.04, 0.06)

	local price = UIKit.frame(holder, "Price", UDim2.fromScale(0.62, 0.38), Theme.Buttons.locked.Fill)
	price.AnchorPoint = Vector2.new(0.5, 0)
	price.Position = UDim2.fromScale(0.5, 0.54)
	UIKit.corner(price, Theme.Corner.Button)
	UIKit.stroke(price, 3, nil, true)
	local priceScale = Instance.new("UIScale")
	priceScale.Parent = price
	local priceLabel = UIKit.label({
		Name = "Value",
		Font = Theme.Fonts.Button,
		Size = UDim2.fromScale(0.9, 0.8),
		Stroke = 3,
		Parent = price,
	})
	priceLabel.Position = UDim2.fromScale(0.05, 0.1)

	local view: View = {
		Plot = plot,
		Gui = gui,
		Title = title,
		Price = price,
		PriceLabel = priceLabel,
		PriceScale = priceScale,
		Shake = shake,
		Affordable = false,
	}
	views[plot] = view
	plot:GetAttributeChangedSignal("OwnerUserId"):Connect(function()
		refresh(view)
	end)
	plot:GetAttributeChangedSignal("DummyLevel"):Connect(function()
		refresh(view)
	end)
	refresh(view)
end

-- À appeler quand l'argent du joueur change
function Signs.refreshAll()
	for _, view in views do
		refresh(view)
	end
end

-- Achat refusé : le panneau tressaute
function Signs.shake(plot: Model)
	local view = views[plot]
	if view then
		UIKit.pulse(view.Shake, 0.88)
	end
end

function Signs.start(cashGetter: () -> number)
	getCash = cashGetter
	CollectionService:GetInstanceAddedSignal(World.Tags.Plot):Connect(function(plot)
		task.spawn(watch, plot)
	end)
	for _, plot in CollectionService:GetTagged(World.Tags.Plot) do
		task.spawn(watch, plot)
	end
end

return Signs
