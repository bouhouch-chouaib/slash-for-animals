--!strict
-- « Admin abuse » chez le joueur (doc 02 §14) : grande bannière en travers de l'écran pour chaque cadeau ou annonce du
-- créateur (remote AdminEvent, AdminService). Une à la fois ; elles attendent la fin d'une scène ou d'un menu, et se taisent pendant
-- le tutoriel (le cadeau est donné quand même). Le temps de chance restant est affiché par HudController.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AdminAbuse = require(ReplicatedStorage.Config.AdminAbuse)
local Berries = require(ReplicatedStorage.Config.Berries)
local Products = require(ReplicatedStorage.Config.Products)
local Theme = require(ReplicatedStorage.Config.Theme)
local Net = require(ReplicatedStorage.Shared.Net)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.DataController)
local LightingController = require(script.Parent.LightingController)
local SoundController = require(script.Parent.SoundController)
local UIController = require(script.Parent.UIController)

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))
local Format = require(UI:WaitForChild("Format"))

local RETRY = 0.25 -- une bannière retenue réessaie toutes les … (s)

type Banner = { Over: string, Main: string, Detail: string?, Look: string }

local AdminController = {}

local queue: { { Until: number, Banner: Banner } } = {}
local showing = false

-- Une scène, un menu, une popup ou le titre de la météo occupe l'écran
local function busy(): boolean
	return UIController:IsBusy()
		or LightingController:HasMood()
		or UIKit.panelOpen()
		or UIKit.popupOpen()
		or playerGui:FindFirstChild("WeatherBanner") ~= nil
end

local function read(message: any): Banner?
	if type(message) ~= "table" or type(message.by) ~= "string" then
		return nil
	end
	local kind = message.kind
	local gift = Strings.get("Admin.Gift", { by = message.by })
	local event = Strings.get("Admin.Event", { by = message.by })
	if kind == "Cash" then
		return {
			Over = gift,
			Main = `+{Format.money(message.cash)}`,
			Detail = Strings.get("Admin.Cash.Detail"),
			Look = kind,
		}
	elseif kind == "Berry" and Berries.ById[message.id] then
		return {
			Over = gift,
			Main = Strings.get("Admin.Berry", { n = message.count, name = Strings.get(`Berry.{message.id}`) }),
			Detail = Strings.get("Admin.Berry.Detail"),
			Look = kind,
		}
	elseif kind == "Boost" then
		return {
			Over = gift,
			Main = Strings.get("Admin.Boost", { mult = Products.BoostMult }),
			Detail = Strings.get("Admin.Boost.Detail", { n = message.minutes }),
			Look = kind,
		}
	elseif kind == "Luck" then
		return {
			Over = event,
			Main = Strings.get("Admin.Luck", { mult = message.mult }),
			Detail = Strings.get("Admin.Luck.Detail", { n = message.minutes }),
			Look = kind,
		}
	elseif kind == "Rain" then
		return { Over = event, Main = Strings.get("Admin.Rain"), Detail = Strings.get("Admin.Rain.Detail"), Look = kind }
	elseif kind == "Say" and type(message.text) == "string" then
		return { Over = Strings.get("Admin.Say", { by = message.by }), Main = message.text, Look = kind }
	end
	return nil
end

local function play(banner: Banner)
	local cfg, motion = Theme.Admin, Theme.Motion
	local look = cfg.Looks[banner.Look]
	local gui = UIKit.screen("AdminBanner", cfg.Order)
	UIKit.bleed(gui)
	local room = UIKit.room(cfg.Width)
	local root = UIKit.frame(gui, "Root", UDim2.fromOffset(Theme.Design.Width, cfg.Band))
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, cfg.Y)
	UIKit.autoScale(root)

	-- Bande plus large que l'écran, fondue aux deux bouts, comme celle de la météo
	local band = UIKit.frame(root, "Band", UDim2.fromScale(1.3, 0), "#FFFFFF")
	band.AnchorPoint = Vector2.new(0.5, 0.5)
	band.Position = UDim2.fromScale(0.5, 0.5)
	local paint = UIKit.gradient(band, { look.Dark, look.Main, look.Dark }, 0)
	paint.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.28, 0.15),
		NumberSequenceKeypoint.new(0.72, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})

	local content = UIKit.frame(root, "Content", UDim2.fromScale(1, 1))
	content.AnchorPoint = Vector2.new(0.5, 0.5)
	content.Position = UDim2.fromScale(0.5, 0.5)
	local pop = Instance.new("UIScale")
	pop.Scale = 0
	pop.Parent = content

	local over = UIKit.chunkyLabel({
		Name = "Over",
		Text = banner.Over,
		TextSize = (UIKit.fitText(banner.Over, cfg.Over, cfg.Min, room)),
		Color = look.Light,
		Size = UDim2.new(1, 0, 0, cfg.Over * 1.2),
		Parent = content,
	})
	over.Position = UDim2.fromOffset(0, cfg.Pad)

	-- Une ligne ; un long message passe sur deux, plus petites
	local size, width = UIKit.fitText(banner.Main, cfg.Main, cfg.Lines, room)
	if width >= room then
		size = (UIKit.fitText(banner.Main, cfg.Lines, cfg.Min, room * 1.8))
	end
	local main = UIKit.label({
		Name = "Main",
		Text = banner.Main,
		Font = Theme.Fonts.Button,
		TextSize = size,
		Stroke = cfg.Stroke,
		Size = UDim2.fromOffset(room, cfg.MainHeight),
		Parent = content,
	})
	main.TextWrapped = true
	main.AnchorPoint = Vector2.new(0.5, 0)
	main.Position = UDim2.new(0.5, 0, 0, cfg.Pad + cfg.Over * 1.2)

	if banner.Detail then
		local detail = UIKit.chunkyLabel({
			Name = "Detail",
			Text = banner.Detail,
			TextSize = (UIKit.fitText(banner.Detail, cfg.Detail, cfg.Min, room)),
			Size = UDim2.new(1, 0, 0, cfg.Detail * 1.2),
			Parent = content,
		})
		detail.Position = UDim2.new(0, 0, 1, -cfg.Pad - cfg.Detail * 1.2)
	end

	SoundController:Play(AdminAbuse.Sounds[banner.Look])
	UIKit.tween(band, motion.Open, { Size = UDim2.fromScale(1.3, 1) }, Enum.EasingStyle.Back)
	task.wait(0.08)
	UIKit.tween(pop, motion.Open * 1.5, { Scale = 1 }, Enum.EasingStyle.Back)
	-- Une scène commence : la bannière lui laisse la place
	local stopAt = os.clock() + (if banner.Look == "Say" then cfg.SaySeconds else cfg.Seconds)
	while os.clock() < stopAt and not (UIController:IsBusy() or LightingController:HasMood()) do
		task.wait()
	end
	UIKit.tween(pop, motion.Close, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	UIKit.tween(band, motion.Close, { Size = UDim2.fromScale(1.3, 0) })
	task.wait(motion.Close + 0.05)
	gui:Destroy()
end

local function run()
	if showing then
		return
	end
	showing = true
	while queue[1] do
		if os.clock() > queue[1].Until then
			table.remove(queue, 1)
		elseif busy() then
			task.wait(RETRY)
		else
			local item = table.remove(queue, 1)
			if item then
				play(item.Banner)
			end
		end
	end
	showing = false
end

function AdminController:Start()
	Net.event("AdminEvent").OnClientEvent:Connect(function(message: any)
		local banner = read(message)
		if banner and not DataController:InTutorial() then
			table.insert(queue, { Until = os.clock() + Theme.Admin.Wait, Banner = banner })
			run()
		end
	end)
end

return AdminController
