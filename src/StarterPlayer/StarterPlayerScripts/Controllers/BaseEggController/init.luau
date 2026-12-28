--!strict
-- L'œuf du jour, côté client (doc 02 §14, Config/BaseEgg) : posé devant sa base, une silhouette avec un « ? » dans son
-- aura manga, qui remue de temps en temps sous sa flamme et son compte à rebours. Prêt, il s'agite et s'ouvre à la touche
-- E. Un nouvel œuf chaque jour, plus grand et plus agité quand la flamme dure. Dessiné chez son joueur seulement ; l'heure
-- ne sert ici qu'à l'affichage (DailyController, DailyService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Config.BaseEgg)
local Theme = require(ReplicatedStorage.Config.Theme)
local World = require(ReplicatedStorage.Config.World)
local Strings = require(ReplicatedStorage.Shared.Strings)
local ChestController = require(script.Parent.ChestController)
local DailyController = require(script.Parent.DailyController)
local PlotController = require(script.Parent.PlotController)
local SoundController = require(script.Parent.SoundController)
local Fx = require(script.Parent.ThrowController.Fx)

local Aura = require(script.Aura)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local Icons = require(UI:WaitForChild("Icons"))
local UIKit = require(UI:WaitForChild("UIKit"))

type Egg = {
	Id: string,
	Lit: number, -- jours de flamme quand il a été posé
	Height: number,
	Folder: Folder,
	Model: Model,
	Rest: CFrame,
	Scale: number,
	Mark: BillboardGui,
	MarkAt: Attachment,
	Born: number,
	Aura: Aura.Aura,
	Prompt: ProximityPrompt,
	Write: (lit: number, left: number) -> (),
}

local STEP = 0.25

local BaseEggController = {}

local egg: Egg? = nil
local function clock(seconds: number): string
	local whole = math.ceil(seconds)
	return string.format("%02d:%02d:%02d", whole // 3600, whole // 60 % 60, whole % 60)
end

-- Pied de l'œuf, sa face avant vers le canyon ; nil tant que la base n'est pas arrivée
local function spotOf(): CFrame?
	local plot = PlotController:GetOwnPlot()
	local floor = plot and plot.PrimaryPart
	if not floor then
		return nil
	end
	local at = floor.CFrame * Vector3.new(Config.Spot.X, 0, -World.Hub.PlotSize / 2 - Config.Spot.Front)
	return CFrame.new(at.X, World.Hub.FloorY, at.Z) * floor.CFrame.Rotation
end

local function shellModel(look: any): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local eggs = assets and assets:FindFirstChild("Eggs")
	local asset = eggs and eggs:FindFirstChild(look.Model)
	if not asset or not asset:IsA("Model") then
		return nil
	end
	local copy = asset:Clone()
	copy.Name = "BaseEgg"
	for _, item in copy:GetDescendants() do
		if item:IsA("SurfaceAppearance") or item:IsA("Decal") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Color = Color3.fromHex(look.Body)
			item.Material = Enum.Material.SmoothPlastic
			item.Anchored = true
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
			if item:IsA("MeshPart") then
				item.TextureID = ""
			end
		end
	end
	return copy
end

local function billboard(parent: Instance, name: string, width: number, height: number): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = name
	gui.Size = UDim2.fromScale(width, height)
	gui.LightInfluence = 0
	gui.MaxDistance = Config.Sign.MaxDistance
	gui.Parent = parent
	return gui
end

local function line(gui: BillboardGui, name: string, y: number, height: number, color: string): TextLabel
	local label = UIKit.label({
		Name = name,
		Font = Theme.Fonts.Button,
		Color = color,
		Stroke = Theme.PlotBadge.Outline,
		Size = UDim2.fromScale(1, height),
		Parent = gui,
	})
	label.TextScaled = true
	label.Position = UDim2.fromScale(0, y)
	return label
end

local function build(id: string, rest: CFrame): Egg?
	local colors = (Theme.Daily.Eggs :: any)[id]
	local model = shellModel(colors)
	if not model then
		return nil
	end
	local look, tier = Config.Look, Config.Tiers[id]
	local height = tier.Height
	local folder = Instance.new("Folder")
	folder.Name = "BaseEgg"
	local scale = model:GetScale() * height / (tonumber(model:GetAttribute("ShellHeight")) or height)
	model:ScaleTo(scale)
	model:PivotTo(rest)
	model.Parent = folder

	local anchor = Instance.new("Part")
	anchor.Name = "Anchor"
	anchor.Size = Vector3.new(height * 0.6, height, height * 0.6)
	anchor.CFrame = rest * CFrame.new(0, height / 2, 0)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.CastShadow = false
	anchor.Parent = folder

	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex(colors.Halo.Color)
	light.Brightness = look.Light.Brightness
	light.Range = look.Light.Range
	light.Shadows = false
	light.Parent = anchor

	local mark = billboard(anchor, "Mark", look.Mark.Size, look.Mark.Size)
	local markAt = Instance.new("Attachment")
	markAt.Parent = anchor
	mark.Adornee = markAt
	line(mark, "Text", 0, 1, Theme.Colors.WarmWhite).Text = "?"

	local cfg = Config.Sign
	local sign = billboard(anchor, "Sign", cfg.Width, cfg.Height)
	sign.StudsOffsetWorldSpace = Vector3.new(0, height / 2 + cfg.Above, 0)
	-- En haut, sa flamme et ses jours, l'une contre l'autre au milieu
	local row = UIKit.frame(sign, "Flame", UDim2.fromScale(1, cfg.Flame))
	local side = Instance.new("UIListLayout")
	side.FillDirection = Enum.FillDirection.Horizontal
	side.HorizontalAlignment = Enum.HorizontalAlignment.Center
	side.VerticalAlignment = Enum.VerticalAlignment.Center
	side.SortOrder = Enum.SortOrder.LayoutOrder
	side.Parent = row
	local flame = Icons.build("Flame", 1)
	flame.Size = UDim2.fromScale(cfg.Flame * cfg.Height / cfg.Width, 1)
	flame.Parent = row
	local days = line(row, "Days", 0, 0.9, Theme.Colors.WarmWhite)
	days.Size = UDim2.fromScale(0.5, 0.9)
	days.LayoutOrder = 1
	days.TextXAlignment = Enum.TextXAlignment.Left
	local below = 1 - cfg.Flame
	local top = line(sign, "Top", cfg.Flame, below * 0.4, Theme.Colors.WarmWhite)
	local bottom = line(sign, "Bottom", cfg.Flame + below * 0.42, below * 0.58, Theme.Colors.Energy)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BaseEggPrompt"
	prompt.Style = Enum.ProximityPromptStyle.Custom -- dessiné par PromptController
	prompt.ActionText = Strings.get("Prompt.Hatch")
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Config.PromptDistance
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.Enabled = false
	prompt.Triggered:Connect(function()
		DailyController:Hatch()
	end)
	prompt.Parent = anchor

	folder.Parent = Workspace
	Fx.burst(rest.Position + Vector3.yAxis, Color3.fromHex(Config.Appear.Color), Config.Appear.Dust, Config.Appear.Cube)
	SoundController:Play("place_animal", anchor)
	return {
		Id = id,
		Lit = 0,
		Height = height,
		Folder = folder,
		Model = model,
		Rest = rest,
		Scale = scale,
		Mark = mark,
		MarkAt = markAt,
		Born = os.clock(),
		Aura = Aura.new(rest, folder, tier.Claws, height / look.Height),
		Prompt = prompt,
		Write = function(lit: number, left: number)
			local ready = left == 0
			row.Visible = lit > 0
			days.Text = Strings.get("Daily.Day", { n = lit })
			top.Text = Strings.get(if ready then "BaseEgg.Your" else "BaseEgg.HatchesIn")
			bottom.Text = if ready then Strings.get("BaseEgg.Ready") else clock(left)
		end,
	}
end

local function clear()
	if egg then
		egg.Folder:Destroy()
		egg = nil
	end
end

-- Une secousse de temps en temps ; prêt, il s'agite et sautille
local function draw()
	local item = egg
	if not item or not item.Folder.Parent then
		return
	end
	local now = os.clock()
	local age = now - item.Born
	local grow = math.clamp(age / Config.Appear.Seconds, 0.05, 1)
	if grow < 1 then
		item.Model:ScaleTo(item.Scale * grow)
	elseif item.Model:GetScale() ~= item.Scale then
		item.Model:ScaleTo(item.Scale)
	end
	local ready = DailyController:IsReady()
	item.Aura:Draw(now, grow, ready)
	-- Le « ? » reste entre la caméra et la coquille, devant les griffes
	local look = Config.Look
	local middle = item.Rest.Position + Vector3.yAxis * item.Height * look.Mark.Y
	local toCamera = Workspace.CurrentCamera.CFrame.Position - middle
	item.MarkAt.WorldPosition = middle + toCamera.Unit * math.min(look.Mark.Ahead, toCamera.Magnitude / 2)
	item.Mark.Size = UDim2.fromScale(look.Mark.Size * grow, look.Mark.Size * grow)
	local cfg = Config.Shake
	local tilt, hop = 0, 0
	if ready then
		tilt = math.sin(now * cfg.Ready.Speed) * cfg.Ready.Degrees
		hop = math.abs(math.sin(now * cfg.Ready.Speed / 2)) * cfg.Ready.Hop
	else
		local u = age % cfg.Every / cfg.Seconds
		if u < 1 then
			tilt = math.sin(age * cfg.Speed) * cfg.Degrees * math.sin(u * math.pi)
		end
	end
	item.Model:PivotTo(item.Rest * CFrame.new(0, hop, 0) * CFrame.Angles(0, 0, math.rad(tilt)))
end

function BaseEggController:Start()
	RunService.RenderStepped:Connect(draw)
	while true do
		task.wait(STEP)
		local view, left = DailyController:View(), DailyController:TimeLeft()
		local rest = if view then spotOf() else nil
		DailyController:SetSpot(rest)
		if not view or not left or not rest then
			clear()
			continue
		end
		local id = DailyController:EggAt(view.Streak).Id
		local playing = ChestController:IsPlaying() or DailyController:IsHatching()
		local item = egg
		if item and (item.Id ~= id or item.Lit ~= view.Lit or (item.Rest.Position - rest.Position).Magnitude > 1) then
			clear()
			item = nil
		end
		if not item then
			-- L'œuf de demain attend la fin de la scène de celui d'aujourd'hui
			item = if playing then nil else build(id, rest)
			if not item then
				continue -- ou son modèle n'est pas encore arrivé
			end
			item.Lit = view.Lit
			egg = item
		end
		item.Write(view.Lit, left)
		-- Une scène du lobby se joue peut-être juste là
		item.Folder.Parent = if ChestController:IsPlaying() then nil else Workspace
		item.Prompt.Enabled = left == 0 and not playing
	end
end

return BaseEggController
