--!strict
-- Feu des lancers (Config/Throws, images de tools/vfx/throw_fire.py) : cercle de flammes qui court sur le sol
-- puis se referme, comète derrière la lame, éruption, brûlure. Chaque élément est un seul dessin animé.
-- Tout est local et rangé par Destroy.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Throws = require(ReplicatedStorage.Config.Throws)

type Sheet = { Cell: { number }, Columns: number, Rows: number, Rate: number }
export type Film = { Show: (self: Film, frame: number) -> () }

export type Ring = {
	-- `draw` : part du cercle allumée ; `radius` (studs) ; `height` (studs)
	Step: (self: Ring, clock: number, draw: number, radius: number, height: number, center: Vector3) -> (),
	Destroy: (self: Ring) -> (),
}
export type Comet = {
	-- `nose` : la pointe ; `way` : sens du vol (unitaire)
	Step: (self: Comet, clock: number, nose: Vector3, way: Vector3, size: number) -> (),
	Destroy: (self: Comet) -> (),
}

local Fire = {}

local WAITING = UDim2.fromOffset(1, 1) -- planche en attente, gardée chargée
local EDGE = 3 -- px laissés en haut et en bas de la case : la case voisine ne déborde pas dessus
local GLOW = 1.6 -- le feu éclaire plus que l'écran blanc

local function ghost(name: string, size: Vector3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	return part
end

-- Dessin animé sur plusieurs planches. `x`, `width` : tranche de la case montrée (px)
function Fire.film(
	parent: Instance,
	images: { string },
	sheet: Sheet,
	x: number?,
	width: number?,
	mirror: boolean?
): Film
	local labels: { ImageLabel } = {}
	for index, id in images do
		local label = Instance.new("ImageLabel")
		label.BackgroundTransparency = 1
		label.Image = id
		label.ImageRectSize =
			Vector2.new((width or sheet.Cell[1]) * (if mirror then -1 else 1), sheet.Cell[2] - 2 * EDGE)
		label.Size = if index == 1 then UDim2.fromScale(1, 1) else WAITING
		label.Parent = parent
		labels[index] = label
	end
	local each = sheet.Columns * sheet.Rows
	local made = {} :: Film
	function made:Show(frame: number)
		local page = math.floor(frame / each) % #labels + 1
		local cell = frame % each
		for index, label in labels do
			label.Size = if index == page then UDim2.fromScale(1, 1) else WAITING
		end
		labels[page].ImageRectOffset = Vector2.new(
			(cell % sheet.Columns) * sheet.Cell[1] + (x or 0) + (if mirror then sheet.Cell[1] else 0),
			math.floor(cell / sheet.Columns) * sheet.Cell[2] + EDGE
		)
	end
	made:Show(0)
	return made
end

local function surface(part: BasePart, face: Enum.NormalId, width: number, height: number): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(width, height)
	gui.LightInfluence = 0
	gui.Brightness = GLOW
	gui.Parent = part
	return gui
end

local function lamp(parent: Instance, color: string, brightness: number, range: number): PointLight
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex(color)
	light.Brightness = brightness
	light.Range = range
	light.Parent = parent
	return light
end

-- Cercle de flammes autour de `center` (au sol). `from` : direction d'où il part (la lame plantée)
function Fire.ring(center: Vector3, from: Vector3): Ring
	local cfg, sheet = Throws.RingOfFire, Throws.Sheets.Wall
	local folder = Instance.new("Folder")
	folder.Name = "RingOfFire"
	folder.Parent = Workspace
	local slice = sheet.Cell[1] * cfg.Periods / cfg.Panels
	local start = math.atan2(from.X, from.Z)
	local panels: { { Part: Part, Films: { Film }, Angle: number, Order: number } } = {}
	for index = 1, cfg.Panels do
		local part = ghost("Flames", Vector3.new(1, 1, 0.05))
		local films: { Film } = {}
		local x = ((index - 1) * slice) % sheet.Cell[1]
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			table.insert(
				films,
				Fire.film(surface(part, face, slice, sheet.Cell[2]), Throws.Textures.Wall, sheet, x, slice)
			)
		end
		-- Dans l'ordre où le feu les atteint : les deux voisines de la lame d'abord
		local angle = (index - 0.5) / cfg.Panels * math.pi * 2
		local order = math.min(angle, math.pi * 2 - angle) / math.pi
		part.Parent = folder
		table.insert(panels, { Part = part, Films = films, Angle = start + angle, Order = order })
	end
	local heart = ghost("Heart", Vector3.one * 0.2)
	heart.CFrame = CFrame.new(center + Vector3.yAxis * 2.5)
	heart.Parent = folder
	local light = lamp(heart, cfg.Light.Color, 0, cfg.Light.Range)

	local ring = {} :: Ring
	function ring:Step(clock: number, draw: number, radius: number, height: number, middle: Vector3)
		local frame = math.floor(clock * sheet.Rate)
		local spin = math.rad(cfg.Spin) * clock
		local width = 2 * radius * math.tan(math.pi / cfg.Panels) * cfg.Overlap
		for _, panel in panels do
			local lit = math.clamp((draw * 1.25 - panel.Order) / 0.25, 0, 1)
			-- Chaque flamme jaillit un peu trop haut, puis se pose
			local tall = height * lit * (1 + 0.45 * math.sin(lit * math.pi))
			local angle = panel.Angle + spin
			local out = Vector3.new(math.sin(angle), 0, math.cos(angle))
			panel.Part.Size = Vector3.new(width, math.max(tall, 0.05), 0.05)
			panel.Part.CFrame = CFrame.lookAlong(middle + out * radius + Vector3.yAxis * tall / 2, out)
			for _, item in panel.Films do
				item:Show(frame)
			end
		end
		light.Brightness = cfg.Light.Brightness * draw * (0.85 + 0.15 * math.noise(clock * 9, 3.1) * 2)
	end
	function ring:Destroy()
		folder:Destroy()
	end
	ring:Step(0, 0, Throws.Stage.Circle, cfg.Height, center)
	return ring
end

-- Flammes couchées derrière la lame qui file : le même dessin sur des plans croisés autour de l'axe
function Fire.comet(): Comet
	local cfg, sheet = Throws.RingOfFire.Comet, Throws.Sheets.Comet
	local folder = Instance.new("Folder")
	folder.Name = "FireComet"
	local planes: { Part } = {}
	local films: { { Film: Film, Offset: number } } = {}
	for index = 1, cfg.Planes do
		local part = ghost("Plane", Vector3.new(1, 1, 0.05))
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			-- La lame file vers la droite du dessin : on le retourne sur l'autre face
			local gui = surface(part, face, sheet.Cell[1], sheet.Cell[2])
			local made = Fire.film(gui, { Throws.Textures.Comet }, sheet, nil, nil, face == Enum.NormalId.Back)
			table.insert(films, { Film = made, Offset = index * 3 })
		end
		part.Parent = folder
		planes[index] = part
	end
	local light = lamp(planes[1], Throws.RingOfFire.Light.Color, cfg.Light, 14)
	folder.Parent = Workspace
	local comet = {} :: Comet
	function comet:Step(clock: number, nose: Vector3, way: Vector3, size: number)
		local long = cfg.Length * size
		local center = nose - way * (cfg.Nose * size + long * 0.45)
		local side = way:Cross(Vector3.yAxis).Unit
		local frame = CFrame.fromMatrix(center, -way, side:Cross(way))
		for index, part in planes do
			part.Size = Vector3.new(long, long * cfg.Width, 0.05)
			part.CFrame = frame * CFrame.Angles((index - 1) / cfg.Planes * math.pi + clock * 5, 0, 0)
		end
		for _, item in films do
			item.Film:Show((math.floor(clock * sheet.Rate) + item.Offset) % (sheet.Columns * sheet.Rows))
		end
		light.Enabled = size > 0.05
	end
	function comet:Destroy()
		folder:Destroy()
	end
	return comet
end

-- Éruption de `width` studs de large, posée au sol. Renvoie ce qu'il faut détruire pour l'arrêter
function Fire.burst(ground: Vector3, width: number): Instance
	local cfg, sheet = Throws.RingOfFire.Blast, Throws.Sheets.Burst
	local base = ghost("FireBurst", Vector3.one * 0.2)
	base.CFrame = CFrame.new(ground + Vector3.yAxis * 3)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(width, width)
	gui.StudsOffsetWorldSpace = Vector3.new(0, width * (0.5 - cfg.Sink) - 3, 0) -- le pied du dessin est sous le sol
	gui.LightInfluence = 0
	gui.Brightness = GLOW
	gui.ClipsDescendants = false
	gui.Parent = base
	local images = Fire.film(gui, Throws.Textures.Burst, sheet)
	local light = lamp(base, Throws.RingOfFire.Light.Color, cfg.Light, math.min(cfg.Range, 60))
	base.Parent = Workspace
	TweenService:Create(light, TweenInfo.new(cfg.Seconds, Enum.EasingStyle.Quad), { Brightness = 0 }):Play()
	local last = #Throws.Textures.Burst * sheet.Columns * sheet.Rows - 1
	local startedAt = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local frame = math.floor((os.clock() - startedAt) / cfg.Seconds * (last + 1))
		if frame > last or not base.Parent then
			connection:Disconnect()
			base:Destroy()
			return
		end
		images:Show(frame)
	end)
	Debris:AddItem(base, cfg.Seconds + 0.5)
	return base
end

-- Brûlure au sol : suit le feu qui se dessine, reste rouge, puis s'efface. Renvoie la pièce
function Fire.scorch(center: Vector3, width: number, seconds: number, stay: number): Part
	local part = ghost("Scorch", Vector3.new(width, 0.05, width))
	part.CFrame = CFrame.new(center + Vector3.yAxis * 0.04)
	local gui = surface(part, Enum.NormalId.Top, 512, 512)
	gui.Brightness = 1.3
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Image = Throws.Textures.Scorch
	label.ImageTransparency = 1
	label.Parent = gui
	part.Parent = Workspace
	TweenService:Create(label, TweenInfo.new(seconds), { ImageTransparency = 0 }):Play()
	task.delay(stay, function()
		if label.Parent then
			TweenService:Create(label, TweenInfo.new(0.8), { ImageTransparency = 1 }):Play()
		end
	end)
	Debris:AddItem(part, stay + 0.9)
	return part
end

-- Toutes les images, presque invisibles mais dessinées en grand : Roblox les charge avant qu'on les voie
-- `more` : celles des éléments de la lame ; `fire` : le cercle de feu aussi
function Fire.warm(parent: Instance, fire: boolean, more: { string }): Instance
	local holder = Instance.new("Frame")
	holder.Name = "FireWarm"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	local textures = Throws.Textures
	local images: { string } = {}
	local lists = if fire
		then { { textures.Comet, textures.Scorch }, textures.Wall, textures.Burst, more }
		else { more }
	for _, list in lists do
		for _, id in list do
			table.insert(images, id)
		end
	end
	for _, id in images do
		local label = Instance.new("ImageLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromOffset(700, 700)
		label.Image = id
		label.ImageTransparency = 0.985
		label.Parent = holder
	end
	holder.Parent = parent
	return holder
end

return Fire
