--!strict
-- L'animal chez lui (Config/Nature, doc 07 §C2) : un petit morceau de son biome, construit chez le joueur loin
-- au-dessus du couloir pendant que l'œuf se secoue. L'animal y arrive en marchant, s'arrête et regarde la
-- caméra, qui avance doucement ; les plantes bougent dans le vent.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Biomes = require(ReplicatedStorage.Config.Biomes)
local Nature = require(ReplicatedStorage.Config.Nature)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)
local NaturePlan = require(ReplicatedStorage.Shared.NaturePlan)

export type Scene = {
	-- L'animal entre en scène : il est posé au départ de sa marche, et la caméra est à sa place
	Start: (self: Scene, model: Model, animalId: string, height: number) -> (),
	Step: (self: Scene, dt: number) -> (), -- à chaque image, une fois commencée
	Where: (self: Scene) -> Vector3, -- milieu de l'animal
	Shrink: number, -- réduction de la maquette (1 : taille réelle)
	Destroy: (self: Scene) -> (),
}

type Plant = { Model: Model, Rest: CFrame, Phase: number }
type Mote = { Part: Part, At: Vector3, Phase: number }

local NatureScene = {}

local function block(parent: Instance, size: Vector3, at: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = "Land"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Size = size
	part.CFrame = at
	part.Color = color
	part.Material = Enum.Material.Plastic
	for _, face in { "TopSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" } do
		(part :: any)[face] = Enum.SurfaceType.Studs -- mêmes tenons que le couloir
	end
	part.Parent = parent
	return part
end

local function smooth(a: number): number
	local x = math.clamp(a, 0, 1)
	return x * x * (3 - 2 * x)
end

-- `zone` : biome de l'animal ; `over` : point du couloir au-dessus duquel la construire ; `height` et `long` :
-- taille de l'animal, une fois sorti de l'œuf
function NatureScene.new(camera: Camera, zone: string, over: Vector3, height: number, long: number): Scene
	local plan = NaturePlan.of(zone)
	local biome = Biomes.ById[zone] or Biomes.ById.Hub
	local rng = Random.new(Nature.Seed)
	local origin = Vector3.new(over.X, Nature.Height, over.Z)
	local reach = math.max(height, long * Nature.Camera.LongShare)
	-- Maquette : `shrink` réduit tout du même facteur, les plantes gardent leur rapport avec l'animal
	local shrink = math.min(1, Nature.MaxReach / reach)
	local scale = math.max(reach / Nature.Scale.Height, 1) ^ Nature.Scale.Power
	local plantScale = scale ^ Nature.Scale.PropPower * shrink
	reach, scale = reach * shrink, scale * shrink

	local folder = Instance.new("Folder")
	folder.Name = "NatureScene"

	local function at(side: number, back: number, up: number?): CFrame
		return CFrame.new(origin + Vector3.new(side * scale, up or 0, -back * scale))
	end
	local function between(range: { number }): number
		return rng:NextNumber(range[1], range[2])
	end

	-- Sol à deux tons, et les collines en marches du fond
	local main, second = Color3.fromHex(biome.Ground[1]), Color3.fromHex(biome.Ground[2])
	local ground = Nature.Ground
	local wide = math.min(ground.Size * scale, 2000)
	block(folder, Vector3.new(wide, ground.Thick, wide), at(0, 0, -ground.Thick / 2), main)
	for index = 1, ground.Patches do
		local size = Vector3.new(between(ground.PatchSize), 0.1, between(ground.PatchSize))
			* Vector3.new(scale, 1, scale)
		local spot = at(
			rng:NextNumber(-1, 1) * ground.PatchArea,
			rng:NextNumber(-0.2, 1) * ground.PatchArea,
			0.01 + index * 0.004
		)
		block(folder, size, spot, second)
	end
	local hills = Nature.Hills
	local grass = Color3.fromHex(biome.Grass)
	for index = 1, hills.Count do
		local side = ((index - 0.5) / hills.Count - 0.5) * 2 * hills.Spread
		local back = between(hills.Distance)
		local width = between(hills.Width) * scale
		local tall = hills.StepHeight * scale * rng:NextNumber(0.8, 1.3)
		for step = 1, hills.Steps do
			local size = width * hills.Shrink ^ (step - 1)
			local tone = grass:Lerp(Color3.new(1, 1, 1), 0.05 * step)
			block(
				folder,
				Vector3.new(size, tall, size * hills.Depth),
				at(side, back + step * 2, tall * (step - 0.5)),
				tone
			)
		end
	end

	-- Plantes
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local nature = assets and assets:FindFirstChild(Nature.Folder)
	local models = nature and nature:FindFirstChild(zone)
	local plants: { Plant } = {}
	local function plant(name: string, spot: CFrame, size: number, sways: boolean)
		local asset = models and models:FindFirstChild(name)
		if not asset or not asset:IsA("Model") then
			return
		end
		local copy = asset:Clone()
		copy:ScaleTo(size * plantScale * (1 + rng:NextNumber(-Nature.Jitter, Nature.Jitter)))
		for _, part in copy:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = true
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
			end
		end
		copy:PivotTo(spot)
		copy.Parent = folder
		if sways then
			table.insert(plants, { Model = copy, Rest = spot, Phase = rng:NextNumber(0, 6) })
		end
	end
	local function turned(spot: CFrame): CFrame
		return spot * CFrame.Angles(0, rng:NextNumber(-0.6, 0.6) + (if rng:NextNumber() < 0.5 then 0 else math.pi), 0)
	end
	local near, front, far = Nature.Near, Nature.Front, Nature.Far
	if #plan.Near > 0 then
		for index = 1, near.Count do
			local side = if index % 2 == 0 then 1 else -1
			local spot =
				at(side * between(near.Side), near.Back[1] + (near.Back[2] - near.Back[1]) * (index / near.Count))
			plant(plan.Near[(index - 1) % #plan.Near + 1], turned(spot), near.Scale, true)
		end
		for _, side in { -1, 1 } do
			plant(plan.Near[1], turned(at(side * front.Side, -front.Ahead)), front.Scale, true)
		end
	end
	if #plan.Far > 0 then
		local count = math.floor(far.Count * plan.Dense + 0.5)
		for index = 1, count do
			local side = far.Side[1] + (far.Side[2] - far.Side[1]) * ((index - 0.5) / count)
			if plan.Landmark and math.abs(side - plan.LandmarkAt[1]) < Nature.Landmark.Clear then
				continue
			end
			-- Au milieu, les arbres restent loin : la tête de l'animal se détache sur le ciel et les collines
			local middle = math.abs(side) < far.Gap * 2
			local back = if middle then far.Back[2] else between(far.Back)
			plant(plan.Far[(index - 1) % #plan.Far + 1], turned(at(side, back)), far.Scale, false)
		end
	end
	if plan.Landmark then
		plant(
			plan.Landmark,
			at(plan.LandmarkAt[1], plan.LandmarkAt[2]) * CFrame.Angles(0, math.pi, 0),
			plan.LandmarkScale,
			false
		)
	end

	-- Ce qui flotte dans l'air : pétales, lucioles, flocons
	local motes: { Mote } = {}
	local area = Nature.MotesArea
	for index = 1, plan.Motes.Count do
		local part = Instance.new("Part")
		part.Name = "Mote"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.Size = Vector3.one * plan.Motes.Size * scale * rng:NextNumber(0.7, 1.4)
		part.Color = Color3.fromHex(plan.Motes.Colors[(index - 1) % #plan.Motes.Colors + 1])
		part.Parent = folder
		motes[index] = {
			Part = part,
			At = Vector3.new(
				rng:NextNumber(-area.Side, area.Side),
				rng:NextNumber(0, area.Up),
				rng:NextNumber(-area.Back, area.Ahead)
			),
			Phase = rng:NextNumber(0, 6),
		}
	end
	folder.Parent = Workspace

	local scene = { Shrink = shrink } :: Scene
	local animal: Model? = nil
	local rig: AnimalRig.Rig? = nil
	local tall = height * shrink
	local clock = 0
	local walk, view = Nature.Walk, Nature.Camera
	local from = Vector3.new(walk.From[1], 0, walk.From[2]) * reach
	local walkSeconds = from.Magnitude / (walk.Speed * reach)
	local ahead = CFrame.lookAlong(Vector3.zero, -from.Unit).Rotation
	local rest = CFrame.Angles(0, math.pi + math.rad(walk.Face) * (if walk.From[1] < 0 then -1 else 1), 0)
	local moved = Vector3.zero

	function scene:Start(model: Model, animalId: string, size: number)
		animal, tall = model, size * shrink
		model:ScaleTo(shrink)
		rig = AnimalRig.animate(model, animalId)
		moved = from
		model:PivotTo(ahead + origin + from)
		scene:Step(0)
	end

	function scene:Step(dt: number)
		clock += dt
		local model = animal
		if model and model.Parent then
			local u = math.clamp(clock / walkSeconds, 0, 1)
			local here = from * (1 - u)
			local turn = smooth((clock - walkSeconds + walk.TurnSeconds * 0.3) / walk.TurnSeconds)
			model:PivotTo(ahead:Lerp(rest, turn) + origin + here)
			if rig then
				rig:Step(dt, (here - moved).Magnitude)
			end
			moved = here
		end

		local back = 1 - (1 - view.Dolly) * smooth(clock / view.Seconds)
		local focus = origin + Vector3.new(0, tall * view.Look, 0)
		local eye = origin + Vector3.new(view.Side * reach * back, tall * view.Eye, view.Back * reach * back)
		camera.CFrame = CFrame.lookAt(eye, focus)
		camera.Focus = CFrame.new(focus) -- Roblox ne dessine que ce qui est près de ce point

		local sway = Nature.Sway
		for _, item in plants do
			local lean = math.sin(clock / sway.Seconds * 2 * math.pi + item.Phase) * math.rad(sway.Degrees)
			item.Model:PivotTo(item.Rest * CFrame.Angles(lean * 0.4, 0, lean))
		end
		for _, mote in motes do
			local y = (mote.At.Y - clock * plan.Motes.Fall) % area.Up
			local x = (mote.At.X + clock * plan.Motes.Drift + area.Side) % (area.Side * 2) - area.Side
			local z = mote.At.Z + math.sin(clock * 0.8 + mote.Phase) * 0.8
			mote.Part.CFrame = CFrame.new(origin + Vector3.new(x, y, z) * scale)
				* CFrame.Angles(clock * 1.3 + mote.Phase, clock * 0.9, 0)
		end
	end

	function scene:Where(): Vector3
		return origin + moved + Vector3.new(0, tall / 2, 0)
	end

	function scene:Destroy()
		folder:Destroy()
	end

	return scene
end

return NatureScene
