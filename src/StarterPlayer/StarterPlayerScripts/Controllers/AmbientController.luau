--!strict
-- Animaux d'ambiance du couloir (doc 02 §5, doc 06 §4) : quelques animaux par zone, qui errent pour que le couloir soit vivant. Créés par le client, purement décoratifs : aucun
-- lien avec les tirages du serveur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local AnimalAnims = require(ReplicatedStorage.Config.AnimalAnims)
local Animals = require(ReplicatedStorage.Config.Animals)
local Launch = require(ReplicatedStorage.Config.Launch)
local World = require(ReplicatedStorage.Config.World)
local Zones = require(ReplicatedStorage.Config.Zones)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)
local ProvisionalAnimal = require(ReplicatedStorage.Shared.ProvisionalAnimal)
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)

type Wanderer = {
	Root: BasePart,
	Rig: AnimalRig.Rig?, -- animal fini : marche et vie sur place (Config/AnimalAnims)
	Facing: Vector3,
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

-- Direction `from` tournée vers `to` (à l'horizontale), d'au plus `most` radians
local function turn(from: Vector3, to: Vector3, most: number): Vector3
	local gap = math.atan2(from.Z * to.X - from.X * to.Z, from.X * to.X + from.Z * to.Z)
	return CFrame.Angles(0, math.clamp(gap, -most, most), 0):VectorToWorldSpace(from)
end

function AmbientController:Start()
	task.spawn(AnimalRig.preload)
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
				Rig = AnimalRig.animate(model, animal.Id, rng:NextNumber()),
				Facing = facing.LookVector,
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
			local away = (wanderer.Position - eye).Magnitude
			if away > cfg.ActiveDistance then
				continue
			end
			local rig = if away <= AnimalAnims.MaxDistance then wanderer.Rig else nil
			if now < wanderer.PauseUntil then
				if rig then
					rig:Step(dt, 0)
				end
				continue
			end
			local toTarget = wanderer.Target - wanderer.Position
			local step = cfg.Speed * dt
			if toTarget.Magnitude <= step then
				-- Arrivé : petite pause, puis un nouveau but autour de son coin
				wanderer.Position = wanderer.Target
				wanderer.Target = randomAround(wanderer.Home, cfg.WanderRadius, halfWidth)
				wanderer.PauseUntil = now + cfg.PauseMin + rng:NextNumber() * (cfg.PauseMax - cfg.PauseMin)
				if rig then
					rig:Step(dt, 0)
				end
			else
				-- Il tourne vers son but sans pivoter d'un coup
				wanderer.Position += toTarget.Unit * step
				wanderer.Facing = turn(wanderer.Facing, toTarget.Unit, AnimalAnims.TurnSpeed * dt)
				wanderer.Root.CFrame = CFrame.lookAt(wanderer.Position, wanderer.Position + wanderer.Facing)
				if rig then
					rig:Step(dt, step)
				end
			end
		end
	end)
end

return AmbientController
