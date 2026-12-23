--!strict
-- Le lobby pendant un événement météo (Config/WeatherDecor) : la verdure change de couleur en vague depuis la bande de
-- lancement, les arbres et les buissons laissent la place à d'autres, des objets apparaissent. Tout se passe chez le
-- joueur et tout revient à la fin : les pièces de la place gardent leur couleur dans `painted`, les arbres d'origine
-- sont seulement cachés. Avec le streaming, une pièce peut arriver en cours d'événement : elle est traitée en arrivant.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local WeatherDecor = require(ReplicatedStorage.Config.WeatherDecor)
local World = require(ReplicatedStorage.Config.World)

type Job = { At: number, Run: () -> () }

local RISE = 0.35 -- un objet sort du sol en grossissant (secondes)
local SEED = 20261216

local Scenery = {}

local event: string? = nil
local folder: Folder? = nil
-- Pas de tables faibles : le moteur y oublie les pièces, et leur couleur d'origine serait perdue. Une pièce qui part
-- (streaming) en est retirée dans `start`
local painted: { [Instance]: Color3 } = {}
local hidden: { [Instance]: boolean } = {}
local swapped: { [Model]: Model } = {}
local jobs: { Job } = {} -- triés, le plus proche en dernier
local growing: { { Model: Model, Scale: number, Age: number, Rest: CFrame } } = {}
local clock = 0

local function find(path: string): Instance?
	local found: Instance? = Workspace
	for _, name in string.split(path, "/") do
		found = found and found:FindFirstChild(name)
	end
	return found
end

-- Couleur d'une pièce de verdure pendant l'événement ; nil si ce n'en est pas une
local function tone(color: Color3, look: WeatherDecor.Look): Color3?
	local green = WeatherDecor.Green
	local h, s, v = color:ToHSV()
	if h < green.Hue[1] or h > green.Hue[2] or s < green.Saturation then
		return nil
	end
	local a = math.clamp((v - green.Value[1]) / (green.Value[2] - green.Value[1]), 0, 1)
	return Color3.fromHex(look.Paint.Dark):Lerp(Color3.fromHex(look.Paint.Light), a)
end

local function delayFor(point: Vector3): number
	local wave = WeatherDecor.Wave
	return (point - wave.From).Magnitude / wave.Speed
end

local function queue(point: Vector3, run: () -> ())
	table.insert(jobs, { At = clock + delayFor(point), Run = run })
end

local function paint(part: BasePart, look: WeatherDecor.Look)
	local base = painted[part] or part.Color
	local color = tone(base, look)
	if color then
		painted[part] = base
		queue(part.Position, function()
			part.Color = color
		end)
	end
end

local function models(): Instance?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local weather = assets and assets:FindFirstChild(WeatherDecor.Folder)
	return if weather and event then weather:FindFirstChild(event) else nil
end

-- Pose un modèle au sol ; il sort de terre en grossissant
local function place(name: string, spot: CFrame, scale: number, glow: string?): Model?
	local source = models()
	local asset = source and source:FindFirstChild(name)
	if not asset or not asset:IsA("Model") or not folder then
		return nil
	end
	local model = asset:Clone()
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
		end
	end
	if glow and model.PrimaryPart then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromHex(glow)
		light.Range = 12 * scale
		light.Brightness = 0.6
		light.Shadows = false
		light.Parent = model.PrimaryPart
	end
	local box, size = model:GetBoundingBox()
	local lift = model:GetPivot().Position.Y - (box.Position.Y - size.Y / 2)
	local rest = spot * CFrame.new(0, lift * scale, 0)
	model:ScaleTo(0.05)
	model:PivotTo(rest)
	model.Parent = folder
	table.insert(growing, { Model = model, Scale = scale, Age = 0, Rest = rest })
	return model
end

local function setHidden(tree: Model, hide: boolean)
	for _, part in tree:GetDescendants() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = if hide then 1 else 0
		end
	end
end

local function pick(swaps: { WeatherDecor.Swap }, random: Random): WeatherDecor.Swap
	local total = 0
	for _, swap in swaps do
		total += swap.Share
	end
	local at = random:NextNumber() * total
	for _, swap in swaps do
		at -= swap.Share
		if at <= 0 then
			return swap
		end
	end
	return swaps[#swaps]
end

local function swapTree(tree: Model, look: WeatherDecor.Look)
	local swaps = look.Trees[tree.Name]
	if not swaps or swapped[tree] then
		return
	end
	local box, size = tree:GetBoundingBox()
	local foot = box.Position - Vector3.yAxis * size.Y / 2
	-- Le même tirage chez tous les joueurs : il ne dépend que de la place de l'arbre
	local random = Random.new(SEED + math.floor(foot.X * 7 + foot.Z * 131))
	local swap = pick(swaps, random)
	local yaw, scale = random:NextNumber(0, math.pi * 2), swap.Scale * random:NextNumber(0.85, 1.2)
	queue(foot, function()
		local model = place(swap.Name, CFrame.new(foot) * CFrame.Angles(0, yaw, 0), scale)
		if model then
			swapped[tree] = model
			hidden[tree] = true
			setHidden(tree, true)
		end
	end)
end

-- Une pièce vient d'arriver (streaming) : elle prend les couleurs de l'événement
local function arrived(instance: Instance)
	local look = if event then WeatherDecor.ById[event] else nil
	if not look then
		return
	end
	if instance:IsA("Part") then
		paint(instance, look)
	elseif instance:IsA("MeshPart") then
		local tree = instance:FindFirstAncestorOfClass("Model")
		if tree and hidden[tree] then
			instance.LocalTransparencyModifier = 1
		end
	elseif instance:IsA("Model") and look.Trees[instance.Name] then
		-- Ses pièces arrivent juste après lui
		task.delay(1, function()
			if instance.Parent and event and WeatherDecor.ById[event] == look then
				swapTree(instance, look)
			end
		end)
	end
end

local function sortJobs()
	table.sort(jobs, function(a, b)
		return a.At > b.At
	end)
end

function Scenery.set(id: string?)
	if id == event then
		return
	end
	-- Même décor sous un autre ciel (le traîneau de Noël) : rien à reposer
	local from = if event then WeatherDecor.ById[event] else nil
	local to = if id then WeatherDecor.ById[id] else nil
	if from and to and from.Items == to.Items and from.Trees == to.Trees and from.Paint == to.Paint then
		event = id
		return
	end
	table.clear(jobs)
	table.clear(growing)
	event = id
	clock = 0

	-- Les objets de l'événement d'avant s'en vont avec la vague
	local old = folder
	folder = nil
	if old then
		for _, model in old:GetChildren() do
			if model:IsA("Model") then
				queue(model:GetPivot().Position, function()
					model:Destroy()
				end)
			end
		end
		task.delay(6, function()
			old:Destroy()
		end)
	end
	for instance in hidden do
		local tree = instance :: Model
		if id == nil or not WeatherDecor.ById[id].Trees[tree.Name] then
			hidden[tree] = nil
			queue(tree:GetPivot().Position, function()
				setHidden(tree, false)
			end)
		end
	end
	table.clear(swapped)

	local look = if id then WeatherDecor.ById[id] else nil
	if not look then
		for part, color in painted do
			local piece = part :: BasePart
			queue(piece.Position, function()
				piece.Color = color
				painted[piece] = nil
			end)
		end
		sortJobs()
		return
	end

	local made = Instance.new("Folder")
	made.Name = "WeatherScenery"
	made.Parent = Workspace
	folder = made
	for _, path in WeatherDecor.Roots do
		local root = find(path)
		for _, part in if root then root:GetDescendants() else {} do
			if part:IsA("Part") then
				paint(part, look)
			end
		end
	end
	for _, path in WeatherDecor.TreeRoots do
		local trees = find(path)
		for _, tree in if trees then trees:GetDescendants() else {} do
			if tree:IsA("Model") then
				swapTree(tree, look)
			end
		end
	end
	for _, item in look.Items do
		local spot = CFrame.new(item.X, World.Hub.FloorY, item.Z) * CFrame.Angles(0, math.rad(item.Yaw), 0)
		queue(spot.Position, function()
			place(item.Name, spot, item.Scale, if item.Glow then look.Flash else nil)
		end)
	end
	sortJobs()
end

function Scenery.start()
	for _, name in { "Hub", "Lane" } do
		local root = Workspace:WaitForChild(name)
		root.DescendantRemoving:Connect(function(instance: Instance)
			painted[instance] = nil
			hidden[instance] = nil
			swapped[instance :: any] = nil
		end)
		root.DescendantAdded:Connect(function(instance: Instance)
			if event and (instance:IsA("BasePart") or instance:IsA("Model")) then
				for _, path in WeatherDecor.Roots do
					local at = find(path)
					if at and instance:IsDescendantOf(at) then
						local before = #jobs
						arrived(instance)
						if #jobs > before then
							-- Arrivée après la vague : tout de suite
							jobs[#jobs].At = clock
						end
						return
					end
				end
			end
		end)
	end
	RunService.Heartbeat:Connect(function(dt: number)
		if #jobs == 0 and #growing == 0 then
			return
		end
		clock += dt
		for _ = 1, WeatherDecor.Wave.PerFrame do
			local job = jobs[#jobs]
			if not job or job.At > clock then
				break
			end
			table.remove(jobs)
			job.Run()
		end
		for index = #growing, 1, -1 do
			local item = growing[index]
			item.Age += dt
			local a = math.min(item.Age / RISE, 1)
			-- Dépasse un peu sa taille, puis revient
			local grow = if a >= 1 then 1 else math.max(0.05, 1 - (1 - a) ^ 2 * math.cos(a * 4.5))
			if item.Model.Parent then
				item.Model:ScaleTo(item.Scale * grow)
				item.Model:PivotTo(item.Rest)
			end
			if a >= 1 then
				growing[index] = growing[#growing]
				growing[#growing] = nil
			end
		end
	end)
end

return Scenery
