--!strict
-- Les 7 animaux du mode Sniper : créés par le client à partir de la liste du serveur. Ils traversent le
-- couloir pendant le saut, chacun à son allure (Config/AnimalMoves), et arrivent à leur place quand le temps ralentit. Pendant la visée (Config/SniperFocus.Prey), chacun a sa lumière, un cercle au sol à la couleur
-- de sa rareté, et une colonne de lumière s'il est rare ; celui qu'on survole se tourne vers le joueur et
-- sursaute. Le serveur garde la vérité (uid → espèce). Étiquettes : FocusTags.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AnimalMoves = require(ReplicatedStorage.Config.AnimalMoves)
local Animals = require(ReplicatedStorage.Config.Animals)
local Focus = require(ReplicatedStorage.Config.SniperFocus)
local Launch = require(ReplicatedStorage.Config.Launch)
local Mystery = require(ReplicatedStorage.Config.Mystery)
local World = require(ReplicatedStorage.Config.World)
local Theme = require(ReplicatedStorage.Config.Theme)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)
local ProvisionalAnimal = require(ReplicatedStorage.Shared.ProvisionalAnimal)
local SniperMath = require(ReplicatedStorage.Shared.SniperMath)
local Glitch = require(script.Parent.Parent.Parent.UI.Glitch)

export type Target = { x: number, y: number, radius: number, top: number }

export type Item = {
	Uid: number,
	Animal: Animals.Animal,
	OneIn: number,
	Income: number, -- $/s dans ce biome, avant mutation et taille
	Color: Color3, -- couleur de sa rareté
	Height: number, -- hauteur vraie (studs)
	Long: number, -- longueur vraie (studs)
	Model: Model,
	Root: BasePart,
	Rig: AnimalRig.Rig?, -- animal fini : marche et vie sur place, au ralenti comme le monde
	Position: Vector3,
	Goal: Vector3, -- sa place quand le temps ralentit
	Course: Vector3, -- sens de la traversée
	Speed: number, -- pendant la visée ; pendant le saut, ce qu'il faut pour être à l'heure
	Reach: number, -- chemin qu'il fait encore pendant la visée (studs)
	Facing: number, -- cap (radians)
	Grow: number, -- grossissement de la visée : un petit animal reste lisible
	Scale: number, -- taille montrée, en part de la vraie
	Glow: Part,
	Light: SpotLight,
	Mark: Part,
	MarkImage: ImageLabel,
	Pillar: Beam?,
	Highlight: Highlight,
	Glitch: Glitch.Glitch?, -- animal mystère : il bugue de temps en temps
}

export type Pack = {
	Items: { Item },
	Update: (self: Pack, dt: number, timeScale: number) -> (),
	Targets: (self: Pack, camera: Camera) -> { Target },
	Stage: (self: Pack, on: boolean) -> (), -- lumières, cercles et tailles de la visée
	SetHover: (self: Pack, index: number?) -> (),
	Strike: (self: Pack, item: Item) -> (), -- choisi : il se fige, les autres tombent dans l'ombre
	Calm: (self: Pack, item: Item) -> (), -- fin de l'image d'impact
	Find: (self: Pack, uid: number) -> Item?,
	Keep: (self: Pack, kept: Item) -> (),
	Destroy: (self: Pack) -> (),
}

local FOLDER_NAME = "SniperPrey"
local BODY_RADIUS = 0.65 -- rayon de la zone de clic, en part de la hauteur de l'animal
local MARK_PIXELS = 40 -- px par stud de l'image au sol

local INK = Color3.fromHex(Theme.Colors.Ink)
local WHITE = Color3.fromHex(Theme.Colors.WarmWhite)

local Prey = {}

local function ghost(name: string, size: Vector3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

-- `list` : réponse du serveur ({ uid, id, rank, oneIn, position }). `faceTo` : d'où regarde le joueur.
-- `lead` : secondes avant que le temps ralentisse ; ils sont alors à la place donnée par le serveur.
function Prey.new(list: { any }, faceTo: Vector3, lead: number): Pack?
	local cfg = Focus.Prey
	local cross = Launch.SniperShow.Cross
	local wall = World.Lane.Width / 2 - cross.WallMargin
	local rng = Random.new()
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME

	local items: { Item } = {}
	for _, entry in list do
		local animal = if type(entry) == "table" then Animals.ById[tostring(entry.id)] else nil
		local position = if type(entry) == "table" then entry.position else nil
		local uid = if type(entry) == "table" then tonumber(entry.uid) else nil
		if not animal or typeof(position) ~= "Vector3" or not uid then
			folder:Destroy()
			return nil
		end
		local height = ProvisionalAnimal.height(animal.Id, "Normal")
		local color = Color3.fromHex(Theme.Rarity[animal.Rarity])
		local model = ProvisionalAnimal.build(`Prey_{uid}`, animal.Id, nil, "Normal", CFrame.new(position))
		model.Parent = folder
		local root = model.PrimaryPart :: BasePart

		-- Petit ou loin : grossi pendant la visée
		local depth = (position - faceTo).Magnitude
		local share = SniperMath.screenRadius(height, depth, Launch.Sniper.Focus.Fov, 1)
		local grow = math.clamp(cfg.MinScreen / share, 1, cfg.MaxGrow)

		local glow = ghost("Glow", Vector3.one * 0.2, folder)
		local light = Instance.new("SpotLight")
		light.Color = WHITE:Lerp(color, cfg.Light.Tint)
		light.Range = cfg.Light.Range
		light.Angle = cfg.Light.Angle
		light.Face = Enum.NormalId.Front
		light.Brightness = cfg.Light.Brightness
		light.Shadows = false
		-- Allumés dès le décollage : le moteur met quelques images à calculer une lumière nouvelle
		light.Parent = glow

		local long = height * animal.Long
		local size = math.max(height * cfg.Mark.Tall, long) * grow * cfg.Mark.Size
		local mark = ghost("Mark", Vector3.new(size, 0.05, size), folder)
		local surface = Instance.new("SurfaceGui")
		surface.Face = Enum.NormalId.Top
		surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		surface.PixelsPerStud = MARK_PIXELS
		surface.LightInfluence = 0
		surface.Enabled = false
		surface.Parent = mark
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1)
		image.Image = Focus.Textures.Mark
		image.ImageColor3 = color
		image.ImageTransparency = cfg.Mark.Transparency
		image.Rotation = rng:NextNumber() * 360
		image.Parent = surface

		local pillar: Beam? = nil
		if cfg.Pillar.From[animal.Rarity] then
			local low = Instance.new("Attachment")
			low.Parent = mark
			local high = Instance.new("Attachment")
			high.Position = Vector3.new(0, cfg.Pillar.Height, 0)
			high.Parent = mark
			local beam = Instance.new("Beam")
			beam.Attachment0 = low
			beam.Attachment1 = high
			beam.Texture = Focus.Textures.Pillar
			beam.TextureMode = Enum.TextureMode.Stretch
			beam.TextureSpeed = 0
			beam.Color = ColorSequence.new(color)
			beam.Transparency = NumberSequence.new(cfg.Pillar.Transparency, 1)
			beam.Width0 = cfg.Pillar.Width
			beam.Width1 = cfg.Pillar.Width
			beam.FaceCamera = true
			beam.LightEmission = 0.6
			beam.LightInfluence = 0
			beam.ZOffset = -2 -- derrière l'animal
			beam.Enabled = false
			beam.Parent = mark
			pillar = beam
		end

		local highlight = Instance.new("Highlight")
		highlight.OutlineColor = color
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.Enabled = false
		highlight.Parent = model

		-- Il va vers le mur le plus loin : il reste dans l'image. `home` : sa place au début du ralenti
		local course = Vector3.new(if position.X > 0 then -1 else 1, 0, 0)
		local pace = AnimalMoves.ById[animal.Id].Speed
		local run = math.min(pace * lead, math.max(wall - math.abs(position.X), 0))
		local seconds = Launch.Sniper.SlowMoDuration * Launch.Sniper.TimeScale
		local reach = math.clamp(pace * seconds, cross.Min, cross.Max)
		table.insert(items, {
			Uid = uid,
			Animal = animal,
			OneIn = tonumber(entry.oneIn) or 1,
			Income = tonumber(entry.income) or animal.Income,
			Color = color,
			Height = height,
			Long = long,
			Model = model,
			Root = root,
			Rig = AnimalRig.animate(model, animal.Id, rng:NextNumber()),
			Position = position - course * run,
			Goal = position,
			Course = course,
			Speed = run / math.max(lead, 0.1),
			Reach = reach,
			Facing = math.atan2(-course.X, -course.Z),
			Grow = grow,
			Scale = 1,
			Glow = glow,
			Light = light,
			Mark = mark,
			MarkImage = image,
			Pillar = pillar,
			Highlight = highlight,
			Glitch = if animal.Event == Mystery.Id then Glitch.attach(model, true) else nil,
		})
	end
	local pack = { Items = items } :: Pack
	local hovered: Item? = nil
	local struck: Item? = nil
	local staged = false

	-- Pose l'animal, sa lumière et son cercle
	local function place(item: Item, dt: number)
		local hover = cfg.Hover
		local busy = item == hovered or item == struck
		local goal = if not staged
			then 1
			elseif item == struck then 1
			elseif busy then item.Grow * hover.Scale
			else item.Grow
		if math.abs(goal - item.Scale) > 0.002 then
			item.Scale += (goal - item.Scale) * (1 - math.exp(-hover.Spring * dt))
			item.Model:ScaleTo(item.Scale)
		end
		item.Root.CFrame = CFrame.new(item.Position) * CFrame.Angles(0, item.Facing, 0)

		local lamp = cfg.Light
		local toEye = Vector3.new(faceTo.X - item.Position.X, 0, faceTo.Z - item.Position.Z).Unit
		local tall = item.Height * item.Scale
		local from = item.Position + Vector3.new(0, tall * lamp.Up, 0) + toEye * lamp.Front
		item.Glow.CFrame = CFrame.lookAt(from, item.Position + Vector3.new(0, tall * 0.55, 0))
		item.Mark.Position = item.Position + Vector3.new(0, cfg.Mark.Lift, 0)
		item.MarkImage.Rotation += cfg.Mark.Spin * dt * (if busy then 4 else 1)
		local wide = if busy then 1 else 1 / cfg.Mark.HoverSize
		local shown = item.MarkImage.Size.X.Scale
		shown += (wide - shown) * (1 - math.exp(-hover.Spring * dt))
		item.MarkImage.Size = UDim2.fromScale(shown, shown)
		item.MarkImage.Position = UDim2.fromScale((1 - shown) / 2, (1 - shown) / 2)
	end

	for _, item in items do
		place(item, 0)
	end
	folder.Parent = Workspace

	function pack:Update(dt: number, timeScale: number)
		local slow = dt * timeScale
		for _, item in items do
			-- Survolé ou choisi, il continue sa route comme si de rien n'était. Pendant le saut, il s'arrête pile
			-- à sa place
			local moved = item.Speed * slow
			if not staged then
				moved = math.min(moved, math.max((item.Goal - item.Position):Dot(item.Course), 0))
			end
			item.Position += item.Course * moved
			if item.Rig then
				item.Rig:Step(slow, moved)
			end
			place(item, dt)
		end
	end

	-- Où chaque animal se trouve à l'écran, avec le rayon de son corps et le dessus de sa tête (px)
	function pack:Targets(camera: Camera): { Target }
		local viewport = camera.ViewportSize
		local targets: { Target } = {}
		for index, item in items do
			local height = item.Height * item.Scale
			local point = camera:WorldToViewportPoint(item.Position + Vector3.new(0, height / 2, 0))
			if point.Z > 0 then
				local head = camera:WorldToViewportPoint(item.Position + Vector3.new(0, height, 0))
				targets[index] = {
					x = point.X,
					y = point.Y,
					radius = SniperMath.screenRadius(height * BODY_RADIUS, point.Z, camera.FieldOfView, viewport.Y),
					top = head.Y,
				}
			else
				targets[index] = { x = math.huge, y = math.huge, radius = 0, top = math.huge }
			end
		end
		return targets
	end

	local function lit(item: Item, on: boolean)
		item.Light.Enabled = on
		local surface = item.MarkImage.Parent :: SurfaceGui
		surface.Enabled = on
		if item.Pillar then
			item.Pillar.Enabled = on
		end
	end

	function pack:Stage(on: boolean)
		staged = on
		for _, item in items do
			lit(item, on)
			if on then
				-- Le temps ralentit : il est à sa place, et continue sa traversée à son allure
				item.Position = item.Goal
				item.Speed = item.Reach / (Launch.Sniper.SlowMoDuration * Launch.Sniper.TimeScale)
				item.Scale = item.Grow
				item.Model:ScaleTo(item.Scale)
			else
				item.Highlight.Enabled = false
			end
		end
	end

	function pack:SetHover(index: number?)
		local current = if index then items[index] else nil
		if current == hovered then
			return
		end
		if hovered then
			hovered.Highlight.Enabled = false
		end
		hovered = current
		if current then
			local highlight = current.Highlight
			highlight.FillColor = WHITE
			highlight.FillTransparency = cfg.Hover.Fill
			highlight.OutlineColor = current.Color:Lerp(WHITE, 0.35)
			highlight.OutlineTransparency = 0
			highlight.Enabled = true
		end
	end

	function pack:Strike(chosen: Item)
		pack:SetHover(nil)
		struck = chosen
		chosen.Model.Parent, chosen.Mark.Parent = folder, folder -- effacé par un premier gros plan ?
		for _, item in items do
			local highlight = item.Highlight
			highlight.Enabled = true
			highlight.OutlineTransparency = 1
			if item == chosen then
				lit(item, true)
				highlight.FillColor = WHITE -- silhouette blanche de l'image d'impact
				highlight.FillTransparency = 0
			else
				lit(item, false)
				highlight.DepthMode = Enum.HighlightDepthMode.Occluded
				highlight.FillColor = INK
				highlight.FillTransparency = cfg.Others.Fill
			end
		end
	end

	function pack:Calm(chosen: Item)
		chosen.Highlight.Enabled = false
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local to = chosen.Position - camera.CFrame.Position
		for _, item in items do
			local other = item.Position - camera.CFrame.Position
			if item ~= chosen and other.Magnitude < to.Magnitude and math.deg(other:Angle(to)) < cfg.Others.Clear then
				item.Model.Parent = nil
				item.Mark.Parent = nil
			end
		end
	end

	function pack:Find(uid: number): Item?
		for _, item in items do
			if item.Uid == uid then
				return item
			end
		end
		return nil
	end

	-- Ne garde que l'animal choisi, à sa vraie taille : les autres disparaissent
	function pack:Keep(kept: Item)
		pack:SetHover(nil)
		for index = #items, 1, -1 do
			local item = items[index]
			if item ~= kept then
				item.Model:Destroy()
				item.Glow:Destroy()
				item.Mark:Destroy()
				table.remove(items, index)
			end
		end
		kept.Highlight.Enabled = false
		kept.Scale = 1
		kept.Model:ScaleTo(1)
		kept.Root.CFrame = CFrame.new(kept.Position) * CFrame.Angles(0, kept.Facing, 0)
	end

	function pack:Destroy()
		folder:Destroy()
		table.clear(items)
	end

	return pack
end

return Prey
