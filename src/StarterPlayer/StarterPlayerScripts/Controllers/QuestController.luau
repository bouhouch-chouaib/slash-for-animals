--!strict
-- Kitsu, le gardien des quêtes du jour (doc 02 §14) : il respire, balance sa queue, suit le joueur des yeux et le salue
-- quand il arrive. Lui parler ouvre son menu (UIController/Quests). « ! » au-dessus de sa tête quand un coffre attend,
-- et un message quand une quête ou un coffre est fini. Ses gestes : Config/QuestGiver. Rien n'est répliqué.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Config.QuestGiver)
local Quests = require(ReplicatedStorage.Config.Quests)
local Theme = require(ReplicatedStorage.Config.Theme)
local World = require(ReplicatedStorage.Config.World)
local QuestMath = require(ReplicatedStorage.Shared.QuestMath)
local Strings = require(ReplicatedStorage.Shared.Strings)
local CatchController = require(script.Parent.CatchController)
local ChestController = require(script.Parent.ChestController)
local DataController = require(script.Parent.DataController)
local SoundController = require(script.Parent.SoundController)
local UIController = require(script.Parent.UIController)
local Actions = require(script.Parent.UIController.Actions)

local UI = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
local UIKit = require(UI:WaitForChild("UIKit"))

type Joint = { Motor: Motor6D, Rest: CFrame }
type Giver = { Model: Model, Root: BasePart, Feet: CFrame, Joints: { [string]: Joint }, Mark: BillboardGui }

local MENU = "Quests"
local CHECK_SECONDS = 0.2
local LONG_AGO = -1000 -- date d'un geste pas encore fait (secondes)
local CALM_SECONDS = 0.6 -- écran libre depuis ce temps avant un message remis à plus tard
local spotCfg = World.Hub.Quests

local QuestController = {}

local giver: Giver? = nil
local prompt: ProximityPrompt? = nil
local yaw, pitch = 0, 0
-- Pas -math.huge : sin(inf) vaut nan, et la tête et les bras perdaient leur place jusqu'au premier mot
local waveAt, talkAt, cheerAt = LONG_AGO, LONG_AGO, LONG_AGO
local twitchAt, twitchSide = 0, 1
local near = false
local marked = false -- un coffre attend
local untold = false -- une nouvelle attend la fin de la cinématique
local seen: { Finished: number, Done: number }? = nil -- pour dire ce qui vient d'être fini

local function rootOf(): BasePart?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function ready(): number?
	local state = DataController:Get("Quests")
	return if type(state) == "table" then QuestMath.ready(state) else nil
end

local function refresh()
	if giver then
		marked = ready() ~= nil
	end
	if prompt then
		prompt.Enabled = not ChestController:IsPlaying() and not UIController:IsOpen(MENU)
	end
end

-- Il parle (bulle du menu)
function QuestController:Talk()
	talkAt = os.clock()
end

-- Ouvre un coffre fini : le serveur donne, le coffre tombe devant Kitsu. `button` : tremble si c'est refusé
function QuestController:OpenChest(tier: number, button: GuiObject?)
	local result = Actions.invoke("ClaimQuestChest", tier)
	if not result.ok then
		Actions.refuse(result.reason, button)
		return
	end
	UIController:Close(MENU)
	local at = Vector3.new(spotCfg.X, World.Hub.FloorY, spotCfg.Z)
	local facing = CFrame.lookAt(at, at + Vector3.zAxis) * CFrame.Angles(0, math.rad(spotCfg.Yaw), 0)
	ChestController:Play({
		Look = Quests.Tiers[tier].Id,
		At = facing * CFrame.new(spotCfg.Chest.Side, 0, -spotCfg.Chest.Ahead),
		Gift = result.reward,
		OnOpen = function()
			cheerAt = os.clock()
		end,
	})
	refresh()
	-- Un autre coffre attend : il reprend la parole. Pas après un œuf : le message de l'animal cacherait le menu
	if ready() and not result.reward.egg then
		UIController:Open(MENU)
	end
end

----------------------------------------------------------------------------------------------------
-- Gestes

-- Monte, tient, redescend : 0 → 1 → 0
local function envelope(u: number): number
	if u <= 0 or u >= 1 then
		return 0
	end
	return math.min(math.sin(math.min(u / 0.22, 1) * math.pi / 2), math.sin(math.min((1 - u) / 0.22, 1) * math.pi / 2))
end

local function wave(seconds: number, lag: number?): number
	return math.sin((os.clock() / seconds - (lag or 0)) * 2 * math.pi)
end

local function turn(joint: Joint?, x: number, y: number, z: number)
	if joint then
		joint.Motor.C0 = joint.Rest * CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
	end
end

local function animate(dt: number)
	local item = giver
	local camera = Workspace.CurrentCamera
	if not item or not item.Model.Parent or not camera then
		return
	end
	if (camera.CFrame.Position - item.Feet.Position).Magnitude > Config.ShowDistance then
		return
	end
	local now = os.clock()
	local joints = item.Joints

	-- Regard : vers le joueur, ou droit devant. Pendant une scène, vers le coffre
	local wantYaw, wantPitch = 0, 0
	local root = rootOf()
	local head = joints.Head
	if ChestController:IsPlaying() then
		wantPitch = -Config.Look.Pitch
	elseif root and head and (root.Position - item.Feet.Position).Magnitude < Config.LookDistance then
		local eyes = item.Feet * CFrame.new(0, spotCfg.Height * 0.75, 0)
		local to = eyes:PointToObjectSpace(root.Position + Vector3.new(0, 1.5, 0))
		if to.Z < 0 then
			local look = Config.Look
			wantYaw = math.clamp(math.deg(math.atan2(-to.X, -to.Z)), -look.Yaw, look.Yaw)
			wantPitch = math.clamp(math.deg(math.atan2(to.Y, math.sqrt(to.X ^ 2 + to.Z ^ 2))), -look.Pitch, look.Pitch)
		end
	end
	local follow = 1 - math.exp(-Config.Look.Speed * dt)
	yaw += (wantYaw - yaw) * follow
	pitch += (wantPitch - pitch) * follow

	local breath = Config.Breath
	local swell = wave(breath.Seconds)
	local talk = envelope((now - talkAt) / Config.Talk.Seconds)
	local beat = math.sin((now - talkAt) * Config.Talk.Frequency * 2 * math.pi)
	local greet = envelope((now - waveAt) / Config.Wave.Seconds)
	local cheerU = (now - cheerAt) / Config.Cheer.Seconds
	local cheer = envelope(cheerU)

	-- Il saute de joie quand un coffre s'ouvre
	local jump = if cheerU > 0 and cheerU < 1 then math.abs(math.sin(cheerU * Config.Cheer.Jumps * math.pi)) else 0
	item.Root.CFrame = item.Feet * CFrame.new(0, jump * Config.Cheer.Height, 0)

	local lean = Config.Look.Lean
	turn(joints.Body, swell * breath.Body, yaw * lean, greet * -3)
	turn(head, pitch + swell * breath.Head + talk * beat * Config.Talk.Nod, yaw * (1 - lean), greet * 5)
	local hand = math.sin((now - waveAt) / Config.Wave.Seconds * Config.Wave.Times * 2 * math.pi)
	turn(
		joints.ArmR,
		talk * (Config.Talk.Arm + beat * 8),
		0,
		greet * (Config.Wave.Raise + hand * Config.Wave.Swing)
			+ cheer * Config.Cheer.Raise
			+ (swell + 1) * breath.Arm / 2
	)
	turn(
		joints.ArmL,
		talk * (Config.Talk.Arm - beat * 8),
		0,
		-cheer * Config.Cheer.Raise - (swell + 1) * breath.Arm / 2
	)
	-- Queue : le bout suit avec un peu de retard, plus vite quand il est content
	local tail = Config.Tail
	local joy = 1 + (greet + cheer) * 0.8
	turn(joints.TailA, wave(tail.Seconds) * 3, wave(tail.Seconds) * tail.Base * joy, 0)
	turn(joints.TailB, 0, wave(tail.Seconds, tail.Lag) * tail.Tip * joy, 0)
	-- Oreilles : un petit tressaillement de temps en temps, une à la fois
	local ear = Config.Ear
	if now > twitchAt + ear.Seconds then
		twitchAt = now + ear.Every[1] + math.random() * (ear.Every[2] - ear.Every[1])
		twitchSide = if math.random() < 0.5 then -1 else 1
	end
	local flick = if now >= twitchAt then math.sin((now - twitchAt) / ear.Seconds * 2 * math.pi) * ear.Angle else 0
	turn(joints.EarL, 0, 0, if twitchSide < 0 then flick else 0)
	turn(joints.EarR, 0, 0, if twitchSide > 0 then flick else 0)

	item.Mark.Enabled = marked and not ChestController:IsPlaying() and not DataController:InTutorial()
	local mark = Config.Mark
	item.Mark.StudsOffsetWorldSpace = Vector3.new(0, mark.Gap + jump * 1.5 + wave(mark.BobSeconds) * mark.Bob, 0)
end

-- « ! » rouge dans un rond cerné d'encre, comme les pastilles du HUD
local function markOver(root: BasePart): BillboardGui
	local cfg = Config.Mark
	local anchor = Instance.new("Attachment")
	anchor.Name = "MarkAnchor"
	anchor.Position = Vector3.new(0, spotCfg.Height, 0)
	anchor.Parent = root
	local gui = Instance.new("BillboardGui")
	gui.Name = "ChestMark"
	gui.Size = UDim2.fromScale(cfg.Size, cfg.Size)
	gui.LightInfluence = 0
	gui.MaxDistance = cfg.MaxDistance
	gui.Enabled = false
	gui.Adornee = anchor
	local dot = UIKit.frame(gui, "Dot", UDim2.fromScale(0.86, 0.86), Theme.Colors.Close)
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	UIKit.corner(dot, 999)
	UIKit.stroke(dot, 4, nil, true)
	local text = UIKit.label({ Name = "Mark", Text = "!", Font = Theme.Fonts.Button, Parent = dot })
	text.Size = UDim2.fromScale(0.8, 0.8)
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.Position = UDim2.fromScale(0.5, 0.5)
	gui.Parent = anchor
	return gui
end

local function bind(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local body = model:WaitForChild("Spot", 10)
	local kitsu = model:WaitForChild("Kitsu", 10)
	if
		not body
		or not kitsu
		or not kitsu:IsA("Model")
		or not kitsu.PrimaryPart
		or not model:IsDescendantOf(Workspace)
	then
		return
	end
	local joints: { [string]: Joint } = {}
	for _, item in kitsu:GetDescendants() do
		if item:IsA("Motor6D") then
			joints[item.Name] = { Motor = item, Rest = item.C0 }
		end
	end
	local root = kitsu.PrimaryPart
	giver = { Model = model, Root = root, Feet = root.CFrame, Joints = joints, Mark = markOver(root) }

	local made = Instance.new("ProximityPrompt")
	made.Name = "TalkPrompt"
	made.Style = Enum.ProximityPromptStyle.Custom -- dessiné par PromptController
	made.ActionText = Strings.get("Prompt.Talk")
	made.HoldDuration = 0
	made.MaxActivationDistance = spotCfg.PromptDistance
	made.RequiresLineOfSight = false
	made.KeyboardKeyCode = Enum.KeyCode.E
	made.Triggered:Connect(function()
		UIController:Open(MENU)
	end)
	made.Parent = body
	prompt = made
	refresh()
end

----------------------------------------------------------------------------------------------------
-- Ce qui vient d'être fini

-- Une séquence ou le message de prise occupe l'écran
local function occupied(): boolean
	return UIController:IsBusy() or CatchController:IsShowing()
end

local function announce()
	-- Pas pendant une capture : le message dirait la mutation ou la taille avant l'éclosion
	untold = occupied()
	if untold then
		return
	end
	local state = DataController:Get("Quests")
	if type(state) ~= "table" then
		return
	end
	local done = 0
	for _, quest in state.List do
		if QuestMath.isDone(quest) then
			done += 1
		end
	end
	local before = seen
	seen = { Finished = state.Finished, Done = done }
	refresh()
	if not before or DataController:InTutorial() then
		return
	end
	if state.Finished > before.Finished then
		SoundController:Play("unlock_popup")
		UIKit.Toast(Strings.get("Quests.ChestReady"), "announce", {
			Icon = `Chest{Quests.Tiers[state.Finished].Id}`,
			Detail = Strings.get("Quests.ChestReadyText"),
		})
	elseif state.Finished == before.Finished and done > before.Done then
		UIKit.Toast(Strings.get("Quests.QuestDone"), "success", {
			Icon = `Chest{Quests.Tiers[state.Finished + 1].Id}`,
			Detail = `{done}/{#state.List}`,
		})
	end
end

-- Saluer en arrivant ; s'éloigner ferme le menu
local function watchDistance()
	local at = Vector3.new(spotCfg.X, 0, spotCfg.Z)
	local calm = 0
	while true do
		task.wait(CHECK_SECONDS)
		calm = if occupied() then 0 else calm + CHECK_SECONDS
		if untold and calm >= CALM_SECONDS then
			announce()
		end
		local root = rootOf()
		local distance = if root then (Vector3.new(root.Position.X, 0, root.Position.Z) - at).Magnitude else math.huge
		if UIController:IsOpen(MENU) and distance > spotCfg.LeaveDistance then
			UIController:Close(MENU)
		end
		local close = distance < Config.GreetDistance and not UIController:IsBusy()
		if close and not near and os.clock() - waveAt > Config.GreetAgain then
			waveAt = os.clock()
		end
		near = close
	end
end

function QuestController:Start()
	local tag = World.Tags.QuestGiver
	CollectionService:GetInstanceAddedSignal(tag):Connect(bind)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(model: Instance)
		if giver and giver.Model == model then
			giver, prompt = nil, nil
		end
	end)
	for _, model in CollectionService:GetTagged(tag) do
		task.spawn(bind, model)
	end
	UIController.Opened:Connect(refresh)
	UIController.Closed:Connect(refresh)
	DataController.Loaded:Connect(announce)
	if DataController:IsLoaded() then
		announce()
	end
	DataController.Changed:Connect(function(key: string)
		if key == "Quests" then
			announce()
		end
	end)
	RunService.RenderStepped:Connect(animate)
	watchDistance()
end

return QuestController
