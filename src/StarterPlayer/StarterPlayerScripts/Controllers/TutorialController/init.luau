--!strict
-- Guide du nouveau joueur (doc 02 §15). Le serveur dit l'étape (`TutorialStep`, TutorialService) ; ici on montre une
-- seule chose à faire à la fois : un texte court, un chemin de flèches au sol jusqu'au but, une grosse flèche
-- au-dessus, et une main sur le bouton à toucher. Rien pendant les cinématiques.
-- Le reste du jeu se tait tant que DataController:InTutorial() est vrai (toasts, offres, menus, annonces).

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Blades = require(ReplicatedStorage.Config.Blades)
local Tutorial = require(ReplicatedStorage.Config.Tutorial)
local Zones = require(ReplicatedStorage.Config.Zones)
local World = require(ReplicatedStorage.Config.World)
local Net = require(ReplicatedStorage.Shared.Net)
local TutorialMath = require(ReplicatedStorage.Shared.TutorialMath)
local CatchController = require(script.Parent.CatchController)
local DataController = require(script.Parent.DataController)
local LaunchController = require(script.Parent.LaunchController)
local PlotController = require(script.Parent.PlotController)
local TrainingController = require(script.Parent.TrainingController)
local UIController = require(script.Parent.UIController)
local Spotlight = require(script.Spotlight)
local StickHint = require(script.StickHint)
local Trail = require(script.Trail)
local TutorialHud = require(script.TutorialHud)

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui
local UI = localPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local ScreenFade = require(UI:WaitForChild("ScreenFade"))
local UIKit = require(UI:WaitForChild("UIKit"))

local Steps = Tutorial.Steps
local Heights = Tutorial.Pointer.Height
local Light = Tutorial.Light
local WAIT_STEP = 0.1
local SPAWN_WAIT = 10 -- secondes : au-delà, la caméra reste où elle est
local SHOP = "BladeShop"
local TURN = "TutorialTurn"

-- Ce qu'on montre en ce moment
type Goal = {
	Text: string?, -- clé de Shared/Strings
	Above: GuiObject?, -- le texte se place juste au-dessus de ce bouton
	On: GuiObject?, -- le texte se place à cet endroit
	Beside: GuiObject?, -- petit écran : le texte reste à gauche de ça
	To: Vector3?, -- point du sol où aller
	Height: number?, -- hauteur de la flèche au-dessus
	Hand: GuiObject?,
	Focus: GuiObject?, -- reste éclairé, tout le reste passe dans l'ombre…
	Box: Spotlight.Box?, -- …ou cet endroit du monde
}

local TutorialController = {}

local hud: TutorialHud.Hud
local trail: Trail.Trail
local spotlight: Spotlight.Spotlight
local stickHint: StickHint.StickHint
local walkedAt: number? = nil -- la dernière fois qu'il marchait
local reported: { [string]: boolean } = {} -- mesures déjà envoyées (MetricsService)
local lastStep: number? = nil
local turnedStep: number? = nil -- étape dont la caméra a déjà montré le but
local laneX: number? = nil -- où il rejoint la bande : droit devant lui au début de l'étape

local function rootOf(): BasePart?
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Sol de son plot : repère, centre au sol
local function groundOf(plot: Model?): CFrame?
	local floor = plot and plot.PrimaryPart
	return if floor then floor.CFrame * CFrame.new(0, floor.Size.Y / 2, 0) else nil
end

-- Objet de l'interface, s'il est affiché
local function find(screen: string, ...: string): GuiObject?
	local gui = playerGui:FindFirstChild(screen)
	if not gui or not gui:IsA("ScreenGui") or not gui.Enabled then
		return nil
	end
	local at: Instance? = gui
	for _, name in { ... } do
		at = at and at:FindFirstChild(name, true)
	end
	if at and at:IsA("GuiObject") and at.Visible then
		return at
	end
	return nil
end

----------------------------------------------------------------------------------------------------
-- Le but de chaque étape

-- Boîte éclairée, posée au sol sur ce point
local function boxAt(ground: CFrame, size: { Width: number, Height: number, Depth: number }): Spotlight.Box
	return {
		At = ground * CFrame.new(0, size.Height / 2, 0),
		Size = Vector3.new(size.Width, size.Height, size.Depth),
	}
end

-- `aside` : but décalé de ça vers le milieu de la bande
local function toLane(text: string, aside: number?): Goal?
	local hub = Workspace:FindFirstChild("Hub")
	local strip = hub and hub:FindFirstChild("LaunchStrip")
	local pad = strip and strip:FindFirstChild("Pad")
	local root = rootOf()
	if not pad or not pad:IsA("BasePart") or not root then
		return nil
	end
	local x = laneX
	if not x then
		local half = pad.Size.X / 2 - 4
		local toward = if root.Position.X > pad.Position.X then -1 else 1
		x = math.clamp(root.Position.X + (aside or 0) * toward, pad.Position.X - half, pad.Position.X + half)
		laneX = x
	end
	local to = Vector3.new(x :: number, pad.Position.Y + pad.Size.Y / 2, pad.Position.Z)
	return { Text = text, To = to, Height = Heights.Strip, Box = boxAt(CFrame.new(to), Light.Strip) }
end

local function toPart(text: string, part: Instance?, height: number, light: any): Goal?
	if not part or not part:IsA("BasePart") then
		return nil
	end
	local to = Vector3.new(part.Position.X, World.Hub.FloorY, part.Position.Z)
	return { Text = text, To = to, Height = height, Box = boxAt(part.CFrame.Rotation + to, light) }
end

local function walkGoal(step: number): Goal?
	local plot = PlotController:GetOwnPlot()
	if step == Steps.Hunt then
		return toLane("Tutorial.Hunt", Tutorial.StripAside)
	elseif step == Steps.HuntAgain then
		return toLane("Tutorial.HuntAgain")
	elseif step == Steps.Place then
		local ground = groundOf(plot)
		local root = rootOf()
		local at = if ground and root then ground:PointToObjectSpace(root.Position) else nil
		local mouse = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		if at and math.max(math.abs(at.X), math.abs(at.Z)) < World.Hub.PlotSize / 2 then
			-- Il y est : reste à cliquer, là où le cercle le montre
			local put = if mouse then nil else find("Placing", "Put")
			return { Text = if mouse then "Tutorial.Click" else "Tutorial.Tap", Hand = put, Focus = put }
		end
		return toPart("Tutorial.Place", plot and plot.PrimaryPart, Heights.Plot, Light.Plot)
	elseif step == Steps.Dummy then
		local sign = plot and plot:FindFirstChild("DummySign")
		return toPart("Tutorial.Dummy", sign and sign:FindFirstChild("Board"), Heights.Sign, Light.Sign)
	elseif step == Steps.Train then
		return toPart("Tutorial.Ring", plot and plot:FindFirstChild("DummySpot"), Heights.Ring, Light.Ring)
	elseif step == Steps.Blade then
		local hub = Workspace:FindFirstChild("Hub")
		local center = hub and hub:FindFirstChild("Center")
		local shop = center and center:FindFirstChild(SHOP)
		return toPart("Tutorial.Blade", shop and shop:FindFirstChild("Zone"), Heights.Shop, Light.Shop)
	end
	return nil
end

local function goalNow(step: number): Goal?
	local training = TrainingController:IsTraining()
	local range = tonumber(DataController:Get("Range")) or 0
	local strong = step ~= Steps.Train or range >= Tutorial.LeaveRange
	TrainingController:SetQuit(strong)
	if training then
		local gui = playerGui:FindFirstChild("Training")
		local holder = gui and gui:FindFirstChild("QuitHolder")
		local quit = if holder and holder:IsA("GuiObject") then holder else nil
		return {
			Text = if strong then "Tutorial.Leave" else "Tutorial.Train",
			-- Avant que QUITTER arrive, le texte prend sa place : le mannequin reste visible
			Above = if strong then quit else nil,
			On = if strong then nil else quit,
			Hand = if strong then quit else nil,
			Focus = if strong then quit else nil,
		}
	end
	if LaunchController:IsReady() then
		return {
			Text = if step == Steps.Hunt then "Tutorial.Throw" else "Tutorial.Jump",
			Hand = find("Launch", "Prompt"),
			Focus = find("Launch", "Gauge"),
			Beside = find("Launch", "Gauge", "Tube"),
		}
	end
	if UIController:IsBusy() or LaunchController:IsActive() or ScreenFade.isShown() then
		return nil
	end
	if UIController:Current() == SHOP then
		local blade = Blades.ById[Tutorial.Blade]
		local rich = (tonumber(DataController:Get("Cash")) or 0) >= blade.Price
		local buy = step == Steps.Blade and rich
		return {
			Hand = if buy then find(SHOP, blade.Id, "Action") else nil,
			Focus = if buy then find(SHOP, blade.Id) else nil,
		}
	elseif UIController:Current() ~= nil then
		return nil
	end
	return walkGoal(step)
end

-- Du joueur au but, en passant par le portillon s'il le faut
local function drawTrail(to: Vector3)
	local ground = groundOf(PlotController:GetOwnPlot())
	local root = rootOf()
	if not ground or not root then
		trail:Hide()
		return
	end
	local half = World.Hub.PlotSize / 2
	local from = ground:PointToObjectSpace(root.Position)
	local goal = ground:PointToObjectSpace(to)
	local points = TutorialMath.route(
		{ x = from.X, z = from.Z },
		{ x = goal.X, z = goal.Z },
		half,
		Tutorial.Trail.GateMargin
	)
	trail:Show(points, function(x: number, z: number): Vector3
		local at = ground * Vector3.new(x, 0, z)
		local inside = math.max(math.abs(x), math.abs(z)) < half
		return Vector3.new(at.X, if inside then ground.Y else World.Hub.FloorY, at.Z)
	end)
end

-- Le but suivant est souvent dans son dos : la caméra se tourne vers lui, une fois par étape. Elle reste celle du
-- joueur (même recul), et il la reprend dès qu'il bouge la souris.
local function turnTo(to: Vector3)
	local cfg = Tutorial.Camera.Turn
	local camera = Workspace.CurrentCamera
	local root = rootOf()
	if not camera or not root then
		return
	end
	local flat = (to - root.Position) * Vector3.new(1, 0, 1)
	local _, seen = camera.CFrame:ToEulerAnglesYXZ()
	local wanted = math.atan2(-flat.X, -flat.Z)
	local turn = (wanted - seen + math.pi) % (2 * math.pi) - math.pi
	if flat.Magnitude < 1 or math.abs(turn) < math.rad(cfg.From) then
		return
	end
	local pitch = math.asin(math.clamp(camera.CFrame.LookVector.Y, -1, 1))
	local start = os.clock()
	RunService:UnbindFromRenderStep(TURN)
	RunService:BindToRenderStep(TURN, Enum.RenderPriority.Camera.Value - 1, function()
		local u = math.min((os.clock() - start) / cfg.Seconds, 1)
		local moved = UserInputService:GetMouseDelta().Magnitude > 2
			and UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default
		if u >= 1 or moved or camera.CameraType ~= Enum.CameraType.Custom then
			RunService:UnbindFromRenderStep(TURN)
		end
		local blend = TweenService:GetValue(u, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		local look = CFrame.fromEulerAnglesYXZ(pitch + (math.rad(cfg.Pitch) - pitch) * blend, seen + turn * blend, 0)
		camera.CFrame = look + camera.CFrame.Position
	end)
end

-- Dit au serveur que le nouveau joueur a vu sa première consigne, puis touché l'écran (ou une touche)
local function report(what: string)
	if not reported[what] then
		reported[what] = true
		Net.event("FirstSteps"):FireServer(what)
	end
end

local function show(goal: Goal?)
	-- Le message de prise est à la même place : le texte attend, les flèches montrent déjà où aller
	local free = goal and not CatchController:IsShowing()
	hud:SetText(if goal and free then goal.Text else nil, goal and goal.Above, goal and goal.On, goal and goal.Beside)
	-- Le message de prise garde l'écran clair
	spotlight:Set(if goal and free then goal.Focus else nil, if goal and free then goal.Box else nil)
	hud:SetHand(if goal then goal.Hand else nil)
	local to = goal and goal.To
	local still = walkedAt == nil or os.clock() - walkedAt > Tutorial.Stick.Again
	stickHint:Set(lastStep == Steps.Hunt and to ~= nil and free == true and still)
	if lastStep == Steps.Hunt and to and free and game:IsLoaded() then
		report("TextShown")
	end
	hud:SetPointer(if goal and to then to + Vector3.yAxis * (goal.Height or 0) else nil)
	if to then
		if turnedStep ~= lastStep then
			turnedStep = lastStep
			if lastStep ~= Steps.Hunt and lastStep ~= Steps.Place then
				turnTo(to)
			end
		end
		drawTrail(to)
	else
		trail:Hide()
	end
end

----------------------------------------------------------------------------------------------------
-- Changements d'étape

-- Première image : le joueur de dos, juste devant la bande de lancement, le couloir droit devant
local function frameCamera()
	local limit = os.clock() + SPAWN_WAIT
	while os.clock() < limit do
		local root = rootOf()
		local camera = Workspace.CurrentCamera
		if root and camera then
			local front = World.Hub.LaunchStrip.Depth + Tutorial.SpawnBehind
			if math.abs(root.Position.Z - front) < 3 then
				local cfg = Tutorial.Camera
				local ahead = -Vector3.zAxis -- le couloir part vers -Z
				camera.CFrame = CFrame.lookAt(
					root.Position - ahead * cfg.Back + Vector3.yAxis * cfg.Up,
					root.Position + ahead * cfg.Ahead
				)
				return
			end
		end
		task.wait(WAIT_STEP)
	end
end

local function celebrate()
	while UIController:IsBusy() or ScreenFade.isShown() do
		task.wait(WAIT_STEP)
	end
	-- Resté longtemps à l'entraînement, il y est déjà : on ne lui dit pas d'y aller
	local range = tonumber(DataController:Get("Range")) or 0
	hud:Celebrate(range < Zones.List[2].RangeRequired)
end

local function onStep()
	local step = DataController:TutorialStep()
	local before = lastStep
	if step == before then
		return
	end
	lastStep = step
	laneX = nil
	local guiding = DataController:InTutorial()
	UIKit.setQuiet(guiding)
	-- Un seul panneau répond pendant le tutoriel : celui du mannequin, à son étape
	ProximityPromptService.Enabled = not guiding or step == Steps.Dummy
	if step == Steps.Hunt then
		task.spawn(frameCamera)
	elseif step == Steps.HuntAgain and before == Steps.Blade then
		-- Le temps de voir la lame équipée, puis la boutique se ferme toute seule
		task.delay(Tutorial.Hud.CloseShop, function()
			UIController:Close(SHOP)
		end)
	elseif step == Steps.Done and before ~= nil then
		show(nil)
		task.spawn(celebrate)
	end
end

function TutorialController:Init()
	UIKit.setQuiet(true) -- jusqu'à savoir où il en est
	hud = TutorialHud.new()
	trail = Trail.new()
	spotlight = Spotlight.new()
	stickHint = StickHint.new()
end

function TutorialController:Start()
	DataController.Loaded:Connect(onStep)
	DataController.Changed:Connect(function(key: string)
		if key == "TutorialStep" then
			onStep()
		end
	end)
	if DataController:IsLoaded() then
		onStep()
	end
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if lastStep == Steps.Hunt and reported.TextShown and input.UserInputType ~= Enum.UserInputType.Focus then
			report("FirstTouch")
		end
	end)
	RunService.RenderStepped:Connect(function()
		local step = lastStep
		if step and step < Steps.Done then
			local character = localPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.MoveDirection.Magnitude > 0 then
				walkedAt = os.clock()
			end
			show(goalNow(step))
		end
	end)
end

return TutorialController
