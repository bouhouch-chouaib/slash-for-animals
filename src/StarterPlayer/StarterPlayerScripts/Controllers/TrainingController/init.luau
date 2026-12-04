--!strict
-- Entraînement au mannequin, côté client (doc 02 §11) : prompts S'ENTRAÎNER et ACHETER, mise en
-- garde, caméra 3/4, coups joués à l'annonce du serveur (Remote TrainStrike), réaction du
-- mannequin, « +X », série, bulle x2, QUITTER. Le client ne décide d'aucun gain : il joue le
-- spectacle de ce que le serveur a déjà compté.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dummies = require(ReplicatedStorage.Config.Dummies)
local Theme = require(ReplicatedStorage.Config.Theme)
local World = require(ReplicatedStorage.Config.World)
local Net = require(ReplicatedStorage.Shared.Net)
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Strings = require(ReplicatedStorage.Shared.Strings)
local TrainingMath = require(ReplicatedStorage.Shared.TrainingMath)
local DataController = require(script.Parent.DataController)
local PlotController = require(script.Parent.PlotController)
local SoundController = require(script.Parent.SoundController)
local Blade = require(script.Blade)
local Effects = require(script.Effects)
local Signs = require(script.Signs)
local Swing = require(script.Swing)
local TrainingHud = require(script.TrainingHud)

local localPlayer = Players.LocalPlayer
local UIKit = require(localPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI"):WaitForChild("UIKit"))

local PLUS_TEXT_HEIGHT = 1.5 -- taille du « +X » au-dessus du mannequin (studs)
local PLUS_TEXT_RISE = 1.2 -- montée du « +X » : il reste sous la barre de Range

local TrainingController = {}

TrainingController.Started = Signal.new()
TrainingController.Stopped = Signal.new()

local training = false
local busy = false -- une demande au serveur est en cours
local startedAfterLoad = false -- les mannequins déjà là au lancement n'ont pas de pop d'apparition

local hud: TrainingHud.Hud
local swing: Swing.Handle? = nil
local blade: Blade.Handle? = nil
local ownDummy: Model? = nil
local trainPrompt: ProximityPrompt? = nil
local buyPrompt: ProximityPrompt? = nil
local diedConnection: RBXScriptConnection? = nil

local startRemote: RemoteFunction
local stopRemote: RemoteFunction
local popRemote: RemoteFunction
local purchaseRemote: RemoteFunction

local function abbreviate(value: number): string
	return NumberFormat.abbreviate(value, Strings.get("Format.DecimalSep"))
end

local function controls(): any
	local playerModule = localPlayer:WaitForChild("PlayerScripts"):FindFirstChild("PlayerModule")
	if not playerModule then
		return nil
	end
	local ok, module = pcall(function()
		return (require :: any)(playerModule)
	end)
	return if ok then module:GetControls() else nil
end

local function makePrompt(parent: Instance, name: string, distance: number): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.Style = Enum.ProximityPromptStyle.Custom -- dessiné par PromptController
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = distance
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.Parent = parent
	return prompt
end

local startTraining: () -> ()
local buyDummy: () -> ()

-- Met les prompts de son plot à jour : mannequin présent, entraînement en cours, achat possible
local function refresh()
	local plot = PlotController:GetOwnPlot()
	if not plot then
		return
	end

	local dummy = plot:FindFirstChild("Dummy")
	if dummy ~= ownDummy then
		ownDummy = if dummy and dummy:IsA("Model") then dummy else nil
		trainPrompt = nil -- l'ancien prompt est parti avec l'ancien mannequin
	end
	local dummyRoot = if ownDummy then ownDummy.PrimaryPart else nil
	if dummyRoot and not trainPrompt then
		local prompt = makePrompt(dummyRoot, "TrainPrompt", Dummies.PromptDistance)
		prompt.ActionText = Strings.get("Train.Prompt")
		prompt.Triggered:Connect(function()
			startTraining()
		end)
		trainPrompt = prompt
	end
	if trainPrompt then
		trainPrompt.Enabled = not training
	end

	local sign = plot:FindFirstChild("DummySign")
	local board = sign and sign:FindFirstChild("Board")
	if board and not buyPrompt then
		local prompt = makePrompt(board, "BuyPrompt", Dummies.SignPromptDistance)
		prompt.ActionText = Strings.get("Prompt.Buy")
		prompt.Triggered:Connect(function()
			buyDummy()
		end)
		buyPrompt = prompt
	end
	if buyPrompt then
		local level = tonumber(DataController:Get("DummyLevel")) or 0
		buyPrompt.Enabled = not training and Signs.nextDummy(level) ~= nil
	end
end

local function exit(tellServer: boolean)
	if not training then
		return
	end
	training = false

	if diedConnection then
		diedConnection:Disconnect()
		diedConnection = nil
	end
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.AutoRotate = true
	end
	local playerControls = controls()
	if playerControls then
		playerControls:Enable()
	end
	local camera = workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
	end
	if swing then
		swing:Destroy()
		swing = nil
	end
	if blade then
		blade:Destroy()
		blade = nil
	end
	hud:Hide()
	refresh()
	TrainingController.Stopped:Fire()

	if tellServer then
		task.spawn(function()
			pcall(function()
				stopRemote:InvokeServer()
			end)
		end)
	end
end

local function enter(stand: CFrame)
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local dummyRoot = if ownDummy then ownDummy.PrimaryPart else nil
	if not character or not humanoid or not dummyRoot then
		return
	end
	training = true

	-- Mise en garde : le personnage ne bouge plus, il fait face au mannequin
	humanoid.AutoRotate = false
	local playerControls = controls()
	if playerControls then
		playerControls:Disable()
	end
	diedConnection = humanoid.Died:Connect(function()
		exit(false)
	end)

	-- Caméra 3/4 : derrière le personnage, décalée, tournée vers le milieu entre lui et le mannequin
	local camera = workspace.CurrentCamera
	if camera then
		local cfg = Dummies.Show.Camera
		local eye = (stand * CFrame.new(cfg.Side, cfg.Height, cfg.Back)).Position
		local target = Vector3.new(dummyRoot.Position.X, stand.Position.Y, dummyRoot.Position.Z)
		local focus = stand.Position:Lerp(target, 0.5) + Vector3.new(0, cfg.LookUp, 0)
		camera.CameraType = Enum.CameraType.Scriptable
		UIKit.tween(camera, cfg.TweenSeconds, { CFrame = CFrame.lookAt(eye, focus) })
	end

	swing = Swing.attach(character, Dummies.Show.ImpactDelay, Dummies.StrikeInterval)
	blade = Blade.equip(character)

	hud:Show()
	hud:SetRange(tonumber(DataController:Get("Range")) or 0)
	hud:SetStreak(Dummies.Streak.Start)
	refresh()
	TrainingController.Started:Fire()
end

startTraining = function()
	if training or busy then
		return
	end
	busy = true
	local ok, result = pcall(function()
		return startRemote:InvokeServer()
	end)
	busy = false
	if ok and type(result) == "table" and result.ok and typeof(result.stand) == "CFrame" then
		enter(result.stand)
	else
		SoundController:Play("error_buzz")
	end
end

buyDummy = function()
	if training or busy then
		return
	end
	local level = tonumber(DataController:Get("DummyLevel")) or 0
	local nextDummy = Signs.nextDummy(level)
	if not nextDummy then
		return
	end
	busy = true
	local ok, result = pcall(function()
		return purchaseRemote:InvokeServer({ kind = "Dummy", id = nextDummy.Id })
	end)
	busy = false
	if ok and type(result) == "table" and result.ok then
		SoundController:Play("purchase_success")
		UIKit.Toast(
			Strings.get("Notify.DummyBought", { name = Strings.get(`Dummy.{nextDummy.Id}`) }),
			Theme.Colors.Cash
		)
	else
		SoundController:Play("error_buzz")
		local plot = PlotController:GetOwnPlot()
		if plot then
			Signs.shake(plot)
		end
		if ok and type(result) == "table" and result.reason == "NotEnoughCash" then
			UIKit.Toast(Strings.get("Notify.NotEnoughCash"), Theme.Buttons.locked.Fill)
		end
	end
end

-- Un coup compté par le serveur : geste, puis à l'impact le mannequin réagit et le « +X » sort
local function onStrike(payload: any)
	if not training or type(payload) ~= "table" then
		return
	end
	local gain, streak, count = tonumber(payload.gain), tonumber(payload.streak), tonumber(payload.count)
	if not (gain and streak and count) then
		return
	end
	local boosted = payload.boosted == true
	local index = TrainingMath.strikeIndex(count, math.min(Dummies.StrikesPerSet, Swing.Count))
	local streakCfg = Dummies.Streak
	local show = Dummies.Show

	if swing then
		swing:Strike(index)
	end
	local held = blade
	if held then
		-- La traînée s'épaissit avec la série et devient violette pendant le x2
		local progress = (streak - streakCfg.Start) / math.max(streakCfg.Max - streakCfg.Start, 0.1)
		held:SetWidth(1 + (show.MaxTrailScale - 1) * progress)
		held:SetBoost(boosted)
		held:SetSwinging(true)
		task.delay(show.ImpactDelay * 2, function()
			if blade == held then
				held:SetSwinging(false)
			end
		end)
	end
	SoundController:Play("slash_light")
	hud:SetStreak(streak)

	task.delay(show.ImpactDelay, function()
		local dummy = ownDummy
		local root = if dummy then dummy.PrimaryPart else nil
		if not training or not dummy or not root then
			return
		end
		Effects.hit(dummy, index)
		SoundController:Play(`dummy_hit_{tostring(dummy:GetAttribute("Debris"))}`, root)
		local color = if streak >= streakCfg.GoldFrom then Theme.Colors.Energy else Theme.Colors.Range
		local height = PLUS_TEXT_HEIGHT * (if boosted then show.BoostTextScale else 1)
		local top = root.Position + Vector3.new((math.random() - 0.5) * 2, Dummies.Height + 0.5, 0)
		UIKit.WorldFloatingText(top, "+" .. abbreviate(gain), color, height, PLUS_TEXT_RISE)
	end)
end

local function onBubble(payload: any)
	if not training or type(payload) ~= "table" then
		return
	end
	local id, x, y, expiresIn =
		tonumber(payload.id), tonumber(payload.x), tonumber(payload.y), tonumber(payload.expiresIn)
	if not (id and x and y and expiresIn) then
		return
	end
	SoundController:Play("train_bubble")
	hud:ShowBubble(id, x, y, expiresIn, function(bubbleId: number)
		hud:PopBubble(bubbleId)
		local ok, result = pcall(function()
			return popRemote:InvokeServer(bubbleId)
		end)
		if ok and type(result) == "table" and result.ok and training then
			hud:SetBoost(tonumber(result.duration) or Dummies.Bubble.Duration)
			SoundController:Play("purchase_success")
		end
	end)
end

-- Mannequins de tous les plots : pop à l'apparition, réaction aux coups des autres joueurs
local function watchDummy(model: Instance)
	if not model:IsA("Model") then
		return
	end
	if startedAfterLoad then
		task.defer(function()
			if model.Parent then
				Effects.pop(model)
				local plot = PlotController:GetOwnPlot()
				if plot and model:IsDescendantOf(plot) then
					SoundController:Play("dummy_upgrade", model.PrimaryPart)
				end
			end
		end)
	end
	model:GetAttributeChangedSignal("Strikes"):Connect(function()
		local strikes = tonumber(model:GetAttribute("Strikes")) or 0
		-- Son propre mannequin réagit déjà au Remote TrainStrike, calé sur le geste
		if strikes > 0 and not (training and model == ownDummy) then
			Effects.hit(model, TrainingMath.strikeIndex(strikes, Dummies.StrikesPerSet))
		end
	end)
	task.defer(refresh)
end

function TrainingController:IsTraining(): boolean
	return training
end

function TrainingController:Init()
	startRemote = Net.func("StartTraining")
	stopRemote = Net.func("StopTraining")
	popRemote = Net.func("PopBubble")
	purchaseRemote = Net.func("Purchase")
	hud = TrainingHud.create()
	hud:OnQuit(function()
		SoundController:Play("ui_click")
		exit(true)
	end)
end

function TrainingController:Start()
	Net.event("TrainStrike").OnClientEvent:Connect(onStrike)
	Net.event("TrainBubble").OnClientEvent:Connect(onBubble)
	Net.event("TrainStopped").OnClientEvent:Connect(function()
		exit(false)
	end)

	Signs.start(function(): number
		return tonumber(DataController:Get("Cash")) or 0
	end)

	DataController.Changed:Connect(function(key: string, value: any)
		if key == "Range" and training and type(value) == "number" then
			hud:SetRange(value)
		elseif key == "Cash" then
			Signs.refreshAll()
		elseif key == "DummyLevel" then
			refresh()
		end
	end)
	DataController.Loaded:Connect(function()
		Signs.refreshAll()
		refresh()
	end)

	local dummyTag = World.Tags.Dummy
	CollectionService:GetInstanceAddedSignal(dummyTag):Connect(watchDummy)
	CollectionService:GetInstanceRemovedSignal(dummyTag):Connect(function()
		task.defer(refresh)
	end)
	for _, model in CollectionService:GetTagged(dummyTag) do
		watchDummy(model)
	end

	-- Son plot peut arriver après le contrôleur (attribution, streaming)
	local function watchPlot(plot: Instance)
		plot:GetAttributeChangedSignal("OwnerUserId"):Connect(refresh)
		refresh()
	end
	CollectionService:GetInstanceAddedSignal(World.Tags.Plot):Connect(watchPlot)
	for _, plot in CollectionService:GetTagged(World.Tags.Plot) do
		watchPlot(plot)
	end

	localPlayer.CharacterRemoving:Connect(function()
		exit(false)
	end)

	task.delay(3, function()
		startedAfterLoad = true
	end)
end

return TrainingController
