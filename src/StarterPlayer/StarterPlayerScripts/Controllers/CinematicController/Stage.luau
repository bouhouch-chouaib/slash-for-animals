--!strict
-- Effets PROVISOIRES de l'attaque dans le monde (doc 07 §C1) : arc de slash à l'encre, animal qui
-- encaisse, images rémanentes du joueur, animal blanc, œuf éclaté en voxels, fumée en gros cubes. Formes simples en
-- attendant les VFX de l'étape 10 (SlashArc, VoxelBurst avec pool de cubes, doc 07 §3).

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Cinematic = require(ReplicatedStorage.Config.Cinematic)
local Theme = require(ReplicatedStorage.Config.Theme)
local World = require(ReplicatedStorage.Config.World)
local WorldLayout = require(ReplicatedStorage.Shared.WorldLayout)

local INK = Color3.fromHex(Theme.Colors.Ink)
local WHITE = Color3.fromHex(Theme.Colors.WarmWhite)
local ARC_WIDTH = 0.16 -- largeur de l'arc au milieu, en part de sa longueur
local FLINCH_PUSH = 0.35 -- recul de l'animal sous le coup, en part de sa hauteur
local RAY_WIDTH = 0.07 -- largeur d'un rayon, en part du diamètre

local Stage = {}

-- Caméra d'une scène du couloir : jamais dans la falaise du hub, juste derrière les premières portes
function Stage.offHub(eye: Vector3): Vector3
	local z = WorldLayout.offHub(eye.Y, eye.Z, World.Hub.FloorY, Cinematic.Attack.Camera.WallMargin)
	return Vector3.new(eye.X, eye.Y, z)
end

local function tween(instance: Instance, seconds: number, goals: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(instance, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad), goals):Play()
end

-- Arc de slash : un trait effilé aux deux bouts, encre dessous et couleur de la lame dessus,
-- tracé dans le sens du coup puis qui s'amincit jusqu'à disparaître.
function Stage.slashArc(center: Vector3, travel: Vector3, length: number, color: Color3, heavy: boolean)
	local seconds = Cinematic.Attack.ArcSeconds * (if heavy then 1.6 else 1)
	local width = length * ARC_WIDTH * (if heavy then 1.5 else 1)
	local anchor = Instance.new("Part")
	anchor.Name = "SlashArc"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.2
	anchor.CFrame = CFrame.lookAt(center, center + travel)

	local middle = Instance.new("Attachment")
	middle.Parent = anchor
	local back = Instance.new("Attachment")
	back.Position = Vector3.new(0, 0, length / 2)
	back.Parent = anchor
	local front = Instance.new("Attachment")
	front.Position = Vector3.new(0, 0, length / 2) -- part de l'arrière, file vers l'avant
	front.Parent = anchor

	for layer, look in
		{ { Color = INK, Width = width, Offset = 0 }, { Color = color, Width = width * 0.5, Offset = 0.15 } }
	do
		for _, tip in { back, front } do
			local beam = Instance.new("Beam")
			beam.Name = if layer == 1 then "Ink" else "Core"
			beam.Attachment0 = middle
			beam.Attachment1 = tip
			beam.Color = ColorSequence.new(look.Color)
			beam.Width0 = look.Width
			beam.Width1 = 0
			beam.FaceCamera = true
			beam.LightInfluence = 0
			beam.LightEmission = 0
			beam.Segments = 1
			beam.ZOffset = look.Offset
			beam.Transparency = NumberSequence.new(0)
			beam.Parent = anchor
			tween(beam, seconds, { Width0 = 0 }, Enum.EasingStyle.Quad)
		end
	end
	anchor.Parent = Workspace
	tween(front, seconds * 0.3, { Position = Vector3.new(0, 0, -length / 2) })
	Debris:AddItem(anchor, seconds)
end

-- Décalage de l'animal qui encaisse un coup : il recule dans le sens du coup et revient.
-- `elapsed` : temps depuis le coup ; `hold` : arrêt sur image pendant lequel il reste repoussé.
-- Renvoie le recul (studs) et l'angle dont il penche (radians).
function Stage.flinch(travel: Vector3, height: number, elapsed: number, hold: number): (Vector3, number)
	local cfg = Cinematic.Attack
	local t = math.max(elapsed - hold, 0) / cfg.FlinchSeconds
	if elapsed < 0 or t >= 1 then
		return Vector3.zero, 0
	end
	local strength = if elapsed < hold then 1 else (1 - t) * (1 - t)
	local push = Vector3.new(travel.X, 0, travel.Z) * height * FLINCH_PUSH * strength
	return push, math.rad(cfg.FlinchLean) * strength
end

-- Image rémanente : copie figée et translucide du personnage, teintée, qui s'efface.
-- `template` est fait une fois par cinématique avec Stage.ghostTemplate.
function Stage.ghostTemplate(character: Model, color: Color3): Model?
	local wasArchivable = character.Archivable
	character.Archivable = true
	local clone = character:Clone()
	character.Archivable = wasArchivable
	if not clone then
		return nil
	end
	clone.Name = "Afterimage"
	for _, item in clone:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
			item.CastShadow = false
			item.Material = Enum.Material.SmoothPlastic
			item.Color = color
			if item.Name == "HumanoidRootPart" or item.Transparency >= 1 then
				item.Transparency = 1
			else
				item.Transparency = Cinematic.Attack.Ghost.Transparency
			end
			if item:IsA("MeshPart") then
				item.TextureID = ""
			end
		elseif
			item:IsA("LuaSourceContainer")
			or item:IsA("Humanoid")
			or item:IsA("Decal")
			or item:IsA("SurfaceAppearance")
			or item:IsA("Sound")
			or item:IsA("BillboardGui")
			or item:IsA("Trail")
			or item:IsA("ParticleEmitter")
			or item:IsA("Light")
			or item:IsA("ForceField")
		then
			item:Destroy()
		end
	end
	return clone
end

function Stage.ghost(template: Model, at: CFrame)
	local seconds = Cinematic.Attack.Ghost.Seconds
	local ghost = template:Clone()
	ghost:PivotTo(at)
	ghost.Parent = Workspace
	for _, item in ghost:GetDescendants() do
		if item:IsA("BasePart") and item.Transparency < 1 then
			tween(item, seconds, { Transparency = 1 }, Enum.EasingStyle.Quad)
		end
	end
	Debris:AddItem(ghost, seconds)
end

-- L'animal devient blanc (juste avant d'éclater)
function Stage.whiten(model: Model)
	local highlight = Instance.new("Highlight")
	highlight.Name = "Whiten"
	highlight.FillColor = WHITE
	highlight.FillTransparency = 0
	highlight.OutlineColor = WHITE
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = model
end

-- L'animal éclate en cubes de ses couleurs, qui retombent (physique) et disparaissent.
-- Le modèle lui-même est caché, pas détruit : son propriétaire s'en charge.
function Stage.shatter(model: Model)
	local cfg = Cinematic.Finisher.Voxels
	local pieces: { BasePart } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item.Transparency < 1 then
			table.insert(pieces, item)
		end
	end
	for _, name in { "Whiten", "Outline" } do
		local highlight = model:FindFirstChild(name)
		if highlight then
			highlight:Destroy()
		end
	end
	if #pieces == 0 then
		return
	end
	local boxCFrame, boxSize = model:GetBoundingBox()
	local center = boxCFrame.Position
	local cube = math.max(boxSize.Y * cfg.Size, 0.2)
	local count = math.random(cfg.Min, cfg.Max)
	for index = 1, count do
		-- Chaque bloc de l'animal donne des cubes à sa couleur, les gros blocs en donnent plus
		local source = pieces[(index - 1) % #pieces + 1]
		if index > #pieces then
			source = pieces[math.random(1, math.min(2, #pieces))]
		end
		local half = source.Size / 2
		local offset = Vector3.new(
			(math.random() * 2 - 1) * half.X,
			(math.random() * 2 - 1) * half.Y,
			(math.random() * 2 - 1) * half.Z
		)
		local part = Instance.new("Part")
		part.Name = "Voxel"
		part.Size = Vector3.one * cube * (0.6 + math.random() * 0.7)
		part.Color = source.Color
		part.Material = Enum.Material.SmoothPlastic
		part.CanCollide = true
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.CFrame = source.CFrame * CFrame.new(offset) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		part.Parent = Workspace
		local away = part.Position - center
		away = if away.Magnitude > 0.05 then away.Unit else Vector3.yAxis
		local direction = (away + Vector3.new(0, 0.7 + math.random() * 0.6, 0)).Unit
		part.AssemblyLinearVelocity = direction * cfg.Speed * (0.45 + math.random() * 0.75)
		part.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 40
		-- Ils rapetissent sur la fin plutôt que de disparaître d'un coup
		task.delay(cfg.Seconds * 0.6, function()
			if part.Parent then
				tween(part, cfg.Seconds * 0.4, { Size = Vector3.one * 0.05, Transparency = 1 }, Enum.EasingStyle.Quad)
			end
		end)
		Debris:AddItem(part, cfg.Seconds)
	end
	for _, item in pieces do
		item.Transparency = 1
	end
	for _, item in model:GetDescendants() do
		if item:IsA("BillboardGui") then
			item.Enabled = false
		end
	end
end

-- Cache l'animal, sans le détruire
function Stage.hide(model: Model)
	local whiten = model:FindFirstChild("Whiten")
	if whiten then
		whiten:Destroy()
	end
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Transparency = 1
		elseif item:IsA("BillboardGui") then
			item.Enabled = false
		end
	end
end

-- L'animal disparaît dans la fumée : de gros cubes jaillissent en tournant, montent, puis rapetissent jusqu'à
-- rien. L'œuf sort du milieu (Outcome)
function Stage.smoke(model: Model)
	local cfg = Cinematic.Smoke
	local boxCFrame, boxSize = model:GetBoundingBox()
	local height = math.max(tonumber(model:GetAttribute("Height")) or boxSize.Y, 1)
	local center = boxCFrame.Position
	local out = cfg.Seconds * cfg.OutShare
	for index = 1, cfg.Count do
		-- Deux couronnes et quelques cubes au-dessus : un nuage plein, pas un anneau
		local ring = (index % 3) / 2
		local angle = (index / cfg.Count * 3 + math.random() * 0.12) * 2 * math.pi
		local away = Vector3.new(math.cos(angle), 0, math.sin(angle)) * (1 - ring * 0.6)
		local size = height * (cfg.Size[1] + math.random() * (cfg.Size[2] - cfg.Size[1]))
		local part = Instance.new("Part")
		part.Name = "Smoke"
		part.Size = Vector3.one * size * 0.3
		part.Color = Color3.fromHex(cfg.Colors[(index - 1) % #cfg.Colors + 1])
		part.Material = Enum.Material.SmoothPlastic
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		local turn = CFrame.Angles(math.random() * cfg.Spin, math.random() * 6, math.random() * cfg.Spin)
		part.CFrame = turn + center
		part.Parent = Workspace
		local opened = center
			+ away * height * cfg.Spread * (0.6 + math.random() * 0.5)
			+ Vector3.new(0, height * (ring * 0.5 + (math.random() - 0.35) * 0.4), 0)
		local drift = opened + away * height * 0.15 + Vector3.new(0, height * cfg.Rise * (0.4 + math.random() * 0.6), 0)
		local more = CFrame.Angles(math.random() * cfg.Spin, math.random() * cfg.Spin, math.random() * cfg.Spin)
		tween(
			part,
			out,
			{ CFrame = turn * more + opened, Size = Vector3.one * size * cfg.Grow },
			Enum.EasingStyle.Quart
		)
		local late = math.random() * 0.15
		task.delay(out * (0.8 + late), function()
			if part.Parent then
				TweenService:Create(
					part,
					TweenInfo.new(cfg.Seconds - out * (0.8 + late), Enum.EasingStyle.Sine, Enum.EasingDirection.In),
					{ CFrame = turn * more * more + drift, Size = Vector3.one * 0.05 }
				):Play()
			end
		end)
		Debris:AddItem(part, cfg.Seconds)
	end
	Stage.hide(model)
end

-- Rayons qui tournent derrière un objet (œuf, animal révélé) : un panneau dans le monde, face à
-- la caméra, reculé derrière l'objet. `lift` : hauteur du centre au-dessus de `adornee` ; `size` :
-- diamètre en studs ; `delay` : secondes avant qu'ils s'allument. Détruit avec son parent.
function Stage.rays(
	adornee: BasePart,
	lift: number,
	size: number,
	color: Color3,
	cfg: { Count: number, Seconds: number, Transparency: number },
	delay: number?
): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "Rays"
	gui.Adornee = adornee
	gui.Size = UDim2.fromScale(size, size)
	gui.StudsOffsetWorldSpace = Vector3.new(0, lift, 0)
	gui.StudsOffset = Vector3.new(0, 0, -size * 0.2)
	gui.LightInfluence = 0
	gui.ClipsDescendants = false

	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(1, 1)
	holder.Parent = gui
	for index = 1, cfg.Count do
		local ray = Instance.new("Frame")
		ray.Name = "Ray"
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromScale(1, RAY_WIDTH)
		ray.Rotation = (index - 1) * 180 / cfg.Count
		ray.BorderSizePixel = 0
		ray.BackgroundColor3 = color
		ray.BackgroundTransparency = 1
		-- Plein au centre, effacé aux deux bouts
		local fade = Instance.new("UIGradient")
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = ray
		ray.Parent = holder
		task.delay(delay or 0, function()
			if ray.Parent then
				tween(ray, 0.25, { BackgroundTransparency = cfg.Transparency })
			end
		end)
	end
	TweenService:Create(
		holder,
		TweenInfo.new(cfg.Seconds, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
		{ Rotation = 360 }
	):Play()
	gui.Parent = adornee
	return gui
end

return Stage
