--!strict
-- Cadeaux (doc 04 §4.2) : les joueurs du serveur, et pour chacun les passes qu'on peut lui offrir. S'ouvre
-- par-dessus la boutique, avec son bouton GIFT.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Products = require(ReplicatedStorage.Config.Products)
local Theme = require(ReplicatedStorage.Config.Theme)
local Strings = require(ReplicatedStorage.Shared.Strings)
local PurchaseController = require(script.Parent.Parent.PurchaseController)
local AnimalRow = require(script.Parent.AnimalRow)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Icons = require(UI:WaitForChild("Icons"))
local UIKit = require(UI:WaitForChild("UIKit"))

local cfg = Theme.Gift

local GiftPanel = {}

local panel: UIKit.Panel? = nil
local list: ScrollingFrame
local watched: { RBXScriptConnection } = {}

local gifts: { Products.Product } = {}
for _, product in Products.List do
	if product.Gift then
		table.insert(gifts, product)
	end
end

local function playerRow(player: Player)
	local root, card = AnimalRow.card(`Player{player.UserId}`, cfg.Row)
	local portrait = Instance.new("ImageLabel")
	portrait.Name = "Portrait"
	portrait.BackgroundColor3 = UIKit.hex(Theme.Headers.Shop)
	portrait.Size = UDim2.fromOffset(cfg.Portrait, cfg.Portrait)
	portrait.AnchorPoint = Vector2.new(0, 0.5)
	portrait.Position = UDim2.new(0, 12, 0.5, 0)
	portrait.Image = `rbxthumb://type=AvatarHeadShot&id={player.UserId}&w=150&h=150`
	UIKit.corner(portrait, 12)
	portrait.Parent = card

	local x = cfg.Size.X - 32 - 34 -- bord droit des boutons
	for index = #gifts, 1, -1 do
		local gift = gifts[index]
		local pass = gift.Gift :: string
		local holder = UIKit.frame(card, gift.Id, UDim2.fromOffset(cfg.Button, cfg.Row - 20))
		holder.AnchorPoint = Vector2.new(1, 0)
		holder.Position = UDim2.fromOffset(x, 6)
		x -= cfg.Button + 12
		local icon = Icons.build(PurchaseController:Icon(gift.Id), 34)
		icon.Parent = holder
		local label = UIKit.chunkyLabel({
			Name = "Title",
			Text = Strings.get(`Shop.{pass}`),
			TextSize = 24,
			XAlign = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, -40, 0, 34),
			Parent = holder,
		})
		label.Position = UDim2.fromOffset(40, 0)
		-- Le client voit les passes des autres joueurs (attributs) ; le serveur revérifie
		if player:GetAttribute(pass) == true then
			local owned = UIKit.Button("idle", Strings.get("Shop.Owned"), cfg.Button, cfg.ButtonHeight)
			owned.Root.Position = UDim2.fromOffset(0, 38)
			owned.Root.Parent = holder
		else
			local buy = PurchaseController:Button(gift.Id, cfg.Button, cfg.ButtonHeight, nil, function()
				return player.UserId
			end)
			buy.Root.Position = UDim2.fromOffset(0, 38)
			buy.Root.Parent = holder
		end
	end

	local left = cfg.Portrait + 28
	local room = x - left
	local name = UIKit.chunkyLabel({
		Name = "Name",
		Text = player.DisplayName,
		TextSize = UIKit.fitText(player.DisplayName, 32, 16, room),
		XAlign = Enum.TextXAlignment.Left,
		Size = UDim2.new(0, room, 1, 0),
		Parent = card,
	})
	name.Position = UDim2.fromOffset(left, 0)
	root.Parent = list
end

local function refresh()
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local count = 0
	for _, player in Players:GetPlayers() do
		if player ~= Players.LocalPlayer then
			count += 1
			playerRow(player)
		end
	end
	if count == 0 then
		UIKit.label({
			Name = "Alone",
			Text = Strings.get("Gift.Alone"),
			TextSize = 28,
			Font = Theme.Fonts.Button,
			Size = UDim2.new(1, 0, 0, 160),
			Parent = list,
		})
	end
end

function GiftPanel.show()
	local opened = panel
	if not opened then
		local made = UIKit.Panel({
			Name = "Gift",
			Title = Strings.get("Gift.Title"),
			Icon = "ChestFree",
			Header = Theme.Headers.Gift,
			Size = cfg.Size,
			PhoneSize = cfg.PhoneSize,
			Order = 35, -- au-dessus de la boutique, sous les messages
			Blur = false,
			Over = true,
		})
		made.Window.BackgroundTransparency = 0
		list = AnimalRow.list(made.Body, UDim2.fromScale(1, 1))
		made.OnOpen = function()
			refresh()
			table.insert(watched, Players.PlayerAdded:Connect(refresh))
			table.insert(
				watched,
				Players.PlayerRemoving:Connect(function()
					task.defer(refresh)
				end)
			)
		end
		made.OnClose = function()
			for _, connection in watched do
				connection:Disconnect()
			end
			table.clear(watched)
		end
		PurchaseController.Delivered:Connect(function(id: string)
			if made.IsOpen and Products.ById[id].Gift then
				task.wait(0.3) -- l'attribut de l'autre joueur arrive juste après
				refresh()
			end
		end)
		panel = made
		opened = made
	end
	if opened then
		opened:Open()
	end
end

return GiftPanel
