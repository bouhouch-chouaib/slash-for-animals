--!strict
-- Décor qui bouge (doc 03 §6, règle 5 : rien de statique) : chaque Model tagué DecorSpin (posé par le
-- constructeur, attribut SpinSpeed en degrés/s) tourne autour de l'axe avant-arrière de son pivot,
-- comme les ailes du moulin de la Prairie. L'angle n'a pas besoin d'être le même pour tous les joueurs.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local World = require(ReplicatedStorage.Config.World)

local DecorController = {}

type Spinner = { base: CFrame, speed: number } -- speed en radians par seconde

local spinners: { [Model]: Spinner } = {}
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
	if next(spinners) == nil and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function add(instance: Instance)
	local speed = instance:GetAttribute("SpinSpeed")
	if not instance:IsA("Model") or typeof(speed) ~= "number" then
		return
	end
	spinners[instance] = { base = instance:GetPivot(), speed = math.rad(speed) }
	if not connection then
		connection = RunService.RenderStepped:Connect(update)
	end
end

function DecorController:Start()
	local tag = World.Tags.DecorSpin
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	for _, instance in CollectionService:GetTagged(tag) do
		add(instance)
	end
end

return DecorController
