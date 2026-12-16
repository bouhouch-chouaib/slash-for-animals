--!strict
-- « WELCOME BACK! » (doc 04 §4.8) : ce que les animaux ont rapporté pendant l'absence du joueur, et le bouton qui le
-- verse (OfflineService). Il s'ouvre seul à la connexion, dès que l'écran est libre. Le fermer autrement (une séquence,
-- un toucher à côté sur téléphone) encaisse aussi : jamais d'argent perdu par mégarde.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PlotConfig = require(ReplicatedStorage.Config.Plot)
local Theme = require(ReplicatedStorage.Config.Theme)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.Parent.DataController)
local PurchaseController = require(script.Parent.Parent.PurchaseController)
local Actions = require(script.Parent.Actions)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Format = require(UI:WaitForChild("Format"))
local Icons = require(UI:WaitForChild("Icons"))
local ScreenFade = require(UI:WaitForChild("ScreenFade"))
local UIKit = require(UI:WaitForChild("UIKit"))

local NAME = "WelcomeBack"
local RETRY_SECONDS = 0.5

local WelcomeBack = {}

local waiting = false

local function pending(): { Cash: number, Seconds: number, Capped: boolean }?
	local offline = DataController:Get("Offline")
	return if type(offline) == "table" and offline.Cash > 0 then offline else nil
end

-- Des billets jaillissent du bouton et filent vers le compteur d'argent
local function flyBills(from: Vector2)
	local cfg = Theme.WelcomeBack.Bills
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui
	local target = playerGui:FindFirstChild("Hud") and playerGui:FindFirstChild("Hud"):FindFirstChild("Cash", true)
	if not target or not target:IsA("GuiObject") then
		return
	end
	local goal = target.AbsolutePosition + Vector2.new(target.AbsoluteSize.Y, target.AbsoluteSize.Y) / 2
	local gui = UIKit.screen("WelcomeBills", cfg.Order)
	local inset = gui.AbsolutePosition
	local size = cfg.Size * UIKit.screenScale()
	for index = 1, cfg.Count do
		local bill = Icons.build("Cash", size)
		bill.AnchorPoint = Vector2.new(0.5, 0.5)
		bill.Position = UDim2.fromOffset(from.X - inset.X, from.Y - inset.Y)
		bill.Rotation = math.random(-40, 40)
		bill.Parent = gui
		local angle = index / cfg.Count * 2 * math.pi
		local spread = cfg.Spread * UIKit.screenScale() * (0.6 + math.random() * 0.4)
		UIKit.tween(bill, cfg.BurstSeconds, {
			Position = bill.Position + UDim2.fromOffset(math.cos(angle) * spread, math.sin(angle) * spread * 0.6),
		})
		task.delay(cfg.BurstSeconds + index * cfg.Stagger, function()
			local fly = UIKit.tween(bill, cfg.FlySeconds, {
				Position = UDim2.fromOffset(goal.X - inset.X, goal.Y - inset.Y),
				Rotation = 0,
				Size = UDim2.fromOffset(size * 0.6, size * 0.6),
			}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			fly.Completed:Wait()
			UIKit.playSound("coin_tick")
			bill:Destroy()
		end)
	end
	task.delay(cfg.BurstSeconds + cfg.Count * cfg.Stagger + cfg.FlySeconds + 0.5, function()
		gui:Destroy()
	end)
end

function WelcomeBack.build(_ui: any): { Panel: UIKit.Panel }
	local cfg = Theme.WelcomeBack
	local panel = UIKit.Panel({
		Name = NAME,
		Title = Strings.get("Offline.Title"),
		Icon = "Cash",
		Header = Theme.Headers.WelcomeBack,
		Size = cfg.Size,
		Look = cfg.Look,
	})
	-- Titre centré, sans croix : le gros bouton est la seule sortie
	local cross = panel.Header:FindFirstChild("Close")
	if cross and cross:IsA("GuiObject") then
		cross.Visible = false
	end
	panel.Title.Size = UDim2.fromScale(1, 1)
	panel.Title.Position = UDim2.new()
	panel.Title.TextXAlignment = Enum.TextXAlignment.Center

	local body = panel.Body
	local function line(name: string, y: number, size: number): TextLabel
		local label = UIKit.chunkyLabel({
			Name = name,
			TextSize = size,
			Size = UDim2.new(1, 0, 0, size + 8),
			Parent = body,
		})
		label.Position = UDim2.fromOffset(0, y)
		return label
	end
	local hint = line("Hint", cfg.HintY, cfg.HintSize)
	local hintText = Strings.get("Offline.Hint")
	hint.Text = hintText
	hint.TextSize = UIKit.fitText(hintText, cfg.HintSize, 18, panel.Size.X - 56)

	-- Le gain, sur une bande verte qui s'efface vers les bords
	local band = UIKit.frame(body, "Band", UDim2.new(1, 32, 0, cfg.BandHeight), Theme.Colors.Cash)
	band.Position = UDim2.fromOffset(-16, cfg.BandY)
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, cfg.BandTransparency),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = band
	local row = UIKit.frame(band, "Row", UDim2.fromScale(1, 1))
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 18)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = row
	local icon = Icons.build("Cash", cfg.Icon)
	icon.LayoutOrder = 1
	icon.Parent = row
	local amount = UIKit.chunkyLabel({
		Name = "Amount",
		TextSize = cfg.AmountSize,
		Color = Theme.Colors.Cash,
		Size = UDim2.fromOffset(0, cfg.BandHeight),
		Parent = row,
	})
	amount.AutomaticSize = Enum.AutomaticSize.X
	amount.LayoutOrder = 2
	local amountScale = Instance.new("UIScale")
	amountScale.Parent = amount

	local away = line("Away", cfg.AwayY, cfg.AwaySize)
	local claim = UIKit.Button("buy", Strings.get("Offline.Claim"), cfg.Button.X, cfg.Button.Y)
	claim.Root.Name = "Claim"
	claim.Root.AnchorPoint = Vector2.new(0.5, 1)
	claim.Root.Position = UDim2.new(0.5, 0, 1, -cfg.ButtonBottom)
	claim.Root.Parent = body

	-- x2 : à côté, si l'achat peut être proposé. Le serveur verse tout d'un coup, et le panneau se ferme.
	local double = PurchaseController:Button("OfflineDouble", cfg.Double.X, cfg.Double.Y, Strings.get("Offline.Double"))
	double.Root.Name = "Double"
	double.Root.AnchorPoint = Vector2.new(1, 1)
	double.Root.Position = UDim2.new(1, -cfg.Side, 1, -cfg.ButtonBottom)
	double.Root.Parent = body
	local function placeButtons()
		local offered = PurchaseController:CanOffer("OfflineDouble")
		double.Root.Visible = offered
		claim.Root.AnchorPoint = Vector2.new(if offered then 0 else 0.5, 1)
		claim.Root.Position = if offered
			then UDim2.new(0, cfg.Side, 1, -cfg.ButtonBottom)
			else UDim2.new(0.5, 0, 1, -cfg.ButtonBottom)
	end
	PurchaseController.Delivered:Connect(function(id: string)
		if id == "OfflineDouble" and panel.IsOpen then
			flyBills(double.Face.AbsolutePosition + double.Face.AbsoluteSize / 2)
			panel:Close()
		end
	end)

	-- Le montant monte de zéro jusqu'au gain
	local counting: RBXScriptConnection? = nil
	local function stopCounting()
		if counting then
			counting:Disconnect()
			counting = nil
		end
	end
	local function refresh()
		local gain = pending()
		if not gain then
			return
		end
		local time = Format.duration(gain.Seconds)
		away.Text = if gain.Capped
			then Strings.get("Offline.AwayMax", {
				time = time,
				max = Format.duration(PlotConfig.Offline.MaxSeconds),
			})
			else Strings.get("Offline.Away", { time = time })
		stopCounting()
		local start = os.clock()
		counting = RunService.RenderStepped:Connect(function()
			local t = math.min((os.clock() - start) / cfg.CountSeconds, 1)
			amount.Text = Format.money(gain.Cash * (1 - (1 - t) ^ 3))
			if t >= 1 then
				stopCounting()
				UIKit.pulse(amountScale)
			end
		end)
	end

	panel.OnOpen = function()
		placeButtons()
		refresh()
	end
	panel.OnClose = function()
		stopCounting()
		if not pending() then
			return
		end
		local from = claim.Face.AbsolutePosition + claim.Face.AbsoluteSize / 2
		task.spawn(function()
			local result = Actions.invoke("ClaimOffline")
			if result.ok then
				UIKit.playSound("purchase_success")
				UIKit.Toast(`+{Format.money(result.cash)}`, "success", { Icon = "Cash" })
				flyBills(from)
			elseif result.reason ~= "NothingToClaim" then
				Actions.refuse(result.reason, nil) -- le gain reste en attente sur le serveur
			end
		end)
	end
	claim.Face.Activated:Connect(function()
		panel:Close()
	end)

	return { Panel = panel }
end

-- Ouvre le panneau dès que l'écran est libre
local function offer(ui: any)
	if waiting or ui:IsOpen(NAME) or not pending() then
		return
	end
	waiting = true
	task.spawn(function()
		task.wait(Theme.WelcomeBack.Delay)
		while DataController:InTutorial() or ui:IsBusy() or ui:Current() ~= nil or ScreenFade.isShown() do
			task.wait(RETRY_SECONDS)
		end
		waiting = false
		if pending() then
			ui:Open(NAME)
		end
	end)
end

function WelcomeBack.start(ui: any)
	DataController.Loaded:Connect(function()
		offer(ui)
	end)
	DataController.Changed:Connect(function(key: string)
		if key == "Offline" then
			offer(ui)
		end
	end)
	offer(ui)
end

return WelcomeBack
