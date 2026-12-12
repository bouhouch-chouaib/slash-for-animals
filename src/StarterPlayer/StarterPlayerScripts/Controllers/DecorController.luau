--!strict
-- Décor qui bouge (doc 03 §6, règle 5 : rien de statique), posé et tagué par le constructeur :
-- - DecorSpin : Model (attribut SpinSpeed en degrés/s) qui tourne autour de l'axe avant-arrière de son
--   pivot, comme les ailes du moulin de la Prairie ;
-- - DecorFlow : bloc (attributs FlowTop, FlowBottom, FlowSpeed en studs/s) qui descend en boucle entre
--   deux hauteurs, comme l'écume de la cascade de la Jungle ;
-- - DecorIdle : perso (attribut IdleAnimation) animé au repos, comme le vendeur du stand de vente.
-- Le mouvement n'a pas besoin d'être le même pour tous les joueurs.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local World = require(ReplicatedStorage.Config.World)

local DecorController = {}

local WAIT_SECONDS = 10 -- attente des pièces d'un perso envoyé par le streaming

type Spinner = { base: CFrame, speed: number } -- speed en radians par seconde
type Drop = { base: CFrame, top: number, span: number, speed: number, phase: number }

local spinners: { [Model]: Spinner } = {}
local drops: { [BasePart]: Drop } = {}
local connection: RBXScriptConnection? = nil

local function update()
	local now = os.clock()
	for model, spinner in spinners do
		if model.Parent then
			model:PivotTo(spinner.base * CFrame.Angles(0, 0, now * spinner.speed))
		else
			spinners[model] = nil
		end
	end
	for part, drop in drops do
		if part.Parent then
			local fallen = (drop.phase + now * drop.speed) % drop.span
			local p = drop.base.Position
			part.CFrame = drop.base.Rotation + Vector3.new(p.X, drop.top - fallen, p.Z)
		else
			drops[part] = nil
		end
	end
	if next(spinners) == nil and next(drops) == nil and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function listen()
	if not connection then
		connection = RunService.RenderStepped:Connect(update)
	end
end

local function addSpinner(instance: Instance)
	local speed = instance:GetAttribute("SpinSpeed")
	if not instance:IsA("Model") or typeof(speed) ~= "number" then
		return
	end
	spinners[instance] = { base = instance:GetPivot(), speed = math.rad(speed) }
	listen()
end

local function addDrop(instance: Instance)
	local top, bottom = instance:GetAttribute("FlowTop"), instance:GetAttribute("FlowBottom")
	local speed = instance:GetAttribute("FlowSpeed")
	if not instance:IsA("BasePart") or typeof(top) ~= "number" or typeof(bottom) ~= "number" then
		return
	end
	if typeof(speed) ~= "number" or top <= bottom then
		return
	end
	drops[instance] = {
		base = instance.CFrame,
		top = top,
		span = top - bottom,
		speed = speed,
		phase = top - instance.Position.Y, -- la hauteur posée par le constructeur sert de décalage
	}
	listen()
end

local function addIdle(instance: Instance)
	local id = instance:GetAttribute("IdleAnimation")
	local humanoid = instance:WaitForChild("Humanoid", WAIT_SECONDS)
	if typeof(id) ~= "string" or not humanoid then
		return
	end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		local created = Instance.new("Animator")
		created.Parent = humanoid
		animator = created
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	local track = (animator :: Animator):LoadAnimation(animation)
	track.Looped = true
	track.Priority = Enum.AnimationPriority.Idle
	track:Play()
end

local function watch(tag: string, add: (Instance) -> ())
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	for _, instance in CollectionService:GetTagged(tag) do
		task.spawn(add, instance)
	end
end

function DecorController:Start()
	watch(World.Tags.DecorSpin, addSpinner)
	watch(World.Tags.DecorFlow, addDrop)
	watch(World.Tags.DecorIdle, addIdle)
end

return DecorController
