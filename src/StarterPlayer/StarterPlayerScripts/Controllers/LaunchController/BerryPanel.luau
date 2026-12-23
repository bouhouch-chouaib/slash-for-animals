--!strict
-- Baies de chance sur la plateforme (Config/Berries, doc 04 §5) : au bord gauche, une ligne par baie avec son
-- nombre. MANGER la sert au prochain lancer (le serveur décide, BerryService) ; une baie déjà mangée montre
-- « ACTIVE » et bloque les autres de sa sorte. EN ACHETER ramène au hub et ouvre la boutique sur les baies.
-- Le panneau arrête les clics : toucher une baie ne lance pas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Berries = require(ReplicatedStorage.Config.Berries)
local Theme = require(ReplicatedStorage.Config.Theme)
local Strings = require(ReplicatedStorage.Shared.Strings)
local BerryController = require(script.Parent.Parent.BerryController)
local DataController = require(script.Parent.Parent.DataController)
local Actions = require(script.Parent.Parent.UIController.Actions)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Preview = require(UI:WaitForChild("Preview"))
local UIKit = require(UI:WaitForChild("UIKit"))

export type Panel = {
	Root: Frame,
	Shown: UDim2,
	Hidden: UDim2,
	Refresh: (self: Panel) -> (),
}

type Row = {
	Berry: Berries.Berry,
	Frame: Frame,
	Glow: UIStroke,
	Count: TextLabel,
	Eat: UIKit.Button,
	Fade: { GuiObject },
}

local OFF_SCREEN = 0.5

local asking = false -- une baie est en train d'être demandée au serveur

local BerryPanel = {}

local function line(parent: Instance, name: string, value: string, size: number, x: number, y: number, width: number)
	local label = UIKit.chunkyLabel({
		Name = name,
		Text = value,
		TextSize = size,
		XAlign = Enum.TextXAlignment.Left,
		Size = UDim2.fromOffset(width, size + 6),
		Parent = parent,
	})
	label.Position = UDim2.fromOffset(x, y)
	return label
end

-- Texte en relief (UIKit.chunkyLabel) : ses couches visibles
local function layers(label: TextLabel): { TextLabel }
	local list = {}
	for _, name in { "Front", "Drop" } do
		local layer = label:FindFirstChild(name)
		if layer and layer:IsA("TextLabel") then
			table.insert(list, layer)
		end
	end
	return list
end

local function paint(label: TextLabel, colors: { string })
	local front = label:FindFirstChild("Front")
	if front then
		UIKit.gradient(front, colors, 90)
	end
end

local function counts(): ({ [string]: number }, { [string]: string })
	local stock = DataController:Get("Berries")
	local active = DataController:Get("BerryActive")
	return if type(stock) == "table" then stock else {}, if type(active) == "table" then active else {}
end

-- `onShop` : EN ACHETER
function BerryPanel.new(gui: ScreenGui, onShop: () -> ()): Panel
	local cfg = Theme.BerryPanel
	local colors = Theme.Colors
	local inner = cfg.Width - cfg.Pad * 2
	local rowsTop = cfg.Pad + cfg.Title + 10
	local height = rowsTop + #Berries.List * (cfg.Row + 6) + cfg.Footer + cfg.Pad

	local root = UIKit.frame(gui, "Berries", UDim2.fromOffset(cfg.Width, height), colors.Ink)
	root.AnchorPoint = Vector2.new(0, 0.5)
	root.Active = true -- un clic sur le panneau ne lance pas
	UIKit.corner(root, 18)
	UIKit.stroke(root, Theme.Outline, nil, true)
	UIKit.autoScale(root, cfg.PhoneFactor)
	local y = if UIKit.isPhone() then cfg.PhoneY else cfg.Y
	local shown = UDim2.fromScale(cfg.X, y)
	local hidden = UDim2.fromScale(cfg.X - OFF_SCREEN, y)
	root.Position = hidden

	-- Fond arc-en-ciel : un dégradé plus grand que le panneau (rogné à ses coins arrondis) qui glisse en diagonale,
	-- d'un arc-en-ciel entier à chaque tour pour ne jamais sauter
	local rainbow = cfg.Rainbow
	local back = Instance.new("CanvasGroup")
	back.Name = "Rainbow"
	back.BackgroundTransparency = 1
	back.Size = UDim2.fromScale(1, 1)
	back.ZIndex = 0
	back.Parent = root
	UIKit.corner(back, 18)
	local band = UIKit.frame(back, "Band", UDim2.fromScale(2, 2), "#FFFFFF")
	band.AnchorPoint = Vector2.new(0.5, 0.5)
	band.Position = UDim2.fromScale(0.5, 0.5)
	local hexes = {}
	for _ = 1, rainbow.Cycles do
		table.move(rainbow.Colors, 1, #rainbow.Colors, #hexes + 1, hexes)
	end
	table.insert(hexes, rainbow.Colors[1])
	local gradient = UIKit.gradient(band, hexes, rainbow.Rotation)
	local period = 1 / rainbow.Cycles -- un arc-en-ciel, en part du dégradé
	RunService.Heartbeat:Connect(function()
		if gui.Enabled and root.Visible then
			local u = (os.clock() / rainbow.Seconds) % 1
			gradient.Offset = Vector2.new(u * period, 0)
		end
	end)

	local title = line(root, "Title", Strings.upper(Strings.get("Berry.Title")), cfg.Title, cfg.Pad, cfg.Pad, inner)
	title.TextXAlignment = Enum.TextXAlignment.Center

	local rows: { Row } = {}
	for index, berry in Berries.List do
		local frame = UIKit.frame(root, berry.Id, UDim2.fromOffset(inner, cfg.Row), Theme.Colors.PanelTop)
		frame.Position = UDim2.fromOffset(cfg.Pad, rowsTop + (index - 1) * (cfg.Row + 6))
		frame.BackgroundTransparency = cfg.Rainbow.Row
		UIKit.corner(frame, Theme.Corner.Tile)
		local glow = UIKit.stroke(frame, cfg.Glow, berry.Flash[1], true)

		local thumb = UIKit.frame(frame, "Thumb", UDim2.fromOffset(cfg.Thumb, cfg.Thumb))
		thumb.AnchorPoint = Vector2.new(0, 0.5)
		thumb.Position = UDim2.new(0, 4, 0.5, 0)
		local view = Preview.berry(thumb, berry.Id, cfg.Thumb)

		local textX = cfg.Thumb + 10
		local textWidth = inner - textX - cfg.Button.Width - 12
		local nameText = Strings.get(`Berry.{berry.Id}`)
		local name =
			line(frame, "Name", nameText, (UIKit.fitText(nameText, cfg.Name, 14, textWidth)), textX, 8, textWidth)
		paint(name, if #berry.Skin > 3 then berry.Flash else { berry.Skin[2], berry.Skin[1] })
		local target = Strings.upper(Strings.get(`{berry.Kind}.{berry.Target}`))
		local effectText = Strings.get("Shop.BerryEffect", { name = target })
		local effect = line(
			frame,
			"Effect",
			effectText,
			(UIKit.fitText(effectText, cfg.Effect, 14, textWidth)),
			textX,
			8 + cfg.Name + 6,
			textWidth
		)
		effect.TextColor3 = UIKit.hex(colors.Energy)

		local count = UIKit.chunkyLabel({
			Name = "Count",
			Text = "",
			TextSize = cfg.Count,
			XAlign = Enum.TextXAlignment.Right,
			Size = UDim2.fromOffset(60, cfg.Count + 6),
			Parent = frame,
		})
		-- Sur le coin de la baie : à droite du texte, il le couvrait
		count.AnchorPoint = Vector2.new(1, 1)
		count.Position = UDim2.new(0, cfg.Thumb + 6, 1, -2)
		count.ZIndex = 3

		local eat = UIKit.Button("buy", Strings.get("Berry.Eat"), cfg.Button.Width, cfg.Button.Height)
		eat.Root.Name = "Eat"
		eat.Root.AnchorPoint = Vector2.new(1, 0.5)
		eat.Root.Position = UDim2.new(1, -6, 0.5, -3)
		eat.Root.Parent = frame
		eat.Face.Activated:Connect(function()
			local stock, active = counts()
			if active[berry.Kind] == berry.Id then
				return
			end
			local refusal = if (stock[berry.Id] or 0) <= 0
				then "None"
				elseif (active[berry.Kind] or "") ~= "" then berry.Kind
				else nil
			if not refusal then
				if asking then
					return -- un double clic ne mange pas deux fois
				end
				asking = true
				BerryController:Predict(berry.Id) -- la scène part au clic
				local result = Actions.invoke("EatBerry", berry.Id)
				asking = false
				if result.ok then
					return -- les autres joueurs la voient quand le serveur l'a validée (BerryController)
				end
				BerryController:Cancel(berry.Id)
				refusal = if result.reason == "BerryActive"
					then berry.Kind
					elseif result.reason == "Tutorial" then "Tutorial"
					else "None"
			end
			UIKit.playSound("error_buzz")
			UIKit.shake(eat.Root)
			UIKit.Toast(Strings.get(`Berry.Refuse.{refusal}`), "error")
		end)

		table.insert(rows, {
			Berry = berry,
			Frame = frame,
			Glow = glow,
			Count = count,
			Eat = eat,
			Fade = { view.Frame, name, effect, count },
		})
	end

	local shop = UIKit.Button("primary", Strings.get("Berry.Get"), inner, cfg.Footer - 8)
	shop.Root.Name = "Shop"
	shop.Root.AnchorPoint = Vector2.new(0, 1)
	shop.Root.Position = UDim2.new(0, cfg.Pad, 1, -cfg.Pad)
	shop.Root.Parent = root
	shop.Face.Activated:Connect(onShop)

	local panel = { Root = root, Shown = shown, Hidden = hidden } :: Panel

	function panel:Refresh()
		local stock, active = counts()
		for _, row in rows do
			local berry = row.Berry
			local owned = math.max(0, math.floor(tonumber(stock[berry.Id]) or 0))
			local isActive = active[berry.Kind] == berry.Id
			local blocked = not isActive and (active[berry.Kind] or "") ~= ""
			row.Count.Text = Strings.get("Shop.Count", { n = owned })
			row.Glow.Enabled = isActive
			row.Eat:SetText(Strings.get(if isActive then "Berry.Ready.Short" else "Berry.Eat"))
			row.Eat:SetVariant(if isActive then "equipped" elseif owned > 0 and not blocked then "buy" else "idle")
			local dim = owned == 0 and not isActive
			local fade = if dim then cfg.Dim else 0
			for _, object in row.Fade do
				if object:IsA("ViewportFrame") then
					object.ImageTransparency = fade
				elseif object:IsA("TextLabel") then
					for _, layer in layers(object) do
						layer.TextTransparency = fade
						local stroke = layer:FindFirstChildOfClass("UIStroke")
						if stroke then
							stroke.Transparency = fade
						end
					end
				end
			end
		end
	end

	DataController.Changed:Connect(function(key: string)
		if key == "Berries" or key == "BerryActive" then
			panel:Refresh()
		end
	end)
	panel:Refresh()
	return panel
end

return BerryPanel
