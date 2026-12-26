--!strict
-- L'œuf du lendemain, côté client (doc 02 §14 bis, Config/BaseEgg) : posé devant sa base, une coquille mystère avec un « ? »
-- dans son aura manga, qui remue de temps en temps sous son compte à rebours. Prêt, il s'agite et s'ouvre à la touche E. Dessiné chez son
-- joueur seulement ; l'heure ne sert ici qu'à l'affichage : le serveur décide (BaseEggService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Config.BaseEgg)
local Theme = require(ReplicatedStorage.Config.Theme)
local World = require(ReplicatedStorage.Config.World)
local Strings = require(ReplicatedStorage.Shared.Strings)
local CatchController = require(script.Parent.CatchController)
local ChestController = require(script.Parent.ChestController)
local DataController = require(script.Parent.DataController)
local PlotController = require(script.Parent.PlotController)
local SoundController = require(script.Parent.SoundController)
local Fx = require(script.Parent.ThrowController.Fx)
local UIController = require(script.Parent.UIController)
local Actions = require(script.Parent.UIController.Actions)
local Offers = require(script.Parent.UIController.Offers)

local Aura = require(script.Aura)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))

type Egg = {
	Folder: Folder,
	Model: Model,
	Rest: CFrame,
	Scale: number,
	Mark: BillboardGui,
	MarkAt: Attachment,
	Born: number,
	Aura: Aura.Aura,
	Prompt: ProximityPrompt,
	Write: (ready: boolean, left: number) -> (),
}

local STEP = 0.25

local BaseEggController = {}

local egg: Egg? = nil
local hatching = false

-- Heure où l'œuf est prêt ; nil : pas d'œuf
local function readyAt(): number?
	local state = DataController:Get("BaseEgg")
	local at = if type(state) == "table" then tonumber(state.ReadyAt) else nil
	return if at and at > 0 then at else nil
end

-- Secondes avant l'éclosion (0 : prêt) ; nil : pas d'œuf
function BaseEggController:TimeLeft(): number?
	local at = readyAt()
	return if at then math.max(at - Workspace:GetServerTimeNow(), 0) else nil
end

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

local function shellModel(): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local eggs = assets and assets:FindFirstChild("Eggs")
	local asset = eggs and eggs:FindFirstChild(Config.Look.Model)
	if not asset or not asset:IsA("Model") then
		return nil
	end
	local copy = asset:Clone()
	copy.Name = "BaseEgg"
	for _, item in copy:GetDescendants() do
		if item:IsA("SurfaceAppearance") or item:IsA("Decal") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Color = Color3.fromHex(Config.Look.Body)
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

local function hatch()
	local current = egg
	if hatching or not current then
		return
	end
	hatching = true
	local result = Actions.invoke("HatchBaseEgg")
	if result.ok and type(result.egg) == "table" then
		ChestController:Hatch(result.egg, nil, current.Rest)
		CatchController:Present(result.egg, "BaseEgg.Hatched")
	elseif not result.ok then
		Actions.refuse(result.reason)
	end
	hatching = false
end

local function build(rest: CFrame): Egg?
	local model = shellModel()
	if not model then
		return nil
	end
	local look = Config.Look
	local folder = Instance.new("Folder")
	folder.Name = "BaseEgg"
	local scale = model:GetScale() * look.Height / (tonumber(model:GetAttribute("ShellHeight")) or look.Height)
	model:ScaleTo(scale)
	model:PivotTo(rest)
	model.Parent = folder

	local anchor = Instance.new("Part")
	anchor.Name = "Anchor"
	anchor.Size = Vector3.new(look.Height * 0.6, look.Height, look.Height * 0.6)
	anchor.CFrame = rest * CFrame.new(0, look.Height / 2, 0)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.CastShadow = false
	anchor.Parent = folder

	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex(look.Light.Color)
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
	sign.StudsOffsetWorldSpace = Vector3.new(0, look.Height / 2 + cfg.Above, 0)
	local top = line(sign, "Top", 0, 0.4, Theme.Colors.WarmWhite)
	local bottom = line(sign, "Bottom", 0.42, 0.58, Theme.Colors.Energy)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BaseEggPrompt"
	prompt.Style = Enum.ProximityPromptStyle.Custom -- dessiné par PromptController
	prompt.ActionText = Strings.get("Prompt.Hatch")
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Config.PromptDistance
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.Enabled = false
	prompt.Triggered:Connect(hatch)
	prompt.Parent = anchor

	folder.Parent = Workspace
	Fx.burst(rest.Position + Vector3.yAxis, Color3.fromHex(Config.Appear.Color), Config.Appear.Dust, Config.Appear.Cube)
	SoundController:Play("place_animal", anchor)
	return {
		Folder = folder,
		Model = model,
		Rest = rest,
		Scale = scale,
		Mark = mark,
		MarkAt = markAt,
		Born = os.clock(),
		Aura = Aura.new(rest, folder),
		Prompt = prompt,
		Write = function(ready: boolean, left: number)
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
	local ready = BaseEggController:TimeLeft() == 0
	item.Aura:Draw(now, grow, ready)
	-- Le « ? » reste entre la caméra et la coquille, devant les griffes
	local look = Config.Look
	local middle = item.Rest.Position + Vector3.yAxis * look.Height * look.Mark.Y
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
	local told: string? = nil -- dernier message dit pour cet œuf
	local calm = 0
	while true do
		task.wait(STEP)
		local left = BaseEggController:TimeLeft()
		local spot = if left then spotOf() else nil
		if not left or not spot then
			clear()
			if not left then
				told, calm = nil, 0
			end
			continue
		end
		local item = egg
		if not item or (item.Rest.Position - spot.Position).Magnitude > 1 then
			clear()
			item = build(spot)
			egg = item
		end
		if not item then
			continue -- son modèle n'est pas encore arrivé
		end
		local ready = left == 0
		item.Write(ready, left)
		-- Une scène du lobby se joue peut-être juste là
		item.Folder.Parent = if ChestController:IsPlaying() then nil else Workspace
		item.Prompt.Enabled = ready and not hatching and not ChestController:IsPlaying() and not UIController:IsBusy()

		local message = if ready then "Ready" else "New"
		if told == message or DataController:InTutorial() then
			continue
		end
		if Offers.taken(UIController) or UIKit.popupOpen() or UIController:IsReserved() then
			calm = 0
			continue
		end
		calm += STEP
		if calm >= Config.Calm then
			told, calm = message, 0
			UIKit.playSound("unlock_popup")
			UIKit.Toast(Strings.get(`BaseEgg.{message}Title`), "announce", {
				Icon = "Egg",
				Detail = Strings.get(`BaseEgg.{message}Text`),
			})
		end
	end
end

return BaseEggController
