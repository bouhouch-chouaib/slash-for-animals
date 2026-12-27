--!strict
-- Les proies du mode Sniper : les animaux qui traversent déjà le couloir (AmbientController), à leur vitesse normale.
-- Rien n'est créé pour la visée, sauf ce qui les met en valeur (Config/SniperFocus.Prey) : chacun a sa lumière, un
-- cercle au sol à la couleur de sa rareté, et une colonne de lumière s'il est rare. Ceux qui sont au-delà du mur de la
-- Range restent dans l'ombre : ils sont trop loin. La liste s'allonge quand un animal sort d'une porte, et une proie
-- qui rentre en face n'est plus là (Here). Les cadeaux de Noël (GiftController/Field) s'y ajoutent, suspendus en l'air : `Gift`. Le serveur vérifie le choix. Étiquettes : FocusTags.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Animals = require(ReplicatedStorage.Config.Animals)
local Focus = require(ReplicatedStorage.Config.SniperFocus)
local Gifts = require(ReplicatedStorage.Config.Gifts)
local Launch = require(ReplicatedStorage.Config.Launch)
local Theme = require(ReplicatedStorage.Config.Theme)
local World = require(ReplicatedStorage.Config.World)
local Zones = require(ReplicatedStorage.Config.Zones)
local AnimalRig = require(ReplicatedStorage.Shared.AnimalRig)
local PlotMath = require(ReplicatedStorage.Shared.PlotMath)
local ProvisionalAnimal = require(ReplicatedStorage.Shared.ProvisionalAnimal)
local SniperMath = require(ReplicatedStorage.Shared.SniperMath)
local AmbientController = require(script.Parent.Parent.AmbientController)
local CameraShake = require(script.Parent.Parent.CameraShake)
local GiftField = require(script.Parent.Parent.GiftController.Field)
local Fx = require(script.Parent.Parent.ThrowController.Fx)

export type Target = { x: number, y: number, radius: number, top: number }

export type Item = {
	Key: string, -- nom de son passage (Shared/LaneTraffic)
	Here: boolean, -- encore dans le couloir
	Far: boolean, -- au-delà du mur de la Range
	Animal: Animals.Animal, -- d'un cadeau : seulement Id et Long
	Gift: GiftField.Floating?, -- c'est un cadeau, pas un animal
	OneIn: number,
	Income: number, -- $/s dans ce biome, avant mutation et taille
	Color: Color3, -- couleur de sa rareté
	Height: number, -- hauteur vraie (studs)
	Model: Model,
	Root: BasePart,
	Rig: AnimalRig.Rig?,
	Position: Vector3,
	Grow: number, -- grossissement de la visée : un petit animal reste lisible
	Scale: number, -- taille montrée, en part de la vraie
	Lit: boolean,
	Glow: Part,
	Light: SpotLight,
	Mark: Part,
	MarkImage: ImageLabel,
	Pillar: Beam?,
	Highlight: Highlight,
}

export type Pack = {
	Items: { Item }, -- un animal garde sa place dans la liste jusqu'à la fin de la visée
	Update: (self: Pack, dt: number) -> (),
	SetEye: (self: Pack, at: Vector3) -> (), -- le joueur recule ou revient (barre de recul)
	Targets: (self: Pack, camera: Camera) -> { Target },
	SetHover: (self: Pack, index: number?) -> (),
	Strike: (self: Pack, item: Item) -> (), -- choisi : il se fige, les autres tombent dans l'ombre
	Calm: (self: Pack, item: Item) -> (), -- fin de l'image d'impact
	Find: (self: Pack, key: string) -> Item?,
	-- L'animal retenu par le serveur, alors qu'on ne l'a pas sous les yeux
	Bring: (self: Pack, key: string, animal: Animals.Animal, oneIn: number, zoneId: string, position: Vector3) -> Item,
	Keep: (self: Pack, kept: Item) -> (),
	Drop: (self: Pack, item: Item) -> (), -- cadeau touché : parachute tranché, il tombe ; attend la fin
	Dim: (self: Pack) -> (), -- éteint lumières et cercles : l'attaque commence
	Destroy: (self: Pack) -> (),
}

local FOLDER_NAME = "SniperPrey"
local BODY_RADIUS = 0.65 -- rayon de la zone de clic, en part de la hauteur de l'animal
local GROW_STEP = 0.05 -- reculer ne retaille pas chaque animal à chaque image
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

-- `eye` : d'où regarde le joueur ; `limit` : distance du mur de la Range
function Prey.new(eye: Vector3, limit: number): Pack
	local cfg = Focus.Prey
	local rng = Random.new()
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = Workspace

	local items: { Item } = {}
	local byKey: { [string]: number } = {}
	local pack = { Items = items } :: Pack
	local hovered: Item? = nil
	local struck: Item? = nil

	local function lit(item: Item, on: boolean)
		item.Lit = on
		item.Light.Enabled = on
		local surface = item.MarkImage.Parent :: SurfaceGui
		surface.Enabled = on
		if item.Pillar then
			item.Pillar.Enabled = on
		end
	end

	-- Petit ou loin : grossi pendant la visée
	local function growAt(position: Vector3, height: number): number
		local share = SniperMath.screenRadius(height, (position - eye).Magnitude, Launch.Sniper.Focus.Fov, 1)
		return math.clamp(cfg.MinScreen / share, 1, cfg.MaxGrow)
	end

	-- Met un animal en valeur
	local function add(
		key: string,
		animal: Animals.Animal,
		oneIn: number,
		zoneId: string,
		model: Model,
		rig: AnimalRig.Rig?,
		gift: GiftField.Floating?
	): Item
		local root = model.PrimaryPart :: BasePart
		local position = root.Position
		local height = if gift then gift.Height else ProvisionalAnimal.height(animal.Id, "Normal")
		local color = Color3.fromHex(if gift then gift.Kind.Color else Theme.Rarity[animal.Rarity])

		local grow = growAt(position, height)

		local glow = ghost("Glow", Vector3.one * 0.2, folder)
		local light = Instance.new("SpotLight")
		light.Color = WHITE:Lerp(color, cfg.Light.Tint)
		light.Range = cfg.Light.Range
		light.Angle = cfg.Light.Angle
		light.Face = Enum.NormalId.Front
		light.Brightness = cfg.Light.Brightness
		light.Shadows = false
		light.Parent = glow

		local long = height * animal.Long
		local size = math.max(height * cfg.Mark.Tall, long) * grow * cfg.Mark.Size
		local mark = ghost("Mark", Vector3.new(size, 0.05, size), folder)
		local surface = Instance.new("SurfaceGui")
		surface.Face = Enum.NormalId.Top
		surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		surface.PixelsPerStud = MARK_PIXELS
		surface.LightInfluence = 0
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
		if gift or cfg.Pillar.From[animal.Rarity] then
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
			beam.Parent = mark
			pillar = beam
		end

		local highlight = Instance.new("Highlight")
		highlight.OutlineColor = color
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.Enabled = false
		highlight.Adornee = model
		highlight.Parent = folder -- pas dans le modèle : il traverse encore après la visée

		local item: Item = {
			Key = key,
			Here = true,
			Far = -position.Z > limit,
			Animal = animal,
			Gift = gift,
			OneIn = oneIn,
			Income = if gift then 0 else PlotMath.speciesIncome(animal.Id, zoneId, Animals),
			Color = color,
			Height = height,
			Model = model,
			Root = root,
			Rig = rig,
			Position = position,
			Grow = grow,
			Scale = grow,
			Lit = true,
			Glow = glow,
			Light = light,
			Mark = mark,
			MarkImage = image,
			Pillar = pillar,
			Highlight = highlight,
		}
		model:ScaleTo(grow)
		lit(item, not item.Far and not struck)
		table.insert(items, item)
		byKey[key] = #items
		return item
	end

	-- Pose sa lumière et son cercle, et règle sa taille
	local function dress(item: Item, dt: number)
		local hover = cfg.Hover
		local busy = item == hovered or item == struck
		local goal = if item == struck then 1 elseif busy then item.Grow * hover.Scale else item.Grow
		if math.abs(goal - item.Scale) > 0.002 then
			item.Scale += (goal - item.Scale) * (1 - math.exp(-hover.Spring * dt))
			item.Model:ScaleTo(item.Scale)
		end

		local lamp = cfg.Light
		local toEye = Vector3.new(eye.X - item.Position.X, 0, eye.Z - item.Position.Z).Unit
		local tall = item.Height * item.Scale
		local from = item.Position + Vector3.new(0, tall * lamp.Up, 0) + toEye * lamp.Front
		item.Glow.CFrame = CFrame.lookAt(from, item.Position + Vector3.new(0, tall * 0.55, 0))
		-- Un cadeau pend en l'air : son cercle est au sol, sous lui
		item.Mark.Position = Vector3.new(item.Position.X, if item.Gift then 0 else item.Position.Y, item.Position.Z)
			+ Vector3.yAxis * cfg.Mark.Lift
		item.MarkImage.Rotation += cfg.Mark.Spin * dt * (if busy then 4 else 1)
		local wide = if busy then 1 else 1 / cfg.Mark.HoverSize
		local shown = item.MarkImage.Size.X.Scale
		shown += (wide - shown) * (1 - math.exp(-hover.Spring * dt))
		item.MarkImage.Size = UDim2.fromScale(shown, shown)
		item.MarkImage.Position = UDim2.fromScale((1 - shown) / 2, (1 - shown) / 2)
	end

	local function leave(item: Item)
		item.Here = false
		byKey[item.Key] = nil -- sorti du champ en reculant, il peut y revenir
		if item.Model.Parent then
			item.Model:ScaleTo(1)
		end
		if hovered == item then
			hovered = nil
		end
		item.Glow:Destroy()
		item.Mark:Destroy()
		item.Highlight:Destroy()
	end

	function pack:SetEye(at: Vector3)
		eye = at
		for _, item in items do
			if item.Here then
				local grow = growAt(item.Position, item.Height)
				if math.abs(grow - item.Grow) > GROW_STEP then
					item.Grow = grow
				end
			end
		end
	end

	function pack:Update(dt: number)
		-- Ceux qui traversent en ce moment, devant le joueur
		local here: { [string]: boolean } = {}
		for _, crosser in AmbientController:Near(-eye.Z, -eye.Z + cfg.View) do
			here[crosser.Key] = true
			if not byKey[crosser.Key] then
				local passage = crosser.Passage
				add(crosser.Key, crosser.Animal, passage.OneIn, Zones.List[passage.Zone].Id, crosser.Model, crosser.Rig)
			end
		end
		for _, floating in GiftField.near(-eye.Z, -eye.Z + cfg.View) do
			here[floating.Key] = true
			if not byKey[floating.Key] then
				local kind = floating.Kind
				local parcel: any = { Id = kind.Id, Long = 0.5 }
				-- Rare : son étiquette passe avant celle des animaux communs
				add(floating.Key, parcel, 20 / kind.Share, "", floating.Model, nil, floating)
			end
		end
		for _, item in items do
			if item == struck then
				-- Il n'est plus au couloir (AmbientController:Take) : figé, il vit sur place
				if item.Rig then
					item.Rig:Step(dt, 0)
				end
			elseif item.Here then
				if not here[item.Key] then
					leave(item)
					continue
				end
				item.Position = item.Root.Position
				local far = -item.Position.Z > limit
				if far ~= item.Far then
					item.Far = far
					lit(item, not far and not struck)
					if hovered == item then
						pack:SetHover(nil) -- la couleur du survol change : il est remis à l'image suivante
					end
				end
			end
			if item.Here then
				dress(item, dt)
			end
		end
	end

	-- Où chaque animal se trouve à l'écran, avec le rayon de son corps et le dessus de sa tête (px)
	function pack:Targets(camera: Camera): { Target }
		local viewport = camera.ViewportSize
		local targets: { Target } = {}
		for index, item in items do
			local height = item.Height * item.Scale
			targets[index] = { x = math.huge, y = math.huge, radius = 0, top = math.huge } -- hors de l'écran
			-- Encore derrière la falaise, dans le noir de sa porte : on ne le voit pas
			if item.Here and math.abs(item.Position.X) < World.Lane.Width / 2 + cfg.DoorEdge then
				local point = camera:WorldToViewportPoint(item.Position + Vector3.new(0, height / 2, 0))
				if point.Z > 0 then
					local head = camera:WorldToViewportPoint(item.Position + Vector3.new(0, height, 0))
					targets[index] = {
						x = point.X,
						y = point.Y,
						radius = SniperMath.screenRadius(height * BODY_RADIUS, point.Z, camera.FieldOfView, viewport.Y),
						top = head.Y,
					}
				end
			end
		end
		return targets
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
			-- Trop loin : sa silhouette rougit
			local color = if current.Far then Color3.fromHex(Theme.Colors.Close) else current.Color
			local highlight = current.Highlight
			highlight.FillColor = if current.Far then color else WHITE
			highlight.FillTransparency = if current.Far then cfg.Hover.FarFill else cfg.Hover.Fill
			highlight.OutlineColor = color:Lerp(WHITE, 0.35)
			highlight.OutlineTransparency = 0
			highlight.Enabled = true
		end
	end

	function pack:Strike(chosen: Item)
		pack:SetHover(nil)
		-- Il quitte le couloir : à partir d'ici son modèle est à nous
		if if chosen.Gift then GiftField.take(chosen.Key) else AmbientController:Take(chosen.Key) then
			chosen.Model.Parent = folder
		end
		struck = chosen
		for _, item in items do
			if not item.Here then
				continue
			end
			local highlight = item.Highlight
			highlight.Enabled = true
			highlight.OutlineTransparency = 1
			if item == chosen then
				lit(item, true)
				highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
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
			if
				item ~= chosen
				and item.Here
				and other.Magnitude < to.Magnitude
				and math.deg(other:Angle(to)) < cfg.Others.Clear
			then
				-- Devant la proie : il s'efface le temps du gros plan
				for _, part in item.Model:GetDescendants() do
					if part:IsA("BasePart") then
						part.LocalTransparencyModifier = 1
					end
				end
				item.Highlight.Enabled = false
			end
		end
	end

	function pack:Find(key: string): Item?
		local index = byKey[key]
		local item = if index then items[index] else nil
		return if item and item.Here then item else nil
	end

	function pack:Bring(key: string, animal: Animals.Animal, oneIn: number, zoneId: string, position: Vector3): Item
		local away = Vector3.new(if position.X > 0 then -1 else 1, 0, 0)
		local frame = CFrame.lookAt(position, position + away)
		local model = ProvisionalAnimal.build(`Prey_{animal.Id}`, animal.Id, nil, "Normal", frame)
		model.Parent = folder
		return add(key, animal, oneIn, zoneId, model, AnimalRig.animate(model, animal.Id, rng:NextNumber()))
	end

	-- Rend leur taille et leur apparence aux animaux du couloir
	local function undress(item: Item)
		if item.Model.Parent then
			item.Model:ScaleTo(1)
			for _, part in item.Model:GetDescendants() do
				if part:IsA("BasePart") then
					part.LocalTransparencyModifier = 0
				end
			end
		end
	end

	-- Ne garde que l'animal choisi, à sa vraie taille : les autres s'effacent jusqu'au retour
	function pack:Keep(kept: Item)
		pack:SetHover(nil)
		AmbientController:SetVisible(false)
		for index = #items, 1, -1 do
			local item = items[index]
			if item ~= kept then
				if item.Model.Parent == folder then
					item.Model:Destroy() -- cliqué, mais le serveur en a retenu un autre
				else
					undress(item)
				end
				if item.Here then
					leave(item)
				end
				table.remove(items, index)
			end
		end
		kept.Highlight.Enabled = false
		kept.Scale = 1
		kept.Model:ScaleTo(1)
	end

	function pack:Drop(item: Item)
		local gift, camera = item.Gift, Workspace.CurrentCamera
		if not gift or not camera then
			return
		end
		local drop = Gifts.Lane.Drop
		local bits = Color3.fromHex(gift.Kind.Bits[1])
		local model = item.Model
		item.Highlight.Enabled = false
		item.Mark:ClearAllChildren()
		local rest = model:GetPivot()
		local loose: { [BasePart]: CFrame } = {}
		for _, part in gift.Chute do
			loose[part] = part.CFrame
			part.Parent = folder -- il ne suit plus le paquet
		end
		Fx.burst(rest.Position + Vector3.new(0, gift.Kind.Size, 0), bits, 14, 0.4)
		CameraShake.shake(0.5, 0.25)
		local startedAt = os.clock()
		while true do
			RunService.RenderStepped:Wait()
			local t = os.clock() - startedAt
			local fall = drop.Gravity * t * t / 2
			model:PivotTo(rest * CFrame.new(0, -fall, 0) * CFrame.Angles(t * 3, 0, t * 4))
			for part, at in loose do
				part.CFrame = CFrame.new(t * 6, drop.Chute * t, 0) * at
			end
			if t >= drop.Seconds or rest.Position.Y - fall < 0 then
				break
			end
		end
		Fx.burst(model:GetPivot().Position, bits, 18, 0.45)
	end

	function pack:Dim()
		for _, item in items do
			if item.Here then
				lit(item, false)
				item.Highlight.Enabled = false
			end
		end
	end

	function pack:Destroy()
		for _, item in items do
			if item.Here and item ~= struck then
				undress(item)
			end
		end
		folder:Destroy()
		table.clear(items)
		table.clear(byKey)
	end

	return pack
end

return Prey
