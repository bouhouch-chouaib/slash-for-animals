--!strict
-- Animaux du couloir (doc 02 §5, doc 05 §3 bis) : ils sortent d'une porte, traversent à leur façon et rentrent
-- dans celle d'en face. Tous passent par toutes les paires de portes de leur biome, sauf les plus rares à la
-- première et les plus communs à la dernière ; plus ils sont rares, moins ils passent. Créés par le client, purement décoratifs : aucun lien avec les
-- tirages du serveur. Les animaux de passage annoncés par le serveur traversent aussi (SetGuest), éclairés d'un
-- pilier de lumière, dans chaque biome peuplé : celui d'un événement météo, et l'animal mystère, qui surgit au milieu
-- du couloir et s'y dissout en glitchant.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local AnimalAnims = require(ReplicatedStorage.Config.AnimalAnims)
local AnimalMoves = require(ReplicatedStorage.Config.AnimalMoves)
local Animals = require(ReplicatedStorage.Config.Animals)
local Launch = require(ReplicatedStorage.Config.Launch)
local Mystery = require(ReplicatedStorage.Config.Mystery)
local Rolls = require(ReplicatedStorage.Config.Rolls)
local SniperFocus = require(ReplicatedStorage.Config.SniperFocus)
local Theme = require(ReplicatedStorage.Config.Theme)
local World = require(ReplicatedStorage.Config.World)
local Zones = require(ReplicatedStorage.Config.Zones)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)
local Crossing = require(ReplicatedStorage.Shared.Crossing)
local ProvisionalAnimal = require(ReplicatedStorage.Shared.ProvisionalAnimal)
local RollMath = require(ReplicatedStorage.Shared.RollMath)
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)
local Glitch = require(script.Parent.Parent.UI.Glitch)

-- Un animal en train de traverser, toujours seul
type Crosser = {
	Id: string,
	Side: number, -- mur d'où il est parti : -1 ou 1
	Shift: number, -- de combien il passe à côté du milieu de la porte
	Path: Crossing.Path,
	Walker: Crossing.Walker,
	Model: Model,
	Root: BasePart,
	Rig: AnimalRig.Rig?, -- animal fini : marche et vie sur place (Config/AnimalAnims)
	Facing: Vector3,
	Glitch: Glitch.Glitch?, -- animal mystère
	Leaving: boolean?, -- il se dissout…
	Gone: boolean?, -- …et n'est plus là
}

type Door = {
	Z: number,
	Species: { { Animal: Animals.Animal, NextAt: number } },
	Crossers: { Crosser },
	FreeAt: { [number]: number }, -- par mur (-1 ou 1) : pas de sortie avant ce moment
}

type Visitor = { Animal: Animals.Animal, Zone: string? } -- Zone : le seul biome où il passe (nil : tous)

type Biome = {
	Id: string,
	Near: number,
	Far: number,
	Doors: { Door },
	Clock: number,
	Alive: boolean,
	GuestAt: { [string]: number },
}

local FOLDER_NAME = "AmbientAnimals"
local DEFAULT_STRIDE = 0.9 -- animal provisoire, sans animation : longueur d'un cycle, en part de sa hauteur
local SHIFT_TRIES = 6 -- tirages pour trouver un passage loin des autres
local STOPS_SHARE = 1.5 -- une traversée dure à peu près ça × le temps sans arrêt (peuple le couloir au départ)
local FLOOR_Y = 0
local GUEST_PAUSE = 2.5 -- entre deux traversées d'un animal de passage dans un même biome (secondes)
local GUEST_PILLAR = { Width = 13, Height = 70, Transparency = 0.05 }
local LOOK_AHEAD = 2 -- studs : il s'arrête avant d'entrer dans la scène d'un Lancer

local AmbientController = {}

local biomes: { Biome } = {}
local random = Random.new()
local folder: Folder? = nil
local shown = true
-- Animaux de passage dans le couloir, par source : « Weather » (WeatherController), « Mystery » (MysteryController)
local guests: { [string]: Visitor } = {}
local scene: Vector3? = nil -- point de chute d'un Lancer en cours : place libre autour

local function rng(): number
	return random:NextNumber()
end

-- Le mode Sniper les cache : seuls ses 7 animaux doivent se voir pendant la visée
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

-- Mode Lancer : fait de la place autour du point de chute avant que la caméra n'arrive. Ceux qui y sont s'en
-- vont, les autres attendent au bord jusqu'à la fin (`nil`)
function AmbientController:KeepClear(center: Vector3?)
	scene = center
	if not center then
		return
	end
	for _, biome in biomes do
		for _, door in biome.Doors do
			for index = #door.Crossers, 1, -1 do
				local crosser = door.Crossers[index]
				if inScene(crosser.Root.Position.X, crosser.Root.Position.Z) then
					crosser.Model:Destroy()
					table.remove(door.Crossers, index)
				end
			end
		end
	end
end

-- Direction `from` tournée vers `to` (à l'horizontale), d'au plus `most` radians
local function turn(from: Vector3, to: Vector3, most: number): Vector3
	local gap = math.atan2(from.Z * to.X - from.X * to.Z, from.X * to.X + from.Z * to.Z)
	return CFrame.Angles(0, math.clamp(gap, -most, most), 0):VectorToWorldSpace(from)
end

local function pause(rank: number): number
	local cfg = Launch.Ambient
	return cfg.Every[math.clamp(rank + 1, 1, #cfg.Every)] * (1 + (rng() * 2 - 1) * cfg.EveryJitter)
end

-- Mur d'où cette espèce peut sortir maintenant (nil : aucun). Jamais du même mur qu'un identique encore en
-- chemin : ils se croisent, ils ne se suivent pas
local function freeSide(door: Door, id: string, clock: number): number?
	local free = { [-1] = clock >= door.FreeAt[-1], [1] = clock >= door.FreeAt[1] }
	local same = 0
	for _, crosser in door.Crossers do
		if crosser.Id == id then
			same += 1
			free[crosser.Side] = false
		end
	end
	if same >= Launch.Ambient.MaxSame then
		return nil
	end
	local first = if rng() < 0.5 then -1 else 1
	return if free[first] then first elseif free[-first] then -first else nil
end

-- Passage le plus loin de ceux des animaux déjà en chemin
local function openShift(door: Door, drift: number): number
	local best, bestGap = 0, -1
	for _ = 1, SHIFT_TRIES do
		local shift = (rng() * 2 - 1) * drift
		local gap = math.huge
		for _, crosser in door.Crossers do
			gap = math.min(gap, math.abs(crosser.Shift - shift))
		end
		if gap > bestGap then
			best, bestGap = shift, gap
		end
	end
	return best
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
	low.Parent, high.Parent = root, root
	local beam = Instance.new("Beam")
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
	outline.FillTransparency = 1
	outline.OutlineColor = color
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Parent = model
end

-- Lance une traversée. `progress` : part du trajet déjà faite (couloir déjà vivant à l'arrivée du joueur)
local function spawn(door: Door, animal: Animals.Animal, side: number, progress: number)
	local move = AnimalMoves.ById[animal.Id]
	local inside = World.Lane.Width / 2 + AnimalMoves.Inside + animal.Height * animal.Long / 2
	local shift = openShift(door, move.Drift or AnimalMoves.Drift)
	local clear = AnimalMoves.DoorClear
	-- Le décalage est compté vers la gauche de l'animal : on le retourne pour le comparer d'un mur à l'autre
	local path = Crossing.path(move, side * inside, door.Z, -side * inside, door.Z, clear, -side * shift, rng)
	local set = AnimalAnims.ById[animal.Id]
	local stride = (if set then set.Stride else DEFAULT_STRIDE) * animal.Height
	local walker = Crossing.walker(move, path, stride, AnimalMoves.Accel, clear, rng)
	walker.Distance = progress * path.Length

	local model = ProvisionalAnimal.build(animal.Id, animal.Id, nil, "Normal", CFrame.new(0, -100, 0))
	if animal.Event then
		shine(model, animal)
	end
	model.Parent = folder
	local glitch = nil
	if animal.Event == Mystery.Id then
		glitch = Glitch.attach(model, true)
		glitch:Appear(Mystery.Glitch.Appear)
	end
	table.insert(door.Crossers, {
		Id = animal.Id,
		Side = side,
		Shift = shift,
		Path = path,
		Walker = walker,
		Model = model,
		Root = model.PrimaryPart :: BasePart,
		Rig = AnimalRig.animate(model, animal.Id, rng()),
		Facing = Vector3.new(-side, 0, 0),
		Glitch = glitch,
	})
end

-- Avance une traversée ; rend vrai quand l'animal est rentré en face
local function step(crosser: Crosser, dt: number, eye: Vector3): boolean
	local moved = 0
	local aheadX, aheadZ = Crossing.at(crosser.Path, crosser.Walker.Distance + LOOK_AHEAD)
	if not inScene(aheadX, aheadZ) then
		moved = crosser.Walker:Step(dt)
	end
	local x, z, hx, hz = Crossing.at(crosser.Path, crosser.Walker.Distance)
	local position = Vector3.new(x, FLOOR_Y, z)
	if moved > 0 then
		crosser.Facing = turn(crosser.Facing, Vector3.new(hx, 0, hz), AnimalAnims.TurnSpeed * dt)
	end
	crosser.Root.CFrame = CFrame.lookAt(position, position + crosser.Facing)
	if crosser.Rig and (position - eye).Magnitude <= AnimalAnims.MaxDistance then
		crosser.Rig:Step(dt, moved)
	end
	-- L'animal mystère se dissout avant la porte, ou dès que son temps est fini
	local glitch = crosser.Glitch
	if glitch and not crosser.Leaving then
		local visitor = guests[Mystery.Id]
		local over = not visitor or visitor.Animal.Id ~= crosser.Id
		if over or crosser.Walker.Distance >= crosser.Path.Length * Mystery.Glitch.Leave then
			crosser.Leaving = true
			glitch:Vanish(Mystery.Glitch.Vanish, function()
				crosser.Gone = true
			end)
		end
	end
	return crosser.Gone == true or crosser.Walker.Distance >= crosser.Path.Length
end

local function update(biome: Biome, dt: number, eye: Vector3)
	biome.Clock += dt
	-- Les animaux de passage dans ce biome : un seul de chaque à la fois, à une porte au hasard
	for source, visitor in guests do
		if (visitor.Zone and visitor.Zone ~= biome.Id) or biome.Clock < (biome.GuestAt[source] or 0) then
			continue
		end
		local here = false
		for _, door in biome.Doors do
			for _, crosser in door.Crossers do
				here = here or crosser.Id == visitor.Animal.Id
			end
		end
		local door = biome.Doors[random:NextInteger(1, #biome.Doors)]
		if not here and not (scene and math.abs(door.Z - scene.Z) < Launch.Ambient.SceneRadius) then
			biome.GuestAt[source] = biome.Clock + GUEST_PAUSE
			local enter = Mystery.Glitch.Enter
			local from = if source == Mystery.Id then random:NextNumber(enter[1], enter[2]) else 0
			spawn(door, visitor.Animal, if rng() < 0.5 then -1 else 1, from)
		end
	end
	for _, door in biome.Doors do
		for index = #door.Crossers, 1, -1 do
			local crosser = door.Crossers[index]
			if step(crosser, dt, eye) then
				crosser.Model:Destroy()
				table.remove(door.Crossers, index)
			end
		end
		if scene and math.abs(door.Z - scene.Z) < Launch.Ambient.SceneRadius then
			continue -- scène d'un Lancer devant cette porte : personne ne sort
		end
		for _, species in door.Species do
			if biome.Clock >= species.NextAt then
				local side = freeSide(door, species.Animal.Id, biome.Clock)
				if side then
					species.NextAt = biome.Clock + pause(species.Animal.Rank)
					door.FreeAt[side] = biome.Clock + Launch.Ambient.DoorGap
					spawn(door, species.Animal, side, 0)
				end
			end
		end
	end
end

-- Le couloir est déjà vivant quand le joueur arrive : autant d'animaux en chemin qu'en temps normal
local function populate(door: Door)
	for _, species in door.Species do
		local animal = species.Animal
		local seconds = World.Lane.Width / AnimalMoves.ById[animal.Id].Speed * STOPS_SHARE
		local expected = seconds / Launch.Ambient.Every[animal.Rank + 1]
		for already = 0, Launch.Ambient.MaxSame - 1 do
			local side = freeSide(door, animal.Id, 0)
			if side and rng() < expected - already then
				spawn(door, animal, side, 0.1 + 0.8 * rng())
			end
		end
	end
end

-- Un biome n'a ses animaux que près de la caméra : 20 biomes peuplés d'un coup pèseraient trop lourd
local function wake(biome: Biome)
	biome.Alive = true
	for _, door in biome.Doors do
		if not scene or math.abs(door.Z - scene.Z) >= Launch.Ambient.SceneRadius then
			populate(door)
		end
	end
end

local function sleep(biome: Biome)
	biome.Alive = false
	for _, door in biome.Doors do
		for _, crosser in door.Crossers do
			crosser.Model:Destroy()
		end
		table.clear(door.Crossers)
		door.FreeAt = { [-1] = 0, [1] = 0 }
	end
end

-- L'animal de passage de cette source (« Weather », « Mystery »), dans ce biome seulement si `zoneId` est donné ; nil : il
-- n'y en a plus. Celui d'un événement qui est
-- en chemin finit sa traversée, l'animal mystère se dissout sur place
function AmbientController:SetGuest(source: string, id: string?, zoneId: string?)
	guests[source] = if id then { Animal = Animals.ById[id], Zone = zoneId } else nil
	for _, biome in biomes do
		biome.GuestAt[source] = 0
	end
end

function AmbientController:Start()
	local container = Instance.new("Folder")
	container.Name = FOLDER_NAME
	container.Parent = Workspace
	folder = container

	local lane = World.Lane
	local zoneLength = Zones.Layout.ZoneLength
	for zoneIndex = 1, Zones.lastPlayableIndex() do
		local d0, d1 = WorldLayout.zoneSpan(zoneIndex, zoneLength)
		local offsets =
			WorldLayout.caveOffsets(zoneLength, lane.CaveSpacing, lane.CaveBoundaryClearance, lane.CaveStagger, 1)
		local biome: Biome =
			{ Id = Zones.List[zoneIndex].Id, Near = d0, Far = d1, Doors = {}, Clock = 0, Alive = false, GuestAt = {} }
		for index, offset in offsets do
			local pair = Rolls.DoorPairs[index]
			local door: Door = { Z = -(d0 + offset), Species = {}, Crossers = {}, FreeAt = { [-1] = 0, [1] = 0 } }
			for _, animal in Animals.forZone(Zones.List[zoneIndex].Id) do
				if pair and RollMath.usesDoor(animal.Rank, pair) then
					local wait = pause(animal.Rank)
					table.insert(door.Species, { Animal = animal, NextAt = wait * rng() })
				end
			end
			table.insert(biome.Doors, door)
		end
		table.insert(biomes, biome)
	end

	-- Les modèles d'abord, pour que personne ne traverse en gris
	task.spawn(function()
		AnimalRig.preload()
		RunService.Heartbeat:Connect(function(dt: number)
			local camera = Workspace.CurrentCamera
			if not camera or not shown then
				return
			end
			local eye = camera.CFrame.Position
			local distance = -eye.Z
			for _, biome in biomes do
				local away = math.max(biome.Near - distance, distance - biome.Far, 0)
				if away <= Launch.Ambient.ActiveDistance then
					if not biome.Alive then
						wake(biome)
					end
					update(biome, dt, eye)
				elseif biome.Alive and away > Launch.Ambient.SleepDistance then
					sleep(biome)
				end
			end
		end)
	end)
end

return AmbientController
