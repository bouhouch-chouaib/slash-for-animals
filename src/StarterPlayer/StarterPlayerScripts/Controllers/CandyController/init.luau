--!strict
-- Machine du pôle Nord dans le lobby (doc 13 §6, Config/CandyMachine) : son panneau, sa glace (jusqu'à l'étape 2 de
-- l'event, puis elle fond sous les yeux du joueur), son prompt et son menu. Quand le serveur a accepté un animal, la
-- scène (Show) le fait entrer d'un côté et ressortir de l'autre en sucre d'orge.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Config.CandyMachine)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local Theme = require(ReplicatedStorage.Config.Theme)
local Strings = require(ReplicatedStorage.Shared.Strings)
local ChestController = require(script.Parent.ChestController)
local DataController = require(script.Parent.DataController)
local SeasonController = require(script.Parent.SeasonController)
local SoundController = require(script.Parent.SoundController)
local Fx = require(script.Parent.ThrowController.Fx)
local UIController = require(script.Parent.UIController)
local Menu = require(script.Parent.UIController.CandyMachine)
local Show = require(script.Show)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

type Machine = {
	Model: Model,
	Base: CFrame, -- son pied, regard vers -Z
	Ice: BasePart?,
	IceLook: number, -- transparence de la glace
	Prompt: ProximityPrompt,
	Sign: BillboardGui,
	Line: TextLabel,
}

local MENU = "CandyMachine"
local CHECK_SECONDS = 0.2

local CandyController = {}

local machine: Machine? = nil
local thawed = false

local function open(): boolean
	return Workspace:GetAttribute("Season") == Config.Season
		and (tonumber(Workspace:GetAttribute("SeasonStage")) or 0) >= Config.Stage
end

local function rootOf(): BasePart?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function refresh()
	local item = machine
	if item then
		local busy = ChestController:IsPlaying()
		item.Prompt.Enabled = open() and not busy and not UIController:IsOpen(MENU) and not DataController:InTutorial()
		item.Sign.Enabled = not busy
		item.Line.Text =
			Strings.get(if open() then "Candy.Open" else "Candy.Frozen", { n = Config.Cost, mult = Rolls.CandyMult })
	end
end

-- Nom de la machine, et ce qu'elle demande ou quand elle dégèle
local function signOver(parent: BasePart): (BillboardGui, TextLabel)
	local cfg = Config.Sign
	local gui = Instance.new("BillboardGui")
	gui.Name = "Sign"
	gui.Adornee = parent
	gui.Size = UDim2.fromScale(cfg.Width, cfg.Tall)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 0, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = cfg.MaxDistance
	local title = UIKit.label({
		Name = "Title",
		Text = Strings.get("Candy.Machine"),
		Font = Theme.Fonts.Button,
		Size = UDim2.fromScale(1, 0.56),
		Stroke = 3,
		Parent = gui,
	})
	title.TextColor3 = Color3.new(1, 1, 1)
	UIKit.gradient(title, { "#FFFFFF", "#FF9AA6" }, 90)
	local line = UIKit.label({
		Name = "Line",
		Font = Theme.Fonts.Button,
		Color = "#A9ECFF",
		Size = UDim2.fromScale(1, 0.38),
		Stroke = 3,
		Parent = gui,
	})
	line.Position = UDim2.fromScale(0, 0.58)
	gui.Parent = parent
	return gui, line
end

-- La glace craque et fond : la machine tremble, des éclats tombent, la vapeur monte
local function melt(item: Machine)
	local cfg = Config.Thaw
	local ice = item.Ice
	if not ice then
		return
	end
	SoundController:Play("machine_thaw", ice)
	UIKit.Toast(Strings.get("Candy.Thawed"), "announce", {
		Icon = "Candy",
		Detail = Strings.get("Candy.ThawedText", { mult = Rolls.CandyMult }),
	})
	TweenService:Create(ice, TweenInfo.new(cfg.Seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Transparency = 1,
	}):Play()
	local rest = item.Base
	local startedAt, dropped = os.clock(), 0
	while item.Model.Parent do
		local u = (os.clock() - startedAt) / cfg.Seconds
		if u >= 1 then
			break
		end
		local force = math.sin(u * math.pi) * cfg.Shake
		item.Model:PivotTo(rest * CFrame.new((math.random() - 0.5) * force, 0, (math.random() - 0.5) * force))
		while dropped < u * cfg.Drops do
			dropped += 1
			local side = (math.random() * 2 - 1) * 8
			local at = (item.Base * CFrame.new(side, 1 + math.random() * 5, -4 - math.random() * 1.5)).Position
			Fx.burst(at, ice.Color, 2, 0.5)
			if dropped % 3 == 0 then
				Show.puff(at, Color3.fromHex(cfg.Steam), 1, 1.6)
			end
		end
		RunService.RenderStepped:Wait()
	end
	if item.Model.Parent then
		item.Model:PivotTo(rest)
	end
end

-- La glace selon l'étape. `live` : elle fond devant le joueur au lieu de disparaître
local function settle(live: boolean)
	local item = machine
	local now = open()
	if item and item.Ice then
		if now and not thawed and live then
			task.spawn(melt, item)
		else
			item.Ice.Transparency = if now then 1 else item.IceLook
		end
	end
	thawed = now
	refresh()
end

local function bind()
	machine = nil
	local model = SeasonController:Find(Config.Prop)
	if not model then
		UIController:Close(MENU)
		return
	end
	local base = model:GetPivot()
	-- Hors du modèle : la scène le fait bondir, eux restent en place
	local spot = Instance.new("Part")
	spot.Name = "CandySpot"
	spot.Size = Vector3.one
	spot.Transparency = 1
	spot.Anchored = true
	spot.CanCollide = false
	spot.CanQuery = false
	spot.CanTouch = false
	spot.CFrame = base * CFrame.new(0, 3, -Config.Front + 2)
	spot.Parent = model.Parent
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CandyPrompt"
	prompt.Style = Enum.ProximityPromptStyle.Custom -- dessiné par PromptController
	prompt.ActionText = Strings.get("Prompt.CandyMachine")
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Config.PromptDistance
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.Triggered:Connect(function()
		UIController:Open(MENU)
	end)
	prompt.Parent = spot

	local above = spot:Clone()
	above:ClearAllChildren()
	above.Name = "CandySign"
	above.CFrame = base * CFrame.new(0, Config.Sign.Height, 0)
	above.Parent = model.Parent
	local sign, line = signOver(above)

	local ice = model:FindFirstChild("Ice", true)
	machine = {
		Model = model,
		Base = base,
		Ice = if ice and ice:IsA("BasePart") then ice else nil,
		IceLook = if ice and ice:IsA("BasePart") then ice.Transparency else 0,
		Prompt = prompt,
		Sign = sign,
		Line = line,
	}
	settle(false)
end

-- Le serveur a dit oui : la scène, puis le joueur reprend la main
local function dip(record: any)
	local item = machine
	if not item then
		return
	end
	ChestController:Perform(item.Base.Position, Config.Scene.HideRadius, function(): () -> ()
		refresh()
		return Show.play(item.Model, item.Base, record)
	end)
	refresh()
end

-- S'éloigner ferme le menu
local function watchDistance()
	while true do
		task.wait(CHECK_SECONDS)
		local item = machine
		if UIController:IsOpen(MENU) then
			local root = rootOf()
			local away = root and item and (root.Position - item.Base.Position) * Vector3.new(1, 0, 1)
			if not away or away.Magnitude > Config.LeaveDistance or not open() then
				UIController:Close(MENU)
			end
		end
	end
end

function CandyController:Start()
	SeasonController.Placed:Connect(bind)
	bind()
	Workspace:GetAttributeChangedSignal("SeasonStage"):Connect(function()
		settle(true)
	end)
	UIController.Opened:Connect(refresh)
	UIController.Closed:Connect(refresh)
	DataController.Loaded:Connect(refresh)
	DataController.Changed:Connect(function(key: string)
		if key == "TutorialStep" then
			refresh()
		end
	end)
	Menu.Dipped:Connect(dip)
	watchDistance()
end

return CandyController
