--!strict
-- Coffres du hub (doc 02 §12 et §14) : `Play` joue l'ouverture d'un coffre (CinematicController:Chest), rend la caméra,
-- puis met l'animal de l'œuf dans les mains du joueur. Le coffre gratuit y est aussi : il sautille tant qu'il est
-- fermé, son prompt ouvre le menu FreeChest, et il reste ouvert une fois vidé. Tout est décidé par le serveur.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ChestConfig = require(ReplicatedStorage.Config.ChestScene)
local QuestGiver = require(ReplicatedStorage.Config.QuestGiver)
local World = require(ReplicatedStorage.Config.World)
local Strings = require(ReplicatedStorage.Shared.Strings)
local CatchController = require(script.Parent.CatchController)
local CinematicController = require(script.Parent.CinematicController)
local DataController = require(script.Parent.DataController)
local Crowd = require(script.Parent.LaunchController.Crowd)
local UIController = require(script.Parent.UIController)
local Actions = require(script.Parent.UIController.Actions)

export type Request = {
	Look: string?, -- coffre de quête (ReplicatedStorage/Assets/Chests) : il tombe du ciel à `At`
	At: CFrame?, -- son pied, tourné vers la caméra
	Gift: any, -- réponse du serveur
	OnOpen: (() -> ())?,
}
type Free = { Model: Model, Chest: Model, Root: BasePart, Rest: CFrame, Lid: Motor6D?, LidRest: CFrame }

local MENU = "FreeChest"
local CHECK_SECONDS = 0.2
local spotCfg = World.Hub.FreeChest

local ChestController = {}

local localPlayer = Players.LocalPlayer
local free: Free? = nil
local prompt: ProximityPrompt? = nil
local playing = false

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

local function rootOf(): BasePart?
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function opened(): boolean
	local state = DataController:Get("FreeChest")
	return type(state) == "table" and state.Opened == true
end

-- Pendant une ouverture : ni touches à presser, ni noms flottants des stands (la bande du haut les coupe)
local function showHub(shown: boolean)
	ProximityPromptService.Enabled = shown
	local center = free and free.Model.Parent
	for _, stand in if center then center:GetChildren() else {} do
		local sign = stand:FindFirstChild("Sign")
		local gui = sign and sign:FindFirstChildWhichIsA("BillboardGui", true)
		if gui then
			gui.Enabled = shown
		end
	end
end

local function setLid(item: Free, degrees: number)
	if item.Lid then
		item.Lid.C0 = item.LidRest * CFrame.Angles(math.rad(degrees), 0, 0)
	end
end

-- Le coffre gratuit au repos : fermé, ou ouvert et vide
local function settle()
	local item = free
	if item and not playing then
		item.Root.CFrame = item.Rest
		setLid(item, if opened() then ChestConfig.Open.Degrees else 0)
	end
	if prompt then
		prompt.Enabled = not opened() and not playing and not UIController:IsOpen(MENU)
	end
end

function ChestController:IsPlaying(): boolean
	return playing
end

-- Joue l'ouverture et rend la main quand le joueur a cliqué et que la caméra est revenue
function ChestController:Play(request: Request)
	local camera = Workspace.CurrentCamera
	if playing or not camera or camera.CameraType == Enum.CameraType.Scriptable then
		return
	end
	local chest: Model
	local clone: Model? = nil
	local item = free
	if request.Look and request.At then
		local asset = ReplicatedStorage.Assets.Chests:FindFirstChild(request.Look)
		if not asset or not asset:IsA("Model") then
			warn(`[ChestController] Coffre absent : {request.Look}`)
			return
		end
		local made = asset:Clone()
		made:ScaleTo(ChestConfig.Scale)
		made:PivotTo(request.At)
		made.Parent = Workspace
		clone, chest = made, made
	elseif item then
		item.Root.CFrame = item.Rest
		setLid(item, 0)
		chest = item.Chest
	else
		return
	end

	playing = true
	settle()
	showHub(false)
	local root = chest.PrimaryPart :: BasePart
	local fov, view = camera.FieldOfView, camera.CFrame
	local moves = controls()
	if moves then
		moves:Disable()
	end
	Crowd.start(root.Position, ChestConfig.HideRadius)
	camera.CameraType = Enum.CameraType.Scriptable
	local cleanup: (() -> ())? = nil
	local ok, problem = pcall(function()
		local ahead = (request.At or root.CFrame).LookVector
		cleanup = CinematicController:Chest({
			Chest = chest,
			Falls = clone ~= nil,
			Toward = Vector3.new(ahead.X, 0, ahead.Z).Unit,
			Gift = request.Gift,
			OnOpen = request.OnOpen,
		})
	end)
	if cleanup then
		cleanup()
	end
	if clone then
		clone:Destroy()
	end
	Crowd.stop()
	if moves then
		moves:Enable()
	end
	camera.FieldOfView = fov
	camera.CFrame = view -- sinon une image du décor lointain avant que la caméra du joueur reprenne
	camera.CameraType = Enum.CameraType.Custom
	playing = false
	showHub(true)
	settle()
	if not ok then
		warn(`[ChestController] Ouverture interrompue : {problem}`)
	end

	local egg = request.Gift.egg
	if type(egg) == "table" then
		Actions.invoke("HoldAnimal", egg.uid)
		CatchController:Present(egg, "Chest.From")
	end
end

----------------------------------------------------------------------------------------------------
-- Coffre gratuit

local function bind(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local chest = model:WaitForChild("Chest", 10)
	local base = model:WaitForChild("Base", 10)
	if
		not chest
		or not chest:IsA("Model")
		or not chest.PrimaryPart
		or not base
		or not model:IsDescendantOf(Workspace)
	then
		return
	end
	local lid: Motor6D? = nil
	for _, item in chest:GetDescendants() do
		if item:IsA("Motor6D") and item.Name == "Lid" then
			lid = item
		end
	end
	free = {
		Model = model,
		Chest = chest,
		Root = chest.PrimaryPart,
		Rest = chest.PrimaryPart.CFrame,
		Lid = lid,
		LidRest = if lid then lid.C0 else CFrame.identity,
	}
	local made = Instance.new("ProximityPrompt")
	made.Name = "ChestPrompt"
	made.Style = Enum.ProximityPromptStyle.Custom -- dessiné par PromptController
	made.ActionText = Strings.get("Prompt.OpenChest")
	made.HoldDuration = 0
	made.MaxActivationDistance = spotCfg.PromptDistance
	made.RequiresLineOfSight = false
	made.KeyboardKeyCode = Enum.KeyCode.E
	made.Triggered:Connect(function()
		UIController:Open(MENU)
	end)
	made.Parent = base
	prompt = made
	settle()
end

-- Fermé, il sautille et entrouvre son couvercle, comme si quelque chose voulait sortir
local function hop()
	local item, cfg = free, QuestGiver.ChestHop
	local root = rootOf()
	if not item or not item.Model.Parent or playing or opened() or not root then
		return
	end
	if (root.Position - item.Rest.Position).Magnitude > cfg.ShowDistance then
		return
	end
	local phase = (os.clock() % cfg.Every) / cfg.Seconds
	if phase >= 2 then
		if item.Root.CFrame ~= item.Rest then
			item.Root.CFrame = item.Rest
			setLid(item, 0)
		end
		return
	end
	-- Deux petits sauts, le second plus bas
	local second = phase >= 1
	local arc = math.sin(phase % 1 * math.pi) * (if second then 0.55 else 1)
	local roll = math.rad(cfg.Roll) * arc * (if second then -1 else 1)
	item.Root.CFrame = item.Rest * CFrame.new(0, arc * cfg.Height, 0) * CFrame.Angles(0, 0, roll)
	setLid(item, arc * cfg.Lid)
end

-- S'éloigner ferme le menu
local function watchDistance()
	local at = Vector3.new(spotCfg.X, 0, spotCfg.Z)
	while true do
		task.wait(CHECK_SECONDS)
		if UIController:IsOpen(MENU) then
			local root = rootOf()
			local flat = root and Vector3.new(root.Position.X, 0, root.Position.Z)
			if not flat or (flat - at).Magnitude > spotCfg.LeaveDistance then
				UIController:Close(MENU)
			end
		end
	end
end

function ChestController:Start()
	local tag = World.Tags.FreeChest
	CollectionService:GetInstanceAddedSignal(tag):Connect(bind)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(model: Instance)
		if free and free.Model == model then
			free, prompt = nil, nil
		end
	end)
	for _, model in CollectionService:GetTagged(tag) do
		task.spawn(bind, model)
	end
	UIController.Opened:Connect(settle)
	UIController.Closed:Connect(settle)
	DataController.Loaded:Connect(settle)
	DataController.Changed:Connect(function(key: string)
		if key == "FreeChest" then
			settle()
		end
	end)
	RunService.RenderStepped:Connect(hop)
	watchDistance()
end

return ChestController
