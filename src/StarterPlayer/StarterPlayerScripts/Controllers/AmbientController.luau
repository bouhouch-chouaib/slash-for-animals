--!strict
-- Animaux d'ambiance du couloir (doc 02 §5, doc 06 §4) : quelques animaux PROVISOIRES par zone,
-- qui errent pour que le couloir soit vivant. Créés par le client, purement décoratifs : aucun
-- lien avec les tirages du serveur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Animals = require(ReplicatedStorage.Config.Animals)
local Launch = require(ReplicatedStorage.Config.Launch)
local World = require(ReplicatedStorage.Config.World)
local Zones = require(ReplicatedStorage.Config.Zones)
local ProvisionalAnimal = require(ReplicatedStorage.Shared.ProvisionalAnimal)
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)

type Wanderer = {
	Root: BasePart,
	Home: Vector3,
	Position: Vector3,
	Target: Vector3,
	PauseUntil: number,
}

local FOLDER_NAME = "AmbientAnimals"

local AmbientController = {}

local wanderers: { Wanderer } = {}
local rng = Random.new()
local folder: Folder? = nil

-- Le mode Sniper les cache : seuls ses 7 animaux doivent se voir pendant la visée
function AmbientController:SetVisible(visible: boolean)
	if folder then
		folder.Parent = if visible then Workspace else nil
	end
end

local function randomAround(home: Vector3, radius: number, halfWidth: number): Vector3
	local angle = rng:NextNumber() * math.pi * 2
	local distance = rng:NextNumber() * radius
	local x = math.clamp(home.X + math.cos(angle) * distance, -halfWidth, halfWidth)
	return Vector3.new(x, home.Y, home.Z + math.sin(angle) * distance)
end

function AmbientController:Start()
	local cfg = Launch.Ambient
	local halfWidth = World.Lane.Width / 2 - cfg.WallMargin
	local edge = Zones.Layout.EdgeMargin

	local container = Instance.new("Folder")
	container.Name = FOLDER_NAME
	container.Parent = Workspace
	folder = container

	for zoneIndex = 1, Zones.lastPlayableIndex() do
		local zone = Zones.List[zoneIndex]
		local d0, d1 = WorldLayout.zoneSpan(zoneIndex, Zones.Layout.ZoneLength)
		local species = {}
		for _, animal in Animals.ByZone[zone.Id] do
			if animal.Rank <= cfg.MaxRank then
				table.insert(species, animal)
			end
		end
		for index = 1, cfg.PerZone do
			local animal = species[rng:NextInteger(1, #species)]
			local home = Vector3.new(
				(rng:NextNumber() * 2 - 1) * halfWidth,
				0,
				-(d0 + edge + rng:NextNumber() * (d1 - d0 - 2 * edge))
			)
			local facing = CFrame.new(home) * CFrame.Angles(0, rng:NextNumber() * math.pi * 2, 0)
			local model = ProvisionalAnimal.build(`{zone.Id}_{index}`, animal.Id, nil, "Normal", facing)
			model.Parent = container
			table.insert(wanderers, {
				Root = model.PrimaryPart :: BasePart,
				Home = home,
				Position = home,
				Target = home,
				PauseUntil = os.clock() + rng:NextNumber() * cfg.PauseMax,
			})
		end
	end

	RunService.Heartbeat:Connect(function(dt: number)
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local eye = camera.CFrame.Position
		local now = os.clock()
		for _, wanderer in wanderers do
			if now < wanderer.PauseUntil or (wanderer.Position - eye).Magnitude > cfg.ActiveDistance then
				continue
			end
			local toTarget = wanderer.Target - wanderer.Position
			local step = cfg.Speed * dt
			if toTarget.Magnitude <= step then
				-- Arrivé : petite pause, puis un nouveau but autour de son coin
				wanderer.Position = wanderer.Target
				wanderer.Target = randomAround(wanderer.Home, cfg.WanderRadius, halfWidth)
				wanderer.PauseUntil = now + cfg.PauseMin + rng:NextNumber() * (cfg.PauseMax - cfg.PauseMin)
			else
				wanderer.Position += toTarget.Unit * step
				wanderer.Root.CFrame = CFrame.lookAt(wanderer.Position, wanderer.Position + toTarget.Unit)
			end
		end
	end)
end

return AmbientController
