--!strict
-- Portail du boss dans le lobby (Config/Boss.Portal) : fermé avec son compte à rebours, ouvert avec la touche pour entrer,
-- et les annonces. Chaque joueur dessine le sien, d'après les heures publiées par le serveur (BossService/Schedule) : celui
-- qui est dans le tutoriel n'en voit rien. Le modèle : Assets/NewYear/NewYearPortal (pivot au sol, face vers -Z ; ses pièces
-- « Veil » ne se voient qu'ouvert), sinon un portail provisoire en blocs.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Boss = require(ReplicatedStorage.Config.Boss)
local Quests = require(ReplicatedStorage.Config.Quests)
local Theme = require(ReplicatedStorage.Config.Theme)
local World = require(ReplicatedStorage.Config.World)
local BossMath = require(ReplicatedStorage.Shared.BossMath)
local BossWave = require(ReplicatedStorage.Shared.BossWave)
local QuestMath = require(ReplicatedStorage.Shared.QuestMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local DataController = require(script.Parent.Parent.DataController)
local SoundController = require(script.Parent.Parent.SoundController)
local UIController = require(script.Parent.Parent.UIController)

local UIKit = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

type Door = {
	Model: Model,
	Veils: { [BasePart]: number }, -- et leur transparence, portail ouvert
	Prompt: ProximityPrompt,
	Sign: BillboardGui,
	Line: TextLabel,
	Eggs: TextLabel,
}

local TICK = 0.2
local WOOD, LIGHT = "#8A5A34", "#8FE3FF" -- portail provisoire

local Portal = {}

local cfg = Boss.Portal
local look = Theme.Boss.Portal

local function clockText(seconds: number): string
	local left = math.max(math.ceil(seconds), 0)
	return string.format("%d:%02d", left // 60, left % 60)
end

local function place(): CFrame
	return CFrame.new(cfg.X, World.Hub.FloorY, cfg.Z) * CFrame.Angles(0, math.rad(cfg.Yaw), 0)
end

local function block(parent: Instance, name: string, size: Vector3, cframe: CFrame, hex: string): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = Color3.fromHex(hex)
	part.Material = Enum.Material.SmoothPlastic
	part.Parent = parent
	return part
end

local function standIn(ground: CFrame): Model
	local model = Instance.new("Model")
	for side = -1, 1, 2 do
		block(model, "Pillar", Vector3.new(2, 12, 2), ground * CFrame.new(side * 5, 6, 0), WOOD)
	end
	block(model, "Top", Vector3.new(14, 2, 2.4), ground * CFrame.new(0, 13, 0), WOOD)
	local veil = block(model, "Veil", Vector3.new(8, 12, 0.4), ground * CFrame.new(0, 6, 0), LIGHT)
	veil.Material = Enum.Material.Neon
	veil.Transparency = 0.35
	return model
end

local function line(parent: Instance, name: string, y: number, height: number, hex: string): TextLabel
	local label = UIKit.label({
		Name = name,
		Font = Theme.Fonts.Button,
		Color = hex,
		Size = UDim2.fromScale(1, height),
		Stroke = 3,
		Parent = parent,
	})
	label.Position = UDim2.fromScale(0, y)
	return label
end

local function build(enter: () -> ()): Door
	local ground = place()
	local folder = ReplicatedStorage.Assets:FindFirstChild("NewYear")
	local source = folder and folder:FindFirstChild("NewYearPortal")
	local model: Model
	if source and source:IsA("Model") then
		model = source:Clone()
		model:PivotTo(ground)
	else
		model = standIn(ground)
	end
	model.Name = "BossPortal"
	local veils: { [BasePart]: number } = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
			if part.Name == "Veil" then
				veils[part] = part.Transparency
			end
		end
	end

	-- Hors des pièces du modèle : la touche et le panneau restent à leur place, quel qu'il soit
	local spot = block(model, "Spot", Vector3.one, ground * CFrame.new(0, 3, -cfg.Front), LIGHT)
	spot.Transparency = 1
	spot.Anchored = true
	spot.CanCollide, spot.CanTouch, spot.CanQuery = false, false, false
	local prompt = Instance.new("ProximityPrompt")
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.ActionText = Strings.get("Boss.Enter")
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = cfg.Distance
	prompt.Enabled = false
	prompt.Triggered:Connect(enter)
	prompt.Parent = spot

	local sign = Instance.new("BillboardGui")
	sign.Name = "Sign"
	sign.Adornee = spot
	sign.Size = UDim2.fromScale(look.Width, look.Tall)
	sign.StudsOffsetWorldSpace = ground.Position + Vector3.yAxis * look.Height - spot.Position
	sign.LightInfluence = 0
	sign.MaxDistance = look.MaxDistance
	line(sign, "Title", 0, 0.36, look.Title).Text = Strings.get("Boss.Name")
	local door: Door = {
		Model = model,
		Veils = veils,
		Prompt = prompt,
		Sign = sign,
		Line = line(sign, "Line", 0.36, 0.38, look.Closed),
		Eggs = line(sign, "Eggs", 0.76, 0.24, look.Eggs),
	}
	sign.Parent = spot
	model.Parent = Workspace
	return door
end

local function hour(name: string): number
	return tonumber(Workspace:GetAttribute(name)) or 0
end

local function today(): number
	return QuestMath.day(math.floor(Workspace:GetServerTimeNow()), Quests.DaySeconds)
end

local function announce(key: string, detail: string, args: { [string]: any }?)
	SoundController:Play(Boss.Sounds.Open)
	UIKit.Toast(Strings.get(key), "announce", { Icon = "Egg", Detail = Strings.get(detail, args), Stay = look.Stay })
end

-- `enter` : le joueur passe le portail ; `fighting` : il est déjà dans un combat
function Portal.start(enter: () -> (), fighting: () -> boolean)
	local door: Door? = nil
	local toldSoon, toldOpen = 0, 0
	while true do
		local now = Workspace:GetServerTimeNow()
		local nextAt, openUntil = hour("BossNextAt"), hour("BossOpenUntil")
		local open = now < openUntil
		local wanted = (open or nextAt > 0) and DataController:IsLoaded() and not DataController:InTutorial()
		if wanted and not door then
			door = build(enter)
		elseif door and not wanted then
			door.Model:Destroy()
			door = nil
		end
		local free = not fighting() and not UIController:IsBusy()
		if door then
			door.Prompt.Enabled = open and free and UIController:Current() == nil
			door.Sign.Enabled = free
			door.Line.Text = Strings.get(
				if open then "Boss.PortalOpen" else "Boss.PortalIn",
				{ time = clockText((if open then openUntil else nextAt) - now) }
			)
			door.Line.TextColor3 = UIKit.hex(if open then look.Open else look.Closed)
			door.Eggs.Text = Strings.get("Boss.BigToday", {
				n = BossMath.bigToday(DataController:Get("Boss"), today()),
				max = Boss.BigPerDay,
			})
			for veil, transparency in door.Veils do
				veil.Transparency = if open then transparency else 1
			end
			-- Pendant une scène, l'annonce attend ; elle se perd si son moment est passé
			-- Les vagues le gardent ouvert plus longtemps : c'est la même ouverture, annoncée une seule fois
			local new = openUntil - toldOpen
				> Boss.Flow.LoadSeconds + Boss.Flow.ReadySeconds + BossWave.longest(Boss) + 1
			if open and not new then
				toldOpen = openUntil
			elseif free and open then
				toldOpen = openUntil
				if openUntil - now > look.TooLate then
					announce("Boss.Opened", "Boss.OpenedText", { n = math.ceil(openUntil - now) })
				end
			elseif free and not open and nextAt - now <= cfg.Soon and nextAt ~= toldSoon then
				toldSoon = nextAt
				if nextAt - now > look.TooLate then
					announce("Boss.Soon", "Boss.SoonText", { n = math.ceil(nextAt - now) })
				end
			end
		end
		task.wait(TICK)
	end
end

return Portal
