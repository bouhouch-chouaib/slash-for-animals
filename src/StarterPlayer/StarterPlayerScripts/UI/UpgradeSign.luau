--!strict
-- Panneau d'amélioration planté devant chaque base (doc 02 §10 et §11) : un titre et un prix, dessinés sur le panneau
-- en bois `Sign` de chaque plot occupé. Sur son propre plot, le prix est vert si on peut payer, rouge sinon, et il
-- rebondit quand il devient abordable. Sert au mannequin (TrainingController/Signs) et à la base (BaseController).
-- Le prix se clique sur son propre plot (en plus de la touche E), de plus loin que l'invite : `OnClick` achète, comme
-- la touche E ; le serveur décide de l'achat.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Config.Theme)
local World = require(ReplicatedStorage.Config.World)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Icons = require(script.Parent.Icons)
local UIKit = require(script.Parent.UIKit)

local PIXELS_PER_STUD = 40
local ICON = 84

-- Ce que le panneau affiche. `Title` peut contenir des balises de couleur (RichText) ; `Price` nil : rien à acheter.
export type Look = { Title: string, Price: number? }
export type Props = {
	Sign: string, -- nom du panneau dans le plot
	Attribute: string, -- attribut du plot qui le fait changer
	Icon: string?, -- icône devant le titre (UI/Icons)
	Describe: (plot: Model) -> Look,
	Cash: () -> number,
	OnClick: (plot: Model) -> (), -- clic sur le prix de son propre panneau
	ClickDistance: number, -- distance du joueur au panneau, au plus, pour que le clic marche (studs, ClickDetector)
}
export type UpgradeSign = {
	RefreshAll: (self: UpgradeSign) -> (), -- à appeler quand l'argent du joueur change
	Shake: (self: UpgradeSign, plot: Model) -> (), -- achat refusé : le panneau tressaute
}
type View = {
	Plot: Model,
	Gui: SurfaceGui,
	Board: BasePart,
	Title: TextLabel,
	Price: Frame,
	PriceLabel: TextLabel,
	PriceScale: UIScale,
	Shake: UIScale,
	Affordable: boolean,
}

local UpgradeSign = {}

function UpgradeSign.new(props: Props): UpgradeSign
	local views: { [Model]: View } = {}

	local function refresh(view: View)
		local userId = view.Plot:GetAttribute("OwnerUserId")
		local owned = type(userId) == "number" and userId ~= 0
		view.Gui.Enabled = owned
		if not owned then
			return
		end
		local look = props.Describe(view.Plot)
		view.Title.Text = look.Title
		local price = look.Price
		view.Price.Visible = price ~= nil
		-- Plus rien à acheter : le titre prend le milieu du panneau
		local holder = view.Title.Parent :: Frame
		holder.Position = UDim2.fromScale(0.04, if price then 0.06 else 0.28)
		if not price then
			view.Affordable = false
			return
		end
		local text = NumberFormat.abbreviate(price, Strings.get("Format.DecimalSep"))
		view.PriceLabel.Text = Strings.get("Format.Money", { n = text })

		local mine = userId == Players.LocalPlayer.UserId
		local affordable = mine and props.Cash() >= price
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
		local sign = plot:WaitForChild(props.Sign, 10)
		local board = sign and sign:WaitForChild("Board", 10)
		if not board or not board:IsA("BasePart") or views[plot] then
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

		local head = UIKit.frame(holder, "Head", UDim2.fromScale(0.92, 0.44))
		head.Position = UDim2.fromScale(0.04, 0.06)
		local title = UIKit.label({ Name = "Title", Font = Theme.Fonts.Shop, Stroke = 3, Parent = head })
		title.RichText = true
		if props.Icon then
			local icon = Icons.build(props.Icon, ICON)
			icon.AnchorPoint = Vector2.new(0, 0.5)
			icon.Position = UDim2.fromScale(0, 0.5)
			icon.Parent = head
			title.Position = UDim2.fromOffset(ICON, 0)
			title.Size = UDim2.new(1, -ICON, 1, 0)
		end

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

		-- Zone cliquable : une plaque invisible posée devant le bouton du prix, avec son ClickDetector (le seul
		-- moyen fiable de cliquer dans le monde 3D, à la souris comme au doigt). Mêmes proportions que `price`
		-- ci-dessus ; la face avant du panneau est son côté −Z, et l'axe X du SurfaceGui y va vers −X.
		local zone = Instance.new("Part")
		zone.Name = "PriceClick"
		zone.Anchored = true
		zone.CanCollide = false
		zone.CanTouch = false
		zone.CanQuery = true
		zone.CastShadow = false
		zone.Massless = true
		zone.Transparency = 1
		zone.Size = Vector3.new(board.Size.X * price.Size.X.Scale, board.Size.Y * price.Size.Y.Scale, 0.2)
		local centerY = price.Position.Y.Scale + price.Size.Y.Scale / 2
		zone.CFrame = board.CFrame * CFrame.new(0, board.Size.Y * (0.5 - centerY), -(board.Size.Z / 2 + 0.1))
		zone.Parent = board
		local click = Instance.new("ClickDetector")
		click.MaxActivationDistance = props.ClickDistance
		click.CursorIcon = "rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png"
		click.Parent = zone

		local view: View = {
			Plot = plot,
			Gui = gui,
			Board = board,
			Title = title,
			Price = price,
			PriceLabel = priceLabel,
			PriceScale = priceScale,
			Shake = shake,
			Affordable = false,
		}
		views[plot] = view

		local function mine(): boolean
			return plot:GetAttribute("OwnerUserId") == Players.LocalPlayer.UserId and price.Visible
		end
		click.MouseHoverEnter:Connect(function()
			if mine() then
				UIKit.tween(priceScale, 0.1, { Scale = Theme.Motion.HoverScale })
			end
		end)
		click.MouseHoverLeave:Connect(function()
			UIKit.tween(priceScale, 0.1, { Scale = 1 })
		end)
		click.MouseClick:Connect(function(clicker: Player)
			if clicker == Players.LocalPlayer and mine() then
				UIKit.playSound("ui_click")
				props.OnClick(plot)
			end
		end)
		for _, attribute in { "OwnerUserId", props.Attribute } do
			plot:GetAttributeChangedSignal(attribute):Connect(function()
				refresh(view)
			end)
		end
		refresh(view)
	end

	CollectionService:GetInstanceAddedSignal(World.Tags.Plot):Connect(function(plot)
		task.spawn(watch, plot)
	end)
	for _, plot in CollectionService:GetTagged(World.Tags.Plot) do
		task.spawn(watch, plot)
	end

	local sign = {} :: UpgradeSign
	function sign:RefreshAll()
		for _, view in views do
			refresh(view)
		end
	end
	function sign:Shake(plot: Model)
		local view = views[plot]
		if view then
			UIKit.pulse(view.Shake, 0.88)
		end
	end
	return sign
end

return UpgradeSign
