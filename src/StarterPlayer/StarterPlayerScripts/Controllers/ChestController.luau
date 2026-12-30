--!strict
-- Coffres du hub (doc 02 §12 et §14) : `Play` joue l'ouverture d'un coffre (CinematicController:Chest), rend la caméra,
-- puis met l'animal de l'œuf dans les mains du joueur. Le coffre gratuit y est aussi : il sautille tant qu'il est
-- fermé, son prompt ouvre le menu FreeChest, et il reste ouvert une fois vidé. Les œufs de la boutique éclosent ici
-- aussi (`Hatch`) : le plus beau du lot en grand, puis tous les autres d'un coup. Tout est décidé par le serveur.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ChestConfig = require(ReplicatedStorage.Config.ChestScene)
local Gifts = require(ReplicatedStorage.Config.Gifts)
local Products = require(ReplicatedStorage.Config.Products)
local QuestGiver = require(ReplicatedStorage.Config.QuestGiver)
local Sleigh = require(ReplicatedStorage.Config.Sleigh)
local World = require(ReplicatedStorage.Config.World)
local SeasonModels = require(ReplicatedStorage.Shared.SeasonModels)
local Strings = require(ReplicatedStorage.Shared.Strings)
local CatchController = require(script.Parent.CatchController)
local CinematicController = require(script.Parent.CinematicController)
local DataController = require(script.Parent.DataController)
local PurchaseController = require(script.Parent.PurchaseController)
local Crowd = require(script.Parent.LaunchController.Crowd)
local UIController = require(script.Parent.UIController)
local Actions = require(script.Parent.UIController.Actions)
local HatchPanel = require(script.Parent.UIController.HatchPanel)

export type Request = {
	Look: string?, -- coffre de quête (ReplicatedStorage/Assets/Chests) : il tombe du ciel à `At`
	At: CFrame?, -- son pied, tourné vers la caméra
	Gift: any, -- réponse du serveur
	OnOpen: (() -> ())?,
	Lifts: boolean?, -- une fois ouvert, la caméra est à l'appelant
	EggLook: string?, -- œuf montré (Assets/Eggs) ; défaut : celui de l'espèce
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

-- Prend la caméra et cache les joueurs autour de `center`, joue `show` (qui rend son rangement), puis remet tout
local function perform(center: Vector3, radius: number, show: () -> () -> ())
	local camera = Workspace.CurrentCamera :: Camera
	playing = true
	settle()
	showHub(false)
	local fov, view = camera.FieldOfView, camera.CFrame
	local moves = controls()
	if moves then
		moves:Disable()
	end
	GuiService.TouchControlsEnabled = false -- le joystick et le saut recouvraient l'image et PASSER
	Crowd.start(center, radius)
	camera.CameraType = Enum.CameraType.Scriptable
	local cleanup: (() -> ())? = nil
	local ok, problem = pcall(function()
		cleanup = show()
	end)
	if cleanup then
		cleanup()
	end
	Crowd.stop()
	if moves then
		moves:Enable()
	end
	GuiService.TouchControlsEnabled = true
	camera.FieldOfView = fov
	camera.CFrame = view -- sinon une image du décor lointain avant que la caméra du joueur reprenne
	camera.CameraType = Enum.CameraType.Custom
	playing = false
	showHub(true)
	settle()
	if not ok then
		warn(`[ChestController] Ouverture interrompue : {problem}`)
	end
end

-- La même prise de caméra pour une autre scène du lobby (machine du pôle Nord) ; faux si l'écran est déjà pris
function ChestController:Perform(center: Vector3, radius: number, show: () -> () -> ()): boolean
	local camera = Workspace.CurrentCamera
	if playing or not camera or camera.CameraType == Enum.CameraType.Scriptable then
		return false
	end
	perform(center, radius, show)
	return true
end

-- Une scène plus longue garde le lobby pour elle (la fin du boss) : ni coffre, ni touches, ni noms flottants
function ChestController:Reserve(on: boolean)
	if playing ~= on then
		playing = on
		showHub(not on)
		settle()
	end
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

	perform((chest.PrimaryPart :: BasePart).Position, ChestConfig.HideRadius, function(): () -> ()
		local ahead = (request.At or (chest.PrimaryPart :: BasePart).CFrame).LookVector
		return CinematicController:Chest({
			Chest = chest,
			Falls = clone ~= nil,
			Toward = Vector3.new(ahead.X, 0, ahead.Z).Unit,
			Gift = request.Gift,
			OnOpen = request.OnOpen,
			Lifts = request.Lifts,
			EggLook = request.EggLook,
		})
	end)
	if clone then
		clone:Destroy()
	end

	local egg = request.Gift.egg
	if type(egg) == "table" then
		Actions.invoke("HoldAnimal", egg.uid)
		CatchController:Present(egg, "Chest.From")
	end
end

-- Là où tombent les coffres de quête, tourné vers la caméra
local function stage(): CFrame
	local giver = World.Hub.Quests
	local at = Vector3.new(giver.X, World.Hub.FloorY, giver.Z)
	local facing = CFrame.lookAt(at, at + Vector3.zAxis) * CFrame.Angles(0, math.rad(giver.Yaw), 0)
	return facing * CFrame.new(giver.Chest.Side, 0, -giver.Chest.Ahead)
end

-- Ouverture d'un cadeau de Noël (GiftService.Prize) : il tremble, puis éclate. `spot` : là où il est posé dans le lobby ;
-- sinon il tombe à la place des coffres de quête. Rend la main quand la caméra est revenue
function ChestController:Gift(prize: any, spot: Vector3?)
	local camera = Workspace.CurrentCamera
	local kind = Gifts.ById[prize.kind]
	local model = if kind then SeasonModels.build(Sleigh.Folder, kind.Id, kind.Size) else nil
	if playing or not camera or camera.CameraType == Enum.CameraType.Scriptable or not model then
		return
	end
	local at = stage()
	if spot then
		-- La caméra reste du côté d'où le joueur le regardait
		local away = (camera.CFrame.Position - spot) * Vector3.new(1, 0, 1)
		at = CFrame.lookAt(spot, spot + (if away.Magnitude > 1 then away else Vector3.zAxis))
	end
	model:PivotTo(at)
	model.Parent = Workspace
	perform(at.Position, ChestConfig.HideRadius, function(): () -> ()
		return CinematicController:Chest({
			Chest = model,
			Falls = spot == nil,
			Bursts = true,
			Toward = Vector3.new(at.LookVector.X, 0, at.LookVector.Z).Unit,
			Gift = prize,
		})
	end)
	model:Destroy()
	if type(prize.egg) == "table" then
		Actions.invoke("HoldAnimal", prize.egg.uid)
		CatchController:Present(prize.egg, "Gift.From")
	end
end

-- Éclosion d'un œuf sans coffre (boutique, récompense du jour). L'animal est déjà dans le sac : si le joueur est occupé,
-- on attend qu'il ait fini. `look` : l'œuf acheté (Assets/Eggs), sinon celui de l'espèce. `at` : son pied, tourné vers la
-- caméra (défaut : la place des coffres de quête).
function ChestController:Hatch(egg: any, look: string?, at: CFrame?)
	local cfg = ChestConfig.Shop
	repeat
		task.wait(cfg.Wait)
		local camera = Workspace.CurrentCamera
	until not playing and camera and camera.CameraType ~= Enum.CameraType.Scriptable and not UIController:IsBusy()

	local stand = at or stage()
	local spot = stand.Position
	perform(spot, cfg.HideRadius, function(): () -> ()
		return CinematicController:Egg({ Egg = egg, Look = look, Spot = spot, Toward = stand.LookVector })
	end)
	Actions.invoke("HoldAnimal", egg.uid)
end

-- Œufs de la boutique
local function hatch(id: string, eggs: { any })
	UIController:Close("Shop")
	table.sort(eggs, function(a, b)
		return a.income > b.income
	end)
	local eggId = (Products.ById[id].Give :: Products.Give).Egg :: string
	ChestController:Hatch(eggs[1], Products.Eggs[eggId].Look)
	if #eggs > 1 then
		HatchPanel.set(id, eggs)
		UIController:Open("Hatch")
	else
		CatchController:Present(eggs[1], `Shop.Hatched.{eggId}`)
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
	PurchaseController.Hatched:Connect(hatch)
	RunService.RenderStepped:Connect(hop)
	watchDistance()
end

return ChestController
