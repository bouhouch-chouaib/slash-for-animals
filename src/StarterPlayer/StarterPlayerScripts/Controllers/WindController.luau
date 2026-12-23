--!strict
-- Vent du hub (doc 03 §6, règle 5 : rien de statique ; Config/World.Wind), joué côté client :
-- - DecorCloth : pans des toiles des stands, parcourus par une vague, et leur bord qui se balance ;
-- - DecorSway : herbes, fleurs et arbres, penchés autour de leur pied ;
-- - quelques feuilles vertes ou roses emportées autour de la caméra, surtout pendant les rafales.
-- Seul ce qui est assez près de la caméra, et devant elle, bouge.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LightingController = require(script.Parent.LightingController)
local Wind = require(ReplicatedStorage.Shared.Wind)
local World = require(ReplicatedStorage.Config.World)

local cfg = World.Wind
local DIRECTION = Vector3.new(cfg.Direction.X, 0, cfg.Direction.Z).Unit
local LEAN_AXIS = Vector3.new(DIRECTION.Z, 0, -DIRECTION.X) -- tourner autour : pencher dans le sens du vent
local TURN = math.pi * 2
local GROUND = World.Hub.FloorY + 0.3 -- au ras de l'herbe

local WindController = {}

type Cloth = { rest: CFrame, from: number, to: number, hang: boolean, across: number, half: number, deep: number }
type Plant = { foot: CFrame, body: CFrame, angle: number, phase: number, range: number }
type Leaf = {
	part: Part,
	position: Vector3,
	turn: CFrame,
	axis: Vector3,
	spin: number,
	speed: number,
	fall: number,
	phase: number,
	age: number,
	life: number,
}

local cloths: { [Instance]: Cloth } = {}
local plants: { [Instance]: Plant } = {}
-- Ceux qui bougent en ce moment (assez près), refaits toutes les RefreshSeconds
local nearCloths: { BasePart } = {}
local nearPlants: { BasePart } = {}
local leaves: { Leaf } = {}
local idle: { Part } = {} -- feuilles prêtes à resservir
local leafFolder: Folder? = nil
local owed = 0 -- part de feuille due depuis la dernière
local rng = Random.new()

-- Pièces à bouger cette image
local parts: { BasePart } = {}
local frames: { CFrame } = {}

local function between(range: { number }): number
	return rng:NextNumber(range[1], range[2])
end

local function addCloth(instance: Instance)
	local from, to = instance:GetAttribute("WindFrom"), instance:GetAttribute("WindTo")
	if not instance:IsA("BasePart") or typeof(from) ~= "number" or typeof(to) ~= "number" then
		return
	end
	cloths[instance] = {
		rest = instance.CFrame,
		from = from,
		to = to,
		hang = instance:GetAttribute("WindHang") == true,
		across = instance.Position.X,
		half = instance.Size.Y / 2,
		deep = instance.Size.Z,
	}
end

local function addPlant(instance: Instance)
	local angle, down = instance:GetAttribute("Sway"), instance:GetAttribute("SwayFoot")
	if not instance:IsA("BasePart") or typeof(angle) ~= "number" or typeof(down) ~= "number" then
		return
	end
	local foot = CFrame.new(instance.CFrame * Vector3.new(0, -down, 0))
	plants[instance] = {
		foot = foot,
		body = foot:Inverse() * instance.CFrame,
		angle = math.rad(angle),
		phase = -foot.Position:Dot(DIRECTION) * cfg.Sway.Across, -- la vague traverse la pelouse
		range = if down * 2 > cfg.Sway.TallHeight then cfg.Sway.TallRange else cfg.Sway.SmallRange,
	}
end

local function refresh(eye: CFrame)
	local function visible(point: Vector3, range: number): boolean
		local away = point - eye.Position
		return away.Magnitude < range and away:Dot(eye.LookVector) > -cfg.Behind
	end
	table.clear(nearCloths)
	table.clear(nearPlants)
	for part, cloth in cloths do
		if visible(cloth.rest.Position, cfg.Cloth.Range) then
			table.insert(nearCloths, part :: BasePart)
		end
	end
	for part, plant in plants do
		if visible(plant.foot.Position, plant.range) then
			table.insert(nearPlants, part :: BasePart)
		end
	end
end

local function clothFrame(cloth: Cloth, now: number, strength: number): CFrame
	local look = cfg.Cloth
	local rise = Wind.clothLift(cloth.to, cloth.across, now, strength, look)
	if cloth.hang then
		-- Bord qui pend : il suit l'avant de la toile et se balance autour de son haut
		local wave = math.sin(look.Speed * now - look.Ripple - look.SwingLag + look.Across * cloth.across)
		local swing = math.rad(if wave > 0 then look.Swing.Out else look.Swing.In) * wave * strength
		return (cloth.rest + Vector3.new(0, rise, 0))
			* CFrame.new(0, cloth.half, 0)
			* CFrame.Angles(swing, 0, 0)
			* CFrame.new(0, -cloth.half, 0)
	end
	local start = Wind.clothLift(cloth.from, cloth.across, now, strength, look)
	local tilt = math.atan((rise - start) / cloth.deep)
	return (cloth.rest + Vector3.new(0, (rise + start) / 2, 0)) * CFrame.Angles(tilt, 0, 0)
end

local function leafPart(): Part
	local reused = table.remove(idle)
	if reused then
		return reused
	end
	local part = Instance.new("Part")
	part.Name = "Leaf"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	-- Galet aplati : la silhouette d'une feuille ou d'un pétale
	local shape = Instance.new("SpecialMesh")
	shape.MeshType = Enum.MeshType.Sphere
	shape.Parent = part
	return part
end

local function spawnLeaf(eye: CFrame)
	local look, hub = cfg.Leaves, World.Hub
	local ahead = Vector3.new(eye.LookVector.X, 0, eye.LookVector.Z)
	ahead = if ahead.Magnitude > 0.01 then ahead.Unit else -Vector3.zAxis
	local life = between(look.Seconds)
	local at = eye.Position
		+ ahead * between(look.Ahead)
		+ ahead:Cross(Vector3.yAxis) * rng:NextNumber(-look.Aside, look.Aside)
		- DIRECTION * look.Speed[1] * life / 3 -- elle traverse la vue au milieu de sa vie
	local edge = hub.Width / 2 - 3
	local part = leafPart()
	part.Size = Vector3.new(table.unpack(look.Size)) * between(look.Scale)
	part.Color = Color3.fromHex(look.Colors[rng:NextInteger(1, #look.Colors)])
	part.Transparency = 1
	part.Parent = leafFolder
	table.insert(leaves, {
		part = part,
		position = Vector3.new(
			math.clamp(at.X, -edge, edge),
			hub.FloorY + between(look.Height),
			math.clamp(at.Z, 3, hub.Depth - 3)
		),
		turn = CFrame.Angles(rng:NextNumber(0, TURN), rng:NextNumber(0, TURN), 0),
		axis = rng:NextUnitVector(),
		spin = between(look.Spin),
		speed = between(look.Speed),
		fall = between(look.Fall),
		phase = rng:NextNumber(0, TURN),
		age = 0,
		life = life,
	})
end

local function updateLeaves(dt: number, now: number, strength: number, eye: CFrame)
	local look = cfg.Leaves
	-- Pas de feuilles vertes sous la neige ni les météores (Config/Weather, Config/Season)
	local calm = (workspace:GetAttribute("Weather") or "") == "" and (workspace:GetAttribute("Season") or "") == ""
	if LightingController:GetBiome() == "Hub" and calm then
		local rate = look.PerSecond
		owed += dt * (rate.Calm + (rate.Gust - rate.Calm) * Wind.gust(now, cfg))
		while owed >= 1 do
			owed -= 1
			if #leaves < look.Max then
				spawnLeaf(eye)
			end
		end
	end
	local wall = World.Hub.Width / 2 - 2
	for index = #leaves, 1, -1 do
		local leaf = leaves[index]
		leaf.age += dt
		local p = leaf.position + DIRECTION * leaf.speed * strength * dt - Vector3.yAxis * leaf.fall * dt
		if p.Y < GROUND or (math.abs(p.X) > wall and p.Y < World.Lane.WallHeight) then
			-- Posée dans l'herbe ou contre une falaise : elle finit de disparaître sur place
			leaf.life = math.min(leaf.life, leaf.age + look.FadeSeconds)
		else
			leaf.position = p
		end
		if leaf.age >= leaf.life then
			leaf.part.Parent = nil
			table.insert(idle, leaf.part)
			leaves[index] = leaves[#leaves]
			table.remove(leaves)
			continue
		end
		local shown = math.min(1, leaf.age / look.FadeSeconds, (leaf.life - leaf.age) / look.FadeSeconds)
		local near, far = look.NearFade[1], look.NearFade[2]
		local distance = (leaf.position - eye.Position).Magnitude
		leaf.part.Transparency = 1 - shown * math.clamp((distance - near) / (far - near), 0, 1)
		local height = math.max(leaf.position.Y + math.sin(now * look.FlutterSpeed + leaf.phase) * look.Flutter, GROUND)
		table.insert(parts, leaf.part)
		table.insert(
			frames,
			CFrame.new(leaf.position.X, height, leaf.position.Z)
				* CFrame.fromAxisAngle(leaf.axis, leaf.phase + leaf.spin * leaf.age)
				* leaf.turn
		)
	end
end

local function watch(tag: string, add: (Instance) -> (), known: { [Instance]: any })
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(instance)
		known[instance] = nil
	end)
	for _, instance in CollectionService:GetTagged(tag) do
		add(instance)
	end
end

function WindController:Start()
	local folder = Instance.new("Folder")
	folder.Name = "WindLeaves"
	folder.Parent = workspace
	leafFolder = folder

	watch(World.Tags.DecorCloth, addCloth, cloths)
	watch(World.Tags.DecorSway, addPlant, plants)

	local sinceRefresh = math.huge
	RunService.RenderStepped:Connect(function(dt)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		sinceRefresh += dt
		if sinceRefresh >= cfg.RefreshSeconds then
			sinceRefresh = 0
			refresh(camera.CFrame)
		end
		local now = os.clock()
		local strength = Wind.strength(now, cfg)
		table.clear(parts)
		table.clear(frames)
		for _, part in nearCloths do
			local cloth = cloths[part]
			if cloth then
				table.insert(parts, part)
				table.insert(frames, clothFrame(cloth, now, strength))
			end
		end
		for _, part in nearPlants do
			local plant = plants[part]
			if plant then
				-- Toujours un peu penchée dans le sens du vent, avec un va-et-vient autour
				local lean = plant.angle * strength * (0.35 + 0.65 * math.sin(cfg.Sway.Speed * now + plant.phase))
				table.insert(parts, part)
				table.insert(frames, plant.foot * CFrame.fromAxisAngle(LEAN_AXIS, lean) * plant.body)
			end
		end
		updateLeaves(dt, now, strength, camera.CFrame)
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

return WindController
