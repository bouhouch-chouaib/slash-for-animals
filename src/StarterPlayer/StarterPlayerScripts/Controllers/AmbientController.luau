--!strict
-- Animaux du couloir (doc 02 §4.3 et §6, doc 05 §3 bis) : ils sortent d'une porte, traversent à leur façon et rentrent
-- dans celle d'en face. Qui passe, où et quand vient de Shared/LaneTraffic et de l'heure du serveur : tous les joueurs
-- voient les mêmes, et le serveur sait lesquels sont là. En Sniper, ce sont eux qu'on vise (Near, Take).
-- Les animaux de passage annoncés par le serveur traversent aussi (SetGuest), éclairés d'un pilier de lumière : celui
-- d'un événement météo dans chaque biome, et l'animal mystère, qui surgit au milieu du couloir et s'y dissout en
-- glitchant.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local AnimalAnims = require(ReplicatedStorage.Config.AnimalAnims)
local Animals = require(ReplicatedStorage.Config.Animals)
local Launch = require(ReplicatedStorage.Config.Launch)
local Loading = require(ReplicatedStorage.Config.Loading)
local Mystery = require(ReplicatedStorage.Config.Mystery)
local SniperFocus = require(ReplicatedStorage.Config.SniperFocus)
local Theme = require(ReplicatedStorage.Config.Theme)
local Zones = require(ReplicatedStorage.Config.Zones)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)
local Crossing = require(ReplicatedStorage.Shared.Crossing)
local Lane = require(ReplicatedStorage.Shared.Lane)
local LaneMath = require(ReplicatedStorage.Shared.LaneMath)
local LaneTraffic = require(ReplicatedStorage.Shared.LaneTraffic)
local ProvisionalAnimal = require(ReplicatedStorage.Shared.ProvisionalAnimal)
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)
local DataController = require(script.Parent.DataController)
local Glitch = require(script.Parent.Parent.UI.Glitch)

-- Un animal en train de traverser, toujours seul
export type Crosser = {
	Key: string,
	Animal: Animals.Animal,
	Passage: LaneTraffic.Passage,
	Track: LaneTraffic.Track,
	Distance: number, -- chemin fait sur son trajet
	Model: Model,
	Root: BasePart,
	Rig: AnimalRig.Rig?, -- animal fini : marche et vie sur place (Config/AnimalAnims)
	Facing: Vector3,
	Glitch: Glitch.Glitch?, -- animal mystère
	Leaving: boolean?, -- il se dissout…
	Gone: boolean?, -- …et n'est plus là
	Held: boolean?, -- arrêté au bord de la scène d'un Lancer
}

-- `Crossers` : nom du passage → l'animal, ou faux quand il est arrivé (ou capturé)
type Door = { Z: number, Crossers: { [string]: Crosser | false } }

type Biome = { Index: number, Near: number, Far: number, Doors: { Door }, Alive: boolean, NextAt: number }

local FOLDER_NAME = "AmbientAnimals"
local FLOOR_Y = 0
local POLL = 0.2 -- secondes entre deux recherches de nouveaux passages
local SEED_WAIT = 60
local GUEST_PILLAR = { Width = 13, Height = 70, Transparency = 0.05 }
local SHINE = "GuestShine" -- pilier et contour d'un animal de passage
local LOOK_AHEAD = 2 -- studs : il s'arrête avant d'entrer dans la scène d'un Lancer

local AmbientController = {}

local biomes: { Biome } = {}
local traffic: LaneTraffic.Traffic
local folder: Folder? = nil
local shown = true
-- Dernière visite de chaque source (« Weather » : WeatherController, « Mystery » : MysteryController)
local visits: { [string]: LaneTraffic.Visit } = {}
local taken: { [string]: boolean } = {} -- passages capturés : le joueur ne les revoit pas
local scene: Vector3? = nil -- point de chute d'un Lancer en cours : place libre autour
local cleared: { [string]: Door } = {} -- passages effacés par cette scène
local ahead = 0 -- dernier biome dont les animaux sont demandés d'avance

-- Les cinématiques les cachent : seul l'animal capturé doit se voir
function AmbientController:SetVisible(visible: boolean)
	shown = visible
	if folder then
		folder.Parent = if visible then Workspace else nil
	end
end

function AmbientController:IsVisible(): boolean
	return shown
end

local function inScene(x: number, z: number): boolean
	local center = scene
	return center ~= nil and (x - center.X) ^ 2 + (z - center.Z) ^ 2 < Launch.Ambient.SceneRadius ^ 2
end

local function drop(door: Door, key: string)
	local crosser = door.Crossers[key]
	if crosser then
		crosser.Model:Destroy()
		door.Crossers[key] = false
	end
end

-- Mode Lancer : fait de la place autour du point de chute avant que la caméra n'arrive. Ceux qui y sont s'en
-- vont, les autres attendent au bord jusqu'à la fin (`nil`) ; chacun reprend alors la place que lui donne l'horloge
function AmbientController:KeepClear(center: Vector3?)
	scene = center
	for _, biome in biomes do
		for _, door in biome.Doors do
			for key, crosser in door.Crossers do
				if crosser and center and inScene(crosser.Root.Position.X, crosser.Root.Position.Z) then
					drop(door, key)
					cleared[key] = door
				elseif crosser and not center then
					crosser.Held = nil
				end
			end
		end
	end
	if not center then
		for key, door in cleared do
			door.Crossers[key] = nil -- encore en chemin ? `poll` le remet à sa place
		end
		table.clear(cleared)
	end
end

-- Direction `from` tournée vers `to` (à l'horizontale), d'au plus `most` radians
local function turn(from: Vector3, to: Vector3, most: number): Vector3
	local gap = math.atan2(from.Z * to.X - from.X * to.Z, from.X * to.X + from.Z * to.Z)
	return CFrame.Angles(0, math.clamp(gap, -most, most), 0):VectorToWorldSpace(from)
end

-- Pilier de lumière et contour : on voit de loin l'animal d'événement
local function shine(model: Model, animal: Animals.Animal)
	local root = model.PrimaryPart
	if not root then
		return
	end
	local color = Color3.fromHex(Theme.Rarity[animal.Rarity])
	local low, high = Instance.new("Attachment"), Instance.new("Attachment")
	high.Position = Vector3.new(0, GUEST_PILLAR.Height, 0)
	low.Name, high.Name = SHINE, SHINE
	low.Parent, high.Parent = root, root
	local beam = Instance.new("Beam")
	beam.Name = SHINE
	beam.Attachment0, beam.Attachment1 = low, high
	beam.Texture = SniperFocus.Textures.Pillar
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureSpeed = 0
	beam.Color = ColorSequence.new(color)
	beam.Transparency = NumberSequence.new(GUEST_PILLAR.Transparency, 1)
	beam.Width0, beam.Width1 = GUEST_PILLAR.Width, GUEST_PILLAR.Width
	beam.FaceCamera = true
	beam.LightEmission = 0.2
	beam.LightInfluence = 0
	beam.ZOffset = -2 -- derrière l'animal
	beam.Parent = root
	local outline = Instance.new("Highlight")
	outline.Name = SHINE
	outline.FillTransparency = 1
	outline.OutlineColor = color
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Parent = model
end

-- Pose l'animal à sa place sur son trajet
local function place(crosser: Crosser, turnBy: number)
	local x, z, hx, hz = Crossing.at(crosser.Track.Path, crosser.Distance)
	local position = Vector3.new(x, FLOOR_Y, z)
	crosser.Facing = turn(crosser.Facing, Vector3.new(hx, 0, hz), turnBy)
	local frame = CFrame.lookAt(position, position + crosser.Facing)
	local root = crosser.Root
	if crosser.Model:IsDescendantOf(Workspace) then
		root.CFrame = frame
	else
		-- Hors du monde, rien ne suit la racine : les pièces soudées (WeldConstraint) resteraient sur place, à des
		-- centaines de studs, et le modèle serait mesuré géant par les scènes d'attaque
		crosser.Model:PivotTo(frame * root.PivotOffset)
	end
end

-- Un animal de plus dans le couloir, là où l'horloge dit qu'il est. Rend faux s'il est déjà arrivé
local function enter(passage: LaneTraffic.Passage, now: number): Crosser | false
	if taken[passage.Key] then
		return false
	end
	local track = traffic:Track(passage)
	local distance, done = track:To(now)
	if done then
		return false
	end
	local animal = Animals.ById[passage.Id]
	local model = ProvisionalAnimal.build(animal.Id, animal.Id, nil, "Normal", CFrame.new(0, -100, 0))
	if animal.Event then
		shine(model, animal)
	end
	local glitch = nil
	if animal.Event == Mystery.Id then
		glitch = Glitch.attach(model, true)
		glitch:Appear(Mystery.Glitch.Appear)
	end
	local crosser: Crosser = {
		Key = passage.Key,
		Animal = animal,
		Passage = passage,
		Track = track,
		Distance = distance,
		Model = model,
		Root = model.PrimaryPart :: BasePart,
		Rig = AnimalRig.animate(model, animal.Id, LaneTraffic.random(passage.Seed)()),
		Facing = Vector3.new(-passage.Side, 0, 0),
		Glitch = glitch,
	}
	place(crosser, math.pi)
	model.Parent = folder
	return crosser
end

-- Avance une traversée ; rend vrai quand l'animal est rentré en face
local function step(crosser: Crosser, now: number, dt: number, eye: Vector3): boolean
	local distance, done = crosser.Track:To(now)
	local aheadX, aheadZ = Crossing.at(crosser.Track.Path, crosser.Distance + LOOK_AHEAD)
	crosser.Held = crosser.Held or inScene(aheadX, aheadZ)
	local moved = 0
	if not crosser.Held then
		moved = distance - crosser.Distance
		crosser.Distance = distance
		place(crosser, if moved > 0 then AnimalAnims.TurnSpeed * dt else 0)
	end
	if crosser.Rig and (crosser.Root.Position - eye).Magnitude <= AnimalAnims.MaxDistance then
		crosser.Rig:Step(dt, moved)
	end
	-- L'animal mystère se dissout avant la porte, ou dès que son temps est fini
	local glitch = crosser.Glitch
	if glitch then
		local visit = crosser.Passage.Visit
		if not crosser.Leaving and (done or (visit ~= nil and now >= visit.Until)) then
			crosser.Leaving = true
			glitch:Vanish(Mystery.Glitch.Vanish, function()
				crosser.Gone = true
			end)
		end
		return crosser.Gone == true
	end
	return done and not crosser.Held
end

-- Cherche les nouveaux passages d'un biome, et oublie ceux qui sont finis depuis longtemps
local function poll(biome: Biome, now: number)
	local current: { { [string]: LaneTraffic.Passage } } = {}
	for index in biome.Doors do
		current[index] = {}
		for _, passage in traffic:Around(biome.Index, index, now) do
			current[index][passage.Key] = passage
		end
	end
	for _, visit in visits do
		for _, passage in traffic:Guests(visit, biome.Index, now) do
			current[passage.Door][passage.Key] = passage
		end
	end
	for index, door in biome.Doors do
		for key, crosser in door.Crossers do
			if not crosser and not current[index][key] then
				door.Crossers[key] = nil
			end
		end
		if scene and math.abs(door.Z - scene.Z) < Launch.Ambient.SceneRadius then
			continue -- scène d'un Lancer devant cette porte : personne ne sort
		end
		for key, passage in current[index] do
			-- Pas encore chargé : il entrera un peu plus tard, là où l'horloge le place alors
			if door.Crossers[key] == nil and AnimalRig.ready(passage.Id) then
				door.Crossers[key] = enter(passage, now)
			end
		end
	end
end

local function sleep(biome: Biome)
	biome.Alive = false
	for _, door in biome.Doors do
		for key in door.Crossers do
			drop(door, key)
		end
		table.clear(door.Crossers)
	end
end

-- L'animal de passage de cette source (Lane.Weather, Lane.Mystery), annoncé par le serveur ; nil : il n'y en a plus.
-- Celui qui est en chemin finit sa traversée, sauf l'animal mystère, qui se dissout sur place
function AmbientController:SetGuest(source: string, id: string?, at: number, untilAt: number, zoneId: string?)
	if id then
		visits[source] = Lane.visit(source, id, at, untilAt, zoneId)
	end
end

-- Les animaux visibles entre ces deux distances (studs depuis l'entrée du couloir)
function AmbientController:Near(from: number, to: number): { Crosser }
	local list: { Crosser } = {}
	for _, biome in biomes do
		for _, door in biome.Doors do
			for _, crosser in door.Crossers do
				if crosser and not crosser.Leaving then
					local distance = -crosser.Root.Position.Z
					if distance >= from and distance <= to then
						table.insert(list, crosser)
					end
				end
			end
		end
	end
	return list
end

-- Le joueur capture celui-ci : il s'arrête, et son modèle passe à qui le demande (à détruire). nil : il n'est plus là
function AmbientController:Take(key: string): Crosser?
	taken[key] = true
	for _, biome in biomes do
		for _, door in biome.Doors do
			local crosser = door.Crossers[key]
			if crosser then
				door.Crossers[key] = false
				for _, item in crosser.Model:GetDescendants() do
					if item.Name == SHINE then
						item:Destroy()
					end
				end
				return crosser
			end
		end
	end
	return nil
end

-- Prépare les animaux du biome atteint par le joueur et du suivant, avant qu'il n'y lance
local function loadAhead()
	local last = Zones.lastPlayableIndex()
	local reached = LaneMath.unlockedIndex(tonumber(DataController:Get("Range")) or 0, Zones.List, last)
	if reached == ahead then
		return
	end
	ahead = reached
	for index = reached, math.min(reached + 1, last) do
		for _, animal in Animals.forZone(Zones.List[index].Id) do
			AnimalRig.load(animal.Id, Loading.Order.Ahead)
		end
	end
end

function AmbientController:Start()
	local container = Instance.new("Folder")
	container.Name = FOLDER_NAME
	container.Parent = Workspace
	folder = container

	task.spawn(function()
		if not game:IsLoaded() then
			game.Loaded:Wait() -- les modèles des animaux doivent être arrivés
		end
		if DataController:IsLoaded() then
			loadAhead()
		end
		DataController.Loaded:Connect(loadAhead)
		DataController.Changed:Connect(function(key: string)
			if key == "Range" then
				loadAhead()
			end
		end)
		for _, animal in Animals.List do
			AnimalRig.load(animal.Id, Loading.Order.Rest)
		end
		AnimalRig.loadEggs(Loading.Order.Rest)

		local deadline = os.clock() + SEED_WAIT
		while not Workspace:GetAttribute(Lane.SeedAttribute) do
			if os.clock() > deadline then
				warn("[AmbientController] graine du couloir introuvable")
				return
			end
			task.wait()
		end
		traffic = Lane.traffic(Workspace:GetAttribute(Lane.SeedAttribute) :: number)
		for zoneIndex, doors in traffic.Doors do
			local near, far = WorldLayout.zoneSpan(zoneIndex, Zones.Layout.ZoneLength)
			local biome: Biome = { Index = zoneIndex, Near = near, Far = far, Doors = {}, Alive = false, NextAt = 0 }
			for index, door in doors do
				biome.Doors[index] = { Z = door.Z, Crossers = {} }
			end
			table.insert(biomes, biome)
		end

		RunService.Heartbeat:Connect(function(dt: number)
			local camera = Workspace.CurrentCamera
			if not camera or not shown then
				return
			end
			local now = Workspace:GetServerTimeNow()
			local eye = camera.CFrame.Position
			local distance = -eye.Z
			local woken = false
			for _, biome in biomes do
				-- Un biome n'a ses animaux que près de la caméra : 20 biomes peuplés d'un coup pèseraient trop lourd
				local away = math.max(biome.Near - distance, distance - biome.Far, 0)
				if away <= Launch.Ambient.ActiveDistance then
					if not biome.Alive then
						if woken then
							continue -- un seul par image : poser tout un biome prend du temps
						end
						woken = true
						biome.Alive = true
						biome.NextAt = 0
					end
					if now >= biome.NextAt then
						biome.NextAt = now + POLL
						poll(biome, now)
					end
					for _, door in biome.Doors do
						for key, crosser in door.Crossers do
							if crosser and step(crosser, now, dt, eye) then
								drop(door, key)
							end
						end
					end
				elseif biome.Alive and away > Launch.Ambient.SleepDistance then
					sleep(biome)
				end
			end
		end)
	end)
end

return AmbientController
